//+------------------------------------------------------------------+
//|                                          StrategyManager.mqh     |
//|          Strategy registry, evaluation, decision aggregation     |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_STRATEGY_MANAGER_MQH
#define ULTIMATE_STRATEGY_MANAGER_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"
#include "../Strategies/StrategyBase.mqh"
#include "../Strategies/Trend/TrendStrategies.mqh"
#include "../Strategies/MeanReversion/MeanReversionStrategies.mqh"
#include "../Strategies/Breakout/BreakoutStrategies.mqh"
#include "../Strategies/PriceAction/PriceActionStrategies.mqh"
#include "../Strategies/SMC/SMCStrategies.mqh"
#include "../Strategies/Momentum/MomentumStrategies.mqh"
#include "MarketRegime.mqh"
#include "../Indicators/IndicatorManager.mqh"

class CStrategyManager
{
private:
   CConfig            *m_cfg;
   CIndicatorManager  *m_ind;
   CMarketRegime      *m_regime;
   string              m_symbol;
   ENUM_TIMEFRAMES     m_tf;
   
   CStrategyBase      *m_strategies[];
   StrategyPerformance m_perf[];
   int                 m_count;
   
   datetime            m_lastSignalBar;
   
public:
   CStrategyManager() : m_cfg(NULL), m_ind(NULL), m_regime(NULL), m_count(0), m_lastSignalBar(0) {}
   
   ~CStrategyManager()
   {
      for(int i=0; i<m_count; i++)
         if(m_strategies[i] != NULL) delete m_strategies[i];
   }
   
   bool Init(CConfig &cfg, CIndicatorManager &ind, CMarketRegime &regime, const string symbol, const ENUM_TIMEFRAMES tf)
   {
      m_cfg    = GetPointer(cfg);
      m_ind    = GetPointer(ind);
      m_regime = GetPointer(regime);
      m_symbol = symbol;
      m_tf     = tf;
      
      // Instantiate enabled strategies
      AddIf(cfg.Enable_SMA_Crossover,      new CStrategySMACrossover());
      AddIf(cfg.Enable_EMA_Crossover,      new CStrategyEMACrossover());
      AddIf(cfg.Enable_MultiEMA_Alignment, new CStrategyMultiEMA());
      AddIf(cfg.Enable_MACD_Trend,         new CStrategyMACDTrend());
      AddIf(cfg.Enable_ADX_Trend,          new CStrategyADXTrend());
      AddIf(cfg.Enable_Supertrend,         new CStrategySupertrend());
      AddIf(cfg.Enable_ParabolicSAR,       new CStrategyParabolicSAR());
      AddIf(cfg.Enable_DonchianTrend,      new CStrategyDonchianTrend());
      AddIf(cfg.Enable_LinearRegression,   new CStrategyLinRegTrend());
      
      AddIf(cfg.Enable_BollingerReversal,  new CStrategyBBReversal());
      AddIf(cfg.Enable_RSI_MeanReversion,  new CStrategyRSIReversion());
      AddIf(cfg.Enable_StochasticReversal, new CStrategyStochReversal());
      AddIf(cfg.Enable_ZScore_Reversion,   new CStrategyZScoreReversion());
      AddIf(cfg.Enable_VWAP_Reversion,     new CStrategyVWAPReversion());
      
      AddIf(cfg.Enable_DonchianBreakout,   new CStrategyDonchianBreakout());
      AddIf(cfg.Enable_PrevDayHL_Breakout, new CStrategyPrevDayHL());
      AddIf(cfg.Enable_BB_Squeeze,         new CStrategyBBSqueeze());
      AddIf(cfg.Enable_SessionBreakout,    new CStrategySessionBreakout());
      
      AddIf(cfg.Enable_PinBar,             new CStrategyPinBar());
      AddIf(cfg.Enable_Engulfing,          new CStrategyEngulfing());
      AddIf(cfg.Enable_InsideBar,          new CStrategyInsideBar());
      
      AddIf(cfg.Enable_BOS_CHoCH,          new CStrategyBOS_CHoCH());
      AddIf(cfg.Enable_FVG,                new CStrategyFVG());
      
      AddIf(cfg.Enable_RSI_Momentum,       new CStrategyRSIMomentum());
      AddIf(cfg.Enable_MACD_Momentum,      new CStrategyMACDMomentum());
      
      // Bind all
      for(int i=0; i<m_count; i++)
      {
         m_strategies[i].Bind(cfg, ind, regime, symbol, tf);
         ArrayResize(m_perf, m_count);
         m_perf[i].Reset();
         m_perf[i].strategyId = m_strategies[i].Id();
         m_perf[i].weight     = 1.0;
      }
      
      Print("CStrategyManager: Initialized ", m_count, " strategies");
      return (m_count > 0);
   }
   
private:
   void AddIf(const bool enable, CStrategyBase *strat)
   {
      if(!enable || strat == NULL)
      {
         if(strat != NULL) delete strat;
         return;
      }
      int n = ArraySize(m_strategies);
      ArrayResize(m_strategies, n+1);
      m_strategies[n] = strat;
      m_count = n+1;
   }
   
public:
   int Count() const { return m_count; }
   
   //--- Evaluate all and produce decision
   TradeDecision EvaluateAll(const MarketSnapshot &snap)
   {
      TradeDecision decision;
      decision.Reset();
      decision.regime       = snap.regime;
      decision.decisionTime = TimeCurrent();
      
      if(m_cfg == NULL || m_count == 0)
      {
         decision.explanation = "No strategies loaded";
         return decision;
      }
      
      // Cooldown
      datetime barTime = iTime(m_symbol, m_tf, 0);
      if(m_lastSignalBar == barTime && m_cfg.EntryCooldownBars > 0)
      {
         // Allow evaluation but may suppress entry later
      }
      
      StrategySignal signals[];
      ArrayResize(signals, m_count);
      
      int buyCount = 0, sellCount = 0, holdCount = 0;
      double buyScore = 0.0, sellScore = 0.0;
      string contribBuy = "", contribSell = "", conflicts = "", allSignals = "";
      
      for(int i=0; i<m_count; i++)
      {
         if(!m_strategies[i].Enabled()) continue;
         
         signals[i] = m_strategies[i].Evaluate(snap);
         m_perf[i].totalSignals++;
         
         string line = StringFormat("%s:%s(str=%.2f,conf=%.2f,reg=%.2f)",
            signals[i].strategyId,
            signals[i].direction==SIGNAL_BUY ? "BUY" : (signals[i].direction==SIGNAL_SELL ? "SELL" : "HOLD"),
            signals[i].strength, signals[i].confidence, signals[i].regimeCompatibility);
         if(StringLen(allSignals) > 0) allSignals += " | ";
         allSignals += line;
         
         if(!signals[i].isValid || signals[i].direction == SIGNAL_HOLD) { holdCount++; continue; }
         
         // Weight by family + regime compatibility + performance weight
         double familyW = FamilyWeight(signals[i].family);
         double w = familyW * signals[i].regimeCompatibility * m_perf[i].weight;
         double contrib = signals[i].strength * signals[i].confidence * w;
         
         if(signals[i].direction == SIGNAL_BUY)
         {
            buyCount++;
            buyScore += contrib;
            if(StringLen(contribBuy) > 0) contribBuy += ",";
            contribBuy += signals[i].strategyId;
         }
         else if(signals[i].direction == SIGNAL_SELL)
         {
            sellCount++;
            sellScore += contrib;
            if(StringLen(contribSell) > 0) contribSell += ",";
            contribSell += signals[i].strategyId;
         }
      }
      
      // Detect conflicts
      if(buyCount > 0 && sellCount > 0)
         conflicts = StringFormat("BUY(%d) vs SELL(%d)", buyCount, sellCount);
      
      // Mode-specific decision
      ENUM_SIGNAL_DIRECTION finalDir = SIGNAL_HOLD;
      double finalScore = 0.0;
      string primary = "";
      double bestEntry=0, bestSL=0, bestTP=0;
      
      switch(m_cfg.OperatingMode)
      {
         case MODE_SINGLE_STRATEGY:
         {
            for(int i=0; i<m_count; i++)
            {
               if(m_strategies[i].Id() == m_cfg.SingleStrategyId && signals[i].direction != SIGNAL_HOLD)
               {
                  finalDir   = signals[i].direction;
                  finalScore = signals[i].strength * signals[i].confidence;
                  primary    = signals[i].strategyId;
                  bestEntry  = signals[i].suggestedEntry;
                  bestSL     = signals[i].suggestedSL;
                  bestTP     = signals[i].suggestedTP;
                  break;
               }
            }
            break;
         }
         
         case MODE_STRICT_CONFIRMATION:
         {
            int minC = m_cfg.MinConfirmations;
            if(buyCount >= minC && buyCount > sellCount)
            {
               finalDir   = SIGNAL_BUY;
               finalScore = buyScore / MathMax(1, buyCount);
               primary    = contribBuy;
            }
            else if(sellCount >= minC && sellCount > buyCount)
            {
               finalDir   = SIGNAL_SELL;
               finalScore = sellScore / MathMax(1, sellCount);
               primary    = contribSell;
            }
            // Find average suggested levels from agreeing strategies
            AggregateLevels(signals, finalDir, bestEntry, bestSL, bestTP);
            break;
         }
         
         case MODE_CONSERVATIVE:
         {
            // Require higher score and no conflict
            if(buyCount > 0 && sellCount == 0 && buyScore >= m_cfg.MinDecisionScore * 1.2)
            {
               finalDir = SIGNAL_BUY; finalScore = buyScore; primary = contribBuy;
               AggregateLevels(signals, finalDir, bestEntry, bestSL, bestTP);
            }
            else if(sellCount > 0 && buyCount == 0 && sellScore >= m_cfg.MinDecisionScore * 1.2)
            {
               finalDir = SIGNAL_SELL; finalScore = sellScore; primary = contribSell;
               AggregateLevels(signals, finalDir, bestEntry, bestSL, bestTP);
            }
            break;
         }
         
         case MODE_REGIME_BASED:
         case MODE_WEIGHTED_CONSENSUS:
         default:
         {
            // Prefer direction with higher weighted score; apply regime filter
            ENUM_MARKET_REGIME reg = snap.regime;
            bool favorTrend = (reg==REGIME_STRONG_BULL || reg==REGIME_STRONG_BEAR ||
                               reg==REGIME_WEAK_TREND_BULL || reg==REGIME_WEAK_TREND_BEAR);
            bool favorMR    = (reg==REGIME_SIDEWAYS || reg==REGIME_LOW_VOLATILITY || reg==REGIME_VOL_CONTRACTION);
            
            if(buyScore > sellScore && buyScore >= m_cfg.MinDecisionScore)
            {
               // Extra check: in strong bear, suppress buys unless strong score
               if(reg == REGIME_STRONG_BEAR && buyScore < m_cfg.MinDecisionScore * 1.5)
                  finalDir = SIGNAL_HOLD;
               else
               {
                  finalDir = SIGNAL_BUY; finalScore = buyScore; primary = contribBuy;
                  AggregateLevels(signals, finalDir, bestEntry, bestSL, bestTP);
               }
            }
            else if(sellScore > buyScore && sellScore >= m_cfg.MinDecisionScore)
            {
               if(reg == REGIME_STRONG_BULL && sellScore < m_cfg.MinDecisionScore * 1.5)
                  finalDir = SIGNAL_HOLD;
               else
               {
                  finalDir = SIGNAL_SELL; finalScore = sellScore; primary = contribSell;
                  AggregateLevels(signals, finalDir, bestEntry, bestSL, bestTP);
               }
            }
            break;
         }
      }
      
      decision.direction              = finalDir;
      decision.score                  = finalScore;
      decision.confidence             = MathMin(1.0, finalScore);
      decision.entryPrice             = bestEntry;
      decision.stopLoss               = bestSL;
      decision.takeProfit             = bestTP;
      decision.primaryStrategy        = primary;
      decision.contributingStrategies = (finalDir==SIGNAL_BUY ? contribBuy : contribSell);
      decision.allowTrade             = (finalDir != SIGNAL_HOLD && finalScore >= m_cfg.MinDecisionScore);
      
      string modeStr = EnumToString(m_cfg.OperatingMode);
      decision.explanation = StringFormat(
         "Mode=%s | Regime=%s | BuyScore=%.3f (%d) SellScore=%.3f (%d) | Final=%s Score=%.3f | %s",
         modeStr, m_regime.RegimeToString(snap.regime),
         buyScore, buyCount, sellScore, sellCount,
         finalDir==SIGNAL_BUY ? "BUY" : (finalDir==SIGNAL_SELL ? "SELL" : "HOLD"),
         finalScore, conflicts);
      
      if(decision.allowTrade)
         m_lastSignalBar = barTime;
         
      return decision;
   }
   
private:
   double FamilyWeight(const ENUM_STRATEGY_FAMILY f) const
   {
      if(m_cfg == NULL) return 1.0;
      switch(f)
      {
         case FAMILY_TREND:          return m_cfg.Weight_Trend;
         case FAMILY_MEAN_REVERSION: return m_cfg.Weight_MeanReversion;
         case FAMILY_BREAKOUT:       return m_cfg.Weight_Breakout;
         case FAMILY_PRICE_ACTION:   return m_cfg.Weight_PriceAction;
         case FAMILY_SMC:            return m_cfg.Weight_SMC;
         case FAMILY_ICT:            return m_cfg.Weight_SMC;
         case FAMILY_MOMENTUM:       return m_cfg.Weight_Momentum;
         case FAMILY_VOLUME:         return m_cfg.Weight_Volume;
         case FAMILY_QUANTITATIVE:   return m_cfg.Weight_Quantitative;
         default:                    return 0.8;
      }
   }
   
   void AggregateLevels(const StrategySignal &signals[], const ENUM_SIGNAL_DIRECTION dir,
                        double &entry, double &sl, double &tp)
   {
      double sumE=0, sumSL=0, sumTP=0;
      int n=0;
      for(int i=0; i<ArraySize(signals); i++)
      {
         if(signals[i].direction != dir) continue;
         if(signals[i].suggestedEntry <= 0) continue;
         sumE  += signals[i].suggestedEntry;
         sumSL += signals[i].suggestedSL;
         sumTP += signals[i].suggestedTP;
         n++;
      }
      if(n > 0)
      {
         entry = sumE / n;
         sl    = sumSL / n;
         tp    = sumTP / n;
      }
   }
   
public:
   void UpdatePerformance(const string strategyId, const bool isWin, const double pnl)
   {
      for(int i=0; i<m_count; i++)
      {
         if(m_perf[i].strategyId == strategyId)
         {
            m_perf[i].executedTrades++;
            if(isWin)
            {
               m_perf[i].winningTrades++;
               m_perf[i].grossProfit += pnl;
            }
            else
            {
               m_perf[i].losingTrades++;
               m_perf[i].grossLoss += pnl; // pnl negative
            }
            m_perf[i].netProfit += pnl;
            m_perf[i].Recalculate();
            // Controlled weight adjustment (very conservative)
            if(m_perf[i].executedTrades >= 20)
            {
               if(m_perf[i].profitFactor > 1.3 && m_perf[i].winRate > 0.5)
                  m_perf[i].weight = MathMin(1.5, m_perf[i].weight * 1.02);
               else if(m_perf[i].profitFactor < 0.8)
                  m_perf[i].weight = MathMax(0.4, m_perf[i].weight * 0.98);
            }
            break;
         }
      }
   }
   
   string GetStatusText() const
   {
      return StringFormat("Strategies loaded: %d", m_count);
   }
};

#endif
//+------------------------------------------------------------------+
