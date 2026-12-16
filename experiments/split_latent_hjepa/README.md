# Split-latent H-JEPA on the ant

**Question.** If H-JEPA's latent is split into a small geometry part (under a variance floor and slowness) and the rest,
do the upper levels hold a map of where the ant is?

**Result.** In run A only level 1 was a map. In run A2 (level 1 frozen, fresh levels 2–3 on more data) the geometry part
of levels 2 and 3 holds a map: xy R² 0.14 → 0.91 at level 2 and 0.24 → 0.91 at level 3, and the model alone walked the
ant to the food. Map checks and walks: [results/split_latent_hjepa](../../results/split_latent_hjepa). The trained
models stayed on the lab machines and were not kept.

**Code.** The changes to H-JEPA are in `ask/world_model/hjepa_patch/split_latent/` (a patch against H-JEPA commit
97054ec plus new files). `train_tmaze.ps1` is the training script used on the lab PCs (Windows); `ram_guard.py` and
`capped.py` stop a run before it runs out of host memory. Map checks: `ask/metrics/map_checks_tmaze.py`.
