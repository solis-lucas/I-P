# 13 - Bias Review and Scientific Validity

This report separates three levels of statement, which are **not** interchangeable:

- **[FACT]** verified on the produced files or on the code (reproducible).
- **[PRESENT] a descriptive statistic of the produced sample (it is what it is;
  it says nothing about the future or about significance).
- **[HYPOTHESIS] a claim that would need a separate test.
- **[NOT TESTED] a question this environment could not answer.

## 1. Look-ahead (future information)

**[FACT] No look-ahead was found in the detection layer.** Every input of every
filter is a bar index `<= i` where `i` is the breakout bar:
ATR from `[base_start-period, base_start-1]`, base statistics from
`[base_start, base_end]`, departure statistics from bar `i` only.
`available_time` is the close of bar `i`, and the event scan starts at bar
`i+1`. The QC script re-checks this on every single event row
(`event_before_available_time`).

**[FACT] The v01-01 measurement layer did contain a forward-looking-like defect**,
not in the detection but in the evaluation: MFE/MAE were truncated at the
invalidation bar, so the measured window depended on the outcome (audit item
F-03). This biases the losing cases downward and inflates every "average MFE".
It is fixed in v01-02, and this is the single most important reason the v01-01
numbers must not be used for research.

**[HYPOTHESIS] Selection of the reference price** (zone midpoint) is a modelling
choice, not a bias, but it interacts with zone width: wide zones start further
from the threshold. Reading MFE/MAE without `zone_width_atr` will therefore
confound "strong reaction" with "narrow zone".

## 2. Selection bias in zone definition

**[FACT] The zone definition is fully mechanical and applied to every bar**, so
there is no manual cherry-picking of good-looking zones.

**[FACT] But the *sample is not independent*.** All three methods can produce a
zone on the same bar, and Method B (before the fix) could produce up to four
nested zones per bar. Overlapping zones share the same price area and the same
touch episodes. Treating them as independent observations inflates every
effective sample size and shrinks any confidence interval artificially.

**[FACT] The consecutive-bar duplication is severe by construction.** Method A
fires on many consecutive bars (base = the two previous bars), so the same
supply/demand area is re-detected several times in a row. This is measurable in
`zones.csv` (`breakout_time` within one or two bars, overlapping
`[zone_low, zone_high]`).

**Consequence for the reader:** the bootstrap interval provided in the
statistics is blocked by calendar month, which handles serial dependence at the
monthly scale but does **not** correct for zone-to-zone overlap inside a month.
The reported intervals are therefore a lower bound on the true uncertainty.

## 3. Survivorship / deletion of failures

**[FACT]** In v01-02 no zone is removed from the zones file, whatever its
outcome. Zones that were never touched, zones invalidated before their first
touch, and zones still alive at the end of the data are all present with an
explicit `zone_status`.

**[FACT]** In v01-01 the zones invalidated before their first touch produced no
row at all, which makes a "success rate" computed from the events file a
success rate over a selected subsample. This is corrected.

**[FACT]** Right-censored events (horizon not fully available before the end of
the data) are flagged (`censored = 1`, `event_status = RIGHT_CENSORED`) and are
**excluded** from the rate denominators instead of being counted as failures.
They are counted and reported separately. Any consumer who silently drops the
`censored` column will bias the last weeks of each window.

## 4. Multiple testing

**[FACT] 49 datasets were produced**, of which 26 are distinct single-parameter
variations of a baseline. Every additional configuration is one more chance to
find a "good" setting by chance. No correction (Bonferroni, FDR) has been
applied to the parameter table, and **the best-looking configuration in the
sensitivity table must not be read as the best configuration**.

**[FACT]** The three methods were reported separately and never pooled. Where a
comparison is made, the two groups are compared with their own interval, and no
formal test of difference was computed - so a difference in rate is
**[PRESENT]**, not **[FACT] significant**.

## 5. Time-split, not random split

**[FACT] The validation scheme is strictly chronological:**
2024 is the design window (all parameter choices were made on it),
2025 and 2026 are untouched out-of-sample windows. Only the 2024 window was
used to build the sensitivity matrix; 2025 and 2026 were run with the baseline
parameters only.

**[NOT TESTED]** No walk-forward re-optimisation was performed. No random
cross-validation was used (deliberately: shuffling time-ordered rows leaks
information).

## 6. Data quality and execution realism

**[FACT]** All measurements use the broker's bar OHLC. There is **no spread
model**: the floating spread (9..20 points observed, exported per bar in
`_bars.csv`) is not subtracted from MFE/MAE and does not move the touch
tolerance. A zone that is "touched" only inside the spread band would not be
reachable in practice.

**[FACT]** Tick volume and real volume are broker counters (**not** traded size,
not buyer/seller counts). A bullish candle is **not** evidence that buyers
outnumbered sellers. No column of this dataset claims otherwise.

**[FACT]** Gold at this broker is a CFD on a single demo/retail feed, not the
global OTC market. Cross-broker differences in quotes, session times and gaps
are not represented here.

## 7. Low-liquidity hours and volatility regimes

**[FACT] Both effects are measurable in the delivered tables**
(`STATS_BY_BUCKET.csv`: hour-of-day buckets, quarterly buckets, ATR terciles).
The intent of shipping them is that any conclusion drawn from the aggregate must
be checked against them.

**[HYPOTHESIS]** Zones touched during thin liquidity (server hours 20-23 and the
Sunday/Monday open) should be less reliable; the per-bucket table lets that be
tested. It is **not** concluded here.

## 8. What this dataset can and cannot support

**Can support:**
- a reproducible, audited, point-in-time dataset of mechanically defined
  supply/demand zones with causal availability timestamps;
- descriptive statistics of the forward reaction (MFE/MAE, time to threshold,
  time to invalidation) per method, direction, timeframe, hour and volatility
  regime;
- a no-zone control group comparison.

**Cannot support:**
- any statement about the global gold market;
- any profitability or tradability claim (no spread, no slippage, no execution);
- an independence-based significance test (overlapping zones);
- a statement that one method "works better" without a formal test that this
  project did not perform.
