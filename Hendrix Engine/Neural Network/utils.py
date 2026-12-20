"""
Shared utilities for the Solo Taste Model.

Constants, data loading, padding, seeding, and evaluation helpers.
"""

import json
import os
import random
from pathlib import Path

import numpy as np
import torch

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

MAX_SEQ_LEN = 128       # Max number of events in a solo (padded to this)
NUM_NOTES = 13           # 0-11 = pitch, 12 = rest
PAD_NOTE = 0             # Padding note value
PAD_DUR = 0              # Padding duration value
MAX_DURATION = 128       # Total duration of a solo (used for normalization)

# ---------------------------------------------------------------------------
# Reproducibility
# ---------------------------------------------------------------------------

def set_seed(seed: int = 42) -> None:
    """Set random seeds for reproducibility across all libraries."""
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    if torch.cuda.is_available():
        torch.cuda.manual_seed_all(seed)
    torch.backends.cudnn.deterministic = True
    torch.backends.cudnn.benchmark = False

# ---------------------------------------------------------------------------
# Data Loading
# ---------------------------------------------------------------------------

def load_data(data_dir: str):
    """
    Load solos and Elo scores from JSON files.

    Args:
        data_dir: Path to directory containing solos.json and elo_scores.json.

    Returns:
        solos: dict  {solo_id: [[note, duration], ...]}
        elos:  dict  {solo_id: float}
    """
    data_path = Path(data_dir)

    with open(data_path / "solos.json", "r") as f:
        solos = json.load(f)

    with open(data_path / "elo_scores.json", "r") as f:
        elos = json.load(f)

    # Validate that every solo has an Elo score
    missing = set(solos.keys()) - set(elos.keys())
    if missing:
        raise ValueError(f"Solos missing Elo scores: {missing}")

    return solos, elos

# ---------------------------------------------------------------------------
# Padding
# ---------------------------------------------------------------------------

def pad_solo(events: list, max_len: int = MAX_SEQ_LEN):
    """
    Pad a solo's event list to max_len with [PAD_NOTE, PAD_DUR].

    Args:
        events: List of [note, duration] pairs.
        max_len: Target length.

    Returns:
        padded: List of [note, duration] pairs of length max_len.
        real_len: Number of real (non-padding) events.
    """
    real_len = len(events)
    if real_len > max_len:
        # Truncate if longer than max_len
        padded = events[:max_len]
        real_len = max_len
    else:
        padded = events + [[PAD_NOTE, PAD_DUR]] * (max_len - real_len)
    return padded, real_len

# ---------------------------------------------------------------------------
# Evaluation Metrics
# ---------------------------------------------------------------------------

def compute_spearman(predictions: np.ndarray, targets: np.ndarray):
    """
    Compute Spearman rank correlation between predictions and targets.

    Args:
        predictions: 1D array of predicted scores.
        targets: 1D array of true Elo scores.

    Returns:
        correlation: float
        p_value: float
    """
    from scipy.stats import spearmanr

    corr, p_val = spearmanr(predictions, targets)
    return corr, p_val


def compute_top_k_overlap(predictions: np.ndarray, targets: np.ndarray,
                          solo_ids: list, k: int = 10) -> dict:
    """
    Compute overlap between top-k solos by predicted score and by Elo.

    Args:
        predictions: 1D array of predicted scores.
        targets: 1D array of true Elo scores.
        solo_ids: List of solo IDs (same order as predictions/targets).
        k: Number of top solos to compare.

    Returns:
        dict with:
            'predicted_top_k': list of solo IDs ranked highest by model
            'true_top_k': list of solo IDs ranked highest by Elo
            'overlap': set of IDs in both
            'overlap_count': int
    """
    pred_order = np.argsort(-predictions)[:k]
    true_order = np.argsort(-targets)[:k]

    pred_top = set(str(solo_ids[i]) for i in pred_order)
    true_top = set(str(solo_ids[i]) for i in true_order)

    overlap = pred_top & true_top

    return {
        "predicted_top_k": [str(solo_ids[i]) for i in pred_order],
        "true_top_k": [str(solo_ids[i]) for i in true_order],
        "overlap": overlap,
        "overlap_count": len(overlap),
    }


def compute_rank_differences(predictions: np.ndarray,
                             targets: np.ndarray) -> dict:
    """
    Compute rank difference statistics between predicted and true rankings.

    Returns:
        dict with mean, median, max absolute rank difference.
    """
    pred_ranks = np.argsort(np.argsort(-predictions)).astype(float)
    true_ranks = np.argsort(np.argsort(-targets)).astype(float)
    diffs = np.abs(pred_ranks - true_ranks)

    return {
        "mean": float(np.mean(diffs)),
        "median": float(np.median(diffs)),
        "max": float(np.max(diffs)),
    }
