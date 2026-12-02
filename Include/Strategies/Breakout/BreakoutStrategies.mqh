//+------------------------------------------------------------------+
//|                                       BreakoutStrategies.mqh     |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_BREAKOUT_STRATEGIES_MQH
#define ULTIMATE_BREAKOUT_STRATEGIES_MQH

#include "../StrategyBase.mqh"

//--- Previous Day High/Low Breakout
class CStrategyPrevDayHL : public CStrategyBase
{
public:
   CStrategyPrevDayHL() : CStrategyBase("PREV_DAY_HL", "Prev Day H/L Breakout", FAMILY_BREAKOUT) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      double high[], low[];
      ArraySetAsSeries(high, true); ArraySetAsSeries(low, true);
      // Daily data
      if(CopyHigh(m_symbol, PERIOD_D1, 1, 1, high) < 1) return MakeHold("D1 high fail");
      if(CopyLow (m_symbol, PERIOD_D1, 1, 1, low)  < 1) return MakeHold("D1 low fail");
      
      double pdh = high[0];
      double pdl = low[0];
      double atr = snap.atr;
      
      // Break above PDH with momentum
      if(snap.close > pdh && snap.open <= pdh)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = MathMin(pdh - atr * 0.3, entry - atr * m_cfg.ATR_SL_Multiplier);
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_BUY, 0.75, 0.7, entry, sl, tp,
            StringFormat("Break of Previous Day High (%.5f)", pdh));
      }
      if(snap.close < pdl && snap.open >= pdl)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = MathMax(pdl + atr * 0.3, entry + atr * m_cfg.ATR_SL_Multiplier);
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_SELL, 0.75, 0.7, entry, sl, tp,
            StringFormat("Break of Previous Day Low (%.5f)", pdl));
      }
      return MakeHold("No PDH/PDL break");
   }
};

//--- Bollinger Squeeze Breakout
class CStrategyBBSqueeze : public CStrategyBase
{
public:
   CStrategyBBSqueeze() : CStrategyBase("BB_SQUEEZE", "BB Squeeze Breakout", FAMILY_BREAKOUT) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      // Look for contraction then expansion
      double u1, m1, l1, u5, m5, l5;
      if(!m_ind.GetBands(1, u1, m1, l1) || !m_ind.GetBands(5, u5, m5, l5)) return MakeHold("BB fail");
      
      double width1 = (m1 > 0) ? (u1 - l1) / m1 : 0;
      double width5 = (m5 > 0) ? (u5 - l5) / m5 : 0;
      
      // Squeeze: current width significantly smaller than recent
      bool squeeze = (width1 < width5 * 0.75 && width1 < 0.01); // threshold depends on instrument
      
      if(!squeeze) return MakeHold("No squeeze");
      
      double atr = snap.atr;
      
      // Directional break from squeeze
      if(snap.close > u1)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_BUY, 0.8, 0.72, entry, sl, tp, "BB Squeeze breakout UP");
      }
      if(snap.close < l1)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_SELL, 0.8, 0.72, entry, sl, tp, "BB Squeeze breakout DOWN");
      }
      return MakeHold("Squeeze active, waiting for break");
   }
};

//--- Session Breakout (London / NY open range approximation)
class CStrategySessionBreakout : public CStrategyBase
{
public:
   CStrategySessionBreakout() : CStrategyBase("SESSION_BO", "Session Breakout", FAMILY_BREAKOUT) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_cfg == NULL) return MakeHold("Not bound");
      
      MqlDateTime dt;
      TimeToStruct(TimeCurrent(), dt);
      int hour = dt.hour;
      
      // Simple: look for break of last 6-bar range around London open
      bool inLondonOpen = (hour >= m_cfg.LondonStartHour && hour <= m_cfg.LondonStartHour + 2);
      bool inNYOpen     = (hour >= m_cfg.NYStartHour && hour <= m_cfg.NYStartHour + 2);
      
      if(!inLondonOpen && !inNYOpen) return MakeHold("Outside session open window");
      
      int rangeBars = 6;
      double highs[], lows[];
      ArraySetAsSeries(highs, true); ArraySetAsSeries(lows, true);
      if(CopyHigh(m_symbol, m_tf, 2, rangeBars, highs) < rangeBars) return MakeHold("Range data fail");
      if(CopyLow (m_symbol, m_tf, 2, rangeBars, lows)  < rangeBars) return MakeHold("Range data fail");
      
      double rangeHigh = highs[ArrayMaximum(highs)];
      double rangeLow  = lows [ArrayMinimum(lows)];
      double atr = snap.atr;
      
      if(snap.close > rangeHigh && snap.open <= rangeHigh)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = rangeLow;
         if(entry - sl < atr * 0.5) sl = entry - atr * m_cfg.ATR_SL_Multiplier;
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         string sess = inLondonOpen ? "London" : "NY";
         return MakeSignal(SIGNAL_BUY, 0.75, 0.68, entry, sl, tp,
            StringFormat("%s session range high breakout", sess));
      }
      if(snap.close < rangeLow && snap.open >= rangeLow)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = rangeHigh;
         if(sl - entry < atr * 0.5) sl = entry + atr * m_cfg.ATR_SL_Multiplier;
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         string sess = inLondonOpen ? "London" : "NY";
         return MakeSignal(SIGNAL_SELL, 0.75, 0.68, entry, sl, tp,
            StringFormat("%s session range low breakout", sess));
      }
      return MakeHold("No session range break");
   }
};

//--- Donchian Breakout (pure)
class CStrategyDonchianBreakout : public CStrategyBase
{
public:
   CStrategyDonchianBreakout() : CStrategyBase("DONCHIAN_BO", "Donchian Breakout", FAMILY_BREAKOUT) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      int period = 20;
      double upper, lower;
      if(!m_ind.GetDonchian(period, 2, upper, lower)) return MakeHold("Donchian fail"); // previous completed
      
      double atr = snap.atr;
      
      if(snap.close > upper)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = lower; // classic
         if(entry - sl > atr * 4.0) sl = entry - atr * m_cfg.ATR_SL_Multiplier; // risk control
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_BUY, 0.8, 0.72, entry, sl, tp, "Donchian channel breakout UP");
      }
      if(snap.close < lower)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = upper;
         if(sl - entry > atr * 4.0) sl = entry + atr * m_cfg.ATR_SL_Multiplier;
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_SELL, 0.8, 0.72, entry, sl, tp, "Donchian channel breakout DOWN");
      }
      return MakeHold("Inside Donchian");
   }
};

#endif
//+------------------------------------------------------------------+
