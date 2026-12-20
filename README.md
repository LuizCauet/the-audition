<img width="4200" height="700" alt="wide_banner" src="https://github.com/user-attachments/assets/749ee9b8-cb12-424e-a7f5-b5e8bb7dcd8a" />


The Audition is a music-based psychological horror game where you participate in a deadly contest to become the world’s next SUPERSTAR. 

You must navigate through a cruel and unforgiving industrialized dystopian world to survive. You’ve always dreamed of making it big in the music industry and your passion drives you, but passion alone will not please the investors. As you navigate the world, you will be faced with questions you cannot answer, but diligence is rewarded, and nothing is a coincidence. 

Becoming the world's next SUPERSTAR is no easy task. To achieve your dreams, you must prove you are worthy in a 1v1 guitar duel. Use your keyboard's rows as guitar strings, freestyle a performance to show that you are a valuable asset, and endure the investor's mysterious criteria for success.

> **Hendrix Engine ML code**  
> Start with the [PyTorch model](Hendrix%20Engine/Neural%20Network/model.py) that scores each solo. See how we [trained it on Elo ratings](Hendrix%20Engine/Neural%20Network/train_regression.py), [fine-tuned it on pairs of solos](Hendrix%20Engine/Neural%20Network/train_pairwise.py) and [used it in the genetic algorithm](Hendrix%20Engine/Genetic%20Algorithm/genetic_algorithm.py).

[View on itch.io](https://bhranthrok.itch.io/the-audition-v0) · [Watch the Hendrix Engine demo](https://youtu.be/Rl3XyJPOzEw) · [Read the case study](https://luizblum.com/#project/audition)



# Hendrix Engine

## The problem

Our fictional investors would take a catchy hook over a flashy guitar solo. We wanted the player’s rival to improvise the kind of music they thought would sell. How could we teach a computer to share their taste?

### My role

I led the 13-person team behind The Audition and programmed gameplay for the Windows demo. While developing the game in one class, I pitched the Hendrix Engine as our Game AI final project. I led the four-person engine team and co-designed the entire pipeline with Vivian Kim, William Liu and Elijah Martiniano. I also trained the PyTorch network that scores each solo.

## Features

- The Hendrix Engine generates a new guitar solo for the opponent during each duel.
- The opponent plays in the same key and scale as the player and follows the game’s note transition rules.
- A PyTorch neural network scores each candidate solo against the fictional investors’ musical preferences.
- A genetic algorithm combines high-scoring riffs and varies their pitches to create new solos that fit a 32-beat turn.

## Engine

Generate solos → Compare pairs → Calculate Elo ratings → Train the network → Evolve new solos

We used a language model to generate 100 guitar solos in the form of sequences of notes and rests, each with a specified duration. The four of us listened to pairs of solos and voted as the investors. Each vote updated the two solos’ Elo ratings. We used a convolutional neural network to predict those ratings from note pitches and durations. The network serves as the genetic algorithm’s fitness function. It scores each solo so the algorithm can select the top half as parents for the next generation.

## Results

We made 768 head-to-head comparisons. On 20 held-out solos, the model’s ranking had a Spearman correlation of 0.81 with our Elo ranking.

## Notable technical decisions

### Define what the investors would buy

Before voting, we agreed to reward simple melodies, repeated motifs with small surprises and a clear ending. We marked down flashy runs and unresolved tension. Those choices shaped the training data and, ultimately, the riffs our opponent plays.

### Fit every solo into one turn

A turn lasts 128 time steps. Four long notes can fill the same turn as dozens of short ones. I padded the sequences to a common length and masked the padding so only the music contributes to the network’s score.

### Preserve a riff’s rhythm

Mixing individual notes from two parents often produced frantic solos. We got more recognizable melodies by splicing the parents at a single point. Mutations change or swap pitches while keeping the rhythm intact.

![Hendrix voting dashboard showing 100 solos and 768 comparisons](https://luizblum.com/assets/The%20Audition/Hendrix-Rankings.png)

**The voting dashboard.** We used it to track each solo’s Elo rating, wins, losses and number of comparisons.

## Screenshots

<p align="center"><a href="https://luizblum.com/assets/The%20Audition/spotlight.png"><img src="https://luizblum.com/assets/The%20Audition/spotlight.png" width="48%" alt="The guitar duel under purple stage lights"></a></p>

| [![A dimly lit brick corridor](https://luizblum.com/assets/The%20Audition/corridor.png)](https://luizblum.com/assets/The%20Audition/corridor.png) | [![A workstation lit in green](https://luizblum.com/assets/The%20Audition/workstation.png)](https://luizblum.com/assets/The%20Audition/workstation.png) |
|---|---|
| [![The audition sign-in screen](https://luizblum.com/assets/The%20Audition/sign-in.png)](https://luizblum.com/assets/The%20Audition/sign-in.png) | [![The terminal asks, “Aren’t you excited?”](https://luizblum.com/assets/The%20Audition/dialogue.png)](https://luizblum.com/assets/The%20Audition/dialogue.png) |
| [![A stage feed on the monitor](https://luizblum.com/assets/The%20Audition/monitor.png)](https://luizblum.com/assets/The%20Audition/monitor.png) | [![The crowd silhouetted in red](https://luizblum.com/assets/The%20Audition/audience.png)](https://luizblum.com/assets/The%20Audition/audience.png) |

## Credits

### Creative Director
Eri Foulds
### Project Lead
Luiz Blum
### Project Manager 
Aaron Spalding
### Software Development 
Luiz Blum, Aaron Spalding, Vivian Kim, William Liu, Elijah Martiniano
### UI/UX
Aaron Spalding, Luiz Blum
### Animations 
Duncan Moran, Alexander Boria
### 3D Modeling 
Eri Foulds, Siyan Li, Giselle Torres, Jessica Chen, Alexander Boria, Jesus Barrios
### 2D Illustration 
Eri Foulds, Jessica Chen, Vivian Kim
### Texturing
Sean Lee, Giselle Torres
### SFX
Luiz Blum, Vivian Kim, Jessica Chen
### Original Soundtrack
Luiz Blum
