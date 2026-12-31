# 09 - Compilation and Static Verification Report

Compiler: MetaEditor / MQL5 compiler build **6410**, target **AVX2 + FMA3**.

## 1. Baseline: the file delivered by the user

```
File   : MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-01.mq5
Size   : 35,845 bytes / 1589 lines
Result : Compilation succeeded: 0 errors, 0 warnings
Elapsed: 3.1 s
```

The compiled `.ex5` was already present (46,694 bytes, 2026.12.31 14:48).
A clean compilation says nothing about logical correctness; the logical audit is
in report 15.

## 2. Corrected version

```
File   : MQL5\Experts\I +\21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5
Size   : 57,056 bytes
Result : Compilation succeeded: 0 errors, 0 warnings
Elapsed: 4.5 s
```

Changes that were compiled in, in order:

1. First full rewrite with audit fixes F-01..F-20 -> 0 errors / 0 warnings (first attempt).
2. `ArrayResize(g_zones, size+1)` -> `ArrayResize(g_zones, size+1, 8192)`
   (performance fix F-21, allocation strategy only) -> 0 errors / 0 warnings.

The original v01-01 file was **never modified**; it remains in place with its
own `.ex5`.

## 3. Analysis tool

```
File   : MQL5\Scripts\IP_GPT_Tools\IP_GPT_Dataset_QC_Stats.mq5
Result : Compilation succeeded: 0 errors, 0 warnings
```

Two fixes were needed during development of the tool (recorded for transparency,
they are tool defects, not dataset defects):

- `FileFindFirst` returns the bare file name for a sub-folder pattern, so the
  run folder had to be prepended before opening the matching files.
- The median helper read the flat per-group buffer from index 0 instead of the
  group slice; a group offset was introduced.

## 4. Static checks performed on the corrected source

| Check | Result |
|---|---|
| Any trading call (`OrderSend`, `CTrade`, `Buy`, `Sell`, `OrderModify`) | none |
| `OnTradeTransaction`, `OnTick` trading logic | none (`OnTick` is empty) |
| Uninitialised variables | none |
| Unused inputs | none |
| Array index before use | every index derives from a loop over `ArraySize(g_rates)`; base indices are guarded (`start < 1`, `i < 3`) |
| `CopyRates` return value checked | yes, plus an explicit chronological-order verification |
| `FileOpen` handles checked | yes, for zones, events, bars and meta |
| Handle leaks | all four handles closed in `CloseOutputFiles()` from `OnDeinit` |
| Division by zero | guarded (`atr > 0`, `departure_range > 0`, `mae_atr > 1e-9`, `width > 0`) |
| Hard-coded digits/point | no, taken from `SYMBOL_DIGITS` / `SYMBOL_POINT` |

## 5. Warnings that remain

None. 0 errors and 0 warnings in every build reported here.

## 6. Known defects intentionally left in v01-02

- `OnInit()` returns `INIT_SUCCEEDED` even if the generation failed (the failure
  is only printed). Cosmetic, does not affect the data.
- `InpMaxBars` aborts the run instead of truncating.
- Data continuity (missing bars) is verified for ordering only, not for gaps.
  The raw bar file is exported so a consumer can measure gaps.
