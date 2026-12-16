# PointMaze from above: the world model and its fast level

The top-down PointMaze world is the Temporal Straightening build (agentic-learning-ai-lab/temporal-straightening,
commit 2c3c766, with our patch `ask/environments/pointmaze_top_down/temporal-straightening_2c3c766.patch`) and its
released JEPA. Over the lab's latent we trained a fast level (`train_levels.py`):
`checkpoints/pointmaze_top_down_levels/fast_K1_D384_lam30.pt` lets plain steering solve 50/50 tasks, and it is the
walker of the [three-ball game](../three_ball_in_pointmaze).

- `ts_world.py` loads the released world model; `mazes.py` and `many_mazes.py` define the mazes.
- `train_levels.py` trains a level; `encode_split.py` encodes a data split; `eval_s2.py` evaluates planners on the
  50-task protocol.
- `slow_K4_D384_lam30.pt` is the slow level of the same family.

`eval_s2.py` and `dream_maps.py` also have modes that load many-maze models (`checkpoints/ts_many/`); those models were
not kept, so these modes do not run from this repository.
