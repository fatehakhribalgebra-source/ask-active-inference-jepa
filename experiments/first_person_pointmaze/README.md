# Content and geometry from the agent's eyes: the cue and food game

**Question.** Can the agent play the cue and food T-maze in a first-person PointMaze, seeing only its own camera, with
content read from frozen DINOv2 and geometry from a trained head, and every walk steered in the geometry latent?

**World.** `ask/environments/first_person_pointmaze/world.py`: the PointMaze Medium and Large layouts of the papers,
seen at eye level (224 px), with objects placed in the maze. Places: H (start), C (cue), A and B (arms). A cue object
at C says which arm holds the food; eating the food is shown in the scene. There is no reward: the agent prefers to see
itself eating.

**Content.** The DINOv2 ViT-S/14 class token, frozen, nothing trained (`ask/world_model/dinov2_content.py`). The two
cue objects are grouped by 2-means without labels; System 2 learns which group means which arm from the food it finds.
Food is read by comparing the view with remembered eating and walking views.

**Geometry.** A head trained with Slow SVReg on the agent's own drives. Heads compared on the same validation drive
([results/first_person_pointmaze/content_geometry_heads](../../results/first_person_pointmaze/content_geometry_heads)):

| Geometry head | xy R² | heading R² | path ρ | map score |
|---|---|---|---|---|
| ResNet 128-d, the paper's recipe (kept in `checkpoints/first_person_geometry_head/`) | 0.991 | 0.985 | 0.88 | 0.80 |
| DINOv2 + conv 128-d | 0.987 | 0.957 | 0.82 | 0.78 |
| DINOv2 + conv 384-d | 0.977 | 0.943 | 0.43 | 0.42 |

![Geometry maps](../../docs/figures/geometry_map.png)

**Games** (16 trials each; [results/first_person_pointmaze](../../results/first_person_pointmaze)):

| Run | Geometry head | Cue and layout | Games | Food, first half → second half | Walks reached | Place error (median) |
|---|---|---|---|---|---|---|
| 1, 14 Dec | DINOv2 + conv | white block | 8 | 0.61 → 0.86 | 99.1 % | 0.069 m |
| 2, 14 Dec | DINOv2 + conv | white pyramid | 8 | 0.61 → 0.86 | 99.6 % | 0.064 m |
| 3, 15 Dec | ResNet 128-d | white pyramid, cue low, cheese with a flag | 7 | 0.61 → 0.82 | 93 % | 0.14 m |
| 4, 16 Dec | ResNet 128-d | white column, cue low, cheese with a flag | 1 | 0.50 → 0.88 | 98 % | 0.13 m |
| 5, 16 Dec | ResNet 128-d | white pyramid, 14 Dec layout, cheese with a flag | 1 | 0.63 → 1.00 | 98 % | 0.074 m |

In every run the cue groups kept one object each (purity 1.0), and in the second half the agent found the food every
time it had read the cue first. Runs 1 and 2 share seeds, so System 2 made the same choices. In runs 3 and 4
(`--show`) the game turns the agent towards the object for its last look; in run 5 every move is the model's. Each
run folder has `results.json` and a video of game 1.

![Learning over game 1](../../docs/figures/food_game_learning.png)

**Rerun** (needs a GPU and `requirements-train.txt`):
```bash
# data: the agent drives the empty Medium maze; then the Large maze with objects
python experiments/first_person_pointmaze/collect.py --maze medium --walls paper --drive smooth --seed 0 --workers 1 --episodes 1 --steps 100000 --name theirs_train
python experiments/first_person_pointmaze/collect.py --maze medium --walls paper --drive smooth --seed 777 --workers 1 --episodes 1 --steps 40000 --name theirs_val
python experiments/first_person_pointmaze/collect.py --maze large --walls paper --drive smooth --objects --flag --seed 777 --workers 4 --episodes 150 --steps 400 --p-visit 0.9 --p-present 0.7 --name large_food_flag4
python ask/world_model/dinov2_content.py --data data/first_person_pointmaze/large_food_flag4
# geometry head (the paper's recipe)
python experiments/first_person_pointmaze/train_paper_alone.py --method slow --impl lab --lams 10 --dim 128 \
    --train data/first_person_pointmaze/theirs_train --val data/first_person_pointmaze/theirs_val --tag paper_resnet128
# the game (run 3), then its 3D replay
python experiments/first_person_pointmaze/food_game_plan.py --games 8 --trials 16 --block pyramid --flag --show --layout cue_low \
    --head paper_resnet128_lam10_fp16 --food-data large_food_flag4 --out results/first_person_pointmaze/my_run
python experiments/first_person_pointmaze/replay3d.py results/first_person_pointmaze/my_run 1
```
`food_game.py` is the 14 Dec game (runs 1–2); `eval_split.py` and `check_coverage.py` give the map checks and the
coverage of a drive; `game_split3d.py` draws both latents along a game.
