# London Breakout: an Expert Advisor for MT5

Marks the high and the low of the night, places one order on each side at 08:00 London time, and closes everything by 17:00. One trade a day.

![One day of the London breakout robot](../../images/london-breakout-order.webp)

*One of the good days. Of the trades we counted, 31% ended at the stop.*

The same rules on EURUSD candles in MetaTrader 5, once to the target and once to the stop. We drew the lines for the explanation, the robot itself draws nothing:

![A day that reached the target](../../images/london-breakout-mt5-target.webp)

![A day that hit the stop](../../images/london-breakout-mt5-stop.webp)

**File:** [4xNeuron-London-Breakout.mq5](4xNeuron-London-Breakout.mq5) · **Guide and finished .ex5:** [4xneuron.com](https://www.4xneuron.com/learn/london-breakout-ea-mt5)

## The rules, as numbered in the code

1. The range is the high and the low of 00:00 to 08:00 London.
2. At 08:00: a buy order just above, a sell order just below.
3. The stop is the other side of the range.
4. The target is as far from the range as the range is high.
5. The lot size comes from the risk, always rounded down.
6. One order opens, the other one is removed.
7. One trade a day, also after a restart of MetaTrader.
8. Orders that did not open are removed at 12:00.
9. A trade that is still open is closed at 17:00.
10. No orders while the spread is too wide, and none at all when the price has already left the range.

## Set this first

**Your broker's clock ahead of London:** 2 hours at most forex brokers. In the weeks between the American and the European clock change it is often 3.

## What is left after costs

Counted on 784 days of public EURUSDT candles from Binance, about 670 trades:

| Spread | Average trade, as a share of the range |
|---|---|
| None | +0.09 |
| 1 pip | +0.04 |
| 2 pips | −0.01 |

Luck alone can move this average by about 0.07 in either direction. So the result is close to zero. Read this robot as an example of clean order handling, and as a start for your own rules.

## How it was checked

Compiled without errors or warnings. 14 tests on hedging and 14 on netting accounts, one or more for each rule. On 784 days it took the same trade as a separate count in 670 of 678 cases. All of this ran in the test engine of our own charts, **not on a broker's prices**. Test it in the MT5 Strategy Tester before anything else.
