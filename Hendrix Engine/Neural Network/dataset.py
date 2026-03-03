"""
Dataset classes for the Solo Taste Model.

- SoloRegressionDataset: returns (notes, durations, mask, target) for MSE training.
- SoloPairwiseDataset:   returns paired solos + label for ranking fine-tuning.
"""

import random
from typing import Dict, List

import numpy as np
import torch
from torch.utils.data import Dataset

from utils import MAX_SEQ_LEN, pad_solo


class SoloRegressionDataset(Dataset):
    """
    Dataset for regression training against Elo scores.

    Each item returns:
        notes:     LongTensor  (128,)  — note indices 0-12
        durations: FloatTensor (128,)  — raw integer durations (normalized in model)
        mask:      FloatTensor (128,)  — 1.0 for real events, 0.0 for padding
        target:    FloatTensor scalar  — normalized Elo score
    """

    def __init__(self, solos: Dict[str, List], elos: Dict[str, float],
                 max_len: int = MAX_SEQ_LEN):
        """
        Args:
            solos: {solo_id: [[note, duration], ...]}
            elos:  {solo_id: float}
            max_len: Pad/truncate sequences to this length.
        """
        # Sort IDs for deterministic ordering
        self.solo_ids = sorted(solos.keys())
        self.max_len = max_len

        self.notes_list = []
        self.durations_list = []
        self.masks_list = []
        self.targets = []

        for sid in self.solo_ids:
            events = solos[sid]
            padded, real_len = pad_solo(events, max_len)

            notes = [e[0] for e in padded]
            durations = [e[1] for e in padded]
            mask = [1.0] * real_len + [0.0] * (max_len - real_len)

            self.notes_list.append(torch.tensor(notes, dtype=torch.long))
            self.durations_list.append(torch.tensor(durations, dtype=torch.float32))
            self.masks_list.append(torch.tensor(mask, dtype=torch.float32))
            self.targets.append(torch.tensor(elos[sid], dtype=torch.float32))

    def __len__(self) -> int:
        return len(self.solo_ids)

    def __getitem__(self, idx):
        return (
            self.notes_list[idx],
            self.durations_list[idx],
            self.masks_list[idx],
            self.targets[idx],
        )

    def get_solo_ids(self) -> List[str]:
        """Return the ordered list of solo IDs."""
        return list(self.solo_ids)


class SoloPairwiseDataset(Dataset):
    """
    Dataset for pairwise ranking fine-tuning.

    Dynamically samples random pairs each access so that new pairs
    are generated every epoch without storing all O(n^2) combinations.

    Each item returns:
        notes_a, durations_a, mask_a:  solo A tensors
        notes_b, durations_b, mask_b:  solo B tensors
        label:  FloatTensor scalar — 1.0 if A is better than B, else 0.0
    """

    def __init__(self, solos: Dict[str, List], elos: Dict[str, float],
                 num_pairs: int = 2000, max_len: int = MAX_SEQ_LEN):
        """
        Args:
            solos:     {solo_id: [[note, duration], ...]}
            elos:      {solo_id: float}
            num_pairs: Number of pairs per "epoch" (length of dataset).
            max_len:   Pad/truncate sequences to this length.
        """
        self.num_pairs = num_pairs
        self.max_len = max_len

        # Build the underlying regression dataset for easy tensor access
        self.regression_ds = SoloRegressionDataset(solos, elos, max_len)
        self.elos_array = np.array(
            [elos[sid] for sid in self.regression_ds.solo_ids]
        )
        self.n = len(self.regression_ds)

    def __len__(self) -> int:
        return self.num_pairs

    def __getitem__(self, idx):
        # Sample two distinct random solos
        i = random.randint(0, self.n - 1)
        j = random.randint(0, self.n - 2)
        if j >= i:
            j += 1  # Ensures j != i

        notes_a, dur_a, mask_a, _ = self.regression_ds[i]
        notes_b, dur_b, mask_b, _ = self.regression_ds[j]

        # Label: 1 if solo A has higher Elo than solo B
        label = torch.tensor(
            1.0 if self.elos_array[i] > self.elos_array[j] else 0.0,
            dtype=torch.float32,
        )

        return notes_a, dur_a, mask_a, notes_b, dur_b, mask_b, label
