//+------------------------------------------------------------------+
//|                                              RiskManager.mqh     |
//|          Risk, Position Sizing, Exposure Controls                |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_RISK_MANAGER_MQH
#define ULTIMATE_RISK_MANAGER_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"

class CRiskManager
{
private:
   CConfig    *m_cfg;
   RiskState   m_state;
   string      m_symbol;
   
public:
   CRiskManager() : m_cfg(NULL) { m_state.Reset(); }
   
   void Bind(CConfig &cfg, const string symbol)
   {
      m_cfg    = GetPointer(cfg);
      m_symbol = symbol;
   }
   
   RiskState GetState() const { return m_state; }
   
   void UpdateState()
   {
      if(m_cfg == NULL) return;
      
      m_state.equity  = AccountInfoDouble(ACCOUNT_EQUITY);
      m_state.balance = AccountInfoDouble(ACCOUNT_BALANCE);
      
      // Daily PnL approximation using balance change from day start
      MqlDateTime dt;
      TimeToStruct(TimeCurrent(), dt);
      datetime dayStart = StringToTime(StringFormat("%04d.%02d.%02d 00:00", dt.year, dt.mon, dt.day));
      
      if(m_state.dayStart != dayStart)
      {
         m_state.dayStart          = dayStart;
         m_state.dailyPnL          = 0.0;
         m_state.tradesToday       = 0;
         m_state.dailyLossLimitHit = false;
         // Note: consecutive losses persist across days by design choice; can be reset if desired
      }
      
      // Recalculate open risk and positions for this magic/symbol
      m_state.openPositions  = 0;
      m_state.openRiskMoney  = 0.0;
      
      for(int i = PositionsTotal() - 1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if(ticket == 0) continue;
         if(PositionGetString(POSITION_SYMBOL) != m_symbol) continue;
         if((int)PositionGetInteger(POSITION_MAGIC) != m_cfg.MagicNumber) continue;
         
         m_state.openPositions++;
         
         double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
         double sl        = PositionGetDouble(POSITION_SL);
         double volume    = PositionGetDouble(POSITION_VOLUME);
         long   type      = PositionGetInteger(POSITION_TYPE);
         
         if(sl > 0.0)
         {
            double pointRisk = (type == POSITION_TYPE_BUY) ? (openPrice - sl) : (sl - openPrice);
            if(pointRisk > 0.0)
            {
               double tickSize  = SymbolInfoDouble(m_symbol, SYMBOL_TRADE_TICK_SIZE);
               double tickValue = SymbolInfoDouble(m_symbol, SYMBOL_TRADE_TICK_VALUE);
               if(tickSize > 0.0)
                  m_state.openRiskMoney += (pointRisk / tickSize) * tickValue * volume;
            }
         }
      }
      
      if(m_state.equity > 0.0)
      {
         m_state.openRiskPercent = m_state.openRiskMoney / m_state.equity * 100.0;
         // Daily PnL from equity vs balance is approximate; better tracking via deal history preferred
         m_state.dailyPnLPercent = (m_state.equity - m_state.balance) / m_state.balance * 100.0;
      }
      
      if(m_state.dailyPnLPercent <= -m_cfg.MaxDailyLossPercent)
         m_state.dailyLossLimitHit = true;
   }
   
   //--- Core position size calculation (fixed fractional + ATR)
   double CalculateLotSize(const double entryPrice, const double stopLoss, const double riskPercentOverride = 0.0)
   {
      if(m_cfg == NULL || entryPrice <= 0.0 || stopLoss <= 0.0) return 0.0;
      
      double riskPct = (riskPercentOverride > 0.0) ? riskPercentOverride : m_cfg.RiskPerTradePercent;
      
      // Hard safety clamps
      if(riskPct > m_cfg.MaxRiskPerTradePercent) riskPct = m_cfg.MaxRiskPerTradePercent;
      if(riskPct > MAX_RISK_PER_TRADE_HARD_CAP)  riskPct = MAX_RISK_PER_TRADE_HARD_CAP;
      if(riskPct < 0.05) riskPct = 0.05;
      
      double equity = AccountInfoDouble(ACCOUNT_EQUITY);
      if(equity <= 0.0) return 0.0;
      
      double riskMoney = equity * riskPct / 100.0;
      
      double slDistance = MathAbs(entryPrice - stopLoss);
      if(slDistance <= 0.0) return 0.0;
      
      double tickSize  = SymbolInfoDouble(m_symbol, SYMBOL_TRADE_TICK_SIZE);
      double tickValue = SymbolInfoDouble(m_symbol, SYMBOL_TRADE_TICK_VALUE);
      double volMin    = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MIN);
      double volMax    = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MAX);
      double volStep   = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_STEP);
      
      if(tickSize <= 0.0 || tickValue <= 0.0 || volStep <= 0.0) return 0.0;
      
      // Money risked per 1.0 lot
      double moneyPerLot = (slDistance / tickSize) * tickValue;
      if(moneyPerLot <= 0.0) return 0.0;
      
      double lots = riskMoney / moneyPerLot;
      
      // Normalize to step
      lots = MathFloor(lots / volStep) * volStep;
      
      // Clamp
      if(lots < volMin) lots = 0.0; // cannot afford minimum lot under risk rules
      if(lots > volMax) lots = volMax;
      if(lots > m_cfg.MaxLotSize) lots = m_cfg.MaxLotSize;
      
      // Final safety: re-check resulting risk
      double resultingRiskMoney = lots * moneyPerLot;
      double resultingRiskPct   = (equity > 0.0) ? resultingRiskMoney / equity * 100.0 : 999.0;
      if(resultingRiskPct > MAX_RISK_PER_TRADE_HARD_CAP + 0.01)
      {
         // Reduce
         lots = MathFloor((equity * MAX_RISK_PER_TRADE_HARD_CAP / 100.0 / moneyPerLot) / volStep) * volStep;
         if(lots < volMin) lots = 0.0;
      }
      
      return NormalizeDouble(lots, 2);
   }
   
   //--- Pre-trade permission
   bool IsTradingAllowed(string &reason)
   {
      if(m_cfg == NULL)
      {
         reason = "Config not bound";
         return false;
      }
      
      if(m_cfg.EmergencyStop || m_state.emergencyStop)
      {
         reason = "Emergency stop active";
         return false;
      }
      
      // Demo / Live safety
      if(m_cfg.IsDemoOnlyMode || !m_cfg.AllowLiveTrading)
      {
         if(AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_REAL)
         {
            reason = "Live account blocked: AllowLiveTrading=false or DemoOnlyMode=true";
            return false;
         }
      }
      
      UpdateState();
      
      if(m_state.dailyLossLimitHit)
      {
         reason = StringFormat("Daily loss limit hit (%.2f%%)", m_state.dailyPnLPercent);
         return false;
      }
      
      if(m_state.consecutiveLosses >= m_cfg.MaxConsecutiveLosses)
      {
         reason = StringFormat("Max consecutive losses reached (%d)", m_state.consecutiveLosses);
         return false;
      }
      
      if(m_state.openPositions >= m_cfg.MaxOpenPositions)
      {
         reason = StringFormat("Max open positions reached (%d)", m_state.openPositions);
         return false;
      }
      
      if(m_state.openRiskPercent >= m_cfg.MaxTotalOpenRiskPercent)
      {
         reason = StringFormat("Max total open risk reached (%.2f%%)", m_state.openRiskPercent);
         return false;
      }
      
      double marginLevel = AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
      if(marginLevel > 0.0 && marginLevel < m_cfg.MinMarginLevelPercent)
      {
         reason = StringFormat("Margin level too low (%.1f%%)", marginLevel);
         return false;
      }
      
      // Spread check
      double ask = SymbolInfoDouble(m_symbol, SYMBOL_ASK);
      double bid = SymbolInfoDouble(m_symbol, SYMBOL_BID);
      double point = SymbolInfoDouble(m_symbol, SYMBOL_POINT);
      if(point <= 0.0) point = 0.0001;
      double spreadPts = (ask - bid) / point;
      if(spreadPts > m_cfg.MaxSpreadPoints)
      {
         reason = StringFormat("Spread too high (%.1f points)", spreadPts);
         return false;
      }
      
      reason = "OK";
      return true;
   }
   
   void RegisterTradeResult(const bool isWin, const double pnl)
   {
      m_state.tradesToday++;
      if(isWin)
         m_state.consecutiveLosses = 0;
      else
         m_state.consecutiveLosses++;
         
      m_state.dailyPnL += pnl;
   }
   
   void SetEmergencyStop(const bool stop)
   {
      m_state.emergencyStop = stop;
      if(m_cfg != NULL) m_cfg.EmergencyStop = stop;
   }
};

#endif
//+------------------------------------------------------------------+
