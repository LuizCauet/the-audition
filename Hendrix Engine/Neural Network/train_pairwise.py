"""
Phase 2: Pairwise ranking fine-tuning of the Solo Taste Model.

Loads a regression-pretrained model and fine-tunes with BCEWithLogitsLoss
on sampled solo pairs to sharpen ranking boundaries.

Usage:
    python train_pairwise.py --model-path best_model.pt --data-dir data/ --epochs 20
"""

import argparse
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
    parser.add_argument("--model-path", type=str, default="best_model.pt",
                        help="Path to regression-pretrained model checkpoint")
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
    parser.add_argument("--seed", type=int, default=42,
                        help="Random seed")
    parser.add_argument("--save-path", type=str, default="best_model_pairwise.pt",
                        help="Path to save fine-tuned model")
    return parser.parse_args()


@torch.no_grad()
def evaluate_spearman(model, solos, elos, device):
    """Compute Spearman correlation over all solos."""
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
    set_seed(args.seed)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"Device: {device}")

    # Load data
    solos, elos = load_data(args.data_dir)
    print(f"Loaded {len(solos)} solos")

    # Load pretrained model
    model_path = Path(__file__).parent / args.model_path
    model = SoloModel().to(device)
    checkpoint = torch.load(model_path, map_location=device, weights_only=False)
    model.load_state_dict(checkpoint["model_state_dict"])
    print(f"Loaded pretrained model from: {model_path}")
    print(f"  Pretrained epoch: {checkpoint.get('epoch', '?')}")
    print(f"  Pretrained val loss: {checkpoint.get('val_loss', '?')}")
    print(f"  Pretrained Spearman: {checkpoint.get('spearman', '?')}")

    # Evaluate Spearman before fine-tuning
    pre_spearman, _ = evaluate_spearman(model, solos, elos, device)
    print(f"\nSpearman BEFORE fine-tuning: {pre_spearman:.4f}")

    # Build pairwise dataset
    pair_dataset = SoloPairwiseDataset(solos, elos, num_pairs=args.num_pairs)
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

    # Evaluate Spearman after fine-tuning
    post_spearman, _ = evaluate_spearman(model, solos, elos, device)
    print(f"\nSpearman AFTER fine-tuning: {post_spearman:.4f}")
    print(f"Change: {post_spearman - pre_spearman:+.4f}")

    # Save fine-tuned model
    save_path = Path(__file__).parent / args.save_path
    torch.save({
        "model_state_dict": model.state_dict(),
        "pre_spearman": pre_spearman,
        "post_spearman": post_spearman,
        "epochs": args.epochs,
    }, save_path)
    print(f"\nFine-tuned model saved to: {save_path}")

    if post_spearman < 0.75:
        print("\n⚠  WARNING: Spearman < 0.75 — model may still be underperforming.")


if __name__ == "__main__":
    main()
