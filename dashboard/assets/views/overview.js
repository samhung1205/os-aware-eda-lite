/* Overview view: the question, the regime figure, the system and the findings. Numbers come from window.DASHBOARD_DATA through window.Dash (assets/app.js).
 * Text is written as L(english, traditional_chinese); see assets/i18n.js. */
(function () {
  "use strict";
  const X = window.Dash;
  if (!X) return;
  const { D, C, L, fmt, esc, ARM, COND, armRow, ci, tipRows, blockDiffs } = X;

  function renderOverview(sec) {
    const g = D.kpis.guard_vs_latest_primary;
    const pc = COND[D.primary_condition];
    const dl = fmt(pc.deadline_ms, 0);
    const FE = D.mechanism.feasibility;
    const GUARD = ARM.guard_c5_q10.color;
    const comparison = ["latest_q10", "guard_c5_q10"].map((id) => {
      const value = armRow(pc.id, id).effective_miss_rate_pct.mean;
      return `<div class="cmp-row"><span class="cmp-name">${esc(ARM[id].label)}</span>
        <span class="cmp-bar" aria-hidden="true"><i style="width:${value}%;background:${ARM[id].color}"></i></span>
        <strong class="cmp-v">${fmt(value, 1)}%</strong></div>`;
    }).join("");
    sec.innerHTML = `
      <div class="hero overview-intro">
        <div><h2>${L("Which frames can still finish on time?", "哪些影格還趕得上？")}</h2>
          <p>${L("A camera can deliver images faster than MobileViT can process them. We tested how a ROS 2 detector on two CPU cores chooses the next image.", "攝影機送來影像的速度，可能比 MobileViT 推論還快。我們將 ROS 2 偵測器限制在兩個 CPU 核心上，觀察它如何選擇下一張影格。")}</p></div>
        <div class="reading-result">
          <p>${L("Primary benchmark", "主要實驗")} · ${esc(pc.label)} · ${dl} ms</p>
          <strong class="effect-value">${fmt(g.mean, 2)} <small>${L("pp", "個百分點")}</small></strong>
          <p>${L("Change in the share of frames dropped or late when Deadline-Guard skips frames predicted to finish late, compared with always processing the newest frame.", "相較於一律處理最新影格，Deadline-Guard 先跳過預計會逾時的影格。在這個負載下，被丟棄或逾時完成的影格占比下降。")}</p>
          <div class="cmp">${comparison}</div>
          <p class="fig-note">${L("Phase 3 · single host", "第三階段 · 單一主機")} · ${g.n_blocks} ${L("paired blocks", "組配對實驗")} · 95% CI ${ci(g, 2)} pp</p>
        </div>
      </div>
      <nav class="reading-paths" aria-label="${L("Explore the project", "探索專案")}">
        <a href="#scheduling"><strong>${L("Compare scheduling policies", "比較影格排程")}</strong><span>${L("See when the advantage holds across workloads.", "切換工作負載，看哪些條件下改善最明顯。")}</span></a>
        <a href="simulation.html"><strong>${L("Explore on-chip memory", "探索晶片記憶體")}</strong><span>${L("Follow two layers from memory transfers to a chip layout.", "從兩層運算看懂為何少搬一半資料，以及緩衝器該放幾格。")}</span></a>
        <a href="#evidence"><strong>${L("Verify the measurements", "核對實測資料")}</strong><span>${L("Trace the published tables back to the original logs.", "從結果表追溯到原始紀錄與驗證方式。")}</span></a>
      </nav>
      <details class="overview-detail"><summary>${L("Timing across the fixed-rate experiments", "展開各固定輸入速率的時間比較圖")}</summary>
        <p>${L("The bars show waiting and processing time against the deadline. Each dot on the right represents one paired block. Negative differences favour Guard.", "左圖比較等待加上處理時間是否跨過期限。右圖每一點是一組配對實驗，差值為負表示 Guard 較少丟幀或逾時。")}</p>
        <div class="chart" id="hero-regime"></div><a href="#mechanism">${L("Inspect the scheduling mechanism", "查看排程機制")}</a>
      </details>
      <details class="overview-detail"><summary>${L("System architecture and data flow", "展開系統架構與資料流程")}</summary>
        <div class="arch-scroll"><img class="arch" src="${L("assets/architecture.svg", "assets/architecture_zh.svg")}" alt="${L("ROS 2 publishes images to a detector. One worker serves the application queue. Per-frame logs feed the analysis.", "ROS 2 發佈影像到偵測器，由一個工作執行緒處理佇列中的影格，再以逐幀紀錄產生分析結果。")}"></div>
      </details>`;
    sec.querySelector("details").addEventListener("toggle", (event) => {
      if (event.currentTarget.open) C.refreshVisible();
    });
    C.regimeMap(sec.querySelector("#hero-regime"), {
      deadline: pc.deadline_ms, deadlineLabel: `deadline ${dl} ms`, unit: " pp", sweep: true,
      waitWord: L("wait", "等待"), serviceWord: L("service", "service"), dHead: L("Δ effective miss · Guard − Latest", "Δ effective miss · Guard − Latest"),
      betterLabel: L("← fewer misses with Guard", "← Guard 較少 miss"),
      tTitle: L("ms after publish", "發佈後的 ms"), dTitle: "Δ effective miss (pp)",
      ariaLabel: L("Per condition: the newest frame's worst-case finish time against the deadline, and Deadline-Guard minus Latest-Frame effective miss", "各 condition：最新 frame 的最壞完成時間對照 deadline，以及 Deadline-Guard − Latest-Frame 的 effective miss"),
      rows: FE.map((f) => {
        const e = f.guard_minus_latest_eff_pp, c = COND[f.condition];
        const age = f.overloaded ? f.inter_arrival_ms : 0;
        const none = armRow(f.condition, "latest_q10").effective_miss_rate_pct.mean === 0 && armRow(f.condition, "guard_c5_q10").effective_miss_rate_pct.mean === 0;
        return { label: c.label, trace: f.condition === pc.id, zeroNote: none ? L("no misses under either policy", "兩種 policy 都沒有 miss") : "", sub: `ρ ${fmt(f.utilization, 2)} · ${f.overloaded ? L("overloaded", "過載") : L("not overloaded", "未過載")}`,
          age, service: f.service_ms, mean: e.mean, lo: e.lo, hi: e.hi, color: GUARD, valueText: fmt(e.mean, 1, true),
          points: blockDiffs(f.condition, "guard_c5_q10", "latest_q10", "effective_miss_rate_pct", e, c.n_blocks, 2, " pp"),
          tip: tipRows(c.label, [["ρ", fmt(f.utilization, 2)],
            [L("waiting, worst case", "等待（最壞）"), f.overloaded ? fmt(f.inter_arrival_ms, 1) + " ms" : L("≈ 0 ms, not overloaded", "≈ 0 ms，未過載")],
            [L("service (Latest-Frame)", "service（Latest-Frame）"), fmt(f.service_ms, 1) + " ms"],
            [L("worst-case finish", "最壞完成時間"), `${fmt(age + f.service_ms, 1)} ms`],
            ["Guard − Latest", fmt(e.mean, 2, true) + " pp"], ["95% CI", ci(e, 2)],
            [L("blocks lower / higher", "blocks 較低 / 較高"), `${e.n_neg} / ${e.n_pos}`]]) };
      }) });
  }

  X.views.overview = renderOverview;
})();
