//+------------------------------------------------------------------+
//|  4xNeuron Close Trades                                           |
//|  Free to use, to change and to pass on.                          |
//|  https://www.4xneuron.com/learn/close-all-trades-mt5             |
//|                                                                  |
//|  Closes open trades in one go: all of them, only the winners or  |
//|  only the losers, on every symbol or only on this chart's. It    |
//|  tries again when the broker says no, and tells you at the end   |
//|  what is still open. It never opens a trade.                     |
//+------------------------------------------------------------------+
#property copyright   "4xNeuron"
#property link        "https://www.4xneuron.com/learn/close-all-trades-mt5"
#property version     "1.0"
#property description "Closes open trades in one go and tells you what is still open."
#property script_show_inputs

#include <Trade\Trade.mqh>

enum ENUM_WHICH
{
   WHICH_ALL,       // All trades
   WHICH_WINNERS,   // Only trades in profit
   WHICH_LOSERS     // Only trades in loss
};

input ENUM_WHICH InpWhich      = WHICH_ALL;   // Which trades
input bool       InpThisSymbol = false;       // Only the symbol of this chart
input bool       InpPending    = false;       // Delete pending orders too
input bool       InpAsk        = true;        // Ask me before it starts

const int ROUNDS = 3;                         // how often it tries

//--- the selected position: is it one of those the user asked for?
bool WantPosition(void)
{
   if(InpThisSymbol && PositionGetString(POSITION_SYMBOL) != _Symbol) return(false);
   const double result = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
   if(InpWhich == WHICH_WINNERS) return(result > 0);
   if(InpWhich == WHICH_LOSERS)  return(result < 0);
   return(true);
}

//--- the tickets to close, oldest first, as FIFO accounts demand it
int FindPositions(ulong &list[])
{
   ArrayResize(list, 0);
   for(int i = 0; i < PositionsTotal(); i++)
   {
      const ulong ticket = PositionGetTicket(i);
      if(ticket == 0 || !WantPosition()) continue;
      const int n = ArraySize(list);
      ArrayResize(list, n + 1);
      list[n] = ticket;
   }
   ArraySort(list);
   return(ArraySize(list));
}

int FindOrders(ulong &list[])
{
   ArrayResize(list, 0);
   if(!InpPending) return(0);
   for(int i = 0; i < OrdersTotal(); i++)
   {
      const ulong ticket = OrderGetTicket(i);
      if(ticket == 0) continue;
      if(InpThisSymbol && OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      const int n = ArraySize(list);
      ArrayResize(list, n + 1);
      list[n] = ticket;
   }
   return(ArraySize(list));
}

void Say(const string text)
{
   Print(text);
   if(InpAsk) MessageBox(text, "4xNeuron Close Trades", MB_OK | MB_ICONINFORMATION);
}

void OnStart()
{
   ulong positions[], orders[];
   const int found = FindPositions(positions), pending = FindOrders(orders);
   if(found + pending == 0) { Say("Nothing to close."); return; }

   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) || !MQLInfoInteger(MQL_TRADE_ALLOWED))
   {
      Say("MetaTrader does not let scripts trade. Press Algo Trading in the toolbar, then start the script again.");
      return;
   }
   if(InpAsk)
   {
      string question = "Close " + IntegerToString(found) + " open trades";
      if(pending > 0) question += " and delete " + IntegerToString(pending) + " pending orders";
      if(MessageBox(question + "?", "4xNeuron Close Trades", MB_YESNO | MB_ICONQUESTION) != IDYES) return;
   }

   CTrade trade;
   trade.SetDeviationInPoints(50);
   string lastAnswer = "";

   //--- The list is made once. A trade that turns from profit to loss while the script works stays on it.
   for(int round = 0; round < ROUNDS && !IsStopped(); round++)
   {
      int left = 0;
      for(int i = 0; i < ArraySize(positions) && !IsStopped(); i++)
      {
         if(!PositionSelectByTicket(positions[i])) continue;       // closed already
         trade.SetTypeFillingBySymbol(PositionGetString(POSITION_SYMBOL));
         if(!trade.PositionClose(positions[i]) || trade.ResultRetcode() != TRADE_RETCODE_DONE)
         {
            lastAnswer = trade.ResultRetcodeDescription();
            left++;
         }
      }
      for(int i = 0; i < ArraySize(orders) && !IsStopped(); i++)
      {
         if(!OrderSelect(orders[i])) continue;                     // gone already
         if(!trade.OrderDelete(orders[i])) { lastAnswer = trade.ResultRetcodeDescription(); left++; }
      }
      if(left == 0) break;
      Sleep(500);
   }

   int openTrades = 0, openOrders = 0;
   for(int i = 0; i < ArraySize(positions); i++) if(PositionSelectByTicket(positions[i])) openTrades++;
   for(int i = 0; i < ArraySize(orders); i++)    if(OrderSelect(orders[i])) openOrders++;

   string text = "Closed " + IntegerToString(found - openTrades) + " of " + IntegerToString(found) + " trades.";
   if(pending > 0) text += " Deleted " + IntegerToString(pending - openOrders) + " of " + IntegerToString(pending) + " pending orders.";
   if(openTrades + openOrders > 0) text += " STILL OPEN: " + IntegerToString(openTrades + openOrders) + ". The broker answered: " + lastAnswer;
   Say(text);
}
