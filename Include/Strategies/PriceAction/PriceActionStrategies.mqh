//+------------------------------------------------------------------+
//|                                   PriceActionStrategies.mqh      |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_PA_STRATEGIES_MQH
#define ULTIMATE_PA_STRATEGIES_MQH

#include "../StrategyBase.mqh"

//--- Pin Bar
class CStrategyPinBar : public CStrategyBase
{
public:
   CStrategyPinBar() : CStrategyBase("PINBAR", "Pin Bar", FAMILY_PRICE_ACTION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      double o[], h[], l[], c[];
      ArraySetAsSeries(o, true); ArraySetAsSeries(h, true);
      ArraySetAsSeries(l, true); ArraySetAsSeries(c, true);
      if(CopyOpen (m_symbol, m_tf, 1, 2, o) < 2) return MakeHold("OHLC fail");
      if(CopyHigh (m_symbol, m_tf, 1, 2, h) < 2) return MakeHold("OHLC fail");
      if(CopyLow  (m_symbol, m_tf, 1, 2, l) < 2) return MakeHold("OHLC fail");
      if(CopyClose(m_symbol, m_tf, 1, 2, c) < 2) return MakeHold("OHLC fail");
      
      // Completed bar at index 1
      double body = MathAbs(c[1] - o[1]);
      double upperWick = h[1] - MathMax(c[1], o[1]);
      double lowerWick = MathMin(c[1], o[1]) - l[1];
      double range = h[1] - l[1];
      if(range <= 0.0) return MakeHold("Zero range");
      
      double atr = snap.atr;
      
      // Bullish pin: long lower wick, small body, close in upper part
      if(lowerWick >= body * 2.0 && lowerWick >= range * 0.6 && upperWick <= body * 0.5)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = l[1] - atr * 0.1;
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_BUY, 0.7, 0.68, entry, sl, tp, "Bullish Pin Bar");
      }
      // Bearish pin
      if(upperWick >= body * 2.0 && upperWick >= range * 0.6 && lowerWick <= body * 0.5)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = h[1] + atr * 0.1;
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_SELL, 0.7, 0.68, entry, sl, tp, "Bearish Pin Bar");
      }
      return MakeHold("No pin bar");
   }
};

//--- Engulfing
class CStrategyEngulfing : public CStrategyBase
{
public:
   CStrategyEngulfing() : CStrategyBase("ENGULFING", "Engulfing Pattern", FAMILY_PRICE_ACTION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      double o[], h[], l[], c[];
      ArraySetAsSeries(o, true); ArraySetAsSeries(h, true);
      ArraySetAsSeries(l, true); ArraySetAsSeries(c, true);
      if(CopyOpen (m_symbol, m_tf, 1, 3, o) < 3) return MakeHold("OHLC fail");
      if(CopyHigh (m_symbol, m_tf, 1, 3, h) < 3) return MakeHold("OHLC fail");
      if(CopyLow  (m_symbol, m_tf, 1, 3, l) < 3) return MakeHold("OHLC fail");
      if(CopyClose(m_symbol, m_tf, 1, 3, c) < 3) return MakeHold("OHLC fail");
      
      double atr = snap.atr;
      
      // Bullish engulfing: previous bearish, current bullish and engulfs
      bool prevBear = c[2] < o[2];
      bool currBull = c[1] > o[1];
      bool engulfs  = (o[1] < c[2] && c[1] > o[2]);
      
      if(prevBear && currBull && engulfs)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = l[1] - atr * 0.15;
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_BUY, 0.75, 0.72, entry, sl, tp, "Bullish Engulfing");
      }
      
      bool prevBull = c[2] > o[2];
      bool currBear = c[1] < o[1];
      bool engulfsB = (o[1] > c[2] && c[1] < o[2]);
      
      if(prevBull && currBear && engulfsB)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = h[1] + atr * 0.15;
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_SELL, 0.75, 0.72, entry, sl, tp, "Bearish Engulfing");
      }
      return MakeHold("No engulfing");
   }
};

//--- Inside Bar
class CStrategyInsideBar : public CStrategyBase
{
public:
   CStrategyInsideBar() : CStrategyBase("INSIDE_BAR", "Inside Bar", FAMILY_PRICE_ACTION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      double h[], l[], c[], o[];
      ArraySetAsSeries(h, true); ArraySetAsSeries(l, true);
      ArraySetAsSeries(c, true); ArraySetAsSeries(o, true);
      if(CopyHigh (m_symbol, m_tf, 1, 3, h) < 3) return MakeHold("Data fail");
      if(CopyLow  (m_symbol, m_tf, 1, 3, l) < 3) return MakeHold("Data fail");
      if(CopyClose(m_symbol, m_tf, 1, 3, c) < 3) return MakeHold("Data fail");
      if(CopyOpen (m_symbol, m_tf, 1, 3, o) < 3) return MakeHold("Data fail");
      
      // Mother bar at [2], inside at [1]
      bool inside = (h[1] <= h[2] && l[1] >= l[2]);
      if(!inside) return MakeHold("No inside bar");
      
      double atr = snap.atr;
      
      // Break of mother bar
      if(snap.close > h[2])
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = l[2];
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_BUY, 0.7, 0.65, entry, sl, tp, "Inside Bar breakout UP");
      }
      if(snap.close < l[2])
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = h[2];
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_SELL, 0.7, 0.65, entry, sl, tp, "Inside Bar breakout DOWN");
      }
      return MakeHold("Inside bar formed, awaiting break");
   }
};

#endif
//+------------------------------------------------------------------+
