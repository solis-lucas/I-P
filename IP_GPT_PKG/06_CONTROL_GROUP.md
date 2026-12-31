# 06 - CONTROL GROUP

Status: **DONE but WEAK**. A control group was built and compared; the comparison
is reported as-is, including the fact that it contradicts the zone hypothesis.

Raw file: `IP_GPT_PKG\CONTROL_GROUP.csv` (3 rows, one per analysed run).

## 1. How the control group was built

`IP_GPT_QC_Stats.mq5` walks the raw-bars file of each run and marks a bar as
"occupied" if that bar index falls inside any recorded zone touch episode of
that run. Every `InpControlStride`-th (23) non-occupied bar is then taken as a
control point, and the **same** forward-evaluation rules are applied to it:

- reference price = that bar's close (the closest analogue of the zone midpoint);
- horizon = the same 48 bars starting at `control_index + 1`;
- success = favourable excursion >= 1.00 ATR (ATR from the bars before the bar);
- both directions evaluated (control_up = long, control_down = short);
- MFE/MAE measured identically.

## 2. Result

| TF | occupied bars | control points | control up rate | control down rate | zone demand rate | zone supply rate | edge demand | edge supply |
|---|---|---|---|---|---|---|---|---|
| M15 | 18217 | 195 | 0.841 | 0.764 | 0.671 | 0.643 | **-0.170** | **-0.122** |
| H1 | 4355 | 59 | 0.814 | 0.763 | 0.651 | 0.601 | **-0.162** | **-0.162** |
| H4 | 1305 | 11 | 0.818 | 0.818 | 0.645 | 0.580 | **-0.173** | **-0.238** |

MFE/MAE of the control points are of the same order as the zones
(e.g. H1 control up MFE 4.89 ATR / MAE 3.16 ATR vs zone demand MFE 5.19 ATR).

## 3. Interpretation - and why it must not be over-read

The measured edge is **negative at every timeframe and in both directions**:
a randomly chosen non-zone bar reaches +1 ATR within 48 bars *more often* than a
zone touch does. Two conclusions follow:

1. The 60-78% "success rate" of the zones is **not evidence that zones work**.
   It is mostly a property of the measurement rule (1 ATR target, 48-bar horizon,
   gold's typical 48-bar range) plus the fact that a zone touch is, by
   construction, a bar that has already moved into a level.
2. Any downstream model that uses "zone touch" as a bullish/bearish feature must
   be compared against this base rate, not against 50%.

Why the comparison is nevertheless **not a clean experiment**:

- **Selection bias in the control set.** Control bars are, by construction, bars
  that never touched any zone. That systematically removes trending/breakout
  bars and bars near structure, i.e. exactly the bars with the largest forward
  excursions. This biases the control rate **upward** and therefore biases the
  measured edge **downward**. The true edge is unknown; it is bounded above by
  the numbers in the table.
- **Tiny control samples.** 59 (H1) and 11 (H4) control points. The H4 row is
  effectively anecdotal and its -0.238 edge is not a measurement.
- **No volatility matching.** The brief asked for control points matched on time,
  volatility and move size. Only the ATR-tercile breakdown in
  `STATS_BY_BUCKET.csv` provides a partial volatility stratification; a proper
  1:1 matched control (same bar, same ATR bucket, same session) was **not built**.
- **Direction asymmetry.** Control up/down are the same bar evaluated in both
  directions, so they are perfectly dependent; the two "edges" are not two
  independent tests.

## 4. What would be needed for a valid control group

1. Match each zone-touch event to k control bars drawn from the *same*
   volatility tercile, *same* hour bucket, *same* timeframe and *same* calendar
   month, without requiring them to be zone-free (matching on "no zone" is what
   created the bias above).
2. Report the matched difference with a month-block bootstrap CI.
3. Repeat on the chronological hold-out window (S2026) only, after the
   parameters are frozen.

## 5. Verdict

Control group: **built, executed, reported - and it fails to support the zone
hypothesis.** It is not strong enough to *reject* the hypothesis either, because
of the selection bias described in section 3. It is strong enough to forbid the
statement "zone touches succeed 65% of the time, therefore zones have an edge".
