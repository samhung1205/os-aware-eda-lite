#!/usr/bin/env bash
# Usage: bash run.sh NEW_WORK_DIRECTORY
set -euo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
work=${1:?Provide a new directory for logs, reports, and routed layouts}
mkdir "$work"
work=$(cd "$work" && pwd)
image=openroad/orfs@sha256:28d98a8139c5091ea04ea367f86bf49bc197ec943e0a3c72cc8c7f141e8df9a9
cd "$src/../../.."
python3 -m experiments.rtl.two_layer.verify --depths 1 2 3 4 8 > "$work/cycles.csv"
docker run --rm --platform linux/amd64 --network none \
    -v "$src:/src:ro" -v "$work:/work" "$image" bash /src/physical/route.sh >&2
python3 "$src/physical/summarize.py" "$work"
