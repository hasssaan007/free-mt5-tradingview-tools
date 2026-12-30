# Free tools for MetaTrader 5 and TradingView

Five small tools with their full source code: a lot size calculator, a candle timer, a script that closes trades, a London breakout robot and an opening range breakout strategy. Free to use, to change and to pass on.

Every tool follows the same idea: **the rules are written first, each rule has a number, and the number stands in the code where the rule is carried out.** So you can read what a tool does before you run it, and change one rule without guessing.

| Tool | For | What it does |
|---|---|---|
| [Lot Size Calculator](mt5/lot-size) | MT5 indicator | Drag a line to your stop and see the lots for your risk in percent, with the spread counted |
| [Candle Timer](mt5/candle-timer) | MT5 indicator | Time left in the candle on up to three timeframes, and the spread. Counts on when no price comes in |
| [Close Trades](mt5/close-trades) | MT5 script | Closes all trades, only the winners or only the losers, and tells you what is still open |
| [London Breakout](mt5/london-breakout) | MT5 Expert Advisor | Trades the first break of the night range, once a day, with the lot size worked out from your risk |
| [Opening Range Breakout](tradingview/opening-range-breakout) | TradingView strategy, Pine Script v6 | Trades the first break after the market opens, with 36 settings and alert messages as JSON |

![The lot size calculator on a 15-minute chart](images/lot-size-panel.webp)

## Install a tool in MetaTrader 5

1. In MT5 open **File → Open Data Folder**, then **MQL5**.
2. Copy the `.mq5` file into **Indicators**, **Scripts** or **Experts**.
3. Open it in MetaEditor (F4) and press **Compile** (F7).
4. Back in MT5, right-click in the **Navigator**, choose **Refresh**, and drag the tool onto a chart.

You would rather have the finished `.ex5` file? Each tool's page on [4xneuron.com](https://www.4xneuron.com/learn) has it, without an account. With pictures: [install an indicator](https://www.4xneuron.com/learn/how-to-install-an-indicator-in-mt5) · [install an Expert Advisor](https://www.4xneuron.com/learn/how-to-install-an-expert-advisor-in-mt5).

## Install a tool in TradingView

Open a chart, open the **Pine Editor**, paste the `.pine` file and press **Add to chart**.

## What we do not promise

The two breakout tools are examples of clean order handling, not finished systems. We counted both on years of real candles, and we publish the result: **after normal trading costs little or nothing was left, and on gold it was a loss.** The figures are on each tool's page. A backtest shows the past. Try everything on a demo account first, with your own broker's prices and costs.

Trading with leverage can lose you money quickly. Nothing here is advice.

## Questions, errors, ideas

Open an [issue](../../issues). If a tool behaves differently at your broker, please write the symbol, the timeframe, the settings and what you saw. That is the most useful thing you can send.

## More that is free

- [MT5 backtest and history report analyzer](https://www.4xneuron.com/tools/mt5-report-analyzer): open the HTML report of a robot and see what is behind the profit curve
- [MT5 tax year report](https://www.4xneuron.com/tools/mt5-tax-report): one tax year out of an MT5 history file, as PDF or CSV
- [Lot size calculator in the browser](https://www.4xneuron.com/lot-size-calculator)
- [Free trading journals compared](https://www.4xneuron.com/compare/free-trading-journals), our own included
- [Pine Script to MQL5](https://www.4xneuron.com/learn/pine-script-to-mql5) and [a template for describing your own robot](https://www.4xneuron.com/learn/ea-specification-template)

Made by [4xNeuron](https://www.4xneuron.com).

## Licence

[MIT](LICENSE). MetaTrader is a trademark of MetaQuotes Ltd. TradingView and Pine Script are trademarks of TradingView, Inc. This project is not connected with either company.
