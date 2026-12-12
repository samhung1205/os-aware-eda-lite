"""Compare accepted byte transfers in RTL simulation with EDA-Lite estimates."""
import argparse
import csv
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from src.eda_lite.cost_model import estimate_subgraph_dram_traffic_kb
from src.eda_lite.model_loader import load_model_profile

HERE = Path(__file__).resolve().parent


def run_case(binary, fused, layers, size):
    result = subprocess.run([binary, f"+fused={int(fused)}"], text=True,
                            stdout=subprocess.PIPE)
    if result.returncode:
        raise RuntimeError(result.stdout)
    match = re.search(r"^COUNTS((?: \d+){7})$", result.stdout, re.MULTILINE)
    if not match:
        raise ValueError(f"Missing RTL counters: {result.stdout}")
    cycles, *counts = map(int, match[1].split())
    middle = 0 if fused else size
    if counts != [size, 0, middle, middle, 0, size]:
        raise ValueError(f"Unexpected read/write counts by memory region: {counts}")
    groups = [layers] if fused else [[layer] for layer in layers]
    predicted = sum(estimate_subgraph_dram_traffic_kb(group) for group in groups) * 1024
    if predicted != sum(counts):
        raise ValueError(f"EDA-Lite predicted {predicted} bytes, observed {counts}")
    return ["fused" if fused else "layerwise", int(predicted),
            counts[0], counts[3], counts[2], counts[5], sum(counts), sum(counts) - int(predicted), cycles]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--depths", type=int, nargs="+", default=[1, 3])
    args = parser.parse_args()
    if min(args.depths) < 1:
        parser.error("depths must be positive")
    layers = load_model_profile(HERE / "profile.json").layers
    size = int(layers[0].input_kb * 1024)
    rows = []
    with tempfile.TemporaryDirectory() as tmp:
        for depth in dict.fromkeys(args.depths):
            build = Path(tmp) / str(depth)
            subprocess.run([
                "verilator", "--binary", "--timing", "--assert", "-j", "2", "--top-module", "tb",
                f"-GN={size}", f"-GDEPTH={depth}", "--Mdir", build,
                HERE / "stream_fifo.sv", HERE / "two_layer.sv", HERE / "tb.sv",
            ], stdout=sys.stderr, check=True)
            for fused in (False, True):
                rows.append([depth, *run_case(build / "Vtb", fused, layers, size)])
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["fifo_depth", "mode", "predicted_B", "rtl_input_read_B",
                     "rtl_intermediate_write_B", "rtl_intermediate_read_B",
                     "rtl_output_write_B", "rtl_total_B", "delta_B", "cycles"])
    writer.writerows(rows)


if __name__ == "__main__":
    main()
