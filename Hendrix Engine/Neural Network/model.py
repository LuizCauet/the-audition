"""
SoloModel — a lightweight 1D CNN that scores guitar solos.

Architecture:
    Embedding(13, 16) for notes  +  duration / 128.0
    → 3-layer Conv1d stack (17 → 64 channels)
    → masked global mean pooling
    → 2-layer MLP head → scalar score

Total parameters: ~18k (well under 200k budget).
"""

from pathlib import Path
from typing import List, Union

import torch
import torch.nn as nn

from utils import MAX_SEQ_LEN, MAX_DURATION, NUM_NOTES, pad_solo


class SoloModel(nn.Module):
    """
    Small, mask-aware CNN that maps a solo sequence to a scalar quality score.

    Inputs:
        notes:     LongTensor  (batch, seq_len)   — note indices 0-12
        durations: FloatTensor (batch, seq_len)   — raw integer durations
        mask:      FloatTensor (batch, seq_len)   — 1 for real, 0 for padding

    Output:
        score:     FloatTensor (batch,)           — predicted quality score
    """

    def __init__(self, num_notes: int = NUM_NOTES, embed_dim: int = 16,
                 conv_channels: int = 32, head_dim: int = 32,
                 dropout_conv: float = 0.2, dropout_head: float = 0.3):
        super().__init__()

        self.note_embed = nn.Embedding(num_notes, embed_dim)

        # Input features: embed_dim (16) + 1 (normalized duration) = 17
        in_channels = embed_dim + 1

        self.conv_stack = nn.Sequential(
            nn.Conv1d(in_channels, conv_channels, kernel_size=5, padding=2),
            nn.ReLU(),
            nn.Dropout(dropout_conv),

            nn.Conv1d(conv_channels, conv_channels, kernel_size=5, padding=2),
            nn.ReLU(),
            nn.Dropout(dropout_conv),

            nn.Conv1d(conv_channels, conv_channels, kernel_size=3, padding=1),
            nn.ReLU(),
        )

        self.head = nn.Sequential(
            nn.Linear(conv_channels, head_dim),
            nn.ReLU(),
            nn.Dropout(dropout_head),
            nn.Linear(head_dim, 1),
        )

    def forward(self, notes: torch.Tensor, durations: torch.Tensor,
                mask: torch.Tensor) -> torch.Tensor:
        """
        Forward pass.

        Args:
            notes:     (batch, seq_len) LongTensor
            durations: (batch, seq_len) FloatTensor
            mask:      (batch, seq_len) FloatTensor

        Returns:
            (batch,) FloatTensor — scalar quality scores
        """
        # Embed notes: (batch, seq_len, embed_dim)
        note_emb = self.note_embed(notes)

        # Normalize durations and unsqueeze: (batch, seq_len, 1)
        dur_norm = (durations / MAX_DURATION).unsqueeze(-1)

        # Concat features: (batch, seq_len, embed_dim + 1)
        x = torch.cat([note_emb, dur_norm], dim=-1)

        # Permute for Conv1d: (batch, channels, seq_len)
        x = x.permute(0, 2, 1)

        # Apply convolutions
        x = self.conv_stack(x)  # (batch, conv_channels, seq_len)

        # Masked global mean pooling
        # mask shape: (batch, seq_len) → (batch, 1, seq_len)
        mask_expanded = mask.unsqueeze(1)
        x = x * mask_expanded  # Zero out padded positions
        # Sum over sequence dim, divide by number of real positions
        seq_sum = x.sum(dim=-1)  # (batch, conv_channels)
        lengths = mask.sum(dim=-1, keepdim=True).clamp(min=1.0)  # (batch, 1)
        pooled = seq_sum / lengths  # (batch, conv_channels)

        # MLP head → scalar
        score = self.head(pooled).squeeze(-1)  # (batch,)
        return score


def count_parameters(model: nn.Module) -> int:
    """Count total trainable parameters."""
    return sum(p.numel() for p in model.parameters() if p.requires_grad)


# ---------------------------------------------------------------------------
# GA Interface
# ---------------------------------------------------------------------------

def score_solo(
    sequence: List[List[int]],
    model_path: Union[str, Path] = None,
    device: str = None,
    _cached_model: dict = {},
) -> float:
    """
    Score a single solo sequence for use as a fitness function.

    This is the primary interface for the Genetic Algorithm.
    The model is loaded once and cached for subsequent calls.

    Args:
        sequence: List of [note, duration] pairs, e.g. [[3, 16], [7, 16], ...]
        model_path: Path to saved model checkpoint (.pt file).
                    Defaults to best_model.pt in this directory.
        device: 'cpu' or 'cuda'. If None, auto-selects cuda when available.

    Returns:
        float — predicted quality score (relative ordering is what matters).

    Usage in GA:
        individual._fitness = score_solo(individual.genome)
    """
    # Resolve default model path
    if model_path is None:
        model_path = Path(__file__).parent / "best_model.pt"
    model_path = Path(model_path)

    # Prefer CUDA for GA scoring when available.
    if device is None:
        device = "cuda" if torch.cuda.is_available() else "cpu"
    elif device == "cuda" and not torch.cuda.is_available():
        device = "cpu"

    # Cache key
    cache_key = f"{model_path}:{device}"

    # Load model once, cache for subsequent calls
    if cache_key not in _cached_model:
        model = SoloModel()
        checkpoint = torch.load(model_path, map_location=device, weights_only=False)
        model.load_state_dict(checkpoint["model_state_dict"])
        model.to(device)
        model.eval()
        _cached_model[cache_key] = model

    model = _cached_model[cache_key]

    # Prepare input tensors
    padded, real_len = pad_solo(sequence, MAX_SEQ_LEN)
    notes = torch.tensor([e[0] for e in padded], dtype=torch.long).unsqueeze(0)
    durations = torch.tensor([e[1] for e in padded], dtype=torch.float32).unsqueeze(0)
    mask_vals = [1.0] * real_len + [0.0] * (MAX_SEQ_LEN - real_len)
    mask = torch.tensor(mask_vals, dtype=torch.float32).unsqueeze(0)

    notes = notes.to(device)
    durations = durations.to(device)
    mask = mask.to(device)

    with torch.no_grad():
        score = model(notes, durations, mask)

    return float(score.item())
