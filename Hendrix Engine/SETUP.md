

# Hendrix Engine — Environment Setup

The Hendrix Engine (Neural Network + Genetic Algorithm) runs in Python.
Follow these steps to set up your own local environment.

---

## Requirements

- **Python 3.13** (or 3.11/3.12)
  - Download: https://www.python.org/downloads/
  - During install, check **"Add Python to PATH"**

---

## Setup (Windows)

Open a terminal in this folder (`Hendrix Engine/`) and run:

```powershell
# 1. Create a virtual environment
python -m venv .venv

# 2. Activate it
.\.venv\Scripts\Activate.ps1

# 3. Install all dependencies
pip install -r requirements.txt
```

If you get a script execution policy error on step 2, run this first:
```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

---

## Setup (macOS / Linux)

```bash
# 1. Create a virtual environment
python3 -m venv .venv

# 2. Activate it
source .venv/bin/activate

# 3. Install all dependencies
pip install -r requirements.txt
```

---

## Running the Genetic Algorithm

With the venv active:

```powershell
cd "Genetic Algorithm"
python genetic_algorithm.py
```

Or without activating:

```powershell
# Windows
.\.venv\Scripts\python.exe "Genetic Algorithm\genetic_algorithm.py"

# macOS / Linux
./.venv/bin/python "Genetic Algorithm/genetic_algorithm.py"
```

---

## Training the Neural Network

With the venv active:

```powershell
cd "Neural Network"

# Phase 1 — regression training
python train_regression.py --data-dir data/ --epochs 500 --seed 42

# Phase 2 — pairwise fine-tuning (run after regression)
python train_pairwise.py --model-path best_model.pt --data-dir data/ --epochs 20

# Evaluate
python evaluate.py --model-path best_model_pairwise.pt --data-dir data/
```

---

## Project Structure

```
Hendrix Engine/
├── requirements.txt          # Python dependencies
├── SETUP.md                  # This file
├── Neural Network/
│   ├── model.py              # SoloModel architecture + score_solo() GA interface
│   ├── train_regression.py   # Phase 1 MSE training
│   ├── train_pairwise.py     # Phase 2 pairwise ranking fine-tuning
│   ├── evaluate.py           # Evaluation with Spearman correlation + scatter plot
│   ├── dataset.py            # PyTorch Dataset classes
│   ├── utils.py              # Constants, data loading, metrics
│   ├── best_model.pt         # Saved regression checkpoint
│   ├── best_model_pairwise.pt# Saved pairwise fine-tuned checkpoint (used by GA)
│   └── data/
│       ├── solos.json        # Training solos (note/duration sequences)
│       └── elo_scores.json   # Normalized Elo scores [0, 1] per solo
└── Genetic Algorithm/
    └── genetic_algorithm.py  # GA that evolves solos using the neural network
```
