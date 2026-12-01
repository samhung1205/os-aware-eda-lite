#!/usr/bin/env bash
# One host/date per output directory. Reuse the formal driver's balanced block order.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

export RESULTS_DIR="${RESULTS_DIR:-/tmp/os-aware-sensitivity-$(date -u +%Y%m%dT%H%M%SZ)-$$}"
export FORMAL_TAG="${FORMAL_TAG:-sensitivity}"
export SCHED_ARMS="latest_frame deadline_guard adaptive"
export SCHED_DDS_DEPTH=10
conditions=()
for deadline in 80 100 130; do
  for capacity in 2 5 10; do
    conditions+=("s20_d${deadline}_c${capacity}|mobilevit_s|20|0|-|5|${deadline}|${capacity}")
  done
done
conditions+=("s18_d100_c5|mobilevit_s|18|0|-|3|100|5" "s30_d100_c5|mobilevit_s|30|0|-|3|100|5")
export FORMAL_CONDITIONS="${conditions[*]}"

if [[ "${DRY_RUN:-0}" == "1" ]]; then
  exec bash experiments/ros2/run_sched_formal.sh
fi
if [[ "$(uname -s)" != Linux ]] || ! command -v taskset >/dev/null || ! command -v systemd-run >/dev/null; then
  echo "需要具備 taskset、systemd-run 和 cgroup v2 的 Linux 主機。" >&2
  exit 2
fi
: "${CPU_SET:?請設定已確認閒置且允許綁定的 CPU_SET}"
export MEMORY_MAX="${MEMORY_MAX:-4G}" MEMORY_SWAP_MAX=0
export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-87}" RMW_IMPLEMENTATION=rmw_fastrtps_cpp
export FASTRTPS_DEFAULT_PROFILES_FILE="${FASTRTPS_DEFAULT_PROFILES_FILE:-$PWD/experiments/ros2/fastdds_shm_large.xml}"
mkdir -p "$RESULTS_DIR"
RESULTS_DIR="$(cd "$RESULTS_DIR" && pwd -P)"
if [[ -n "$(ls -A "$RESULTS_DIR")" ]]; then
  echo "請指定空的 RESULTS_DIR，以便每個量測時段獨立驗證。" >&2
  exit 2
fi

bash experiments/ros2/run_sched_formal.sh | tee "$RESULTS_DIR/plan.log"
python3 - "$RESULTS_DIR" <<'PY'
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
fingerprints = {
    json.loads(path.read_text(encoding="utf-8"))["dataset"]["sha256"]
    for path in root.glob("*/*.meta.json")
}
if len(fingerprints) != 1:
    raise SystemExit("dataset fingerprint differs across the sensitivity conditions")
PY

for condition in "${conditions[@]}"; do
  IFS='|' read -r name _ _ _ _ blocks _ capacity <<< "$condition"
  raw="$RESULTS_DIR/$name"
  tables="$RESULTS_DIR/tables/$name"
  python3 -m src.ros2_runtime.analyze_runtime --input "$raw" --summary-output "$tables/summary.csv" \
    --figures-dir "$tables/figures"
  python3 -m src.ros2_runtime.aggregate_scheduling --summary "$tables/summary.csv" --raw-dir "$raw" \
    --runs-output "$tables/runs.csv" --conditions-output "$tables/arms.csv" --paired-output "$tables/paired.csv" \
    --by-scenario --reference-arm latest_q10 --reference-arm "guard_c${capacity}_q10" --paired-stats
  python3 scripts/check_phase3_provenance.py --raw-dir "$raw" --summary "$tables/summary.csv" \
    --manifest "$tables/arms.manifest.json" --expect-runs "$((blocks * 3))"
done
