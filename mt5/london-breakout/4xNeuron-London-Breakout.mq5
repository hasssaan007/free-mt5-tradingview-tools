//+------------------------------------------------------------------+
//|  4xNeuron London Breakout                                        |
//|  Free to use, to change and to pass on.                          |
//|  https://www.4xneuron.com/learn/london-breakout-ea-mt5           |
//|                                                                  |
//|  The rules, one by one (the numbers are used in the code below)  |
//|  1  The range is the high and the low of 00:00 to 08:00 London.  |
//|  2  At 08:00: a buy order just above, a sell order just below. |
//|  3  The stop is the other side of the range.                     |
//|  4  The target is as far from the range as the range is high.    |
//|  5  The lot size comes from the risk, always rounded down.       |
//|  6  One order opens, the other one is removed.                   |
//|  7  One trade a day, also after a restart of MetaTrader.         |
//|  8  Orders that did not open are removed at 12:00.               |
//|  9  A trade that is still open is closed at 17:00.               |
//| 10  No orders while the spread is too wide, and none at all when |
//|     the price has already left the range.                        |
//|                                                                  |
//|  An example of a finished order, not advice. In our own count of |
//|  784 days they left nothing to rely on after normal costs.       |
//|  Try it on a demo account.                                       |
//+------------------------------------------------------------------+
#property copyright   "4xNeuron"
#property link        "https://www.4xneuron.com/learn/london-breakout-ea-mt5"
#property version     "1.0"
#property description "Trades the first break of the night range after London opens. One trade a day."
#property description "An example with its source code, not advice. Try it on a demo account."

#include <Trade\Trade.mqh>

input group "Hours in London"
input int    InpRangeFrom   = 0;     // The range starts at
input int    InpRangeTo     = 8;     // The range ends, the orders are placed
input int    InpLastEntry   = 12;    // Orders that did not open are removed at
input int    InpCloseAt     = 17;    // An open trade is closed at
input int    InpBrokerAhead = 2;     // Your broker's clock is ahead of London by (hours)

input group "Trade"
input double InpRisk        = 1.0;   // Risk on one trade, in % of the balance
input double InpTarget      = 1.0;   // Target: how many times the range
input int    InpMaxSpread   = 20;    // No orders above this spread (points)
input int    InpMinRange    = 0;     // Smallest range (points), 0 = any
input int    InpMaxRange    = 0;     // Largest range (points), 0 = any

input group "Robot"
input long   InpMagic       = 80012; // The number that marks its trades

CTrade   trade;
datetime skippedDay = 0;             // the day we decided not to trade

//+------------------------------------------------------------------+
int OnInit(void)
{
   if(InpRangeFrom < 0 || InpRangeFrom >= InpRangeTo || InpRangeTo >= InpLastEntry || InpLastEntry > InpCloseAt || InpCloseAt > 23)
   {
      Print("The hours must follow each other: range, orders, last entry, close.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   if(InpRisk <= 0 || InpRisk > 10 || InpTarget <= 0)
   {
      Print("Risk must be above 0 and at most 10 percent, the target above 0.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetTypeFillingBySymbol(_Symbol);
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Everything the robot must know it reads from the account, so a   |
//| restart in the middle of the day changes nothing (rule 7).       |
//+------------------------------------------------------------------+
void OnTick(void)
{
   const datetime day  = LondonMidnight();
   const int      hour = (int)((TimeCurrent() - day) / 3600);

   ClosePositions(day, hour >= InpCloseAt);                          // rule 9

   if(hour < InpRangeTo || hour >= InpLastEntry) { RemoveOrders(); return; }   // rule 8
   if(OpenedToday(day))                          { RemoveOrders(); return; }   // rules 6 and 7
   if(CountOrders() > 0 || skippedDay == day)    return;

   PlaceOrders(day);
}

//--- midnight in London, written in the broker's time
datetime LondonMidnight(void)
{
   const datetime london = TimeCurrent() - InpBrokerAhead * 3600;
   return(london - london % 86400 + InpBrokerAhead * 3600);
}

//+------------------------------------------------------------------+
//| Rules 1 to 5 and 10                                              |
//+------------------------------------------------------------------+
void PlaceOrders(const datetime day)
{
   // rule 1: the range
   MqlRates night[];
   const int candles = CopyRates(_Symbol, PERIOD_M15, day + InpRangeFrom * 3600, day + InpRangeTo * 3600 - 1, night);
   if(candles < 2 * (InpRangeTo - InpRangeFrom)) return;             // half of them is missing: not loaded yet, or a holiday
   double high = night[0].high, low = night[0].low;
   for(int i = 1; i < candles; i++)
   {
      high = MathMax(high, night[i].high);
      low  = MathMin(low, night[i].low);
   }
   const double range  = high - low;
   const int    points = (int)MathRound(range / _Point);
   if(InpMinRange > 0 && points < InpMinRange) { Skip(day, "the range is too small"); return; }
   if(InpMaxRange > 0 && points > InpMaxRange) { Skip(day, "the range is too large"); return; }

   // rule 10: has the price left the range already?
   MqlRates since[];
   const int later = CopyRates(_Symbol, PERIOD_M15, day + InpRangeTo * 3600, TimeCurrent(), since);
   for(int i = 0; i < later; i++)
      if(since[i].high > high || since[i].low < low) { Skip(day, "the price has already left the range"); return; }

   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick)) return;
   const double spread = tick.ask - tick.bid;
   if(spread > InpMaxSpread * _Point + _Point / 2) return;           // rule 10: wait for the next price

   // The candles show the bid, but we buy at the ask. So every price at which we buy stands one spread higher,
   // and all four lines are met exactly when the candles meet them. A break is one tick beyond the range.
   const double tickSize   = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   const double buy        = RoundPrice(high + tickSize + spread);                       // rule 2
   const double sell       = RoundPrice(low - tickSize);
   const double buyStop    = RoundPrice(low);                                            // rule 3
   const double sellStop   = RoundPrice(high + spread);
   const double buyTarget  = RoundPrice(high + range * InpTarget);                       // rule 4
   const double sellTarget = RoundPrice(low - range * InpTarget + spread);
   if(range * InpTarget <= 2 * spread) { Skip(day, "the spread would eat the target"); return; }

   // Some brokers want a distance between the price and an order: wait until there is one.
   const double distance = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   if(buy - tick.ask <= distance || tick.bid - sell <= distance) return;

   const double lots = LotsForRisk(buy, buyStop);                                        // rule 5
   if(lots <= 0) { Skip(day, "the smallest lot is already more than your risk"); return; }
   double margin = 0;
   if(OrderCalcMargin(ORDER_TYPE_BUY, _Symbol, lots, buy, margin) && margin > AccountInfoDouble(ACCOUNT_MARGIN_FREE))
   {
      Skip(day, "not enough free margin for " + DoubleToString(lots, 2) + " lots");
      return;
   }

   // The orders carry their own end, in case MetaTrader is closed at noon.
   const bool     ends = (SymbolInfoInteger(_Symbol, SYMBOL_EXPIRATION_MODE) & SYMBOL_EXPIRATION_SPECIFIED) != 0;
   const datetime end  = ends ? day + InpLastEntry * 3600 : 0;
   const ENUM_ORDER_TYPE_TIME life = ends ? ORDER_TIME_SPECIFIED : ORDER_TIME_GTC;
   if(!trade.BuyStop(lots, buy, _Symbol, buyStop, buyTarget, life, end, "London breakout") ||
      !trade.SellStop(lots, sell, _Symbol, sellStop, sellTarget, life, end, "London breakout"))
   {
      const string why = trade.ResultRetcodeDescription();
      RemoveOrders();                                                // both or none
      Skip(day, "the broker refused an order: " + why);
      return;
   }
   PrintFormat("Range %s to %s, %s lots on each side.", DoubleToString(low, _Digits), DoubleToString(high, _Digits), DoubleToString(lots, 2));
}

//--- the lot size that loses InpRisk percent of the balance at the stop, rounded down
double LotsForRisk(const double entry, const double stop)
{
   double result = 0;                                                // what one lot loses, in the money of the account
   if(!OrderCalcProfit(ORDER_TYPE_BUY, _Symbol, 1.0, entry, stop, result) || result >= 0) return(0);
   const double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   const double lots = MathFloor(AccountInfoDouble(ACCOUNT_BALANCE) * InpRisk / 100 / -result / step + 1e-9) * step;
   if(lots < SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN)) return(0);
   return(NormalizeDouble(MathMin(lots, SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX)), 8));
}

double RoundPrice(const double price)
{
   const double tick = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   return(NormalizeDouble(tick > 0 ? MathRound(price / tick) * tick : price, _Digits));
}

//--- no trade today, and why
void Skip(const datetime day, const string why)
{
   skippedDay = day;
   Print("No trade today: ", why, ".");
}

//+------------------------------------------------------------------+
//| What is ours on the account                                      |
//+------------------------------------------------------------------+
bool IsOurOrder(const ulong ticket)
{
   return(ticket > 0 && OrderGetInteger(ORDER_MAGIC) == InpMagic && OrderGetString(ORDER_SYMBOL) == _Symbol);
}

int CountOrders(void)
{
   int n = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
      if(IsOurOrder(OrderGetTicket(i))) n++;
   return(n);
}

void RemoveOrders(void)
{
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      const ulong ticket = OrderGetTicket(i);
      if(IsOurOrder(ticket) && !trade.OrderDelete(ticket))
         Print("Could not remove order ", ticket, ": ", trade.ResultRetcodeDescription(), ". Trying again.");
   }
}

//--- rule 7: did one of our orders open a trade since midnight?
bool OpenedToday(const datetime day)
{
   if(!HistorySelect(day, TimeCurrent() + 86400)) return(true);      // not sure: better no trade than two
   for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
   {
      const ulong deal = HistoryDealGetTicket(i);
      if(deal > 0 && HistoryDealGetInteger(deal, DEAL_MAGIC) == InpMagic && HistoryDealGetString(deal, DEAL_SYMBOL) == _Symbol
         && HistoryDealGetInteger(deal, DEAL_ENTRY) == DEAL_ENTRY_IN) return(true);
   }
   return(false);
}

//--- rule 9: closes our trade when it is time, or when it is left over from another day
void ClosePositions(const datetime day, const bool late)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      const ulong ticket = PositionGetTicket(i);
      if(ticket == 0 || PositionGetInteger(POSITION_MAGIC) != InpMagic || PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if(!late && (datetime)PositionGetInteger(POSITION_TIME) >= day) continue;
      if(!trade.PositionClose(ticket))
         Print("Could not close trade ", ticket, ": ", trade.ResultRetcodeDescription(), ". Trying again.");
   }
}
//+------------------------------------------------------------------+
