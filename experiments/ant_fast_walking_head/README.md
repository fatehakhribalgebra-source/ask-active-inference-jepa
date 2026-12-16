# The ant's fast walking head

**Question.** Can a small head over H-JEPA's level-3 latent, trained with Slow SVReg, walk the ant between the places of
a game faster than H-JEPA's own planner?

**Result.** 10/10 walks between the T-maze places, median 189 steps (H-JEPA's own planner: 10/10, median 208).
Checkpoint: `checkpoints/ant_fast_walking_head/fast_l3_D384_lam30.pt`. Results:
[results/ant_fast_walking_head](../../results/ant_fast_walking_head) (`walks_fast/` is the 10/10 run; `walks_hjepa/` the
comparison).

**Rerun** (needs H-JEPA and its released ant checkpoint, see `scripts/setup_third_party.sh`):
```bash
python experiments/ant_fast_walking_head/build_z3_seqs.py      # level-3 latent sequences from H-JEPA's data
python experiments/ant_fast_walking_head/train_fast_l3.py      # the head
python experiments/ant_fast_walking_head/walk_fast.py          # walks between places
```
`play_colour.py` holds the head loader that the ant games use.
