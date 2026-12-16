# Push-T: one predictor over content and geometry

**Question.** Can one transformer, shaped like a language model, predict the next (content, geometry) step, so that a
planner can generate future states the way a language model generates words?

**Design** (`world_model.py`). Per state: content is the frozen DINOv2 ViT-S/14 patch tokens; geometry is one token
from a frozen Push-T geometry head (`train_geometry.py`). Each stream has its own linear layer in and out, so their
sizes need not match. One decoder-only transformer over up to 5 states (pre-norm blocks, RMSNorm, SwiGLU, query-key
norm), causal over time, trained by teacher forcing; the output at state t is the change to the next state's content
and geometry. The 5-state context is the planner's horizon (`plan.py`).

**Status.** Code complete and checked (`check_env.py`, `check_world_model.py`); training started on 16 Dec. Results will
be added to `results/push_t_world_model/`.

**Rerun** (needs a GPU and `requirements-train.txt`).
```bash
python experiments/push_t_world_model/check_env.py
python experiments/push_t_world_model/train_geometry.py            # geometry head -> checkpoints/push_t_world_model/
python experiments/push_t_world_model/world_model.py --geometry checkpoints/push_t_world_model/geo_resnet128_fp16.pt --tag joint
python experiments/push_t_world_model/check_world_model.py
python experiments/push_t_world_model/plan.py --model checkpoints/push_t_world_model/joint_fp16.pt --cost both
```
`plan.py --cost` compares planning on geometry only, content only, or both.
