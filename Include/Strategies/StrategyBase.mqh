//+------------------------------------------------------------------+
//|                                              StrategyBase.mqh    |
//|          Abstract strategy interface                             |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_STRATEGY_BASE_MQH
#define ULTIMATE_STRATEGY_BASE_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"
#include "../Indicators/IndicatorManager.mqh"
#include "../Engines/MarketRegime.mqh"

class CStrategyBase
{
protected:
   string              m_id;
   string              m_name;
   ENUM_STRATEGY_FAMILY m_family;
   bool                m_enabled;
   CConfig            *m_cfg;
   CIndicatorManager  *m_ind;
   CMarketRegime      *m_regime;
   string              m_symbol;
   ENUM_TIMEFRAMES     m_tf;
   
public:
   CStrategyBase(const string id, const string name, const ENUM_STRATEGY_FAMILY family)
   : m_id(id), m_name(name), m_family(family), m_enabled(true),
     m_cfg(NULL), m_ind(NULL), m_regime(NULL) {}
   
   virtual ~CStrategyBase() {}
   
   void Bind(CConfig &cfg, CIndicatorManager &ind, CMarketRegime &regime, const string symbol, const ENUM_TIMEFRAMES tf)
   {
      m_cfg    = GetPointer(cfg);
      m_ind    = GetPointer(ind);
      m_regime = GetPointer(regime);
      m_symbol = symbol;
      m_tf     = tf;
   }
   
   string Id()     const { return m_id; }
   string Name()   const { return m_name; }
   ENUM_STRATEGY_FAMILY Family() const { return m_family; }
   bool   Enabled() const { return m_enabled; }
   void   SetEnabled(const bool e) { m_enabled = e; }
   
   //--- Main interface - must be implemented
   virtual StrategySignal Evaluate(const MarketSnapshot &snap) = 0;
   
   //--- Helper to build empty signal
   StrategySignal MakeHold(const string reason = "")
   {
      StrategySignal s;
      s.Reset();
      s.strategyId   = m_id;
      s.strategyName = m_name;
      s.family       = m_family;
      s.direction    = SIGNAL_HOLD;
      s.explanation  = reason;
      s.signalTime   = TimeCurrent();
      s.isValid      = true;
      return s;
   }
   
   StrategySignal MakeSignal(const ENUM_SIGNAL_DIRECTION dir,
                             const double strength,
                             const double confidence,
                             const double entry,
                             const double sl,
                             const double tp,
                             const string explanation)
   {
      StrategySignal s;
      s.Reset();
      s.strategyId          = m_id;
      s.strategyName        = m_name;
      s.family              = m_family;
      s.direction           = dir;
      s.strength            = MathMax(0.0, MathMin(1.0, strength));
      s.confidence          = MathMax(0.0, MathMin(1.0, confidence));
      s.suggestedEntry      = entry;
      s.suggestedSL         = sl;
      s.suggestedTP         = tp;
      s.explanation         = explanation;
      s.signalTime          = TimeCurrent();
      s.isValid             = true;
      
      if(m_regime != NULL)
         s.regimeCompatibility = m_regime.Compatibility(m_family, m_regime.Current());
      else
         s.regimeCompatibility = 0.5;
         
      return s;
   }
   
   //--- Default ATR-based SL/TP helper
   void CalcATRStops(const ENUM_SIGNAL_DIRECTION dir, const double entry, const double atr,
                     double &sl, double &tp)
   {
      if(m_cfg == NULL || atr <= 0.0)
      {
         sl = 0; tp = 0;
         return;
      }
      double slDist = atr * m_cfg.ATR_SL_Multiplier;
      double tpDist = atr * m_cfg.ATR_TP_Multiplier;
      
      if(dir == SIGNAL_BUY)
      {
         sl = entry - slDist;
         tp = entry + tpDist;
      }
      else if(dir == SIGNAL_SELL)
      {
         sl = entry + slDist;
         tp = entry - tpDist;
      }
      else
      {
         sl = 0; tp = 0;
      }
   }
};

#endif
//+------------------------------------------------------------------+
