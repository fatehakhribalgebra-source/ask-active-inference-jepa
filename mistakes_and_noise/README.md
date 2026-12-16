# Mistakes and noise

What did not work, kept on purpose. Each failure changed the design: each entry gives the number that showed it, the
cause as far as we know it, and what we changed. Lessons 1–9 come from work whose code stays in the working repository
(`fatehakhribalgebra-source/ask-system2-hjepa`); lessons 6 and 10–14 have their code or runs in this folder.

## What is in this folder

| Folder | What it is | Lesson |
|---|---|---|
| `colour_screen_game/` | the ant's colour-screen three-ball game and its camera gate, which fails by design; the game runs on the ant | 10 |
| `antmaze_joint_resnet/` | the joint three-level ResNet world model that mapped well and planned 0/50 | 6 |
| `three_ball_64_places/` | the three-ball game in PointMaze over a 64-place graph with Dijkstra routes | 11 |
| `three_ball_first_4_place_runs/` | the first two 4-place runs, before the fast level and direct walks | 12 |
| `first_food_game_violet_block/` | the first first-person cue and food game, violet cue block | 13 |
| `food_game_resnet128_stopped_after_5_games/` | the ResNet geometry game with the game turning the agent, stopped after 5 of 8 games | 14 |

## Lessons

1. **Structured patterns did not explore better than shuffled patterns** (18–19 Nov). AntMaze coverage: fractal
   20.5 ± 3.4 %, shuffled fractal 25.6 ± 1.3 % (n = 3). FourRoom: patterns beat random actions (13.7 % vs 6.6 %), but
   fractal vs shuffled was not significant. *Changed:* the line was paused after two days, and System 2 became a
   planner over a map.

2. **Level-3 actions live on a LayerNorm shell** (19 Nov). H-JEPA's level-3 macro-actions have norm 2.033 ± 0.006.
   Off-shell actions make the level-3 predictor predict steps 2–4 times too large. *Changed:* every proposal goes
   through `LN(u)`.

3. **Only real encodings are reachable** (19 Nov). Given the goal as a level-3 latent of a real frame, H-JEPA solves
   7/8; imagined or centroid latents are not reliably reachable. *Changed:* System 2 hands System 1 the latent of a real
   remembered example of the next place. Every game in this repository does this.

4. **Windows black frames** (19 Nov). After the first MuJoCo world closes, later ones render black frames, so an
   apparent 1/11 was a rendering bug. *Changed:* one world per process. Then 9/13, as in the paper.

5. **The sliced variance floor collapses on DINOv2 features** (30 Nov Kitchen; 8 Dec AntMaze). The sliced floor of
   Slow SVReg is met by one inflated direction, which lifts every random slice; participation ratio fell to about 2–4.
   *Changed:* a spectral (top-m) floor, then a latent split into a geometry part under the floor and the rest under
   SIGReg, and finally (14 Dec) content from frozen DINOv2 with only a geometry head trained.

6. **The joint ResNet model: good maps, 0/50 planning** (9 Dec). Three-level Slow SVReg on AntMaze had xy R²
   0.99/0.95/0.92 and path ρ 0.91/0.88/0.87, yet H-JEPA's gradient planner solved 0/50. *Suspected cause:* too little
   leg pose left for control, and planner settings tuned for another latent. *Changed:* keep H-JEPA and change only its
   loss.

7. **Run A's upper levels were not a map** (11 Dec). Split-latent H-JEPA, run A: level 1's geometry part is a map
   (ρ 0.88), but levels 2 and 3 were not (xy R² 0.26/0.34); they kept position in the other part. *Changed:* run A2
   froze level 1 and trained fresh levels 2–3 on more data: xy R² 0.91 / 0.91.

8. **Imagination counted as experience hurt** (24–26 Nov), three times over. *Changed:* two memories, *seen* and
   *dreamed*, kept apart; plans use only *seen*.

9. **The play map fragmented** (25–26 Nov). Curious play stayed local; the largest connected set was 18/64 places.
   *Changed:* coverage and connectivity are measured first.

10. **The camera gate fails on the colour game** (11 Dec). With outcomes read from vision, 0/8 games were identical to
    the symbolic game, though both found the true rule 8/8 (accuracy 0.958 vs 0.967). *Cause, not a bug:* the agent may
    choose a colour before it has looked where that colour is; the symbolic game scores the colour, the ant must touch a
    ball. *Changed:* in PointMaze a choice is a touch of the ball where the agent is. The ant game runs here include one
    that stopped at trial 5 and one that got stuck, both from walking, not from System 2.

11. **A 64-place graph with Dijkstra routes was slow and not the agent's own** (12 Dec). The three-ball game in
    PointMaze over 64 places: 41 right, 18 wrong, 89.9 min, every leg routed by graph search. *Changed (13 Dec):* four
    places only, remembered latents, edge actions u = z<sub>j</sub> − z<sub>i</sub>, arrival by a kernel in the latent.

12. **The first 4-place runs stalled and walked slowly** (13 Dec). Through the start place on the many-maze model: the
    rule was committed at trial 6 in one run but the walks were slow, and the colour-check run stalled at trial 4.
    *Changed:* the fast level over the lab latent and direct ball-to-ball walks: 11.8 min, all 61 legs arrived.

13. **The violet cue block** (14 Dec). First first-person game: food 0.58 → 0.78, but walks reached the goal only 87 %
    of the time and the median place error was 0.18 m. With a white block (same seeds): walks 99 %, error 0.07 m, food
    0.61 → 0.86.

14. **Turning the agent by the game** (15 Dec). With `--assist` the game turned the agent to the object at the cue and
    in the arms; the run was stopped after 5 of 8 games (food 53/80). The next runs let the geometry steer every walk,
    and the flag-cheese game on 16 Dec has every move the model's.

## Rules that came out of these

- Maps come from exploration, not from data splits, and System 2 learns only from its own play.
- Every new world model passes map checks first: xy R², path ρ, jaggedness, participation ratio (`ask/metrics/`).
- Report means over seeded repeats, paired, on one machine. Gaps under about 8 points are noise.
- A gate that fails is reported, not worked around.
