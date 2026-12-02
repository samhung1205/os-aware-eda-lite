#!/usr/bin/env bash
# ROS 2 scheduling sensitivity benchmark (session 2026-12-02, measurement commit f61ccd6):
# rebuild the per-condition tables from the archived raw runs, or verify them.
#
#   bash scripts/ros2_sensitivity_tables.sh verify    # archive SHA-256 list + 11 provenance gates
#   bash scripts/ros2_sensitivity_tables.sh rebuild   # regenerate tables, then verify
#
# Raw runs (never edited):  results/raw/ros2_sensitivity_20261202/<condition>/
#   <run_id>.{csv,publisher.csv,meta.json,probe.json}, load_gate.jsonl; plan.log and
#   SHA256SUMS (sha256sum -c format) at the archive root.
# Tables:                   results/csv/ros2_sensitivity_20261202/<condition>/
#   summary.csv (+ .manifest.json), runs.csv, arms.csv (+ .manifest.json), paired.csv
# Figures:                  results/figures/ros2_sensitivity_20261202/<condition>/
# The analysis commands are the ones experiments/ros2/run_sched_sensitivity.sh ran after the
# measurement; paths are repo-relative so the manifests verify from any checkout.
# Exit status: 0 = every condition VERIFIED, otherwise the worst gate status (1 BLOCKED, 2 BROKEN).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

PYTHON="${PYTHON:-python3}"
SESSION=ros2_sensitivity_20261202
RAW_ROOT="results/raw/$SESSION"
TABLE_ROOT="results/csv/$SESSION"
FIGURE_ROOT="results/figures/$SESSION"
# name|blocks|queue_capacity (same conditions as run_sched_sensitivity.sh; 3 arms per block)
CONDITIONS=()
for deadline in 80 100 130; do
  for capacity in 2 5 10; do
    CONDITIONS+=("s20_d${deadline}_c${capacity}|5|${capacity}")
  done
done
CONDITIONS+=("s18_d100_c5|3|5" "s30_d100_c5|3|5")

mode="${1:-verify}"
case "$mode" in
  verify|rebuild) ;;
  *) echo "usage: $0 {verify|rebuild}" >&2; exit 64 ;;
esac

if [[ ! -f "$RAW_ROOT/SHA256SUMS" ]]; then
  echo "BLOCKED: $RAW_ROOT/SHA256SUMS missing" >&2
  exit 1
fi
if ! (cd "$RAW_ROOT" && sha256sum --check --quiet --strict SHA256SUMS); then
  echo "BROKEN: archived raw files differ from $RAW_ROOT/SHA256SUMS" >&2
  exit 2
fi
listed=$(wc -l < "$RAW_ROOT/SHA256SUMS")
present=$(find "$RAW_ROOT" -type f ! -name SHA256SUMS | wc -l)
if [[ "$listed" != "$present" ]]; then
  echo "BROKEN: $RAW_ROOT has $present files, SHA256SUMS lists $listed" >&2
  exit 2
fi
echo "OK      archive: $listed files match $RAW_ROOT/SHA256SUMS"

worst=0
for condition in "${CONDITIONS[@]}"; do
  IFS='|' read -r name blocks capacity <<< "$condition"
  raw="$RAW_ROOT/$name"
  tables="$TABLE_ROOT/$name"
  if [[ "$mode" == "rebuild" ]]; then
    mkdir -p "$tables" "$FIGURE_ROOT/$name"
    "$PYTHON" -m src.ros2_runtime.analyze_runtime --input "$raw" --summary-output "$tables/summary.csv" \
      --figures-dir "$FIGURE_ROOT/$name" >/dev/null
    "$PYTHON" -m src.ros2_runtime.aggregate_scheduling --summary "$tables/summary.csv" --raw-dir "$raw" \
      --runs-output "$tables/runs.csv" --conditions-output "$tables/arms.csv" \
      --paired-output "$tables/paired.csv" --by-scenario --reference-arm latest_q10 \
      --reference-arm "guard_c${capacity}_q10" --paired-stats >/dev/null
  fi
  echo "== $name"
  status=0
  "$PYTHON" scripts/check_phase3_provenance.py --raw-dir "$raw" --summary "$tables/summary.csv" \
    --manifest "$tables/arms.manifest.json" --expect-runs "$((blocks * 3))" || status=$?
  (( status > worst )) && worst=$status
done
exit "$worst"
