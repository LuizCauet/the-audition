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
import math
from pathlib import Path

neural_network_dir = Path(__file__).resolve().parents[1] / "Neural Network"
if str(neural_network_dir) not in sys.path:
    sys.path.insert(0, str(neural_network_dir))

from model import score_solo

max_note = 12
max_beat_len = 128

class Individual_Seq(object):
    # Store one candidate melody and its cached fitness score.
    __slots__ = ["genome", "_fitness"]

    def __init__(self, genome):
        # Normalize the genome and clear any old fitness value.
        self.genome = _normalize_genome(genome)
        self._fitness = None

    def mutate(self, genome):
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
            new_genome[idx][0] = random.randrange(MAX_NOTE)

        # Swap two notes, preserves the rhythm but changes note order
        elif mutation_type == "swap" and len(new_genome) > 1:
            i, j = random.sample(range(len(new_genome)), 2)
            new_genome[i][0], new_genome[j][0] = new_genome[j][0], new_genome[i][0]

        return new_genome
                    
    def generate_children(self, other):
        new_genome = []
        total_beats = 0
        x = 0
        while total_beats < MAX_BEAT_LEN:
            chosen_parent = random.choice((self, other))
            remaining = MAX_BEAT_LEN - total_beats
            if x < len(chosen_parent.genome):
                chosen_note = chosen_parent.genome[x][0]
                chosen_len = min(chosen_parent.genome[x][1], remaining)
                if chosen_len <= 0:
                    chosen_len = random.randint(1, min(remaining, 16))
            else:
                chosen_note = random.randrange(MAX_NOTE)
                chosen_len = random.randint(1, min(remaining, 16))
            new_genome.append([chosen_note, chosen_len])
            total_beats += chosen_len
            x += 1

        if random.random() < MUTATION_RATE:
            return Individual_Seq(self.mutate(new_genome))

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
    def random_individual(cls):
        # Create a random sequence that sums to exactly 128 beats.
        genome = []
        total_beats = 0

        while total_beats < MAX_BEAT_LEN:
            remaining = MAX_BEAT_LEN - total_beats
            chosen_note = random.randrange(MAX_NOTE)
            chosen_len = random.randint(1, min(remaining, 16))
            genome.append([chosen_note, chosen_len])
            total_beats += chosen_len

        return cls(genome)


def generate_successors(population, generation):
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

        results.append(parent1.generate_children(parent2))

    return results


Individual = Individual_Seq


def ga():
    # STUDENT Feel free to play with this parameter
    pop_limit = 480
    # Code to parallelize some computations
    batches = os.cpu_count()
    if pop_limit % batches != 0:
        print("It's ideal if pop_limit divides evenly into " + str(batches) + " batches.")
    batch_size = int(math.ceil(pop_limit / batches))
    with mpool.ThreadPool(processes=os.cpu_count()) as pool:
        init_time = time.time()
        # STUDENT (Optional) change population initialization
        population = [Individual.random_individual() if random.random() < 0.9
                      else Individual.empty_individual()
                      for _g in range(pop_limit)]
        # But leave this line alone; we have to reassign to population because we get a new population that has more cached stuff in it.
        population = pool.map(Individual.calculate_fitness,
                              population,
                              batch_size)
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
                next_population = generate_successors(population, generation)
                gendone = time.time()
                print("Generated successors in:", gendone - now, "seconds")

                next_population = pool.map(Individual.calculate_fitness, next_population, batch_size)
                popdone = time.time()
                print("Calculated fitnesses in:", popdone - gendone, "seconds")
                population = next_population
        except KeyboardInterrupt:
            pass

    return population


if __name__ == "__main__":
    final_gen = sorted(ga(), key=Individual.fitness, reverse=True)
    best = final_gen[0]
    print("Best fitness: " + str(best.fitness()))
    print("Best genome:", best.genome)
