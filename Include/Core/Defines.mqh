//+------------------------------------------------------------------+
//|                                                   Defines.mqh    |
//|          Ultimate Multi-Strategy Trading Engine - Core Defines   |
//+------------------------------------------------------------------+
#property copyright "Ultimate Multi-Strategy EA"
#property version   "1.00"
#property strict

#ifndef ULTIMATE_DEFINES_MQH
#define ULTIMATE_DEFINES_MQH

//--- Version
#define EA_NAME              "UltimateMultiStrategyEA"
#define EA_VERSION           "1.00"
#define EA_MAGIC_DEFAULT     20251202

//--- Safety
#define MAX_RISK_PER_TRADE_HARD_CAP   0.50   // Absolute hard ceiling %
#define DEFAULT_RISK_PER_TRADE        0.25
#define MAX_SPREAD_POINTS_DEFAULT     50
#define MAX_SLIPPAGE_POINTS_DEFAULT   30

//--- Limits
#define MAX_STRATEGIES                64
#define MAX_OPEN_POSITIONS_DEFAULT    5
#define MAX_LOG_LINE_LENGTH           2048
#define INDICATOR_BUFFER_SIZE         512

//--- Enums
enum ENUM_MARKET_REGIME
{
   REGIME_UNKNOWN = 0,
   REGIME_STRONG_BULL,
   REGIME_STRONG_BEAR,
   REGIME_WEAK_TREND_BULL,
   REGIME_WEAK_TREND_BEAR,
   REGIME_SIDEWAYS,
   REGIME_HIGH_VOLATILITY,
   REGIME_LOW_VOLATILITY,
   REGIME_VOL_EXPANSION,
   REGIME_VOL_CONTRACTION,
   REGIME_UNSTABLE,
   REGIME_NEWS_SENSITIVE
};

enum ENUM_SIGNAL_DIRECTION
{
   SIGNAL_HOLD = 0,
   SIGNAL_BUY  = 1,
   SIGNAL_SELL = -1
};

enum ENUM_OPERATING_MODE
{
   MODE_SINGLE_STRATEGY = 0,
   MODE_WEIGHTED_CONSENSUS,
   MODE_REGIME_BASED,
   MODE_STRICT_CONFIRMATION,
   MODE_CONSERVATIVE
};

enum ENUM_ENTRY_TYPE
{
   ENTRY_MARKET = 0,
   ENTRY_PENDING_STOP,
   ENTRY_PENDING_LIMIT,
   ENTRY_BREAKOUT,
   ENTRY_PULLBACK,
   ENTRY_RETEST
};

enum ENUM_EXIT_REASON
{
   EXIT_NONE = 0,
   EXIT_TP,
   EXIT_SL,
   EXIT_TRAILING,
   EXIT_BREAKEVEN,
   EXIT_PARTIAL,
   EXIT_TIME,
   EXIT_OPPOSITE_SIGNAL,
   EXIT_REGIME_CHANGE,
   EXIT_MOMENTUM_WEAK,
   EXIT_VOLATILITY,
   EXIT_STAGNANT,
   EXIT_EMERGENCY,
   EXIT_MANUAL,
   EXIT_RISK_LIMIT
};

enum ENUM_STRATEGY_FAMILY
{
   FAMILY_TREND = 0,
   FAMILY_MEAN_REVERSION,
   FAMILY_BREAKOUT,
   FAMILY_PRICE_ACTION,
   FAMILY_SMC,
   FAMILY_ICT,
   FAMILY_MOMENTUM,
   FAMILY_VOLUME,
   FAMILY_QUANTITATIVE,
   FAMILY_FILTER
};

//--- Account mode detection
enum ENUM_ACCOUNT_MODE
{
   ACCOUNT_NETTING = 0,
   ACCOUNT_HEDGING
};

#endif
//+------------------------------------------------------------------+
