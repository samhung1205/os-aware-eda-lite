/* Two-layer hardware walkthrough. All result rows come from the archived CSVs. */
function twoLayerWalkthrough(data, L) {
  const [lw, fused] = ["layerwise", "fused"].map(mode =>
    data.rtl.find(r => r.fifo_depth === "1" && r.mode === mode));
  const rows = data.physical;
  const feasible = rows.filter(r => +r.setup_slack_ns >= 0 && +r.hold_slack_ns >= 0 && +r.route_drc_errors === 0);
  const best = feasible.reduce((a, b) => +a.area_time_um2_ns < +b.area_time_um2_ns ? a : b);
  const fast = feasible.reduce((a, b) => +a.fused_cycles <= +b.fused_cycles ? a : b);
  const total = r => Number(r.rtl_total_B).toLocaleString("en-US");
  const middle = Number(lw.rtl_intermediate_write_B);
  const tableRows = rows.map(r => `<tr><th scope="row">${+r.depth_B}</th>
      <td>${Number(r.routed_cell_area_um2).toFixed(1)}</td><td>${+r.fused_cycles}</td>
      <td>${(Number(r.area_time_um2_ns)/1000).toFixed(1)}</td></tr>`).join("");
  return `<section class="eda-story">
    <h2>${L("What happens between two layers?", "兩層運算之間，資料要走多遠？")}</h2>
    <p>${L("We pass 256 one-byte values through two operations. The second needs exactly what the first produces. Where should those intermediate values wait?", "把 256 筆各占 1 byte 的資料交給兩層運算。第一層的輸出，剛好就是第二層的輸入。這批中間結果該放在哪裡等？")}</p>
    <h3>${L("Fusion removes a round trip to external memory", "融合省下了一趟外部記憶體往返")}</h3>
    <dl class="eda-transfer"><dt>${L("Layer by layer", "逐層執行")}</dt><dd>${L("Read input → write intermediate → read intermediate → write output", "讀輸入 → 寫回中間結果 → 讀回中間結果 → 寫輸出")}<strong>${total(lw)} B</strong></dd>
    <dt>${L("Fused", "融合執行")}</dt><dd>${L("Read input → pass values on chip → write output", "讀輸入 → 在晶片內交給下一層 → 寫輸出")}<strong>${total(fused)} B</strong></dd></dl>
    <p>${L(`Each transfer to or from memory carries ${middle} B per tensor. Fusion saves one write and one read. The EDA-Lite prediction matches the byte count at the simulated RTL memory interface.`, `每次整批讀或寫都是 ${middle} B。融合省去中間結果的一寫一讀，外部搬移量減半。EDA-Lite 的預測與 RTL 電路模擬在記憶體介面逐筆數出的結果一致。`)}</p>
    <h3>${L("How much space should the buffer have?", "中間的緩衝器要放幾格？")}</h3>
    <p>${L("A FIFO holds values in arrival order. If the second layer pauses, the first can keep working until the buffer fills. Extra slots take chip area.", "FIFO 是先進先出的緩衝器，每格放一筆資料。第二層暫停時，只要還有空格，第一層就能繼續算；多留空格也會占用晶片面積。")}</p>
    <p class="eda-verdict"><strong>${L(`Choose ${+best.depth_B} slots for area and speed.`, `兼顧面積和速度，選 ${+best.depth_B} 格。`)}</strong>
    ${L(`This gives the lowest area × completion time for this workload. For the fastest batch, ${+fast.depth_B} slots already reach ${+fast.fused_cycles} cycles; eight take the same time.`, `在這組負載下，它的「面積 × 整批完成時間」最小。若只求最快，${+fast.depth_B} 格已達 ${+fast.fused_cycles} 個週期；加到 8 格也一樣快。`)}</p>
    <details class="overview-detail"><summary>${L("Compare all five buffer depths", "比較五種深度的面積與週期")}</summary>
    <div class="eda-table"><table><caption>${L("Two-layer circuit · Nangate45 · 3 ns clock", "完整兩層電路 · Nangate45 · 每週期 3 ns")}</caption>
    <thead><tr><th>${L("Slots","格數")}</th><th>${L("Area","面積")} (µm²)</th><th>${L("Cycles","週期")}</th><th>${L("Area × time","面積 × 時間")} (µm²·µs)</th></tr></thead><tbody>${tableRows}</tbody></table></div>
    <p>${L("Yosys turns the circuit description into gates. OpenROAD places and wires the gates, then checks timing. The area is a post-route estimate; cycles come from RTL simulation. All five depths met the timing target.", "Yosys 把電路描述轉成邏輯閘，OpenROAD 擺放元件、繞線並檢查時序。表中面積是繞線後估計值，週期數來自 RTL 模擬。五種深度都達到時序目標。")}</p></details></section>`;
}
