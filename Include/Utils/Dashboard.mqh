//+------------------------------------------------------------------+
//|                                                 Dashboard.mqh    |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_DASHBOARD_MQH
#define ULTIMATE_DASHBOARD_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"
#include "../Engines/MarketRegime.mqh"

class CDashboard
{
private:
   CConfig       *m_cfg;
   CMarketRegime *m_regime;
   string         m_prefix;
   int            m_x, m_y;
   
public:
   CDashboard() : m_cfg(NULL), m_regime(NULL), m_prefix("UMSE_") {}
   
   void Bind(CConfig &cfg, CMarketRegime &regime)
   {
      m_cfg    = GetPointer(cfg);
      m_regime = GetPointer(regime);
      m_x     = cfg.DashboardX;
      m_y     = cfg.DashboardY;
   }
   
   void Update(const MarketSnapshot &snap, const TradeDecision &decision, const RiskState &risk, const string stratStatus)
   {
      if(m_cfg == NULL || !m_cfg.EnableDashboard) return;
      
      int line = 0;
      int dy   = 16;
      
      CreateLabel("Title", m_x, m_y + line*dy, EA_NAME + " v" + EA_VERSION, clrAqua, 10);
      line++;
      CreateLabel("Status", m_x, m_y + line*dy,
         StringFormat("Status: %s | Mode: %s",
            risk.emergencyStop ? "EMERGENCY STOP" : (risk.dailyLossLimitHit ? "DAILY LOCKOUT" : "ACTIVE"),
            EnumToString(m_cfg.OperatingMode)),
         risk.emergencyStop || risk.dailyLossLimitHit ? clrRed : clrLime, 9);
      line++;
      
      string regStr = (m_regime != NULL) ? m_regime.RegimeToString(snap.regime) : "N/A";
      CreateLabel("Regime", m_x, m_y + line*dy, "Regime: " + regStr, clrYellow, 9);
      line++;
      
      CreateLabel("SpreadATR", m_x, m_y + line*dy,
         StringFormat("Spread: %.1f pts | ATR: %.5f (%.3f%%)", snap.spreadPoints, snap.atr, snap.atrPercent), clrSilver, 9);
      line++;
      
      string dirStr = decision.direction==SIGNAL_BUY ? "BUY" : (decision.direction==SIGNAL_SELL ? "SELL" : "HOLD");
      color  dirClr = decision.direction==SIGNAL_BUY ? clrLime : (decision.direction==SIGNAL_SELL ? clrOrangeRed : clrGray);
      CreateLabel("Decision", m_x, m_y + line*dy,
         StringFormat("Decision: %s | Score: %.3f | Allow: %s", dirStr, decision.score, decision.allowTrade ? "YES" : "NO"),
         dirClr, 9);
      line++;
      
      CreateLabel("Primary", m_x, m_y + line*dy,
         "Primary: " + decision.primaryStrategy, clrWhite, 9);
      line++;
      
      CreateLabel("Risk", m_x, m_y + line*dy,
         StringFormat("Risk: Open %.2f%% | DailyPnL %.2f%% | Positions %d | ConsecLoss %d",
            risk.openRiskPercent, risk.dailyPnLPercent, risk.openPositions, risk.consecutiveLosses),
         clrSilver, 9);
      line++;
      
      CreateLabel("Equity", m_x, m_y + line*dy,
         StringFormat("Equity: %.2f | Balance: %.2f", risk.equity, risk.balance), clrSilver, 9);
      line++;
      
      CreateLabel("Strats", m_x, m_y + line*dy, stratStatus, clrGray, 8);
      line++;
      
      // Truncate explanation
      string expl = decision.explanation;
      if(StringLen(expl) > 90) expl = StringSubstr(expl, 0, 90) + "...";
      CreateLabel("Expl", m_x, m_y + line*dy, expl, clrGray, 8);
   }
   
   void Remove()
   {
      ObjectsDeleteAll(0, m_prefix);
   }
   
private:
   void CreateLabel(const string id, const int x, const int y, const string text, const color clr, const int fontSize)
   {
      string name = m_prefix + id;
      if(ObjectFind(0, name) < 0)
      {
         ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      }
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
      ObjectSetString (0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
      ObjectSetString (0, name, OBJPROP_FONT, "Consolas");
   }
};

#endif
//+------------------------------------------------------------------+
