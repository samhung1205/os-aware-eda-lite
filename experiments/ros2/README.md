# ROS2 Experiment Scripts

These scripts drive the ROS2 MobileViT/UAV pipeline checked in under `src/ros2_uav_pipeline/` (default `ROS2_LAUNCH_TARGET`), or an installed equivalent package (`ROS2_LAUNCH_TARGET=""` + `ROS2_PACKAGE` / `ROS2_LAUNCH_FILE`). They are parameterized through environment variables. Phase 2 / Batch 1 ran a 5 FPS / 20 s MobileViT-XXS smoke test with them on the Linux server (`report/PHASE2_BATCH1_RESULT.md`); Phase 2 / Batch 2 ran the formal constrained baseline through `scripts/run_baseline_experiments.sh` (`report/PHASE2_BATCH2_RESULT.md`). Environment: `conda env create -f environment.yml` (ROS 2 Humble, Python 3.10, pinned `requirements-ros2.txt`).

The main ROS2 experiment path is FPS, QoS depth, and artificial overload sweeps. YOLO-specific execution is legacy/paused.

Common environment variables:

```bash
export ROS2_WORKSPACE="$HOME/ros2-mobilevit-uav-pipeline"
export ROS2_SETUP="$ROS2_WORKSPACE/install/setup.bash"
export ROS2_PACKAGE="mobilevit_uav_pipeline"
export ROS2_LAUNCH_FILE="mobilevit_uav_pipeline.launch.py"
export DATASET_PATH="$PWD/data/raw/images/coco128/images/train2017"
export RESULTS_DIR="$PWD/results/raw/ros2"
export MODEL_NAME="mobilevit_xxs"   # timm model name, random-init weights (pretrained=False)
# MODEL_PATH is not supported (no weight file is loaded) and makes the scripts exit with status 2.
# Optional batch tag; must be new for every batch (default: <timestamp>_<pid>).
# export RUN_TAG="20261110T120000_batch1"
```

Run scripts from the project root:

```bash
bash experiments/ros2/run_fps_sweep.sh
bash experiments/ros2/run_qos_sweep.sh
bash experiments/ros2/run_overload_sweep.sh
```

Optional COCO128 image-folder input can be prepared with:

```bash
bash experiments/ros2/prepare_coco128.sh
```

COCO128 is used only as a compact image stream source for ROS2 runtime pressure tests. It is not a YOLO training or evaluation experiment in this project.

The scripts build command lines using `ros2 launch`. The launch file accepts `dataset_path`, `input_fps`, `qos_depth`, `model_name`, `fake_inference_delay_ms`, `deadline_ms`, `resource_profile`, `scenario`, `output_csv`, `run_id`, and `warmup_frames` (`model_path` was removed: it was never read, and passing it is now an error). The detector creates `timm.create_model(model_name, pretrained=False)` (random weights: latency only, no accuracy) and exits instead of falling back to another model if that fails. QoS sweeps vary only the subscriber depth (BEST_EFFORT, KEEP_LAST `qos_depth`); the publisher stays RELIABLE depth 10. If your adapted launch file uses different argument names, update the variables or launch argument names in the scripts instead of changing the analyzer.

Each sweep point is one run: the scripts pass a unique `run_id` and write `$RESULTS_DIR/<run_id>.csv`, where `run_id = <scenario>_<model>_<resource_profile>_<fps>fps_qos<depth>_d<delay>_<RUN_TAG>`. A sweep point stops with an error if its CSV already exists, so re-running never appends to or overwrites earlier data. Each run also writes `$RESULTS_DIR/<run_id>.publisher.csv` (published frames, used for complete drop accounting).

A sweep point succeeds only if it was still running when `timeout` stopped it (exit 124) and the detector CSV has data rows. If the launch ends earlier (for example the detector fails at start-up; the launch file shuts down as soon as either node exits), the script stops with an error and renames that run's CSVs to `*.failed`. `WARMUP_FRAMES` (default 10) marks the first processed frames of every run as warm-up.

Before launch, metadata records `dataset.image_count` and `dataset.sha256`, calculated from the sorted JPEG filenames and their individual SHA-256 digests. Keep the input directory fixed throughout a session. Missing inputs abort metadata collection, and a JPEG that cannot be decoded ends the publisher and invalidates the run.

### Linux integration smoke

Activate the ROS 2 Humble environment and run `bash scripts/run_ros2_smoke.sh` from the repository root. It generates four small JPEGs in a temporary directory, starts the real nodes under Legacy and Deadline-Guard, and checks publisher accounting, inference timings and the recorded dataset fingerprint. It also sends a corrupt fixture through the launch path to verify failure handling. The smoke uses disposable logs and the default middleware transport without benchmark resource limits. CI runs the same test in the [official Humble image](https://github.com/docker-library/official-images/blob/master/library/ros).

Before each launch the scripts write `$RESULTS_DIR/<run_id>.meta.json` (`python3 -m src.ros2_runtime.run_metadata`, run from the repository root): git commit, OS/kernel, CPU, Python/torch versions, `ROS_DISTRO` / `RMW_IMPLEMENTATION` / DDS transport variables, node QoS, `net.core.*` buffers as read, the experiment parameters, and requested (`REQUESTED_CPUS`, `REQUESTED_MEMORY_MAX`) vs effective limits with a `measurement_class`. A run whose requested limits cannot be verified fails before launch unless `ALLOW_UNVERIFIED_LIMITS=1`.

The scripts never run `sudo` or change sysctls, cgroups or conda/RoboStack setup. Do not report generated CSVs as measured runtime data unless they came from a real ROS2 run and `python3 scripts/check_runtime_provenance.py` reports `VERIFIED`.

## Same-host DDS transport

With the RMW default transports and `net.core.rmem_max = 212992`, BEST_EFFORT delivery of the ~0.4–1.2 MB COCO128 frames lost 50–85% of frames at 5 FPS (CycloneDDS/UDP ~99%). `fastdds_shm_large.xml` switches Fast DDS to a shared-memory-only transport with a 16 MB segment (no sudo, process-local):

```bash
export FASTRTPS_DEFAULT_PROFILES_FILE="$PWD/experiments/ros2/fastdds_shm_large.xml"
export ROS_DOMAIN_ID=87   # unused domain on a shared host
```

The profile path, SHA-256 and parsed transports are recorded in each `<run_id>.meta.json` (`dds_profile`). Keep one transport setting per comparison.

Runtime verification (Phase 2 / Batch 2): every launch is accompanied by `python3 -m src.ros2_runtime.runtime_probe` in the same scope, which writes `<run_id>.probe.json` (UDP sockets and `/dev/shm/fastrtps_*` segment sizes of publisher and detector, per-node CPU / RSS / affinity / nice, cgroup memory, host load, busy time of the allowed CPUs and their SMT siblings). With an SHM-only profile, a run whose nodes opened a UDP socket or mapped no segment of the configured size is failed and renamed to `*.failed` (a malformed XML that Fast DDS rejects falls back to UDP + 512 KB SHM and is caught this way). `RUNTIME_PROBE=0` disables the probe; `REQUIRE_DDS_VERIFIED=0` keeps the probe but not the gate. After each launch the scripts wait up to `NODE_EXIT_TIMEOUT` (15 s) for its nodes to exit before the next run.

## Scheduling sweep (Phase 3 / Batch 1)

`run_sched_sweep.sh` runs one launch per arm of `SCHED_ARMS` (`legacy_qos:<depth>`, `fifo`, `latest_frame`, `adaptive`) at one `MODEL_NAME` / `INPUT_FPS` / `FAKE_DELAY_MS`, in the given order; `scripts/run_baseline_experiments.sh` runs it with `SWEEPS=sched` inside the same taskset / systemd-run / nice scope as the baseline. Application arms use DDS KEEP_LAST `SCHED_DDS_DEPTH` (default 10; the ingestion callback drains it continuously) and an application queue of `QUEUE_CAPACITY` (default 5). Policy parameters: `FIFO_OVERFLOW`, `ADAPTIVE_WINDOW`, `ADAPTIVE_QUANTILE`, `ADAPTIVE_MARGIN_MS`, `ADAPTIVE_OVERLOAD_THRESHOLD`; `INTRA_OP_THREADS` (default 1, all arms). Every value goes to `<run_id>.meta.json` (`experiment.*`, plus `scheduler_arm`, `arm_position`, `run_tag`) and the applied configuration to every CSV row. Default `RESULTS_DIR` is `results/raw/ros2_phase3_pilot` — never the Phase 2 `results/raw/ros2`.

`run_sched_pilot.sh` is the interleaved short A/B driver: `REPEATS` × `PILOT_CONDITIONS` (`model:fps`), condition order reversed on even repeats, arm order rotated per (repeat, condition); it refuses a dirty git tree and `DRY_RUN=1` prints the plan only.

## Formal scheduling A/B benchmark (Phase 3 / Batch 2)

- New arm `deadline_guard` (label `guard_c<C>_q<D>`): `adaptive` without the utilisation switch (ablation).
- `FPS_SCHEDULE="<fps>@<s>,..."` (optional) makes the publisher change its rate from frame 0; the run gets `scenario=sched_dynamic` and a `dyn...` rate label in the run_id, and `fps_schedule` is recorded in meta.json. Empty = unchanged fixed-rate mode.
- `run_sched_formal.sh`: `FORMAL_CONDITIONS` = `name|model|fps|delay|schedule|blocks` items (default S 20 FPS × 5 blocks; S 10, S 30, XXS 30 FPS + 25 ms delay, S 10→20→10 × 3 blocks), `SCHED_ARMS` (default all six arms), `RUN_SECONDS` (default 65), `RESULTS_DIR` (default `results/raw/ros2_phase3_formal`). Optional `|deadline_ms|queue_capacity` columns separate raw outputs and gate logs by condition. Before every block the driver checks for a clean git tree and calls `host_load_gate` (`LOAD_MAX_BUSY_PCT` 15, `LOAD_MAX_LOADAVG` 6, `LOAD_MAX_WAIT_S` 1800).

### Deadline and queue capacity sensitivity

The follow-up design uses MobileViT-S at 20 FPS with deadlines of 80, 100 and 130 ms crossed with capacities of 2, 5 and 10. It includes 18 and 30 FPS at 100 ms and capacity 5 to bracket the 20 FPS case. Each of the nine primary cells has five blocks. The two extra FPS cells have three blocks each. Every block runs Latest-Frame, Deadline-Guard and Adaptive in a rotating order, for 153 runs (about 2 h 46 min at 65 s each, plus load-gate time). Latest-Frame always has an effective capacity of one and serves as the reference at every setting.

```bash
DRY_RUN=1 bash experiments/ros2/run_sched_sensitivity.sh

# On a benchmark host with a clean committed checkout and the ROS environment active.
# Set BENCH_CPUS to two allowed, idle CPU IDs on this host.
CPU_SET="${BENCH_CPUS:?}" RESULTS_DIR="/tmp/os-aware-$(date +%Y%m%d)-session1" \
  bash experiments/ros2/run_sched_sensitivity.sh
```

Use a fresh output directory per host and date. For a replication, keep the input fingerprint and arm settings fixed and record a separate session. The script writes `plan.log`, raw logs under each condition, and `tables/<condition>/{summary,runs,arms,paired}.csv` with manifests. It runs the provenance gate for each condition and checks that all cells used the same input fingerprint. Compare per-cell paired changes in effective miss and on-time FPS for Guard vs Latest and Adaptive vs Guard. Report the host/date results separately and use the 20 FPS, 100 ms, capacity-5 cell to check replication of the original finding.

