//+------------------------------------------------------------------+
//| 21-20261231-14051010-EA-I+-GPT-Dataset-v01-02.mq5                |
//| Research Dataset Generator - Supply and Demand                   |
//| MetaTrader 5                                                     |
//| No trading functions are used.                                   |
//+------------------------------------------------------------------+
//| CHANGES vs v01-01 (audit trail, see AUDIT report)                |
//|                                                                  |
//| F-01  Evaluation horizon was measured from touch_index to        |
//|       touch_index+N inclusive => N+1 bars, and status           |
//|       HORIZON_COMPLETE could be assigned to a truncated window.  |
//|       Fixed: exact N bars starting at touch_index+offset.        |
//|       Censoring is now decided on the measured count only.       |
//|                                                                  |
//| F-02  Success/invalidation ordering was lossy: a zone that hit   |
//|       the success threshold and was invalidated later was        |
//|       labelled INVALIDATED only. Fixed: explicit ordering        |
//|       statuses (SUCCESS_BEFORE_INVALIDATION,                     |
//|       INVALIDATION_BEFORE_SUCCESS, AMBIGUOUS).                   |
//|                                                                  |
//| F-03  MFE/MAE were truncated at the invalidation bar because the |
//|       measurement loop broke early (survivorship bias). Fixed:   |
//|       the full horizon is always measured; invalidation is       |
//|       recorded independently. InpStopAtInvalidation now only     |
//|       retires a zone for further touch episodes.                 |
//|                                                                  |
//| F-04  Zones invalidated before their first touch were silently   |
//|       dropped: they produced no event row and were              |
//|       indistinguishable from never-touched zones. Fixed:         |
//|       zone-level summary columns (touch_count,                   |
//|       invalidated_before_touch, zone_status).                    |
//|                                                                  |
//| F-05  Output file names did not contain the detection method,    |
//|       so A / B / C / ALL runs with InpOverwriteExisting=true     |
//|       overwrote each other. Fixed: method tag in file name.      |
//|                                                                  |
//| F-06  No environment / parameter fingerprint was exported.       |
//|       Fixed: <base>_meta.csv written for every run.              |
//|                                                                  |
//| F-07  Method B could emit up to four nested zones (n=2..5) for   |
//|       the same breakout bar. Fixed: InpB_OneZonePerBar picks the |
//|       widest base that satisfies the filters.                    |
//|                                                                  |
//| F-08  Unbounded per-zone scan made long histories impractical     |
//|       (O(zones*bars)) and formalised an undefined "zone life".   |
//|       Fixed: InpMaxZoneLifeBars (0 = unlimited).                 |
//|                                                                  |
//| F-09  ATR warm-up was assumed but never verified. Fixed: the     |
//|       first ATR-usable bar is logged and exported in meta.       |
//|                                                                  |
//| F-10  Touch quality was not recorded (tolerance-only touch vs     |
//|       deep penetration). Fixed: penetration_ratio,              |
//|       episode_bars, touch_bar_invalidated columns.               |
//|                                                                  |
//| Look-ahead audit: every detection input (base bars, ATR window,  |
//| departure bar) is <= the breakout bar; zone availability is the  |
//| breakout bar close; no event exists before availability.         |
//+------------------------------------------------------------------+
#property strict
#property version   "1.02"
#property description "Historical Supply and Demand Research Dataset Generator"

//====================================================================
// ENUMS
//====================================================================

enum ENUM_METHOD_MODE
{
   METHOD_A = 0,
   METHOD_B = 1,
   METHOD_C = 2,
   METHOD_ALL = 3
};

enum ENUM_INVALIDATION_MODE
{
   INVALIDATE_BY_WICK = 0,
   INVALIDATE_BY_CLOSE = 1
};

//====================================================================
// INPUTS
//====================================================================

input group "01. DATA SOURCE"

input string InpSymbol = "";
input ENUM_TIMEFRAMES InpTimeframe = PERIOD_M5;

input datetime InpStartDate = D'2020.01.01 00:00';
input datetime InpEndDate   = D'2026.12.31 23:59';

input int InpExtraWarmupBars = 300;
input int InpMaxBars = 5000000;

input group "02. DETECTION METHODS"

input ENUM_METHOD_MODE InpMethod = METHOD_ALL;

input bool InpEnableMethodA = true;
input bool InpEnableMethodB = true;
input bool InpEnableMethodC = true;

input group "03. COMMON PARAMETERS"

input int InpATRPeriod = 14;

input double InpZoneMinWidthATR = 0.05;
input double InpZoneMaxWidthATR = 3.00;

input double InpTouchToleranceATR = 0.05;

input ENUM_INVALIDATION_MODE InpInvalidationPolicy = INVALIDATE_BY_WICK;

input double InpInvalidationBufferATR = 0.10;

input group "04. METHOD A - TWO BAR BASE"

input double InpA_MaxBaseRangeATR = 1.50;
input double InpA_MaxMeanBodyATR = 0.60;
input double InpA_MinDepartureATR = 1.00;
input double InpA_MinCloseBeyondATR = 0.20;

input group "05. METHOD B - COMPRESSION BASE"

input int InpB_MinBaseBars = 2;
input int InpB_MaxBaseBars = 5;

input double InpB_MaxBaseRangeATR = 1.80;
input double InpB_MaxMeanBodyATR = 0.60;
input double InpB_MinOverlapRatio = 0.20;
input double InpB_MinDepartureATR = 1.00;
input double InpB_MinCloseBeyondATR = 0.20;
input double InpB_MinDepartureBodyRatio = 0.30;
input bool   InpB_OneZonePerBar = true;

input group "06. METHOD C - STRUCTURAL BREAKOUT"

input int InpC_RollingLookback = 20;
input double InpC_MinBreakoutATR = 0.20;
input double InpC_ZoneWidthATR = 0.50;

input group "07. FORWARD EVALUATION"

input int InpMaxForwardBars = 48;

input int InpHorizonOffsetBars = 1;

input double InpSuccessThresholdATR = 1.00;

input bool InpRecordRepeatedTouches = true;
input bool InpStopAtInvalidation = true;

input int InpMaxZoneLifeBars = 5000;

input group "08. OUTPUT"

input string InpFilePrefix = "IP_GPT_DATASET";

input string InpRunTag = "";

input bool InpExportRawBars = true;
input bool InpUseCommonFiles = false;
input bool InpOverwriteExisting = true;

input int InpFlushEveryRows = 50000;

//====================================================================
// STRUCTURES
//====================================================================

struct SZone
{
   long id;

   string method;

   int direction;

   int base_start;
   int base_end;
   int breakout_index;

   datetime base_start_time;
   datetime base_end_time;
   datetime breakout_time;
   datetime available_time;

   double zone_low;
   double zone_high;

   double atr_reference;

   double base_range;
   double mean_body;
   double overlap_ratio;

   double departure_range;
   double departure_body;
   double departure_close_location;
   double departure_atr;

   // ---- zone level summary (v01-02) ----
   int      base_bar_count;
   long     scan_bars;
   int      touch_count;

   int      first_touch_index;
   datetime first_touch_time;
   int      bars_to_first_touch;

   bool     invalidated_before_touch;

   int      invalidated_index;
   datetime zone_invalidated_time;
   int      zone_invalidated_bars;

   string   zone_status;
};

struct SEvent
{
   long event_id;
   long zone_id;

   int touch_number;

   datetime touch_time;

   int bars_after_available;

   double reference_price;

   double mfe;
   double mae;

   double mfe_atr;
   double mae_atr;

   int bars_to_mfe;
   int bars_to_mae;

   int bars_to_success;
   int bars_to_invalidation;

   bool success;
   bool invalidated;
   bool ambiguous;

   int    horizon_requested;
   int    horizon_measured;
   bool   censored;
   double penetration_ratio;
   int    episode_bars;
   bool   touch_bar_invalidated;

   string status;
};

//====================================================================
// GLOBAL VARIABLES
//====================================================================

MqlRates g_rates[];

SZone g_zones[];

string g_symbol;

int g_digits = 0;

double g_point = 0.0;

long g_next_zone_id = 1;
long g_next_event_id = 1;

int g_file_zones = INVALID_HANDLE;
int g_file_events = INVALID_HANDLE;
int g_file_bars = INVALID_HANDLE;
int g_file_meta = INVALID_HANDLE;

string g_filename_zones;
string g_filename_events;
string g_filename_bars;
string g_filename_meta;

long g_exported_zones = 0;
long g_exported_events = 0;
long g_exported_bars = 0;

long g_rejected_width = 0;
long g_detected_zones = 0;
long g_bars_scanned = 0;
long g_first_detectable_index = 0;

// environment fingerprint
string g_terminal_name = "";
string g_terminal_company = "";
string g_terminal_build = "";
string g_account_server = "";
string g_account_company = "";
long   g_account_login = 0;
string g_symbol_description = "";
double g_contract_size = 0.0;
double g_tick_size = 0.0;
double g_tick_value = 0.0;
double g_spread_points = 0.0;
string g_currency_base = "";
string g_currency_profit = "";

//====================================================================
// GENERAL FUNCTIONS
//====================================================================

string DateString(datetime value)
{
   MqlDateTime dt;
   TimeToStruct(value, dt);

   return StringFormat("%04d%02d%02d",
                       dt.year,
                       dt.mon,
                       dt.day);
}

//--------------------------------------------------------------------

string TimeframeString(ENUM_TIMEFRAMES tf)
{
   return EnumToString(tf);
}

//--------------------------------------------------------------------

string MethodTag()
{
   if(InpMethod == METHOD_A)
      return "A";

   if(InpMethod == METHOD_B)
      return "B";

   if(InpMethod == METHOD_C)
      return "C";

   return "ALL";
}

//--------------------------------------------------------------------

string DirectionName(int direction)
{
   if(direction == 1)
      return "DEMAND";

   if(direction == -1)
      return "SUPPLY";

   return "UNKNOWN";
}

//--------------------------------------------------------------------

int FileFlags()
{
   int flags = FILE_WRITE | FILE_CSV | FILE_ANSI;

   if(InpUseCommonFiles)
      flags |= FILE_COMMON;

   return flags;
}

//--------------------------------------------------------------------

bool OpenOutputFiles()
{
   string suffix = "";

   if(!InpOverwriteExisting)
   {
      suffix = "_" +
               DateString(TimeCurrent()) +
               "_" +
               IntegerToString((int)GetTickCount());
   }

   string tag = "";

   if(StringLen(InpRunTag) > 0)
      tag = "_" + InpRunTag;

   string base = InpFilePrefix + "_" +
                 g_symbol + "_" +
                 TimeframeString(InpTimeframe) + "_" +
                 MethodTag() + tag + suffix;

   g_filename_zones  = base + "_zones.csv";
   g_filename_events = base + "_events.csv";
   g_filename_bars   = base + "_bars.csv";
   g_filename_meta   = base + "_meta.csv";

   g_file_zones = FileOpen(g_filename_zones,
                           FileFlags(),
                           ',');

   if(g_file_zones == INVALID_HANDLE)
   {
      Print("Cannot open zones file. Error: ", GetLastError());
      return false;
   }

   g_file_events = FileOpen(g_filename_events,
                            FileFlags(),
                            ',');

   if(g_file_events == INVALID_HANDLE)
   {
      Print("Cannot open events file. Error: ", GetLastError());
      return false;
   }

   if(InpExportRawBars)
   {
      g_file_bars = FileOpen(g_filename_bars,
                             FileFlags(),
                             ',');

      if(g_file_bars == INVALID_HANDLE)
      {
         Print("Cannot open bars file. Error: ", GetLastError());
         return false;
      }
   }

   g_file_meta = FileOpen(g_filename_meta,
                          FileFlags(),
                          ',');

   if(g_file_meta == INVALID_HANDLE)
   {
      Print("Cannot open meta file. Error: ", GetLastError());
      return false;
   }

   WriteHeaders();

   return true;
}

//--------------------------------------------------------------------

void CloseOutputFiles()
{
   if(g_file_zones != INVALID_HANDLE)
   {
      FileFlush(g_file_zones);
      FileClose(g_file_zones);
      g_file_zones = INVALID_HANDLE;
   }

   if(g_file_events != INVALID_HANDLE)
   {
      FileFlush(g_file_events);
      FileClose(g_file_events);
      g_file_events = INVALID_HANDLE;
   }

   if(g_file_bars != INVALID_HANDLE)
   {
      FileFlush(g_file_bars);
      FileClose(g_file_bars);
      g_file_bars = INVALID_HANDLE;
   }

   if(g_file_meta != INVALID_HANDLE)
   {
      FileFlush(g_file_meta);
      FileClose(g_file_meta);
      g_file_meta = INVALID_HANDLE;
   }
}

//--------------------------------------------------------------------

void WriteHeaders()
{
   FileWrite(g_file_zones,
      "schema_version",
      "symbol",
      "timeframe",
      "method",
      "zone_id",
      "direction",
      "direction_name",
      "base_start_time",
      "base_end_time",
      "breakout_time",
      "available_time",
      "base_bar_count",
      "zone_low",
      "zone_high",
      "zone_width",
      "zone_width_atr",
      "atr_reference",
      "base_range",
      "base_range_atr",
      "mean_body",
      "mean_body_atr",
      "overlap_ratio",
      "departure_range",
      "departure_body",

      "departure_close_location",
      "departure_atr",
      "scan_bars",
      "touch_count",
      "first_touch_time",
      "bars_to_first_touch",
      "invalidated_before_touch",
      "zone_invalidated_time",
      "zone_invalidated_bars",
      "zone_status"
   );

   FileWrite(g_file_events,
      "schema_version",
      "symbol",
      "timeframe",
      "method",
      "zone_id",
      "event_id",
      "direction",
      "direction_name",
      "touch_number",
      "touch_time",
      "bars_after_available",
      "reference_price",
      "zone_low",
      "zone_high",
      "atr_reference",
      "horizon_offset_bars",
      "horizon_bars_requested",
      "horizon_bars_measured",
      "censored",
      "penetration_ratio",
      "episode_bars",
      "touch_bar_invalidated",
      "mfe",
      "mae",
      "mfe_atr",
      "mae_atr",
      "bars_to_mfe",
      "bars_to_mae",
      "bars_to_success",
      "bars_to_invalidation",
      "success_flag",
      "invalidation_flag",
      "ambiguous_flag",
      "event_status"
   );

   if(InpExportRawBars)
   {
      FileWrite(g_file_bars,
         "schema_version",
         "symbol",
         "timeframe",
         "time",
         "open",
         "high",
         "low",
         "close",
         "tick_volume",
         "spread",
         "real_volume"
      );
   }

   FileWrite(g_file_meta, "key", "value");
}

//--------------------------------------------------------------------

void MetaWrite(string key, string value)
{
   if(g_file_meta == INVALID_HANDLE)
      return;

   FileWrite(g_file_meta, key, value);
}

//--------------------------------------------------------------------

void MetaWriteDouble(string key, double value, int digits)
{
   MetaWrite(key, DoubleToString(value, digits));
}

//--------------------------------------------------------------------

void MetaWriteInt(string key, long value)
{
   MetaWrite(key, IntegerToString(value));
}

//====================================================================
// MARKET DATA FUNCTIONS
//====================================================================

double CandleBody(int index)
{
   return MathAbs(g_rates[index].close -
                  g_rates[index].open);
}

//--------------------------------------------------------------------

double CandleRange(int index)
{
   return g_rates[index].high -
          g_rates[index].low;
}

//--------------------------------------------------------------------

double TrueRange(int index)
{
   if(index <= 0)
      return CandleRange(index);

   double a = g_rates[index].high -
              g_rates[index].low;

   double b = MathAbs(g_rates[index].high -
                      g_rates[index-1].close);

   double c = MathAbs(g_rates[index].low -
                      g_rates[index-1].close);

   return MathMax(a, MathMax(b, c));
}

//--------------------------------------------------------------------

// ATR is computed ONLY from the bars strictly before "index".
// It is therefore strictly causal with respect to a base starting at
// "index": no bar of the base and no later bar can influence it.
double ATRBefore(int index)
{
   int period = MathMax(1, InpATRPeriod);

   if(index < period)
      return 0.0;

   double sum = 0.0;

   for(int i = index-period; i < index; i++)
      sum += TrueRange(i);

   return sum / period;
}

//--------------------------------------------------------------------

double ClampValue(double value,
                  double minimum,
                  double maximum)
{
   return MathMax(minimum,
                  MathMin(maximum, value));
}

//--------------------------------------------------------------------

double OverlapRatio(int start,
                    int end)
{
   if(end <= start)
      return 0.0;

   double total = 0.0;
   int count = 0;

   for(int i = start + 1; i <= end; i++)
   {
      double previous_high = g_rates[i-1].high;
      double previous_low  = g_rates[i-1].low;

      double current_high = g_rates[i].high;
      double current_low  = g_rates[i].low;

      double overlap_high = MathMin(previous_high,
                                    current_high);

      double overlap_low = MathMax(previous_low,
                                   current_low);

      double overlap = MathMax(0.0,
                               overlap_high-overlap_low);

      double denominator = MathMax(
         g_rates[i].high-g_rates[i].low,
         g_rates[i-1].high-g_rates[i-1].low
      );

      if(denominator > 0.0)
         total += overlap / denominator;

      count++;
   }

   if(count <= 0)
      return 0.0;

   return total / count;
}

//====================================================================
// ZONE MANAGEMENT
//====================================================================

bool ValidZoneWidth(double low,
                    double high,
                    double atr)
{
   if(atr <= 0.0 || high <= low)
      return false;

   double width = high-low;

   double ratio = width/atr;

   if(ratio < InpZoneMinWidthATR)
      return false;

   if(ratio > InpZoneMaxWidthATR)
      return false;

   return true;
}

//--------------------------------------------------------------------

void AddZone(
   string method,
   int direction,
   int base_start,
   int base_end,
   int breakout_index,
   double zone_low,
   double zone_high,
   double atr,
   double base_range,
   double mean_body,
   double overlap,
   double departure_range,
   double departure_body,
   double close_location,
   double departure_atr
)
{
   if(!ValidZoneWidth(zone_low,
                      zone_high,
                      atr))
   {
      g_rejected_width++;
      return;
   }

   int size = ArraySize(g_zones);

   if(ArrayResize(g_zones, size+1, 8192) != size+1)
      return;

   SZone z;

   z.id = g_next_zone_id++;

   z.method = method;

   z.direction = direction;

   z.base_start = base_start;
   z.base_end = base_end;
   z.breakout_index = breakout_index;

   z.base_start_time = g_rates[base_start].time;
   z.base_end_time = g_rates[base_end].time;

   z.breakout_time = g_rates[breakout_index].time;

   int seconds = PeriodSeconds(InpTimeframe);

   if(seconds <= 0)
      seconds = 60;

   // A zone can only be traded / analysed after the breakout bar closed.
   z.available_time = z.breakout_time + seconds;

   z.zone_low = zone_low;
   z.zone_high = zone_high;

   z.atr_reference = atr;

   z.base_range = base_range;
   z.mean_body = mean_body;
   z.overlap_ratio = overlap;

   z.departure_range = departure_range;
   z.departure_body = departure_body;
   z.departure_close_location = close_location;
   z.departure_atr = departure_atr;

   z.base_bar_count = base_end-base_start+1;

   z.scan_bars = 0;
   z.touch_count = 0;

   z.first_touch_index = -1;
   z.first_touch_time = 0;
   z.bars_to_first_touch = -1;

   z.invalidated_before_touch = false;

   z.invalidated_index = -1;
   z.zone_invalidated_time = 0;
   z.zone_invalidated_bars = -1;

   z.zone_status = "NOT_SCANNED";

   g_zones[size] = z;

   g_detected_zones++;
}

//--------------------------------------------------------------------

// Zone rows are written after the event scan so that the summary
// columns (touch counts, invalidation order, zone status) are final.
void WriteZoneRow(SZone &z)
{
   if(g_file_zones == INVALID_HANDLE)
      return;

   double width = z.zone_high-z.zone_low;

   FileWrite(g_file_zones,
      "2.00",
      g_symbol,
      TimeframeString(InpTimeframe),
      z.method,
      z.id,
      z.direction,
      DirectionName(z.direction),
      TimeToString(z.base_start_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS),
      TimeToString(z.base_end_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS),
      TimeToString(z.breakout_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS),
      TimeToString(z.available_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS),
      z.base_bar_count,
      DoubleToString(z.zone_low, g_digits),
      DoubleToString(z.zone_high, g_digits),
      DoubleToString(width, g_digits),
      DoubleToString(z.atr_reference > 0.0 ? width/z.atr_reference : 0.0, 6),
      DoubleToString(z.atr_reference, g_digits),
      DoubleToString(z.base_range, g_digits),
      DoubleToString(z.atr_reference > 0.0 ? z.base_range/z.atr_reference : 0.0, 6),
      DoubleToString(z.mean_body, g_digits),
      DoubleToString(z.atr_reference > 0.0 ? z.mean_body/z.atr_reference : 0.0, 6),
      DoubleToString(z.overlap_ratio, 6),
      DoubleToString(z.departure_range, g_digits),
      DoubleToString(z.departure_body, g_digits),
      DoubleToString(z.departure_close_location, 6),
      DoubleToString(z.departure_atr, 6),
      z.scan_bars,
      z.touch_count,
      (z.first_touch_index >= 0 ?
         TimeToString(z.first_touch_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS) : ""),
      z.bars_to_first_touch,
      (z.invalidated_before_touch ? 1 : 0),
      (z.invalidated_index >= 0 ?
         TimeToString(z.zone_invalidated_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS) : ""),
      z.zone_invalidated_bars,
      z.zone_status
   );

   g_exported_zones++;

   if(g_exported_zones % InpFlushEveryRows == 0)
      FileFlush(g_file_zones);
}

//====================================================================
// METHOD A
// TWO BAR BASE + DEPARTURE
//====================================================================

void DetectMethodA(int i)
{
   if(!InpEnableMethodA)
      return;

   if(InpMethod != METHOD_A &&
      InpMethod != METHOD_ALL)
      return;

   if(i < 3)
      return;

   int start = i-2;
   int end = i-1;

   double atr = ATRBefore(start);

   if(atr <= 0.0)
      return;

   double base_high = MathMax(g_rates[start].high,
                              g_rates[end].high);

   double base_low = MathMin(g_rates[start].low,
                             g_rates[end].low);

   double base_range = base_high-base_low;

   double mean_body = (
      CandleBody(start)+
      CandleBody(end)
   )/2.0;

   if(base_range > atr*InpA_MaxBaseRangeATR)
      return;

   if(mean_body > atr*InpA_MaxMeanBodyATR)
      return;

   double departure_range = CandleRange(i);

   double departure_body = CandleBody(i);

   if(departure_range < atr*InpA_MinDepartureATR)
      return;

   if(departure_range <= 0.0)
      return;

   double close_location =
      (g_rates[i].close-g_rates[i].low)/
      departure_range;

   double upper_break = g_rates[i].close-base_high;

   double lower_break = base_low-g_rates[i].close;

   double overlap = OverlapRatio(start, end);

   if(upper_break >= atr*InpA_MinCloseBeyondATR)
   {
      AddZone(
         "A",
         1,
         start,
         end,
         i,
         base_low,
         base_high,
         atr,
         base_range,
         mean_body,
         overlap,
         departure_range,
         departure_body,
         close_location,
         departure_range/atr
      );
   }

   if(lower_break >= atr*InpA_MinCloseBeyondATR)
   {
      AddZone(
         "A",
         -1,
         start,
         end,
         i,
         base_low,
         base_high,
         atr,
         base_range,
         mean_body,
         overlap,
         departure_range,
         departure_body,
         1.0-close_location,
         departure_range/atr
      );
   }
}

//====================================================================
// METHOD B
// COMPRESSION BASE + DEPARTURE
//====================================================================

void DetectMethodB(int i)
{
   if(!InpEnableMethodB)
      return;

   if(InpMethod != METHOD_B &&
      InpMethod != METHOD_ALL)
      return;

   int minimum = MathMax(2, InpB_MinBaseBars);
   int maximum = MathMin(5, InpB_MaxBaseBars);

   // Walk from the widest base to the narrowest so that
   // InpB_OneZonePerBar keeps the most compressed structure and
   // avoids the nested duplicate zones of v01-01.
   for(int n = maximum; n >= minimum; n--)
   {
      int start = i-n;
      int end = i-1;

      if(start < 1)
         continue;

      double atr = ATRBefore(start);

      if(atr <= 0.0)
         continue;

      double base_high = -DBL_MAX;
      double base_low = DBL_MAX;

      double body_sum = 0.0;

      for(int k = start; k <= end; k++)
      {
         base_high = MathMax(base_high,
                             g_rates[k].high);

         base_low = MathMin(base_low,
                            g_rates[k].low);

         body_sum += CandleBody(k);
      }

      double base_range = base_high-base_low;

      double mean_body = body_sum/n;

      if(base_range > atr*InpB_MaxBaseRangeATR)
         continue;

      if(mean_body > atr*InpB_MaxMeanBodyATR)
         continue;

      double overlap = OverlapRatio(start, end);

      if(overlap < InpB_MinOverlapRatio)
         continue;

      double departure_range = CandleRange(i);

      double departure_body = CandleBody(i);

      if(departure_range < atr*InpB_MinDepartureATR)
         continue;

      if(departure_range <= 0.0)
         continue;

      double body_ratio = departure_body/departure_range;

      if(body_ratio < InpB_MinDepartureBodyRatio)
         continue;

      double close_location =
         (g_rates[i].close-g_rates[i].low)/
         departure_range;

      double upper_break = g_rates[i].close-base_high;

      double lower_break = base_low-g_rates[i].close;

      bool added = false;

      if(upper_break >= atr*InpB_MinCloseBeyondATR)
      {
         AddZone(
            "B",
            1,
            start,
            end,
            i,
            base_low,
            base_high,
            atr,
            base_range,
            mean_body,
            overlap,
            departure_range,
            departure_body,
            close_location,
            departure_range/atr
         );

         added = true;
      }

      if(lower_break >= atr*InpB_MinCloseBeyondATR)
      {
         AddZone(
            "B",
            -1,
            start,
            end,
            i,
            base_low,
            base_high,
            atr,
            base_range,
            mean_body,
            overlap,
            departure_range,
            departure_body,
            1.0-close_location,
            departure_range/atr
         );

         added = true;
      }

      if(added && InpB_OneZonePerBar)
         break;
   }
}

//====================================================================
// METHOD C
// ROLLING STRUCTURAL BREAKOUT
//====================================================================
// The zone is the band of width InpC_ZoneWidthATR placed directly
// below the broken range high (demand) or directly above the broken
// range low (supply). It is therefore the retest band of the broken
// structure level, NOT the base range of Method A/B.
//====================================================================

void DetectMethodC(int i)
{
   if(!InpEnableMethodC)
      return;

   if(InpMethod != METHOD_C &&
      InpMethod != METHOD_ALL)
      return;

   int lookback = MathMax(2,
                         InpC_RollingLookback);

   int start = i-lookback;

   int end = i-1;

   if(start < 1)
      return;

   double atr = ATRBefore(start);

   if(atr <= 0.0)
      return;

   double previous_high = -DBL_MAX;
   double previous_low = DBL_MAX;

   for(int k = start; k <= end; k++)
   {
      previous_high = MathMax(previous_high,
                              g_rates[k].high);

      previous_low = MathMin(previous_low,
                             g_rates[k].low);
   }

   double breakout_up =
      g_rates[i].close-previous_high;

   double breakout_down =
      previous_low-g_rates[i].close;

   double required = atr*InpC_MinBreakoutATR;

   double width = atr*InpC_ZoneWidthATR;

   double departure_range = CandleRange(i);

   double departure_body = CandleBody(i);

   if(departure_range <= 0.0)
      return;

   double close_location =
      (g_rates[i].close-g_rates[i].low)/
      departure_range;

   if(breakout_up >= required)
   {
      AddZone(
         "C",
         1,
         start,
         end,
         i,
         previous_high-width,
         previous_high,
         atr,
         previous_high-previous_low,
         0.0,
         0.0,
         departure_range,
         departure_body,
         close_location,
         departure_range/atr
      );
   }

   if(breakout_down >= required)
   {
      AddZone(
         "C",
         -1,
         start,
         end,
         i,
         previous_low,
         previous_low+width,
         atr,
         previous_high-previous_low,
         0.0,
         0.0,
         departure_range,
         departure_body,
         1.0-close_location,
         departure_range/atr
      );
   }
}

//====================================================================
// EVENT INVALIDATION
//====================================================================

bool IsInvalidated(SZone &z,
                   int index)
{
   double buffer =
      z.atr_reference*InpInvalidationBufferATR;

   if(z.direction == 1)
   {
      if(InpInvalidationPolicy == INVALIDATE_BY_WICK)
         return (g_rates[index].low <
                 z.zone_low-buffer);

      return (g_rates[index].close <
              z.zone_low-buffer);
   }

   if(InpInvalidationPolicy == INVALIDATE_BY_WICK)
      return (g_rates[index].high >
              z.zone_high+buffer);

   return (g_rates[index].close >
           z.zone_high+buffer);
}

//====================================================================
// EVENT TOUCH
//====================================================================
// Touch definition used for every method:
//   bar range [low, high] intersects [zone_low - tol, zone_high + tol]
//   with tol = atr_reference * InpTouchToleranceATR.
// This is a range-intersection ("wick") definition, not a full body
// entry and not a close-based definition. The penetration_ratio
// column records how deeply the bar actually entered the zone, so a
// tolerance-only graze can be filtered out afterwards.
//====================================================================

bool IsTouch(SZone &z,
             int index)
{
   double tolerance =
      z.atr_reference*InpTouchToleranceATR;

   double low = z.zone_low-tolerance;
   double high = z.zone_high+tolerance;

   return (
      g_rates[index].high >= low &&
      g_rates[index].low <= high
   );
}

//--------------------------------------------------------------------

double PenetrationRatio(SZone &z,
                        int index)
{
   double width = z.zone_high-z.zone_low;

   if(width <= 0.0)
      return 0.0;

   double low = MathMax(g_rates[index].low,
                        z.zone_low);

   double high = MathMin(g_rates[index].high,
                         z.zone_high);

   double overlap = high-low;

   if(overlap <= 0.0)
      return 0.0;

   return MathMin(1.0, overlap/width);
}

//====================================================================
// EVENT MEASUREMENT
//====================================================================
// Horizon definition (v01-02):
//   start   = touch_index + InpHorizonOffsetBars
//   window  = [start, start + InpMaxForwardBars - 1]  exact N bars
//   measured = number of window bars available in the data
// The measurement never breaks early on invalidation, so MFE/MAE are
// not truncated (removes the v01-01 survivorship bias). Ordering
// between the first success bar and the first invalidation bar is
// preserved in the status.
//====================================================================

void MeasureEvent(SZone &z,
                  int touch_index,
                  int touch_number,
                  int episode_bars)
{
   SEvent e;

   e.event_id = g_next_event_id++;
   e.zone_id = z.id;

   e.touch_number = touch_number;

   e.touch_time = g_rates[touch_index].time;

   e.bars_after_available =
      touch_index-z.breakout_index;

   e.reference_price =
      (z.zone_low+z.zone_high)/2.0;

   e.mfe = 0.0
;
   e.mae = 0.0;

   e.mfe_atr = 0.0;
   e.mae_atr = 0.0;

   e.bars_to_mfe = -1;
   e.bars_to_mae = -1;

   e.bars_to_success = -1;
   e.bars_to_invalidation = -1;

   e.success = false;
   e.invalidated = false;
   e.ambiguous = false;

   e.horizon_requested = MathMax(1, InpMaxForwardBars);
   e.horizon_measured = 0;
   e.censored = false;

   e.penetration_ratio = PenetrationRatio(z, touch_index);
   e.episode_bars = episode_bars;
   e.touch_bar_invalidated = IsInvalidated(z, touch_index);

   int offset = MathMax(0, InpHorizonOffsetBars);

   int start = touch_index+offset;

   int last_bar = ArraySize(g_rates)-1;

   int last = start+e.horizon_requested-1;

   if(last > last_bar)
      last = last_bar;

   if(start <= last)
      e.horizon_measured = last-start+1;

   e.censored = (e.horizon_measured < e.horizon_requested);

   int first_success_bar = -1;
   int first_invalid_bar = -1;

   for(int j = start; j <= last; j++)
   {
      double favorable = 0.0;
      double adverse = 0.0;

      if(z.direction == 1)
      {
         favorable =
            g_rates[j].high-e.reference_price;

         adverse =
            e.reference_price-g_rates[j].low;
      }
      else
      {
         favorable =
            e.reference_price-g_rates[j].low;

         adverse =
            g_rates[j].high-e.reference_price;
      }

      if(favorable > e.mfe)
      {
         e.mfe = favorable;
         e.bars_to_mfe = j-touch_index;
      }

      if(adverse > e.mae)
      {
         e.mae = adverse;
         e.bars_to_mae = j-touch_index;
      }

      bool current_success =
         favorable >=
         z.atr_reference*InpSuccessThresholdATR;

      bool current_invalid =
         IsInvalidated(z, j);

      if(current_success &&
         first_success_bar < 0)
         first_success_bar = j;

      if(current_invalid &&
         first_invalid_bar < 0)
         first_invalid_bar = j;
   }

   if(first_success_bar >= 0)
   {
      e.success = true;
      e.bars_to_success =
         first_success_bar-touch_index;
   }

   if(first_invalid_bar >= 0)
   {
      e.invalidated = true;
      e.bars_to_invalidation =
         first_invalid_bar-touch_index;
   }

   e.mfe_atr =
      z.atr_reference > 0.0 ?
      e.mfe/z.atr_reference : 0.0;

   e.mae_atr =
      z.atr_reference > 0.0 ?
      e.mae/z.atr_reference : 0.0;

   if(e.horizon_measured <= 0)
   {
      e.status = "NO_HORIZON_DATA";
   }
   else if(e.success && e.invalidated)
   {
      if(e.bars_to_success == e.bars_to_invalidation)
      {
         e.ambiguous = true;
         e.status = "AMBIGUOUS";
      }
      else if(e.bars_to_success < e.bars_to_invalidation)
         e.status = "SUCCESS_BEFORE_INVALIDATION";
      else
         e.status = "INVALIDATION_BEFORE_SUCCESS";
   }
   else if(e.success)
   {
      e.status = "SUCCESS";
   }
   else if(e.invalidated)
   {
      e.status = "INVALIDATED";
   }
   else if(!e.censored)
   {
      e.status = "NO_EVENT_HORIZON_COMPLETE";
   }
   else
   {
      e.status = "RIGHT_CENSORED";
   }

   FileWrite(g_file_events,
      "2.00",
      g_symbol,
      TimeframeString(InpTimeframe),
      z.method,
      e.zone_id,
      e.event_id,
      z.direction,
      DirectionName(z.direction),
      e.touch_number,
      TimeToString(e.touch_time, TIME_DATE|TIME_MINUTES|TIME_SECONDS),
      e.bars_after_available,
      DoubleToString(e.reference_price, g_digits),
      DoubleToString(z.zone_low, g_digits),
      DoubleToString(z.zone_high, g_digits),
      DoubleToString(z.atr_reference, g_digits),
      offset,
      e.horizon_requested,
      e.horizon_measured,
      (e.censored ? 1 : 0),
      DoubleToString(e.penetration_ratio, 6),
      e.episode_bars,
      (e.touch_bar_invalidated ? 1 : 0),
      DoubleToString(e.mfe, g_digits),
      DoubleToString(e.mae, g_digits),
      DoubleToString(e.mfe_atr, 6),
      DoubleToString(e.mae_atr, 6),
      e.bars_to_mfe,
      e.bars_to_mae,
      e.bars_to_success,
      e.bars_to_invalidation,
      (e.success ? 1 : 0),
      (e.invalidated ? 1 : 0),
      (e.ambiguous ? 1 : 0),
      e.status
   );

   g_exported_events++;

   if(g_exported_events % InpFlushEveryRows == 0)
      FileFlush(g_file_events);
}

//====================================================================
// ZONE EVENT SCANNING
//====================================================================
// Touch episodes are detected first (bar level, one episode = one
// contiguous run of touching bars, so staying inside the zone for
// many bars is ONE touch, not many). Each episode is measured once.
// Zone invalidation is tracked independently of the episodes so that
// "invalidated before the first touch" and "invalidated after a
// touch" are distinguishable.
//====================================================================

void ScanZoneEvents(SZone &z)
{
   int total = ArraySize(g_rates);

   int first = z.breakout_index+1;

   if(first >= total)
   {
      z.zone_status = "NO_TOUCH_DATA_END";
      z.scan_bars = 0;
      return;
   }

   int last_allowed = total-1;

   bool expired_by_lifetime = false;

   if(InpMaxZoneLifeBars > 0)
   {
      long cap = (long)z.breakout_index+(long)InpMaxZoneLifeBars;

      if(cap < (long)last_allowed)
      {
         last_allowed = (int)cap;
         expired_by_lifetime = true;
      }
   }

   if(last_allowed < first)
   {
      z.zone_status = "NO_TOUCH_LIFETIME_EXPIRED";
      z.scan_bars = 0;
      return;
   }

   z.scan_bars = last_allowed-first+1;

   int ep_start[];
   int ep_end[];

   ArrayResize(ep_start, 0);
   ArrayResize(ep_end, 0);

   bool was_inside = false;
   int cur_start = -1;

   int inval_index = -1;

   for(int j = first; j <= last_allowed; j++)
   {
      bool inside = IsTouch(z, j);

      bool retired =
         (InpStopAtInvalidation && inval_index >= 0);

      if(inside && !was_inside)
      {
         if(retired)
            cur_start = -1;
         else
            cur_start = j;
      }

      if(!inside && was_inside)
      {
         if(cur_start >= 0)
         {
            int n = ArraySize(ep_start);

            if(ArrayResize(ep_start, n+1) == n+1 &&
               ArrayResize(ep_end, n+1) == n+1)
            {
               ep_start[n] = cur_start;
               ep_end[n] = j-1;
            }
         }

         cur_start = -1;
      }

      if(inval_index < 0 && IsInvalidated(z, j))
      {
         inval_index = j;

         z.invalidated_index = j;
         z.zone_invalidated_time = g_rates[j].time;
         z.zone_invalidated_bars = j-z.breakout_index;
      }

      was_inside = inside;

      if(InpStopAtInvalidation &&
         inval_index >= 0 &&
         !inside)
         break;
   }

   if(cur_start >= 0)
   {
      int n = ArraySize(ep_start);

      if(ArrayResize(ep_start, n+1) == n+1 &&
         ArrayResize(ep_end, n+1) == n+1)
      {
         ep_start[n] = cur_start;
         ep_end[n] = last_allowed;
      }

      cur_start = -1;
   }

   int episodes = ArraySize(ep_start);

   z.invalidated_before_touch =
      (inval_index >= 0 &&
       (episodes == 0 || inval_index < ep_start[0]));

   int recorded = 0;

   for(int k = 0; k < episodes; k++)
   {
      if(k == 0)
      {
         z.first_touch_index = ep_start[0];
         z.first_touch_time = g_rates[ep_start[0]].time;
         z.bars_to_first_touch =
            ep_start[0]-z.breakout_index;
      }

      MeasureEvent(z,
                   ep_start[k],
                   k+1,
                   ep_end[k]-ep_start[k]+1);

      recorded++;

      if(!InpRecordRepeatedTouches)
         break;
   }

   z.touch_count = recorded;

   if(episodes == 0)
   {
      if(z.invalidated_before_touch)
         z.zone_status = "NO_TOUCH_INVALIDATED";
      else if(expired_by_lifetime)
         z.zone_status = "NO_TOUCH_LIFETIME_EXPIRED";
      else
         z.zone_status = "NO_TOUCH_DATA_END";
   }
   else
   {
      z.zone_status = "TOUCHED";
   }
}

//====================================================================
// RAW BAR EXPORT
//====================================================================

void ExportRawBars()
{
   if(!InpExportRawBars)
      return;

   for(int i = 0; i < ArraySize(g_rates); i++)
   {
      if(g_rates[i].time < InpStartDate ||
         g_rates[i].time > InpEndDate)
         continue;

      FileWrite(g_file_bars,
         "2.00",
         g_symbol,
         TimeframeString(InpTimeframe),
         TimeToString(g_rates[i].time,
                      TIME_DATE|TIME_MINUTES|TIME_SECONDS),
         DoubleToString(g_rates[i].open, g_digits),
         DoubleToString(g_rates[i].high, g_digits),
         DoubleToString(g_rates[i].low, g_digits),
         DoubleToString(g_rates[i].close, g_digits),
         g_rates[i].tick_volume,
         g_rates[i].spread,
         g_rates[i].real_volume
      );

      g_exported_bars++;

      if(g_exported_bars % InpFlushEveryRows == 0)
         FileFlush(g_file_bars);
   }
}

//====================================================================
// MAIN DETECTION
//====================================================================

void DetectAllZones()
{
   int total = ArraySize(g_rates);

   for(int i = 1; i < total; i++)
   {
      if(g_rates[i].time < InpStartDate)
         continue;

      if(g_rates[i].time > InpEndDate)
         break;

      DetectMethodA(i);
      DetectMethodB(i);
      DetectMethodC(i);

      g_bars_scanned++;

      if(i % 100000 == 0)
      {
         Print("Detection progress: ",
               i,
               " / ",
               total);
      }
   }
}

//====================================================================
// EVENT PROCESSING
//====================================================================

void ProcessAllEvents()
{
   int total = ArraySize(g_zones);

   for(int i = 0; i < total; i++)
   {
      ScanZoneEvents(g_zones[i]);

      if(i % 5000 == 0)
      {
         Print("Event progress: ",
               i,
               " / ",
               total);
      }
   }
}

//====================================================================
// HISTORY LOADING
//====================================================================

bool LoadHistoricalData()
{
   datetime from_time = InpStartDate;
   datetime to_time = InpEndDate;

   int seconds = PeriodSeconds(InpTimeframe);

   if(seconds <= 0)
      seconds = 60;

   long warmup_seconds =
      (long)InpExtraWarmupBars*seconds;

   from_time =
      (datetime)((long)from_time-warmup_seconds);

   ArrayFree(g_rates);

   ResetLastError();

   int copied = CopyRates(
      g_symbol,
      InpTimeframe,
      from_time,
      to_time,
      g_rates
   );

   if(copied <= 0)
   {
      Print("CopyRates failed. Error: ",
            GetLastError());

      return false;
   }

   ArraySetAsSeries(g_rates, false);

   if(copied > InpMaxBars)
   {
      Print("History exceeds InpMaxBars. Loaded: ",
            copied,
            " Maximum: ",
            InpMaxBars);

      return false;
   }

   // Chronological order verification (index 0 must be the oldest bar).
   for(int i = 1; i < copied; i++)
   {
      if(g_rates[i].time <= g_rates[i-1].time)
      {
         Print("History is not strictly chronological at index ",
               i);

         return false;
      }
   }

   Print("Historical bars loaded: ", copied);

   Print("First bar: ",
         TimeToString(g_rates[0].time,
                      TIME_DATE|TIME_MINUTES));

   Print("Last bar: ",
         TimeToString(g_rates[copied-1].time,
                      TIME_DATE|TIME_MINUTES));

   // The first bar index that can produce a valid ATR is
   // InpATRPeriod; detection therefore starts at
   // max(InpATRPeriod, first index inside InpStartDate).
   g_first_detectable_index = MathMax(2, InpATRPeriod);

   if(g_rates[0].time > (datetime)((long)InpStartDate -
      (long)InpATRPeriod*seconds))
   {
      Print("WARNING: warm-up history is shorter than the ATR period. ",
            "Zones near the start of the range may be missing.");
   }

   return true;
}

//====================================================================
// ENVIRONMENT FINGERPRINT
//====================================================================

void ReadEnvironment()
{
   g_terminal_name = TerminalInfoString(TERMINAL_NAME);
   g_terminal_company = TerminalInfoString(TERMINAL_COMPANY);
   g_terminal_build = IntegerToString(TerminalInfoInteger(TERMINAL_BUILD));

   g_account_server = AccountInfoString(ACCOUNT_SERVER);
   g_account_company = AccountInfoString(ACCOUNT_COMPANY);
   g_account_login = AccountInfoInteger(ACCOUNT_LOGIN);

   g_symbol_description = SymbolInfoString(g_symbol, SYMBOL_DESCRIPTION);

   g_contract_size = SymbolInfoDouble(g_symbol, SYMBOL_TRADE_CONTRACT_SIZE);
   g_tick_size = SymbolInfoDouble(g_symbol, SYMBOL_TRADE_TICK_SIZE);
   g_tick_value = SymbolInfoDouble(g_symbol, SYMBOL_TRADE_TICK_VALUE);
   g_spread_points = (double)SymbolInfoInteger(g_symbol, SYMBOL_SPREAD);

   g_currency_base = SymbolInfoString(g_symbol, SYMBOL_CURRENCY_BASE);
   g_currency_profit = SymbolInfoString(g_symbol, SYMBOL_CURRENCY_PROFIT);

   Print("Terminal: ", g_terminal_name,
         " build ", g_terminal_build);
   Print("Server: ", g_account_server,
         " company ", g_account_company);
   Print("Symbol: ", g_symbol,
         " digits ", g_digits,
         " point ", DoubleToString(g_point, 8));
}

//--------------------------------------------------------------------

void WriteMetadata(int loaded_bars)
{
   bool ok = (g_file_meta != INVALID_HANDLE);

   if(!ok)
      return;

   MetaWrite("schema_version", "2.00");
   MetaWrite("ea_version", "1.02");
   MetaWrite("ea_file", "21-20261231-14051010-EA-I+-GPT-Dataset-v01-02");

   MetaWrite("terminal_name", g_terminal_name);
   MetaWrite("terminal_company", g_terminal_company);
   MetaWrite("terminal_build", g_terminal_build);
   MetaWrite("account_server", g_account_server);
   MetaWrite("account_company", g_account_company);
   MetaWriteInt("account_login", g_account_login);

   MetaWrite("symbol", g_symbol);
   MetaWrite("symbol_description", g_symbol_description);
   MetaWrite("currency_base", g_currency_base);
   MetaWrite("currency_profit", g_currency_profit);
   MetaWriteInt("digits", g_digits);
   MetaWriteDouble("point", g_point, 8);
   MetaWriteDouble("contract_size", g_contract_size, 2);
   MetaWriteDouble("tick_size", g_tick_size, 8);
   MetaWriteDouble("tick_value", g_tick_value, 8);
   MetaWriteDouble("spread_points_at_run", g_spread_points, 1);

   MetaWrite("timeframe", TimeframeString(InpTimeframe));
   MetaWriteInt("period_seconds", PeriodSeconds(InpTimeframe));
   MetaWrite("requested_start", TimeToString(InpStartDate, TIME_DATE|TIME_MINUTES));
   MetaWrite("requested_end", TimeToString(InpEndDate, TIME_DATE|TIME_MINUTES));

   MetaWrite("server_time_now", TimeToString(TimeCurrent(), TIME_DATE|TIME_SECONDS));
   MetaWrite("local_time_now", TimeToString(TimeLocal(), TIME_DATE|TIME_SECONDS));

   MetaWriteInt("loaded_bars", loaded_bars);

   if(loaded_bars > 0)
   {
      MetaWrite("first_bar_time", TimeToString(g_rates[0].time, TIME_DATE|TIME_MINUTES));
      MetaWrite("last_bar_time", TimeToString(g_rates[loaded_bars-1].time, TIME_DATE|TIME_MINUTES));
   }

   MetaWriteInt("extra_warmup_bars", InpExtraWarmupBars);
   MetaWriteInt("max_bars", InpMaxBars);
   MetaWriteInt("atr_period", InpATRPeriod);
   MetaWriteInt("first_detectable_index", g_first_detectable_index);

   MetaWrite("method_mode", MethodTag());
   MetaWriteInt("enable_method_a", InpEnableMethodA ? 1 : 0);
   MetaWriteInt("enable_method_b", InpEnableMethodB ? 1 : 0);
   MetaWriteInt("enable_method_c", InpEnableMethodC ? 1 : 0);

   MetaWriteDouble("zone_min_width_atr", InpZoneMinWidthATR, 6);
   MetaWriteDouble("zone_max_width_atr", InpZoneMaxWidthATR, 6);
   MetaWriteDouble("touch_tolerance_atr", InpTouchToleranceATR, 6);
   MetaWrite("invalidation_policy",
             (InpInvalidationPolicy == INVALIDATE_BY_WICK ? "WICK" : "CLOSE"));
   MetaWriteDouble("invalidation_buffer_atr", InpInvalidationBufferATR, 6);

   MetaWriteDouble("A_max_base_range_atr", InpA_MaxBaseRangeATR, 6);
   MetaWriteDouble("A_max_mean_body_atr", InpA_MaxMeanBodyATR, 6);
   MetaWriteDouble("A_min_departure_atr", InpA_MinDepartureATR, 6);
   MetaWriteDouble("A_min_close_beyond_atr", InpA_MinCloseBeyondATR, 6);

   MetaWriteInt("B_min_base_bars", InpB_MinBaseBars);
   MetaWriteInt("B_max_base_bars", InpB_MaxBaseBars);
   MetaWriteDouble("B_max_base_range_atr", InpB_MaxBaseRangeATR, 6);
   MetaWriteDouble("B_max_mean_body_atr", InpB_MaxMeanBodyATR, 6);
   MetaWriteDouble("B_min_overlap_ratio", InpB_MinOverlapRatio, 6);
   MetaWriteDouble("B_min_departure_atr", InpB_MinDepartureATR, 6);
   MetaWriteDouble("B_min_close_beyond_atr", InpB_MinCloseBeyondATR, 6);
   MetaWriteDouble("B_min_departure_body_ratio", InpB_MinDepartureBodyRatio, 6);
   MetaWriteInt("B_one_zone_per_bar", InpB_OneZonePerBar ? 1 : 0);

   MetaWriteInt("C_rolling_lookback", InpC_RollingLookback);
   MetaWriteDouble("C_min_breakout_atr", InpC_MinBreakoutATR, 6);
   MetaWriteDouble("C_zone_width_atr", InpC_ZoneWidthATR, 6);

   MetaWriteInt("max_forward_bars", InpMaxForwardBars);
   MetaWriteInt("horizon_offset_bars", InpHorizonOffsetBars);
   MetaWriteDouble("success_threshold_atr", InpSuccessThresholdATR, 6);
   MetaWriteInt("record_repeated_touches", InpRecordRepeatedTouches ? 1 : 0);
   MetaWriteInt("stop_at_invalidation", InpStopAtInvalidation ? 1 : 0);
   MetaWriteInt("max_zone_life_bars", InpMaxZoneLifeBars);

   MetaWriteInt("bars_scanned", g_bars_scanned);
   MetaWriteInt("zones_detected", g_detected_zones);
   MetaWriteInt("zones_rejected_by_width", g_rejected_width);
   MetaWriteInt("zones_written", g_exported_zones);
   MetaWriteInt("events_written", g_exported_events);
   MetaWriteInt("bars_written", g_exported_bars);

   MetaWrite("zones_file", g_filename_zones);
   MetaWrite("events_file", g_filename_events);
   MetaWrite("bars_file", (InpExportRawBars ? g_filename_bars : ""));
   MetaWrite("meta_file", g_filename_meta);
}

//====================================================================
// INPUT VALIDATION
//====================================================================

bool ValidateInputs()
{
   if(InpStartDate <= 0 ||
      InpEndDate <= InpStartDate)
   {
      Print("Invalid date range.");
      return false;
   }

   if(InpATRPeriod < 2)
   {
      Print("ATR period must be at least 2.");
      return false;
   }

   if(InpMaxForwardBars < 1)
   {
      Print("Max forward bars must be positive.");
      return false;
   }

   if(InpHorizonOffsetBars < 0 || InpHorizonOffsetBars > 50)
   {
      Print("Horizon offset must be between 0 and 50.");
      return false;
   }

   if(InpMaxBars < 1000)
   {
      Print("Max bars is too small.");
      return false;
   }

   if(InpB_MinBaseBars < 2 ||
      InpB_MaxBaseBars < InpB_MinBaseBars ||
      InpB_MaxBaseBars > 5)
   {
      Print("Method B base bars must be between 2 and 5.");
      return false;
   }

   if(InpC_RollingLookback < 2)
   {
      Print("Method C lookback must be at least 2.");
      return false;
   }

   if(InpFlushEveryRows < 1)
   {
      Print("Flush interval must be positive.");
      return false;
   }

   if(InpZoneMinWidthATR < 0.0 ||
      InpZoneMaxWidthATR <= InpZoneMinWidthATR)
   {
      Print("Invalid zone width settings.");
      return false;
   }

   if(InpSuccessThresholdATR <= 0.0)
   {
      Print("Success threshold must be positive.");
      return false;
   }

   if(InpMaxZoneLifeBars < 0)
   {
      Print("Zone life must be zero (unlimited) or positive.");
      return false;
   }

   if(InpMethod == METHOD_A && !InpEnableMethodA)
   {
      Print("Method A requested but InpEnableMethodA is false.");
      return false;
   }

   if(InpMethod == METHOD_B && !InpEnableMethodB)
   {
      Print("Method B requested but InpEnableMethodB is false.");
      return false;
   }

   if(InpMethod == METHOD_C && !InpEnableMethodC)
   {
      Print("Method C requested but InpEnableMethodC is false.");
      return false;
   }

   return true;
}

//====================================================================
// MAIN EXECUTION
//====================================================================

void RunDatasetGenerator()
{
   Print("==========================================");
   Print("SUPPLY AND DEMAND DATASET GENERATOR");
   Print("Version 1.02");
   Print("==========================================");

   if(!ValidateInputs())
      return;

   if(!LoadHistoricalData())
      return;

   if(!OpenOutputFiles())
   {
      CloseOutputFiles();
      return;
   }

   int loaded = ArraySize(g_rates);

   Print("Starting zone detection...");

   DetectAllZones();

   Print("Detected zones: ", g_detected_zones,
         " (rejected by width: ", g_rejected_width, ")");

   Print("Starting event measurement...");

   ProcessAllEvents();

   Print("Writing zone rows...");

   for(int i = 0; i < ArraySize(g_zones); i++)
      WriteZoneRow(g_zones[i]);

   Print("Exporting raw bars...");

   ExportRawBars();

   FileFlush(g_file_zones);
   FileFlush(g_file_events);

   if(g_file_bars != INVALID_HANDLE)
      FileFlush(g_file_bars);

   WriteMetadata(loaded);

   Print("==========================================");
   Print("DATASET GENERATION COMPLETED");
   Print("Zones: ", g_exported_zones);
   Print("Events: ", g_exported_events);
   Print("Raw bars: ", g_exported_bars);
   Print("==========================================");

   Print("Zones file: ", g_filename_zones);
   Print("Events file: ", g_filename_events);
   Print("Meta file: ", g_filename_meta);

   if(InpExportRawBars)
      Print("Bars file: ", g_filename_bars);

   CloseOutputFiles();
}

//====================================================================
// MT5 EVENTS
//====================================================================

int OnInit()
{
   g_symbol = InpSymbol;

   if(g_symbol == "")
      g_symbol = _Symbol;

   if(!SymbolSelect(g_symbol, true))
   {
      Print("Cannot select symbol: ", g_symbol);
      return INIT_FAILED;
   }

   g_digits = (int)SymbolInfoInteger(
      g_symbol,
      SYMBOL_DIGITS
   );

   g_point = SymbolInfoDouble(
      g_symbol,
      SYMBOL_POINT
   );

   ArrayResize(g_zones, 0);

   g_next_zone_id = 1;
   g_next_event_id = 1;

   g_exported_zones = 0;
   g_exported_events = 0;
   g_exported_bars = 0;

   g_rejected_width = 0;
   g_detected_zones = 0;
   g_bars_scanned = 0;

   ReadEnvironment();

   RunDatasetGenerator();

   return INIT_SUCCEEDED;
}

//--------------------------------------------------------------------

void OnDeinit(const int reason)
{
   CloseOutputFiles();

   Print("Dataset generator stopped. Reason: ",
         reason);
}

//--------------------------------------------------------------------

void OnTick()
{
   // No trading and no tick processing.
}

//+------------------------------------------------------------------+
