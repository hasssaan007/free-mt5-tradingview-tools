//+------------------------------------------------------------------+
//|  4xNeuron Lot Size                                               |
//|  Free to use, to change and to pass on.                          |
//|  https://www.4xneuron.com/learn/mt5-lot-size-calculator          |
//|                                                                  |
//|  The rules, one by one (the numbers are used in the code below)  |
//|  1  You say how much you may lose: in percent or as a sum.       |
//|  2  You drag the red line to your stop. The entry is the price   |
//|     of now, or a blue line of its own for a pending order.       |
//|  3  Stop below the entry = buy. Stop above it = sell.            |
//|  4  The loss of one lot is worked out in two ways, from the      |
//|     contract and from the broker's tick value. If they differ,   |
//|     the larger loss counts and the panel says so.                |
//|  5  The lots are always rounded down, so you never risk more     |
//|     than you said.                                               |
//|  6  If the smallest lot is already too much, it says so and      |
//|     names the loss. It never shows a lot size you cannot use.    |
//|  7  The spread is always in it, your commission if you enter it. |
//|  8  The green line shows where the target is, and what it pays.  |
//|  9  What it cannot work out for sure, it does not show.          |
//|  10 It never trades, and it takes its lines away when you remove |
//|     it.                                                          |
//+------------------------------------------------------------------+
#property copyright   "4xNeuron"
#property link        "https://www.4xneuron.com/learn/mt5-lot-size-calculator"
#property version     "1.0"
#property description "Drag the red line to your stop. It shows the lots for the risk you chose."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

enum ENUM_RISK_FROM
{
   FROM_BALANCE,                                                     // Percent of the balance
   FROM_EQUITY,                                                      // Percent of the equity
   FROM_OWN,                                                         // Percent of my own amount
   FIXED_SUM                                                         // My own amount is the risk
};

input group "Risk"
input ENUM_RISK_FROM   InpFrom       = FROM_BALANCE;       // The risk is counted from
input double           InpRisk       = 1.0;                // Risk in percent
input double           InpStep       = 0.25;               // Step of the - and + on the panel
input double           InpAmount     = 0;                  // My own amount (for the last two choices)
input double           InpCommission = 0;                  // Commission for one lot, open and close together

input group "Lines"
input bool             InpEntryLine  = false;              // Own line for the entry (pending order)
input double           InpReward     = 2.0;                // Target: this many times the risk, 0 = none
input color            InpStopColor  = C'224,49,49';       // Colour of the stop
input color            InpEntryColor = C'41,98,255';       // Colour of the entry
input color            InpGoalColor  = C'8,130,90';        // Colour of the target

input group "Look"
input ENUM_BASE_CORNER InpCorner     = CORNER_LEFT_UPPER;  // Corner of the chart
input int              InpSize       = 11;                 // Size of the text
input string           InpFont       = "Segoe UI";         // Font

#define PREFIX "4xNeuron lots "
#define STOP   "4xNeuron lots stop"
#define ENTRY  "4xNeuron lots entry"
#define GOAL   "4xNeuron lots target"
#define ROWS   6

struct Answer
{
   bool   ok;                        // the lots may be used
   bool   sides;                     // buy or sell is known
   bool   buy;
   double entry, stop, goal;
   double lots, loss, gain;
   string note;                      // what is wrong, or what to look at
};

double   risk;                       // in percent, changed with - and +
bool     entryLine;                  // changed with the key beside the entry
int      fromX = 14, fromY = 24;     // how far it stands from its corner, in pixels
int      boxX, boxY, boxW, boxH;     // where it is drawn now
int      rowY[ROWS], rowH[ROWS];
bool     dragging = false, moved = false, wasDown = false, scrolled = true;
int      grabX, grabY, downX, downY;

//+------------------------------------------------------------------+
int OnInit(void)
{
   if(InpRisk <= 0 || InpRisk > 100 || InpStep <= 0 || InpCommission < 0 || InpReward < 0 || InpSize < 6 || InpSize > 40)
   {
      Print("Risk must be above 0 and at most 100, the step above 0, commission and target not below 0, the size 6 to 40.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   if(InpFrom >= FROM_OWN && InpAmount <= 0)
   {
      Print("Enter your own amount, or count the risk from the balance.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   IndicatorSetString(INDICATOR_SHORTNAME, "4xNeuron Lot Size");
   risk      = Kept("risk", "risk set", InpRisk);
   entryLine = Kept("entry", "entry set", InpEntryLine) > 0;
   if(GlobalVariableCheck(Name("x"))) fromX = (int)GlobalVariableGet(Name("x"));
   if(GlobalVariableCheck(Name("y"))) fromY = (int)GlobalVariableGet(Name("y"));
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);                 // stays on afterwards: other programs may listen too
   EventSetMillisecondTimer(500);
   Refresh();
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   if(dragging) ChartSetInteger(0, CHART_MOUSE_SCROLL, scrolled);
   ObjectsDeleteAll(0, PREFIX + "row ");
   ObjectsDeleteAll(0, PREFIX + "box ");
   if(reason == REASON_REMOVE || reason == REASON_INITFAILED)        // rule 10
   {
      ObjectsDeleteAll(0, PREFIX);
      GlobalVariablesDeleteAll(PREFIX + (string)ChartID());
   }
   ChartRedraw();
}

int OnCalculate(const int rates_total, const int prev_calculated, const int begin, const double &price[])
{
   Refresh();
   return(rates_total);
}

void OnTimer(void) { Refresh(); }

//--- what was changed on the panel is still there on another timeframe, until the setting itself is changed
string Name(const string what) { return(PREFIX + (string)ChartID() + " " + what); }

double Kept(const string value, const string setting, const double input_now)
{
   if(GlobalVariableCheck(Name(value)) && GlobalVariableCheck(Name(setting)) && GlobalVariableGet(Name(setting)) == input_now) return(GlobalVariableGet(Name(value)));
   GlobalVariableSet(Name(setting), input_now);
   GlobalVariableSet(Name(value), input_now);
   return(input_now);
}

//+------------------------------------------------------------------+
//| Rule 4: what one lot loses between two prices                    |
//| MT5 does not let an indicator ask for this (OrderCalcProfit is   |
//| for experts and scripts), so it is worked out here:              |
//|   contract   distance x contract size, exact when the profit is  |
//|              paid in the money of the account                    |
//|   tick value distance / tick size x tick value of the broker     |
//| 0 = it cannot be said for sure (rule 9)                          |
//+------------------------------------------------------------------+
double LossOfOneLot(const double from, const double to, bool &differ)
{
   differ = false;
   const double distance = MathAbs(from - to);
   const double size     = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   const double value    = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   const double contract = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_CONTRACT_SIZE);
   const double byTick   = size > 0 && value > 0 ? distance / size * value : 0;
   const long   mode     = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_CALC_MODE);
   if(mode == SYMBOL_CALC_MODE_FUTURES || mode == SYMBOL_CALC_MODE_EXCH_FUTURES) return(byTick);
   if(mode != SYMBOL_CALC_MODE_FOREX && mode != SYMBOL_CALC_MODE_FOREX_NO_LEVERAGE && mode != SYMBOL_CALC_MODE_CFD &&
      mode != SYMBOL_CALC_MODE_CFDINDEX && mode != SYMBOL_CALC_MODE_CFDLEVERAGE && mode != SYMBOL_CALC_MODE_EXCH_STOCKS) return(0);
   if(SymbolInfoString(_Symbol, SYMBOL_CURRENCY_PROFIT) != AccountInfoString(ACCOUNT_CURRENCY)) return(byTick);
   const double byContract = distance * contract;
   if(byTick <= 0 || byContract <= 0) return(MathMax(byTick, byContract));
   differ = MathAbs(byTick - byContract) > 0.01 * MathMax(byTick, byContract);
   return(MathMax(byTick, byContract));
}

//--- rule 1: the money that may be lost
double MayLose(void)
{
   if(InpFrom == FIXED_SUM) return(InpAmount);
   const double from = InpFrom == FROM_OWN ? InpAmount : AccountInfoDouble(InpFrom == FROM_EQUITY ? ACCOUNT_EQUITY : ACCOUNT_BALANCE);
   return(from * risk / 100);
}

//+------------------------------------------------------------------+
void Work(Answer &a)
{
   a.ok = false; a.sides = false; a.buy = true; a.note = "";
   a.entry = 0; a.stop = 0; a.goal = 0; a.lots = 0; a.loss = 0; a.gain = 0;
   MqlTick tick;
   if(!SymbolInfoTick(_Symbol, tick) || tick.bid <= 0 || tick.ask <= 0) { a.note = "Waiting for a price"; return; }
   PlaceLines(tick);
   a.stop = ToTick(ObjectGetDouble(0, STOP, OBJPROP_PRICE));
   const double line = entryLine ? ToTick(ObjectGetDouble(0, ENTRY, OBJPROP_PRICE)) : 0;
   a.buy   = a.stop < (entryLine ? line : (tick.bid + tick.ask) / 2);                    // rule 3
   a.sides = true;
   a.entry = entryLine ? line : a.buy ? tick.ask : tick.bid;                             // rules 2 and 7: you pay the spread

   const double from = entryLine ? line : a.buy ? tick.bid : tick.ask;                   // the price that sets off the stop
   const double room = (a.buy ? from - a.stop : a.stop - from) / _Point;
   if(room < 0.5) { a.note = entryLine ? "Drag the red line away from the entry" : "The stop is inside the spread"; return; }
   const long   need = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   if(room < need - 0.5) { a.note = StringFormat("The broker wants the stop %d points away", (int)need); return; }

   bool differ;
   const double one = LossOfOneLot(a.entry, a.stop, differ) + InpCommission;             // rule 7
   if(one - InpCommission <= 0) { a.note = "This symbol cannot be worked out here"; return; }   // rule 9
   const double most = MayLose();
   if(most <= 0) { a.note = "There is no money on the account"; return; }
   const double min = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN), max = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX), step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(min <= 0 || step <= 0) { a.note = "The broker names no lot size"; return; }

   a.lots = MathFloor(most / one / step + 0.0000001) * step;                             // rule 5
   if(a.lots < min - step / 1000)                                                        // rule 6
   {
      a.lots = 0;
      a.note = StringFormat("%s lots already risk %s", LotText(min), Money(min * one));
      return;
   }
   if(max > 0 && a.lots > max) { a.lots = max; a.note = StringFormat("The broker allows %s lots at most", LotText(max)); }
   if(differ) a.note = "Tick value and contract differ: ask your broker";                // rule 4
   a.loss = a.lots * one;
   a.goal = ToTick(a.entry + (a.entry - a.stop) * InpReward);                            // rule 8
   a.gain = a.loss * InpReward - a.lots * InpCommission * (1 + InpReward);
   a.ok   = true;
}

//--- a price the broker takes
double ToTick(const double price)
{
   const double size = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   return(NormalizeDouble(size > 0 ? MathRound(price / size) * size : price, _Digits));
}

//+------------------------------------------------------------------+
//| The lines. The symbol stands in their hint: on another symbol    |
//| they start again, on another timeframe they stay.                |
//+------------------------------------------------------------------+
void PlaceLines(const MqlTick &tick)
{
   double far = 0;
   const int bars = MathMin(14, Bars(_Symbol, _Period));
   for(int i = 0; i < bars; i++) far += (iHigh(_Symbol, _Period, i) - iLow(_Symbol, _Period, i)) / bars;
   far = MathMax(far * 1.5, 20 * _Point + 3 * (tick.ask - tick.bid));
   if(entryLine) Line(ENTRY, tick.bid - far / 2, InpEntryColor, "Entry"); else ObjectDelete(0, ENTRY);
   Line(STOP, tick.bid - (entryLine ? far * 1.5 : far), InpStopColor, "Stop");
}

void Line(const string name, const double price, const color ink, const string text)
{
   const string hint = text + " for " + _Symbol + ": drag it with the mouse";
   if(ObjectFind(0, name) >= 0 && ObjectGetString(0, name, OBJPROP_TOOLTIP) == hint) return;
   ObjectDelete(0, name);
   ObjectCreate(0, name, OBJ_HLINE, 0, 0, ToTick(price));
   ObjectSetInteger(0, name, OBJPROP_COLOR, ink);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, 2);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
   ObjectSetInteger(0, name, OBJPROP_SELECTED, true);                // ready to drag, without a double click
   ObjectSetString(0, name, OBJPROP_TOOLTIP, hint);
}

void Target(const Answer &a)                                         // rule 8
{
   if(!a.ok || InpReward == 0) { ObjectDelete(0, GOAL); return; }
   if(ObjectFind(0, GOAL) < 0)
   {
      ObjectCreate(0, GOAL, OBJ_HLINE, 0, 0, a.goal);
      ObjectSetInteger(0, GOAL, OBJPROP_COLOR, InpGoalColor);
      ObjectSetInteger(0, GOAL, OBJPROP_STYLE, STYLE_DASH);
      ObjectSetInteger(0, GOAL, OBJPROP_SELECTABLE, false);
      ObjectSetString(0, GOAL, OBJPROP_TOOLTIP, "Target");
   }
   if(ObjectGetDouble(0, GOAL, OBJPROP_PRICE) != a.goal) ObjectSetDouble(0, GOAL, OBJPROP_PRICE, a.goal);
}

//+------------------------------------------------------------------+
//| The mouse: drag the panel, - and + change the risk, the key      |
//| beside the entry changes between "now" and a line of its own     |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE || id == CHARTEVENT_OBJECT_DRAG) { Refresh(); return; }
   if(id != CHARTEVENT_MOUSE_MOVE) return;
   const int  x = (int)lparam, y = (int)dparam;
   const bool down = ((int)StringToInteger(sparam) & 1) != 0;
   if(down && !wasDown && x >= boxX && x < boxX + boxW && y >= boxY && y < boxY + boxH)
   {
      dragging = true; moved = false; grabX = x - boxX; grabY = y - boxY; downX = x; downY = y;
      scrolled = (bool)ChartGetInteger(0, CHART_MOUSE_SCROLL);
      ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
   }
   wasDown = down;
   if(!dragging) return;
   if(MathAbs(x - downX) > 4 || MathAbs(y - downY) > 4) moved = true;
   if(moved)
   {
      const int wide = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), high = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
      const int left = MathMax(0, MathMin(x - grabX, wide - boxW)), top = MathMax(0, MathMin(y - grabY, high - boxH));
      fromX = OnRight() ? wide - boxW - left : left;
      fromY = AtBottom() ? high - boxH - top : top;
   }
   if(!down)
   {
      dragging = false;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, scrolled);
      if(!moved) Click(downX, downY);
      GlobalVariableSet(Name("x"), fromX);
      GlobalVariableSet(Name("y"), fromY);
   }
   Refresh();
}

void Click(const int x, const int y)
{
   if(x < MinusX()) return;                                          // the keys stand on the right
   if(y >= rowY[2] && y < rowY[2] + rowH[2])                         // the entry
   {
      entryLine = !entryLine;
      GlobalVariableSet(Name("entry"), entryLine);
      ObjectDelete(0, STOP);                                         // both lines start again, in the right order
      return;
   }
   if(InpFrom == FIXED_SUM || y < rowY[1] || y >= rowY[1] + rowH[1]) return;
   risk += x < PlusX() ? -InpStep : InpStep;
   risk  = NormalizeDouble(MathMin(100, MathMax(MathMin(InpStep, InpRisk), risk)), 4);
   GlobalVariableSet(Name("risk"), risk);
}

bool OnRight(void)  { return(InpCorner == CORNER_RIGHT_UPPER || InpCorner == CORNER_RIGHT_LOWER); }
bool AtBottom(void) { return(InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER); }
int  PlusX(void)    { return(boxX + boxW - Pad() - rowH[1]); }
int  MinusX(void)   { return(PlusX() - rowH[1] - 4); }

//+------------------------------------------------------------------+
//| The panel                                                        |
//+------------------------------------------------------------------+
void Refresh(void)
{
   Answer a;
   Work(a);
   Target(a);
   const bool  dark  = IsDark((color)ChartGetInteger(0, CHART_COLOR_BACKGROUND));
   const color paper = dark ? C'30,34,45' : clrWhite, ink = dark ? clrWhite : clrBlack;
   const color buy   = dark ? C'92,140,255' : C'41,98,255', sell = dark ? C'255,107,107' : C'200,30,40';

   string text[ROWS];
   text[0] = a.sides ? (a.buy ? "Buy  " : "Sell  ") + (a.ok ? LotText(a.lots) + " lots" : "no lots") : "...";
   text[1] = "Risk  " + (InpFrom == FIXED_SUM ? Money(InpAmount) : DoubleToString(risk, 2) + "%  " + Money(MayLose()));
   text[2] = "Entry  " + (entryLine ? DoubleToString(a.entry, _Digits) : "now");
   text[3] = "Stop  " + (a.sides ? DoubleToString(a.stop, _Digits) + "  " + Away(a.entry - a.stop) + (a.ok ? "  -" + Money(a.loss) : "") : "...");
   text[4] = InpReward == 0 ? "" : "Target  " + (a.ok ? DoubleToString(a.goal, _Digits) + "  " + (a.gain < 0 ? "" : "+") + Money(a.gain) : "...");
   text[5] = a.note;

   Measure(text);
   Box("a", boxX, boxY, boxW, boxH, paper, dark ? C'67,70,81' : C'209,212,220');
   const color key = dark ? C'55,60,74' : C'233,236,243';
   const int   gap = InpSize / 3, side = rowH[1] - gap;              // a little room between the keys
   Box("d", MinusX(), rowY[2], rowH[1] + 4 + rowH[1], side, key, key);
   Show("key", entryLine ? "now" : "line", MinusX() + rowH[1] + 2, rowY[2] + side / 2, ink, InpSize - 1, ANCHOR_CENTER);
   if(InpFrom != FIXED_SUM)
   {
      Box("b", MinusX(), rowY[1], rowH[1], side, key, key);
      Box("c", PlusX(), rowY[1], rowH[1], side, key, key);
      Show("minus", "-", MinusX() + rowH[1] / 2, rowY[1] + side / 2, ink, InpSize + 1, ANCHOR_CENTER);
      Show("plus",  "+", PlusX() + rowH[1] / 2, rowY[1] + side / 2, ink, InpSize + 1, ANCHOR_CENTER);
   }
   for(int i = 0; i < ROWS; i++)
      Show((string)i, text[i], boxX + Pad(), rowY[i] + (rowH[i] - gap) / 2, i == 0 && a.sides ? (a.buy ? buy : sell) : i == 5 ? sell : ink, RowSize(i), ANCHOR_LEFT);
   ChartRedraw();
}

int    Pad(void)               { return(InpSize); }
int    RowSize(const int row)  { return(row == 0 ? InpSize + 5 : InpSize); }
string RowFont(const int size) { return(size > InpSize && InpFont == "Segoe UI" ? "Segoe UI Semibold" : InpFont); }

//--- how large it is, and where it stands; an empty row takes no room
void Measure(const string &text[])
{
   uint w = 0, h = 0;
   int  wide = 0, high = 0;
   for(int i = 0; i < ROWS; i++)
   {
      rowH[i] = 0;
      if(text[i] == "") { rowY[i] = high; continue; }
      TextSetFont(RowFont(RowSize(i)), -RowSize(i) * 10);
      TextGetSize(text[i], w, h);
      rowH[i] = (int)h + InpSize / 2;
      rowY[i] = high;
      high   += rowH[i];
      wide    = MathMax(wide, (int)w + (i == 1 || i == 2 ? 2 * rowH[i] + 4 + InpSize : 0));
   }
   const int width = wide + 2 * Pad();
   if(width > boxW || width < boxW - 3 * InpSize) boxW = width;      // it does not tremble with every price
   boxH = high + 2 * Pad();
   const int chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   boxX = MathMax(0, MathMin(OnRight() ? chartW - boxW - fromX : fromX, chartW - boxW));
   boxY = MathMax(0, MathMin(AtBottom() ? chartH - boxH - fromY : fromY, chartH - boxH));
   for(int i = 0; i < ROWS; i++) rowY[i] += boxY + Pad();
}

string Money(const double sum) { return(DoubleToString(sum, (int)AccountInfoInteger(ACCOUNT_CURRENCY_DIGITS)) + " " + AccountInfoString(ACCOUNT_CURRENCY)); }

string LotText(const double lots)
{
   const double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   int digits = 0;
   while(digits < 8 && MathAbs(step * MathPow(10, digits) - MathRound(step * MathPow(10, digits))) > 0.0000001) digits++;
   return(DoubleToString(lots, digits));
}

//--- pips on currency pairs with 3 or 5 decimals, points everywhere else
string Away(const double distance)
{
   const double points = MathAbs(distance) / _Point;
   const long   mode   = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_CALC_MODE);
   const bool   pair   = (mode == SYMBOL_CALC_MODE_FOREX || mode == SYMBOL_CALC_MODE_FOREX_NO_LEVERAGE) && (_Digits == 3 || _Digits == 5);
   return(pair ? DoubleToString(points / 10, 1) + " pips" : DoubleToString(points, 0) + " points");
}

//--- one piece of text
void Show(const string part, const string text, const int x, const int y, const color ink, const int size, const ENUM_ANCHOR_POINT anchor)
{
   const string name = PREFIX + "row " + part;
   if(text == "") { ObjectDelete(0, name); return; }
   if(ObjectFind(0, name) < 0)
   {
      Plain(name, OBJ_LABEL);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, anchor);
      ObjectSetString(0, name, OBJPROP_FONT, RowFont(size));
   }
   Put(name, OBJPROP_XDISTANCE, x);
   Put(name, OBJPROP_YDISTANCE, y);
   Put(name, OBJPROP_COLOR, ink);
   if(ObjectGetString(0, name, OBJPROP_TEXT) != text) ObjectSetString(0, name, OBJPROP_TEXT, text);
}

//--- the panel ("a") and the two keys: made before the text, so they lie under it
void Box(const string part, const int x, const int y, const int w, const int h, const color paper, const color edge)
{
   const string name = PREFIX + "box " + part;
   if(ObjectFind(0, name) < 0)
   {
      Plain(name, OBJ_RECTANGLE_LABEL);
      ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   }
   Put(name, OBJPROP_XDISTANCE, x);
   Put(name, OBJPROP_YDISTANCE, y);
   Put(name, OBJPROP_XSIZE, w);
   Put(name, OBJPROP_YSIZE, h);
   Put(name, OBJPROP_BGCOLOR, paper);
   Put(name, OBJPROP_COLOR, edge);
}

void Plain(const string name, const ENUM_OBJECT kind)
{
   ObjectCreate(0, name, kind, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
}

//--- only what has changed is written again
void Put(const string name, const ENUM_OBJECT_PROPERTY_INTEGER what, const long value)
{
   if(ObjectGetInteger(0, name, what) != value) ObjectSetInteger(0, name, what, value);
}

bool IsDark(const color c)
{
   const int red = (int)c & 0xFF, green = ((int)c >> 8) & 0xFF, blue = ((int)c >> 16) & 0xFF;
   return(red * 299 + green * 587 + blue * 114 < 128000);
}
//+------------------------------------------------------------------+
