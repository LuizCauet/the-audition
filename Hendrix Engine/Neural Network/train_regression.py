"""
Phase 1: Regression training of the Solo Taste Model.

Trains on MSE loss against normalized Elo scores.
Tracks validation MSE and Spearman correlation.
Saves the best model by validation Spearman (tie-break: lower validation MSE).

Usage:
    python train_regression.py --data-dir data/ --epochs 500 --seed 42
"""

import argparse
import json
import random
import shutil
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import torch
import torch.nn as nn
from torch.optim import AdamW
from torch.optim.lr_scheduler import ReduceLROnPlateau
from torch.utils.data import DataLoader, Subset

from dataset import SoloRegressionDataset
from model import SoloModel, count_parameters
from utils import compute_spearman, load_data, set_seed


def parse_args():
    parser = argparse.ArgumentParser(description="Train Solo Taste Model (regression)")
    parser.add_argument("--data-dir", type=str, default="data/",
                        help="Directory containing solos.json and elo_scores.json")
    parser.add_argument("--epochs", type=int, default=500,
                        help="Maximum training epochs")
    parser.add_argument("--batch-size", type=int, default=32,
                        help="Training batch size")
    parser.add_argument("--lr", type=float, default=1e-3,
                        help="Learning rate")
    parser.add_argument("--weight-decay", type=float, default=1e-4,
                        help="Weight decay for AdamW")
    parser.add_argument("--patience", type=int, default=50,
                        help="Early stopping patience (epochs without val improvement)")
    parser.add_argument("--seed", type=int, default=None,
                        help="Random seed (default: random each run)")
    parser.add_argument("--save-path", type=str, default=None,
                        help="Checkpoint path relative to this file's folder. "
                             "If omitted, a unique timestamped path is used")
    return parser.parse_args()


def _write_run_record(stage, seed, save_path, metrics):
    """Append run metadata so seeds/checkpoints are easy to recover later."""
    base_dir = Path(__file__).parent
    runs_dir = base_dir / "runs"
    runs_dir.mkdir(parents=True, exist_ok=True)

    relative_save_path = save_path.relative_to(base_dir).as_posix()
    record = {
        "timestamp_utc": datetime.now(timezone.utc).isoformat(),
        "stage": stage,
        "seed": int(seed),
        "checkpoint": relative_save_path,
        **metrics,
    }

    log_path = runs_dir / "training_runs.jsonl"
    with log_path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(record) + "\n")

    print(f"Run logged to: {log_path}")


def _update_canonical_regression_metadata(promoted):
    """Store current canonical regression checkpoint metadata for quick lookup."""
    base_dir = Path(__file__).parent
    canonical_path = base_dir / "best_model.pt"
    if not canonical_path.exists():
        return

    checkpoint = torch.load(canonical_path, map_location="cpu", weights_only=False)

    runs_dir = base_dir / "runs"
    runs_dir.mkdir(parents=True, exist_ok=True)
    metadata_path = runs_dir / "canonical_best.json"

    if metadata_path.exists():
        try:
            metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            metadata = {}
    else:
        metadata = {}

    existing_entry = metadata.get("regression")
    if not promoted and existing_entry is not None:
        print(f"Canonical best metadata unchanged: {metadata_path}")
        return

    regression_entry = {
        "checkpoint": "best_model.pt",
        "seed": checkpoint.get("seed"),
        "epoch": checkpoint.get("epoch"),
        "val_loss": checkpoint.get("val_loss"),
        "spearman": checkpoint.get("spearman"),
    }

    if existing_entry == regression_entry:
        print(f"Canonical best metadata unchanged: {metadata_path}")
        return

    metadata["regression"] = regression_entry
    metadata_path.write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    print(f"Canonical best metadata updated: {metadata_path}")


def _maybe_promote_regression_best(candidate_path, candidate_val_loss, candidate_spearman):
    """Update best_model.pt only if the new checkpoint is better."""
    base_dir = Path(__file__).parent
    canonical_path = base_dir / "best_model.pt"

    if candidate_path.resolve() == canonical_path.resolve():
        print(f"Canonical regression model updated in place: {canonical_path}")
        return True

    should_promote = not canonical_path.exists()
    current_val_loss = float("inf")
    current_spearman = float("-inf")

    if not should_promote:
        try:
            current = torch.load(canonical_path, map_location="cpu", weights_only=False)
            current_val_loss = float(current.get("val_loss", float("inf")))
            current_spearman = float(current.get("spearman", float("-inf")))
        except Exception as exc:
            print(f"Could not read existing {canonical_path}: {exc}")
            print("Promoting new checkpoint to canonical best as a safe fallback.")
            should_promote = True

    if not should_promote:
        if candidate_spearman > current_spearman:
            should_promote = True
        elif candidate_spearman == current_spearman and candidate_val_loss < current_val_loss:
            should_promote = True

    if should_promote:
        shutil.copy2(candidate_path, canonical_path)
        print(
            "Promoted regression checkpoint to canonical best: "
            f"{canonical_path} (val_mse={candidate_val_loss:.6f}, "
            f"spearman={candidate_spearman:.4f})"
        )
        return True

    print(
        "Kept existing canonical regression model: "
        f"{canonical_path} (existing val_mse={current_val_loss:.6f}, "
        f"spearman={current_spearman:.4f}; new val_mse={candidate_val_loss:.6f}, "
        f"spearman={candidate_spearman:.4f})"
    )
    return False


def train_one_epoch(model, loader, criterion, optimizer, device):
    """Train for one epoch. Returns average loss."""
    model.train()
    total_loss = 0.0
    n_samples = 0
    
    for notes, durations, mask, target in loader:
        notes = notes.to(device)
        durations = durations.to(device)
        mask = mask.to(device)
        target = target.to(device)

        optimizer.zero_grad()
        pred = model(notes, durations, mask)
        loss = criterion(pred, target)
        loss.backward()
        optimizer.step()

        total_loss += loss.item() * notes.size(0)
        n_samples += notes.size(0)

    return total_loss / max(n_samples, 1)


@torch.no_grad()
def evaluate(model, loader, criterion, device):
    """Evaluate on a dataset. Returns (avg_loss, predictions, targets)."""
    model.eval()
    total_loss = 0.0
    n_samples = 0
    all_preds = []
    all_targets = []

    for notes, durations, mask, target in loader:
        notes = notes.to(device)
        durations = durations.to(device)
        mask = mask.to(device)
        target = target.to(device)

        pred = model(notes, durations, mask)
        loss = criterion(pred, target)

        total_loss += loss.item() * notes.size(0)
        n_samples += notes.size(0)
        all_preds.append(pred.cpu().numpy())
        all_targets.append(target.cpu().numpy())

    avg_loss = total_loss / max(n_samples, 1)
    preds = np.concatenate(all_preds)
    targets = np.concatenate(all_targets)
    return avg_loss, preds, targets


def main():
    args = parse_args()

    if args.seed is not None:
        seed = args.seed
    else:
        seed = random.SystemRandom().randint(0, 2**32 - 1)
    set_seed(seed)
    print(f"Seed: {seed}")

    run_stamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    base_dir = Path(__file__).parent
    if args.save_path:
        save_path = base_dir / args.save_path
    else:
        save_path = base_dir / "checkpoints" / "regression" / (
            f"regression_{run_stamp}_seed{seed}.pt"
        )
    save_path.parent.mkdir(parents=True, exist_ok=True)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"Device: {device}")

    # Load data
    solos, elos = load_data(args.data_dir)
    print(f"Loaded {len(solos)} solos")

    # Build full dataset
    full_dataset = SoloRegressionDataset(solos, elos)

    # 80/20 split with fixed seed
    n_total = len(full_dataset)
    n_val = max(1, int(0.2 * n_total))
    n_train = n_total - n_val

    generator = torch.Generator().manual_seed(seed)
    indices = torch.randperm(n_total, generator=generator).tolist()
    train_indices = indices[:n_train]
    val_indices = indices[n_train:]

    train_dataset = Subset(full_dataset, train_indices)
    val_dataset = Subset(full_dataset, val_indices)

    print(f"Train: {n_train} | Val: {n_val}")

    train_loader = DataLoader(train_dataset, batch_size=args.batch_size,
                              shuffle=True, drop_last=False)
    val_loader = DataLoader(val_dataset, batch_size=args.batch_size,
                            shuffle=False, drop_last=False)

    # Build model
    model = SoloModel().to(device)
    n_params = count_parameters(model)
    print(f"Model parameters: {n_params:,}")

    criterion = nn.MSELoss()
    optimizer = AdamW(model.parameters(), lr=args.lr,
                      weight_decay=args.weight_decay)
    scheduler = ReduceLROnPlateau(optimizer, mode="min", patience=20,
                                  factor=0.5)

    # Training loop with early stopping
    best_val_loss = float("inf")
    best_spearman = float("-inf")
    best_epoch = 0
    patience_counter = 0

    print(f"\n{'Epoch':>6} | {'Train MSE':>10} | {'Val MSE':>10} | "
          f"{'Val Spearman':>13} | {'LR':>10}")
    print("-" * 65)

    for epoch in range(1, args.epochs + 1):
        train_loss = train_one_epoch(model, train_loader, criterion,
                                     optimizer, device)
        val_loss, val_preds, val_targets = evaluate(model, val_loader,
                                                    criterion, device)
        scheduler.step(val_loss)

        # Spearman correlation (needs at least 2 samples)
        if len(val_preds) >= 2:
            spearman, _ = compute_spearman(val_preds, val_targets)
        else:
            spearman = float("nan")

        current_lr = optimizer.param_groups[0]["lr"]

        # Log every 10 epochs or first/last epoch
        if epoch == 1 or epoch % 10 == 0 or epoch == args.epochs:
            print(f"{epoch:>6} | {train_loss:>10.6f} | {val_loss:>10.6f} | "
                  f"{spearman:>13.4f} | {current_lr:>10.6f}")

        # Check for best model (Spearman-first, tie-break by lower val loss)
        compare_spearman = spearman if spearman == spearman else float("-inf")
        is_better = (
            compare_spearman > best_spearman
            or (compare_spearman == best_spearman and val_loss < best_val_loss)
        )

        if is_better:
            best_val_loss = val_loss
            best_spearman = compare_spearman
            best_epoch = epoch
            patience_counter = 0

            # Save checkpoint
            torch.save({
                "epoch": epoch,
                "seed": int(seed),
                "model_state_dict": model.state_dict(),
                "optimizer_state_dict": optimizer.state_dict(),
                "val_loss": float(val_loss),
                "spearman": float(spearman) if spearman == spearman else 0.0,
            }, save_path)
        else:
            patience_counter += 1

        # Early stopping
        if patience_counter >= args.patience:
            print(f"\nEarly stopping at epoch {epoch} "
                  f"(no improvement for {args.patience} epochs)")
            break

    # Summary
    print("\n" + "=" * 65)
    print(f"Best epoch:     {best_epoch}")
    print(f"Best val MSE:   {best_val_loss:.6f}")
    print(f"Best Spearman:  {best_spearman:.4f}")
    print(f"Model saved to: {save_path}")

    promoted = _maybe_promote_regression_best(
        candidate_path=save_path,
        candidate_val_loss=float(best_val_loss),
        candidate_spearman=float(best_spearman),
    )

    _write_run_record(
        stage="regression",
        seed=seed,
        save_path=save_path,
        metrics={
            "best_epoch": int(best_epoch),
            "best_val_mse": float(best_val_loss),
            "best_spearman": float(best_spearman),
            "promoted_to_best_model_pt": bool(promoted),
        },
    )

    _update_canonical_regression_metadata(promoted=promoted)

    if best_spearman < 0.75:
        print("\n⚠  WARNING: Spearman < 0.75 — model may be underperforming.")
        print("   Consider: more data, longer training, or architecture changes.")


if __name__ == "__main__":
    main()
