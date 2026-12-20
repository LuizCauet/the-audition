"""
Phase 1: Regression training of the Solo Taste Model.

Trains on MSE loss against normalized Elo scores.
Tracks validation MSE and Spearman correlation.
Saves the best model by validation loss.

Usage:
    python train_regression.py --data-dir data/ --epochs 500 --seed 42
"""

import argparse
import sys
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
    parser.add_argument("--seed", type=int, default=42,
                        help="Random seed")
    parser.add_argument("--save-path", type=str, default="best_model.pt",
                        help="Path to save best model checkpoint")
    return parser.parse_args()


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
    set_seed(args.seed)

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

    generator = torch.Generator().manual_seed(args.seed)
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
    best_spearman = -1.0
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

        # Check for best model
        if val_loss < best_val_loss:
            best_val_loss = val_loss
            best_spearman = spearman
            best_epoch = epoch
            patience_counter = 0

            # Save checkpoint
            save_path = Path(__file__).parent / args.save_path
            torch.save({
                "epoch": epoch,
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
    print(f"Model saved to: {Path(__file__).parent / args.save_path}")

    if best_spearman < 0.75:
        print("\n⚠  WARNING: Spearman < 0.75 — model may be underperforming.")
        print("   Consider: more data, longer training, or architecture changes.")


if __name__ == "__main__":
    main()
