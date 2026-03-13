from pathlib import Path

from genetic_algorithm import ga, top_individuals, write_sequences


OUTPUT_PATH = Path(__file__).resolve().parent / "generated-sequences.txt"


def main():
    population = ga()
    best_sequences = top_individuals(population, limit=10)
    write_sequences(OUTPUT_PATH, best_sequences, limit=10)
    print(f"Wrote {len(best_sequences)} sequences to {OUTPUT_PATH}")


if __name__ == "__main__":
    main()
