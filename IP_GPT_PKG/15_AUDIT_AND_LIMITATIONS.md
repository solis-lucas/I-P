# 15 - Source Audit, Corrected Version and Limitations

Audited file: `21-20261231-14051010-EA-I+-GPT-Dataset-v01-01.mq5` (1589 lines,
compiled 0 errors / 0 warnings).
Corrected file: `21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5`.
The original file was never modified; it still exists in
`MQL5\Experts\I +\` together with its compiled `.ex5`.

## Part A - What was verified and found correct in v01-01

| Area | Verdict | Evidence |
|---|---|---|
| Input declaration and defaults | OK | 44 inputs, coherent groups, defaults consistent with the filters |
| Chronological order of `g_rates` | OK | `CopyRates` fills past->future; `ArraySetAsSeries(g_rates,false)`; v01-02 adds an explicit strictly-ascending verification |
| `CopyRates` usage | OK | checked return value, `from_time` widened by the warm-up |
| Start / end of the analysis range | OK (with a warm-up caveat, see F-09/F-20) | `continue` before start, `break` after end |
| ATR causality | **OK** | `ATRBefore(index)` sums `TrueRange` over `[index-period, index-1]`, i.e. only bars strictly before the base |
| Base / departure features causality | **OK** | all features of bar `i` use bars `<= i`; the departure bar is the breakout bar, which is already closed |
| Zone availability time | **OK** | `available_time = breakout_time + PeriodSeconds()` = close of the breakout bar |
| First possible touch | **OK** | scan starts at `breakout_index+1`, whose open == `available_time` |
| Supply / demand direction | OK | `direction = +1` when the close breaks above the base high, `-1` below the base low |
| Method A (2-bar base) | OK | base = bars `i-2..i-1`, filters on base range, mean body, departure range and close distance |
| Method B (2..5 bar base) | OK for each individual `n` | the loop and all filters are correct per `n`; the defect is the *number* of zones emitted (F-07) |
| Method C geometry | OK as defined, **but not comparable to A/B** | zone = `[prev_high-width, prev_high]` (demand) or `[prev_low, prev_low+width]` (supply); `mean_body` and `overlap_ratio` are written as `0.0` |
| Touch definition | OK, but coarse | range intersection with a +/- tolerance band |
| Repeated-touch separation | OK | one episode = one contiguous run of touching bars |
| Unique identifiers | OK | `zone_id` and `event_id` are strict sequential counters |
| CSV writing / error handling | OK | handles checked, `FileClose` in `OnDeinit`, flush interval |
| Absence of trading code | **OK** | no `OrderSend`, `CTrade`, `Buy`, `Sell`, no `OnTrade*` |
| Look-ahead in zone detection | **NONE FOUND** | every input to every filter is a bar index `<= i` |

## Part B - Defects found and fixed in v01-02

Severity: **S1** invalidates results, **S2** distorts results, **S3** usability/reproducibility.

### F-01 (S1) Evaluation horizon was N+1 bars and censoring was misclassified
v01-01 loop:
```
int last = MathMin(ArraySize(g_rates)-1, touch_index+InpMaxForwardBars);
for(int j = touch_index; j <= last; j++) { measured++; ... }
```
`last` is *inclusive*, so with `InpMaxForwardBars = 48` the loop measures 49
bars. In addition, the "complete horizon" test was `measured >= InpMaxForwardBars`,
which is also true for a window that was truncated by the end of the data
(measured = 48 out of 49). Consequence: an unknown number of events were
labelled `HORIZON_COMPLETE` while they were in fact right-censored, and every
MFE/MAE was computed over one extra bar.
**Fix:** the window is `[touch+offset, touch+offset+N-1]`, exactly N bars, and
`censored = (measured < N)`. `measured` is exported per event so the reader can
verify it.

### F-02 (S1) Success/invalidation ordering was lost
v01-01 evaluated the status with the priority `ambiguous > invalidated > success`.
A zone that reached the success threshold at bar 5 and was invalidated at bar 12
was labelled `INVALIDATED`, although the success happened first. Every
"success rate" built on that column is wrong for that population.
**Fix:** the first success bar and the first invalidation bar are both kept, and
the status is `SUCCESS_BEFORE_INVALIDATION`, `INVALIDATION_BEFORE_SUCCESS`,
`AMBIGUOUS` (same bar) or `SUCCESS` / `INVALIDATED` when only one occurred.

### F-03 (S1) MFE/MAE were truncated at invalidation
v01-01 broke the measurement loop as soon as `InpStopAtInvalidation` was set and
the bar invalidated the zone, so MFE (and MAE) were computed over a window that
depended on the outcome. This is a classic survivorship/look-ahead-adjacent
bias: winners are measured over the full horizon, losers only up to the moment
they lost.
**Fix:** the full horizon is always measured. `InpStopAtInvalidation` now only
retires the zone for *further touch episodes*, which is its natural meaning.

### F-04 (S2) Zones invalidated before the first touch disappeared
They produced no event row and no zone flag, so they were indistinguishable from
zones that were simply never touched. Tests 9 and 11 of the specification cannot
be answered from v01-01 output.
**Fix:** zone rows now carry `touch_count`, `first_touch_time`,
`bars_to_first_touch`, `invalidated_before_touch`, `zone_invalidated_time`,
`zone_invalidated_bars`, `scan_bars` and `zone_status`
(`TOUCHED`, `NO_TOUCH_INVALIDATED`, `NO_TOUCH_LIFETIME_EXPIRED`,
`NO_TOUCH_DATA_END`). Zone rows are written after the event scan.

### F-05 (S2) Output files overwrote each other
The file name was `prefix_symbol_timeframe[_suffix]`, without the method. With
`InpOverwriteExisting = true` (the default) running A, then B, then C, then ALL
left only the last run on disk. A whole experimental matrix could silently
collapse into one file.
**Fix:** the method tag and an optional run tag are part of the file name.

### F-06 (S3) No parameter or environment fingerprint
v01-01 wrote no record of the parameters, the build, the symbol specification or
the bar range actually loaded, so a CSV could not be reproduced from itself.
**Fix:** every run writes `_meta.csv` (build, server, account, symbol
specification, window, all 44 parameters, first/last bar, row counts).

### F-07 (S2) Method B emitted up to four nested zones per breakout bar
For one departure bar the loop ran `n = 2..5` and could add a zone for each `n`
that satisfied the filters. Those zones share the same breakout bar, strongly
overlap and are not independent observations.
**Fix:** `InpB_OneZonePerBar` (default true) walks `n` from the widest to the
narrowest base and stops after the first accepted base. The old behaviour is
still available (`false`) and was measured as run `Bmulti`.

### F-08 (S3) Unbounded per-zone scan and an undefined zone lifetime
v01-01 scanned each zone to the end of the data (`O(zones x bars)`), and a zone
formed in January could be "touched" in December. That is neither a meaningful
supply/demand zone nor affordable on long histories.
**Fix:** `InpMaxZoneLifeBars` (bars after the breakout; default 5000). 0 restores
the unlimited v01-01 behaviour. The lifetime actually scanned is exported in
`scan_bars`.

### F-09 / F-20 (S2) ATR warm-up was assumed, never verified
`ATRBefore()` returns 0 when there are fewer than `period` bars before the base,
and the detection silently skips those bars. With the v01-01 default
`InpExtraWarmupBars = 300` (25 h on M5) the requested warm-up window can fall
entirely inside a weekend: it was observed that a 2024-01-01 start produced
**zero** usable warm-up bars and the first ~14 bars of the year could not be
analysed. Nothing in v01-01 reported this.
**Fix:** the loader verifies the first loaded bar against
`start - ATRPeriod*period`, prints a warning when the warm-up is short, and
exports `first_detectable_index` and `first_bar_time`. All experiments here use
2000 warm-up bars.

### F-10 (S2) Touch quality was not recorded
A bar that only grazes the tolerance band and a bar that trades through the whole
zone were identical in the output, so the sensitivity of every statistic to the
tolerance setting could not be separated from the sensitivity to penetration
depth.
**Fix:** events carry `penetration_ratio` (0..1 = fraction of the zone width
covered by the bar range), `episode_bars` and `touch_bar_invalidated`.

### F-11 (S3) `bars_to_mfe` / `bars_to_mae` were 0 when undefined
Both were initialised to 0 and updated only on a strict improvement, so "the
farthest favourable excursion happened on the touch bar" and "there was no
favourable excursion at all" had the same encoding.
**Fix:** they are `-1` when undefined.

### F-12 (S2, inherent to OHLC data) Intrabar path is unknown
With bar data only, the order of the high and the low inside one bar cannot be
known. If a bar satisfies both the success and the invalidation condition, the
event is flagged `AMBIGUOUS` and is excluded from the success-rate denominators.
This is a real limitation of the data, not something that can be fixed by code;
it is quantified in the QC report.

### F-13 (S3) `InpMaxBars` aborted the whole run
Exceeding the cap returned `false` and produced no output at all. **Fix:** the
limit is raised to 5,000,000 (enough for 6 years of M1) and still aborts, but the
message states the exact numbers. Truncation instead of aborting is left for a
future version.

### F-14 (S3) `OnInit` returned `INIT_SUCCEEDED` even when generation failed
**Status in v01-02:** the run still returns `INIT_SUCCEEDED`, but every failure
path now prints an explicit reason and no file is left with a header-only body
except when the file could not be produced (the meta file then records the
counters). This remains a **known cosmetic defect**.

### F-15 (S3) No data-continuity verification
Chronological order is verified; missing bars (weekends, holidays, broker gaps)
are not counted. The `_bars.csv` file contains the raw bars in the window, so any
consumer can quantify gaps. Not fixed in code, reported as a limitation.

### F-16 (documentation) Method C is not the same construct as A and B
In A and B the zone is the *base range* (the compressed consolidation). In C the
zone is a band of width `InpC_ZoneWidthATR * ATR` placed directly below the
broken range high (demand) or above the broken range low (supply), i.e. the
retest band of the broken structural level. Method C writes `mean_body = 0` and
`overlap_ratio = 0` because those statistics describe a compression base that C
does not use. Any comparison of A/B/C must not use those columns, and the
methods must not be pooled without saying so.

### F-17 (S3) Width-rejected zones were invisible
`AddZone()` silently returned for zones whose width was outside
`[InpZoneMinWidthATR, InpZoneMaxWidthATR]`. **Fix:** a counter is now printed and
exported (`zones_rejected_by_width`). It was 0 for every run in this study.

### F-18 (S2) `InpInvalidationPolicy` affected measurement, not just the zone
See F-03. The policy now only decides invalidation, which is evaluated
independently of the measurement window.

## Part C - Look-ahead audit (explicit)

For every zone the following must hold, and is verified by the QC script for
every single event row (`event_before_available_time` check):

1. `ATR reference` = mean true range over `[base_start-period, base_start-1]`.
2. `base_high/base_low/body/overlap` = statistics of bars `[base_start, base_end]`,
   `base_end = breakout_index-1`.
3. `departure_*` = statistics of the breakout bar only.
4. `available_time = breakout_time + period` (the breakout bar must be closed).
5. The first event has `touch_time >= available_time`. In bar terms the scan
   starts at `breakout_index+1`.
6. No zone feature uses `breakout_index+1` or later.

The QC report verifies item 5 on the produced files. Items 1-4 are structural
properties of the code (the only arrays read are `g_rates[<=i]`).

## Part D - Remaining limitations that a reader must know

1. **Single broker, single instrument, single demo server.** Spot gold at Alpari
   is a CFD feed, not the global OTC gold market. Volume is the broker's tick
   volume / real volume field, **not** traded size, and a bullish candle is **no**
   evidence that buyers outnumbered sellers.
2. **No spread model.** All measurements use the bar OHLC of the feed; the
   floating spread (9..20 points observed) is recorded per bar in `_bars.csv` but
   is not applied to the MFE/MAE or to the success threshold.
3. **Reference price = zone midpoint.** Success, MFE and MAE are measured from
   `(zone_low+zone_high)/2`. For a wide zone (up to 3 ATR) this can be up to 1.5
   ATR away from the edge that price actually touched, so the distance to the
   success threshold is not the distance a trader would face from the entry edge.
   The limitation is inherent to v01-01's definition and was kept, on purpose, to
   stay comparable. The width is exported (`zone_width_atr`) so a reader can
   re-derive an edge-based version.
4. **Bar resolution only.** Touch order inside a bar is unknown (F-12).
5. **Zone lifetime is a bar count**, so the same number means 17 days on M5 and
   2.7 years on H4. Cross-timeframe comparisons inherit this.
6. **Overlapping zones are not resolved.** In the `ALL` runs a zone from A, one
   from B and one from C can cover the same price area and the same touch bar.
   The events are then dependent observations; the statistics report them
   separately per method and the bootstrap is blocked by month, but no attempt is
   made to build an independent sample.
7. **Timestamp offset.** Server time is UTC+2 as observed in December. If the
   server applies a DST shift the hour-of-day buckets are offset by one hour for
   part of the year. This cannot be verified from the terminal API alone.
8. **`InpMaxForwardBars = 48` on M5 is four hours.** Conclusions are therefore
   about the next four hours, not about "the" reaction of price to a zone.
9. **No cost, no slippage, no execution model.** Nothing here is a trading
   result; no order was ever sent.
