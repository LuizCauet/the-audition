# Genetic algorithm that evolves 128-beat guitar-note sequences.
# The neural network in ../Neural Network/model.py is the fitness function.
# This file is intended to be imported and called by another script that
# decides what to do with the final scored population.

import math
import multiprocessing.pool as mpool
import os
import random
import sys
import time
import json
from pathlib import Path

neural_network_dir = Path(__file__).resolve().parents[1] / "Neural Network"
if str(neural_network_dir) not in sys.path:
    sys.path.insert(0, str(neural_network_dir))

from model import score_solo

elo_scores_path = neural_network_dir / "data" / "elo_scores.json"
solos_path = neural_network_dir / "data" / "solos.json"

with open (elo_scores_path) as file :
    sequence_scores = json.load(file)

with open (solos_path) as file :
    scored_sequences = json.load(file)

MAX_NOTE = 12
REST = 12
MAX_BEAT_LEN = 128
DURATION_CHOICES = (1, 2, 3, 4, 6, 8)
DURATION_WEIGHTS = (1472, 1820, 640, 1110, 48, 130)
POP_LIMIT = 100
MAX_GENERATION = 10
MUTATION_RATE = 0.05
OUTPUT_COUNT = 10
REST_CHANCE = 0.15

# Keys in fixed order so index == note value (0=Q, 1=W, ... 11=V)
_KEY_ORDER = ["Q", "W", "E", "R", "A", "S", "D", "F", "Z", "X", "C", "V"]
_KEY_TO_NOTE = {k: i for i, k in enumerate(_KEY_ORDER)}

# Valid successors in note-index space, translated from opponent.gd valid_move_map
VALID_MOVE_MAP = {
    _KEY_TO_NOTE[k]: [_KEY_TO_NOTE[v] for v in neighbors]
    for k, neighbors in {
        "Q": ["R", "D", "X"],
        "W": ["F", "Z", "C"],
        "E": ["A", "X", "V"],
        "R": ["Q", "S", "C"],
        "A": ["R", "D", "X"],
        "S": ["F", "Z", "C"],
        "D": ["A", "X", "V"],
        "F": ["Q", "S", "C"],
        "Z": ["R", "D", "X"],
        "X": ["F", "Z", "C"],
        "C": ["A", "X", "V"],
        "V": ["Q", "S", "C"],
    }.items()
}

# Valid starting keys (Q=0, W=1, E=2, R=3)
STARTING_KEYS = [0, 1, 2, 3]


def _prev_non_rest_note(genome, before_idx):
    """Return the last non-rest note index before position before_idx, or None."""
    for i in range(before_idx - 1, -1, -1):
        if genome[i][0] != REST:
            return genome[i][0]
    return None


def _valid_note_after(prev_note):
    """Return a random valid successor note, or a random non-rest note if no context."""
    if prev_note is None:
        return random.choice(STARTING_KEYS)
    return random.choice(VALID_MOVE_MAP[prev_note])


def _normalize_genome(genome):
    # Keep each event as integer [note, duration] data.
    return [[int(note), int(duration)] for note, duration in genome]


def _random_event(remaining_beats):
    # Make one short event that still fits in the remaining beats.
    return [random.randrange(MAX_NOTE), _choose_duration(remaining_beats)]


def _choose_duration(remaining_beats, preferred_duration=None):
    # Prefer a valid parent duration, otherwise sample from short training rhythms.
    valid_choices = [duration for duration in DURATION_CHOICES if duration <= remaining_beats]
    valid_weights = [
        weight
        for duration, weight in zip(DURATION_CHOICES, DURATION_WEIGHTS)
        if duration <= remaining_beats
    ]

    if preferred_duration in valid_choices:
        return preferred_duration

    return random.choices(valid_choices, weights=valid_weights, k=1)[0]


def format_sequence(genome):
    # Match the existing plain-text sequence file format.
    return "[" + ", ".join(f"({note},{duration})" for note, duration in genome) + "]"


def write_sequences(path, individuals, limit=OUTPUT_COUNT):
    # Save the top sequences as one sequence per line.
    lines = [format_sequence(individual.genome) for individual in individuals[:limit]]
    path.write_text("\n".join(lines) + ("\n" if lines else ""))


def top_individuals(population, limit=OUTPUT_COUNT):
    # Return the highest-scoring individuals in descending fitness order.
    return sorted(population, key=Individual.fitness, reverse=True)[:limit]


def best_individual(population):
    # Return the single highest-scoring individual from the population.
    return top_individuals(population, limit=1)[0]


class Individual_Seq(object):
    # Store one candidate melody and its cached fitness score.
    __slots__ = ["genome", "_fitness"]

    def __init__(self, genome):
        # Normalize the genome and clear any old fitness value.
        self.genome = _normalize_genome(genome)
        self._fitness = None

    def mutate(self, genome, constrained=True):
        # Copy genome so we don't modify the parent
        new_genome = _normalize_genome(genome)

        # If genome is empty, returns
        if len(new_genome) == 0:
            return new_genome

        # Chooses mutation type
        mutation_type = random.choice(["random_note", "swap"])

        # Change a random note (keeps the rhythm but changes the melody)
        if mutation_type == "random_note":
            idx = random.randrange(len(new_genome))
            if random.random() < REST_CHANCE:
                new_genome[idx][0] = REST
            elif constrained:
                # In constrained mode, pick a valid successor of the previous non-rest note.
                prev = _prev_non_rest_note(new_genome, idx)
                new_genome[idx][0] = _valid_note_after(prev)
            else:
                new_genome[idx][0] = random.randrange(MAX_NOTE)

        # Swap two notes, preserves the rhythm but changes note order
        elif mutation_type == "swap" and len(new_genome) > 1:
            i, j = random.sample(range(len(new_genome)), 2)
            new_genome[i][0], new_genome[j][0] = new_genome[j][0], new_genome[i][0]

        return new_genome
                    
    def get_rated_solo(population):
        highest_fitness = max(sequence_scores, key = lambda individual: sequence_scores[individual])
        if scored_sequences[highest_fitness] not in population:
            rated_sequence = (scored_sequences[highest_fitness])
            del scored_sequences[highest_fitness]
            del sequence_scores[highest_fitness]
        return Individual_Seq(rated_sequence)
    
    def generate_children(self, other, constrained=True):
        new_genome = []
        total_beats = 0
        x_self = 0
        x_other = 0
        while total_beats < MAX_BEAT_LEN:
            remaining = MAX_BEAT_LEN - total_beats
            if total_beats < MAX_BEAT_LEN / 2:
                chosen_parent = self
                x = x_self
            else:
                chosen_parent = other
                x = x_other

            if x < len(chosen_parent.genome):
                chosen_note = chosen_parent.genome[x][0]
                chosen_len = min(chosen_parent.genome[x][1], remaining)
                if chosen_len <= 0:
                    chosen_len = _choose_duration(remaining)
            else:
                if random.random() < REST_CHANCE:
                    chosen_note = REST
                else:
                    chosen_note = random.randrange(MAX_NOTE)
                chosen_len = _choose_duration(remaining)

            # Enforce valid_move_map only in constrained mode.
            if constrained and chosen_note != REST:
                prev = _prev_non_rest_note(new_genome, len(new_genome))
                if prev is not None and chosen_note not in VALID_MOVE_MAP[prev]:
                    chosen_note = random.choice(VALID_MOVE_MAP[prev])

            new_genome.append([chosen_note, chosen_len])
            total_beats += chosen_len

            if total_beats <= MAX_BEAT_LEN / 2:
                x_self += 1
            else:
                x_other += 1

        if random.random() < MUTATION_RATE:
            return Individual_Seq(self.mutate(new_genome, constrained=constrained))

        return Individual_Seq(new_genome)
    def fitness(self):
        # Return the cached score and fail loudly if it was never computed.
        if self._fitness is None:
            raise ValueError("Fitness has not been calculated for this individual.")
        return self._fitness

    def calculate_fitness(self):
        # Score the genome with the neural network and cache the result.
        self._fitness = score_solo(self.genome)
        return self

    def print_seq(self):
        # Print the current genome for quick debugging.
        print(self.genome)

    @classmethod
    def empty_individual(cls):
        # Allow an empty starter sequence in the initial population.
        return cls([])

    @classmethod
    def random_individual(cls, starting_key=None, constrained=True):
        # Create a random sequence that sums to exactly 128 beats.
        # In constrained mode, non-rest transitions follow VALID_MOVE_MAP.
        genome = []
        total_beats = 0

        if starting_key is None:
            starting_key = random.choice(STARTING_KEYS)
        current_note = starting_key

        while total_beats < MAX_BEAT_LEN:
            remaining = MAX_BEAT_LEN - total_beats
            if constrained and random.random() < REST_CHANCE:
                chosen_note = REST
                # current_note unchanged: rest preserves position in constrained mode.
            elif constrained:
                chosen_note = current_note
                current_note = random.choice(VALID_MOVE_MAP[current_note])
            else:
                if random.random() < REST_CHANCE:
                    chosen_note = REST
                else:
                    chosen_note = random.randrange(MAX_NOTE)
            chosen_len = _choose_duration(remaining)
            genome.append([chosen_note, chosen_len])
            total_beats += chosen_len

        return cls(genome)


def generate_successors(population, generation, constrained=True):
    # Breed the next generation from the scored population.
    if not population:
        return []

    ranked_population = sorted(
        population,
        key=lambda individual: individual.fitness(),
        reverse=True,
    )

    split_index = int(math.ceil(len(ranked_population) / 2))
    fit_parents = ranked_population[:split_index]
    population_copy = ranked_population[split_index:]

    results = []
    while len(results) < len(population):
        parent1 = random.choice(fit_parents)

        if generation <= 5 or not population_copy:
            parent_pool = fit_parents
        else:
            parent_pool = population_copy

        parent2 = random.choice(parent_pool)
        if parent_pool is fit_parents and len(parent_pool) > 1:
            while parent2 is parent1:
                parent2 = random.choice(parent_pool)

        results.append(parent1.generate_children(parent2, constrained=constrained))

    return results


Individual = Individual_Seq


def _write_best_genome_json(best, starting_key, filename="best_genome_constrained.json"):
    """Save the best individual's genome to output/<filename> for Godot to load."""
    output_dir = Path(__file__).resolve().parent / "output"
    output_dir.mkdir(exist_ok=True)
    data = {"starting_key": starting_key, "genome": best.genome}
    out_path = output_dir / filename
    with open(out_path, "w") as f:
        json.dump(data, f)
    print(f"Saved best genome to {out_path}")


def ga(starting_key=None, constrained=True):
    # Run the full GA loop and return the final scored population.
    # starting_key: int 0-3 (Q/W/E/R). None = random each individual.
    # constrained: True enforces valid_move_map transitions, False does not.
    if starting_key is None:
        starting_key = random.choice(STARTING_KEYS)
    mode_name = "constrained" if constrained else "unconstrained"
    print(f"Mode: {mode_name}")
    print(f"Starting key: {_KEY_ORDER[starting_key]} (note index {starting_key})")

    cpu_count = os.cpu_count() or 1
    if POP_LIMIT % cpu_count != 0:
        print("It's ideal if pop_limit divides evenly into", cpu_count, "batches.")
    batch_size = int(math.ceil(POP_LIMIT / cpu_count))

    with mpool.ThreadPool(processes=cpu_count) as pool:
        init_time = time.time()
        population = []
        rated_count = min(math.floor(POP_LIMIT / 2), len(sequence_scores))
        for x in range(rated_count):
            population.append(Individual.get_rated_solo(population))

        while len(population) < POP_LIMIT:
            population.append(Individual.random_individual(starting_key, constrained=constrained))
        population = pool.map(Individual.calculate_fitness, population, batch_size)
        init_done = time.time()
        print("Created and calculated initial population statistics in:", init_done - init_time, "seconds")

        generation = 0
        start = time.time()
        print("Use ctrl-c to terminate this loop manually.")
        try:
            while generation < MAX_GENERATION:
                now = time.time()
                if generation > 0:
                    best = max(population, key=Individual.fitness)
                    print("Generation:", generation)
                    print("Max fitness:", best.fitness())
                    print("Average generation time:", (now - start) / generation)
                    print("Net time:", now - start)

                generation += 1
                next_population = generate_successors(population, generation, constrained=constrained)
                gendone = time.time()
                print("Generated successors in:", gendone - now, "seconds")

                next_population = pool.map(Individual.calculate_fitness, next_population, batch_size)
                popdone = time.time()
                print("Calculated fitnesses in:", popdone - gendone, "seconds")
                population = next_population
        except KeyboardInterrupt:
            pass

    return population, starting_key


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description="Evolve guitar solos with constrained or unconstrained GA.")
    parser.add_argument("--starting-key", type=int, choices=[0, 1, 2, 3], default=None,
                        help="Starting key index: 0=Q 1=W 2=E 3=R (default: random)")
    parser.add_argument("--mode", choices=["constrained", "unconstrained"], default="constrained",
                        help="GA mode: constrained follows valid_move_map; unconstrained ignores it")
    args = parser.parse_args()

    constrained = args.mode == "constrained"
    population, used_key = ga(starting_key=args.starting_key, constrained=constrained)
    best = best_individual(population)
    print("Best fitness:", best.fitness())
    print(format_sequence(best.genome))
    out_name = "best_genome_constrained.json" if constrained else "best_genome.json"
    _write_best_genome_json(best, used_key, filename=out_name)
