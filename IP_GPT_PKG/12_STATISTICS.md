# 12 - STATISTICS (per method, per direction)

Status: **PRELIMINARY**. Computed by `IP_GPT_Dataset_QC_Stats.mq5` on the three
full-history ALL-method runs (PERIOD_M15, PERIOD_H1, PERIOD_H4). The per-window
subsets S2024 / S2025 / S2026 were launched but did not finish (see
`15B_ADDENDUM_ANALYSIS_TOOL_DEFECTS.md`, item A-4); their CSV files are 0 bytes.
No number in this file may be quoted as a final result.

Source tables (raw, unedited):
- `IP_GPT_PKG\STATS_BY_METHOD.csv` (27 group rows)
- `IP_GPT_PKG\STATS_BY_BUCKET.csv` (hour / quarter / ATR-tercile buckets)
- `IP_GPT_PKG\QC_CHECKS.csv`, `QC_SUMMARY.csv`
- `IP_GPT_PKG\CONTROL_GROUP.csv`

Definitions used: success = favourable excursion from the zone midpoint reaches
`InpSuccessThresholdATR` (1.00 ATR) inside an exact 48-bar horizon starting at
`touch+1`; first touch = touch_number 1; repeat = touch_number >= 2;
decided_n = events with a success/invalidation decision (censored and
no-horizon events excluded from the denominator).

## 1. Zone and event counts

| TF | method | zones | demand | supply | touched | untouched | events | first | repeat |
|---|---|---|---|---|---|---|---|---|---|
| M15 | A | 1697 | 878 | 819 | 1670 | 27 | 3422 | 1670 | 1752 |
| M15 | B | 2139 | 1111 | 1028 | 2110 | 29 | 4791 | 2110 | 2681 |
| M15 | C | 1700 | 975 | 725 | 1670 | 30 | 2581 | 1670 | 911 |
| M15 | ALL | 5536 | 2964 | 2572 | 5450 | 86 | 10794 | 5450 | 5344 |
| H1 | A | 467 | 243 | 224 | 460 | 7 | 891 | 460 | 431 |
| H1 | B | 554 | 289 | 265 | 541 | 13 | 1153 | 541 | 612 |
| H1 | C | 420 | 259 | 161 | 399 | 21 | 625 | 399 | 226 |
| H1 | ALL | 1441 | 791 | 650 | 1400 | 41 | 2669 | 1400 | 1269 |
| H4 | A | 176 | 99 | 77 | 159 | 17 | 299 | 159 | 140 |
| H4 | B | 213 | 118 | 95 | 194 | 19 | 408 | 194 | 214 |
| H4 | C | 139 | 100 | 39 | 130 | 9 | 184 | 130 | 54 |
| H4 | ALL | 528 | 317 | 211 | 483 | 45 | 891 | 483 | 408 |

Method B finds the most zones at every timeframe; C finds the fewest and its
zones are the most concentrated in one direction (H4: 100 demand vs 39 supply).

## 2. First-touch success rate (Wilson 95% CI)

| TF | method | dir | decided | successes | rate | 95% CI |
|---|---|---|---|---|---|---|
| M15 | A | demand | 806 | 571 | 0.708 | 0.676-0.739 |
| M15 | A | supply | 777 | 509 | 0.655 | 0.621-0.688 |
| M15 | B | demand | 1046 | 818 | 0.782 | 0.756-0.806 |
| M15 | B | supply | 985 | 727 | 0.738 | 0.710-0.765 |
| M15 | C | demand | 839 | 417 | 0.497 | 0.463-0.531 |
| M15 | C | supply | 655 | 317 | 0.484 | 0.446-0.522 |
| H1 | A | demand | 222 | 149 | 0.671 | 0.607-0.730 |
| H1 | A | supply | 212 | 124 | 0.585 | 0.518-0.649 |
| H1 | B | demand | 264 | 202 | 0.765 | 0.710-0.812 |
| H1 | B | supply | 251 | 166 | 0.661 | 0.601-0.717 |
| H1 | C | demand | 222 | 110 | 0.495 | 0.430-0.561 |
| H1 | C | supply | 146 | 76 | 0.521 | 0.440-0.600 |
| H4 | A | demand | 80 | 50 | 0.625 | 0.515-0.723 |
| H4 | A | supply | 68 | 40 | 0.588 | 0.470-0.697 |
| H4 | B | demand | 100 | 78 | 0.780 | 0.689-0.850 |
| H4 | B | supply | 83 | 55 | 0.663 | 0.556-0.755 |
| H4 | C | demand | 85 | 43 | 0.506 | 0.402-0.610 |
| H4 | C | supply | 37 | 14 | 0.378 | 0.241-0.539 |

Ranking is identical at all three timeframes: **B > A > C**.
C is statistically indistinguishable from a coin flip at M15 and H1 and is
below 0.40 for H4 supply (n=37, wide CI).

## 3. First touch vs repeated touch

| TF | method | dir | first rate | repeat rate | delta |
|---|---|---|---|---|---|
| M15 | A | demand | 0.708 | 0.729 | +0.021 |
| M15 | A | supply | 0.655 | 0.693 | +0.038 |
| M15 | B | demand | 0.782 | 0.795 | +0.013 |
| M15 | B | supply | 0.738 | 0.788 | +0.050 |
| M15 | C | demand | 0.497 | 0.494 | -0.003 |
| M15 | C | supply | 0.484 | 0.497 | +0.013 |
| H1 | A | demand | 0.671 | 0.716 | +0.045 |
| H1 | A | supply | 0.585 | 0.704 | +0.119 |
| H1 | B | demand | 0.765 | 0.780 | +0.015 |
| H1 | B | supply | 0.661 | 0.765 | +0.104 |
| H1 | C | demand | 0.495 | 0.459 | -0.036 |
| H1 | C | supply | 0.521 | 0.418 | -0.103 |
| H4 | B | demand | 0.780 | 0.757 | -0.023 |
| H4 | C | demand | 0.506 | 0.350 | -0.156 |

Repeat touches are slightly **better** than first touches for A and B and
slightly **worse** for C. The direction is not consistent across timeframes for
B (H4 flips), so this is a hypothesis, not a result. Repeat-touch events are not
independent of the first-touch event of the same zone (same geometry, same
regime), so the two rates must not be treated as two independent samples.

## 4. Excursion magnitudes (ATR units, midpoint reference)

| TF | method | dir | MFE mean | MFE median | MAE mean | MAE median | MFE/MAE mean |
|---|---|---|---|---|---|---|---|
| M15 | A | demand | 5.86 | 4.57 | 4.02 | 2.37 | 7.48 |
| M15 | B | demand | 5.89 | 3.44 | 3.74 | 1.48 | 5.81 |
| M15 | C | demand | 6.12 | 4.52 | 4.45 | 2.42 | 19.43 |
| H1 | A | demand | 5.15 | 4.42 | 3.14 | 2.22 | 16.46 |
| H1 | B | demand | 5.29 | 3.18 | 3.12 | 1.05 | 17.12 |
| H1 | C | demand | 4.60 | 4.63 | 3.92 | 2.33 | 3.44 |
| H4 | A | demand | 5.57 | 5.53 | 2.47 | 1.42 | 5.69 |
| H4 | B | demand | 5.22 | 4.94 | 2.48 | 1.97 | 9.08 |
| H4 | C | demand | 5.28 | 6.14 | 3.44 | 1.39 | 7.23 |

MFE means are similar across methods (4.6-6.1 ATR) while MAE differs: B has the
smallest median MAE at M15 and H1 (1.48 / 1.05 ATR). Because the horizon is a
fixed 48 bars, MFE is a *censored* maximum, not a realised target.

## 5. Bars to outcome

| TF | method | bars to success (mean) | bars to invalidation (mean) |
|---|---|---|---|
| M15 | A | 3.90 / 4.69 | 8.30 / 9.44 |
| M15 | B | 3.36 / 3.77 | 9.82 / 10.87 |
| M15 | C | 5.91 / 5.11 | 5.43 / 5.30 |
| H1 | A | 4.25 / 5.15 | 7.57 / 8.67 |
| H1 | B | 3.74 / 4.51 | 9.47 / 11.38 |
| H1 | C | 6.82 / 6.00 | 5.35 / 6.77 |
| H4 | A | 4.24 / 5.58 | 7.06 / 9.11 |
| H4 | B | 3.92 / 4.21 | 10.15 / 11.20 |
| H4 | C | 5.29 / 6.76 | 5.12 / 3.07 |

(demand / supply). B reaches its threshold fastest and is invalidated slowest;
C is the opposite. This is consistent with C's near-coin-flip success rate:
C zones are broken levels that price re-tests immediately, so both outcomes
happen quickly.

## 6. Censoring, ambiguity, never-touched zones

| TF | censored events | no-horizon events | ambiguous | untouched zones | invalidated before first touch |
|---|---|---|---|---|---|
| M15 | 19 | 0 | 640 | 86 | 3 |
| H1 | 26 | 0 | 125 | 41 | 0 |
| H4 | 27 | 0 | 31 | 45 | 0 |

Censored events are kept in the files and excluded from rate denominators.
Ambiguity (success and invalidation on the same bar) is 5.9% at M15, 4.7% at H1,
3.5% at H4 - it is recorded, never silently resolved.

## 7. What these numbers do and do not support

Supported (definitive, data-level):
- The three methods produce structurally valid, causally ordered datasets.
- Method B produces the most zones and the highest first-touch success rate at
  every timeframe tested.
- Method C is the weakest and its rate is close to the base rate of the
  instrument at these horizons.

Not supported:
- Any claim that zones "work". The control comparison (file 06) shows zone
  touches underperform randomly chosen comparable bars, so the success rate
  above is largely a property of the 1-ATR / 48-bar measurement rule, not of
  the zones.
- Out-of-sample stability: the chronological split was prepared (S2024/S2025/
  S2026) but the aggregate pass did not complete.
- Any confidence interval other than Wilson. The block-bootstrap columns in
  `STATS_BY_METHOD.csv` are defective (identical for every group in a run) and
  must be ignored - see A-2 in `15B_ADDENDUM_ANALYSIS_TOOL_DEFECTS.md`.
