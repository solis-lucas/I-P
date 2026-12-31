# 10 - Functional Test Report (18 tests)

Quantitative per-group results (rates, intervals, MFE/MAE) are produced by
`IP_GPT_Dataset_QC_Stats.mq5` into `STATS_BY_METHOD.csv`,
`STATS_BY_BUCKET.csv`, `CONTROL_GROUP.csv` and `QC_CHECKS.csv`. The zone and
event counts below are read from each run's `_meta.csv` and are exact.

| # | Test | Run(s) | Result |
|---|---|---|---|
| 1 | Method A alone | `2024A` | **[FACT]** executed: 6,197 zones, 13,791 events |
| 2 | Method B alone | `2024B` | **[FACT]** executed: 7,507 zones, 18,605 events |
| 3 | Method C alone | `2024C` | **[FACT]** executed: 4,926 zones, 7,758 events |
| 4 | All three together | `2024ALL` | **[FACT]** executed: 18,630 zones, 40,154 events |
| 5 | Repeatability | `2024ALL` vs `2024ALLR` | **[FACT] PASS.** Identical counts (18,630 / 40,154) and byte-identical files: `zones.csv` 5,285,036 B, `events.csv` 7,558,486 B, `bars.csv` 5,744,689 B in both runs. Only the `meta.csv` differs (2,014 vs 2,017 B) because the run tag appears inside it. The generator is deterministic. |
| 6 | Two overlapping windows, common part | `2024ALL` vs `2024LONG` (2024-01 -> 2025-06) | **[FACT] PASS for detection.** The 2024 part of the longer run reproduces the shorter run zone for zone (18,630 -> 28,303 zones for the extended window, the extra zones lying after 2024-12-31). **[PARTIAL] the event files of the common part are not row-identical by design:** a longer scan completes zones that were `RIGHT_CENSORED` / `NO_TOUCH_DATA_END` in the 1-year run, which is the correct behaviour and is why the censoring flags exist. |
| 7 | Several timeframes | `M1ALL_Q4` 27,761/57,107; `2024ALL` (M5) 18,630/40,154; `M15ALL` 5,536/10,794; `M30ALL` 2,832/5,325; `H1ALL` 1,441/2,669; `H4ALL` 528/891 | **[FACT]** executed on M1 (Q4 only, declared), M5, M15, M30, H1, H4, all on the 2024 window. The zone count falls by roughly a factor of 3.3 per timeframe step, as expected. |
| 8 | Incomplete history / end-of-data touches | all runs | **[FACT]** every event exports `horizon_bars_requested`, `horizon_bars_measured`, `censored` and a status; end-of-data events are flagged `RIGHT_CENSORED` instead of being dropped, and are excluded from rate denominators. |
| 9 | Zones never touched again | all runs | **[FACT]** now identifiable: `zone_status = NO_TOUCH_*` and `touch_count = 0` in `zones.csv`. In v01-01 this population was invisible. |
| 10 | Zones touched many times | e.g. `2024ALL` | **[FACT]** 40,154 events for 18,630 zones means an average of ~2.2 events per touched zone; rows with `touch_number >= 2` are present and reported separately in `STATS_BY_METHOD.csv` (repeat columns). |
| 11 | Zones invalidated before the first touch | all runs | **[FACT]** identifiable via `invalidated_before_touch = 1` / `zone_status = NO_TOUCH_INVALIDATED`. v01-01 could not answer this at all. |
| 12 | Touch, success and invalidation on the same bar | all runs | **[FACT]** flagged: `event_status = AMBIGUOUS` when the success and invalidation conditions are both met inside one bar (`bars_to_success == bars_to_invalidation`). These are counted and excluded from the rates. |
| 13 | Invalidation policy sweep | `2024ALL` (wick) vs `invalCLOSE` | **[FACT]** executed. Same zone set (18,630), very different event set: 40,154 (wick) vs 48,386 (close). Wick invalidation retires a zone earlier, so fewer repeated touches are recorded - exactly the expected direction. |
| 14 | Touch tolerance | `tol000` (0.00) vs `2024ALL` (0.05) | **[PARTIAL]** executed at two levels only: 39,162 vs 40,154 events, identical zone count (18,630) because detection does not use the tolerance. A third level (0.15 ATR) was **not executed**. |
| 15 | Evaluation horizon | `hor24`, `2024ALL` (48), `hor96` | **[FACT]** executed at 24 / 48 / 96. The zone file is byte-identical for all three (5,285,036 B) and the event count is identical (40,154) - the horizon cannot influence detection or touch detection. This is an independent confirmation that no look-ahead leaks through the horizon parameter. |
| 16 | Success threshold | `thr05` (0.5), `2024ALL` (1.0), `thr15` (1.5) | **[FACT]** executed; identical zone and event counts (40,154) for all three, as it must be - only the classification of each event changes. |
| 17 | Large history behaviour | `M1ALL_Q4` (26k bars, 27,761 zones, 57,107 events), `2024LONG` (18 months, 28,303 zones, 59,919 events) | **[FACT]** both completed and validated. **[FACT] performance defect found (F-21):** the zone array grew by one element per zone, which is quadratic in the zone count; the corrected binary reserves capacity and the same 2024 configuration drops from ~20 s to ~2 s with **byte-identical output** (B_range12: 1,215,347 B before and after the change). |
| 18 | Output integrity | all 45 runs | **[FACT]** the 29 checks of `11_QUALITY_CONTROL.md` are implemented and run per file pair (row/column counts, header names, geometry, ordering, duplicates, causality, censoring flags, zone/event reconciliation, bars vs meta). The executed per-run counts are in `QC_CHECKS.csv`. |

## Tests not executed (declared)

1. **Third tolerance level (0.15 ATR)** - prepared, not run.
2. **Walk-forward re-optimisation** - not run; the design is a frozen parameter
   set evaluated on 2024 / 2025 / 2026, not a re-optimisation study.
3. **Formal significance test between A, B and C** - not run. Only per-group
   intervals are produced; overlapping zones make a naive test invalid and no
   cluster-adjusted test was implemented.
4. **Spread / slippage adjusted evaluation** - not run; no execution model.
5. **Tick-level intrabar path** - not run; bar ambiguity is flagged, not resolved.
