# The three-ball rule game in PointMaze, over 4 places in the latent

**Question.** Can System 2 play Friston's three-ball game in a world it only knows through a JEPA latent, with no graph
search and no game information handed to the walker?

**Setup.** Top-down PointMaze. Four places H (start), A, C and B, each a remembered latent of a real view. Each edge
between place latents is a possible transition; if System 2 selects it, the walker (the fast level of
[pointmaze_top_down](../pointmaze_top_down)) makes the move u = z<sub>j</sub> − z<sub>i</sub>, steering towards z<sub>i</sub> + u, and a leg ends when the latent enters a
tight kernel around the goal. The outcome at a ball place (its colour, white when the touch was right) is read as the
nearest remembered view in the content latent. There is no reward: the agent prefers to see white.

**Results** ([results/three_ball_in_pointmaze](../../results/three_ball_in_pointmaze), one folder per run):

| Run | Content read | Outcome shown as | Trials | Rule committed | Right / wrong touches | Legs reached | Reads right | Time |
|---|---|---|---|---|---|---|---|---|
| 1 | walking latent | full-view colour | 15 | trial 12 | 42 / 17 | 75/75 | not saved | 11.8 min |
| 2 | frozen DINOv2 class token | full-view colour | 15 | trial 12 | 42 / 17 | 75/75 | 249/249 | 12.0 min |
| 3 | frozen DINOv2 class token | a ball drawn in the maze | 15 | trial 12 | 42 / 17 | 75/75 | 249/249 | 18.8 min |
| 4 | frozen DINOv2 class token | a shape per colour in the maze | 15 | trial 12 | 42 / 17 | 75/75 | 249/249 | 19.2 min |

All four runs play the same game touch for touch, so the read never decided a choice; the last three trials are 4 right
and 0 wrong. Before each of runs 2–4 the read is checked on 150 views and gets 150 right (`g1_screens.json`).
`place_split/` and `place_split_objects/` show the geometry and content of the views: geometry puts object views at
their place, and content tells the objects apart.

![Geometry on the floor, content as height: System 2 choosing among possible transitions](../../docs/figures/three_ball_decisions_3d.png)

**Rerun** (needs the Temporal Straightening code and checkpoint, see `scripts/setup_third_party.sh`):
```bash
# run 1; add --read dino_cls for run 2, and --screen-mode scene (3) or shapes (4)
OUT=results/three_ball_in_pointmaze/my_run bash experiments/three_ball_in_pointmaze/run_game.sh \
    --kernel-q 0.8 --colour-confirm --level fast_K1_D384_lam30 --no-checkpoints
python experiments/three_ball_in_pointmaze/latent_graph_viz.py results/three_ball_in_pointmaze/my_run   # figures
python experiments/three_ball_in_pointmaze/replay_pm4.py results/three_ball_in_pointmaze/my_run         # video
```
`check_dino_read.py` and `check_scene_read.py` test the content read on their own; `place_split*.py` make the
geometry and content maps; `game_scene_3d.py` builds a 3D replay page.
