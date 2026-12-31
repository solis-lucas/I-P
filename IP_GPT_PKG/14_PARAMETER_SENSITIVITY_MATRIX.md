# 14 - Parameter Sensitivity: complete run matrix with measured counts

Baseline unless the row says otherwise: XAUUSD, M5, 2024 window
(2024.01.01 00:00 -> 2024.12.31 23:59 server time), warm-up 2000 bars,
`InpMaxZoneLifeBars = 5000`, `InpHorizonOffsetBars = 1`, `InpMaxForwardBars = 48`,
`InpSuccessThresholdATR = 1.0`, wick invalidation, buffer 0.10 ATR,
touch tolerance 0.05 ATR.

**45 datasets were produced.** The zone and event counts below were read from
each run's `_meta.csv` (`zones_detected`, `events_written`), not typed by hand.
Rates, MFE/MAE and intervals are in `STATS_BY_METHOD.csv` and `12_STATISTICS.md`.

## A. Method, window, timeframe, repeatability

| Run tag | Method | TF | Window | Zones | Events |
|---|---|---|---|---|---|
| `2024A` | A | M5 | 2024 | 6,197 | 13,791 |
| `2024B` | B | M5 | 2024 | 7,507 | 18,605 |
| `2024C` | C | M5 | 2024 | 4,926 | 7,758 |
| `2024ALL` | ALL | M5 | 2024 | 18,630 | 40,154 |
| `2024ALLR` | ALL | M5 | 2024 (repeat) | 18,630 | 40,154 |
| `2024LONG` | ALL | M5 | 2024-01 -> 2025-06 | 28,303 | 59,919 |
| `2025ALL` | ALL | M5 | 2025 | 19,389 | 40,269 |
| `2026ALL` | ALL | M5 | 2026 | 19,872 | 41,250 |
| `M1ALL_Q4` | ALL | M1 | 2024 Q4 | 27,761 | 57,107 |
| `M15ALL` | ALL | M15 | 2024 | 5,536 | 10,794 |
| `M30ALL` | ALL | M30 | 2024 | 2,832 | 5,325 |
| `H1ALL` | ALL | H1 | 2024 | 1,441 | 2,669 |
| `H4ALL` | ALL | H4 | 2024 | 528 | 891 |

Note on M1: a full year of M1 is ~5x the M5 bar count; the run was limited to
Q4 2024 (declared limitation, not a silent choice).

## B. Evaluation parameters (2024, M5, ALL)

| Run tag | Input | Value | Zones | Events |
|---|---|---|---|---|
| `2024ALL` | baseline | - | 18,630 | 40,154 |
| `tol000` | `InpTouchToleranceATR` | 0.00 | 18,630 | 39,162 |
| `hor24` | `InpMaxForwardBars` | 24 | 18,630 | 40,154 |
| `hor96` | `InpMaxForwardBars` | 96 | 18,630 | 40,154 |
| `thr05` | `InpSuccessThresholdATR` | 0.5 | 18,630 | 40,154 |
| `thr15` | `InpSuccessThresholdATR` | 1.5 | 18,630 | 40,154 |
| `invalCLOSE` | `InpInvalidationPolicy` | CLOSE | 18,630 | 48,386 |
| `life1000` | `InpMaxZoneLifeBars` | 1000 | 18,630 | 38,846 |

Three of these are **self-checks that pass**: changing the horizon or the
success threshold cannot change which episodes touch a zone, and indeed the
event count is identical (40,154). The zone count is identical for every row
because none of these parameters is used in detection. Only the tolerance and
the invalidation policy change the event set, exactly as intended.

## C. Method A - one parameter at a time (three levels each)

| Parameter | Level | Run tag | Zones | Events |
|---|---|---|---|---|
| `InpA_MaxBaseRangeATR` | 1.0 | `A_base10` | 2,526 | 5,194 |
| | 1.5 | `2024A` | 6,197 | 13,791 |
| | 2.5 | `A_base25` | 7,625 | 17,393 |
| `InpA_MaxMeanBodyATR` | 0.4 | `A_body04` | 4,500 | 9,736 |
| | 0.6 | `2024A` | 6,197 | 13,791 |
| | 0.9 | `A_body09` | 6,766 | 15,200 |
| `InpA_MinDepartureATR` | 0.7 | `A_dep07` | 8,663 | 19,516 |
| | 1.0 | `2024A` | 6,197 | 13,791 |
| | 1.5 | `A_dep15` | 2,149 | 4,690 |
| `InpA_MinCloseBeyondATR` | 0.1 | `A_close01` | 7,055 | 15,699 |
| | 0.2 | `2024A` | 6,197 | 13,791 |
| | 0.4 | `A_close04` | 4,399 | 9,685 |

## D. Method B - one parameter at a time (three levels each)

| Parameter | Level | Run tag | Zones | Events |
|---|---|---|---|---|
| `InpB_MaxBaseBars` | 2 | `B_bars2` | 6,823 | 15,387 |
| | 3 | `B_bars23` | 7,317 | 17,447 |
| | 5 | `2024B` | 7,507 | 18,605 |
| `InpB_MaxBaseRangeATR` | 1.2 | `B_range12` | 4,298 | 9,597 |
| | 1.8 | `2024B` | 7,507 | 18,605 |
| | 2.5 | `B_range25` | 8,679 | 22,927 |
| `InpB_MaxMeanBodyATR` | 0.4 | `B_body04` | 5,685 | 13,827 |
| | 0.6 | `2024B` | 7,507 | 18,605 |
| | 0.9 | `B_body09` | 8,266 | 20,627 |
| `InpB_MinOverlapRatio` | 0.0 | `B_over00` | 7,580 | 18,780 |
| | 0.2 | `2024B` | 7,507 | 18,605 |
| | 0.5 | `B_over05` | 6,066 | 14,839 |
| `InpB_MinDepartureATR` | 0.7 | `B_dep07` | 10,249 | 25,803 |
| | 1.0 | `2024B` | 7,507 | 18,605 |
| | 1.5 | `B_dep15` | 2,823 | 6,841 |
| `InpB_OneZonePerBar` | false | `Bmulti` | 17,219 | 41,723 |
| | true | `2024B` | 7,507 | 18,605 |

The nested-zone variant is the clearest single measurement of the F-07 defect:
allowing one zone per base length (2..5) more than doubles the zone count
(7,507 -> 17,219) and doubles the event count, from the same price series and
the same filters.

## E. Method C - one parameter at a time (three levels each)

| Parameter | Level | Run tag | Zones | Events |
|---|---|---|---|---|
| `InpC_RollingLookback` | 10 | `C_look10` | 6,958 | 11,305 |
| | 20 | `2024C` | 4,926 | 7,758 |
| | 40 | `C_look40` | 3,433 | 5,249 |
| `InpC_MinBreakoutATR` | 0.1 | `C_brk01` | 6,072 | 9,700 |
| | 0.2 | `2024C` | 4,926 | 7,758 |
| | 0.5 | `C_brk05` | 2,747 | 4,066 |
| `InpC_ZoneWidthATR` | 0.25 | `C_w025` | 4,926 | 6,626 |
| | 0.5 | `2024C` | 4,926 | 7,758 |
| | 1.0 | `C_w100` | 4,926 | 9,900 |

The zone count is identical across the width levels (4,926) and the event count
grows with width: the number of *structures* is fixed by the break rule, only
the retest band around each broken level changes. That is the expected geometry
of Method C and confirms that C is a different construct from A and B.

## F. Observations that follow directly from the table (no statistics needed)

1. **Every method reacts strongly to its parameters.** Method A ranges over
   2,149..8,663 zones (a factor of 4) and Method B over 2,823..17,219 (a factor
   of 6). This is a **stability warning**: the "number of zones" is not a
   property of gold, it is a property of the parameters.
2. **The most sensitive parameters are the departure filters**
   (`A_MinDepartureATR`, `B_MinDepartureATR`) and, for Method C, the breakout
   threshold: ±0.3..0.5 ATR of change moves the sample by a factor of 2-4.
3. **The least sensitive is the width dimension** for Method C, where the
   structure count is unchanged.
4. Since 26 of the 45 runs are single-parameter variations, the effective number
   of explored degrees of freedom is 26 - this must be counted as multiple
   testing when any of these settings is later called "the" setting.
