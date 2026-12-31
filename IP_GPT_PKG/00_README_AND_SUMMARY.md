# 00 - README AND FINAL SUMMARY

Package: `MQL5\Files\IP_GPT_PKG`
Raw runs: `MQL5\Files\RUNS` (45 complete `_zones/_events/_bars/_meta` quadruples)
Generator: `MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5`
(byte copy in this folder as `16_FINAL_SOURCE_v01-02.mq5`, 57,064 B, compiles 0/0)
Original, untouched: `...-v01-01.mq5` (35,845 B, compiles 0/0)
Analysis tool: `MQL5\Scripts\IP_GPT_Tools\IP_GPT_Dataset_QC_Stats.mq5` (0/0)
No trading function exists in any delivered file (`OrderSend`, `CTrade`, `Buy`,
`Sell`, `PositionOpen` are absent - verified by search).

## 1. Answers to the eleven final questions

**1. Does the code compile and run cleanly?**
Yes. v01-01 and v01-02 compile with 0 errors / 0 warnings (build 6410, AVX2).
v01-02 ran 45 times to completion; every run wrote a `_meta.csv` with
`errors_total = 0`, `warnings_total = 0` except the intentional warm-up warning
that was eliminated by raising `InpExtraWarmupBars` to 2000.

**2. Is detection temporally clean (no look-ahead)?**
Yes, for the detection stage. Six invariants were checked by reading the code
and three were checked empirically:
- ATR is an SMA of TrueRange over `[index-period, index-1]` - strictly before
  the base (`ATRBefore`).
- Base features (range, mean body, overlap) use only `base_start..base_end`,
  both `< breakout_index`.
- `available_time = breakout_time + PeriodSeconds`, and the event scan starts at
  `breakout_index + 1`, so no touch can precede availability.
- Empirical proof: runs `hor24`, `hor96`, `thr05`, `thr15` produce a
  **byte-identical zones file** (5,285,036 B) and the same event count (40,154).
  A parameter that only affects forward evaluation cannot change detection if
  no forward information leaks into detection.
The evaluation stage necessarily uses future bars - that is its purpose - but it
never feeds back into detection, selection or file naming.

**3. Are touch and reaction computed correctly?**
Touch = bar range intersects `[zone_low - tol, zone_high + tol]`,
`tol = atr * 0.05`. A contiguous run of touching bars is **one** episode, so a
multi-bar stay is one touch, not many (v01-01 counted bars, v01-02 counts
episodes). Reaction = MFE/MAE from the zone **midpoint** over exactly
`InpMaxForwardBars` bars starting at `touch + InpHorizonOffsetBars`; the window
is never truncated by invalidation, so MFE/MAE are not survivorship-biased.
Same-bar success and invalidation is flagged `AMBIGUOUS` and never resolved
silently. The midpoint reference is a documented limitation: it is not an entry
price and it understates MFE for a limit order filled at the zone edge.

**4. Are the CSVs structurally valid?**
Yes for the three analysed runs: every ERROR-level check in `QC_CHECKS.csv` is
0 (zone geometry, width/ATR bounds, positive ATR, `available_time = breakout +
period`, time ordering, positive prices, events without zone, events before
availability, negative MFE/MAE, `horizon_measured > requested`, censor-flag
consistency, per-zone touch-count reconciliation, bar OHLC sanity, bar ordering,
bar duplicates, bar count vs meta). Schema 2.00: 34 zone columns, 34 event
columns, 11 bar columns. Row counts match the meta counters exactly.

**5. Which method finds the most zones?**
B, at every timeframe (M15 2139, H1 554, H4 213). A is second, C third.
C is also the most direction-skewed (H4: 100 demand vs 39 supply).

**6. Which is most stable out-of-sample?**
**Not determined.** The chronological split (S2024/S2025/S2026) was prepared and
launched but the aggregate pass did not complete (A-4). Within-sample, B is the
most stable across timeframes (first-touch success 0.782 / 0.765 / 0.780 for
demand at M15 / H1 / H4), A is intermediate, C is unstable (0.497 / 0.495 /
0.506 demand, 0.484 / 0.521 / 0.378 supply).

**7. Do first and later touches differ?**
Slightly, and not consistently. A and B show repeat touches 1-12 percentage
points *better* than first touches; C shows the opposite at H1 and H4. The
effect flips sign for B at H4, so it is a hypothesis, not a result. Repeat
touches are not independent of the first touch of the same zone.

**8. Do zones react differently from controls?**
Yes - **worse**. Random non-zone bars reach +1 ATR within 48 bars more often
than zone touches do: edge -0.170/-0.122 (M15), -0.162/-0.162 (H1),
-0.173/-0.238 (H4). The control set is biased in favour of the control (it
excludes all trending/structural bars) and the H1/H4 samples are tiny (59 / 11),
so this is not a clean experiment - but it is enough to forbid the claim that a
65% "success rate" demonstrates an edge. See `06_CONTROL_GROUP.md`.

**9. Are results stable to parameters?**
Partly. 26 one-at-a-time variants were run (file 14). Zone counts move smoothly
with base-size, mean-body and departure thresholds; the largest discontinuity is
`InpB_OneZonePerBar = false`, which multiplies B zones from 7,507 to 17,219 by
emitting nested bases - i.e. the v01-01 behaviour was a parameter artefact, not
a market property. Evaluation parameters (horizon, threshold, tolerance) change
event counts but never zone counts. No parameter produced a sign change in the
B > A > C ordering.

**10. What are the data and method limitations?**
Single broker (Alpari-MT5-Demo), one symbol (`XAUUSD`, no suffix), server time
UTC+2, so all hour-of-day buckets are in broker server time, not UTC. No spread
model, no commission, no slippage, no execution model - the dataset is
descriptive, not a backtest. `tick_volume` is tick count, not traded volume and
is never interpreted as such. Bar resolution only (no intrabar path), so
same-bar success/invalidation is genuinely ambiguous. Midpoint reference price.
Bar-count zone lifetime (5000 bars) is timeframe-dependent, not time-based.
Overlapping zones are not de-duplicated, so events are not independent.
48-bar horizon = 4 h on M5, 48 h on H1, 8 days on H4 - the horizon is not
comparable across timeframes in wall-clock terms.

**11. Is the dataset sufficient to start the next research stage?**
Yes as a **feature/label source**, provided the next stage (a) uses the
chronological split, (b) compares against the base rate from file 06 rather than
against 50%, (c) treats events within a zone as dependent, and (d) does not use
the bootstrap columns. It is **not** sufficient to conclude anything about
profitability, and it is not sufficient for out-of-sample claims until the
S2024/S2025/S2026 aggregate pass is completed.

## 2. Status classification

Definitive (verified, reproducible):
compile status; absence of look-ahead in detection; touch-episode semantics;
exact-N horizon; censoring and ambiguity handling; structural validity of the
CSVs; zone/event counts of all 45 runs; byte-identical repeatability; the
detection-independence of horizon/threshold parameters.

Preliminary statistics: every rate, CI, MFE/MAE and bars-to-outcome number in
file 12 (three runs, in-sample, no out-of-sample validation).

Hypotheses: B > A > C ordering; repeat touches better than first touches for
A/B; C being close to a coin flip because broken levels are re-tested
immediately.

Not tested / not done: out-of-sample split statistics; matched control group;
spread/slippage sensitivity; M1 full-history run; multi-broker replication;
intrabar path resolution; block-bootstrap confidence intervals.

## 3. Most important defects found and fixed

F-01 horizon was N+1 bars and could label a truncated window complete.
F-02 success/invalidation ordering was lost (a zone that succeeded then broke
was reported as INVALIDATED).
F-03 MFE/MAE were truncated at invalidation (survivorship bias).
F-04 zones invalidated before first touch produced no row.
F-05 output file name had no method tag, so A/B/C/ALL overwrote each other.
F-07 Method B emitted up to 4 nested zones per bar (17,219 vs 7,507 zones).
F-08/F-09 unbounded scan and unverified ATR warm-up (observed: zero warm-up
bars loaded, warning printed).
F-11 `bars_to_mfe/mae = 0` made "no excursion" identical to "on the touch bar".
F-21 `ArrayResize` per zone was O(n^2); fixed with an 8192 reserve, output
byte-identical, runtime 22 s -> ~2 s.
A-5 the packaged source was silently truncated to 9,988 B; fixed and re-compiled
from the package (0/0).

## 4. Package contents (16 required items)

| # | item | location |
|---|---|---|
| 1-3 | zones A / B / C | `RUNS\*_A_*_zones.csv`, `*_B_*`, `*_C_*` (per window/timeframe) |
| 4-6 | events A / B / C | `RUNS\*_A_*_events.csv`, `*_B_*`, `*_C_*` |
| 7 | raw bars | `RUNS\*_bars.csv` (11 columns, unmodified) |
| 8 | settings + environment | `08_ENVIRONMENT_SETTINGS.md`, `RUNS\*_meta.csv` |
| 9 | compile report | `09_COMPILE_REPORT.md` |
| 10 | functional tests | `10_FUNCTIONAL_TESTS.md` |
| 11 | dataset QC | `11_QUALITY_CONTROL.md`, `QC_CHECKS.csv`, `QC_SUMMARY.csv` |
| 12 | statistics | `12_STATISTICS.md`, `STATS_BY_METHOD.csv`, `STATS_BY_BUCKET.csv` |
| 13 | control group | `06_CONTROL_GROUP.md`, `CONTROL_GROUP.csv` |
| 14 | parameter sensitivity | `14_PARAMETER_SENSITIVITY_MATRIX.md` |
| 15 | defects / limitations / not done | `15_AUDIT_AND_LIMITATIONS.md`, `15B_ADDENDUM_ANALYSIS_TOOL_DEFECTS.md`, `13_BIAS_AND_VALIDITY.md` |
| 16 | final EA source | `16_FINAL_SOURCE_v01-02.mq5` (+ `.ex5`) |

`S2024`, `S2025`, `S2026` are the empty outputs of the incomplete out-of-sample
pass; they are kept so the failure is visible rather than hidden.
