# Hendrix Engine Setup Guide

This folder contains the two parts needed to generate guitar-note sequences:

- `Neural Network/` scores sequences with a trained PyTorch model.
- `Genetic Algorithm/` evolves new sequences.

The normal workflow is:

1. Install Python dependencies.
2. Make sure the trained model checkpoint exists.
3. Run either the direct GA script or the helper script.
4. Read the printed solo or the generated output file.

## Folder Layout

```text
Hendrix Engine/
├── README.MD
├── Genetic Algorithm/
│   ├── genetic_algorithm.py
│   ├── generate-10.py
│   ├── generated-sequences.txt
│   ├── generated_sequences.txt
│   └── new_sequences.txt
└── Neural Network/
    ├── model.py
    ├── best_model.pt
    ├── best_model_pairwise.pt
    └── data/
```

## Requirements

- Python 3.9+
- `pip`
- PyTorch
- NumPy
- SciPy

Install the required packages:

```bash
pip install torch numpy scipy
```

If you want to evaluate or retrain the neural model later, the same environment can be reused.

## Before You Run It

Make sure these files already exist:

- `Hendrix Engine/Neural Network/best_model.pt`
- `Hendrix Engine/Genetic Algorithm/genetic_algorithm.py`

`best_model.pt` is the checkpoint the genetic algorithm uses by default when it calls `score_solo()` from `Neural Network/model.py`.

## Generate Sequences

From the repository root, run:

```bash
python3 "Hendrix Engine/Genetic Algorithm/generate-10.py"
```

This helper script:

- Calls the reusable GA in `Genetic Algorithm/genetic_algorithm.py`.
- Creates a population of random 128-step note sequences.
- Scores each sequence with the trained neural network.
- Breeds and mutates sequences for several generations.
- Saves the top 10 sequences to `Hendrix Engine/Genetic Algorithm/generated-sequences.txt`.

## Print One Solo

From the repository root, run:

```bash
python3 "Hendrix Engine/Genetic Algorithm/genetic_algorithm.py"
```

This direct run:

- Creates a population of random 128-step note sequences.
- Scores each sequence with the trained neural network.
- Breeds and mutates sequences for several generations.
- Prints the single best solo to the terminal when the run finishes.

## Output Format

The output file contains one sequence per line.

Example:

```text
[(3,2), (3,4), (7,1), (10,2)]
```

Each pair is:

- `note`: integer pitch class from `0` to `11`
- `duration`: short note length in beats

Each full sequence always sums to `128` beats.

## Important Files

- `Genetic Algorithm/genetic_algorithm.py`
  - Reusable GA module that can also print the single best solo when run directly.
- `Genetic Algorithm/generate-10.py`
  - Small runner script that calls the GA and writes 10 results to a text file.
- `Genetic Algorithm/generated-sequences.txt`
  - Current output file for the latest GA run.
- `Neural Network/model.py`
  - Defines the neural network and the `score_solo()` function.
- `Neural Network/best_model.pt`
  - Default trained checkpoint used for scoring.

## If You Need To Retrain The Model

The repository already includes model training scripts in `Neural Network/`, but retraining is optional if `best_model.pt` is already present.

Typical training flow:

```bash
cd "Hendrix Engine/Neural Network"
python3 train_regression.py --data-dir data/
python3 evaluate.py --model-path best_model.pt --data-dir data/
```

After retraining, the GA will automatically use the updated `best_model.pt`.

## Troubleshooting

If `torch` is missing:

```bash
pip install torch
```

If the script says it cannot find the model file:

- Check that `Hendrix Engine/Neural Network/best_model.pt` exists.
- Do not rename the `Neural Network` folder unless you also update the import path logic in `genetic_algorithm.py`.

If sequence generation runs but outputs look wrong:

- Delete or ignore older files like `generated_sequences.txt` and `new_sequences.txt`.
- Use `generated-sequences.txt` as the current output file.

If you want a different number of results or generations:

- Edit the constants near the top of `Genetic Algorithm/genetic_algorithm.py`.
- The main ones are `POP_LIMIT`, `MAX_GENERATION`, and `OUTPUT_COUNT`.
