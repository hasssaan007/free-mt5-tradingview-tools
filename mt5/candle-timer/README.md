# Candle Timer for MT5

An indicator that shows how long the current candle still runs, for this chart and two more timeframes, together with the spread. It never trades.

![Candle timer in MetaTrader 5, light chart](../../images/candle-timer-mt5.webp)

On a dark chart, with the spread above the limit:

![Candle timer in MetaTrader 5, dark chart](../../images/candle-timer-mt5-dark.webp)

**File:** [4xNeuron-Candle-Timer.mq5](4xNeuron-Candle-Timer.mq5) · **Guide and finished .ex5:** [4xneuron.com](https://www.4xneuron.com/learn/candle-timer-indicator-mt5)

## Why another one

Many timers move only when a new price arrives, so at night they stand still. Others ask the clock of your computer, which may be wrong. This one takes the server's time from each new price and adds the time that has passed since. When the time is over and no price has come yet, it says so instead of starting again.

## Settings

| Setting | Start value |
|---|---|
| Second and third timeframe | H1, H4 |
| Show the spread, red above a limit | On, no limit |
| Seconds before the candle ends for an alert, also on the phone | No alert |
| Corner, drag with the mouse, size, font, colours, panel, progress line | Upper right, by the chart's colours |

## How it was checked

17 tests in the test engine of our own charts: a whole candle second by second without a price, a late price, a weekend, February, the end of the year and the end of summer time. It compiles without errors or warnings.

On 1 January 2027 we ran it in MetaTrader 5 (build 6416) on a test symbol with a price every second. The time left was right to within one second. It kept counting when the prices stopped, said so when the candle was over, and went on with the next price. The alert opened, the spread turned red, and nothing was left on the chart afterwards. That terminal had no account, so the clock came from the test symbol.

It has not run in a broker's MT5 for weeks, so please report anything odd.
