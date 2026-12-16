# Friston's games: agents alone and through the ant's camera

**Question.** Does our discrete active-inference engine (`ask/system2/games/`) play Friston's two games as in the
papers, and does it play them the same way when every outcome is read from a camera?

**Games.**
- *Cue and food T-maze* (Friston et al. 2016): food is in arm A or B; a cue at C says which. The agent prefers to see
  food and learns what the cue means from counts.
- *Three-ball rule game* (Friston et al., *Active inference and artificial reasoning*): three balls, a hidden rule
  among 81; the agent touches balls, sees white when right, and commits to a rule.

**Results.**
- Agents alone, 64 games each ([results/friston_games/R0_agents_alone_2026-12-08](../../results/friston_games/R0_agents_alone_2026-12-08)):
  T-maze cue-first / food: known 0.94 / 0.95, learned 0.43 / 0.48, learned with sophisticated inference 0.57 / 0.77.
  Three-ball: rule found 64/64, mean 17.1 trials, median 15 (paper: 19.4).
- Camera gate ([results/friston_games/G5_ant_camera_gate_2026-12-11](../../results/friston_games/G5_ant_camera_gate_2026-12-11)):
  the T-maze agents with every outcome read by `ask/system2/perception.py` from the ant's camera give bit-identical
  results to the symbolic game, 192/192 games on the agents-alone schedule. With cue labels swapped it fails, as it
  should.

**Rerun.**
```bash
python experiments/friston_games/run_agents.py --game tmaze --cond learn_soph --games 64 --trials 32 --out results/friston_games/my_run
python experiments/friston_games/run_agents.py --game threeball --cond full --games 64 --trials 64 --out results/friston_games/my_run
python experiments/friston_games/gate_g5_tmaze.py          # the camera gate
python scripts/check_reproducible.py                       # both, compared game by game with the stored numbers
```

`play_game.py` plays either game with a world model walking the body (`--world ant`, `pointmaze4`); see
[three_ball_in_pointmaze](../three_ball_in_pointmaze). `walk_test.py` checks walks alone; `build_replay_page.py` makes
a replay page from a game's `trials.json`.
