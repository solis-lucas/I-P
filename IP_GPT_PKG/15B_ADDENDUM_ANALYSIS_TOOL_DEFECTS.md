# 15B - ADDENDUM: DEFECTS IN THE ANALYSIS TOOL AND IN THE PACKAGING

These are defects of `IP_GPT_Dataset_QC_Stats.mq5` (the analysis tool, not the
dataset generator) and of the packaging step. They were found while assembling
the reports. They affect the *summary tables*, never the raw run files.

## A-1 (S3, fixed in reporting) QC_SUMMARY.csv row-count columns are sums

`QC_SUMMARY.csv` reports, for example,

```
zones_rows=9855  events_rows=0  bars_rows=0   (H1ALL)
1441 + 2669 + 5745 = 9855
```

so the three counters were accumulated across all three files and written into
the first column. The authoritative per-file counts are in `QC_CHECKS.csv`,
`check_id = 1` (`zones_rows`, `events_rows`, `bars_rows`), and they match the
`_meta.csv` counters exactly (1441 / 2669 / 5745). Cause: the summary writer
reused one counter set for the three files instead of resetting per file.
Impact: none on the data; `QC_SUMMARY.csv` row counts must be read from
`QC_CHECKS.csv` instead. **Not fixed in code** (the tool is not part of the
deliverable dataset); documented so nobody quotes the wrong number.

## A-2 (S2, not fixed) Block-bootstrap CI columns are not group-specific

In `STATS_BY_METHOD.csv` the columns `first_boot_lo` / `first_boot_hi` are
identical for every group inside a run (H1: 0.599853 / 0.652112 for all nine
rows; H4: 0.560510 / 0.679335; M15: 0.641091 / 0.671856). A per-group bootstrap
cannot produce identical bounds for groups with n=37 and n=2691. Cause: the
bootstrap was run once over the whole run's event set and the resulting bounds
were written into every row (the same flat-buffer indexing problem that was
already fixed for the median, `g_median_offset`, was not applied to the
bootstrap buffer).

**Consequence: the bootstrap columns must be ignored.** Only the Wilson
intervals in `first_wilson_lo/hi` are valid per group. No block-bootstrap
confidence interval is available in this delivery.

## A-3 (S3, not fixed) Median columns are zero for the combined ALL group

`mfe_atr_median`, `mae_atr_median`, `mfe_mae_median` are `0.000000` for every
`direction = ALL` row while the means are non-zero. The per-direction medians
are correct. Cause: the median helper sorts a slice of a flat buffer; for the
combined group the slice offset is not applied. Use the per-direction medians
only.

## A-4 (S2, not fixed) Per-window aggregate pass did not complete

Three chart-attached instances were started for the chronological subsets
(`InpOnlyRunTag = 2024ALL / 2025ALL / 2026ALL`, output to
`IP_GPT_PKG\S2024`, `\S2025`, `\S2026`). They created the five output files but
wrote 0 bytes and did not print the completion line. The MQL5 CSV-read plus
27 full-array `ArraySort` calls per run is too slow for a per-run pass over
40k-57k events in this environment, and the terminal was not left running long
enough. **No out-of-sample statistics exist in this delivery.** The raw data for
those windows does exist (runs `2024ALL`, `2025ALL`, `2026ALL` in
`MQL5\Files\RUNS`), so the pass can be repeated; the exact command is in
`07_PACKAGE_INDEX.md`.

## A-5 (S1, fixed) Packaged source file was truncated

`16_FINAL_SOURCE_v01-02.mq5` was first written as a 9,988-byte fragment (header
comment + struct declarations only, no `OnInit`) - a silent truncation during
packaging. A truncated source in the package is worse than no source, because it
looks authoritative.

Fixed by copying the authoritative file
`MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5`
(57,062 bytes) into the package in byte slices and then **compiling the packaged
copy**: `0 errors, 0 warnings, 3691 ms, AVX2 + FMA3`. The packaged copy is
therefore proven complete and compilable, not merely present.

## A-6 (S3, open) Original v01-01 source is not duplicated in the package

The original 35,845-byte `...-v01-01.mq5` was left untouched in place (as
required) and is **not** copied into `IP_GPT_PKG`. The MCP tool set has no file
copy operation and the MQL5 file sandbox cannot reach `MQL5\Experts`, so the
copy has to be done by hand or by a shell command outside this session. Path:
`MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-01.mq5`.
