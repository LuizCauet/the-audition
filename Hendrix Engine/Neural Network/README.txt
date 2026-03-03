================================================================================
  SOLO TASTE MODEL — Hendrix Engine Neural Network
================================================================================

A lightweight 1D CNN that learns to score guitar solos based on human Elo
ratings. Used as the fitness function for the Genetic Algorithm.

--------------------------------------------------------------------------------
  OVERVIEW
--------------------------------------------------------------------------------

The model learns a function:

    f(solo sequence) → quality score

Training is done in two phases:

    Phase 1 — Regression:  minimize MSE against normalized Elo scores
    Phase 2 — Ranking:     fine-tune with pairwise BCE loss (optional)

The final model should be consumed by the Genetic Algorithm via score_solo(), which
returns a float representing the predicted quality of any solo.

--------------------------------------------------------------------------------
  FILE STRUCTURE
--------------------------------------------------------------------------------

  Neural Network/
  │
  ├── data/
  │   ├── solos.json          Solo sequences (Training Data)
  │   └── elo_scores.json     Normalized Elo scores for each solo [0, 1]
  │
  ├── model.py                SoloModel architecture + score_solo() GA interface
  ├── dataset.py              SoloRegressionDataset + SoloPairwiseDataset
  ├── utils.py                Data loading, padding, seeding, metrics
  ├── train_regression.py     Phase 1: MSE regression training
  ├── train_pairwise.py       Phase 2: Pairwise ranking fine-tuning
  └── evaluate.py             Full evaluation with Spearman, top-k, rank diffs

  Saved model checkpoints (generated after training):
  ├── best_model.pt           Best regression model (by validation loss)
  └── best_model_pairwise.pt  Fine-tuned model after pairwise training

--------------------------------------------------------------------------------
  DATA FORMAT
--------------------------------------------------------------------------------

  solos.json
  ----------
  {
    "solo_id": [
      [note, duration],
      [note, duration],
      ...
    ]
  }

  note:     integer   0-11 = pitch class, 12 = rest
  duration: integer   beat duration (all durations must sum to 128)

  elo_scores.json
  ---------------
  {
    "solo_id": 0.734
  }

  Values must be normalized to [0, 1]. Every solo_id in solos.json must
  have a corresponding entry in elo_scores.json.

--------------------------------------------------------------------------------
  MODEL ARCHITECTURE
--------------------------------------------------------------------------------

  Embedding(13 notes → 16 dims)   +   duration / 128.0
  ↓
  Concat features  →  (batch, seq=128, channels=17)
  Permute          →  (batch, channels=17, seq=128)
  ↓
  Conv1d(17 → 64, kernel=5)  →  ReLU  →  Dropout(0.1)
  Conv1d(64 → 64, kernel=5)  →  ReLU  →  Dropout(0.1)
  Conv1d(64 → 64, kernel=3)  →  ReLU
  ↓
  Masked global mean pooling  (padding positions excluded)
  ↓
  Linear(64 → 64)  →  ReLU  →  Dropout(0.2)
  Linear(64 → 1)   →  scalar score

  Total parameters: ~42,800

--------------------------------------------------------------------------------
  QUICKSTART
--------------------------------------------------------------------------------

  Requirements:
    pip install torch scipy numpy

  1. Add training data to data/solos.json and data/elo_scores.json.

  2. Run Phase 1 — Regression training:
       python train_regression.py --data-dir data/ --epochs 500 --seed 42

  3. Check results:
       python evaluate.py --model-path best_model.pt --data-dir data/

     Target: Spearman correlation > 0.80

  4. (Optional) Phase 2 — Pairwise fine-tuning:
       python train_pairwise.py --model-path best_model.pt --data-dir data/

  5. Re-evaluate after fine-tuning:
       python evaluate.py --model-path best_model_pairwise.pt --data-dir data/

--------------------------------------------------------------------------------
  TRAINING FLAGS
--------------------------------------------------------------------------------

  train_regression.py
    --data-dir      Path to data directory         (default: data/)
    --epochs        Max training epochs             (default: 500)
    --batch-size    Batch size                      (default: 32)
    --lr            Learning rate                   (default: 0.001)
    --weight-decay  AdamW weight decay              (default: 0.0001)
    --patience      Early stopping patience         (default: 50)
    --seed          Random seed                     (default: 42)
    --save-path     Output checkpoint filename      (default: best_model.pt)

  train_pairwise.py
    --model-path    Checkpoint to fine-tune from    (default: best_model.pt)
    --data-dir      Path to data directory         (default: data/)
    --epochs        Fine-tuning epochs (10-30)      (default: 20)
    --lr            Learning rate (keep small)      (default: 0.0001)
    --num-pairs     Pairs sampled per epoch         (default: 2000)
    --save-path     Output checkpoint filename      (default: best_model_pairwise.pt)

  evaluate.py
    --model-path    Checkpoint to evaluate          (default: best_model.pt)
    --data-dir      Path to data directory         (default: data/)
    --top-k         Top-k overlap to report         (default: 10)

--------------------------------------------------------------------------------
  GENETIC ALGORITHM INTEGRATION
--------------------------------------------------------------------------------

  The score_solo() function in model.py is the bridge to the Genetic Algorithm.
  It loads the model once (cached), then scores any solo on demand.

  Usage in genetic_algorithm.py:

    from model import score_solo

    # Inside Individual_Seq.calculate_fitness():
    self._fitness = score_solo(self.genome)

    # genome is already in the correct format: [[note, duration], ...]

  The function returns a raw float. Relative ordering is what matters —
  the absolute scale is irrelevant for GA selection.

  The model path defaults to best_model.pt in this directory.
  To use the pairwise fine-tuned model:

    score = score_solo(genome, model_path="best_model_pairwise.pt")

--------------------------------------------------------------------------------
  VALIDATION CHECKLIST (before GA integration)
--------------------------------------------------------------------------------

  [ ] Spearman correlation > 0.80
  [ ] Top-10 overlap with Elo: at least 6/10
  [ ] Predictions stable across multiple runs (check with different seeds)
  [ ] No obvious overfitting (val MSE should track train MSE)

  If Spearman < 0.75:
    - Gather more training data (target: 400 solos)
    - Increase training epochs
    - Reduce model size further if overfitting

--------------------------------------------------------------------------------
  REGULARIZATION
--------------------------------------------------------------------------------

  The model uses three forms of regularization to prevent overfitting:

    Dropout(0.1)    — Applied after each convolutional layer
    Dropout(0.2)    — Applied in the MLP head
    Weight decay    — L2 penalty via AdamW (default: 1e-4)
    Early stopping  — Training stops when validation loss stops improving

  With only 400 training solos these are critical. Do not disable them.

--------------------------------------------------------------------------------
  NOTES
--------------------------------------------------------------------------------

  - note index 12 extends the GA's 0-11 range to include rests.
    The Embedding layer handles all 13 values (0-12).

  - Duration normalization happens inside the model (divide by 128.0),
    not in the dataset. The dataset stores raw integer durations.

  - The pairwise dataset samples fresh random pairs each __getitem__ call,
    so every epoch sees a different set of pairs. This avoids storing all
    ~80,000 possible pairs from 400 solos.

  - The scatter plot in evaluate.py requires matplotlib (optional):
      pip install matplotlib
    The script runs normally without it.
