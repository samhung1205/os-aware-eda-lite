# OS-Aware Edge AI Runtime：資源受限環境下的 ROS 2 影格排程

## 摘要

本專題研究 ROS 2 影像管線過載時，如何提高在 100 ms 內完成推論的影格比例。系統以 ROS 2 Humble 和 Fast DDS shared memory 傳送影像，在綁定兩顆 CPU 核心、4 GiB 記憶體及停用 swap 的 Linux 主機上執行 MobileViT-S／XXS。已驗證的資料包含 75 次基準量測與 102 次排程比較。主要條件 MobileViT-S、輸入 20 FPS 下，Deadline-Guard 相對 Latest-Frame 的整體未達標率降低 10.65 個百分點，五個配對區塊均改善。Adaptive 的利用率切換在這批條件下沒有可測得的額外改善。

專題另外提供 EDA-Lite 離線模擬器，使用簡化的 MobileViT block profiles 評估 SRAM 限制下的層融合。DRAM 流量、延遲與能耗數字來自成本模型。

## 1. 系統與研究方法

Publisher 以固定 FPS 或分段速率，循環讀取 COCO128 影像，透過 `image_raw` 傳送 `sensor_msgs/Image`。Subscriber 做前處理與 CPU 推論。模型用 timm 建立，權重採隨機初始化，研究範圍是推論處理時間。端到端延遲從訊息發布時間算到推論完成。

Legacy 路徑在訂閱 callback 內執行推論，DDS 的 KEEP_LAST 控制等待影格。應用層路徑由 callback 接收影格，交給有容量上限的佇列與一個推論 worker。FIFO 和 Latest-Frame 提供比較基準。Deadline-Guard 以最近 32 個非暖機影格的 P90 估計處理時間，跳過預計無法趕上期限的影格，優先選最新的可行影格。Adaptive 在估計利用率低於 1 時選最舊的可行影格，藉此檢驗利用率切換的貢獻。

每次量測保留 publisher／subscriber CSV、環境 metadata 和 DDS probe。整體未達標率（effective miss）以發布影格為分母，計入超時與丟棄的影格。準時 FPS 衡量每秒完成的合格影格數。Phase 2 比較輸入 FPS、訂閱端 QoS 深度與注入延遲。Phase 3 每個區塊交錯執行六個實驗組，以區塊內配對差異估計效果，統計單位為 run。Legacy 與應用層路徑的比較也包含架構差異。詳細控制項和統計設定見[研究結果報告](../docs/RESEARCH_REPORT.md)及[資料驗證說明](../docs/DATA_PROVENANCE.md)。

## 2. ROS 2 實測結果

| 條件 | 結果 |
|---|---|
| Phase 2 基準測試 | MobileViT-S 飽和處理約 16.7 FPS，XXS 約 53.0 FPS。過載區間的掉幀率符合簡化容量模型 `1 − 1/ρ`，平均誤差 0.76 個百分點。 |
| S、20 FPS、100 ms、五個區塊 | Deadline-Guard 相對 Latest-Frame 的配對差異為 −10.65 個百分點（95% t 區間 [−12.30, −9.01]），每秒多 2.13 張影格準時完成。處理後超時的比例從 15.6% 降至 0.3%，掉幀率增加 2.7 個百分點。 |
| 同條件下的策略消融 | Adaptive 相對 Deadline-Guard 為 +0.07 個百分點（95% t 區間 [−0.95, 1.09]）。 |
| S、10 → 20 → 10 FPS 動態負載、三個區塊 | Deadline-Guard 相對 Latest-Frame 降低 4.32 個百分點（95% t 區間 [−5.55, −3.09]）。 |

S 20 FPS 的影格間隔約 50 ms，處理時間約 57 ms，兩者相加超過 100 ms 的期限。此時丟棄預估已來不及的影格，可以保留推論能力給較新的影格。S 30 FPS 的影格間隔較短，這批實驗中 Guard 與 Latest-Frame 的差距也較小。各組數值、區間與配對原始表見[Phase 3 正式實驗](PHASE3_BATCH2_RESULT.md)及[配對 CSV](../results/csv/ros2_phase3_formal_paired.csv)。

## 3. EDA-Lite 離線模擬

EDA-Lite 用粗粒度 MobileViT block profiles 表示張量大小、權重、運算量和可融合性。在 SRAM 預算內，比較逐層執行、Greedy、DP，以及小規模窮舉作為校驗。成本模型把估計的 DRAM 流量與計算量換算成能耗和延遲，並疊加 deadline、記憶體與掉幀壓力。Runtime profile 以各模型自己的低負載 run 校準；記憶體壓力以可驗證的資源上限正規化。模擬 deadline 使用成本模型的時間尺度。

系統在簡化的 SRAM 可行性與線性流量成本假設下產生結果。MobileViT profiles 以 blocks 為單位編寫，省略實際算子、張量切分與硬體排程細節。ROS 2 的影格排程在應用程式內即時執行。EDA-Lite 的融合切分在離線模擬時完成。[模型與指令](../docs/REFERENCE.md)

接入 Phase 2 基準測試產生的 75 個已驗證 profiles 後，XXS 產生 504 筆、S 產生 396 筆模擬結果。每個模型比較 3 種排程器與 4 種 SRAM 預算，共 24 個組合。每組的估計總成本都隨 OS 壓力變動，選出的層融合切分維持一致。[XXS 模擬 CSV](../results/csv/eda_lite_mobilevit_runtime_aware_sweep.csv) · [S 模擬 CSV](../results/csv/eda_lite_mobilevit_s_runtime_aware_verified.csv)

## 4. 限制與後續工作

- 正式排程資料來自一台主機及單次量測時段，主要條件只有五個區塊。結論以效果量與區間呈現。
- 應用層主要比較使用 100 ms deadline 和同一組排程參數。不同 deadline、佇列容量及不同日期或主機的重複量測已規劃，仍待收集資料。[後續實驗設計](../experiments/ros2/README.md#deadline-and-queue-capacity-sensitivity)
- 模型權重隨機初始化，未評估視覺任務準確率。實驗的計時區間止於 CPU 推論完成。實際應用還需量測前端採集、後處理與結果交付。
- 能耗與 DRAM 流量以成本模型估算。ROS 2 量測使用同主機的 Fast DDS shared memory；其他傳輸與設備需要另行量測。

## 5. 重現與展示

在專案根目錄執行：

```bash
python3 scripts/check_runtime_provenance.py
python3 scripts/check_phase3_provenance.py --expect-runs 102
python3 scripts/check_table_regeneration.py
bash scripts/serve_dashboard.sh
```

Dashboard 的 Scheduling 頁可比較各策略的 effective miss、on-time FPS 和 P99；Mechanism 頁解釋改善出現的條件。EDA-Lite 模擬另有獨立頁面。完整步驟見[使用手冊](../README.md)。

## 6. 參考資料

- [EDA: Energy-Efficient Inter-Layer Model Compilation for Edge DNN Inference Acceleration](https://ieeexplore.ieee.org/document/10946799/)
- [MobileViT: Light-weight, General-purpose, and Mobile-friendly Vision Transformer](https://arxiv.org/abs/2110.02178)
- [COCO128 資料集](https://docs.ultralytics.com/datasets/detect/coco128/)
