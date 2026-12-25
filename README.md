# ASK: active inference over a JEPA world model

ASK is an agent with two systems.

- **System 1** is a world model learned by self-supervision, a JEPA (joint-embedding predictive architecture). It turns
  what the agent sees into a latent, predicts how the latent changes under an action, and walks the body to a goal
  latent.
- **System 2** is discrete active inference in the style of Friston. It keeps a small generative model of places,
  objects and rules, counts it from its own experience, and chooses where to go next by expected free energy
  (salience, novelty and preference). It hands System 1 a real remembered latent as the next goal.

The latent has two parts: **content** (what is in view) and **geometry** (where the body is). System 2 reads its
outcomes from the content part and its place from the geometry part. There is no reward anywhere: the agent only has
a preference over what it would like to observe.

The agent plays two of Friston's games, the **cue and food T-maze** (Friston et al. 2016) and the **three-ball rule
game** (Friston et al., *Active inference and artificial reasoning*), first symbolically, then through a camera on a
MuJoCo ant, then in PointMaze from above and from the agent's own eyes.

```mermaid
flowchart LR
    X["observation<br/>(camera image)"] --> E["JEPA encoders"]
    E --> ZC["content z<sup>con</sup><br/>what"]
    E --> ZG["geometry z<sup>geo</sup><br/>where"]
    ZC -->|"read outcome"| S2
    ZG -->|"read place"| S2
    subgraph S2 ["System 2: discrete active inference"]
      B["belief over places,<br/>contexts and rules"] --> G["expected free energy G<br/>salience + novelty + preference"]
      G --> U["next place"]
      L["learning by counts<br/>(Dirichlet)"] --> B
    end
    U -->|"remembered goal latent"| S1["System 1: walk in the<br/>geometry latent"]
    S1 -->|"actions"| W["world<br/>(ant, PointMaze)"]
    W --> X
```

## What is in this repository

| Study | What it shows | Key numbers | Folder |
|---|---|---|---|
| Friston's agents alone | Our engine reproduces the two games | T-maze, cue known: food 0.95; learned with sophisticated inference: 0.77. Three-ball: rule found in 64/64 games, mean 17.1 trials (paper 19.4) | [experiments/friston_games](experiments/friston_games) |
| Outcomes read through the ant's camera | Reading outcomes from vision changes nothing | **bit-identical** to the symbolic game, 192/192 games | [experiments/friston_games](experiments/friston_games) |
| The ant's fast walking head | A small level-3 head walks the ant H-JEPA between places | **10/10** walks, median 189 steps (H-JEPA's own planner 10/10, 208) | [experiments/ant_fast_walking_head](experiments/ant_fast_walking_head) |
| Split-latent H-JEPA on the ant | Upper levels of H-JEPA can hold a geometry map | geometry xy R² 0.14 → **0.91** (level 2), 0.24 → **0.91** (level 3) | [experiments/split_latent_hjepa](experiments/split_latent_hjepa) |
| Three-ball game in PointMaze (top-down) | System 2 over 4 places in the latent; each edge is a possible transition, and if System 2 selects it System 1 makes the move u = z<sub>j</sub> − z<sub>i</sub>; content read by frozen DINOv2 | rule committed at trial 12, 42 right of 59; walks **75/75**, reads **249/249**, content read margin 13× | [experiments/three_ball_in_pointmaze](experiments/three_ball_in_pointmaze) |
| Cue and food game, first-person PointMaze | Geometry head walks, content read finds cue and food | 8 games: food 0.61 → **0.86** from first to second half, walks **99.6 %**, place error median 0.064 m | [experiments/first_person_pointmaze](experiments/first_person_pointmaze) |
| Same game, paper's ResNet geometry head | Geometry from the paper's recipe | xy R² 0.991, path ρ 0.88; 7 games food 0.61 → 0.82; flag-cheese game with every move the model's: 0.63 → **1.00** | [experiments/first_person_pointmaze](experiments/first_person_pointmaze) |
| Push-T, one predictor over content and geometry | One decoder-only transformer predicts the next (content, geometry) step | training | [experiments/push_t_world_model](experiments/push_t_world_model) |

<p align="center">
<img src="docs/figures/food_game_learning.png" width="560" alt="Cue and food game: food per trial, what System 2 learned the cue means, and expected free energy of the first decision"/>
</p>

*Cue and food game, first-person PointMaze, game 1 of 8. Top: food in each trial and whether the agent looked at the
cue first. Middle: what System 2 learned the cue means, from its counts. Bottom: expected free energy G of the first
decision; from trial 8 on, looking at the cue has the lowest G every time.*

<p align="center">
<img src="docs/figures/three_ball_decisions_3d.png" width="760" alt="Three-ball game: geometry on the floor, content as height, System 2 choosing among possible transitions"/>
</p>

*Three-ball game in PointMaze, drawn in 3D. The floor is geometry (the first two principal components of the
geometry latent): the walk and the four places H, A, C and B, which are real remembered latents. The height is content
(the first principal component of what the screens show): each colour screen stands above the place where it was
shown, and the one seen right after this decision is drawn large. Each edge out of H is a possible transition,
labelled with its expected free energy G; the green one is selected, and System 1 then makes the move
u = z<sub>j</sub> − z<sub>i</sub>. Before the rule is known the agent goes to look and touch; after it selects the
rule, it goes straight to the right ball.*

<p align="center">
<img src="docs/figures/geometry_content_pca.png" width="820" alt="Geometry groups views by place, content groups them by object"/>
</p>

*Geometry and content of the same views. Left: the geometry head, first two principal components; the views of an apple,
cheese, a triangle and a star sit on the place where they were seen (A, H, C, B). Right: frozen DINOv2 content of the
same views; the walk frames form one cluster and each object stands apart. Geometry groups by place whatever the
object; content groups by object whatever the place.*

## The math

[math/content_geometry.pdf](math/content_geometry.pdf) states the agent as a generative model on a graph whose nodes
each have a content part and a geometry part, defines acts, inference, expected free energy and learning by counts,
and proves the basic properties. The latent level is stated abstractly: a space Z = Z<sup>con</sup> × Z<sup>geo</sup>
whose content part does not move with the body and whose geometry part tracks place, with reads that are right inside a
radius. Any encoder with these properties can stand in; in this repository it is a JEPA. Statements marked [Lean] are
machine-checked in Lean 4 with Mathlib ([math/lean](math/lean)).

```mermaid
flowchart TB
    subgraph P ["parent node p (state on this edge)"]
      PG["geometry"]
      PC["content"]
    end
    subgraph C ["child node c (outcome on this edge)"]
      CG["geometry"]
      CC["content"]
    end
    PG --> CG
    PG --> CC
    PC --> CC
    PC -.-> CG
```

*An edge p → c is a possible transition, and it carries up to four part edges. On every edge the parent plays the state and the child the outcome, so
the same node can be an outcome above and a state below. Without the dashed content-to-geometry edge, geometry is
predicted on its own (Proposition 3.7).*

## Install

```bash
git clone <this repository> && cd <it>
python3.11 -m venv .venv && . .venv/bin/activate     # Python 3.10 or 3.11
pip install -r requirements.txt                       # CPU is enough for the tests and the gate
export MUJOCO_GL=egl                                  # headless rendering on Linux; leave unset on Windows
```

Linux without a display also needs the EGL libraries: `sudo apt-get install libegl1 libegl-mesa0 libgbm1 libgl1`.

The world-model experiments need `pip install -r requirements-train.txt`, a GPU, and the third-party code and weights
that `scripts/setup_third_party.sh` fetches: H-JEPA (with our patch from `ask/world_model/hjepa_patch/`), the
Temporal Straightening PointMaze code and its released checkpoint, and DINOv2 through `torch.hub`.

## Check that it reproduces

```bash
pytest                                       # 58 tests, about 10 min on 4 CPU cores
python scripts/check_reproducible.py         # tests + the camera gate + the agents-alone table, game by game
```

`check_reproducible.py` passes when the tests pass, when the T-maze played through the ant's camera agrees exactly with
the symbolic game in every game, and when the agents-alone table matches the stored numbers exactly.

How to rerun each study is in its own README under [experiments/](experiments).

## Layout

```
ask/                    the agent, as a package
  system2/              discrete active inference: the games engine (games/), perception, event and rule memory, place graph
  system1/              walkers: the ant walker, the PointMaze walker over 4 places, the fast level-3 cost
  world_model/          frozen DINOv2 content features, the slow SVReg loss, our patches to H-JEPA
  environments/         ant T-maze (MuJoCo), PointMaze top-down and first-person, objects and screens in the scene
  metrics/              map checks (xy R², path ρ, jaggedness), 3D latent maps
experiments/            one folder per study, each with a README: what it ran, what it gave, how to rerun it
results/                the numbers, small JSON, figures and replays, one folder per study
checkpoints/            the small trained heads that the results need (79 MB)
math/                   the paper's math (LaTeX and PDF) and the Lean proofs
papers/                 the written notes on the approach
docs/                   history of the work, figures, where every file came from
tests/                  pytest
scripts/                setup of third-party code, the reproducibility check
mistakes_and_noise/     what did not work, kept on purpose, with what each failure taught us
```

## Where things came from

The work was done in a working repository with many branches. This repository holds
the code that produced a reported number, the numbers, and the failures that shaped the design.
[docs/history.md](docs/history.md) tells the path in order, [mistakes_and_noise/](mistakes_and_noise) keeps what did
not work, and [docs/provenance.md](docs/provenance.md) lists the original path and commit of every file.

## Citation

```bibtex
@misc{ask,
  title  = {ASK: Active Inference over a JEPA World Model},
  author = {Fateh},
  note   = {https://github.com/fatehakhribalgebra-source/ask-active-inference-jepa}
}
```

See also [CITATION.cff](CITATION.cff).

## Licence

MIT, see [LICENSE](LICENSE). Third-party code fetched by `scripts/setup_third_party.sh` keeps its own licence.
