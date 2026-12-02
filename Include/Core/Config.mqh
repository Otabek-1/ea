//+------------------------------------------------------------------+
//|                                                    Config.mqh    |
//|          Ultimate Multi-Strategy Trading Engine - Configuration  |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_CONFIG_MQH
#define ULTIMATE_CONFIG_MQH

#include "Defines.mqh"

//--- Global configuration (populated from inputs in main EA)
class CConfig
{
public:
   //--- Identity & Safety
   string            Symbol;
   ENUM_TIMEFRAMES   Timeframe;
   int               MagicNumber;
   bool              AllowLiveTrading;      // MUST be explicitly true for real accounts
   bool              IsDemoOnlyMode;        // Default true
   bool              EmergencyStop;
   
   //--- Operating Mode
   ENUM_OPERATING_MODE OperatingMode;
   string            SingleStrategyId;      // Used in MODE_SINGLE_STRATEGY
   
   //--- Risk
   double            RiskPerTradePercent;   // Default 0.25
   double            MaxRiskPerTradePercent;// Hard ceiling 0.50
   double            MaxTotalOpenRiskPercent;
   double            MaxDailyLossPercent;
   double            MaxDailyDrawdownPercent;
   int               MaxConsecutiveLosses;
   int               MaxOpenPositions;
   double            MaxLotSize;
   double            MinMarginLevelPercent;
   int               MaxSpreadPoints;
   int               MaxSlippagePoints;
   
   //--- Entry / Exit
   int               MinConfirmations;
   double            MinDecisionScore;
   double            MinConfidence;
   int               EntryCooldownBars;
   bool              UseATRStops;
   double            ATR_SL_Multiplier;
   double            ATR_TP_Multiplier;
   double            MinRiskReward;
   bool              UseTrailingStop;
   double            TrailingATR_Multiplier;
   bool              UseBreakEven;
   double            BreakEvenATR_Trigger;
   bool              UsePartialTP;
   double            PartialTP_Percent;
   double            PartialTP_ClosePercent;
   int               MaxHoldingBars;
   bool              ExitOnOppositeSignal;
   bool              ExitOnRegimeChange;
   
   //--- Regime
   int               ADX_Period;
   double            ADX_StrongTrend;
   double            ADX_WeakTrend;
   int               ATR_Period;
   int               ATR_AvgPeriod;
   double            HighVolMultiplier;
   double            LowVolMultiplier;
   
   //--- Indicators common periods
   int               FastMA_Period;
   int               MediumMA_Period;
   int               SlowMA_Period;
   int               RSI_Period;
   int               BB_Period;
   double            BB_Deviation;
   int               MACD_Fast;
   int               MACD_Slow;
   int               MACD_Signal;
   int               Stoch_K;
   int               Stoch_D;
   int               Stoch_Slowing;
   
   //--- Strategy enables (subset shown; full set in main)
   bool              Enable_SMA_Crossover;
   bool              Enable_EMA_Crossover;
   bool              Enable_MultiEMA_Alignment;
   bool              Enable_MACD_Trend;
   bool              Enable_ADX_Trend;
   bool              Enable_Supertrend;
   bool              Enable_Ichimoku;
   bool              Enable_ParabolicSAR;
   bool              Enable_DonchianTrend;
   bool              Enable_BollingerReversal;
   bool              Enable_RSI_MeanReversion;
   bool              Enable_StochasticReversal;
   bool              Enable_VWAP_Reversion;
   bool              Enable_ZScore_Reversion;
   bool              Enable_DonchianBreakout;
   bool              Enable_SessionBreakout;
   bool              Enable_PrevDayHL_Breakout;
   bool              Enable_BB_Squeeze;
   bool              Enable_PinBar;
   bool              Enable_Engulfing;
   bool              Enable_InsideBar;
   bool              Enable_BOS_CHoCH;
   bool              Enable_OrderBlocks;
   bool              Enable_FVG;
   bool              Enable_RSI_Momentum;
   bool              Enable_MACD_Momentum;
   bool              Enable_LinearRegression;
   bool              Enable_HurstFilter;
   bool              Enable_NewsFilter;
   
   //--- Weights (used in consensus modes)
   double            Weight_Trend;
   double            Weight_MeanReversion;
   double            Weight_Breakout;
   double            Weight_PriceAction;
   double            Weight_SMC;
   double            Weight_Momentum;
   double            Weight_Volume;
   double            Weight_Quantitative;
   
   //--- Sessions (server time approximation; user should adjust)
   int               AsianStartHour;
   int               AsianEndHour;
   int               LondonStartHour;
   int               LondonEndHour;
   int               NYStartHour;
   int               NYEndHour;
   
   //--- Logging & UI
   bool              EnableCSVLogging;
   bool              EnableDashboard;
   int               DashboardX;
   int               DashboardY;
   string            LogDirectory;
   
   //--- Constructor with safe defaults
   CConfig()
   {
      Symbol                    = "XAUUSD";
      Timeframe                 = PERIOD_M5;
      MagicNumber               = EA_MAGIC_DEFAULT;
      AllowLiveTrading          = false;   // CRITICAL SAFETY
      IsDemoOnlyMode            = true;
      EmergencyStop             = false;
      
      OperatingMode             = MODE_REGIME_BASED;
      SingleStrategyId          = "";
      
      RiskPerTradePercent       = DEFAULT_RISK_PER_TRADE;
      MaxRiskPerTradePercent    = MAX_RISK_PER_TRADE_HARD_CAP;
      MaxTotalOpenRiskPercent   = 1.5;
      MaxDailyLossPercent       = 2.0;
      MaxDailyDrawdownPercent   = 3.0;
      MaxConsecutiveLosses      = 5;
      MaxOpenPositions          = MAX_OPEN_POSITIONS_DEFAULT;
      MaxLotSize                = 5.0;
      MinMarginLevelPercent     = 200.0;
      MaxSpreadPoints           = MAX_SPREAD_POINTS_DEFAULT;
      MaxSlippagePoints         = MAX_SLIPPAGE_POINTS_DEFAULT;
      
      MinConfirmations          = 2;
      MinDecisionScore          = 0.55;
      MinConfidence             = 0.40;
      EntryCooldownBars         = 3;
      UseATRStops               = true;
      ATR_SL_Multiplier         = 1.5;
      ATR_TP_Multiplier         = 2.5;
      MinRiskReward             = 1.5;
      UseTrailingStop           = true;
      TrailingATR_Multiplier    = 1.2;
      UseBreakEven              = true;
      BreakEvenATR_Trigger      = 1.0;
      UsePartialTP              = true;
      PartialTP_Percent         = 1.5;    // in ATR multiples
      PartialTP_ClosePercent    = 50.0;
      MaxHoldingBars            = 48;
      ExitOnOppositeSignal      = true;
      ExitOnRegimeChange        = false;
      
      ADX_Period                = 14;
      ADX_StrongTrend           = 25.0;
      ADX_WeakTrend             = 18.0;
      ATR_Period                = 14;
      ATR_AvgPeriod             = 50;
      HighVolMultiplier         = 1.5;
      LowVolMultiplier          = 0.7;
      
      FastMA_Period             = 8;
      MediumMA_Period           = 21;
      SlowMA_Period             = 55;
      RSI_Period                = 14;
      BB_Period                 = 20;
      BB_Deviation              = 2.0;
      MACD_Fast                 = 12;
      MACD_Slow                 = 26;
      MACD_Signal               = 9;
      Stoch_K                   = 14;
      Stoch_D                   = 3;
      Stoch_Slowing             = 3;
      
      // Strategy enables - conservative defaults
      Enable_SMA_Crossover      = true;
      Enable_EMA_Crossover      = true;
      Enable_MultiEMA_Alignment = true;
      Enable_MACD_Trend         = true;
      Enable_ADX_Trend          = true;
      Enable_Supertrend         = true;
      Enable_Ichimoku           = false;  // heavier
      Enable_ParabolicSAR       = true;
      Enable_DonchianTrend      = true;
      Enable_BollingerReversal  = true;
      Enable_RSI_MeanReversion  = true;
      Enable_StochasticReversal = true;
      Enable_VWAP_Reversion     = true;
      Enable_ZScore_Reversion   = true;
      Enable_DonchianBreakout   = true;
      Enable_SessionBreakout    = true;
      Enable_PrevDayHL_Breakout = true;
      Enable_BB_Squeeze         = true;
      Enable_PinBar             = true;
      Enable_Engulfing          = true;
      Enable_InsideBar          = true;
      Enable_BOS_CHoCH          = true;
      Enable_OrderBlocks        = false;  // more complex
      Enable_FVG                = true;
      Enable_RSI_Momentum       = true;
      Enable_MACD_Momentum      = true;
      Enable_LinearRegression   = true;
      Enable_HurstFilter        = false;  // computationally heavier
      Enable_NewsFilter         = true;
      
      Weight_Trend              = 1.0;
      Weight_MeanReversion      = 1.0;
      Weight_Breakout           = 1.0;
      Weight_PriceAction        = 0.9;
      Weight_SMC                = 0.85;
      Weight_Momentum           = 0.9;
      Weight_Volume             = 0.7;
      Weight_Quantitative       = 0.8;
      
      AsianStartHour            = 0;
      AsianEndHour              = 8;
      LondonStartHour           = 8;
      LondonEndHour             = 16;
      NYStartHour               = 13;
      NYEndHour                 = 21;
      
      EnableCSVLogging          = true;
      EnableDashboard           = true;
      DashboardX                = 20;
      DashboardY                = 30;
      LogDirectory              = "UltimateMultiStrategyEA/Logs";
   }
   
   //--- Validate and clamp dangerous values
   void Sanitize()
   {
      if(RiskPerTradePercent > MaxRiskPerTradePercent)
         RiskPerTradePercent = MaxRiskPerTradePercent;
      if(RiskPerTradePercent > MAX_RISK_PER_TRADE_HARD_CAP)
         RiskPerTradePercent = MAX_RISK_PER_TRADE_HARD_CAP;
      if(RiskPerTradePercent < 0.05)
         RiskPerTradePercent = 0.05;
         
      if(MaxOpenPositions < 1) MaxOpenPositions = 1;
      if(MaxOpenPositions > 20) MaxOpenPositions = 20;
      
      if(MinRiskReward < 1.0) MinRiskReward = 1.0;
      if(ATR_SL_Multiplier < 0.5) ATR_SL_Multiplier = 0.5;
      if(ATR_TP_Multiplier < ATR_SL_Multiplier) 
         ATR_TP_Multiplier = ATR_SL_Multiplier * MinRiskReward;
   }
};

#endif
//+------------------------------------------------------------------+
