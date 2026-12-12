# AI Interaction Log

## 2026-05-23

Prompt summary:

- Read `AGENTS.md` and start the OS-aware EDA-Lite final project from an empty folder.
- Plan first, avoid unnecessary work, and implement the first phase only after the plan was approved.

Implementation decision:

- Start with the standalone Python EDA-Lite simulator.
- Avoid ROS2 setup, YOLO weight downloads, ONNX parsing, plotting, and external dependencies in v1.
- Use a documented simplified YOLO11n-style layer profile for simulation estimates.

Important limitation:

- EDA-Lite energy and latency values are estimates from a lightweight cost model, not real hardware measurements.

## 2026-05-25

Prompt summary:

- Continue the next implementation stage after the initial EDA-Lite simulator and README were checked.

Implementation decision:

- Add a second simplified profile, `yolo11s_simplified.json`, to compare a larger YOLO11-style workload against `yolo11n_simplified.json`.
- Add a multi-profile sweep CLI so model comparison can be reproduced from one config file.
- Update the analysis CLI to require `--plot-model` when plotting multi-model CSVs, preventing misleading figures that mix different model profiles.

Important limitation:

- YOLO11n and YOLO11s profiles are coarse estimates for simulation only. They are not extracted from full YOLO11 ONNX graphs and should not be reported as exact architecture measurements.

## 2026-05-25 ROS2 Runtime Stage

Prompt summary:

- Continue to the next stage after multi-profile EDA-Lite simulation was checked.

Implementation decision:

- Add ROS2 experiment shell scripts for FPS sweep, QoS depth sweep, artificial overload sweep, and YOLO11 model comparison.
- Keep ROS2 integration external and parameterized instead of downloading or vendoring the TA sample repository.
- Define a CSV logging contract for runtime measurements.
- Add a standard-library runtime analyzer that summarizes latency, P95/P99 latency, jitter, deadline misses, frame drops, CPU usage, and memory usage.

Important limitation:

- The repository now contains ROS2 experiment wrappers and analyzers, but it still does not contain real ROS2 measurements. Any runtime CSV must come from an actual ROS2 experiment run before being reported as measured data.

## 2026-05-25 Direction Change: Pause YOLO

Prompt summary:

- Continue to the next stage, but pause YOLO-related execution because the project plan changed and YOLO is no longer expected to be used.

Implementation decision:

- Add generic `edge_cnn_simplified` and `edge_cnn_large_simplified` profiles as the main non-YOLO model simulation path.
- Add runtime-derived OS profile support so EDA-Lite can use ROS2 runtime summary data through `os_profile_file`.
- Add a converter from ROS2 runtime summary CSV to EDA-Lite OS pressure profile JSON.
- Keep existing YOLO files as optional prior work, but remove them from the main README workflow.

Important limitation:

- `runtime_os_profiles.example.json` is an example pressure profile file, not measured data. Real runtime-aware simulation should regenerate the OS profile file from actual ROS2 summary CSV.

## 2026-05-25 Direction Change: MobileViT + ROS2 Mainline

Prompt summary:

- Integrate the teammate-provided MobileViT/UAV ROS2 direction with the current working EDA-Lite repository.
- Keep this repository as the main base, avoid vendoring unverified ROS2 nodes, and pivot the main project narrative to lightweight MobileViT plus ROS2 OS-level performance simulation.

Implementation decision:

- Add coarse MobileViT-XXS and MobileViT-S simplified model profiles for EDA-Lite simulation.
- Add MobileViT SRAM/profile/runtime-aware sweep configs.
- Move the generic ROS2 runtime analyzer implementation into `src/ros2_runtime/` and leave `src/ros2_yolo11/` as a legacy compatibility wrapper.
- Extend runtime analysis to infer dropped frames from `frame_id` gaps when explicit dropped rows are absent.
- Extend runtime-derived OS profiles and the OS-aware cost model with optional `drop_rate` communication pressure.
- Update ROS2 script defaults and documentation to use external MobileViT/UAV pipeline names instead of YOLO defaults.

Important limitation:

- MobileViT profiles are coarse simulation profiles, not ONNX-derived exact architectures.
- `runtime_os_profiles.example.json` remains example data only.
- No teammate ROS2 numbers should be reported as measured in this repo until real ROS2 CSVs are present under `results/raw/ros2/`.

## 2026-05-26 Final Report Planning Stage

Prompt summary:

- Complete the project step by step with the main topic confirmed as Vision Transformer / MobileViT.
- Avoid YOLO experiments in the mainline.
- Use a small image-folder dataset such as COCO128 only as ROS2 runtime input.

Implementation decision:

- Add `report/final_report.md` as the Markdown final report draft.
- Add `report/ros2_pipeline_integration.md` to define the teammate ROS2 pipeline files, launch arguments, and CSV contract needed before reporting measured runtime results.
- Add `experiments/ros2/prepare_coco128.sh` to prepare COCO128 under `data/raw/images/`.
- Update ROS2 script defaults to use `data/raw/images/coco128/images/train2017` as the image-folder dataset path.
- Ignore raw image data and downloaded COCO128 zip in git.

Important limitation:

- The local machine currently has no `ros2` command and this repo still has no measured ROS2 CSVs.
- COCO128 is an image stream input source only, not a YOLO experiment.

## 2026-05-31 ROS2 Pipeline Sync Review

Prompt summary:

- Review teammate-pushed ROS2 updates and continue the next stage.

Implementation decision:

- Update tests so `mobilevit_runtime_aware_sweep.json` can use the checked-in 22-profile `runtime_os_profiles.json`.
- Harden ROS2 node parameter handling by reading typed parameter `.value` fields instead of integer-only values for float launch arguments.
- Add Python dependency metadata for the ROS2 MobileViT pipeline.
- Allow ROS2 scripts to use either a direct checked-in launch file path through `ROS2_LAUNCH_TARGET` or an installed package launch through `ROS2_PACKAGE`/`ROS2_LAUNCH_FILE`.
- Add `report/runtime_result_provenance.md` to separate checked-in runtime-derived artifacts from missing raw ROS2 CSVs.

Important limitation:

- `runtime_os_profiles.json` contains `measured_*` profiles, but raw ROS2 CSVs and `ros2_runtime_summary.csv` are not currently checked in, so final reporting must mention that provenance gap.

## 2026-06-01 Local Reproduction Step

Prompt summary:

- Continue the next stage step by step, including dataset preparation, ROS2 runtime execution, runtime profile regeneration, and EDA-Lite figure rebuild.

Implementation decision:

- Download and extract COCO128 locally through `experiments/ros2/prepare_coco128.sh`; the dataset remains ignored by git.
- Add preflight checks to ROS2 sweep scripts so missing `ros2` or missing `timeout`/`gtimeout` fails explicitly instead of being hidden by `|| true`.
- Make baseline and OS-tuned wrapper scripts fall back when Linux-only `taskset` and `systemd-run` are unavailable.
- Keep OS-tuned UDP buffer adjustment Linux/sudo-only and skip it in unsupported environments.
- Rebuild MobileViT pure and runtime-aware EDA-Lite CSVs and figures through `scripts/rebuild_eda_lite_figures.sh`.

Important limitation:

- The local machine is macOS and does not currently provide `ros2`, `taskset`, or `systemd-run`. ROS2 raw CSV generation remains blocked until running in a ROS2-capable Linux/RoboStack environment or after installing and activating a working ROS2 stack.
- `results/raw/ros2/` still has no raw CSVs, and `results/csv/ros2_runtime_summary.csv` is still absent.

## 2026-11-09 Correctness / Reproducibility Audit

Prompt summary:

- Start moving the MobileViT + ROS2 project toward a reproducible Edge AI Runtime & Scheduling Benchmark. This stage is audit-only: no architecture rewrite, no UI.

Implementation decision:

- Add `report/audit_p0_p1_p2.md` with P0/P1/P2 findings, affected files, reproduction steps, and minimal fix suggestions.
- Add read-only `scripts/audit_repro.py` that reproduces each auto-checkable finding and prints `REPRODUCED` or `FIXED`.
- No existing source, config, or result file was modified.

Key findings:

- DP minimises a per-subgraph surrogate, not the reported `os_aware_total_cost` (memory term uses max vs sum; deadline hinge is per-subgraph vs total). Latent on current configs, reproducible on a toy case.
- Detector CSV is opened in append mode and `frame_id` restarts per run; re-runs merge and hide drops.
- `measured_*` OS profiles used by the main runtime-aware sweep cannot be rebuilt from the repo; the tracked runtime-aware CSV is stale.
- On current configs the deadline term is always zero and no OS profile changes any schedule; DP and greedy produce identical partitions.

## 2026-11-10 Phase 1 / PR-A1: ROS2 Experiment Data Integrity

Prompt summary:

- Fix audit item P0-2 so different ROS2 runs can never contaminate each other, with minimal changes on a separate branch and regression tests.

Implementation decision:

- One detector launch = one run = one CSV. Add a `run_id` (launch/node argument, default `auto`) as the first CSV column, and create the CSV exclusively so an existing file is never appended to or overwritten. The helpers live in a stdlib-only `run_log.py` so they can be unit-tested without ROS2.
- Sweep scripts build a unique `run_id` from the sweep parameters, `RESOURCE_PROFILE`, and `RUN_TAG` (default `<timestamp>_<pid>`), use it as the CSV file name, and refuse to start if the file already exists.
- The runtime analyzer groups by configuration plus `run_id`, adds a `run_id` summary column, and raises instead of silently de-duplicating when runs cannot be separated. Legacy CSVs without `run_id` remain supported as one run per file and are rejected if they contain appended runs.

Important limitation:

- Not exercised against a real ROS2 runtime in this environment; the detector change is covered by helper tests, and the scripts are covered with fake `ros2`/`timeout` executables.

## 2026-11-10 Phase 1 / Batch 1: ROS2 Measurement Correctness

Prompt summary:

- Fix audit items P1-4 (deadline), P1-5 (frame-drop accounting and grouping keys), P1-6 (timing and warm-up), plus launch reliability, on top of PR-A1, with minimal changes and no fabricated measurements.

Implementation decision:

- Checkpoint-commit PR-A1 (`a40816d`) before this batch, leaving the user's `plot_6lines.py` change uncommitted.
- Detector logs `deadline_ms`, `warmup`, `transport_ms`, `preprocess_ms`, `artificial_delay_ms` and a model-only `inference_ms`. Cross-process stamps use the host wall clock; stage durations use `perf_counter`. Unparseable frame ids stay empty and failed image conversions are logged as explicit drops instead of running inference on random input.
- Publisher writes `<run_id>.publisher.csv` (one row per published frame); the launch file resolves `run_id` once for both nodes and shuts down when either node exits.
- Sweep scripts treat only a timed end (exit 124) with data rows as success; failed runs stop the sweep and are renamed to `*.failed`.
- Analyzer: one deadline definition (`latency_ms > deadline_ms`, processed frames only), set-union drop accounting over the publisher-log window, `frame_accounting` completeness flag with empty values instead of 0% when unknown, normalised numeric grouping keys, warm-up exclusion, and appended summary columns for stage timings.
- `build_os_profiles` refuses a present-but-empty `drop_rate_pct` instead of assuming 0%.

Important limitation:

- Still not exercised on a real ROS2 runtime; node and launch behaviour is covered by stdlib helper tests, stubbed launch modules, and fake `ros2`/`timeout` executables. The EDA-Lite deadline/cost model is unchanged (next batch).

## 2026-11-10 Phase 1 / Batch 2: Scheduling & Cost Model Correctness

Prompt summary:

- Fix audit P0-1 (DP objective), P1-1/P1-2 (greedy pruning, sweep robustness), P1-3 (pure profile, ties, hard-coded profile selection, sensitivity), and the EDA-Lite side of P1-4 (deadline semantics), keeping the architecture and without fabricating improvements.

Implementation decision:

- Checkpoint-commit Batch 1 (`54667ab`) first, excluding the user's `plot_6lines.py`, SVGs, `.DS_Store`, and Office lock file.
- `dp` now minimises the reported whole-schedule cost exactly with a Pareto-label prefix DP over (additive cost, total latency, max peak), dropping coordinates whose weight is zero; the tie-break preference is part of dominance so `dp` returns the same partition as the new `exhaustive` oracle. Chosen over always delegating to exhaustive search because it stays exact without an n <= 20 limit; chosen over changing the reported cost to a per-subgraph sum because a per-subgraph memory penalty is semantically wrong.
- Deadline penalty uses `latency_multiplier * L`. The ROS2 wall-clock deadline is not copied into the simulation (units differ); the link stays the dimensionless miss rate and multiplier.
- Greedy stops scanning only at non-fusible layers. Infeasible schedulers produce `feasible=false` rows; configuration errors still abort.
- Summary reports ties (`greedy=dp`) and baseline status. Built-in `pure` profile. Six-line plot profiles moved to CLI/env vars (edited on top of the user's uncommitted `SIX_LINE_METRICS` change, which is preserved).

Important limitation:

- On the MobileViT coarse profiles no OS profile or deadline changes a schedule; only SRAM feasibility does. This is reported as-is. Runtime-aware costs with measured `latency_multiplier` up to 30.2 are dominated by the deadline term, which inherits P1-7 (cross-model normalisation) and P0-3 (unverifiable measured profiles).

## 2026-11-10 Phase 1 / Batch 3: Experiment Provenance & OS Profile Calibration

Prompt summary:

- Fix audit P0-3 (provenance), P1-7 (OS profile calibration) and P1-8 (run reproducibility) with minimal changes, without fabricating measurements or forcing the provenance check to pass.

Implementation decision:

- Checkpoint-commit Batch 2 (`9eb6341`) first. `plot_6lines.py` was staged as a Batch-2-only blob (the user's `SIX_LINE_METRICS` hunk removed in the index) so the user's change stays uncommitted in the working tree; the staged snapshot passed the tests on its own.
- Hash chain instead of a single `MANIFEST.sha256`: the analyzer writes `<summary>.manifest.json` (raw CSV / publisher log / run metadata hashes), `build_os_profiles` records the summary + manifest hashes and a `provenance_status`, every simulation CSV gets a `.provenance.json` sidecar. `check_runtime_provenance.py` distinguishes VERIFIED / BLOCKED / BROKEN.
- The 22 teammate-provided profiles are kept value-for-value but moved to `runtime_os_profiles.legacy_unverified.json` and marked `unverified`; `runtime_os_profiles.json` is reserved for verified pipeline output. The default runtime-aware config points back to the example profiles; a separate legacy config opts in to unverified data and every row/figure says so.
- Calibration per model and resource profile against the comparable idle run (not the global minimum); memory pressure against a verifiable limit (CLI, cgroup `memory.max`, host RAM) instead of max RSS. Model-specific profiles only apply to the matching `runtime_model_name`.
- Run metadata is captured by a stdlib module inside the same taskset/systemd-run scope as the launch; requested and effective limits are recorded separately and a run is `constrained` only if every requested limit is read back. Scripts never call `sudo`; the tuned wrapper only checks `rmem_max`.

Important limitation:

- No raw ROS2 data exists, so P0-3 is BLOCKED (mechanism verified only with synthetic temp data in tests) and the legacy profiles cannot be recalibrated. P1-8's cgroup/affinity read-back is unit-tested with a fake `/proc` and cgroup tree but has not run on Linux with ROS 2.

## 2026-11-10 Phase 1 / Batch 4: Engineering Quality & Reproducibility

Prompt summary:

- Close audit P2-1 … P2-6 (CI, dependencies, repo hygiene, documentation, test gaps, remaining pipeline details) as the last Phase 1 batch, without dashboards, adaptive scheduling, new models, heavy frameworks, or changes to the verified DP / greedy logic.

Implementation decision:

- Checkpoint-commit Batch 3 (`64a844f`) first, again staging a Batch-3-only `plot_6lines.py` blob so the user's `SIX_LINE_METRICS` hunk stays uncommitted; `.DS_Store` and the user's SVGs were not committed.
- CI is a thin GitHub Actions wrapper around `scripts/ci_checks.sh`, so the exact CI steps run locally. No ROS 2 and no pip install in CI: the suite is stdlib-only (enforced by a test). The provenance gate keeps `BLOCKED` as a warning and fails a `VERIFIED` status that has no raw data behind it. A repeat job runs the suite 5× without retries.
- The Batch 3 intermittent error appeared once more during this batch (124 tests, 1 error, output not captured) and could not be reproduced in ~145 further runs (sequential, concurrent clones, working tree + clone). Instead of guessing, every subprocess-based test now fails with the child's full stdout/stderr (`tests/cli_support.run_cli`), CI keeps verbose logs, and the repeat job surfaces recurrences.
- Dependencies split into an empty stdlib `requirements-sim.txt`, pinned `requirements-ros2.txt`, and a RoboStack `environment.yml` (ros-base instead of desktop; conda `opencv` instead of pip `opencv-python`, so `cv_bridge` and `cv2` match).
- Pipeline (P2-6): `create_model_strict` replaces the silent `mobilevit_xxs` fallback; the unused `model_path` is removed and rejected (launch and scripts) rather than wired to a checkpoint loader, because random-init weights are sufficient for latency and loading weights would be new functionality. Model profiles validate the `output_kb → input_kb` chain, unique names and finite numbers. QoS / jitter / percentile / random-weight semantics are documented, not changed.
- Hygiene: 18 tracked caches / `.DS_Store` untracked (`git rm --cached`, files kept on disk); `.gitignore` encodes one results policy (raw and derived CSVs tracked with their sidecars; failed runs, caches, lock files ignored), documented in `results/README.md`.

Important limitation:

- Pinned ROS 2 versions and `environment.yml` were not solved or run (no Linux / ROS 2 here). GitHub Actions has not run yet (nothing pushed); the workflow was validated by YAML parsing and by running `scripts/ci_checks.sh all` locally on macOS / Python 3.11 and the test suite on a bare Python 3.13 venv. Real measurements remain BLOCKED.

## 2026-11-10 Phase 2 / Batch 1: Linux ROS 2 Environment & Smoke Validation

Prompt summary:

- On the shared lab Linux server: build the RoboStack / PyTorch environment in an isolated conda env, verify CPU / memory constraints without sudo, run a short real ROS 2 + MobileViT-XXS smoke test (unconstrained, then constrained), keep smoke data out of `results/`, no full sweep, no push / merge.

Implementation decision:

- `environment.yml` solved unchanged; froze it in `environment.lock.yml` (prefix removed, channel order and the PyTorch CPU index restored so it is recreatable).
- Constraints: taskset (CPUs 12,14 = two idle P-cores; the CPU is hybrid) + `systemd-run --user --scope` MemoryMax (memory controller delegated; `cpu`/`cpuset` are not). Added `MemorySwapMax` (default 0) because the host has swap, and record `memory.swap.max`.
- The real run exposed a startup crash (`input_fps:=5` is INTEGER, declared DOUBLE) → `dynamic_typing` on float parameters.
- Diagnosed a 50–85% frame loss as DDS transport (RMW defaults with 212992-byte socket buffers and ~1 MB best-effort images; CycloneDDS/UDP showed kernel RcvbufErrors) by A/B runs instead of changing sysctls; added an opt-in Fast DDS SHM profile (recorded with SHA-256 in run metadata) rather than silently changing the default transport — the choice for formal baselines is left to the user.
- Publisher now starts after a subscriber is matched and the detector subscribes after loading the model (clean publisher log; analyzer already excluded pre-warm-up frames).

Important limitation:

- Smoke data only (5 FPS, 20 s, XXS); not measured evidence, not committed under `results/`. Provenance stays BLOCKED. MobileViT-S and higher FPS untested.


## 2026-11-10 Phase 2 / Batch 2: Real ROS 2 Baseline Benchmark

Prompt summary:

- Build a credible, reproducible constrained ROS 2 baseline for MobileViT-XXS / S (FPS 5/10/20/30, QoS depth 1/5/10, overload delay 0/30/80/150 ms, ≥3 independent runs), fixed RMW / SHM profile / domain / CPU 12,14 / MemoryMax 4G / swap 0; verify the DDS XML is actually loaded; separate transport loss, overload and queue drops; no scheduler, no dashboard, no sudo, no push / merge.

Implementation decision:

- Runtime DDS verification instead of trusting the env var: a read-only probe in the launch scope checks UDP sockets and Fast DDS `/dev/shm` segment sizes of both nodes; validated with negative controls (no XML → 7 UDP sockets + 512 KB segment; malformed XML → Fast DDS XMLPARSER error, fallback detected, run failed).
- Kept the existing sweep scripts / analyzer; only appended summary columns (P50, offered / processed FPS, service time) and added an aggregation step that treats runs, not frames, as replicates.
- Low priority (`nice 10`) on two idle P-cores, swap disabled; formal set required a clean git tree.
- XXS was not overloaded at 30 FPS (ρ ≈ 0.57), so after the capacity analysis (service ≈ 19 ms → ~52 FPS) a small 40/50/60 FPS extension was run instead of tuning parameters for larger drop numbers.
- A probe artefact (previous run's detector still exiting at the next probe's first sample, ~0.2 s overlap with start-up only) was diagnosed with a 0.1 s PID trace; fixed by waiting for node exit between runs and per-pid CPU accounting; the affected probe CPU column is blanked, the measurement windows were shown to be unaffected.

Important limitation:

- Shared host with `powersave` governor and no cpuset isolation: MobileViT-S inference varies 52.6–64.6 ms across runs, which makes drop rates near capacity vary (S at 20 FPS: 8.5–20.7 %). Weights are random-init (latency only). Tuned (rmem) experiments not run.


## 2026-11-11 Phase 3 / Batch 1: Runtime Scheduling & Queue Management

Prompt summary:

- Implement and compare FIFO, Latest-Frame and Deadline-Aware Adaptive frame scheduling in the same ROS 2 + MobileViT pipeline: separate ingestion from inference (bounded application queue, one inference worker), keep QoS depth 1/5 as the legacy baseline, extend logging / analyzer (queue wait, frame age, drop reasons, DDS vs policy vs shutdown drops), same Batch 2 controls, regression tests, short interleaved Linux pilot; no push / merge, no EDA-Lite or dashboard changes, Phase 2 artifacts untouched.

Implementation decision:

- Policies live in a stdlib module (`scheduling.py`) with pure `admit` / `select` functions and a lock + condition-variable `FrameScheduler`, so semantics, the queue bound, the accounting invariant and shutdown are tested without ROS. `legacy_qos` stays the default and is the untouched Phase 2 code path.
- Adaptive uses only past information (P90 of the last 32 completed non-warm-up service times, arrival rate at ingestion, current queue); parameters were fixed before any pilot data (quantile 0.9, window 32, margin 0, overload threshold 1.0) and not tuned afterwards.
- The first real smoke run showed the worker-thread arms computing ~35 % faster than the legacy arm. Isolated outside ROS: with the node's import order, OpenMP work on the main thread runs on ~1 core even with 2 threads, while a worker thread uses 2; OpenCV's OpenMP helper additionally busy-spins (~20 % CPU) in a worker thread. Rather than accept a confounded comparison, added an explicit `intra_op_threads` control (torch + OpenCV) set to 1 for every arm (equal to the effective Batch 2 behaviour) and recorded it per row.
- Pilot data goes to `results/raw/ros2_phase3_pilot/` so the verified Phase 2 chain (`results/raw/ros2` → runtime summary → OS profiles) is not touched.

Important limitation:

- Pilot only (3 repeats × 40 s, 4 conditions); the host is shared, governor `powersave`, and service time drifts between sessions (XXS ~16 ms today vs 18.4 ms in Batch 2), so XXS 60 FPS is near ρ ≈ 1 rather than clearly overloaded. Not a formal benchmark.


## 2026-11-11 Phase 3 / Batch 2: Formal A/B Benchmark & Adaptive Validation

Prompt summary:

- Formal, reproducible interleaved A/B benchmark of the scheduling arms (S 20 FPS × ≥ 5 paired 60 s blocks; S 10 / 30, XXS controlled overload, a dynamic S 10 → 20 → 10 FPS condition × ≥ 3 blocks); a minimal `deadline_guard` ablation (same estimator / feasibility check as Adaptive, no utilisation switch); clean git state for every run; an independent Phase 3 provenance check; pre-declared metrics; paired statistics; no tuning of Adaptive; no push / merge.

Implementation decision:

- `deadline_guard` is one branch inside the existing adaptive selector (`overloaded = True`), so the two arms share every line of code except the switch. Adaptive's parameters and params text are unchanged from Batch 1.
- Dynamic load = publisher `fps_schedule` (`10@20,20@20,10@20`, measured from frame 0, timer period changed in place); `@` instead of `:` because ROS 2 parameters are YAML-parsed (`10:20` → 620). Fixed-rate mode and the publisher log format are unchanged; the phase of each frame is derived from its publish time.
- Measurements ran from a separate detached git worktree at the measurement commit, so editing analysis code in the main checkout could not make `git.dirty` true (the Batch 1 defect). A host load gate (CPU_SET + SMT siblings, loadavg) ran before every block; results were byte-compared after copying into the repository.
- Primary metrics (effective miss, on-time FPS) and comparisons were fixed before analysis; the unit is the run, paired within blocks; 95 % t-intervals and exact sign-flip p-values are reported, with the caveat that n = 3–5 blocks.

Important limitation:

- Adaptive's utilisation switch never changed a decision that mattered: Deadline-Guard matched it in every condition. The improvement over Latest-Frame comes from the feasibility check (drop-and-wait), and only exists when one inter-arrival time + service time exceeds the deadline (S 20 FPS, dynamic phase 2), not at S 30 FPS or XXS + 25 ms. Single host, random-init weights, one deadline (100 ms), one parameter set.


## 2026-11-12 Phase 4: Dashboard & Portfolio Finalization

Prompt summary:

- Turn the project into a portfolio piece: a lightweight static dashboard (Overview, Baseline, Scheduling, Mechanism, Evidence + a separate EDA-Lite simulation entry) generated reproducibly from the verified Phase 2 / Phase 3 tables only; tests for the data pipeline; README rewrite with architecture diagram and screenshots; local preview via VS Code Remote SSH without exposing ports; no change to policies, cost model or measurement data; no push / merge.

Implementation decision:

- One stdlib builder (`src/dashboard/build_data.py`) computes every KPI and finding sentence from the CSVs and re-verifies all SHA-256 manifests; the front end (vanilla JS, inline SVG, no CDN) only formats. Output is deterministic so CI can byte-compare it (`--check`, exit 3 STALE). Missing input → BLOCKED, tampering / pilot / non-constrained / non-builtin simulation rows → BROKEN, and nothing is written.
- Data is shipped as `dashboard_data.js` (`window.DASHBOARD_DATA`) besides the JSON, so the page also works from `file://`.
- Headline capacity uses saturated throughput (processed FPS of overloaded runs, S 16.7 FPS) instead of 1000 / service time (16.8), because the former is what the detector actually delivered; both are shown.
- Comparisons involving the legacy path are tagged `cross_architecture` and drawn in a separate panel; Adaptive − Guard is shown in every view where Guard appears, with "no measurable benefit (not an equivalence test)".
- Added `scripts/check_table_regeneration.py` (raw → tables, compared to committed files) to the CI dashboard step. Phase 3 tables regenerate byte-identically; the two Phase 2 per-run tables match on all committed columns (the analyzer later gained 20 columns), so they were not rewritten.
- The detailed README manual moved unchanged to `docs/REFERENCE.md`.

Important limitation:

- The dashboard shows one host and small block counts; it states this, reports intervals and sign counts, and makes no significance, cross-hardware or energy claim. EDA-Lite numbers are labelled estimates on a separate page and do not feed any KPI.


## 2026-11-12 Final QA & Release Preparation

Prompt summary:

- Final QA before a public release: browser review of every dashboard view (desktop / phone, light / dark, filters, tooltips, tables), public-release safety (secrets, identifiers, third-party data), engineering re-verification, PR / release preparation, `report/FINAL_QA.md`; only minimal fixes for evidenced problems; no push / merge / deploy.

Implementation decision:

- Drove real Firefox through geckodriver with a stdlib WebDriver client and an in-page layout audit (132 states, 447 SVGs; true 390 px via an iframe because Firefox windows cannot be that narrow). Every reported defect was reproduced before fixing; detector artefacts (line-box overlap, hover right after scroll, Tab past the document) were triaged and documented instead of "fixed".
- Fixed 8 UI defects with small changes in `charts.js` / `style.css` (keyboard tooltip lost on scroll, decorative marks swallowing hover, labels leaving the panel on narrow screens, dark-mode CI strip ticks, clipped minus sign).
- Found that GitHub's default shallow checkout makes the Phase 3 gate BROKEN (measurement commit missing) although local CI passes; reproduced with `git clone --depth 1`, fixed with `fetch-depth: 0` on the gate job plus a regression test, and documented that the PR must be merged with a merge commit (squash / rebase would orphan `7f0f160`).
- Independently re-derived all 525 paired estimates shown by the dashboard from the per-run table (0 differences).
- Release safety: no secrets / keys / private IPs. Lab hostname, personal email and home paths in reports and the username / uid inside hashed raw metadata are listed with recommendations; raw metadata is deliberately not edited (it would break provenance). No LICENSE exists — left to the owner (teammate commits on `main`); README gained a third-party notice (COCO images are not redistributed).

Important limitation:

- Browser QA covered Firefox only; Chromium / Safari were not available on the server.


## 2026-11-12 Dashboard Visual Design Refinement

Prompt summary:

- Final visual refinement of the dashboard on `phase4/ui-refinement`: critique first, one design direction, edit the existing front end, verify in a real browser; no data / KPI / provenance / runtime / cost-model changes; Guard and Adaptive side by side; `report/UI_REFINEMENT_RESULT.md`.

Implementation decision:

- Restrained instrument-like direction: cool neutral tokens, a 1.2 type scale and a 4–72 px spacing scale in `style.css`; no eyebrows, all-caps labels or colored border-left callouts; the arm colors stay bound to their arms.
- The Overview now leads with a positioning question, a one-sentence system description, a data-driven answer, and a chart in which Latest / Guard / Adaptive share one zero-based axis with their paired CIs. Guard and Adaptive are never framed as winner and runner-up.
- Scheduling: the main chart shows only the three same-architecture arms (auto zero-based axis), so the main result is no longer compressed by FIFO / legacy at 100%. The full six-arm 0–100% chart is kept and shades the range the main chart covers. Per-block paired differences are drawn as open circles only when their mean reproduces the reported paired mean (15/15 condition × metric combinations matched), so the display cannot contradict the KPI table.

Important limitation:

- Follow-up (owner decision): the project name is unified as "OS-Aware Edge AI Runtime" (dashboard, README, AGENTS.md, architecture title, package docstring, setup script, draft final report). "EDA-Lite" now names only the simulator, and "OS-aware" EDA-Lite rows keep their technical meaning; historical log entries were not rewritten.
- Cross-browser check with Playwright Chromium 158 (Blink, as in Chrome) and WebKit 27.2 (Safari's engine), installed in a scratch directory only: 90 layout states per engine with 0 problems, 0 JS errors, all filters / deep links / hover / keyboard / touch checks pass (the only miss is a sub-pixel bar segment that also misses in Firefox).
- System fonts (no bundled typeface); WebKit on Linux stands in for Safari, so a check on real macOS / iOS Safari is still recommended.

## 2026-11-12

Prompt summary:

- Rewrite the top-level README as a Traditional Chinese user manual (English technical terms kept) and move the development / research record out of it into `docs/` as reports.

Implementation decision:

- `README.md` now covers what the project is, requirements, quickstart, dashboard usage (views, URL parameters, serve script, rebuild exit codes), EDA-Lite usage, ROS 2 experiments, provenance checks, tests / CI, layout, FAQ, limitations and notices.
- Former README content moved, translated, to `docs/RESEARCH_REPORT.md` (findings, mechanism, methodology, limitations, future work), `docs/DATA_PROVENANCE.md` (data chain, gates, regeneration, CI) and `docs/DEVELOPMENT_HISTORY.md` (phase history + categorized index of `report/`); `docs/README.md` indexes them. No numbers changed; `report/` files are unchanged.
- Follow-up after the Final Visual Polish: README dashboard section updated for the Overview hero result, enlargeable architecture diagram, mobile **Sections** menu and the *Measured* / *Concept illustration* labels; `docs/DEVELOPMENT_HISTORY.md` and `docs/README.md` list the `polish_*` screenshots.

## 2026-11-12 Dashboard Final Visual Polish

Prompt summary:

- Final polish within the existing design: stronger Overview main result, enlargeable architecture diagram, accessible mobile navigation, a labelled Deadline-Guard concept illustration, and evidence-matched technical wording.

Implementation decision:

- Hero result values come from `D.kpis` / `armRow()`; Adaptive is shown beside Deadline-Guard, not as the winner. Limitations note added under the hero.
- Mobile nav: collapsible button + vertical list (`assets/nav.js`), all six destinations on both pages.
- Concept illustration uses fixed example values and is labelled as such; only the deadline is read from the bundle. The measured chart is tagged Measured.
- Wording: "pre-registered" → pre-specified (internal plan, no external registration); no "identical host state"; "predicted to miss" instead of "certain to be late". Builder strings changed and the bundle rebuilt: 8 string fields changed, 0 numeric fields.
- Verified in Firefox, Chromium 158 and WebKit 27.2; CI exit 0. Not committed.

## 2026-11-12 Release v1.0.0 Preparation

Prompt summary:

- Final release preparation on a release branch: confirm history (7f0f160 still an ancestor), add an MIT LICENSE if no conflict, add a verified GitHub Pages workflow for `dashboard/`, check public information and subpath readiness, re-run all checks, commit. No push, merge, main change or visibility change.

Implementation decision:

- License: a second contributor's code is still in HEAD and the git author name is not a legal name, so the owner was asked first. Owner decision: the contributor consented; copyright holder "samhung1205 and contributors". `src/ros2_uav_pipeline/package.xml` / `setup.py` keep `license TODO` because editing the Phase 3 gate's runtime paths would make it BROKEN.
- Pages: the existing untracked draft workflow was kept (same structure and verified action versions) and documented; checks call the gate scripts directly so BLOCKED also stops a deployment. New tests pin the check order, `fetch-depth: 0`, the `dashboard`-only artifact, relative dashboard paths and the license.
- Identifying strings in older `report/` files were reported, not edited (owner decision, as in FINAL_QA §3.2). Details: `report/RELEASE_v1.0.0.md`.

## 2026-11-12 GitHub Pages permission fix

Prompt summary:

- First Pages deployment failed in `actions/configure-pages@v5`: "Get Pages site failed. HttpError: Resource not accessible by integration". Minimal fix on `fix/pages-permissions` from the merged `main`; check the Node.js deprecation warning separately.

Implementation decision:

- Root cause: the build job had no `permissions` block and inherited the workflow-level `contents: read` only, so its token could not read the Pages site. Fix: job-level `contents: read` + `pages: read` on build (an uncommitted workflow-level `pages: read` edit was moved there); deploy unchanged; no PAT, secrets or `enablement`.
- `configure-pages` v5 → v6 (v6.0.0 only moves to Node 24; same inputs / outputs). The warning was not the cause of the failure. `deploy-pages` / `upload-pages-artifact` v4 → v5 left for later.
- New test pins the per-job permissions; it fails on the previous workflow. Details: `report/RELEASE_v1.0.0.md` §8.

## 2026-11-12 Dashboard English / Traditional Chinese toggle

Prompt summary:

- The dashboard was English-only; the owner wanted Traditional Chinese for their own reading and presentations while keeping English for a professional public version. A language toggle was agreed, English by default; ask when unsure.

Implementation decision:

- Owner decisions: technical terms (policy names, metrics, statistics) stay in English in the Chinese version; nav is translated; builder-generated sentences also get Chinese versions ("try it, remove if it reads badly"); a Chinese architecture diagram; README page names aligned with the nav.
- `assets/i18n.js`: `?lang=zh-TW|en` > localStorage `dashboard-lang` > English; switching saves and reloads. UI strings use `L(en, zh)`; static HTML uses `data-zh*` attributes. English output verified identical to before apart from the toggle button (headless Firefox text dump).
- `build_data.py` adds `*_zh` sibling fields formatted from the same values as the English; a new test checks every `_zh` field exists and quotes the same numbers, with the same wording guards. English fields and numbers unchanged; bundle rebuilt.
- `assets/architecture_zh.svg` is a text-only copy of the English diagram (same geometry); two lines shortened to fit. Condition names, control-variable names and `drop_cause` codes stay English on purpose (README §4.5).
- 271 tests OK, `ci_checks.sh all` exit 0. Merged to `main` locally (no `gh` on this machine, so no PR); CI and Pages deploy succeeded.

## 2026-11-16 Dashboard design critique and fixes

Prompt summary:

- `/impeccable critique` of the dashboard (27/40; two P1, three P2), then fix everything in order: navigation and accessibility, a regime-map hero, copy, colour semantics, narrow widths, polish. Branch `fix/dashboard-nav-a11y` from `main` (with the language toggle).

Implementation decision:

- Overview hero now shows the regime boundary instead of the single winning condition (owner chose "redo as a regime panorama"): per fixed-rate condition, the newest frame's worst-case finish (waiting up to one inter-arrival interval only when overloaded + measured service time) against the deadline, next to Guard − Latest with block dots and 95% CI, all from `mechanism.feasibility` and the runs. The S · 20 FPS headline numbers stay below it; the per-run dot and forest charts remain on Scheduling. The Mechanism feasibility chart uses the same first-order rule (no waiting below ρ = 1).
- Colours: policy colours only for arms; models use neutral weights (`--model-*`); EDA-Lite schedulers use an amber estimate family (`--e*`, layerwise dashed). Light-mode series and `--muted` raised to WCAG contrast.
- Charts: one tab stop per chart with arrow-key movement; mark names carry the tooltip values; P99 slope and simulation axes start at 0. No data, builder or bundle change (`build_data --check` CURRENT).
- Copy: glossary ("How to read this page"), computed Ablation subtitle and block counts, no hard-coded "off this scale", legend matches drawn lines, readable OS profile names in built-in order.

## 2026-11-17 Dashboard redesign: timing-diagram visual language and view split

Prompt summary:

- Refactor, optimise and restyle the dashboard as a front-end / UI-UX engineer, using the installed design skills; ask when unsure. Branch `feat/dashboard-redesign` from `fix/dashboard-nav-a11y`.

Implementation decision:

- Owner decisions: full visual redesign plus code refactor (content, numbers, five views and the measured / estimate split unchanged); primary audience is GitHub Pages portfolio visitors; self-hosted open-source fonts allowed (B612 / B612 Mono, SIL OFL, ~67 KB, downloaded with approval into `dashboard/assets/fonts/` with `OFL.txt`); English stays the default.
- Visual direction "Timing Diagram", chosen by the owner from a direction round: the site is drawn in real-time-scheduling notation (time axis, release arrows, open bar = waiting, solid = measured service, red = past the deadline, hatch = estimated, dashed line with a down arrow = deadline). Figures sit between ink rules instead of cards; the lead figure is an inverted ink plate; navigation is a time axis with a filled arrow on the current view; controls are joined ink strips.
- Overview regime map rebuilt as a timing diagram: one lane per fixed-rate condition with dimension lines (wait + service) on the traced lane (S · 20 FPS by default; hover / focus traces any lane), a one-time playhead sweep on first load (skipped with reduced motion). Same data and first-order rule as before.
- Code: the 714-line `app.js` split into `app.js` (data check, lookups, routing), `ui.js` (shared controls / tables / key-measurement list) and `views/<view>.js`; `simulation.js` reuses `ui.js`. Stat tiles replaced by a key-measurement list; segmented controls gain arrow-key movement; programmatically focused headings no longer show a focus ring.
- Architecture diagrams restyled as square line art (geometry and text unchanged). No data, builder or bundle change.
- Product and design context recorded in `PRODUCT.md`; the Impeccable working files live in `.impeccable/`.
- Independent finish review (two rounds): the first viewport now shows all four lanes at 1440 × 780; past-deadline time is a red 45° hatch everywhere; a millisecond ruler runs across the top of the lanes; FIFO / legacy arms moved to greys so colour belongs to the three compared policies; the architecture diagram is a ruled figure; wide tables fade their hidden edge on phones. The owner chose to condense the Overview plate's measurement table to the two values not shown elsewhere on that view (Guard − Latest under the load step, constrained run count); Adaptive − Latest and saturated throughput stay on the Scheduling and Baseline views.
- `DESIGN.md` (repo root) records the shipped design system; README screenshots in `docs/images/` regenerated. Full test suite: 271 tests, the same 10 `test_ros2_run_integrity` shell-script failures on macOS as the base commit (pre-existing, unrelated).

## 2026-11-17 Dashboard critique round 2 and fixes

Prompt summary:

- `/impeccable critique` of the redesigned dashboard (29/40; two P1, three P2), then fix all five issues and the minor ones in order (harden, layout, distill, clarify, typeset, polish) and re-run the critique. Branch `fix/dashboard-critique-r2` from `main`.

Implementation decision:

- Hero figure: lanes are focusable in row order and the keyboard enters on the traced S · 20 FPS lane; block dots name their condition and trace their lane on focus; ticks / labels are hidden from screen readers (the labelled marks carry the numbers); hover no longer shows a tooltip over the lanes (keyboard focus still does). The traced lane's Guard − Latest difference is set large with its interval; a zero-width interval at 0 is labelled "no misses under either policy".
- First viewport: on short laptop screens (≤ 860 px tall) the question steps down to 46 px and the plate head is tighter, so all four lanes fit at 1280 × 720. The legend and a one-line key to ρ, pp and block moved under the figure; the full glossary sits in the plate foot.
- Overview copy: the S · 20 FPS result is no longer repeated in the findings list (the guard and regime findings are the figure); overview numbers use one decimal throughout.
- Owner decision: in dark mode the lead plate inverts to a white drafting sheet (light tokens and policy hues) instead of a dark band on a dark page.
- Consistency: Mechanism's feasibility chart draws release arrows and the red past-deadline hatch like the hero; the concept figure's "Serve" is neutral ink (not the measured green); the architecture diagrams embed B612 (an `<img>` cannot use the page fonts) and colour the Latest-Frame chip; every measured figure carries a Measured stamp (the header stamp is dropped on phones); simulation key values use the estimate amber; sentence-case headings; remaining UI labels translated.
- Routing: a view's kept selection is written back into the URL (a copied link shows what is on screen); an unknown hash shows a note above the overview.
- Type: line lengths moved from `ch` to em (B612's "0" is 1.3× its average glyph, so the old caps allowed ~30% longer lines); 15 px joined the type ramp as `--fs-prose`; other off-ramp sizes moved to tokens. `DESIGN.md` updated.
- The repository is named as text in both footers and the Evidence note, not linked: `tests/test_dashboard.py` forbids any `http(s)` `href` in the dashboard. No data, builder or bundle change (`build_data --check` CURRENT).

## 2026-11-17 Dashboard critique round 3 and fixes

Prompt summary:

- Re-run `/impeccable critique` after the round-2 fixes (still 29/40, but on a new set of deeper issues; the round-2 issues were confirmed fixed and the detector advisories fell from 20 to 4). Owner: commit round 2 first, then fix all five new issues and the minor ones, notation and data framing first; dropped frames get a dashed outline.

Implementation decision:

- Notation: dropped frames are a dashed outline (the open bar stays "waiting"); `hbars` splits bars at a deadline reference marked `split` and draws the part past it as the red hatch (Baseline queue-depth latency, Mechanism frame age).
- Data framing: the Baseline delay chart title is computed from the runs (MobileViT-S is already overloaded at 20 FPS with no delay; the delay pushes MobileViT-XXS past ρ = 1); the dynamic condition's context gives the run-average ρ and names the phase above the bundle's service capacity instead of calling it "not overloaded". Baseline throughput chart draws each model's service-time limit from the bundle.
- First viewport: the answer names the rule (waiting + service can pass the deadline); the Δ head names the metric; the term key adds S / XXS and + 25 ms. The plate drops its two-item measurement list (the load-step result stays in Findings, run and hash counts move into the figure note) and the paired line no longer repeats −10.7 pp.
- Keyboard: up / down move between lanes, left / right through a lane's block dots; a lane's keyboard tooltip is anchored inside the lane plot; a resting pointer no longer marks a second lane; the architecture image is one tab stop with its alt text, plus one "open full size" link.
- Minor: measures on the single-column `.prose-cols` and `.limits` text, zh headline keeps "該跳過哪些 frame" together, one condition choice shared by Scheduling and Mechanism, a builder-enforced check shown as "enforced" rather than "passed", full SHA-256 on hover, remaining zh strings, noscript names the `.js` bundle. No data, builder or bundle change.

## 2026-11-17 Dashboard critique round 4, repository link and PR

Prompt summary:

- Handle the open items in order: clickable repository link, refreshed README screenshots, push, re-run `/impeccable critique` (28/40; detector: 3 advisories, all false positives). Owner: fix the two P1 and two small P2, then open a PR; the Simulation control rework stays for later.

Implementation decision:

- Owner approved relaxing the frontend test: `tests/test_dashboard.py` allow-lists exactly the repository URL as an `<a href>`; `src=` and every other external URL stay forbidden (`PRODUCT.md` records the exception).
- README screenshots in `docs/images/` regenerated with headless Chrome from the current build (light scheme, 1440 px; phone 500 px).
- Glossary: a 95% interval that excludes 0 is described as a statement about the mean under the t-model; sign consistency across blocks is the separate block count (the old wording conflated them).
- First viewport: the term key (Δ effective miss, pp, ρ, S / XXS, + 25 ms) moved into the plate head; on short screens the space above the plate is tightened so all four lanes still fit at 1280 × 720. The zh headline keeps 邊緣偵測器 together. Reference-line labels no longer collide with the Baseline throughput curves or end labels.

## 2026-12-02 — Follow-up after project review

- The user asked to implement the review recommendations in order. Updated the final report from the verified Phase 2/3 evidence and kept the original raw data and formal tables.
- Added an ordered JPEG content digest to run metadata, removed black-frame substitution, and added a real ROS 2 Humble integration smoke. The smoke checked Legacy and Deadline-Guard launches and verified that a corrupt JPEG invalidates the run. Temporary smoke outputs are functional test evidence. The historical gate now pins the exact original measurement commit. New datasets require a consistent input digest and matching runtime source.
- Added an interleaved sensitivity protocol covering deadline and queue capacity across 51 blocks (153 runs). It preserves a separate evidence chain for each condition and session. No new sensitivity measurements have been included in the report.
- Re-ran EDA-Lite for XXS and S using the 75 hash-verified Phase 2 OS profiles. The 900 simulation rows show variation in the estimated cost and the same partition within each model/scheduler/SRAM combination.

### 2026-12-12 · Dashboard 閱讀順序

首頁以第三階段主要條件的配對差值作為入口，讓讀者能接著比較排程、探索 SRAM 模擬或驗證量測。固定速率比較圖與架構圖可按需展開。模擬頁先說明層間資料重用，再提供完整數值摘要。

### 2026-12-12 · 兩層融合 RTL 驗證

選用無權重的 INT8 ReLU 與飽和乘二，以隔離層間資料搬移。以相同輸入和外部記憶體介面比較兩種切分，在深度 1、3 的 FIFO 上執行 Verilator 測試，並將獨立計數與既有 EDA-Lite 成本函式核對。四組輸出及搬移量均符合預期。結果表在 `results/csv/two_layer_rtl.csv`。

### 2026-12-12 · FIFO 實體設計比較

將同一兩層 RTL 在 Nangate45 上分別以深度 1、2、3、4、8 綜合與繞線。以固定時脈下的整體標準元件面積與完整工作負載完成時間比較，2 格的面積時間積最低，4 格達到所測的最短完成時間。資料、假設與工具版本見 `report/TWO_LAYER_PHYSICAL.md`。

### 兩個 EDA 里程碑上網

首頁保留分流入口，硬體頁先說明融合如何省去中間張量的外部寫入與讀回，再解釋 FIFO 深度的取捨。頁面使用兩個里程碑的 CSV 產生離線資料，進階表格可手動展開。
