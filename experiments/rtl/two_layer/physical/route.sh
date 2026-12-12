#!/usr/bin/env bash
set -euo pipefail
cd /OpenROAD-flow-scripts/flow
for depth in 1 2 3 4 8; do
    variant="depth$depth"
    log="/work/logs/nangate45/two_layer/$variant/6_report.log"
    make DESIGN_CONFIG=/src/physical/config.mk WORK_HOME=/work \
        FLOW_VARIANT="$variant" VERILOG_TOP_PARAMS="DEPTH $depth" "$log"
done
