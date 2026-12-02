//+------------------------------------------------------------------+
//|                                                Structures.mqh    |
//|          Ultimate Multi-Strategy Trading Engine - Structures     |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_STRUCTURES_MQH
#define ULTIMATE_STRUCTURES_MQH

#include "Defines.mqh"

//--- Strategy Signal Structure
struct StrategySignal
{
   string               strategyId;
   string               strategyName;
   ENUM_STRATEGY_FAMILY family;
   ENUM_SIGNAL_DIRECTION direction;
   double               strength;          // 0.0 - 1.0
   double               confidence;        // 0.0 - 1.0 (not calibrated probability)
   double               regimeCompatibility; // 0.0 - 1.0
   double               suggestedEntry;
   double               suggestedSL;
   double               suggestedTP;
   double               suggestedLot;      // 0 = use risk manager
   string               explanation;
   datetime             signalTime;
   bool                 isValid;
   
   void Reset()
   {
      strategyId          = "";
      strategyName        = "";
      family              = FAMILY_TREND;
      direction           = SIGNAL_HOLD;
      strength            = 0.0;
      confidence          = 0.0;
      regimeCompatibility = 0.0;
      suggestedEntry      = 0.0;
      suggestedSL         = 0.0;
      suggestedTP         = 0.0;
      suggestedLot        = 0.0;
      explanation         = "";
      signalTime          = 0;
      isValid             = false;
   }
};

//--- Aggregated Decision
struct TradeDecision
{
   ENUM_SIGNAL_DIRECTION direction;
   double               score;             // Aggregate decision score
   double               confidence;
   double               entryPrice;
   double               stopLoss;
   double               takeProfit;
   double               riskPercent;
   double               lotSize;
   ENUM_ENTRY_TYPE      entryType;
   string               primaryStrategy;
   string               contributingStrategies;
   string               explanation;
   ENUM_MARKET_REGIME   regime;
   bool                 allowTrade;
   datetime             decisionTime;
   
   void Reset()
   {
      direction              = SIGNAL_HOLD;
      score                  = 0.0;
      confidence             = 0.0;
      entryPrice             = 0.0;
      stopLoss               = 0.0;
      takeProfit             = 0.0;
      riskPercent            = 0.0;
      lotSize                = 0.0;
      entryType              = ENTRY_MARKET;
      primaryStrategy        = "";
      contributingStrategies = "";
      explanation            = "";
      regime                 = REGIME_UNKNOWN;
      allowTrade             = false;
      decisionTime           = 0;
   }
};

//--- Position Tracking
struct ManagedPosition
{
   ulong                ticket;
   string               symbol;
   ENUM_POSITION_TYPE   type;
   double               volume;
   double               openPrice;
   double               currentSL;
   double               currentTP;
   double               initialSL;
   double               initialRiskMoney;
   datetime             openTime;
   string               strategyId;
   ENUM_MARKET_REGIME   entryRegime;
   double               highestProfit;
   double               lowestProfit;
   bool                 breakEvenSet;
   bool                 trailingActive;
   int                  partialsTaken;
   datetime             lastModifyTime;
   
   void Reset()
   {
      ticket          = 0;
      symbol          = "";
      type            = POSITION_TYPE_BUY;
      volume          = 0.0;
      openPrice       = 0.0;
      currentSL       = 0.0;
      currentTP       = 0.0;
      initialSL       = 0.0;
      initialRiskMoney= 0.0;
      openTime        = 0;
      strategyId      = "";
      entryRegime     = REGIME_UNKNOWN;
      highestProfit   = 0.0;
      lowestProfit    = 0.0;
      breakEvenSet    = false;
      trailingActive  = false;
      partialsTaken   = 0;
      lastModifyTime  = 0;
   }
};

//--- Strategy Performance
struct StrategyPerformance
{
   string   strategyId;
   int      totalSignals;
   int      executedTrades;
   int      winningTrades;
   int      losingTrades;
   double   netProfit;
   double   grossProfit;
   double   grossLoss;
   double   profitFactor;
   double   winRate;
   double   averageWin;
   double   averageLoss;
   double   maxDrawdown;
   double   averageHoldingSeconds;
   double   weight;                 // Dynamic weight
   datetime lastUpdate;
   
   void Reset()
   {
      strategyId            = "";
      totalSignals          = 0;
      executedTrades        = 0;
      winningTrades         = 0;
      losingTrades          = 0;
      netProfit             = 0.0;
      grossProfit           = 0.0;
      grossLoss             = 0.0;
      profitFactor          = 0.0;
      winRate               = 0.0;
      averageWin            = 0.0;
      averageLoss           = 0.0;
      maxDrawdown           = 0.0;
      averageHoldingSeconds = 0.0;
      weight                = 1.0;
      lastUpdate            = 0;
   }
   
   void Recalculate()
   {
      if(executedTrades > 0)
         winRate = (double)winningTrades / executedTrades;
      else
         winRate = 0.0;
         
      if(grossLoss != 0.0)
         profitFactor = MathAbs(grossProfit / grossLoss);
      else if(grossProfit > 0.0)
         profitFactor = 999.0;
      else
         profitFactor = 0.0;
         
      if(winningTrades > 0)
         averageWin = grossProfit / winningTrades;
      else
         averageWin = 0.0;
         
      if(losingTrades > 0)
         averageLoss = MathAbs(grossLoss) / losingTrades;
      else
         averageLoss = 0.0;
   }
};

//--- Market Snapshot
struct MarketSnapshot
{
   string            symbol;
   ENUM_TIMEFRAMES   timeframe;
   datetime          time;
   double            bid;
   double            ask;
   double            spreadPoints;
   double            atr;
   double            atrPercent;
   double            adx;
   double            plusDI;
   double            minusDI;
   double            rsi;
   double            bbUpper;
   double            bbMiddle;
   double            bbLower;
   double            bbWidth;
   double            emaFast;
   double            emaMedium;
   double            emaSlow;
   double            vwap;
   double            high;
   double            low;
   double            close;
   double            open;
   long              tickVolume;
   ENUM_MARKET_REGIME regime;
   
   void Reset()
   {
      symbol       = "";
      timeframe    = PERIOD_CURRENT;
      time         = 0;
      bid          = 0.0;
      ask          = 0.0;
      spreadPoints = 0.0;
      atr          = 0.0;
      atrPercent   = 0.0;
      adx          = 0.0;
      plusDI       = 0.0;
      minusDI      = 0.0;
      rsi          = 50.0;
      bbUpper      = 0.0;
      bbMiddle     = 0.0;
      bbLower      = 0.0;
      bbWidth      = 0.0;
      emaFast      = 0.0;
      emaMedium    = 0.0;
      emaSlow      = 0.0;
      vwap         = 0.0;
      high         = 0.0;
      low          = 0.0;
      close        = 0.0;
      open         = 0.0;
      tickVolume   = 0;
      regime       = REGIME_UNKNOWN;
   }
};

//--- Risk State
struct RiskState
{
   double   equity;
   double   balance;
   double   dailyPnL;
   double   dailyPnLPercent;
   double   openRiskMoney;
   double   openRiskPercent;
   int      openPositions;
   int      consecutiveLosses;
   int      tradesToday;
   bool     dailyLossLimitHit;
   bool     emergencyStop;
   datetime dayStart;
   
   void Reset()
   {
      equity              = 0.0;
      balance             = 0.0;
      dailyPnL            = 0.0;
      dailyPnLPercent     = 0.0;
      openRiskMoney       = 0.0;
      openRiskPercent     = 0.0;
      openPositions       = 0;
      consecutiveLosses   = 0;
      tradesToday         = 0;
      dailyLossLimitHit   = false;
      emergencyStop       = false;
      dayStart            = 0;
   }
};

//--- Log Record
struct DecisionLog
{
   datetime             timestamp;
   string               symbol;
   ENUM_TIMEFRAMES      timeframe;
   ENUM_MARKET_REGIME   regime;
   string               activeStrategies;
   string               individualSignals;
   string               conflictingSignals;
   ENUM_SIGNAL_DIRECTION finalDirection;
   double               decisionScore;
   string               entryConditions;
   double               riskPercent;
   double               lotSize;
   double               sl;
   double               tp;
   double               spread;
   string               executionResult;
   uint                 retcode;
   ulong                ticket;
   ENUM_EXIT_REASON     exitReason;
   double               realizedPnL;
   double               commission;
   double               swap;
   string               notes;
};

#endif
//+------------------------------------------------------------------+
