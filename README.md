# 淘寶展示廣告點擊分析：同樣的曝光，怎麼分配點擊最多？

*English version below（英文版在下方）.*

用阿里巴巴公開的 2,656 萬筆淘寶展示廣告曝光紀錄，分析**投在什麼時段、投給誰、投什麼價位的商品、同一個人該看幾次**，最後整理成一份依效果排序的投放建議。

工具：SQL（SQLite）、Python（pandas、matplotlib）、Jupyter Notebook

---

## 一句話結論

最有效的做法是**限制同一個人看同一則廣告的次數**（上限 2 次，點擊約多 1.4%），其次是**避開凌晨到清晨**（約多 0.7%）；挑選用戶的效果有限（約 0.5%）；商品價格則用來**校正評估標準**，避免把高價商品的正常表現誤判為成效差。

| 因素 | 點擊率最高 vs 最低 | 差距（百分點） | 能否直接執行 | 預估多出的點擊 |
|---|---|---|---|---|
| 廣告疲勞（第幾次看到） | 5.31% vs 2.13% | 3.18 | 可以（設定頻次上限） | 約 1.4% |
| 價格帶 | 5.97% vs 4.34% | 1.63 | 不適合（不會為點擊率改價格） | 用於校正評估標準 |
| 時段 | 5.20% vs 4.82% | 0.38 | 可以（設定投放時段） | 約 0.7% |
| 用戶年齡層 | 5.62% vs 4.95% | 0.67 | 部分可以（需用戶資料） | 約 0.5% |

---

## 資料

| 資料表 | 內容 | 規模 |
|---|---|---|
| `raw_sample` | 每一次廣告曝光：用戶、廣告、時間、廣告位置、是否點擊 | 26,557,961 次曝光 |
| `ad_feature` | 廣告資料：類目、廣告主、品牌、商品價格 | 846,811 則廣告 |
| `user_profile` | 用戶資料：性別、年齡層、消費檔次、城市層級、是否為大學生 | 1,061,768 位用戶 |

- 期間：2017-05-06 至 2017-05-13，共 8 天（北京時間）
- 整體點擊率（CTR）：**5.14%**
- 出處：阿里媽媽／天池「淘寶展示廣告點擊率預估資料集」（Ali_Display_Ad_Click），https://tianchi.aliyun.com/dataset/56 ，授權 CC BY-NC 4.0。本專案使用 Kaggle 上的副本：https://www.kaggle.com/datasets/pavansanagapati/ad-displayclick-data-on-taobaocom
- 資料**沒有**廣告成本與成交資料，因此本專案只比較「點擊」，不比較營收或獲利；文中的單次點擊成本（CPC）是假設情境，不是實際花費。

---

## 分析方法

1. **資料準備**：將三個 CSV（共 1.17GB）分批讀入 SQLite 資料庫；檢查重複、空值與不合理的價格（例如 99999999 元的佔位值，只有 47 次曝光，不影響結果，保留不刪）。
2. **分組計算點擊率（CTR）**：CTR = 點擊數 ÷ 曝光數。用 `GROUP BY` 依時段、用戶特徵、價格帶分組；用 `JOIN` 串接用戶表與廣告表；用 `CASE WHEN` 將價格分成 7 段。
3. **廣告疲勞**：用視窗函數 `ROW_NUMBER() OVER (PARTITION BY user, adgroup_id ORDER BY time_stamp)` 算出「這是這個人第幾次看到這則廣告」（即曝光頻次），再依次數分組。
4. **估算影響**：每項發現都換算成「同樣的曝光，依建議調整後，點擊會多出多少」，用來排出優先順序。
5. **檢查可信度**：每次 `JOIN` 後核對總筆數；樣本太少的組別（例如只有 9,189 次曝光的年齡層）不列入比較；廣告疲勞另外只比較「同一批人」，排除「比到不同的人」的可能。

---

## 主要發現

### 1. 時段：凌晨到清晨點擊率較低

| 時段 | 佔總曝光 | 點擊率 |
|---|---|---|
| 1–4 點 | 3.3% | 5.07% |
| **5–7 點** | 6.7% | **4.82%**（全天最低） |
| 8 點 | 3.9% | 5.07% |
| **1–8 點合計** | 14.0% | **4.95%** |
| 9–12 點 | 21.0% | 5.15% |
| 13–18 點 | 31.6% | 5.17% |
| 19–24 點（含 0 點） | 33.5% | 5.20% |
| **9 點以後合計** | 86.0% | **5.18%** |

- 1–8 點的點擊率比其他時間低 0.23 個百分點，8 天中有 7 天是同樣的情況。
- 9 點以後的上午、下午、晚上點擊率相近（約 5.2%），單一小時以 21 點最高（5.25%），但只比其他時段多一點。

| 廣告位置（匿名代號） | 曝光數 | 點擊率 |
|---|---|---|
| 430539_1007 | 10,085,063 | 5.36% |
| 430548_1007 | 16,472,898 | 5.01% |

兩個廣告位置的點擊率差 0.35 個百分點，但位置是匿名代號，無法轉換成可執行的建議。

### 2. 用戶：差距存在，但能增加的點擊有限

| 分類 | 點擊率最高 vs 最低 | 差距（百分點） | 最高那組佔曝光 |
|---|---|---|---|
| 年齡層 | 5.62% vs 4.95% | 0.67 | 1.76% |
| 消費檔次 | 5.15% vs 4.72% | 0.43 | 16.5% |
| 性別 | 5.24%（女）vs 4.84%（男） | 0.41 | 72.5% |
| 城市層級 | 5.12% vs 5.04% | 0.07 | 32.5% |
| 是否為大學生 | 5.15% vs 5.13% | 0.02（在誤差範圍內） | 5.4% |

年齡層差距最大，但點擊率最高的組別人數很少。約 5.8% 的曝光找不到用戶資料，未納入這部分分析。

### 3. 價格：越貴，點擊率越低

| 價格帶（人民幣） | 50 以下 | 50–100 | 100–200 | 200–500 | 500–1000 | 1000–3000 | 3000 以上 |
|---|---|---|---|---|---|---|---|
| 點擊率 | 5.97% | 5.09% | 5.17% | 4.92% | 4.81% | 4.52% | 4.34% |

最高與最低相差 1.63 個百分點，在所有因素中僅次於廣告疲勞（3.18）。但廣告主不會為了點擊率去改價格，因此這項發現的用途是：**評估廣告時依價格帶分開設定標準**。例如 2,000 元商品的點擊率 4.5% 屬於正常，不應拿整體平均 5.14% 來判斷它「成效差」。

### 4. 廣告疲勞：同一則廣告看越多次，越不想點

| 第幾次看到 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 所有人 | 5.31% | 4.35% | 3.38% | 2.56% | 2.13% |
| 同一批人（看過至少 5 次，約 6 萬組） | 10.97% | 5.37% | 3.67% | 2.63% | 2.13% |

同一批人的點擊率也一路下降，所以不是「看很多次的人本來就不愛點」。前 3 次已經佔了 99% 的曝光。

**換算成成本（情境試算）**：資料沒有實際花費，這裡假設廣告按曝光收費，每千次曝光成本（CPM）為 50 元，則單次點擊成本（CPC）= CPM ÷ 1000 ÷ CTR。

| 第幾次看到 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| CPC（元，假設 CPM = 50） | 0.94 | 1.15 | 1.48 | 1.95 | 2.35 |
| 相對於第 1 次的倍數 | 1.0 | 1.2 | 1.6 | 2.1 | 2.5 |

同樣買一次點擊，第 5 次曝光的成本是第 1 次的 2.5 倍。只要每次曝光的價格相同，不論 CPM 是多少，倍數都一樣；若平台改為按點擊收費，這個結論就不適用。

---

## 投放建議

| 優先 | 做法 | 預估多出的點擊 | 難度 | 理由 |
|---|---|---|---|---|
| 1 | 同一人同一則廣告最多曝光 2 次（保守可設 3 次） | 約 1.4%（3 次約 0.6%） | 低 | 效果最大；投放系統通常可直接設定頻次上限 |
| 2 | 減少 1–8 點的投放，曝光移到 9 點以後 | 約 0.7% | 低 | 後台設定時段即可；9 點後各時段相近，不必全擠在晚上 |
| 3 | 依價格帶分開設定點擊率標準 | 不直接增加點擊 | 低 | 避免誤砍高價商品的預算；高價商品編列預算時多留三到四成曝光 |
| 4 | 適度偏向年齡層 1 和 6 | 約 0.5%（估計） | 中 | 需要用戶資料；這兩組只佔約 7% 的曝光 |

**不列入建議**：廣告位置（匿名代號，無法執行）、城市層級、是否為大學生、消費檔次（差距太小，或差的那組人數太少）。

---

## 限制

- 各項效果**不能直接相加**，彼此會重疊。
- 效果為估算值：假設把曝光移過去之後，點擊率維持不變。
- 廣告疲勞的下降，可能是「看膩了」，也可能是「已經點進去看過，不需要再點」；平台也可能持續對點過的人推送同一則廣告。這份資料無法區分，但兩種情況下的建議相同。
- 只有 8 天的資料，看不出季節或更長期的變化。
- 沒有成本與成交資料，只能說「點擊更多」，不能說「更賺錢」。
- 各組的差異只代表相關，不代表因果；例如不同時段上線的用戶，本來就可能不同。

## 如果有更多資源，下一步會做

1. 用 A/B 測試驗證頻次上限：將用戶隨機分成兩組，一組設上限 2 次，一組維持現狀，在曝光量相同的條件下比較 CTR 與 CPC。
2. 取得花費與成交資料，計算轉換率（CVR）、單次轉換成本（CPA）與廣告投資報酬率（ROAS），確認頻次上限是否真的更賺錢，而不只是點擊更多。
3. 用統計檢定（例如兩比例 z 檢定）正式確認各組差異是否顯著。

---

## 檔案結構

```
taobao_ad_analysis/
├── README.md
├── notebooks/
│   ├── 01_数据准备.ipynb      讀入 CSV、清理、存進 SQLite
│   ├── 02_位置与时段.ipynb    第 1 題：時段與廣告位置
│   ├── 03_用户.ipynb          第 2 題：用戶
│   ├── 04_商品价格.ipynb      第 3 題：價格
│   ├── 05_广告疲劳.ipynb      第 4 題：廣告疲勞
│   └── 06_投放建议.ipynb      整合與排序
└── data/                      不上傳（檔案太大），見下方說明
```

## 如何重現

1. 從上方的 Kaggle 連結下載三個 CSV，放進 `data/raw/`。
2. 依序執行 `notebooks/` 裡的 notebook。`01` 會建立 `data/ad.db`（約 1GB），之後各題都從這個資料庫查詢。
3. 需要的套件：`pandas`、`matplotlib`、`seaborn`（Python 內建 `sqlite3`）。

---
---

# Taobao Display Ad Click Analysis: How to Get More Clicks from the Same Impressions

## Summary (English)

**Question.** With a fixed number of ad impressions, how should a Taobao display advertiser allocate them (by time of day, audience, product price, and repeat exposure) to get the most clicks?

**Data.** Alibaba's public Taobao display ad dataset ([Tianchi](https://tianchi.aliyun.com/dataset/56), CC BY-NC 4.0): **26,557,961 impressions**, 846,811 ads and 1,061,768 users over 8 days (May 6–13, 2017). Overall click-through rate (CTR): **5.14%**. The data has no cost or conversion information, so the analysis compares clicks only, not revenue or profit.

**Tools.** SQL (SQLite), Python (pandas, matplotlib), Jupyter Notebook.

**Method.**
1. Loaded three CSV files (1.17 GB) into SQLite in batches; checked duplicates, missing values and placeholder prices.
2. Calculated CTR by group with `GROUP BY`, `JOIN` and `CASE WHEN` (7 price bands), checking row counts after every join.
3. Measured ad fatigue with a window function (`ROW_NUMBER() OVER (PARTITION BY user, adgroup_id ORDER BY time_stamp)`), and repeated the comparison on the same group of users to rule out a selection effect.
4. Converted each finding into "extra clicks from the same impressions" to rank the recommendations.

**Key findings.**
- **Ad fatigue is the strongest lever.** CTR falls from 5.31% at the first view to 2.13% by the fifth. Among the same users who saw an ad at least 5 times, it falls from 10.97% to 2.13%. As a cost scenario (the data has no actual spend), if every impression costs the same, a click at the fifth view costs 2.5 times as much as at the first: at an assumed CPM of 50, CPC rises from 0.94 to 2.35. This does not apply if ads are billed per click.
- **Early hours underperform.** CTR is 4.95% from 1 a.m. to 8 a.m. versus 5.18% at other times (lowest at 5–7 a.m., 4.82%), a pattern seen on 7 of the 8 days.
- **Price has the second-largest gap (1.63 points, after ad fatigue at 3.18), but is best used as a benchmark.** CTR drops from 5.97% (under ¥50) to 4.34% (over ¥3,000), so high-priced products should be judged against their own price band, not the overall average.
- **Audience differences are real but small.** Women click more than men (5.24% vs 4.84%); the biggest age gap (0.67 points) applies to a group with under 2% of impressions.

**Recommendations (ranked by estimated extra clicks).**

| Priority | Action | Estimated extra clicks |
|---|---|---|
| 1 | Cap exposure at 2 views per user per ad (3 as a conservative option) | ~1.4% (~0.6% at 3) |
| 2 | Shift impressions from 1–8 a.m. to after 9 a.m. | ~0.7% |
| 3 | Set CTR benchmarks by price band | Avoids cutting budgets for high-priced items by mistake |
| 4 | Lean slightly toward age levels 1 and 6 | ~0.5% (estimate) |

**Limitations.** Effects overlap and cannot be added together; estimates assume CTR stays the same after shifting impressions; 8 days of data; no cost or conversion data; differences are correlations, not proven causes. The CPC figures are a scenario, not actual costs.

**Next steps.** Run an A/B test of the frequency cap (users randomly split between a cap of 2 and no change, comparing CTR and CPC at equal impressions), then use spend and conversion data to calculate CVR, CPA and ROAS and check whether the cap improves profit, not just clicks.
