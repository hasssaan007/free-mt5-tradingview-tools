# Lot Size Calculator for MT5

An indicator that turns your risk into lots. Drag the red line to your stop: it shows the lots for 1% risk, or any risk you choose. It never trades.

![The lot size panel on a chart: buy 4.10 lots, 1% risk, the stop as a red line](../../images/lot-size-panel.webp)

**File:** [4xNeuron-Lot-Size.mq5](4xNeuron-Lot-Size.mq5) · **Guide and finished .ex5:** [4xneuron.com](https://www.4xneuron.com/learn/mt5-lot-size-calculator)

## The rules, as numbered in the code

1. You say how much you may lose: in percent or as a sum.
2. You drag the red line to your stop. The entry is the price of now, or a blue line of its own for a pending order.
3. Stop below the entry = buy. Stop above it = sell.
4. The loss of one lot is worked out in two ways, from the contract and from the broker's tick value. If they differ, the larger loss counts and the panel says so.
5. The lots are always rounded down, so you never risk more than you said.
6. If the smallest lot is already too much, it says so and names the loss.
7. The spread is always in it, your commission if you enter it.
8. The green line shows where the target is, and what it pays.
9. What it cannot work out for sure, it does not show.
10. It never trades, and it takes its lines away when you remove it.

## Why it calculates twice

MQL5 does not allow `OrderCalcProfit()` in indicators, so an indicator has to work out the loss itself. The usual way is the tick value alone. If a broker reports a wrong one, the lots are wrong too. This one also uses the contract size, which is exact when the profit is paid in the currency of the account, and compares the two.

## Settings

| Setting | Start value |
|---|---|
| Risk counted from | Balance (or equity, your own amount, a fixed sum) |
| Risk, step of the − and + keys | 1%, 0.25% |
| Commission for one lot, open and close together | 0 |
| Own line for the entry | Off, also a key on the panel |
| Target | 2 times the risk, 0 = none |
| Corner, size, font, colours | Upper left. Drag the panel with the mouse |

## How it was checked

17 tests in the test engine of our own charts, among them 3,000 random stops on six markets against a separate count: the same lots, never above the risk, and one lot step more would have been too much. It compiles without errors or warnings. **It has not run at a broker yet**, so compare the first result by hand and please report anything odd.

It does not check the margin, and it does not add up trades that are already open.
