//+------------------------------------------------------------------+
//|                                          ExecutionEngine.mqh     |
//|          Robust native MQL5 trade execution                      |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_EXECUTION_ENGINE_MQH
#define ULTIMATE_EXECUTION_ENGINE_MQH

#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/OrderInfo.mqh>
#include <Trade/SymbolInfo.mqh>
#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"

class CExecutionEngine
{
private:
   CConfig        *m_cfg;
   CTrade          m_trade;
   CSymbolInfo     m_sym;
   string          m_symbol;
   ulong           m_lastTicket;
   uint            m_lastRetcode;
   string          m_lastError;
   
public:
   CExecutionEngine() : m_cfg(NULL), m_lastTicket(0), m_lastRetcode(0) {}
   
   bool Init(CConfig &cfg, const string symbol)
   {
      m_cfg    = GetPointer(cfg);
      m_symbol = symbol;
      
      if(!m_sym.Name(m_symbol))
      {
         Print("CExecutionEngine: Symbol not found: ", m_symbol);
         return false;
      }
      m_sym.RefreshRates();
      
      m_trade.SetExpertMagicNumber(m_cfg.MagicNumber);
      m_trade.SetDeviationInPoints(m_cfg.MaxSlippagePoints);
      m_trade.SetTypeFillingBySymbol(m_symbol);
      m_trade.LogLevel(LOG_LEVEL_ERRORS);
      
      return true;
   }
   
   ulong LastTicket()  const { return m_lastTicket; }
   uint  LastRetcode() const { return m_lastRetcode; }
   string LastError()  const { return m_lastError; }
   
   //--- Market Buy
   bool Buy(const double lots, const double sl, const double tp, const string comment, ulong &ticketOut)
   {
      ticketOut = 0;
      if(m_cfg == NULL) return false;
      
      if(!ValidateStops(ORDER_TYPE_BUY, sl, tp))
      {
         m_lastError = "Stop levels invalid for BUY";
         return false;
      }
      
      m_sym.RefreshRates();
      double price = m_sym.Ask();
      
      bool ok = m_trade.Buy(lots, m_symbol, price, sl, tp, comment);
      m_lastRetcode = m_trade.ResultRetcode();
      m_lastError   = m_trade.ResultRetcodeDescription();
      
      if(ok)
      {
         m_lastTicket = m_trade.ResultOrder();
         // Prefer deal ticket / position
         if(m_trade.ResultDeal() > 0)
            m_lastTicket = m_trade.ResultDeal();
         ticketOut = FindPositionTicket(POSITION_TYPE_BUY, lots);
         return (ticketOut > 0);
      }
      
      // Retry once on requote / price changed
      if(m_lastRetcode == TRADE_RETCODE_REQUOTE || m_lastRetcode == TRADE_RETCODE_PRICE_CHANGED ||
         m_lastRetcode == TRADE_RETCODE_PRICE_OFF)
      {
         Sleep(100);
         m_sym.RefreshRates();
         price = m_sym.Ask();
         ok = m_trade.Buy(lots, m_symbol, price, sl, tp, comment);
         m_lastRetcode = m_trade.ResultRetcode();
         m_lastError   = m_trade.ResultRetcodeDescription();
         if(ok)
         {
            ticketOut = FindPositionTicket(POSITION_TYPE_BUY, lots);
            m_lastTicket = ticketOut;
            return (ticketOut > 0);
         }
      }
      
      return false;
   }
   
   //--- Market Sell
   bool Sell(const double lots, const double sl, const double tp, const string comment, ulong &ticketOut)
   {
      ticketOut = 0;
      if(m_cfg == NULL) return false;
      
      if(!ValidateStops(ORDER_TYPE_SELL, sl, tp))
      {
         m_lastError = "Stop levels invalid for SELL";
         return false;
      }
      
      m_sym.RefreshRates();
      double price = m_sym.Bid();
      
      bool ok = m_trade.Sell(lots, m_symbol, price, sl, tp, comment);
      m_lastRetcode = m_trade.ResultRetcode();
      m_lastError   = m_trade.ResultRetcodeDescription();
      
      if(ok)
      {
         ticketOut = FindPositionTicket(POSITION_TYPE_SELL, lots);
         m_lastTicket = ticketOut;
         return (ticketOut > 0);
      }
      
      if(m_lastRetcode == TRADE_RETCODE_REQUOTE || m_lastRetcode == TRADE_RETCODE_PRICE_CHANGED ||
         m_lastRetcode == TRADE_RETCODE_PRICE_OFF)
      {
         Sleep(100);
         m_sym.RefreshRates();
         price = m_sym.Bid();
         ok = m_trade.Sell(lots, m_symbol, price, sl, tp, comment);
         m_lastRetcode = m_trade.ResultRetcode();
         m_lastError   = m_trade.ResultRetcodeDescription();
         if(ok)
         {
            ticketOut = FindPositionTicket(POSITION_TYPE_SELL, lots);
            m_lastTicket = ticketOut;
            return (ticketOut > 0);
         }
      }
      
      return false;
   }
   
   //--- Modify SL/TP
   bool ModifyPosition(const ulong ticket, const double sl, const double tp)
   {
      if(!PositionSelectByTicket(ticket))
      {
         m_lastError = "Position not found";
         return false;
      }
      
      double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
      long   type      = PositionGetInteger(POSITION_TYPE);
      
      // Safety: never move SL to increase risk
      double curSL = PositionGetDouble(POSITION_SL);
      if(type == POSITION_TYPE_BUY)
      {
         if(sl > 0.0 && curSL > 0.0 && sl < curSL) // would widen risk
         {
            m_lastError = "Refusing to move BUY SL further away (risk increase)";
            return false;
         }
      }
      else
      {
         if(sl > 0.0 && curSL > 0.0 && sl > curSL)
         {
            m_lastError = "Refusing to move SELL SL further away (risk increase)";
            return false;
         }
      }
      
      bool ok = m_trade.PositionModify(ticket, sl, tp);
      m_lastRetcode = m_trade.ResultRetcode();
      m_lastError   = m_trade.ResultRetcodeDescription();
      return ok;
   }
   
   //--- Close full or partial
   bool ClosePosition(const ulong ticket, const double volume = 0.0)
   {
      if(!PositionSelectByTicket(ticket))
      {
         m_lastError = "Position not found for close";
         return false;
      }
      
      bool ok;
      if(volume <= 0.0)
         ok = m_trade.PositionClose(ticket);
      else
         ok = m_trade.PositionClosePartial(ticket, volume);
         
      m_lastRetcode = m_trade.ResultRetcode();
      m_lastError   = m_trade.ResultRetcodeDescription();
      
      // Verify
      if(ok && volume <= 0.0)
      {
         // Full close - position should be gone
         if(PositionSelectByTicket(ticket))
         {
            m_lastError = "Close reported success but position still exists";
            return false;
         }
      }
      return ok;
   }
   
   //--- Helpers
   bool ValidateStops(const ENUM_ORDER_TYPE type, const double sl, const double tp)
   {
      m_sym.Refresh();
      long stopsLevel = SymbolInfoInteger(m_symbol, SYMBOL_TRADE_STOPS_LEVEL);
      long freezeLevel= SymbolInfoInteger(m_symbol, SYMBOL_TRADE_FREEZE_LEVEL);
      double point    = m_sym.Point();
      if(point <= 0.0) return false;
      
      double minDist = (stopsLevel + freezeLevel) * point;
      if(minDist <= 0.0) minDist = point * 10; // fallback
      
      m_sym.RefreshRates();
      double price = (type == ORDER_TYPE_BUY) ? m_sym.Ask() : m_sym.Bid();
      
      if(sl > 0.0)
      {
         double dist = MathAbs(price - sl);
         if(dist < minDist) return false;
      }
      if(tp > 0.0)
      {
         double dist = MathAbs(price - tp);
         if(dist < minDist) return false;
      }
      return true;
   }
   
   ulong FindPositionTicket(const ENUM_POSITION_TYPE type, const double lots)
   {
      // Find most recent matching position for this magic/symbol
      datetime latest = 0;
      ulong    found  = 0;
      for(int i = PositionsTotal() - 1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if(ticket == 0) continue;
         if(PositionGetString(POSITION_SYMBOL) != m_symbol) continue;
         if((int)PositionGetInteger(POSITION_MAGIC) != m_cfg.MagicNumber) continue;
         if((ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE) != type) continue;
         
         datetime t = (datetime)PositionGetInteger(POSITION_TIME);
         if(t >= latest)
         {
            latest = t;
            found  = ticket;
         }
      }
      return found;
   }
   
   ENUM_ACCOUNT_MODE DetectAccountMode()
   {
      // Hedging if more than one position per symbol possible
      long mode = AccountInfoInteger(ACCOUNT_MARGIN_MODE);
      if(mode == ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
         return ACCOUNT_HEDGING;
      return ACCOUNT_NETTING;
   }
};

#endif
//+------------------------------------------------------------------+
