//+------------------------------------------------------------------+
//|                                  UltimateMultiStrategyEA.mq5     |
//|          Ultimate Multi-Strategy Trading Engine                  |
//|          Native MQL5 - Non-AI / Non-ML                           |
//+------------------------------------------------------------------+
#property copyright "Ultimate Multi-Strategy EA"
#property link      ""
#property version   "1.00"
#property strict
#property description "Modular multi-strategy EA with regime detection, risk controls, and explainable decisions. DEMO-ONLY by default."

#include "../Include/Core/Defines.mqh"
#include "../Include/Core/Structures.mqh"
#include "../Include/Core/Config.mqh"
#include "../Include/Indicators/IndicatorManager.mqh"
#include "../Include/Engines/MarketRegime.mqh"
#include "../Include/Engines/RiskManager.mqh"
#include "../Include/Engines/ExecutionEngine.mqh"
#include "../Include/Engines/PositionManager.mqh"
#include "../Include/Engines/StrategyManager.mqh"
#include "../Include/Utils/Logger.mqh"
#include "../Include/Utils/Dashboard.mqh"

//+------------------------------------------------------------------+
//| INPUTS                                                           |
//+------------------------------------------------------------------+
input group "=== SAFETY (CRITICAL) ==="
input bool               InpAllowLiveTrading     = false;          // Allow Live Account Trading (default OFF)
input bool               InpDemoOnlyMode         = true;           // Force Demo-Only Mode
input bool               InpEmergencyStop        = false;          // Global Emergency Stop

input group "=== CORE ==="
input string             InpSymbol               = "XAUUSD";       // Symbol (empty = chart)
input ENUM_TIMEFRAMES    InpTimeframe            = PERIOD_M5;      // Timeframe
input int                InpMagicNumber          = 20251202;       // Magic Number
input ENUM_OPERATING_MODE InpOperatingMode       = MODE_REGIME_BASED; // Operating Mode
input string             InpSingleStrategyId     = "";             // Single Strategy ID (if mode=Single)

input group "=== RISK ==="
input double             InpRiskPerTrade         = 0.25;           // Risk per Trade %
input double             InpMaxRiskPerTrade      = 0.50;           // Max Risk per Trade % (hard ceiling)
input double             InpMaxTotalOpenRisk     = 1.50;           // Max Total Open Risk %
input double             InpMaxDailyLoss         = 2.00;           // Max Daily Loss %
input int                InpMaxConsecutiveLosses = 5;              // Max Consecutive Losses
input int                InpMaxOpenPositions     = 3;              // Max Open Positions
input double             InpMaxLotSize           = 5.0;            // Max Lot Size
input int                InpMaxSpreadPoints      = 50;             // Max Spread (points)
input int                InpMaxSlippagePoints    = 30;             // Max Slippage (points)

input group "=== ENTRY / EXIT ==="
input int                InpMinConfirmations     = 2;              // Min Confirmations (strict mode)
input double             InpMinDecisionScore     = 0.55;           // Min Decision Score
input int                InpEntryCooldownBars    = 3;              // Entry Cooldown (bars)
input bool               InpUseATRStops          = true;           // Use ATR-based SL/TP
input double             InpATR_SL_Mult          = 1.5;            // ATR SL Multiplier
input double             InpATR_TP_Mult          = 2.5;            // ATR TP Multiplier
input double             InpMinRiskReward        = 1.5;            // Min Risk:Reward
input bool               InpUseTrailing          = true;           // Use Trailing Stop
input double             InpTrailingATR_Mult     = 1.2;            // Trailing ATR Mult
input bool               InpUseBreakEven         = true;           // Use Break-Even
input double             InpBreakEvenATR         = 1.0;            // Break-Even Trigger (ATR)
input bool               InpUsePartialTP         = true;           // Use Partial Take Profit
input double             InpPartialTP_ATR        = 1.5;            // Partial TP Trigger (ATR)
input double             InpPartialClosePct      = 50.0;           // Partial Close %
input int                InpMaxHoldingBars       = 48;             // Max Holding Bars (0=off)
input bool               InpExitOnOpposite       = true;           // Exit on Opposite Signal

input group "=== REGIME ==="
input int                InpADX_Period           = 14;
input double             InpADX_Strong           = 25.0;
input double             InpADX_Weak             = 18.0;
input int                InpATR_Period           = 14;
input int                InpATR_AvgPeriod        = 50;
input double             InpHighVolMult          = 1.5;
input double             InpLowVolMult           = 0.7;

input group "=== INDICATOR PERIODS ==="
input int                InpFastMA               = 8;
input int                InpMediumMA             = 21;
input int                InpSlowMA               = 55;
input int                InpRSI_Period           = 14;
input int                InpBB_Period            = 20;
input double             InpBB_Dev               = 2.0;

input group "=== STRATEGY ENABLES - TREND ==="
input bool               InpEnable_SMA_Cross     = true;
input bool               InpEnable_EMA_Cross     = true;
input bool               InpEnable_MultiEMA      = true;
input bool               InpEnable_MACD_Trend    = true;
input bool               InpEnable_ADX_Trend     = true;
input bool               InpEnable_Supertrend    = true;
input bool               InpEnable_PSAR          = true;
input bool               InpEnable_DonchianTrend = true;
input bool               InpEnable_LinReg        = true;

input group "=== STRATEGY ENABLES - MEAN REVERSION ==="
input bool               InpEnable_BB_Rev        = true;
input bool               InpEnable_RSI_Rev       = true;
input bool               InpEnable_Stoch_Rev     = true;
input bool               InpEnable_ZScore        = true;
input bool               InpEnable_VWAP_Rev      = true;

input group "=== STRATEGY ENABLES - BREAKOUT ==="
input bool               InpEnable_DonchianBO    = true;
input bool               InpEnable_PrevDayHL     = true;
input bool               InpEnable_BB_Squeeze    = true;
input bool               InpEnable_SessionBO     = true;

input group "=== STRATEGY ENABLES - PRICE ACTION / SMC ==="
input bool               InpEnable_PinBar        = true;
input bool               InpEnable_Engulfing     = true;
input bool               InpEnable_InsideBar     = true;
input bool               InpEnable_BOS_CHoCH     = true;
input bool               InpEnable_FVG           = true;

input group "=== STRATEGY ENABLES - MOMENTUM ==="
input bool               InpEnable_RSI_Mom       = true;
input bool               InpEnable_MACD_Mom      = true;

input group "=== UI / LOGGING ==="
input bool               InpEnableDashboard      = true;
input bool               InpEnableCSVLog         = true;
input int                InpDashboardX           = 20;
input int                InpDashboardY           = 30;

//+------------------------------------------------------------------+
//| Globals                                                          |
//+------------------------------------------------------------------+
CConfig              g_cfg;
CIndicatorManager    g_ind;
CMarketRegime        g_regime;
CRiskManager         g_risk;
CExecutionEngine     g_exec;
CPositionManager     g_posMan;
CStrategyManager     g_stratMan;
CLogger              g_log;
CDashboard           g_dash;

string               g_symbol;
ENUM_TIMEFRAMES      g_tf;
datetime             g_lastBarTime = 0;
bool                 g_initialized = false;
TradeDecision        g_lastDecision;

//+------------------------------------------------------------------+
//| Expert initialization                                             |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- Symbol / TF
   g_symbol = (InpSymbol == "" || InpSymbol == NULL) ? _Symbol : InpSymbol;
   g_tf     = (InpTimeframe == PERIOD_CURRENT) ? (ENUM_TIMEFRAMES)_Period : InpTimeframe;
   
   //--- Populate config from inputs
   g_cfg.Symbol                 = g_symbol;
   g_cfg.Timeframe              = g_tf;
   g_cfg.MagicNumber            = InpMagicNumber;
   g_cfg.AllowLiveTrading       = InpAllowLiveTrading;
   g_cfg.IsDemoOnlyMode         = InpDemoOnlyMode;
   g_cfg.EmergencyStop          = InpEmergencyStop;
   g_cfg.OperatingMode          = InpOperatingMode;
   g_cfg.SingleStrategyId       = InpSingleStrategyId;
   
   g_cfg.RiskPerTradePercent    = InpRiskPerTrade;
   g_cfg.MaxRiskPerTradePercent = InpMaxRiskPerTrade;
   g_cfg.MaxTotalOpenRiskPercent= InpMaxTotalOpenRisk;
   g_cfg.MaxDailyLossPercent    = InpMaxDailyLoss;
   g_cfg.MaxConsecutiveLosses   = InpMaxConsecutiveLosses;
   g_cfg.MaxOpenPositions       = InpMaxOpenPositions;
   g_cfg.MaxLotSize             = InpMaxLotSize;
   g_cfg.MaxSpreadPoints        = InpMaxSpreadPoints;
   g_cfg.MaxSlippagePoints      = InpMaxSlippagePoints;
   
   g_cfg.MinConfirmations       = InpMinConfirmations;
   g_cfg.MinDecisionScore       = InpMinDecisionScore;
   g_cfg.EntryCooldownBars      = InpEntryCooldownBars;
   g_cfg.UseATRStops            = InpUseATRStops;
   g_cfg.ATR_SL_Multiplier      = InpATR_SL_Mult;
   g_cfg.ATR_TP_Multiplier      = InpATR_TP_Mult;
   g_cfg.MinRiskReward          = InpMinRiskReward;
   g_cfg.UseTrailingStop        = InpUseTrailing;
   g_cfg.TrailingATR_Multiplier = InpTrailingATR_Mult;
   g_cfg.UseBreakEven           = InpUseBreakEven;
   g_cfg.BreakEvenATR_Trigger   = InpBreakEvenATR;
   g_cfg.UsePartialTP           = InpUsePartialTP;
   g_cfg.PartialTP_Percent      = InpPartialTP_ATR;
   g_cfg.PartialTP_ClosePercent = InpPartialClosePct;
   g_cfg.MaxHoldingBars         = InpMaxHoldingBars;
   g_cfg.ExitOnOppositeSignal   = InpExitOnOpposite;
   
   g_cfg.ADX_Period             = InpADX_Period;
   g_cfg.ADX_StrongTrend        = InpADX_Strong;
   g_cfg.ADX_WeakTrend          = InpADX_Weak;
   g_cfg.ATR_Period             = InpATR_Period;
   g_cfg.ATR_AvgPeriod          = InpATR_AvgPeriod;
   g_cfg.HighVolMultiplier      = InpHighVolMult;
   g_cfg.LowVolMultiplier       = InpLowVolMult;
   
   g_cfg.FastMA_Period          = InpFastMA;
   g_cfg.MediumMA_Period        = InpMediumMA;
   g_cfg.SlowMA_Period          = InpSlowMA;
   g_cfg.RSI_Period             = InpRSI_Period;
   g_cfg.BB_Period              = InpBB_Period;
   g_cfg.BB_Deviation           = InpBB_Dev;
   
   g_cfg.Enable_SMA_Crossover      = InpEnable_SMA_Cross;
   g_cfg.Enable_EMA_Crossover      = InpEnable_EMA_Cross;
   g_cfg.Enable_MultiEMA_Alignment = InpEnable_MultiEMA;
   g_cfg.Enable_MACD_Trend         = InpEnable_MACD_Trend;
   g_cfg.Enable_ADX_Trend          = InpEnable_ADX_Trend;
   g_cfg.Enable_Supertrend         = InpEnable_Supertrend;
   g_cfg.Enable_ParabolicSAR       = InpEnable_PSAR;
   g_cfg.Enable_DonchianTrend      = InpEnable_DonchianTrend;
   g_cfg.Enable_LinearRegression   = InpEnable_LinReg;
   g_cfg.Enable_BollingerReversal  = InpEnable_BB_Rev;
   g_cfg.Enable_RSI_MeanReversion  = InpEnable_RSI_Rev;
   g_cfg.Enable_StochasticReversal = InpEnable_Stoch_Rev;
   g_cfg.Enable_ZScore_Reversion   = InpEnable_ZScore;
   g_cfg.Enable_VWAP_Reversion     = InpEnable_VWAP_Rev;
   g_cfg.Enable_DonchianBreakout   = InpEnable_DonchianBO;
   g_cfg.Enable_PrevDayHL_Breakout = InpEnable_PrevDayHL;
   g_cfg.Enable_BB_Squeeze         = InpEnable_BB_Squeeze;
   g_cfg.Enable_SessionBreakout    = InpEnable_SessionBO;
   g_cfg.Enable_PinBar             = InpEnable_PinBar;
   g_cfg.Enable_Engulfing          = InpEnable_Engulfing;
   g_cfg.Enable_InsideBar          = InpEnable_InsideBar;
   g_cfg.Enable_BOS_CHoCH          = InpEnable_BOS_CHoCH;
   g_cfg.Enable_FVG                = InpEnable_FVG;
   g_cfg.Enable_RSI_Momentum       = InpEnable_RSI_Mom;
   g_cfg.Enable_MACD_Momentum      = InpEnable_MACD_Mom;
   
   g_cfg.EnableDashboard           = InpEnableDashboard;
   g_cfg.EnableCSVLogging          = InpEnableCSVLog;
   g_cfg.DashboardX                = InpDashboardX;
   g_cfg.DashboardY                = InpDashboardY;
   
   g_cfg.Sanitize();
   g_lastDecision.Reset();
   
   //--- Safety banner
   if(AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_REAL)
   {
      if(!g_cfg.AllowLiveTrading || g_cfg.IsDemoOnlyMode)
      {
         Print("════════════════════════════════════════════════════════════");
         Print("  LIVE ACCOUNT DETECTED — TRADING DISABLED BY SAFETY LOCK");
         Print("  Set InpAllowLiveTrading=true AND InpDemoOnlyMode=false");
         Print("  only after thorough testing on demo.");
         Print("════════════════════════════════════════════════════════════");
      }
   }
   
   //--- Initialize modules
   if(!g_ind.Init(g_symbol, g_tf, g_cfg))
   {
      Print("Failed to initialize IndicatorManager");
      return INIT_FAILED;
   }
   
   g_regime.Bind(g_cfg, g_ind);
   g_risk.Bind(g_cfg, g_symbol);
   
   if(!g_exec.Init(g_cfg, g_symbol))
   {
      Print("Failed to initialize ExecutionEngine");
      return INIT_FAILED;
   }
   
   g_posMan.Bind(g_cfg, g_exec, g_ind, g_symbol);
   
   if(!g_stratMan.Init(g_cfg, g_ind, g_regime, g_symbol, g_tf))
   {
      Print("Failed to initialize StrategyManager");
      return INIT_FAILED;
   }
   
   g_log.Init(g_cfg);
   g_dash.Bind(g_cfg, g_regime);
   
   g_initialized = true;
   
   PrintFormat("%s v%s initialized on %s %s | Strategies: %s | Mode: %s | Risk: %.2f%%",
               EA_NAME, EA_VERSION, g_symbol, EnumToString(g_tf),
               g_stratMan.GetStatusText(), EnumToString(g_cfg.OperatingMode),
               g_cfg.RiskPerTradePercent);
   
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization                                          |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   g_dash.Remove();
   g_log.Close();
   g_ind.ReleaseAll();
   g_initialized = false;
   Print(EA_NAME, " deinitialized. Reason=", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   if(!g_initialized) return;
   
   //--- New bar filter (primary logic on new bar; management every tick)
   datetime curBar = iTime(g_symbol, g_tf, 0);
   bool isNewBar = (curBar != g_lastBarTime && curBar > 0);
   
   //--- Always manage open positions
   g_posMan.ManageAll();
   g_risk.UpdateState();
   
   //--- Build market snapshot
   MarketSnapshot snap;
   snap.Reset();
   snap.symbol    = g_symbol;
   snap.timeframe = g_tf;
   snap.time      = TimeCurrent();
   snap.bid       = SymbolInfoDouble(g_symbol, SYMBOL_BID);
   snap.ask       = SymbolInfoDouble(g_symbol, SYMBOL_ASK);
   double point   = SymbolInfoDouble(g_symbol, SYMBOL_POINT);
   if(point > 0) snap.spreadPoints = (snap.ask - snap.bid) / point;
   
   MqlRates rates[];
   ArraySetAsSeries(rates, true);
   if(CopyRates(g_symbol, g_tf, 0, 3, rates) >= 1)
   {
      snap.open  = rates[0].open;
      snap.high  = rates[0].high;
      snap.low   = rates[0].low;
      snap.close = rates[0].close;
      snap.tickVolume = (long)rates[0].tick_volume;
   }
   
   //--- Regime
   g_regime.Classify(snap);
   
   //--- Dashboard update every tick (light)
   RiskState riskState = g_risk.GetState();
   g_dash.Update(snap, g_lastDecision, riskState, g_stratMan.GetStatusText());
   
   if(!isNewBar) return;
   g_lastBarTime = curBar;
   
   //--- Full evaluation on new bar
   string reason;
   if(!g_risk.IsTradingAllowed(reason))
   {
      g_log.Info("Trading not allowed: " + reason);
      g_dash.Update(snap, g_lastDecision, g_risk.GetState(), g_stratMan.GetStatusText());
      return;
   }
   
   g_lastDecision = g_stratMan.EvaluateAll(snap);
   TradeDecision decision = g_lastDecision;
   
   //--- Log decision
   DecisionLog dlog;
   dlog.timestamp        = TimeCurrent();
   dlog.symbol           = g_symbol;
   dlog.timeframe        = g_tf;
   dlog.regime           = decision.regime;
   dlog.finalDirection   = decision.direction;
   dlog.decisionScore    = decision.score;
   dlog.sl               = decision.stopLoss;
   dlog.tp               = decision.takeProfit;
   dlog.riskPercent      = g_cfg.RiskPerTradePercent;
   dlog.spread           = snap.spreadPoints;
   dlog.notes            = decision.explanation;
   dlog.executionResult  = "EVALUATED";
   g_log.LogDecision(dlog);
   
   //--- Exit on opposite signal
   if(g_cfg.ExitOnOppositeSignal && decision.direction != SIGNAL_HOLD)
   {
      for(int i = PositionsTotal()-1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if(ticket == 0) continue;
         if(PositionGetString(POSITION_SYMBOL) != g_symbol) continue;
         if((int)PositionGetInteger(POSITION_MAGIC) != g_cfg.MagicNumber) continue;
         
         long ptype = PositionGetInteger(POSITION_TYPE);
         if((decision.direction == SIGNAL_SELL && ptype == POSITION_TYPE_BUY) ||
            (decision.direction == SIGNAL_BUY  && ptype == POSITION_TYPE_SELL))
         {
            g_exec.ClosePosition(ticket);
            g_log.Info(StringFormat("Closed ticket %d on opposite signal", ticket));
         }
      }
   }
   
   //--- Execute if allowed
   if(decision.allowTrade && decision.direction != SIGNAL_HOLD)
   {
      // Avoid duplicate entries same direction if already in position
      int sameDir = 0;
      for(int i = PositionsTotal()-1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if(ticket == 0) continue;
         if(PositionGetString(POSITION_SYMBOL) != g_symbol) continue;
         if((int)PositionGetInteger(POSITION_MAGIC) != g_cfg.MagicNumber) continue;
         long ptype = PositionGetInteger(POSITION_TYPE);
         if((decision.direction == SIGNAL_BUY && ptype == POSITION_TYPE_BUY) ||
            (decision.direction == SIGNAL_SELL && ptype == POSITION_TYPE_SELL))
            sameDir++;
      }
      if(sameDir > 0)
      {
         g_log.Info("Already have position in same direction - skip entry");
         g_dash.Update(snap, decision, g_risk.GetState(), g_stratMan.GetStatusText());
         return;
      }
      
      double entry = decision.entryPrice;
      double sl    = decision.stopLoss;
      double tp    = decision.takeProfit;
      
      if(entry <= 0.0)
         entry = (decision.direction == SIGNAL_BUY) ? snap.ask : snap.bid;
      
      // Recalculate SL/TP with ATR if needed
      if(g_cfg.UseATRStops && snap.atr > 0.0)
      {
         if(sl <= 0.0 || tp <= 0.0)
         {
            double slDist = snap.atr * g_cfg.ATR_SL_Multiplier;
            double tpDist = snap.atr * g_cfg.ATR_TP_Multiplier;
            if(decision.direction == SIGNAL_BUY)
            {
               if(sl <= 0.0) sl = entry - slDist;
               if(tp <= 0.0) tp = entry + tpDist;
            }
            else
            {
               if(sl <= 0.0) sl = entry + slDist;
               if(tp <= 0.0) tp = entry - tpDist;
            }
         }
      }
      
      // Risk:Reward check
      double riskDist = MathAbs(entry - sl);
      double rewardDist = MathAbs(tp - entry);
      if(riskDist > 0.0 && (rewardDist / riskDist) < g_cfg.MinRiskReward)
      {
         // Adjust TP to meet minimum R:R
         if(decision.direction == SIGNAL_BUY)
            tp = entry + riskDist * g_cfg.MinRiskReward;
         else
            tp = entry - riskDist * g_cfg.MinRiskReward;
      }
      
      double lots = g_risk.CalculateLotSize(entry, sl);
      if(lots <= 0.0)
      {
         g_log.Warn("Lot size calculated as zero - risk or stop distance issue");
         g_dash.Update(snap, decision, g_risk.GetState(), g_stratMan.GetStatusText());
         return;
      }
      
      string comment = StringFormat("UMSE|%s|%.2f", decision.primaryStrategy, decision.score);
      ulong  ticket  = 0;
      bool   ok      = false;
      
      if(decision.direction == SIGNAL_BUY)
         ok = g_exec.Buy(lots, sl, tp, comment, ticket);
      else
         ok = g_exec.Sell(lots, sl, tp, comment, ticket);
      
      dlog.lotSize         = lots;
      dlog.executionResult = ok ? "FILLED" : ("REJECTED:" + g_exec.LastError());
      dlog.retcode         = g_exec.LastRetcode();
      dlog.ticket          = ticket;
      g_log.LogDecision(dlog);
      
      if(ok && ticket > 0)
      {
         g_posMan.RegisterNewPosition(ticket, decision.primaryStrategy, decision.regime);
         g_log.Info(StringFormat("Opened %s ticket=%d lots=%.2f SL=%.5f TP=%.5f",
                     decision.direction==SIGNAL_BUY ? "BUY" : "SELL", ticket, lots, sl, tp));
      }
      else
      {
         g_log.Error(StringFormat("Execution failed: %s (retcode %d)", g_exec.LastError(), g_exec.LastRetcode()));
      }
   }
   
   g_dash.Update(snap, decision, g_risk.GetState(), g_stratMan.GetStatusText());
}

//+------------------------------------------------------------------+
//| Trade transaction handler (for performance tracking)             |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction& trans,
                        const MqlTradeRequest& request,
                        const MqlTradeResult& result)
{
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD) return;
   
   ulong deal = trans.deal;
   if(deal == 0) return;
   if(!HistoryDealSelect(deal)) return;
   
   long magic = HistoryDealGetInteger(deal, DEAL_MAGIC);
   if(magic != g_cfg.MagicNumber) return;
   
   string sym = HistoryDealGetString(deal, DEAL_SYMBOL);
   if(sym != g_symbol) return;
   
   double profit = HistoryDealGetDouble(deal, DEAL_PROFIT) +
                   HistoryDealGetDouble(deal, DEAL_SWAP) +
                   HistoryDealGetDouble(deal, DEAL_COMMISSION);
                   
   long entry = HistoryDealGetInteger(deal, DEAL_ENTRY);
   if(entry == DEAL_ENTRY_OUT || entry == DEAL_ENTRY_OUT_BY)
   {
      bool isWin = (profit > 0.0);
      g_risk.RegisterTradeResult(isWin, profit);
      // Strategy ID recovery from comment would go here; simplified
      g_log.Info(StringFormat("Deal closed: profit=%.2f (%s)", profit, isWin ? "WIN" : "LOSS"));
   }
}

//+------------------------------------------------------------------+
