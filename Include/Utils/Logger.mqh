//+------------------------------------------------------------------+
//|                                                    Logger.mqh    |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_LOGGER_MQH
#define ULTIMATE_LOGGER_MQH

#include "../Core/Defines.mqh"
#include "../Core/Structures.mqh"
#include "../Core/Config.mqh"

class CLogger
{
private:
   CConfig  *m_cfg;
   int       m_fileHandle;
   string    m_filename;
   bool      m_headerWritten;
   
public:
   CLogger() : m_cfg(NULL), m_fileHandle(INVALID_HANDLE), m_headerWritten(false) {}
   
   ~CLogger() { Close(); }
   
   bool Init(CConfig &cfg)
   {
      m_cfg = GetPointer(cfg);
      if(!m_cfg.EnableCSVLogging) return true;
      
      string dir = m_cfg.LogDirectory;
      // FilesOpen will create relative to MQL5/Files
      MqlDateTime dt;
      TimeToStruct(TimeCurrent(), dt);
      m_filename = StringFormat("%s_decisions_%04d%02d%02d.csv",
                                dir, dt.year, dt.mon, dt.day);
      
      m_fileHandle = FileOpen(m_filename, FILE_WRITE|FILE_READ|FILE_CSV|FILE_ANSI|FILE_SHARE_READ|FILE_SHARE_WRITE, ',');
      if(m_fileHandle == INVALID_HANDLE)
      {
         Print("CLogger: Cannot open log file ", m_filename, " err=", GetLastError());
         return false;
      }
      
      // Check if empty -> write header
      if(FileSize(m_fileHandle) == 0)
      {
         FileWrite(m_fileHandle,
            "Timestamp","Symbol","Timeframe","Regime",
            "ActiveStrategies","IndividualSignals","Conflicts",
            "FinalDirection","DecisionScore","Entry","SL","TP",
            "RiskPercent","LotSize","Spread","ExecResult","Retcode",
            "Ticket","ExitReason","RealizedPnL","Commission","Swap","Notes");
         m_headerWritten = true;
      }
      FileSeek(m_fileHandle, 0, SEEK_END);
      return true;
   }
   
   void Close()
   {
      if(m_fileHandle != INVALID_HANDLE)
      {
         FileClose(m_fileHandle);
         m_fileHandle = INVALID_HANDLE;
      }
   }
   
   void LogDecision(const DecisionLog &log)
   {
      // Always print concise journal message
      string dirStr = log.finalDirection==SIGNAL_BUY ? "BUY" : (log.finalDirection==SIGNAL_SELL ? "SELL" : "HOLD");
      PrintFormat("[DECISION] %s %s Score=%.3f Regime=%d Entry=%.5f SL=%.5f TP=%.5f | %s",
                  log.symbol, dirStr, log.decisionScore, (int)log.regime,
                  log.sl > 0 ? log.sl : 0, log.sl, log.tp, log.notes);
      
      if(m_fileHandle == INVALID_HANDLE || m_cfg == NULL || !m_cfg.EnableCSVLogging) return;
      
      FileWrite(m_fileHandle,
         TimeToString(log.timestamp, TIME_DATE|TIME_SECONDS),
         log.symbol,
         EnumToString(log.timeframe),
         IntegerToString((int)log.regime),
         log.activeStrategies,
         log.individualSignals,
         log.conflictingSignals,
         dirStr,
         DoubleToString(log.decisionScore, 4),
         DoubleToString(log.sl, 5),   // placeholder mapping; real fields below
         DoubleToString(log.sl, 5),
         DoubleToString(log.tp, 5),
         DoubleToString(log.riskPercent, 3),
         DoubleToString(log.lotSize, 2),
         DoubleToString(log.spread, 1),
         log.executionResult,
         IntegerToString(log.retcode),
         IntegerToString(log.ticket),
         IntegerToString((int)log.exitReason),
         DoubleToString(log.realizedPnL, 2),
         DoubleToString(log.commission, 2),
         DoubleToString(log.swap, 2),
         log.notes);
      FileFlush(m_fileHandle);
   }
   
   void Info(const string msg)  { Print("[INFO] ", msg); }
   void Warn(const string msg)  { Print("[WARN] ", msg); }
   void Error(const string msg) { Print("[ERROR] ", msg); }
};

#endif
//+------------------------------------------------------------------+
