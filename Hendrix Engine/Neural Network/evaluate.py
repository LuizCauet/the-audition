"""
Evaluation script for the Solo Taste Model.

Computes:
    - Predicted scores for all solos
    - Spearman rank correlation with Elo
    - Top-k agreement
    - Rank difference distribution (mean, median, max)

Usage:
    python evaluate.py --model-path best_model.pt --data-dir data/
"""

import argparse
from pathlib import Path

import numpy as np
import torch
from torch.utils.data import DataLoader, Subset

from dataset import SoloRegressionDataset
from model import SoloModel
from utils import (
    compute_rank_differences,
    compute_spearman,
    compute_top_k_overlap,
    load_data,
    set_seed,
)


def parse_args():
    parser = argparse.ArgumentParser(description="Evaluate Solo Taste Model")
    parser.add_argument("--model-path", type=str, default="best_model.pt",
                        help="Path to saved model checkpoint")
    parser.add_argument("--data-dir", type=str, default="data/",
                        help="Directory containing solos.json and elo_scores.json")
    parser.add_argument("--top-k", type=int, default=10,
                        help="Number of top solos to compare")
    parser.add_argument("--seed", type=int, default=42,
                        help="Random seed (must match the seed used during training)")
    parser.add_argument("--val-split", type=float, default=0.2,
                        help="Fraction of data held out for validation (must match training)")
    return parser.parse_args()


@torch.no_grad()
def predict_all(model, dataset, device, batch_size=64):
    """Score every solo in the dataset."""
    loader = DataLoader(dataset, batch_size=batch_size, shuffle=False)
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

    return np.concatenate(all_preds), np.concatenate(all_targets)


def main():
    args = parse_args()
    set_seed(args.seed)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"Device: {device}")

    # Load data
    solos, elos = load_data(args.data_dir)
    print(f"Loaded {len(solos)} solos")

    # Reproduce the exact 80/20 split used during training
    full_dataset = SoloRegressionDataset(solos, elos)
    n_total = len(full_dataset)
    n_val = max(1, int(args.val_split * n_total))

    generator = torch.Generator().manual_seed(args.seed)
    indices = torch.randperm(n_total, generator=generator).tolist()
    val_indices = indices[n_total - n_val:]

    dataset = Subset(full_dataset, val_indices)
    solo_ids = np.array(full_dataset.get_solo_ids())[val_indices]
    print(f"Evaluating on {n_val}/{n_total} held-out validation solos "
          f"(seed={args.seed}, val_split={args.val_split})")

    # Load model
    model_path = Path(__file__).parent / args.model_path
    model = SoloModel().to(device)
    checkpoint = torch.load(model_path, map_location=device, weights_only=False)
    model.load_state_dict(checkpoint["model_state_dict"])
    print(f"Loaded model from: {model_path}")

    # Predict
    predictions, targets = predict_all(model, dataset, device)

    # --- Spearman Correlation ---
    spearman, p_value = compute_spearman(predictions, targets)
    print(f"\n{'='*50}")
    print(f"  Spearman Correlation:  {spearman:.4f}  (p={p_value:.2e})")
    print(f"{'='*50}")

    if spearman < 0.75:
        print("  ⚠  WARNING: Spearman < 0.75 — model underperforming!")
    elif spearman >= 0.80:
        print("  ✓  Spearman >= 0.80 — model passes validation threshold.")

    # --- Top-K Agreement ---
    top_k_result = compute_top_k_overlap(predictions, targets, solo_ids,
                                         k=args.top_k)
    print(f"\n--- Top-{args.top_k} Agreement ---")
    print(f"  Overlap: {top_k_result['overlap_count']}/{args.top_k}")
    print(f"  Model top-{args.top_k}:  {top_k_result['predicted_top_k']}")
    print(f"  True  top-{args.top_k}:  {top_k_result['true_top_k']}")
    if top_k_result['overlap']:
        print(f"  Shared:       {sorted(top_k_result['overlap'])}")

    # --- Rank Differences ---
    rank_diffs = compute_rank_differences(predictions, targets)
    print(f"\n--- Rank Difference Distribution ---")
    print(f"  Mean:   {rank_diffs['mean']:.1f}")
    print(f"  Median: {rank_diffs['median']:.1f}")
    print(f"  Max:    {rank_diffs['max']:.0f}")

    # --- Per-Solo Scores (top and bottom 5) ---
    print(f"\n--- Top 5 Solos (by predicted score) ---")
    pred_order = np.argsort(-predictions)
    for rank, idx in enumerate(pred_order[:5], 1):
        sid = solo_ids[idx]
        print(f"  {rank}. {sid:>12s}  pred={predictions[idx]:.4f}  "
              f"elo={targets[idx]:.4f}")

    print(f"\n--- Bottom 5 Solos (by predicted score) ---")
    for rank, idx in enumerate(pred_order[-5:], len(solo_ids) - 4):
        sid = solo_ids[idx]
        print(f"  {rank}. {sid:>12s}  pred={predictions[idx]:.4f}  "
              f"elo={targets[idx]:.4f}")

    # --- Optional: Matplotlib scatter plot ---
    try:
        import matplotlib
        matplotlib.use("Agg")  # Non-interactive backend
        import matplotlib.pyplot as plt

        fig, ax = plt.subplots(figsize=(8, 6))
        ax.scatter(targets, predictions, alpha=0.6, s=20, edgecolors="k",
                   linewidth=0.3)
        ax.set_xlabel("True Elo Score")
        ax.set_ylabel("Predicted Score")
        ax.set_title(f"Hendrix Engine Model — Spearman={spearman:.3f}")

        # Fit line
        z = np.polyfit(targets, predictions, 1)
        x_line = np.linspace(targets.min(), targets.max(), 100)
        ax.plot(x_line, np.polyval(z, x_line), "r--", alpha=0.7, label="Linear fit")
        ax.legend()

        plot_path = Path(__file__).parent / "evaluation_scatter.png"
        fig.savefig(plot_path, dpi=150, bbox_inches="tight")
        plt.close(fig)
        print(f"\nScatter plot saved to: {plot_path}")
    except ImportError:
        print("\n(matplotlib not available — scatter plot skipped)")


if __name__ == "__main__":
    main()
