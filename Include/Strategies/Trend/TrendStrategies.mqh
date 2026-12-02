//+------------------------------------------------------------------+
//|                                          TrendStrategies.mqh     |
//|          Trend-following strategy modules                        |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_TREND_STRATEGIES_MQH
#define ULTIMATE_TREND_STRATEGIES_MQH

#include "../StrategyBase.mqh"

//--- SMA Crossover
class CStrategySMACrossover : public CStrategyBase
{
public:
   CStrategySMACrossover() : CStrategyBase("SMA_CROSS", "SMA Crossover", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL || m_cfg == NULL) return MakeHold("Not bound");
      
      double smaF_prev, smaS_prev, smaF_now, smaS_now;
      if(!m_ind.GetSMA(0, 2, smaF_prev) || !m_ind.GetSMA(1, 2, smaS_prev)) return MakeHold("SMA data fail");
      if(!m_ind.GetSMA(0, 1, smaF_now)  || !m_ind.GetSMA(1, 1, smaS_now))  return MakeHold("SMA data fail");
      
      double atr = snap.atr;
      if(atr <= 0.0) m_ind.GetATR(1, atr);
      
      // Bullish cross
      if(smaF_prev <= smaS_prev && smaF_now > smaS_now)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp;
         CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         double strength = MathMin(1.0, MathAbs(smaF_now - smaS_now) / (atr + 1e-8) * 0.5 + 0.5);
         return MakeSignal(SIGNAL_BUY, strength, 0.65, entry, sl, tp,
            StringFormat("SMA(%d) crossed above SMA(%d)", m_cfg.FastMA_Period, m_cfg.SlowMA_Period));
      }
      // Bearish cross
      if(smaF_prev >= smaS_prev && smaF_now < smaS_now)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp;
         CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         double strength = MathMin(1.0, MathAbs(smaF_now - smaS_now) / (atr + 1e-8) * 0.5 + 0.5);
         return MakeSignal(SIGNAL_SELL, strength, 0.65, entry, sl, tp,
            StringFormat("SMA(%d) crossed below SMA(%d)", m_cfg.FastMA_Period, m_cfg.SlowMA_Period));
      }
      return MakeHold("No SMA cross");
   }
};

//--- EMA Crossover
class CStrategyEMACrossover : public CStrategyBase
{
public:
   CStrategyEMACrossover() : CStrategyBase("EMA_CROSS", "EMA Crossover", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL || m_cfg == NULL) return MakeHold("Not bound");
      
      double eF_p, eS_p, eF_n, eS_n;
      if(!m_ind.GetEMA(0, 2, eF_p) || !m_ind.GetEMA(2, 2, eS_p)) return MakeHold("EMA fail");
      if(!m_ind.GetEMA(0, 1, eF_n) || !m_ind.GetEMA(2, 1, eS_n)) return MakeHold("EMA fail");
      
      double atr = snap.atr;
      
      if(eF_p <= eS_p && eF_n > eS_n)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_BUY, 0.7, 0.68, entry, sl, tp,
            StringFormat("EMA(%d) crossed above EMA(%d)", m_cfg.FastMA_Period, m_cfg.SlowMA_Period));
      }
      if(eF_p >= eS_p && eF_n < eS_n)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         return MakeSignal(SIGNAL_SELL, 0.7, 0.68, entry, sl, tp,
            StringFormat("EMA(%d) crossed below EMA(%d)", m_cfg.FastMA_Period, m_cfg.SlowMA_Period));
      }
      return MakeHold("No EMA cross");
   }
};

//--- Multiple EMA Alignment
class CStrategyMultiEMA : public CStrategyBase
{
public:
   CStrategyMultiEMA() : CStrategyBase("MULTI_EMA", "Multi EMA Alignment", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double f, m, s;
      if(!m_ind.GetEMA(0, 1, f) || !m_ind.GetEMA(1, 1, m) || !m_ind.GetEMA(2, 1, s))
         return MakeHold("EMA data fail");
      
      double atr = snap.atr;
      double sep = MathAbs(f - s);
      
      // Strong bull alignment + price above
      if(f > m && m > s && snap.close > f)
      {
         // Fresh alignment check (was not aligned previous bar)
         double fp, mp, sp;
         m_ind.GetEMA(0, 2, fp); m_ind.GetEMA(1, 2, mp); m_ind.GetEMA(2, 2, sp);
         bool fresh = !(fp > mp && mp > sp);
         
         if(fresh || sep > atr * 0.3)
         {
            double entry = snap.ask > 0 ? snap.ask : snap.close;
            double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
            double str = MathMin(1.0, 0.55 + sep / (atr + 1e-8) * 0.2);
            return MakeSignal(SIGNAL_BUY, str, 0.72, entry, sl, tp, "EMA Fast>Med>Slow + price above (bull alignment)");
         }
      }
      if(f < m && m < s && snap.close < f)
      {
         double fp, mp, sp;
         m_ind.GetEMA(0, 2, fp); m_ind.GetEMA(1, 2, mp); m_ind.GetEMA(2, 2, sp);
         bool fresh = !(fp < mp && mp < sp);
         
         if(fresh || sep > atr * 0.3)
         {
            double entry = snap.bid > 0 ? snap.bid : snap.close;
            double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
            double str = MathMin(1.0, 0.55 + sep / (atr + 1e-8) * 0.2);
            return MakeSignal(SIGNAL_SELL, str, 0.72, entry, sl, tp, "EMA Fast<Med<Slow + price below (bear alignment)");
         }
      }
      return MakeHold("No multi-EMA alignment signal");
   }
};

//--- MACD Trend
class CStrategyMACDTrend : public CStrategyBase
{
public:
   CStrategyMACDTrend() : CStrategyBase("MACD_TREND", "MACD Trend Following", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double main1, sig1, hist1, main2, sig2, hist2;
      if(!m_ind.GetMACD(1, main1, sig1, hist1) || !m_ind.GetMACD(2, main2, sig2, hist2))
         return MakeHold("MACD fail");
      
      double atr = snap.atr;
      
      // Bullish: MACD crosses above signal while below zero or histogram turning positive
      if(main2 <= sig2 && main1 > sig1)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         double conf = (main1 < 0) ? 0.75 : 0.60; // cross from below zero stronger
         return MakeSignal(SIGNAL_BUY, 0.7, conf, entry, sl, tp, "MACD crossed above Signal");
      }
      if(main2 >= sig2 && main1 < sig1)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         double conf = (main1 > 0) ? 0.75 : 0.60;
         return MakeSignal(SIGNAL_SELL, 0.7, conf, entry, sl, tp, "MACD crossed below Signal");
      }
      return MakeHold("No MACD cross");
   }
};

//--- ADX Trend Strength Filter + DI
class CStrategyADXTrend : public CStrategyBase
{
public:
   CStrategyADXTrend() : CStrategyBase("ADX_TREND", "ADX Trend Strength", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL || m_cfg == NULL) return MakeHold("Not bound");
      
      double adx, plusDI, minusDI;
      if(!m_ind.GetADX(1, adx, plusDI, minusDI)) return MakeHold("ADX fail");
      
      if(adx < m_cfg.ADX_StrongTrend) return MakeHold(StringFormat("ADX too weak (%.1f)", adx));
      
      double atr = snap.atr;
      double diDiff = MathAbs(plusDI - minusDI);
      
      if(plusDI > minusDI && plusDI > 20.0)
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         double str = MathMin(1.0, (adx - 20.0) / 30.0 + diDiff / 40.0);
         return MakeSignal(SIGNAL_BUY, str, 0.7, entry, sl, tp,
            StringFormat("ADX=%.1f strong +DI (%.1f > %.1f)", adx, plusDI, minusDI));
      }
      if(minusDI > plusDI && minusDI > 20.0)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         double str = MathMin(1.0, (adx - 20.0) / 30.0 + diDiff / 40.0);
         return MakeSignal(SIGNAL_SELL, str, 0.7, entry, sl, tp,
            StringFormat("ADX=%.1f strong -DI (%.1f > %.1f)", adx, minusDI, plusDI));
      }
      return MakeHold("ADX strong but DI neutral");
   }
};

//--- Supertrend (ATR-based)
class CStrategySupertrend : public CStrategyBase
{
   double m_prevST;
   int    m_prevDir; // 1 buy, -1 sell
   
public:
   CStrategySupertrend() : CStrategyBase("SUPERTREND", "Supertrend", FAMILY_TREND), m_prevST(0), m_prevDir(0) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL || m_cfg == NULL) return MakeHold("Not bound");
      
      double atr;
      if(!m_ind.GetATR(1, atr) || atr <= 0.0) return MakeHold("ATR fail");
      
      double mult = 3.0; // classic Supertrend multiplier
      double hl2  = (snap.high + snap.low) * 0.5;
      double basicUpper = hl2 + mult * atr;
      double basicLower = hl2 - mult * atr;
      
      // Simplified one-bar Supertrend approximation for signal
      // Full recursive Supertrend needs series; we use direction change proxy
      double close = snap.close;
      int dir = 0;
      double st = 0;
      
      if(m_prevST == 0.0)
      {
         m_prevST  = basicLower;
         m_prevDir = 1;
         return MakeHold("Supertrend initializing");
      }
      
      // Simplified logic
      if(m_prevDir >= 0) // was uptrend
      {
         st = MathMax(basicLower, m_prevST); // trailing up
         if(close < st)
         {
            dir = -1;
            st  = basicUpper;
         }
         else dir = 1;
      }
      else
      {
         st = MathMin(basicUpper, m_prevST);
         if(close > st)
         {
            dir = 1;
            st  = basicLower;
         }
         else dir = -1;
      }
      
      ENUM_SIGNAL_DIRECTION signalDir = SIGNAL_HOLD;
      if(dir != m_prevDir)
      {
         if(dir == 1) signalDir = SIGNAL_BUY;
         else if(dir == -1) signalDir = SIGNAL_SELL;
      }
      
      m_prevST  = st;
      m_prevDir = dir;
      
      if(signalDir == SIGNAL_HOLD) return MakeHold("No Supertrend flip");
      
      double entry = (signalDir == SIGNAL_BUY) ? (snap.ask > 0 ? snap.ask : close) : (snap.bid > 0 ? snap.bid : close);
      double sl, tp; CalcATRStops(signalDir, entry, atr, sl, tp);
      // Tighter SL at Supertrend line
      if(signalDir == SIGNAL_BUY) sl = MathMax(sl, st - atr * 0.1);
      else sl = MathMin(sl, st + atr * 0.1);
      
      return MakeSignal(signalDir, 0.75, 0.7, entry, sl, tp,
         StringFormat("Supertrend flip to %s (ST=%.5f)", signalDir==SIGNAL_BUY ? "BUY" : "SELL", st));
   }
};

//--- Parabolic SAR
class CStrategyParabolicSAR : public CStrategyBase
{
public:
   CStrategyParabolicSAR() : CStrategyBase("PSAR", "Parabolic SAR", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double sar1, sar2;
      if(!m_ind.GetSAR(1, sar1) || !m_ind.GetSAR(2, sar2)) return MakeHold("SAR fail");
      
      double atr = snap.atr;
      double close1 = snap.close;
      
      // Flip detection
      bool wasBelow = (sar2 < close1); // approximate previous relationship
      // Better: compare SAR vs close on consecutive bars
      double close2;
      double c[];
      ArraySetAsSeries(c, true);
      if(CopyClose(m_symbol, m_tf, 1, 2, c) < 2) return MakeHold("Close data fail");
      
      // SAR below price = uptrend
      bool up1 = (sar1 < c[0]);
      bool up2 = (sar2 < c[1]);
      
      if(!up2 && up1) // flipped to up
      {
         double entry = snap.ask > 0 ? snap.ask : c[0];
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         sl = MathMin(sl, sar1); // SAR as SL reference
         return MakeSignal(SIGNAL_BUY, 0.7, 0.65, entry, sl, tp, "Parabolic SAR flipped below price (bullish)");
      }
      if(up2 && !up1) // flipped to down
      {
         double entry = snap.bid > 0 ? snap.bid : c[0];
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         sl = MathMax(sl, sar1);
         return MakeSignal(SIGNAL_SELL, 0.7, 0.65, entry, sl, tp, "Parabolic SAR flipped above price (bearish)");
      }
      return MakeHold("No SAR flip");
   }
};

//--- Donchian Channel Trend (Turtle-style)
class CStrategyDonchianTrend : public CStrategyBase
{
public:
   CStrategyDonchianTrend() : CStrategyBase("DONCHIAN_TREND", "Donchian Trend", FAMILY_TREND) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      int period = 20;
      double upper, lower, upperPrev, lowerPrev;
      if(!m_ind.GetDonchian(period, 1, upper, lower)) return MakeHold("Donchian fail");
      if(!m_ind.GetDonchian(period, 2, upperPrev, lowerPrev)) return MakeHold("Donchian fail");
      
      double atr = snap.atr;
      double close = snap.close;
      
      // Breakout of previous Donchian
      if(close > upperPrev && snap.close > snap.open) // bullish break
      {
         double entry = snap.ask > 0 ? snap.ask : close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         // Classic turtle SL at opposite channel or ATR
         sl = MathMax(sl, lower);
         return MakeSignal(SIGNAL_BUY, 0.75, 0.7, entry, sl, tp,
            StringFormat("Donchian %d-bar high breakout", period));
      }
      if(close < lowerPrev && snap.close < snap.open)
      {
         double entry = snap.bid > 0 ? snap.bid : close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         sl = MathMin(sl, upper);
         return MakeSignal(SIGNAL_SELL, 0.75, 0.7, entry, sl, tp,
            StringFormat("Donchian %d-bar low breakout", period));
      }
      return MakeHold("No Donchian trend break");
   }
};

//--- Linear Regression Trend
class CStrategyLinRegTrend : public CStrategyBase
{
public:
   CStrategyLinRegTrend() : CStrategyBase("LINREG_TREND", "Linear Regression Trend", FAMILY_QUANTITATIVE) {}
   
   virtual StrategySignal Evaluate(const MarketSnapshot &snap)
   {
      if(m_ind == NULL) return MakeHold("Not bound");
      
      double slope, intercept;
      int period = 20;
      if(!m_ind.GetLinRegSlope(period, 1, slope, intercept)) return MakeHold("LinReg fail");
      
      double atr = snap.atr;
      if(atr <= 0.0) return MakeHold("ATR zero");
      
      // Normalize slope by ATR
      double normSlope = slope / atr;
      
      if(normSlope > 0.08) // meaningful upward slope
      {
         double entry = snap.ask > 0 ? snap.ask : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_BUY, entry, atr, sl, tp);
         double str = MathMin(1.0, MathAbs(normSlope) * 3.0);
         return MakeSignal(SIGNAL_BUY, str, 0.65, entry, sl, tp,
            StringFormat("LinReg slope positive (%.5f / ATR)", normSlope));
      }
      if(normSlope < -0.08)
      {
         double entry = snap.bid > 0 ? snap.bid : snap.close;
         double sl, tp; CalcATRStops(SIGNAL_SELL, entry, atr, sl, tp);
         double str = MathMin(1.0, MathAbs(normSlope) * 3.0);
         return MakeSignal(SIGNAL_SELL, str, 0.65, entry, sl, tp,
            StringFormat("LinReg slope negative (%.5f / ATR)", normSlope));
      }
      return MakeHold("LinReg slope neutral");
   }
};

#endif
//+------------------------------------------------------------------+
