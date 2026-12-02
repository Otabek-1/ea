//+------------------------------------------------------------------+
//|                                       MomentumStrategies.mqh     |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_MOMENTUM_STRATEGIES_MQH
#define ULTIMATE_MOMENTUM_STRATEGIES_MQH

#include "../StrategyBase.mqh"

//--- RSI Momentum (not reversion)
class CStrategyRSIMomentum : public CStrategyBase
{
public:
   CStrategyRSIMomentum() : CStrategyBase("RSI_MOM", "RSI Momentum", FAMILY_MOMENTUM) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double rsi1, rsi2;
      if(!m_ind.GetRSI(1, rsi1) || !m_ind.GetRSI(2, rsi2)) return MakeHold("RSI fail");
      
      double atr = snap.atr;
      
      // Momentum: RSI crossing 50 with strength
      if(rsi2 < 50.0 && rsi1 > 50.0 && rsi1 > rsi2 + 2.0)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_BUY, 0.65, 0.63, entry, sl, tp,
            StringFormat("RSI momentum cross above 50 (%.1f)", rsi1));
      }
      if(rsi2 > 50.0 && rsi1 < 50.0 && rsi1 < rsi2 - 2.0)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_SELL, 0.65, 0.63, entry, sl, tp,
            StringFormat("RSI momentum cross below 50 (%.1f)", rsi1));
      }
      return MakeHold("No RSI momentum");
   }
};

//--- MACD Momentum (histogram expansion)
class CStrategyMACDMomentum : public CStrategyBase
{
public:
   CStrategyMACDMomentum() : CStrategyBase("MACD_MOM", "MACD Momentum", FAMILY_MOMENTUM) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double m1, s1, h1, m2, s2, h2, m3, s3, h3;
      if(!m_ind.GetMACD(1, m1, s1, h1) || !m_ind.GetMACD(2, m2, s2, h2) || !m_ind.GetMACD(3, m3, s3, h3))
         return MakeHold("MACD fail");
      
      double atr = snap.atr;
      
      // Rising histogram above zero
      if(h1 > h2 && h2 > h3 && h1 > 0 && m1 > s1)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_BUY, 0.7, 0.67, entry, sl, tp, "MACD histogram expanding bullish");
      }
      if(h1 < h2 && h2 < h3 && h1 < 0 && m1 < s1)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_SELL, 0.7, 0.67, entry, sl, tp, "MACD histogram expanding bearish");
      }
      return MakeHold("No MACD momentum expansion");
   }
};

#endif
//+------------------------------------------------------------------+
