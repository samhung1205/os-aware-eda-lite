#!/usr/bin/env bash
# Run the actual Humble nodes and validate their output using disposable JPEGs and logs.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ "$(uname -s)" != Linux ]] || ! command -v ros2 >/dev/null; then
  echo "Run this smoke test on Linux with ROS 2 Humble and the node dependencies loaded." >&2
  exit 2
fi

smoke_dir="$(mktemp -d)"
trap 'rm -rf "$smoke_dir"' EXIT
python3 - "$smoke_dir" <<'PY'
import sys
from pathlib import Path

import cv2
import numpy as np

root = Path(sys.argv[1])
images = root / "images"
images.mkdir()
for i in range(4):
    image = np.full((64, 64, 3), (i * 40, 80, 160), dtype=np.uint8)
    if not cv2.imwrite(str(images / f"{i}.jpg"), image):
        raise SystemExit("failed to make smoke JPEG")
bad_images = root / "bad-images"
bad_images.mkdir()
(bad_images / "invalid.jpg").write_text("intentionally invalid JPEG", encoding="utf-8")
PY

export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-88}" ROS_LOCALHOST_ONLY=1
export RESOURCE_PROFILE=smoke RUNTIME_PROBE=0
export RUN_SECONDS="${SMOKE_SECONDS:-20}" WARMUP_FRAMES=0 INPUT_FPS=5
export MODEL_NAME=mobilevit_xxs RUN_TAG=integration_smoke
export SCHED_ARMS="legacy_qos:5 deadline_guard"
DATASET_PATH="$smoke_dir/images" RESULTS_DIR="$smoke_dir/raw" bash experiments/ros2/run_sched_sweep.sh
python3 -m src.ros2_runtime.analyze_runtime --input "$smoke_dir/raw" \
  --summary-output "$smoke_dir/summary.csv" --figures-dir "$smoke_dir/figures"

python3 - "$smoke_dir" <<'PY'
import csv
import json
import math
import sys
from pathlib import Path

from src.ros2_uav_pipeline.mobilevit_uav_pipeline.dataset import fingerprint

root = Path(sys.argv[1])
with (root / "summary.csv").open(encoding="utf-8", newline="") as stream:
    rows = list(csv.DictReader(stream))
if len(rows) != 2 or {row["scheduler_policy"] for row in rows} != {"legacy_qos", "deadline_guard"}:
    raise SystemExit(f"expected both runtime paths, found: {rows}")
expected = fingerprint(root / "images")
for row in rows:
    label = row["run_id"]
    if row["frame_accounting"] != "publisher_log" or int(row["processed_frames"]) < 3:
        raise SystemExit(f"{label}: missing publisher accounting or fewer than 3 processed frames")
    for field in ("avg_latency_ms", "avg_inference_ms"):
        value = float(row[field])
        if not math.isfinite(value) or value <= 0:
            raise SystemExit(f"{label}: invalid {field}={value}")
    metadata = json.loads((root / "raw" / f"{label}.meta.json").read_text(encoding="utf-8"))
    if metadata.get("dataset") != expected:
        raise SystemExit(f"{label}: dataset fingerprint differs from the fixture")
PY

if SCHED_ARMS="legacy_qos:5" DATASET_PATH="$smoke_dir/bad-images" RESULTS_DIR="$smoke_dir/bad-run" \
    bash experiments/ros2/run_sched_sweep.sh > "$smoke_dir/bad.log" 2>&1; then
  cat "$smoke_dir/bad.log" >&2
  echo "The launch unexpectedly accepted a corrupt JPEG." >&2
  exit 1
fi
cat "$smoke_dir/bad.log"
grep -Fq '無法讀取輸入圖片' "$smoke_dir/bad.log"
compgen -G "$smoke_dir/bad-run/*.csv.failed" > /dev/null
if compgen -G "$smoke_dir/bad-run/*.csv" > /dev/null; then
  echo "A corrupt-image launch left analyzable CSVs." >&2
  exit 1
fi
echo "ROS 2 smoke passed for both paths; the corrupt input was rejected."
