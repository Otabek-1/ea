//+------------------------------------------------------------------+
//|                                              MarketRegime.mqh    |
//|          Deterministic Market Regime Classifier                  |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_MARKET_REGIME_MQH
#define ULTIMATE_MARKET_REGIME_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"
#include "../Indicators/IndicatorManager.mqh"

class CMarketRegime
{
private:
   CConfig             *m_cfg;
   CIndicatorManager   *m_ind;
   ENUM_MARKET_REGIME   m_current;
   string               m_explanation;
   
public:
   CMarketRegime() : m_cfg(NULL), m_ind(NULL), m_current(REGIME_UNKNOWN) {}
   
   void Bind(CConfig &cfg, CIndicatorManager &ind)
   {
      m_cfg = GetPointer(cfg);
      m_ind = GetPointer(ind);
   }
   
   ENUM_MARKET_REGIME Current() const { return m_current; }
   string Explanation() const { return m_explanation; }
   
   ENUM_MARKET_REGIME Classify(MarketSnapshot &snap)
   {
      if(m_cfg == NULL || m_ind == NULL || !m_ind.IsReady())
      {
         m_current = REGIME_UNKNOWN;
         m_explanation = "Indicators not ready";
         return m_current;
      }
      
      double atr=0, adx=0, plusDI=0, minusDI=0;
      double bbU=0, bbM=0, bbL=0;
      double emaF=0, emaM=0, emaS=0;
      
      if(!m_ind.GetATR(1, atr)) { m_current=REGIME_UNKNOWN; return m_current; }
      if(!m_ind.GetADX(1, adx, plusDI, minusDI)) { m_current=REGIME_UNKNOWN; return m_current; }
      if(!m_ind.GetBands(1, bbU, bbM, bbL)) { m_current=REGIME_UNKNOWN; return m_current; }
      m_ind.GetEMA(0, 1, emaF);
      m_ind.GetEMA(1, 1, emaM);
      m_ind.GetEMA(2, 1, emaS);
      
      // ATR average for regime
      double atrSeries[];
      double atrAvg = atr;
      if(m_ind.GetATRSeries(1, m_cfg.ATR_AvgPeriod, atrSeries))
      {
         double sum=0;
         int n = ArraySize(atrSeries);
         for(int i=0; i<n; i++) sum += atrSeries[i];
         if(n > 0) atrAvg = sum / n;
      }
      
      double atrRatio = (atrAvg > 0.0) ? atr / atrAvg : 1.0;
      double bbWidth  = (bbM > 0.0) ? (bbU - bbL) / bbM : 0.0;
      
      // Store in snapshot
      snap.atr        = atr;
      snap.atrPercent = (snap.close > 0.0) ? atr / snap.close * 100.0 : 0.0;
      snap.adx        = adx;
      snap.plusDI     = plusDI;
      snap.minusDI    = minusDI;
      snap.bbUpper    = bbU;
      snap.bbMiddle   = bbM;
      snap.bbLower    = bbL;
      snap.bbWidth    = bbWidth;
      snap.emaFast    = emaF;
      snap.emaMedium  = emaM;
      snap.emaSlow    = emaS;
      
      // --- Classification logic (transparent) ---
      string reason = "";
      
      // 1. Volatility first
      bool highVol   = (atrRatio >= m_cfg.HighVolMultiplier);
      bool lowVol    = (atrRatio <= m_cfg.LowVolMultiplier);
      bool volExpand = (atrRatio > 1.2 && atrRatio < m_cfg.HighVolMultiplier);
      bool volContr  = (atrRatio < 0.9 && atrRatio > m_cfg.LowVolMultiplier);
      
      // 2. Trend strength via ADX + MA alignment
      bool strongTrend = (adx >= m_cfg.ADX_StrongTrend);
      bool weakTrend   = (adx >= m_cfg.ADX_WeakTrend && adx < m_cfg.ADX_StrongTrend);
      bool noTrend     = (adx < m_cfg.ADX_WeakTrend);
      
      bool bullAlign = (emaF > emaM && emaM > emaS);
      bool bearAlign = (emaF < emaM && emaM < emaS);
      bool diBull    = (plusDI > minusDI);
      bool diBear    = (minusDI > plusDI);
      
      // Decision tree
      if(highVol && strongTrend)
      {
         if(bullAlign || diBull)
         {
            m_current = REGIME_STRONG_BULL;
            reason = StringFormat("Strong Bull: ADX=%.1f, ATR ratio=%.2f, MA aligned bull, +DI>−DI", adx, atrRatio);
         }
         else if(bearAlign || diBear)
         {
            m_current = REGIME_STRONG_BEAR;
            reason = StringFormat("Strong Bear: ADX=%.1f, ATR ratio=%.2f, MA aligned bear, −DI>+DI", adx, atrRatio);
         }
         else
         {
            m_current = REGIME_HIGH_VOLATILITY;
            reason = StringFormat("High Volatility (mixed direction): ATR ratio=%.2f, ADX=%.1f", atrRatio, adx);
         }
      }
      else if(highVol)
      {
         m_current = REGIME_HIGH_VOLATILITY;
         reason = StringFormat("High Volatility: ATR ratio=%.2f (threshold %.2f), ADX=%.1f", atrRatio, m_cfg.HighVolMultiplier, adx);
      }
      else if(lowVol && noTrend)
      {
         m_current = REGIME_LOW_VOLATILITY;
         reason = StringFormat("Low Volatility + No Trend: ATR ratio=%.2f, ADX=%.1f", atrRatio, adx);
      }
      else if(strongTrend)
      {
         if(bullAlign || (diBull && emaF > emaS))
         {
            m_current = REGIME_STRONG_BULL;
            reason = StringFormat("Strong Bull Trend: ADX=%.1f, alignment/DI bullish", adx);
         }
         else if(bearAlign || (diBear && emaF < emaS))
         {
            m_current = REGIME_STRONG_BEAR;
            reason = StringFormat("Strong Bear Trend: ADX=%.1f, alignment/DI bearish", adx);
         }
         else
         {
            m_current = REGIME_UNSTABLE;
            reason = StringFormat("Strong ADX but conflicting MA/DI: ADX=%.1f", adx);
         }
      }
      else if(weakTrend)
      {
         if(bullAlign || diBull)
         {
            m_current = REGIME_WEAK_TREND_BULL;
            reason = StringFormat("Weak Bull Trend: ADX=%.1f", adx);
         }
         else if(bearAlign || diBear)
         {
            m_current = REGIME_WEAK_TREND_BEAR;
            reason = StringFormat("Weak Bear Trend: ADX=%.1f", adx);
         }
         else
         {
            m_current = REGIME_SIDEWAYS;
            reason = StringFormat("Weak ADX, no clear direction: ADX=%.1f", adx);
         }
      }
      else if(volExpand)
      {
         m_current = REGIME_VOL_EXPANSION;
         reason = StringFormat("Volatility Expansion: ATR ratio=%.2f", atrRatio);
      }
      else if(volContr)
      {
         m_current = REGIME_VOL_CONTRACTION;
         reason = StringFormat("Volatility Contraction: ATR ratio=%.2f, BB width=%.4f", atrRatio, bbWidth);
      }
      else
      {
         m_current = REGIME_SIDEWAYS;
         reason = StringFormat("Sideways / Ranging: ADX=%.1f, ATR ratio=%.2f", adx, atrRatio);
      }
      
      // Simple news-sensitive heuristic: extremely high ATR + high spread
      if(atrRatio > 2.0 && snap.spreadPoints > m_cfg.MaxSpreadPoints * 0.8)
      {
         m_current = REGIME_NEWS_SENSITIVE;
         reason += " | Possible news: extreme ATR + elevated spread";
      }
      
      m_explanation = reason;
      snap.regime   = m_current;
      return m_current;
   }
   
   //--- Regime compatibility helper for strategies
   double Compatibility(const ENUM_STRATEGY_FAMILY family, const ENUM_MARKET_REGIME regime) const
   {
      // Returns 0.0 - 1.0 how suitable the family is for the regime
      switch(family)
      {
         case FAMILY_TREND:
            if(regime==REGIME_STRONG_BULL || regime==REGIME_STRONG_BEAR) return 1.0;
            if(regime==REGIME_WEAK_TREND_BULL || regime==REGIME_WEAK_TREND_BEAR) return 0.75;
            if(regime==REGIME_VOL_EXPANSION) return 0.6;
            if(regime==REGIME_SIDEWAYS || regime==REGIME_LOW_VOLATILITY) return 0.25;
            if(regime==REGIME_HIGH_VOLATILITY) return 0.5;
            return 0.4;
            
         case FAMILY_MEAN_REVERSION:
            if(regime==REGIME_SIDEWAYS || regime==REGIME_LOW_VOLATILITY || regime==REGIME_VOL_CONTRACTION) return 1.0;
            if(regime==REGIME_WEAK_TREND_BULL || regime==REGIME_WEAK_TREND_BEAR) return 0.55;
            if(regime==REGIME_STRONG_BULL || regime==REGIME_STRONG_BEAR) return 0.2;
            if(regime==REGIME_HIGH_VOLATILITY) return 0.3;
            return 0.45;
            
         case FAMILY_BREAKOUT:
            if(regime==REGIME_VOL_EXPANSION || regime==REGIME_VOL_CONTRACTION) return 0.95;
            if(regime==REGIME_HIGH_VOLATILITY) return 0.8;
            if(regime==REGIME_SIDEWAYS) return 0.7;
            if(regime==REGIME_STRONG_BULL || regime==REGIME_STRONG_BEAR) return 0.6;
            return 0.5;
            
         case FAMILY_PRICE_ACTION:
            return 0.75; // generally useful
            
         case FAMILY_SMC:
         case FAMILY_ICT:
            if(regime==REGIME_STRONG_BULL || regime==REGIME_STRONG_BEAR) return 0.85;
            if(regime==REGIME_SIDEWAYS) return 0.7;
            return 0.65;
            
         case FAMILY_MOMENTUM:
            if(regime==REGIME_STRONG_BULL || regime==REGIME_STRONG_BEAR || regime==REGIME_VOL_EXPANSION) return 0.9;
            if(regime==REGIME_SIDEWAYS) return 0.35;
            return 0.6;
            
         case FAMILY_VOLUME:
            return 0.7;
            
         case FAMILY_QUANTITATIVE:
            return 0.75;
            
         default:
            return 0.5;
      }
   }
   
   string RegimeToString(const ENUM_MARKET_REGIME r) const
   {
      switch(r)
      {
         case REGIME_STRONG_BULL:      return "STRONG BULL";
         case REGIME_STRONG_BEAR:      return "STRONG BEAR";
         case REGIME_WEAK_TREND_BULL:  return "WEAK BULL";
         case REGIME_WEAK_TREND_BEAR:  return "WEAK BEAR";
         case REGIME_SIDEWAYS:         return "SIDEWAYS";
         case REGIME_HIGH_VOLATILITY:  return "HIGH VOL";
         case REGIME_LOW_VOLATILITY:   return "LOW VOL";
         case REGIME_VOL_EXPANSION:    return "VOL EXPANSION";
         case REGIME_VOL_CONTRACTION:  return "VOL CONTRACTION";
         case REGIME_UNSTABLE:         return "UNSTABLE";
         case REGIME_NEWS_SENSITIVE:   return "NEWS SENSITIVE";
         default:                      return "UNKNOWN";
      }
   }
};

#endif
//+------------------------------------------------------------------+
