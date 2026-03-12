import copy
import heapq
import multiprocessing.pool as mpool
import os
import random
import shutil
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
    __slots__ = ["genome", "_fitness"]

    def __init__(self, genome):
        self.genome = copy.deepcopy(genome)
        self._fitness = None

    def mutate(self, genome):

        # Copy genome so we don't modify the parent
        new_genome = copy.deepcopy(genome)

        # If genome is empty, returns
        if len(new_genome) == 0:
            return new_genome
        
        # Chooses mutation type
        mutation_type = random.choice(["random_note", "swap"])

        # Change a random note (keeps the rhythm but changes the melody)
        if mutation_type == "random_note":
            idx = random.randrange(len(new_genome))
            new_note = random.randrange(0, max_note)

            new_genome[idx][0] = new_note

        # Swap two notes, preserves the notes, but changes their order
        elif mutation_type == "swap" and len(new_genome) > 1:

            i, j = random.sample(range(len(new_genome)), 2)

            new_genome[i][0], new_genome[j][0] = new_genome[j][0], new_genome[i][0]
        
        #TODO: Contstraints

        return new_genome
                    
    def generate_children(self, other):
        new_genome = copy.deepcopy(self.genome)
        genome_length = len(self.genome)
        total_beats = 0
        x = 0
        while total_beats < max_beat_len:
            #current Implementation:
            #chooses rand parent and appends element until 128 beats
            #or if seq doesn't reach 128 beats then appends random elements
            chosen_parent = random.choice((self,other))
            chosen_note = random.randrange(0,12)
            chosen_len = random.randrange(0,128)
            new_element = [chosen_note,chosen_len]

            if chosen_parent.genome[x]:
                chosen_note = chosen_parent.genome[x][0]
                chosen_len = chosen_parent.genome[x][1]
            else:
                chosen_note = random.randrange(0,12)
                chosen_len = random.randrange(0,128)
            new_element = [chosen_note,chosen_len]
            new_genome.append(new_element)
            total_beats += new_element[1]
            x += 1

        #TODO: Contstraints
        
        #mutation
        if random.random() < .40:
            return Individual_Seq(self.mutate(new_genome))
        
        return Individual_Seq(new_genome)

    def print_seq(self):
        print(self.genome)

    # These both start with every floor tile filled with Xs
    # STUDENT Feel free to change these
    @classmethod
    def empty_individual(cls):
        g = []
        return cls(g)

    @classmethod
    def random_individual(cls):
        g = []
        total_beats = 0

        while total_beats < max_beat_len:
            chosen_note = random.randrange(0,12)
            chosen_len = random.randrange(0,128)
            new_element = [chosen_note,chosen_len]

            while total_beats < max_beat_len:
                chosen_note = random.randrange(0,12)
                chosen_len = random.randrange(0,128)
                while total_beats + chosen_len > total_beats:
                    chosen_len = random.randrange(0,128)
                new_element = [chosen_note,chosen_len]
                g.append(new_element)
                total_beats += new_element[1]

        #TODO: Contstraints

        return cls(g)

# Inspired by https://www.researchgate.net/profile/Philippe_Pasquier/publication/220867545_Towards_a_Generic_Framework_for_Automated_Video_Game_Level_Creation/links/0912f510ac2bed57d1000000.pdf


def generate_successors(population, generation):
    # Return early so empty populations never hit sorting or random selection.
    if not population:
        return []

    # Rank a copy of the population from most fit to least fit.
    ranked_population = sorted(
        population,
        key=lambda individual: individual.fitness(),
        reverse=True,
    )

    # Split the ranked population so odd sizes keep a larger fit parent pool.
    split_index = int(math.ceil(len(ranked_population) / 2))
    fit_parents = ranked_population[:split_index]
    population_copy = ranked_population[split_index:]

    # Build the next generation until it matches the current population size.
    results = []
    while len(results) < len(population):
        # Parent 1 always comes from the fittest half of the population.
        parent1 = random.choice(fit_parents)

        # For generations 1-5 use only fit parents; after that mix in the
        # lower-fitness half unless the population is too small to provide one.
        if generation <= 5 or not population_copy:
            parent_pool = fit_parents
        else:
            parent_pool = population_copy

        # Choose Parent 2 from the active pool for this generation.
        parent2 = random.choice(parent_pool)

        # Avoid pairing an individual with itself when both parents come from
        # the same pool and there is another valid choice available.
        if parent_pool is fit_parents and len(parent_pool) > 1:
            while parent2 is parent1:
                parent2 = random.choice(parent_pool)

        # Delegate crossover and mutation to the individual implementation.
        results.append(parent1.generate_children(parent2))

    # Return a full successor population for the next GA generation.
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
    with mpool.Pool(processes=os.cpu_count()) as pool:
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
        max_generation = 10
        start = time.time()
        now = start
        print("Use ctrl-c to terminate this loop manually.")
        try:
            #while True:
            while generation < max_generation:
                now = time.time()
                # Print out statistics
                if generation > 0:
                    best = max(population, key=Individual.fitness)
                    print("Generation:", str(generation))
                    print("Max fitness:", str(best.fitness()))
                    print("Average generation time:", (now - start) / generation)
                    print("Net time:", now - start)
                    with open("levels/last.txt", 'w') as f:
                        for row in best.to_level():
                            f.write("".join(row) + "\n")
                generation += 1
                # STUDENT Determine stopping condition
                stop_condition = False
                if stop_condition:
                    break
                # STUDENT Also consider using FI-2POP as in the Sorenson & Pasquier paper
                gentime = time.time()
                next_population = generate_successors(population, generation)
                gendone = time.time()
                print("Generated successors in:", gendone - gentime, "seconds")
                # Calculate fitness in batches in parallel
                next_population = pool.map(Individual.calculate_fitness,
                                           next_population,
                                           batch_size)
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
    now = time.strftime("%m_%d_%H_%M_%S")
    # STUDENT You can change this if you want to blast out the whole generation, or ten random samples, or...
    for k in range(0, 10):
        with open("levels/" + now + "_" + str(k) + ".txt", 'w') as f:
            for row in final_gen[k].to_level():
                f.write("".join(row) + "\n")
