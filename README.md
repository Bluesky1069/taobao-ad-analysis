# Taobao Display Ad Click Analysis: How to Get More Clicks from the Same Impressions

*English summary below; the full write-up follows in Chinese (中文完整版在下方).*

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
- **Ad fatigue is the strongest lever.** CTR falls from 5.31% at the first view to 2.13% by the fifth. Among the same users who saw an ad at least 5 times, it falls from 10.97% to 2.13%.
- **Early hours underperform.** CTR is 4.95% from 1 a.m. to 8 a.m. versus 5.18% at other times (lowest at 5–7 a.m., 4.82%), a pattern seen on 7 of the 8 days.
- **Price matters most for CTR, but as a benchmark.** CTR drops from 5.97% (under ¥50) to 4.34% (over ¥3,000), so high-priced products should be judged against their own price band, not the overall average.
- **Audience differences are real but small.** Women click more than men (5.24% vs 4.84%); the biggest age gap (0.67 points) applies to a group with under 2% of impressions.

**Recommendations (ranked by estimated extra clicks).**

| Priority | Action | Estimated extra clicks |
|---|---|---|
| 1 | Cap exposure at 2 views per user per ad (3 as a conservative option) | ~1.4% (~0.6% at 3) |
| 2 | Shift impressions from 1–8 a.m. to after 9 a.m. | ~0.7% |
| 3 | Set CTR benchmarks by price band | Avoids cutting budgets for high-priced items by mistake |
| 4 | Lean slightly toward age levels 1 and 6 | ~0.5% (estimate) |

**Limitations.** Effects overlap and cannot be added together; estimates assume CTR stays the same after shifting impressions; 8 days of data; no cost or conversion data; differences are correlations, not proven causes. A next step would be an A/B test of the frequency cap.

---

# 淘宝展示广告点击分析：同样的曝光，怎么分配点击最多？

用阿里巴巴公开的 2,656 万条淘宝展示广告曝光记录，分析**投在什么时段、投给谁、投什么价位的商品、同一个人该看几次**，最后整理成一份按效果排序的投放建议。

工具：SQL（SQLite）、Python（pandas、matplotlib）、Jupyter Notebook

---

## 一句话结论

最有效的做法是**限制同一个人看同一个广告的次数**（上限 2 次，点击约多 1.4%），其次是**避开凌晨到早上**（约多 0.7%）；挑选用户的效果有限（约 0.5%）；商品价格则用来**校正评估标准**，避免把高价商品的正常表现误判为效果差。

---

## 数据

| 表 | 内容 | 规模 |
|---|---|---|
| `raw_sample` | 每一次广告曝光：用户、广告、时间、广告位置、是否点击 | 26,557,961 次曝光 |
| `ad_feature` | 广告资料：类目、广告主、品牌、商品价格 | 846,811 个广告 |
| `user_profile` | 用户资料：性别、年龄层、消费档次、城市层级、是否大学生 | 1,061,768 位用户 |

- 时间：2017-05-06 至 2017-05-13，共 8 天（北京时间）
- 整体点击率：**5.14%**
- 出处：阿里妈妈 / 天池「淘宝展示广告点击率预估数据集」（Ali_Display_Ad_Click），https://tianchi.aliyun.com/dataset/56 ，授权 CC BY-NC 4.0。本项目使用 Kaggle 上的副本：https://www.kaggle.com/datasets/pavansanagapati/ad-displayclick-data-on-taobaocom
- 数据**没有**广告成本和成交资料，所以本项目只比较「点击」，不比较营收或获利。

---

## 分析方法

1. **数据准备**：把三个 CSV（共 1.17GB）分批读入 SQLite 数据库；检查重复、空值和不合理的价格（例如 99999999 元的占位值，只有 47 次曝光，不影响结果，保留不删）。
2. **分组算点击率**：点击率 = 点击数 ÷ 曝光数。用 `GROUP BY` 按时段、用户特征、价格带分组；用 `JOIN` 接上用户表和广告表；用 `CASE WHEN` 把价格分成 7 段。
3. **广告疲劳**：用窗口函数 `ROW_NUMBER() OVER (PARTITION BY user, adgroup_id ORDER BY time_stamp)` 算出「这是这个人第几次看到这个广告」，再按次数分组。
4. **估算影响**：每项发现都换算成「同样的曝光，照建议调整后，点击会多多少」，用来排出优先顺序。
5. **检查可信度**：每次 `JOIN` 后核对总数；人数太少的组（例如只有 9,189 次曝光的年龄层）不列入比较；广告疲劳另外只比较「同一批人」，排除「比到不同的人」的可能。

---

## 主要发现

### 1. 时段：凌晨到早上点击率较低
- 1–8 点的点击率 4.95%，其他时间 5.18%；最低的是 5–7 点（4.82%）。8 天中有 7 天是同样的情况。
- 9 点以后的上午、下午、晚上点击率相近（约 5.2%），21 点最高（5.25%），但只比其他时段多一点。
- 两个广告位置的点击率差 0.35 个百分点，但位置是匿名代号，无法变成可执行的建议。

### 2. 用户：差距存在，但能增加的点击有限
| 分类 | 点击率最高 vs 最低 | 差距（百分点） | 最高那组占曝光 |
|---|---|---|---|
| 年龄层 | 5.62% vs 4.95% | 0.67 | 1.76% |
| 消费档次 | 5.15% vs 4.72% | 0.43 | 16.5% |
| 性别 | 5.24%（女）vs 4.84%（男） | 0.41 | 72.5% |
| 城市层级 | 5.12% vs 5.04% | 0.07 | 32.5% |
| 是否大学生 | 5.15% vs 5.13% | 0.02（在误差范围内） | 5.4% |

年龄层差距最大，但点击率最高的组人很少。约 5.8% 的曝光找不到用户资料，未纳入这一部分。

### 3. 价格：越贵，点击率越低
| 价格带（元） | 50 以下 | 50–100 | 100–200 | 200–500 | 500–1000 | 1000–3000 | 3000 以上 |
|---|---|---|---|---|---|---|---|
| 点击率 | 5.97% | 5.09% | 5.17% | 4.92% | 4.81% | 4.52% | 4.34% |

最高和最低差 1.63 个百分点，是所有因素中差距最大的。但广告主不会为了点击率去改价格，所以这个发现的用途是：**评估广告时按价格带分开设标准**。例如 2,000 元的商品点击率 4.5% 属于正常，不应拿整体平均 5.14% 来判断它「表现差」。

### 4. 广告疲劳：同一个广告看越多次，越不想点
| 第几次看到 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| 所有人 | 5.31% | 4.35% | 3.38% | 2.56% | 2.13% |
| 同一批人（看过至少 5 次，约 6 万组） | 10.97% | 5.37% | 3.67% | 2.63% | 2.13% |

同一批人也一路下降，所以不是「看很多次的人本来就不爱点」。前 3 次已经占了 99% 的曝光。

---

## 投放建议

| 优先 | 做法 | 预计多出的点击 | 难度 | 理由 |
|---|---|---|---|---|
| 1 | 同一人同一广告最多给 2 次（保守可设 3 次） | 约 1.4%（3 次约 0.6%） | 低 | 效果最大；投放系统通常可以直接设定频次上限 |
| 2 | 少投 1–8 点，曝光挪到 9 点以后 | 约 0.7% | 低 | 后台设定时段即可；9 点后各时段相近，不必只挤在晚上 |
| 3 | 按价格带分开设点击率标准 | 不直接增加点击 | 低 | 避免砍错高价商品的预算；高价商品编预算时多留三到四成曝光 |
| 4 | 适度偏向年龄层 1 和 6 | 约 0.5%（估计） | 中 | 需要用户资料；这两组只占约 7% 的曝光 |

**不列入**：广告位置（匿名代号，无法执行）、城市层级、是否大学生、消费档次（差距太小，或差的那组人太少）。

---

## 限制

- 各项效果**不能直接相加**，彼此会重叠。
- 效果是估算：假设把曝光挪过去以后，点击率维持不变。
- 广告疲劳的下降，可能是「看腻了」，也可能是「已经点进去看过，不需要再点」；平台也可能对点过的人继续推同一个广告。这份数据分不出来，但两种情况下建议都一样。
- 只有 8 天的数据，看不出季节或更长时间的变化。
- 没有成本和成交资料，只能说「点击更多」，不能说「更赚钱」。
- 各组的差异只是相关，不代表因果；例如不同时段上线的用户本来就可能不同。

## 如果有更多资源，下一步会做

1. 用 A/B 测试实际验证频次上限的效果。
2. 取得成本与成交资料，把点击换算成营收。
3. 用统计检验（例如两比例 z 检验）正式确认各组差异是否显著。

---

## 文件结构

```
taobao_ad_analysis/
├── README.md
├── notebooks/
│   ├── 01_数据准备.ipynb      读入 CSV、清理、存进 SQLite
│   ├── 02_位置与时段.ipynb    第 1 题
│   ├── 03_用户.ipynb          第 2 题
│   ├── 04_商品价格.ipynb      第 3 题
│   ├── 05_广告疲劳.ipynb      第 4 题
│   └── 06_投放建议.ipynb      整合与排序
└── data/                      不上传（太大），见下方说明
```

## 怎么重现

1. 从上面的 Kaggle 链接下载三个 CSV，放进 `data/raw/`。
2. 依序执行 `notebooks/` 里的 notebook。`01` 会建立 `data/ad.db`（约 1GB），之后各题都从这个数据库查询。
3. 需要的套件：`pandas`、`matplotlib`、`seaborn`（Python 自带 `sqlite3`）。
