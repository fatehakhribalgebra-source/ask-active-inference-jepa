#!/usr/bin/env bash
# Fetch the third-party code and checkpoints the experiments run on, at the commits we used.
# Run from the repo root:  bash scripts/setup_third_party.sh [hjepa] [ts] [dinov2]   (no argument: all three)
#
#   hjepa   H-JEPA (kevinghst/H-JEPA) with our patch, and its released ant checkpoint
#           -> ./H-JEPA, data/ckpts/ant/ant_hjepa_l3/seed42/      (friston_games, ant_fast_walking_head)
#           For split_latent_hjepa apply ask/world_model/hjepa_patch/split_latent/ instead of ant_games/.
#   ts      temporal-straightening with our patch, its PointMaze Medium checkpoint and states
#           -> third_party/temporal-straightening, data/ts_ckpts/, data/ts_data/   (pointmaze_top_down,
#              three_ball_in_pointmaze, first_person_pointmaze's paper head, push_t_world_model)
#   dinov2  a local clone of facebookresearch/dinov2 so torch.hub needs no GitHub API calls -> third_party/dinov2
set -euo pipefail
cd "$(dirname "$0")/.."
WANT="${*:-hjepa ts dinov2}"
want() { [[ " $WANT " == *" $1 "* ]]; }
mkdir -p third_party data

if want hjepa; then
  if [ ! -d H-JEPA ]; then
    git clone https://github.com/kevinghst/H-JEPA.git H-JEPA
    git -C H-JEPA checkout "$(cat ask/world_model/hjepa_patch/ant_games/BASE_COMMIT.txt)"
    git -C H-JEPA apply "$PWD/ask/world_model/hjepa_patch/ant_games/hjepa_modified_files.patch"
    cp -r ask/world_model/hjepa_patch/ant_games/new_files/h_jepa/. H-JEPA/h_jepa/
  fi
  # the released 3-level ant model (seed 42); needs: pip install huggingface_hub
  python - <<'PY'
from huggingface_hub import snapshot_download
snapshot_download("jepa-world-models/h-jepa", local_dir="data/ckpts/hf_h_jepa", allow_patterns=["*ant*"])
PY
  echo "H-JEPA ready. Copy the ant_hjepa_l3 seed42 files from data/ckpts/hf_h_jepa to data/ckpts/ant/ant_hjepa_l3/seed42/"
  echo "and set:  export HJEPA_HOME=$PWD/data"
fi

if want ts; then
  TS=third_party/temporal-straightening
  if [ ! -d "$TS" ]; then
    git clone https://github.com/agentic-learning-ai-lab/temporal-straightening.git "$TS"
    git -C "$TS" checkout 2c3c766
    git -C "$TS" apply "$PWD/ask/environments/pointmaze_top_down/temporal-straightening_2c3c766.patch"
  fi
  # the lab's PointMaze Medium model and its state data (Google Drive); needs: pip install gdown
  mkdir -p data/ts_ckpts data/ts_data
  [ -d data/ts_ckpts/medium_cos1e-1_projglobal_dim384_hw1_sgTrue_lr1e-6 ] || \
    gdown --folder https://drive.google.com/drive/folders/16xu6O9TISuhZJFxbOfH0OEFV9Twb_eFh \
          -O data/ts_ckpts/medium_cos1e-1_projglobal_dim384_hw1_sgTrue_lr1e-6
  [ -d data/ts_data/point_maze_medium_states ] || \
    gdown --folder 1GjOsWUnCSa84ybti17aruMoUFR7DA_tG -O data/ts_data/point_maze_medium_states
fi

if want dinov2; then
  [ -d third_party/dinov2 ] || git clone https://github.com/facebookresearch/dinov2.git third_party/dinov2
fi
echo done
