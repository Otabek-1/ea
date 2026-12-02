//+------------------------------------------------------------------+
//|                                          IndicatorManager.mqh    |
//|          Centralized indicator handle management                 |
//+------------------------------------------------------------------+
#ifndef ULTIMATE_INDICATOR_MANAGER_MQH
#define ULTIMATE_INDICATOR_MANAGER_MQH

#include "../Core/Defines.mqh"
#include "../Core/Config.mqh"

class CIndicatorManager
{
private:
   string            m_symbol;
   ENUM_TIMEFRAMES   m_tf;
   CConfig          *m_cfg;
   
   // Handles
   int               h_atr;
   int               h_adx;
   int               h_rsi;
   int               h_bb;
   int               h_ema_fast;
   int               h_ema_medium;
   int               h_ema_slow;
   int               h_sma_fast;
   int               h_sma_slow;
   int               h_macd;
   int               h_stoch;
   int               h_sar;
   int               h_ichimoku;
   int               h_donchian_high;
   int               h_donchian_low;
   
   bool              m_initialized;
   
public:
   CIndicatorManager() : m_cfg(NULL), m_initialized(false),
                         h_atr(INVALID_HANDLE), h_adx(INVALID_HANDLE),
                         h_rsi(INVALID_HANDLE), h_bb(INVALID_HANDLE),
                         h_ema_fast(INVALID_HANDLE), h_ema_medium(INVALID_HANDLE),
                         h_ema_slow(INVALID_HANDLE), h_sma_fast(INVALID_HANDLE),
                         h_sma_slow(INVALID_HANDLE), h_macd(INVALID_HANDLE),
                         h_stoch(INVALID_HANDLE), h_sar(INVALID_HANDLE),
                         h_ichimoku(INVALID_HANDLE),
                         h_donchian_high(INVALID_HANDLE), h_donchian_low(INVALID_HANDLE) {}
   
   ~CIndicatorManager() { ReleaseAll(); }
   
   bool Init(const string symbol, const ENUM_TIMEFRAMES tf, CConfig &cfg)
   {
      m_symbol = symbol;
      m_tf     = tf;
      m_cfg    = GetPointer(cfg);
      
      ReleaseAll();
      
      h_atr = iATR(m_symbol, m_tf, m_cfg.ATR_Period);
      h_adx = iADX(m_symbol, m_tf, m_cfg.ADX_Period);
      h_rsi = iRSI(m_symbol, m_tf, m_cfg.RSI_Period, PRICE_CLOSE);
      h_bb  = iBands(m_symbol, m_tf, m_cfg.BB_Period, 0, m_cfg.BB_Deviation, PRICE_CLOSE);
      
      h_ema_fast   = iMA(m_symbol, m_tf, m_cfg.FastMA_Period,   0, MODE_EMA, PRICE_CLOSE);
      h_ema_medium = iMA(m_symbol, m_tf, m_cfg.MediumMA_Period, 0, MODE_EMA, PRICE_CLOSE);
      h_ema_slow   = iMA(m_symbol, m_tf, m_cfg.SlowMA_Period,   0, MODE_EMA, PRICE_CLOSE);
      
      h_sma_fast = iMA(m_symbol, m_tf, m_cfg.FastMA_Period, 0, MODE_SMA, PRICE_CLOSE);
      h_sma_slow = iMA(m_symbol, m_tf, m_cfg.SlowMA_Period, 0, MODE_SMA, PRICE_CLOSE);
      
      h_macd = iMACD(m_symbol, m_tf, m_cfg.MACD_Fast, m_cfg.MACD_Slow, m_cfg.MACD_Signal, PRICE_CLOSE);
      h_stoch = iStochastic(m_symbol, m_tf, m_cfg.Stoch_K, m_cfg.Stoch_D, m_cfg.Stoch_Slowing, MODE_SMA, STO_LOWHIGH);
      h_sar  = iSAR(m_symbol, m_tf, 0.02, 0.2);
      
      // Ichimoku default: 9, 26, 52
      h_ichimoku = iIchimoku(m_symbol, m_tf, 9, 26, 52);
      
      // Donchian via Price Series (we compute manually for flexibility)
      // Handles set to valid placeholder; actual calc in strategies
      
      if(h_atr == INVALID_HANDLE || h_adx == INVALID_HANDLE || h_rsi == INVALID_HANDLE ||
         h_bb == INVALID_HANDLE || h_ema_fast == INVALID_HANDLE || h_macd == INVALID_HANDLE)
      {
         Print("CIndicatorManager: Failed to create one or more indicator handles");
         return false;
      }
      
      m_initialized = true;
      return true;
   }
   
   void ReleaseAll()
   {
      if(h_atr != INVALID_HANDLE) { IndicatorRelease(h_atr); h_atr = INVALID_HANDLE; }
      if(h_adx != INVALID_HANDLE) { IndicatorRelease(h_adx); h_adx = INVALID_HANDLE; }
      if(h_rsi != INVALID_HANDLE) { IndicatorRelease(h_rsi); h_rsi = INVALID_HANDLE; }
      if(h_bb  != INVALID_HANDLE) { IndicatorRelease(h_bb);  h_bb  = INVALID_HANDLE; }
      if(h_ema_fast   != INVALID_HANDLE) { IndicatorRelease(h_ema_fast);   h_ema_fast   = INVALID_HANDLE; }
      if(h_ema_medium != INVALID_HANDLE) { IndicatorRelease(h_ema_medium); h_ema_medium = INVALID_HANDLE; }
      if(h_ema_slow   != INVALID_HANDLE) { IndicatorRelease(h_ema_slow);   h_ema_slow   = INVALID_HANDLE; }
      if(h_sma_fast   != INVALID_HANDLE) { IndicatorRelease(h_sma_fast);   h_sma_fast   = INVALID_HANDLE; }
      if(h_sma_slow   != INVALID_HANDLE) { IndicatorRelease(h_sma_slow);   h_sma_slow   = INVALID_HANDLE; }
      if(h_macd != INVALID_HANDLE) { IndicatorRelease(h_macd); h_macd = INVALID_HANDLE; }
      if(h_stoch != INVALID_HANDLE) { IndicatorRelease(h_stoch); h_stoch = INVALID_HANDLE; }
      if(h_sar  != INVALID_HANDLE) { IndicatorRelease(h_sar);  h_sar  = INVALID_HANDLE; }
      if(h_ichimoku != INVALID_HANDLE) { IndicatorRelease(h_ichimoku); h_ichimoku = INVALID_HANDLE; }
      m_initialized = false;
   }
   
   bool IsReady() const { return m_initialized; }
   
   //--- Safe copy helpers
   bool GetATR(const int idx, double &value)
   {
      double buf[];
      if(CopyBuffer(h_atr, 0, idx, 1, buf) < 1) return false;
      value = buf[0];
      return true;
   }
   
   bool GetATRSeries(const int start, const int count, double &arr[])
   {
      ArraySetAsSeries(arr, true);
      return (CopyBuffer(h_atr, 0, start, count, arr) == count);
   }
   
   bool GetADX(const int idx, double &adx, double &plusDI, double &minusDI)
   {
      double b0[], b1[], b2[];
      if(CopyBuffer(h_adx, 0, idx, 1, b0) < 1) return false;
      if(CopyBuffer(h_adx, 1, idx, 1, b1) < 1) return false;
      if(CopyBuffer(h_adx, 2, idx, 1, b2) < 1) return false;
      adx = b0[0]; plusDI = b1[0]; minusDI = b2[0];
      return true;
   }
   
   bool GetRSI(const int idx, double &value)
   {
      double buf[];
      if(CopyBuffer(h_rsi, 0, idx, 1, buf) < 1) return false;
      value = buf[0];
      return true;
   }
   
   bool GetBands(const int idx, double &upper, double &middle, double &lower)
   {
      double u[], m[], l[];
      if(CopyBuffer(h_bb, 1, idx, 1, u) < 1) return false;
      if(CopyBuffer(h_bb, 0, idx, 1, m) < 1) return false;
      if(CopyBuffer(h_bb, 2, idx, 1, l) < 1) return false;
      upper = u[0]; middle = m[0]; lower = l[0];
      return true;
   }
   
   bool GetEMA(const int which, const int idx, double &value) // 0=fast,1=med,2=slow
   {
      int h = (which==0 ? h_ema_fast : (which==1 ? h_ema_medium : h_ema_slow));
      double buf[];
      if(CopyBuffer(h, 0, idx, 1, buf) < 1) return false;
      value = buf[0];
      return true;
   }
   
   bool GetSMA(const int which, const int idx, double &value) // 0=fast,1=slow
   {
      int h = (which==0 ? h_sma_fast : h_sma_slow);
      double buf[];
      if(CopyBuffer(h, 0, idx, 1, buf) < 1) return false;
      value = buf[0];
      return true;
   }
   
   bool GetMACD(const int idx, double &main, double &signal, double &hist)
   {
      double m[], s[];
      if(CopyBuffer(h_macd, 0, idx, 1, m) < 1) return false;
      if(CopyBuffer(h_macd, 1, idx, 1, s) < 1) return false;
      main = m[0]; signal = s[0]; hist = main - signal;
      return true;
   }
   
   bool GetStochastic(const int idx, double &k, double &d)
   {
      double kb[], db[];
      if(CopyBuffer(h_stoch, 0, idx, 1, kb) < 1) return false;
      if(CopyBuffer(h_stoch, 1, idx, 1, db) < 1) return false;
      k = kb[0]; d = db[0];
      return true;
   }
   
   bool GetSAR(const int idx, double &value)
   {
      double buf[];
      if(CopyBuffer(h_sar, 0, idx, 1, buf) < 1) return false;
      value = buf[0];
      return true;
   }
   
   bool GetIchimoku(const int idx, double &tenkan, double &kijun, double &spanA, double &spanB, double &chikou)
   {
      double t[], k[], sa[], sb[], c[];
      if(CopyBuffer(h_ichimoku, 0, idx, 1, t)  < 1) return false; // Tenkan
      if(CopyBuffer(h_ichimoku, 1, idx, 1, k)  < 1) return false; // Kijun
      if(CopyBuffer(h_ichimoku, 2, idx, 1, sa) < 1) return false; // Span A
      if(CopyBuffer(h_ichimoku, 3, idx, 1, sb) < 1) return false; // Span B
      if(CopyBuffer(h_ichimoku, 4, idx, 1, c)  < 1) return false; // Chikou
      tenkan = t[0]; kijun = k[0]; spanA = sa[0]; spanB = sb[0]; chikou = c[0];
      return true;
   }
   
   //--- Donchian Channel (manual)
   bool GetDonchian(const int period, const int idx, double &upper, double &lower)
   {
      double highs[], lows[];
      ArraySetAsSeries(highs, true);
      ArraySetAsSeries(lows, true);
      if(CopyHigh(m_symbol, m_tf, idx, period, highs) < period) return false;
      if(CopyLow (m_symbol, m_tf, idx, period, lows)  < period) return false;
      upper = highs[ArrayMaximum(highs)];
      lower = lows [ArrayMinimum(lows)];
      return true;
   }
   
   //--- Simple linear regression slope over last N bars of close
   bool GetLinRegSlope(const int period, const int idx, double &slope, double &intercept)
   {
      if(period < 3) return false;
      double closes[];
      ArraySetAsSeries(closes, true);
      if(CopyClose(m_symbol, m_tf, idx, period, closes) < period) return false;
      
      double sumX=0, sumY=0, sumXY=0, sumX2=0;
      for(int i=0; i<period; i++)
      {
         double x = (double)(period - 1 - i); // older = smaller x? or reverse
         // Better: x = 0 for oldest, period-1 for newest
         x = (double)i; // series: index 0 = newest
         // For slope of recent trend we treat index 0 (newest) as x=period-1
         x = (double)(period - 1 - i);
         sumX  += x;
         sumY  += closes[i];
         sumXY += x * closes[i];
         sumX2 += x * x;
      }
      double n = (double)period;
      double denom = n*sumX2 - sumX*sumX;
      if(MathAbs(denom) < 1e-10) return false;
      slope     = (n*sumXY - sumX*sumY) / denom;
      intercept = (sumY - slope*sumX) / n;
      return true;
   }
   
   //--- Rolling mean & std of close (for Z-score)
   bool GetMeanStd(const int period, const int idx, double &mean, double &std)
   {
      double closes[];
      ArraySetAsSeries(closes, true);
      if(CopyClose(m_symbol, m_tf, idx, period, closes) < period) return false;
      double sum=0;
      for(int i=0; i<period; i++) sum += closes[i];
      mean = sum / period;
      double var=0;
      for(int i=0; i<period; i++)
      {
         double d = closes[i] - mean;
         var += d*d;
      }
      std = MathSqrt(var / period);
      return true;
   }
};

#endif
//+------------------------------------------------------------------+
