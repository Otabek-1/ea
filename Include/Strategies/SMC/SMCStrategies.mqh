//+------------------------------------------------------------------+
//|                                              SMCStrategies.mqh   |
//|          Smart Money Concepts - simplified deterministic         |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_SMC_STRATEGIES_MQH
#define ULTIMATE_SMC_STRATEGIES_MQH

#include "../StrategyBase.mqh"

//--- Break of Structure / Change of Character (simplified swing based)
class CStrategyBOS_CHoCH : public CStrategyBase
{
public:
   CStrategyBOS_CHoCH() : CStrategyBase("BOS_CHOCH", "BOS / CHoCH", FAMILY_SMC) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      // Simplified: detect recent swing high/low break using N-bar fractals
      int lookback = 10;
      double highs[], lows[], closes[];
      ArraySetAsSeries(highs, true); ArraySetAsSeries(lows, true); ArraySetAsSeries(closes, true);
      if(CopyHigh (m_symbol, m_tf, 1, lookback+3, highs)  < lookback+3) return MakeHold("Data fail");
      if(CopyLow  (m_symbol, m_tf, 1, lookback+3, lows)   < lookback+3) return MakeHold("Data fail");
      if(CopyClose(m_symbol, m_tf, 1, lookback+3, closes) < lookback+3) return MakeHold("Data fail");
      
      // Find recent swing high (fractal-like)
      double swingHigh = 0;
      int    shIdx = -1;
      for(int i=2; i<lookback; i++)
      {
         if(highs[i] > highs[i-1] && highs[i] > highs[i-2] && highs[i] > highs[i+1] && highs[i] > highs[i+2])
         {
            swingHigh = highs[i];
            shIdx = i;
            break;
         }
      }
      
      double swingLow = 0;
      int    slIdx = -1;
      for(int i=2; i<lookback; i++)
      {
         if(lows[i] < lows[i-1] && lows[i] < lows[i-2] && lows[i] < lows[i+1] && lows[i] < lows[i+2])
         {
            swingLow = lows[i];
            slIdx = i;
            break;
         }
      }
      
      double atr = snap.atr;
      
      // Bullish BOS: close above recent swing high
      if(shIdx > 0 && closes[0] > swingHigh && closes[1] <= swingHigh)
      {
         double entry = snap.ask > 0 ? snap.ask : closes[0];
         double sl = (slIdx > 0) ? swingLow : entry - atr * m_cfg.ATR_SL_Multiplier;
         double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_BUY, 0.75, 0.7, entry, sl, tp,
            StringFormat("Bullish BOS - broke swing high %.5f", swingHigh));
      }
      // Bearish BOS
      if(slIdx > 0 && closes[0] < swingLow && closes[1] >= swingLow)
      {
         double entry = snap.bid > 0 ? snap.bid : closes[0];
         double sl = (shIdx > 0) ? swingHigh : entry + atr * m_cfg.ATR_SL_Multiplier;
         double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
         return MakeSignal(SIGNAL_SELL, 0.75, 0.7, entry, sl, tp,
            StringFormat("Bearish BOS - broke swing low %.5f", swingLow));
      }
      return MakeHold("No BOS/CHoCH detected");
   }
};

//--- Fair Value Gap (FVG) - 3-candle imbalance
class CStrategyFVG : public CStrategyBase
{
public:
   CStrategyFVG() : CStrategyBase("FVG", "Fair Value Gap", FAMILY_SMC) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      double h[], l[], c[];
      ArraySetAsSeries(h, true); ArraySetAsSeries(l, true); ArraySetAsSeries(c, true);
      if(CopyHigh (m_symbol, m_tf, 1, 5, h) < 5) return MakeHold("Data fail");
      if(CopyLow  (m_symbol, m_tf, 1, 5, l) < 5) return MakeHold("Data fail");
      if(CopyClose(m_symbol, m_tf, 1, 5, c) < 5) return MakeHold("Data fail");
      
      double atr = snap.atr;
      
      // Bullish FVG: candle[3] high < candle[1] low (gap between 3 and 1, middle is [2])
      // Using completed bars: look at bars 1,2,3
      if(h[3] < l[1]) // classic 3-candle bullish FVG
      {
         double gapLow  = h[3];
         double gapHigh = l[1];
         // Price retracing into gap
         if(snap.close >= gapLow && snap.close <= gapHigh)
         {
            double entry = snap.ask > 0 ? snap.ask : snap.close;
            double sl = gapLow - atr * 0.3;
            double tp = entry + (entry - sl) * m_cfg.MinRiskReward;
            return MakeSignal(SIGNAL_BUY, 0.7, 0.68, entry, sl, tp,
               StringFormat("Bullish FVG fill zone [%.5f - %.5f]", gapLow, gapHigh));
         }
      }
      // Bearish FVG
      if(l[3] > h[1])
      {
         double gapHigh = l[3];
         double gapLow  = h[1];
         if(snap.close <= gapHigh && snap.close >= gapLow)
         {
            double entry = snap.bid > 0 ? snap.bid : snap.close;
            double sl = gapHigh + atr * 0.3;
            double tp = entry - (sl - entry) * m_cfg.MinRiskReward;
            return MakeSignal(SIGNAL_SELL, 0.7, 0.68, entry, sl, tp,
               StringFormat("Bearish FVG fill zone [%.5f - %.5f]", gapLow, gapHigh));
         }
      }
      return MakeHold("No active FVG");
   }
};

#endif
//+------------------------------------------------------------------+
