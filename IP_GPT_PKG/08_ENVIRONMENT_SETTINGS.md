# 08 - Environment, Broker and Run Settings

Project: Supply & Demand research dataset for XAUUSD
Generator: `21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5`
Analysis tool: `IP_GPT_Dataset_QC_Stats.mq5`
No trading was performed at any point. None of the programs contains
`OrderSend`, `CTrade`, `Buy()` or `Sell()`.

## 1. Terminal and platform

| Item | Value |
|---|---|
| Platform | MetaTrader 5 |
| Build | **6410** |
| Company | MetaQuotes Ltd. |
| CPU target used for compilation | AVX2 + FMA3 |
| CPU cores | 3 |
| OS | Windows Server 2019 build 17763 (KVM) |
| Data folder | `C:\Users\Administrator\AppData\Roaming\MetaQuotes\Terminal\D0E8209F77C8CF37AD8BF550E51FF075` |
| Compiler | MetaEditor MQL5 compiler build 6410 |
| Python compiler available | no (all QC/statistics computed with an MQL5 script) |

## 2. Broker, account, time zone

| Item | Value |
|---|---|
| Broker | Alpari |
| Server | `Alpari-MT5-Demo` |
| Account type | demo, hedging |
| Account login reported by the MCP bridge | 52910396 |
| Account login reported by the terminal (`ACCOUNT_LOGIN`) | 53345588 |
| Account currency | USD |
| Server time (read at run time) | 2026.12.31 16:53:58 |
| UTC time (same instant) | 2026.12.31 14:53:58 |
| Local machine time (same instant) | 2026.12.31 06:53:58 |
| Server UTC offset | **UTC+2** (observed in December; the offset is not
  corrected for a possible DST shift, see limitations) |
| Local UTC offset | UTC-8 |

Note: the MCP bridge and the terminal reported two different account logins
for the same terminal instance. This does not affect market data, but it is
recorded here because it is an unexplained environment observation.

**All timestamps inside every CSV are server time (UTC+2), not UTC and not
local time.**

## 3. Instrument (exact symbol of this broker)

The broker exposes the symbol **without any suffix**: `XAUUSD`.

| Property | Value |
|---|---|
| Symbol | XAUUSD |
| Description | Gold (Spot) |
| Exchange / sector | XCCY / Commodities - Precious |
| Digits | 2 |
| Point | 0.01000000 |
| Tick size | 0.01000000 |
| Tick value | 0.10 USD |
| Contract size | 100.00 |
| Currency base / profit / margin | USD / USD / USD |
| Calculation mode | CFD leverage |
| Volume min / max / step | 0.01 / 100 / 0.01 |
| Stops level / freeze level | 0 / 0 |
| Spread | floating, 9 points observed at run time |
| Trade mode | full |
| Margin initial / maintenance | 0.00 / 0.00 (as reported by the terminal) |
| Swap long / short | 0.00 / 0.00 |

## 4. Available history

The terminal reports `data_available_from = 2004-06-11` for XAUUSD M5.
Spot-checks confirmed M5 bars on 2016-01-04, 2020-01-06 and 2024-01-08, i.e.
the history is deep enough for every window used here. Only a fraction of it
was used; see the run matrix.

## 5. Test windows

All windows are given in server time. Epoch values are the exact values
passed to the `datetime` inputs.

| Label | Start (server) | End (server) | Role |
|---|---|---|---|
| 2024 (Y1) | 2024.01.01 00:00 | 2024.12.31 23:59 | design / in-sample |
| 2025 (Y2) | 2025.01.01 00:00 | 2025.12.31 23:59 | out-of-sample #1 |
| 2026 (Y3) | 2026.01.01 00:00 | 2026.12.31 23:59 | out-of-sample #2 |
| 2024LONG | 2024.01.01 00:00 | 2025.06.30 23:59 | common-part consistency test |

Warm-up: `InpExtraWarmupBars = 2000` bars before the requested start, so the
ATR(14) reference and the Method C lookback are always fully populated
before the first analysed bar. The first bar actually loaded is reported in
every `_meta.csv` (`first_bar_time`); for the 2024 window it is
2023.12.26 01:05.

## 6. Default generator parameters (baseline runs)

```
InpTimeframe              = PERIOD_M5
InpExtraWarmupBars        = 2000
InpMaxBars                = 5000000
InpATRPeriod              = 14
InpZoneMinWidthATR        = 0.05
InpZoneMaxWidthATR        = 3.00
InpTouchToleranceATR      = 0.05
InpInvalidationPolicy     = INVALIDATE_BY_WICK
InpInvalidationBufferATR  = 0.10
InpA_MaxBaseRangeATR      = 1.50
InpA_MaxMeanBodyATR       = 0.60
InpA_MinDepartureATR      = 1.00
InpA_MinCloseBeyondATR    = 0.20
InpB_MinBaseBars          = 2
InpB_MaxBaseBars          = 5
InpB_MaxBaseRangeATR      = 1.80
InpB_MaxMeanBodyATR       = 0.60
InpB_MinOverlapRatio      = 0.20
InpB_MinDepartureATR      = 1.00
InpB_MinCloseBeyondATR    = 0.20
InpB_MinDepartureBodyRatio= 0.30
InpB_OneZonePerBar        = true
InpC_RollingLookback      = 20
InpC_MinBreakoutATR       = 0.20
InpC_ZoneWidthATR         = 0.50
InpMaxForwardBars         = 48
InpHorizonOffsetBars      = 1
InpSuccessThresholdATR    = 1.00
InpRecordRepeatedTouches  = true
InpStopAtInvalidation     = true
InpMaxZoneLifeBars        = 5000
InpExportRawBars          = true
InpOverwriteExisting      = true
InpFlushEveryRows         = 50000
```

`InpHorizonOffsetBars = 1` and `InpMaxZoneLifeBars = 5000` are **new in
v01-02**; they are part of the corrected definition and not free
"optimisation" knobs. Their effect is quantified in the parameter report.

## 7. Output naming convention

`<prefix>_<symbol>_<timeframe>_<method>_<run tag>_{zones|events|bars|meta}.csv`

Example: `D_XAUUSD_PERIOD_M5_A_2024A_zones.csv`

In v01-01 the method tag was missing from the file name, so A/B/C/ALL runs
silently overwrote each other. That is fixed in v01-02 (audit item F-05).

## 8. Reproducibility

Every run writes a `_meta.csv` that contains the full parameter set, the
terminal build, the server, the account, the symbol specification, the
first/last bar actually loaded, the requested window, and the row counts.
Any run can be reproduced by re-attaching the EA to any chart with the
parameters in that meta file. The generator is deterministic: the
repeatability run `2024ALLR` uses exactly the same inputs as `2024ALL`.
