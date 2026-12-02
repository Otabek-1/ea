//+------------------------------------------------------------------+
//|                               MeanReversionStrategies.mqh        |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_MEANREV_STRATEGIES_MQH
#define ULTIMATE_MEANREV_STRATEGIES_MQH

#include "../StrategyBase.mqh"

//--- Bollinger Bands Reversal
class CStrategyBBReversal : public CStrategyBase
{
public:
   CStrategyBBReversal() : CStrategyBase("BB_REV", "Bollinger Reversal", FAMILY_MEAN_REVERSION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double u, m, l;
      if(!m_ind.GetBands(1, u, m, l)) return MakeHold("BB fail");
      
      double atr = snap.atr;
      double close = snap.close;
      double rsi = 50.0;
      m_ind.GetRSI(1, rsi);
      
      // Price touched/closed outside band + RSI confirmation
      if(close <= l && rsi < 35.0)
      {
         double entry = snap.ask > 0 ? snap.ask : close;
         double sl = l - atr * 0.5;
         double tp = m; // target middle band
         return MakeSignal(SIGNAL_BUY, 0.7, 0.68, entry, sl, tp,
            StringFormat("BB lower touch + RSI=%.1f (mean reversion buy)", rsi));
      }
      if(close >= u && rsi > 65.0)
      {
         double entry = snap.bid > 0 ? snap.bid : close;
         double sl = u + atr * 0.5;
         double tp = m;
         return MakeSignal(SIGNAL_SELL, 0.7, 0.68, entry, sl, tp,
            StringFormat("BB upper touch + RSI=%.1f (mean reversion sell)", rsi));
      }
      return MakeHold("No BB reversal");
   }
};

//--- RSI Mean Reversion
class CStrategyRSIReversion : public CStrategyBase
{
public:
   CStrategyRSIReversion() : CStrategyBase("RSI_REV", "RSI Mean Reversion", FAMILY_MEAN_REVERSION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double rsi1, rsi2;
      if(!m_ind.GetRSI(1, rsi1) || !m_ind.GetRSI(2, rsi2)) return MakeHold("RSI fail");
      
      double atr = snap.atr;
      
      // Oversold turning up
      if(rsi2 < 30.0 && rsi1 > rsi2 && rsi1 < 40.0)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_BUY, 0.65, 0.7, entry, sl, tp,
            StringFormat("RSI oversold recovery (%.1f -> %.1f)", rsi2, rsi1));
      }
      // Overbought turning down
      if(rsi2 > 70.0 && rsi1 < rsi2 && rsi1 > 60.0)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_SELL, 0.65, 0.7, entry, sl, tp,
            StringFormat("RSI overbought rejection (%.1f -> %.1f)", rsi2, rsi1));
      }
      return MakeHold("No RSI reversion");
   }
};

//--- Stochastic Reversal
class CStrategyStochReversal : public CStrategyBase
{
public:
   CStrategyStochReversal() : CStrategyBase("STOCH_REV", "Stochastic Reversal", FAMILY_MEAN_REVERSION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double k1, d1, k2, d2;
      if(!m_ind.GetStochastic(1, k1, d1) || !m_ind.GetStochastic(2, k2, d2)) return MakeHold("Stoch fail");
      
      double atr = snap.atr;
      
      // Bullish: %K crosses above %D in oversold
      if(k2 <= d2 && k1 > d1 && k1 < 30.0)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_BUY, 0.65, 0.66, entry, sl, tp,
            StringFormat("Stoch bullish cross in oversold (K=%.1f)", k1));
      }
      if(k2 >= d2 && k1 < d1 && k1 > 70.0)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_SELL, 0.65, 0.66, entry, sl, tp,
            StringFormat("Stoch bearish cross in overbought (K=%.1f)", k1));
      }
      return MakeHold("No Stoch reversal");
   }
};

//--- Z-Score Mean Reversion
class CStrategyZScoreReversion : public CStrategyBase
{
public:
   CStrategyZScoreReversion() : CStrategyBase("ZSCORE_REV", "Z-Score Reversion", FAMILY_MEAN_REVERSION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double mean, std;
      int period = 20;
      if(!m_ind.GetMeanStd(period, 1, mean, std) || std <= 0.0) return MakeHold("Mean/Std fail");
      
      double z = (snap.close - mean) / std;
      double atr = snap.atr;
      
      if(z <= -2.0)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = snap.close - atr * 1.2;
         double tp = mean; // revert to mean
         return MakeSignal(SIGNAL_BUY, MathMin(1.0, MathAbs(z)/3.0), 0.7, entry, sl, tp,
            StringFormat("Z-Score=%.2f (oversold vs %d-bar mean)", z, period));
      }
      if(z >= 2.0)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = snap.close + atr * 1.2;
         double tp = mean;
         return MakeSignal(SIGNAL_SELL, MathMin(1.0, MathAbs(z)/3.0), 0.7, entry, sl, tp,
            StringFormat("Z-Score=%.2f (overbought vs %d-bar mean)", z, period));
      }
      return MakeHold(StringFormat("Z-Score neutral (%.2f)", z));
   }
};

//--- VWAP Reversion (intraday approximation using typical price cumulative)
class CStrategyVWAPReversion : public CStrategyBase
{
public:
   CStrategyVWAPReversion() : CStrategyBase("VWAP_REV", "VWAP Reversion", FAMILY_MEAN_REVERSION) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      // Approximate session VWAP using tick volume weighted typical price over last N bars
      // Note: This is NOT exchange VWAP; it is a broker tick-volume proxy.
      int bars = 32;
      double highs[], lows[], closes[];
      long   vols[];
      ArraySetAsSeries(highs, true); ArraySetAsSeries(lows, true);
      ArraySetAsSeries(closes, true); ArraySetAsSeries(vols, true);
      
      if(CopyHigh(m_symbol, m_tf, 1, bars, highs)  < bars) return MakeHold("Data fail");
      if(CopyLow (m_symbol, m_tf, 1, bars, lows)   < bars) return MakeHold("Data fail");
      if(CopyClose(m_symbol, m_tf, 1, bars, closes) < bars) return MakeHold("Data fail");
      if(CopyTickVolume(m_symbol, m_tf, 1, bars, vols) < bars) return MakeHold("Vol fail");
      
      double cumTPV = 0.0, cumVol = 0.0;
      for(int i=0; i<bars; i++)
      {
         double tp = (highs[i] + lows[i] + closes[i]) / 3.0;
         cumTPV += tp * (double)vols[i];
         cumVol += (double)vols[i];
      }
      if(cumVol <= 0.0) return MakeHold("Zero volume");
      
      double vwap = cumTPV / cumVol;
      double atr  = snap.atr;
      double dist = snap.close - vwap;
      double zApprox = (atr > 0.0) ? dist / atr : 0.0;
      
      if(zApprox <= -1.2)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl = snap.close - atr * 1.0;
         double tp = vwap;
         return MakeSignal(SIGNAL_BUY, 0.65, 0.62, entry, sl, tp,
            StringFormat("Price below tick-VWAP proxy (dist=%.2f ATR) [tick volume only]", zApprox));
      }
      if(zApprox >= 1.2)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl = snap.close + atr * 1.0;
         double tp = vwap;
         return MakeSignal(SIGNAL_SELL, 0.65, 0.62, entry, sl, tp,
            StringFormat("Price above tick-VWAP proxy (dist=%.2f ATR) [tick volume only]", zApprox));
      }
      return MakeHold("Near VWAP proxy");
   }
};

#endif
//+------------------------------------------------------------------+
