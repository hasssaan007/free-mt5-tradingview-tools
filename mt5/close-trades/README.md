# Close Trades: a script for MT5

Closes open trades in one go: all of them, only those in profit or only those in loss. It can work on every symbol or only on the symbol of the chart, and it can delete pending orders too. It never opens a trade.

**File:** [4xNeuron-Close-Trades.mq5](4xNeuron-Close-Trades.mq5) · **Guide and finished .ex5:** [4xneuron.com](https://www.4xneuron.com/learn/close-all-trades-mt5)

## What it does differently

- It makes its list once. A trade that turns from profit to loss while the script works stays on the list.
- It closes the oldest trade first, as accounts with the FIFO rule ask for.
- When the server refuses, it tries again, up to three rounds.
- At the end it says what is **still open** and what the broker answered.

## Settings

| Setting | Start value |
|---|---|
| Which trades: all, in profit, in loss | All |
| Only the symbol of this chart | No |
| Delete pending orders too | No |
| Ask before it starts | Yes |

**Algo Trading** has to be on. In MT5 you can give the script a hotkey: right-click it in the Navigator.

It was tested on simulated hedging and netting accounts. Try it on a demo account first, because every broker answers a little differently.
