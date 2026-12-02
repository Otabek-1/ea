//+------------------------------------------------------------------+
//|                                          PositionManager.mqh     |
//|          Dynamic position management (SL/TP/trailing/partial)    |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_POSITION_MANAGER_MQH
#define ULTIMATE_POSITION_MANAGER_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"
#include "ExecutionEngine.mqh"
#include "../Indicators/IndicatorManager.mqh"

class CPositionManager
{
private:
   CConfig            *m_cfg;
   CExecutionEngine   *m_exec;
   CIndicatorManager  *m_ind;
   string              m_symbol;
   ManagedPosition     m_positions[];
   
public:
   CPositionManager() : m_cfg(NULL), m_exec(NULL), m_ind(NULL) {}
   
   void Bind(CConfig &cfg, CExecutionEngine &exec, CIndicatorManager &ind, const string symbol)
   {
      m_cfg    = GetPointer(cfg);
      m_exec   = GetPointer(exec);
      m_ind    = GetPointer(ind);
      m_symbol = symbol;
   }
   
   void RegisterNewPosition(const ulong ticket, const string strategyId, const ENUM_MARKET_REGIME regime)
   {
      if(!PositionSelectByTicket(ticket)) return;
      
      int n = ArraySize(m_positions);
      ArrayResize(m_positions, n+1);
      m_positions[n].Reset();
      m_positions[n].ticket       = ticket;
      m_positions[n].symbol       = m_symbol;
      m_positions[n].type         = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      m_positions[n].volume       = PositionGetDouble(POSITION_VOLUME);
      m_positions[n].openPrice    = PositionGetDouble(POSITION_PRICE_OPEN);
      m_positions[n].currentSL    = PositionGetDouble(POSITION_SL);
      m_positions[n].currentTP    = PositionGetDouble(POSITION_TP);
      m_positions[n].initialSL    = m_positions[n].currentSL;
      m_positions[n].openTime     = (datetime)PositionGetInteger(POSITION_TIME);
      m_positions[n].strategyId   = strategyId;
      m_positions[n].entryRegime  = regime;
   }
   
   void ManageAll()
   {
      if(m_cfg == NULL || m_exec == NULL) return;
      
      // Sync with actual positions
      SyncPositions();
      
      double atr = 0.0;
      if(m_ind != NULL) m_ind.GetATR(1, atr);
      
      for(int i = ArraySize(m_positions) - 1; i >= 0; i--)
      {
         if(!PositionSelectByTicket(m_positions[i].ticket))
         {
            // Position closed externally
            ArrayRemove(m_positions, i, 1);
            continue;
         }
         
         ManageOne(m_positions[i], atr);
      }
   }
   
private:
   void SyncPositions()
   {
      // Remove closed
      for(int i = ArraySize(m_positions)-1; i >= 0; i--)
      {
         if(!PositionSelectByTicket(m_positions[i].ticket))
            ArrayRemove(m_positions, i, 1);
      }
      
      // Add any missing EA positions
      for(int i = PositionsTotal()-1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if(ticket == 0) continue;
         if(PositionGetString(POSITION_SYMBOL) != m_symbol) continue;
         if((int)PositionGetInteger(POSITION_MAGIC) != m_cfg.MagicNumber) continue;
         
         bool found = false;
         for(int j=0; j<ArraySize(m_positions); j++)
            if(m_positions[j].ticket == ticket) { found = true; break; }
         
         if(!found)
            RegisterNewPosition(ticket, "RECOVERED", REGIME_UNKNOWN);
      }
   }
   
   void ManageOne(ManagedPosition &pos, const double atr)
   {
      if(!PositionSelectByTicket(pos.ticket)) return;
      
      double openPrice = pos.openPrice;
      double volume    = PositionGetDouble(POSITION_VOLUME);
      double curSL     = PositionGetDouble(POSITION_SL);
      double curTP     = PositionGetDouble(POSITION_TP);
      double profit    = PositionGetDouble(POSITION_PROFIT);
      long   type      = PositionGetInteger(POSITION_TYPE);
      
      pos.currentSL = curSL;
      pos.volume    = volume;
      if(profit > pos.highestProfit) pos.highestProfit = profit;
      if(profit < pos.lowestProfit)  pos.lowestProfit  = profit;
      
      double bid = SymbolInfoDouble(m_symbol, SYMBOL_BID);
      double ask = SymbolInfoDouble(m_symbol, SYMBOL_ASK);
      double point = SymbolInfoDouble(m_symbol, SYMBOL_POINT);
      if(point <= 0.0) return;
      
      // 1. Time-based exit
      if(m_cfg.MaxHoldingBars > 0)
      {
         int barsHeld = Bars(m_symbol, m_cfg.Timeframe, pos.openTime, TimeCurrent());
         if(barsHeld >= m_cfg.MaxHoldingBars)
         {
            m_exec.ClosePosition(pos.ticket);
            return;
         }
      }
      
      // 2. Break-Even
      if(m_cfg.UseBreakEven && !pos.breakEvenSet && atr > 0.0)
      {
         double triggerDist = atr * m_cfg.BreakEvenATR_Trigger;
         bool triggered = false;
         double newSL = 0.0;
         
         if(type == POSITION_TYPE_BUY && (bid - openPrice) >= triggerDist)
         {
            newSL = openPrice + point * 2; // small lock
            if(curSL < newSL) triggered = true;
         }
         else if(type == POSITION_TYPE_SELL && (openPrice - ask) >= triggerDist)
         {
            newSL = openPrice - point * 2;
            if(curSL == 0.0 || curSL > newSL) triggered = true;
         }
         
         if(triggered)
         {
            if(m_exec.ModifyPosition(pos.ticket, newSL, curTP))
            {
               pos.breakEvenSet = true;
               pos.currentSL    = newSL;
            }
         }
      }
      
      // 3. Trailing Stop
      if(m_cfg.UseTrailingStop && atr > 0.0)
      {
         double trailDist = atr * m_cfg.TrailingATR_Multiplier;
         double newSL = 0.0;
         bool   doTrail = false;
         
         if(type == POSITION_TYPE_BUY)
         {
            newSL = bid - trailDist;
            if(newSL > curSL && newSL < bid)
            {
               // Only tighten
               if(curSL == 0.0 || newSL > curSL) doTrail = true;
            }
         }
         else
         {
            newSL = ask + trailDist;
            if((curSL == 0.0 || newSL < curSL) && newSL > ask)
               doTrail = true;
         }
         
         if(doTrail)
         {
            if(m_exec.ModifyPosition(pos.ticket, newSL, curTP))
            {
               pos.trailingActive = true;
               pos.currentSL      = newSL;
            }
         }
      }
      
      // 4. Partial Take Profit
      if(m_cfg.UsePartialTP && pos.partialsTaken == 0 && atr > 0.0)
      {
         double partialDist = atr * m_cfg.PartialTP_Percent;
         bool hit = false;
         
         if(type == POSITION_TYPE_BUY && (bid - openPrice) >= partialDist)
            hit = true;
         else if(type == POSITION_TYPE_SELL && (openPrice - ask) >= partialDist)
            hit = true;
         
         if(hit)
         {
            double closeVol = NormalizeDouble(volume * m_cfg.PartialTP_ClosePercent / 100.0, 2);
            double minVol   = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MIN);
            if(closeVol >= minVol && (volume - closeVol) >= minVol)
            {
               if(m_exec.ClosePosition(pos.ticket, closeVol))
               {
                  pos.partialsTaken++;
                  // Move SL to break-even after partial
                  if(!pos.breakEvenSet)
                  {
                     double beSL = (type == POSITION_TYPE_BUY) ? openPrice + point*2 : openPrice - point*2;
                     m_exec.ModifyPosition(pos.ticket, beSL, curTP);
                     pos.breakEvenSet = true;
                  }
               }
            }
         }
      }
      
      // 5. Stagnant profitable position exit (simple momentum weakening)
      if(pos.highestProfit > 0.0 && atr > 0.0)
      {
         // If we gave back more than 50% of peak profit and still open
         if(profit < pos.highestProfit * 0.5 && profit > 0.0)
         {
            // Optional: close if holding long enough
            int barsHeld = Bars(m_symbol, m_cfg.Timeframe, pos.openTime, TimeCurrent());
            if(barsHeld > 6)
            {
               // Soft exit - only if configured via MaxHolding or opposite signal elsewhere
               // Here we just note; hard close can be enabled by user preference
            }
         }
      }
   }
   
public:
   int Count() const { return ArraySize(m_positions); }
   
   bool HasPositionForStrategy(const string strategyId) const
   {
      for(int i=0; i<ArraySize(m_positions); i++)
         if(m_positions[i].strategyId == strategyId) return true;
      return false;
   }
};

#endif
//+------------------------------------------------------------------+
