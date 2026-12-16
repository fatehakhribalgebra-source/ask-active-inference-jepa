# History: the path from 18 Nov to 16 Dec 2026

The path, in order. Each step says what we asked, what we found, and where it sent us. What did not work is explained
in [../mistakes_and_noise/README.md](../mistakes_and_noise/README.md) (cited here as *lesson n*). Steps whose code is not
in this repository are marked *(working repo)*; their code is on the branches of the working repository
`fatehakhribalgebra-source/ask-system2-hjepa`.

## Setting

H-JEPA (kevinghst/H-JEPA) is a frozen three-level world model of the MuJoCo ant. Level 1 predicts the next frames,
levels 2 and 3 predict further ahead with learned macro-actions, and a gradient planner drives the agent. That is
System 1. System 2 decides where to go, on top of it, without retraining it.

## Week 1 (18–20 Nov): from patterns to a map

- **18 Nov. Pattern-driven exploration.** Do structured patterns lifted into the latent explore better than shuffled
  ones? In AntMaze, FourRoom and Crafter: no separation. Paused after two days (*lesson 1*). *(working repo)*
- **19 Nov. Running H-JEPA here.** With one MuJoCo world per process (*lesson 4*), H-JEPA solved 9/13 as in its
  paper. Two facts about level 3 fixed the design: its macro-actions live on a LayerNorm shell (*lesson 2*), and it
  only reaches goals that are real encodings (*lesson 3*).
- **20 Nov. A renormalising generative model as level 3.** System 2 counts a discrete map of places from experience,
  plans over it, and hands H-JEPA the latent of a real example of the next place: **76.0 ± 4.2 %** on Visual AntMaze,
  50 tasks × 3 seeds, against the paper's 73.3 ± 3.5 % for its own planner. *(working repo, branch
  keeper-clean-repo-2026-12-12, `results/antmaze/`)*

## Week 2 (23–27 Nov): can the agent build its own map?

- **24–26 Nov. The map from play.** 8–9/13 after 25 exploration episodes, but the map was fragmented (*lesson 9*), and
  counting imagined transitions as experience made things worse three times (*lesson 8*).
- **27 Nov. Where the noise comes from.** Seeded and paired: System 2 82.1 ± 2.6 % vs the gradient planner
  56.4 ± 5.1 %. Rule from this day: maps must come from exploration, not from data splits. *(working repo)*
- **27 Nov – 1 Dec. FrankaKitchen.** Slow SVReg (a variance floor plus slowness) became the rule for every new world
  model; the sliced floor has a loophole at large width (*lesson 5*). *(working repo)*

## Week 3 (2–4 Dec): PointMaze and a place graph

- **2 Dec. The place-graph ladder** (PointMaze, Temporal Straightening build, 50 tasks): gradient planner alone 50 %,
  place graph 64 %, routes 76 %, merged places **82 %**. *(working repo)*
- **3 Dec.** A fast level over the lab latent lets plain steering solve 50/50 tasks. Its checkpoint
  (`checkpoints/pointmaze_top_down_levels/fast_K1_D384_lam30.pt`) is the walker of the three-ball game below.
- **4 Dec. Decisions.** System 2 learns only from its own play; places come from what the agent sees.

## Week 4 (7–12 Dec): Friston's games

- **8 Dec. The games engine.** An exact discrete active-inference engine (sophisticated expected free energy, Dirichlet
  learning, Bayesian model reduction) plays the T-maze and the three-ball game. Agents alone (64 games): three-ball rule
  found **64/64**, mean 17.1 trials (paper 19.4); T-maze with the cue known, food 0.95; with sophisticated learning,
  food rises from 0.56 to 0.84 over 32 trials. On the ant, cue known: food 6/6.
  [experiments/friston_games](../experiments/friston_games)
- **9 Dec.** A joint three-level ResNet model with good maps solved 0/50 with H-JEPA's planner (*lesson 6*).
- **11 Dec. Outcomes from vision.** The T-maze agents, with every outcome read from the ant's camera, give
  **bit-identical** results to the symbolic game (192/192). The colour game does not, by design (*lesson 10*).
  Split-latent H-JEPA: in run A only level 1 is a map (*lesson 7*); in run A2 levels 2 and 3 hold a map too (xy R² 0.91
  and 0.91). The fast level-3 head walks the ant **10/10**.
- **12 Dec.** The three-ball game on the ant and in PointMaze over a 64-place graph worked but was slow and went
  through Dijkstra routes (*lesson 11*). The first-person PointMaze Large world was built.

## Week 5 (13–16 Dec): content and geometry

- **13 Dec. Three-ball game over 4 places in the latent.** No graph search: the four places are remembered latents,
  actions are edges u = z<sub>j</sub> − z<sub>i</sub>, arrival is a tight kernel in the latent. Direct walks with the
  fast level: rule committed at trial 12, 42/59 right, 11.8 min.
  [experiments/three_ball_in_pointmaze](../experiments/three_ball_in_pointmaze)
- **14 Dec. Content from frozen DINOv2.** Outcomes read from the raw DINOv2 class token instead of the walking latent:
  the same game move for move, 550/550 reads, and a margin of 13× against 1.8× before. The design from here on: frozen
  DINOv2 gives content, a trained head gives geometry. Notation: *content* and *geometry*; parents are states,
  children outcomes.
- **14 Dec. Cue and food game from the agent's eyes** (first-person PointMaze). 8 games: food 0.61 → 0.86, walks
  99.6 %, cue groups learned without labels. [experiments/first_person_pointmaze](../experiments/first_person_pointmaze)
- **15 Dec. The paper's geometry recipe.** A ResNet 128-d geometry head (xy R² 0.991, path ρ 0.88) walks the game;
  7 games food 0.61 → 0.82. Three-ball outcomes drawn in the scene as balls and as shapes: same play, 249/249 reads.
- **16 Dec.** New cue (white column) and cheese with a flag: in the flag game every move is the model's, food
  0.63 → 1.00. Push-T: one transformer predicts the next (content, geometry) step (training).
  [experiments/push_t_world_model](../experiments/push_t_world_model)
