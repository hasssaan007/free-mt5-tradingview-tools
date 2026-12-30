# Opening Range Breakout: a strategy for TradingView (Pine Script v6)

Trades the first break of the opening range, once a day. The size comes from the money you risk, never more than the account can pay for.

![The opening range breakout on a chart](../../images/opening-range-breakout.webp)

*One of the good days. Of the Bitcoin trades we counted, 40% ended with a profit.*

**File:** [4xNeuron-Opening-Range-Breakout.pine](4xNeuron-Opening-Range-Breakout.pine) · **Guide:** [4xneuron.com](https://www.4xneuron.com/learn/opening-range-breakout-tradingview)

Use it on a chart of 1, 3, 5 or 15 minutes.

## The rules, as numbered in the code

1. The range is the high and the low of the first 15 minutes after the market opens.
2. Buy one tick above it, sell one tick below it: when the price touches it, or when a candle closes outside.
3. The stop loss is one tick behind the other side of the range, or in the middle of it.
4. The target is twice as far away as the stop. If you want, a part is taken off earlier and the stop then moves to the entry price.
5. The size: 1% of the account is lost at the stop, never more than the account can pay for.
6. One trade a day.
7. No new trade when 150 minutes have passed since the open.
8. Everything is closed five minutes before the market closes, also on a short day.
9. No trade on days you switched off, against the trend filter, when the range is too narrow or too wide, or when its first candle is missing.
10. Every order carries a message for an alert, as JSON or as text.

Markets to choose: New York, London, Frankfurt, Tokyo, India, or your own hours.

## Send the orders somewhere

Create an alert on the strategy and put only this into the message field:

```
{{strategy.order.alert_message}}
```

A buy then sends:

```json
{"key":"","symbol":"BTCUSDT","action":"buy","size":0.13543,"price":73835.50,"stop":73390.12,"target":74726.26}
```

Put a random word into **Your own key**, never a password, so that your receiver can refuse messages from strangers.

## What it did in three years

Start values, public 5-minute candles from Binance, 27 December 2023 to 26 December 2026. The average trade is measured in risks: +0.08 means 8 dollars when you risk 100.

| | Bitcoin | Gold (PAXG token) |
|---|---|---|
| Trades | 782 | 775 |
| Won | 40% | 42% |
| Average trade, no costs | +0.08 | +0.11 |
| Costs of 0.02% of the price | +0.05 | −0.03 |
| Costs of 0.05% | 0.00 | −0.23 |
| Costs of 0.1% | −0.09 | −0.57 |

Know your cost per trade before anything else. Stocks and index futures are not counted here.

## How it was checked

29 tests, one or more for every rule and option. A second, separate program counted the same rules and took the same trade on 775 of 775 days for Bitcoin and 759 of 759 for gold. The tests ran in the Pine Script engine of our own charts. **It has not run on TradingView's servers yet:** if you see an error there, please open an issue.
