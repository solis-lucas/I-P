# 07 - PACKAGE INDEX

Root: `C:\Users\Administrator\AppData\Roaming\MetaQuotes\Terminal\D0E8209F77C8CF37AD8BF550E51FF075\MQL5\Files\IP_GPT_PKG`

## Reports (read in this order)

| file | content |
|---|---|
| `00_README_AND_SUMMARY.md` | final summary, 11 answers, status classification, 16-item map |
| `06_CONTROL_GROUP.md` | control group construction, results, bias, verdict |
| `08_ENVIRONMENT_SETTINGS.md` | MT5 build, broker, server, symbol specs, full parameter block |
| `09_COMPILE_REPORT.md` | compile results for v01-01, v01-02, analysis tool, packaged copy |
| `10_FUNCTIONAL_TESTS.md` | 18 functional tests mapped to runs with exact counts |
| `11_QUALITY_CONTROL.md` | definition of all 29 QC checks |
| `12_STATISTICS.md` | per-method/direction statistics, first vs repeat, MFE/MAE, bars |
| `13_BIAS_AND_VALIDITY.md` | fact / preliminary / hypothesis / not-tested separation |
| `14_PARAMETER_SENSITIVITY_MATRIX.md` | all 45 runs and the 26 one-at-a-time variants |
| `15_AUDIT_AND_LIMITATIONS.md` | generator defects F-01..F-21, look-ahead audit, limitations |
| `15B_ADDENDUM_ANALYSIS_TOOL_DEFECTS.md` | analysis-tool defects A-1..A-4, packaging A-5..A-6 |

## Computed tables (raw, machine readable)

`STATS_BY_METHOD.csv` (27 group rows), `STATS_BY_BUCKET.csv` (hour / quarter /
ATR-tercile), `QC_CHECKS.csv` (per-run check results), `QC_SUMMARY.csv`
(run-level counters - see A-1 before using its row-count columns),
`CONTROL_GROUP.csv` (3 rows).

## Raw data

`..\RUNS\` - 45 complete runs, each `IP_GPT_DATASET_<SYMBOL>_<TF>_<METHOD>_<TAG>_`
`zones.csv` / `_events.csv` / `_bars.csv` / `_meta.csv`.
`S2024\`, `S2025\`, `S2026\` - empty outputs of the incomplete out-of-sample
aggregate pass (kept deliberately, see A-4).

## Source

- Generator: `MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5`
- Packaged copy (compiled from inside the package, 0/0): `16_FINAL_SOURCE_v01-02.mq5` + `.ex5`
- Original, untouched: `MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-01.mq5`
- Analysis tool: `MQL5\Scripts\IP_GPT_Tools\IP_GPT_Dataset_QC_Stats.mq5`

## Re-run recipe

1. Attach `...v01-02.ex5` to a chart of the target symbol/timeframe. The whole
   job runs in `OnInit`; the EA then idles and never trades.
2. Inputs must be passed as epoch seconds for the dates, e.g.
   `InpStartDate=1704067200,InpEndDate=1735689540` (datetime strings are not
   parsed by the parameter string).
3. Do **not** recompile the `.ex5` while runs are attached: MT5 reloads the
   experts and restarts `OnInit`, truncating and regenerating their outputs.
4. To rebuild the aggregate tables, attach `IP_GPT_Dataset_QC_Stats.ex5` with
   `InpRunFolder=RUNS`, `InpOnlyRunTag=` (empty for all runs) and
   `InpOutFolder=IP_GPT_PKG`. Expect several minutes per run; the per-window
   mode (`InpOnlyRunTag=2024ALL`, `InpOutFolder=IP_GPT_PKG\S2024`) is the
   faster path and is the one that did not finish in this session.
