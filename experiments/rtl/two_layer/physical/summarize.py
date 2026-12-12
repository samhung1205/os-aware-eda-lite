"""Join final ORFS timing/area with the independently checked RTL workload."""
import csv
import json
import math
import re
import sys
from pathlib import Path


def main(work):
    with (work / "cycles.csv").open() as src:
        fused = [r for r in csv.DictReader(src) if r["mode"] == "fused"]
    if [int(r["fifo_depth"]) for r in fused] != [1, 2, 3, 4, 8]:
        raise ValueError("Expected exactly one fused result for each sweep point")
    rows = []
    for run in fused:
        depth = int(run["fifo_depth"])
        subdir = Path("nangate45/two_layer") / f"depth{depth}"
        logs = work / "logs" / subdir
        final = json.loads((logs / "6_report.json").read_text())
        route = json.loads((logs / "5_2_route.json").read_text())
        synth = (work / "reports" / subdir / "synth_stat.txt").read_text()
        chip_areas = re.findall(r"Chip area for (?:top )?module .*?:\s*([\d.]+)", synth)
        if not chip_areas:
            raise ValueError("Missing mapped design area in Yosys stat")
        synth_area = float(chip_areas[-1])
        if final["finish__design__instance__count__macros"] != 0:
            raise ValueError("Expected register-based storage without SRAM macros")
        area = final["finish__design__instance__area__stdcell"]
        setup = final["finish__timing__setup__ws"]
        hold = final["finish__timing__hold__ws"]
        drc = route["detailedroute__route__drc_errors"]
        cycles = int(run["cycles"])
        if not all(map(math.isfinite, [area, setup, hold, synth_area])) or min(area, synth_area) <= 0:
            raise ValueError("Invalid area or timing metrics")
        if int(run["rtl_total_B"]) != 512 or int(run["delta_B"]) != 0:
            raise ValueError("Fused workload failed the traffic contract")
        spef = work / "results" / subdir / "6_final.spef"
        if not spef.is_file() or not spef.stat().st_size:
            raise ValueError("Missing post-route parasitics")
        rows.append([depth, synth_area, area, setup, hold, drc, cycles,
                     3 * cycles, round(area * 3 * cycles, 3)])
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["depth_B", "synth_cell_area_um2", "routed_cell_area_um2",
                     "setup_slack_ns", "hold_slack_ns", "route_drc_errors",
                     "fused_cycles", "duration_at_3ns_ns", "area_time_um2_ns"])
    writer.writerows(rows)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
