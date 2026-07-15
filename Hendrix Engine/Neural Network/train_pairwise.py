"""
Phase 2: Pairwise ranking fine-tuning of the Solo Taste Model.

Loads a regression-pretrained model and fine-tunes with BCEWithLogitsLoss
on sampled solo pairs to sharpen ranking boundaries.

Usage:
    python train_pairwise.py --model-path best_model.pt --data-dir data/ --epochs 20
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
from torch.utils.data import DataLoader

from dataset import SoloPairwiseDataset, SoloRegressionDataset
from model import SoloModel, count_parameters
from utils import compute_spearman, load_data, set_seed

def parse_args():
    parser = argparse.ArgumentParser(
        description="Fine-tune Solo Taste Model with pairwise ranking loss"
    )
    parser.add_argument("--model-path", type=str, default=None,
                        help="Path to regression-pretrained model checkpoint. "
                             "If omitted, loads best_model.pt")
    parser.add_argument("--data-dir", type=str, default="data/",
                        help="Directory containing solos.json and elo_scores.json")
    parser.add_argument("--epochs", type=int, default=20,
                        help="Number of fine-tuning epochs (10-30 recommended)")
    parser.add_argument("--batch-size", type=int, default=32,
                        help="Training batch size")
    parser.add_argument("--lr", type=float, default=1e-4,
                        help="Learning rate (small for fine-tuning)")
    parser.add_argument("--weight-decay", type=float, default=1e-4,
                        help="Weight decay for AdamW")
    parser.add_argument("--num-pairs", type=int, default=2000,
                        help="Number of pairs sampled per epoch")
    parser.add_argument("--seed", type=int, default=None,
                        help="Random seed (default: random each run)")
    parser.add_argument("--val-split", type=float, default=0.2,
                        help="Fraction of data held out for validation")
    parser.add_argument("--save-path", type=str, default=None,
                        help="Checkpoint path relative to this file's folder. "
                             "If omitted, a unique timestamped path is used")
    return parser.parse_args()


def _resolve_pretrained_model_path(model_path_arg):
    base_dir = Path(__file__).parent
    if model_path_arg:
        return base_dir / model_path_arg

    # Default to canonical best regression model.
    return base_dir / "best_model.pt"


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


def _update_canonical_pairwise_metadata(promoted):
    """Store current canonical pairwise checkpoint metadata for quick lookup."""
    base_dir = Path(__file__).parent
    canonical_path = base_dir / "best_model_pairwise.pt"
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

    existing_entry = metadata.get("pairwise")
    if not promoted and existing_entry is not None:
        print(f"Canonical best metadata unchanged: {metadata_path}")
        return

    pairwise_entry = {
        "checkpoint": "best_model_pairwise.pt",
        "seed": checkpoint.get("seed"),
        "epochs": checkpoint.get("epochs"),
        "pre_spearman": checkpoint.get("pre_spearman"),
        "post_spearman": checkpoint.get("post_spearman"),
    }

    if existing_entry == pairwise_entry:
        print(f"Canonical best metadata unchanged: {metadata_path}")
        return

    metadata["pairwise"] = pairwise_entry
    metadata_path.write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    print(f"Canonical best metadata updated: {metadata_path}")


def _maybe_promote_pairwise_best(candidate_path, candidate_post_spearman):
    """Update best_model_pairwise.pt only if the new checkpoint is better."""
    base_dir = Path(__file__).parent
    canonical_path = base_dir / "best_model_pairwise.pt"

    if candidate_path.resolve() == canonical_path.resolve():
        print(f"Canonical pairwise model updated in place: {canonical_path}")
        return True

    should_promote = not canonical_path.exists()
    current_post_spearman = float("-inf")

    if not should_promote:
        try:
            current = torch.load(canonical_path, map_location="cpu", weights_only=False)
            current_post_spearman = float(current.get("post_spearman", float("-inf")))
        except Exception as exc:
            print(f"Could not read existing {canonical_path}: {exc}")
            print("Promoting new checkpoint to canonical best as a safe fallback.")
            should_promote = True

    if not should_promote and candidate_post_spearman > current_post_spearman:
        should_promote = True

    if should_promote:
        shutil.copy2(candidate_path, canonical_path)
        print(
            "Promoted pairwise checkpoint to canonical best: "
            f"{canonical_path} (post_spearman={candidate_post_spearman:.4f})"
        )
        return True

    print(
        "Kept existing canonical pairwise model: "
        f"{canonical_path} (existing post_spearman={current_post_spearman:.4f}; "
        f"new post_spearman={candidate_post_spearman:.4f})"
    )
    return False


@torch.no_grad()
def evaluate_spearman(model, solos, elos, device):
    """Compute Spearman correlation over a provided split of solos."""
    reg_dataset = SoloRegressionDataset(solos, elos)
    loader = DataLoader(reg_dataset, batch_size=64, shuffle=False)

    all_preds = []
    all_targets = []

    model.eval()
    for notes, durations, mask, target in loader:
        notes = notes.to(device)
        durations = durations.to(device)
        mask = mask.to(device)

        pred = model(notes, durations, mask)
        all_preds.append(pred.cpu().numpy())
        all_targets.append(target.numpy())

    preds = np.concatenate(all_preds)
    targets = np.concatenate(all_targets)
    corr, p_val = compute_spearman(preds, targets)
    return corr, p_val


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
        save_path = base_dir / "checkpoints" / "pairwise" / (
            f"pairwise_{run_stamp}_seed{seed}.pt"
        )
    save_path.parent.mkdir(parents=True, exist_ok=True)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"Device: {device}")

    # Load data
    solos, elos = load_data(args.data_dir)
    print(f"Loaded {len(solos)} solos")

    # Reproduce the same deterministic split used in regression/evaluation.
    all_ids = sorted(solos.keys())
    n_total = len(all_ids)
    n_val = max(1, int(args.val_split * n_total))

    generator = torch.Generator().manual_seed(seed)
    indices = torch.randperm(n_total, generator=generator).tolist()
    train_indices = indices[: n_total - n_val]
    val_indices = indices[n_total - n_val :]

    train_ids = [all_ids[i] for i in train_indices]
    val_ids = [all_ids[i] for i in val_indices]

    train_solos = {sid: solos[sid] for sid in train_ids}
    train_elos = {sid: elos[sid] for sid in train_ids}
    val_solos = {sid: solos[sid] for sid in val_ids}
    val_elos = {sid: elos[sid] for sid in val_ids}
    print(f"Pairwise fine-tune split -> Train: {len(train_ids)} | Val: {len(val_ids)}")

    # Load pretrained model
    model_path = _resolve_pretrained_model_path(args.model_path)
    model = SoloModel().to(device)
    checkpoint = torch.load(model_path, map_location=device, weights_only=False)
    model.load_state_dict(checkpoint["model_state_dict"])
    print(f"Loaded pretrained model from: {model_path}")
    print(f"  Pretrained epoch: {checkpoint.get('epoch', '?')}")
    print(f"  Pretrained val loss: {checkpoint.get('val_loss', '?')}")
    print(f"  Pretrained Spearman: {checkpoint.get('spearman', '?')}")

    # Evaluate held-out Spearman before fine-tuning
    pre_spearman, _ = evaluate_spearman(model, val_solos, val_elos, device)
    print(f"\nHeld-out Spearman BEFORE fine-tuning: {pre_spearman:.4f}")

    # Build pairwise dataset using only training split to avoid leakage.
    pair_dataset = SoloPairwiseDataset(train_solos, train_elos, num_pairs=args.num_pairs)
    pair_loader = DataLoader(pair_dataset, batch_size=args.batch_size,
                             shuffle=True, drop_last=False)

    # Optimizer and loss
    optimizer = AdamW(model.parameters(), lr=args.lr,
                      weight_decay=args.weight_decay)
    criterion = nn.BCEWithLogitsLoss()

    # Fine-tuning loop
    print(f"\n{'Epoch':>6} | {'Pair Loss':>10} | {'Pair Acc':>10}")
    print("-" * 35)

    for epoch in range(1, args.epochs + 1):
        model.train()
        total_loss = 0.0
        n_correct = 0
        n_total = 0

        for batch in pair_loader:
            notes_a, dur_a, mask_a, notes_b, dur_b, mask_b, label = batch

            notes_a = notes_a.to(device)
            dur_a = dur_a.to(device)
            mask_a = mask_a.to(device)
            notes_b = notes_b.to(device)
            dur_b = dur_b.to(device)
            mask_b = mask_b.to(device)
            label = label.to(device)

            optimizer.zero_grad()

            score_a = model(notes_a, dur_a, mask_a)
            score_b = model(notes_b, dur_b, mask_b)

            logits = score_a - score_b
            loss = criterion(logits, label)

            loss.backward()
            optimizer.step()

            total_loss += loss.item() * notes_a.size(0)

            # Accuracy: did we predict the correct ordering?
            predicted = (logits > 0).float()
            n_correct += (predicted == label).sum().item()
            n_total += notes_a.size(0)

        avg_loss = total_loss / max(n_total, 1)
        accuracy = n_correct / max(n_total, 1)
        print(f"{epoch:>6} | {avg_loss:>10.6f} | {accuracy:>10.4f}")

    # Evaluate held-out Spearman after fine-tuning
    post_spearman, _ = evaluate_spearman(model, val_solos, val_elos, device)
    print(f"\nHeld-out Spearman AFTER fine-tuning: {post_spearman:.4f}")
    print(f"Change: {post_spearman - pre_spearman:+.4f}")

    # Save fine-tuned model
    torch.save({
        "seed": int(seed),
        "model_state_dict": model.state_dict(),
        "pre_spearman": pre_spearman,
        "post_spearman": post_spearman,
        "epochs": args.epochs,
    }, save_path)
    print(f"\nFine-tuned model saved to: {save_path}")

    promoted = _maybe_promote_pairwise_best(
        candidate_path=save_path,
        candidate_post_spearman=float(post_spearman),
    )

    _write_run_record(
        stage="pairwise",
        seed=seed,
        save_path=save_path,
        metrics={
            "source_model": str(model_path),
            "pre_spearman": float(pre_spearman),
            "post_spearman": float(post_spearman),
            "epochs": int(args.epochs),
            "promoted_to_best_model_pairwise_pt": bool(promoted),
        },
    )

    _update_canonical_pairwise_metadata(promoted=promoted)

    if post_spearman < 0.75:
        print("\n⚠  WARNING: Spearman < 0.75 — model may still be underperforming.")


if __name__ == "__main__":
    main()
