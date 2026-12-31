# 11 - Dataset Quality Control

Run by `IP_GPT_Dataset_QC_Stats.mq5`. Every check is executed for **every one
of the 49 runs**; the per-run counts are in `QC_CHECKS.csv` and the per-run
totals in `QC_SUMMARY.csv`. This document defines what each check means and
what would count as a failure.

## 1. Structural checks

| id | Check | Failure means |
|---|---|---|
| 1 | `zones_rows` / `events_rows` / `bars_rows` (informational row count) | - |
| 2 | schema version of every row is `2.00` | a partially written or foreign file |
| 3 | header names match the 34/34/11 column contract | a schema drift; any consumer would mis-read columns |
| 4 | non-numeric value in a numeric column | corrupted cell |

## 2. Zone-level checks

| id | Check | Failure means |
|---|---|---|
| 5 | `zone_high > zone_low` | inverted geometry |
| 6 | `zone_width / atr` inside `[InpZoneMinWidthATR, InpZoneMaxWidthATR]` | the width filter was bypassed |
| 7 | `atr_reference > 0` | a zone built on an unusable ATR |
| 8 | `available_time == breakout_time + period` | broken availability definition (look-ahead risk) |
| 9 | `zone_id` strictly sequential (1..N) | duplicated or lost id |
| 10 | `base_start <= base_end < breakout` | impossible time order |
| 11 | `zone_low > 0` | non-positive price |

## 3. Event-level checks

| id | Check | Failure means |
|---|---|---|
| 12 | `touch_time >= available_time` | **look-ahead - the single most important check** |
| 13 | `zone_id` of every event exists in the zone file | orphan event |
| 14 | `mfe >= 0` and `mae >= 0` | negative excursion |
| 15 | `horizon_measured <= horizon_requested` | over-long window |
| 16 | `censored == (horizon_measured < horizon_requested)` | mis-classified censoring |
| 17 | `status` consistent with the success/invalidation flags | contradictory row |
| 18 | `event_id` strictly sequential | duplicated or lost id |
| 19 | number of events per zone == `zones.touch_count` | the two files disagree |
| 20 | `horizon_measured > 0` (warning only) | event at the very end of the data |
| 21 | `ambiguous` count (informational) | - |

## 4. Bar-level checks

| id | Check | Failure means |
|---|---|---|
| 22 | `high >= low` and `low <= min(open,close) <= max(open,close) <= high` | malformed OHLC |
| 23 | strictly ascending timestamps | unsorted or duplicated time |
| 24 | duplicate timestamp | duplicated bar |
| 25 | `open > 0` and `close > 0` | non-positive price |
| 26 | `bars_in_file == meta.bars_written` | truncated export |
| 27 | `bars_rows` vs `meta.loaded_bars` | informational: the bars file contains only the requested window, the loader also loads the warm-up, so `bars_rows < loaded_bars` by the warm-up amount - this is expected and is reported with the exact numbers in the detail column |

## 5. Cross-file reconciliation

| id | Check | Failure means |
|---|---|---|
| 19 | zone `touch_count` vs events per zone | the two exports disagree |
| 26 | bar rows vs meta counter | truncated file |
| 28 | `zones_rows` vs `meta.zones_written` (in `QC_SUMMARY.csv`) | truncated zones file |
| 29 | `events_rows` vs `meta.events_written` | truncated events file |

## 6. Interpretation rules used in the report

1. **Errors** (checks 5-9, 12-16, 19, 22-26) must be exactly zero for the data
   to be usable. Any non-zero error count is reported as a failure, not as a
   warning.
2. **Warnings** (17, 20) are reported and quantified; they are expected to be
   non-zero and do not invalidate the data.
3. **Informational** (1, 21) are never treated as failures.
4. Any difference between a file row count and the matching `_meta.csv` counter
   must be explained. The only legitimate difference that was observed is the
   bars file containing the requested window only (the warm-up bars are loaded
   but not exported).

The concrete per-run numbers, including the exact zero/total of each check, are
in `QC_CHECKS.csv` - one row per (run, check) with a `count` column, written by
the tool from the files themselves and not typed by hand.
