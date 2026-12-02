# Ultimate Multi-Strategy Trading Engine (MQL5)

Professional-grade, modular, explainable multi-strategy Expert Advisor written entirely in native MQL5.  
**No machine learning, no external DLLs, no Python, no AI APIs.**

Default instrument: **XAUUSD** | Default timeframe: **M5**

---

## Safety First

- **DEMO-ONLY by default**
- Live trading requires **two explicit switches**:
  - `InpAllowLiveTrading = true`
  - `InpDemoOnlyMode = false`
- Hard risk ceiling: **0.50%** per trade (cannot be exceeded)
- Default risk per trade: **0.25%**
- Daily loss lockout, consecutive loss lockout, emergency stop
- Never moves stop-loss in a way that increases original risk
- No martingale, no grid recovery, no uncontrolled position stacking

---

## Architecture

```
UltimateMultiStrategyEA/
├── Experts/
│   └── UltimateMultiStrategyEA.mq5          ← Main EA
├── Include/
│   ├── Core/
│   │   ├── Defines.mqh                      ← Enums, constants
│   │   ├── Structures.mqh                   ← Signal, Decision, Position, Risk structs
│   │   └── Config.mqh                       ← Runtime configuration class
│   ├── Indicators/
│   │   └── IndicatorManager.mqh             ← Centralized handle management + helpers
│   ├── Engines/
│   │   ├── MarketRegime.mqh                 ← Deterministic regime classifier
│   │   ├── RiskManager.mqh                  ← Position sizing & exposure controls
│   │   ├── ExecutionEngine.mqh              ← CTrade wrapper with validation & retry
│   │   ├── PositionManager.mqh              ← Trailing, BE, partials, time exits
│   │   └── StrategyManager.mqh              ← Registry + Decision Engine
│   ├── Strategies/
│   │   ├── StrategyBase.mqh                 ← Abstract interface
│   │   ├── Trend/TrendStrategies.mqh
│   │   ├── MeanReversion/MeanReversionStrategies.mqh
│   │   ├── Breakout/BreakoutStrategies.mqh
│   │   ├── PriceAction/PriceActionStrategies.mqh
│   │   ├── SMC/SMCStrategies.mqh
│   │   └── Momentum/MomentumStrategies.mqh
│   └── Utils/
│       ├── Logger.mqh                       ← CSV + Journal logging
│       └── Dashboard.mqh                    ← On-chart status panel
└── Logs/                                    ← CSV decision logs (runtime)
```

---

## Implemented Strategies

### Trend Following
| ID | Name | Notes |
|----|------|-------|
| SMA_CROSS | SMA Crossover | Fast/Slow SMA cross |
| EMA_CROSS | EMA Crossover | Fast/Slow EMA cross |
| MULTI_EMA | Multi EMA Alignment | 3-EMA stack + price filter |
| MACD_TREND | MACD Trend | Signal line cross |
| ADX_TREND | ADX Trend Strength | ADX + DI directional |
| SUPERTREND | Supertrend | ATR-based trailing band (simplified recursive) |
| PSAR | Parabolic SAR | Flip detection |
| DONCHIAN_TREND | Donchian Trend | Channel break continuation |
| LINREG_TREND | Linear Regression Trend | Normalized slope |

### Mean Reversion
| ID | Name | Notes |
|----|------|-------|
| BB_REV | Bollinger Reversal | Band touch + RSI filter |
| RSI_REV | RSI Mean Reversion | Oversold/overbought recovery |
| STOCH_REV | Stochastic Reversal | Cross in extreme zones |
| ZSCORE_REV | Z-Score Reversion | Rolling mean/std |
| VWAP_REV | VWAP Reversion | **Tick-volume proxy only** (not exchange VWAP) |

### Breakout
| ID | Name | Notes |
|----|------|-------|
| DONCHIAN_BO | Donchian Breakout | Pure channel break |
| PREV_DAY_HL | Prev Day H/L Breakout | Daily levels |
| BB_SQUEEZE | BB Squeeze Breakout | Width contraction → expansion |
| SESSION_BO | Session Breakout | London / NY open range |

### Price Action
| ID | Name | Notes |
|----|------|-------|
| PINBAR | Pin Bar | Wick-dominant rejection |
| ENGULFING | Engulfing Pattern | Full body engulf |
| INSIDE_BAR | Inside Bar | Mother-bar breakout |

### Smart Money Concepts (simplified, deterministic)
| ID | Name | Notes |
|----|------|-------|
| BOS_CHOCH | BOS / CHoCH | Swing high/low break (fractal approximation) |
| FVG | Fair Value Gap | 3-candle imbalance fill |

### Momentum
| ID | Name | Notes |
|----|------|-------|
| RSI_MOM | RSI Momentum | 50-line cross with strength |
| MACD_MOM | MACD Momentum | Histogram expansion |

---

## Explicitly Not Implemented / Limited

| Concept | Reason |
|---------|--------|
| True exchange Volume Profile / Market Profile / Footprint | Broker feed does not provide real traded volume or order-book depth. Only **tick volume** is used and clearly labelled. |
| Cumulative Volume Delta (real) | Requires true buy/sell volume or DOM – unavailable. |
| Full Order Blocks / Breaker / Mitigation Blocks | Require robust multi-timeframe swing structure engine; basic BOS/FVG provided instead. |
| ICT Silver Bullet / Judas Swing / SMT Divergence / Kill Zones (full) | Session proxies exist; full ICT 2022 model needs additional institutional reference data not available from standard MT5 feed. |
| Economic Calendar / NFP / FOMC filters | Requires external calendar data or MT5 calendar (implementation stubbed as regime NEWS_SENSITIVE heuristic only). |
| GARCH / Kalman Filter / Cointegration / Hurst (full) | Computationally heavier; Linear Regression & Z-Score provided as quantitative core. Hurst can be added later. |
| Heikin-Ashi Trend, Ichimoku (full signals), Turtle full system | Indicator handles exist for Ichimoku; full strategy modules can be enabled by extending existing pattern. |

Any strategy that cannot be computed correctly from available broker data is **not** faked.

---

## Operating Modes

1. **Single Strategy** – only the strategy named in `InpSingleStrategyId`
2. **Weighted Consensus** – family weights × regime compatibility × performance weight
3. **Regime-Based** (default) – prefers trend strategies in trends, mean-reversion in ranges, suppresses counter-trend in strong regimes
4. **Strict Confirmation** – requires `InpMinConfirmations` agreeing strategies
5. **Conservative** – higher score threshold + no conflicting signals allowed

---

## Risk & Position Management

- Fixed-fractional + ATR position sizing
- Hard ceiling 0.50% risk per trade
- ATR-based SL / TP with minimum R:R enforcement
- Break-even, ATR trailing, partial take-profit
- Maximum holding time
- Opposite-signal exit
- Daily loss lockout, consecutive loss lockout
- Spread / slippage / margin / lot-step validation
- Netting & hedging account detection

---

## Installation

1. Copy the entire `UltimateMultiStrategyEA` folder into your MetaTrader 5 `MQL5` directory (or copy `Experts` and `Include` contents into the corresponding folders).
2. Open MetaEditor → compile `UltimateMultiStrategyEA.mq5`.
3. Attach to an XAUUSD M5 chart (or any symbol/TF).
4. Leave `InpAllowLiveTrading = false` and `InpDemoOnlyMode = true` for all testing.
5. Run Strategy Tester with realistic spreads and variable spread modelling for gold.

---

## Compilation & Testing Notes

- This environment has **no MetaEditor / MQL5 compiler**. You must compile in MetaTrader 5.
- After compilation, run Strategy Tester on multiple periods (in-sample + out-of-sample).
- Do **not** optimise on the final untouched test window.
- No profitability is claimed. Results depend on broker feed, costs, and parameter choices.

---

## Logging

When `InpEnableCSVLog = true`, decision logs are written under  
`MQL5/Files/UltimateMultiStrategyEA/Logs/` (or the path configured).

Each decision records regime, individual strategy votes, conflicts, final score, SL/TP, execution result and retcode.

---

## Extending

1. Create a new class inheriting `CStrategyBase`.
2. Implement `Evaluate(const MarketSnapshot &snap)`.
3. Register it inside `CStrategyManager::Init` with an enable flag.
4. Add corresponding input and config field.

---

## Disclaimer

This software is for research and educational purposes.  
Past performance (including backtests) does not guarantee future results.  
Trading involves substantial risk of loss. Use only on demo until you fully understand every component.
