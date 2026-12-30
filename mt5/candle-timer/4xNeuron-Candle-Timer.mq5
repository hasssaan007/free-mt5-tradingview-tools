//+------------------------------------------------------------------+
//|  4xNeuron Candle Timer                                           |
//|  Free to use, to change and to pass on.                          |
//|  https://www.4xneuron.com/learn/candle-timer-indicator-mt5       |
//|                                                                  |
//|  The rules, one by one (the numbers are used in the code below)  |
//|  1  It shows how long the candle of this chart still runs.       |
//|  2  It counts every second, also when no price comes in.         |
//|  3  It follows the clock of the broker, not of your computer.    |
//|  4  It can show two more timeframes under it.                    |
//|  5  When the time is over and no new price has come, it says so. |
//|  6  It shows the spread in points, in red above your limit.      |
//|  7  If you want: one alert per candle, some seconds before the   |
//|     end.                                                         |
//|  8  It is readable on dark and on light charts, or it takes your |
//|     own colours, font and size.                                  |
//|  9  It never trades, and it takes its text away when you remove  |
//|     it.                                                          |
//|  10 You can drag it with the mouse. It stays where you put it.   |
//+------------------------------------------------------------------+
#property copyright   "4xNeuron"
#property link        "https://www.4xneuron.com/learn/candle-timer-indicator-mt5"
#property version     "1.1"
#property description "Time left in the candle, for up to three timeframes, and the spread."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

input group "What it shows"
input ENUM_TIMEFRAMES  InpSecond    = PERIOD_H1;          // Second timeframe (current = none)
input ENUM_TIMEFRAMES  InpThird     = PERIOD_H4;          // Third timeframe (current = none)
input bool             InpSpread    = true;               // Show the spread
input int              InpMaxSpread = 0;                  // Red above this spread (points), 0 = never

input group "Alert"
input int              InpAlert     = 0;                  // Seconds before the candle ends, 0 = no alert
input bool             InpPush      = false;              // Send it to the phone too

input group "Look"
input ENUM_BASE_CORNER InpCorner    = CORNER_RIGHT_UPPER; // Corner of the chart
input bool             InpMove      = true;               // Drag it with the mouse
input int              InpSize      = 14;                 // Size of the text
input string           InpFont      = "Segoe UI";         // Font
input color            InpText      = clrNONE;            // Colour of the text (none = by the chart)
input bool             InpPanel     = true;               // Panel behind the text
input color            InpPaper     = clrNONE;            // Colour of the panel (none = by the chart)
input bool             InpLine      = true;               // Line: how much of the candle is over
input color            InpLineColor = C'41,98,255';       // Colour of the line

#define PREFIX "4xNeuron timer "

long     clockShift = 0;             // the broker's clock minus the running time of this computer, in milliseconds
datetime lastPrice  = 0;             // the time of the newest price
bool     running    = false;         // a price has come in since the start
datetime alerted    = 0;             // the candle we have already rung for

int      fromX = 14, fromY = 24;     // rule 10: how far it stands from its corner, in pixels
int      boxX, boxY, boxW, boxH;     // where it is drawn now
bool     dragging = false, wasDown = false, scrolled = true;
int      grabX, grabY, lineH;

//+------------------------------------------------------------------+
int OnInit(void)
{
   if(InpAlert < 0 || InpMaxSpread < 0 || InpSize < 6 || InpSize > 72)
   {
      Print("Alert and spread must not be below 0, the size must be 6 to 72.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   IndicatorSetString(INDICATOR_SHORTNAME, "4xNeuron Candle Timer");
   lastPrice  = TimeCurrent();
   clockShift = (long)lastPrice * 1000 - (long)GetTickCount64();
   if(InpMove)                                                       // rule 10
   {
      if(GlobalVariableCheck(PlaceName("x"))) fromX = (int)GlobalVariableGet(PlaceName("x"));
      if(GlobalVariableCheck(PlaceName("y"))) fromY = (int)GlobalVariableGet(PlaceName("y"));
      ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);              // stays on afterwards: other programs may listen too
   }
   EventSetMillisecondTimer(500);                                    // rule 2: twice a second, so that no second is missed
   Refresh();
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   if(dragging) ChartSetInteger(0, CHART_MOUSE_SCROLL, scrolled);
   ObjectsDeleteAll(0, PREFIX);                                      // rule 9
   if(reason == REASON_REMOVE) GlobalVariablesDeleteAll(PREFIX + (string)ChartID());
   ChartRedraw();
}

int OnCalculate(const int rates_total, const int prev_calculated, const int begin, const double &price[])
{
   Refresh();
   return(rates_total);
}

void OnTimer(void) { Refresh(); }

//+------------------------------------------------------------------+
//| Rule 10: the mouse                                               |
//| Pressed on the panel it takes the panel along. The chart stands  |
//| still meanwhile. The place is kept in the terminal, for this     |
//| chart, so it is still there after a restart.                     |
//+------------------------------------------------------------------+
string PlaceName(const string axis) { return(PREFIX + (string)ChartID() + " " + (string)(int)InpCorner + axis); }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE) { Refresh(); return; }
   if(id != CHARTEVENT_MOUSE_MOVE || !InpMove) return;
   const int  x = (int)lparam, y = (int)dparam;
   const bool down = ((int)StringToInteger(sparam) & 1) != 0;
   if(down && !wasDown && x >= boxX && x < boxX + boxW && y >= boxY && y < boxY + boxH)
   {
      dragging = true; grabX = x - boxX; grabY = y - boxY;
      scrolled = (bool)ChartGetInteger(0, CHART_MOUSE_SCROLL);
      ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
   }
   wasDown = down;
   if(!dragging) return;
   const int wide = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), high = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   const int left = MathMax(0, MathMin(x - grabX, wide - boxW)), top = MathMax(0, MathMin(y - grabY, high - boxH));
   fromX = OnRight() ? wide - boxW - left : left;
   fromY = AtBottom() ? high - boxH - top : top;
   if(!down)
   {
      dragging = false;
      ChartSetInteger(0, CHART_MOUSE_SCROLL, scrolled);
      GlobalVariableSet(PlaceName("x"), fromX);
      GlobalVariableSet(PlaceName("y"), fromY);
   }
   Refresh();
}

bool OnRight(void)  { return(InpCorner == CORNER_RIGHT_UPPER || InpCorner == CORNER_RIGHT_LOWER); }
bool AtBottom(void) { return(InpCorner == CORNER_LEFT_LOWER || InpCorner == CORNER_RIGHT_LOWER); }

//+------------------------------------------------------------------+
//| Rule 3: the broker's clock                                       |
//| Each price tells us the time of the server. Between two prices   |
//| we add the time that has passed. The clock of the computer is    |
//| never asked, so it may be wrong.                                 |
//+------------------------------------------------------------------+
datetime BrokerTime(void)
{
   const long     passed = (long)GetTickCount64();
   const datetime price  = TimeCurrent();
   if(price != lastPrice)
   {
      const long shift = (long)price * 1000 - passed;
      // A late price must not turn the clock back. A big step back is real: the server left summer time.
      if(!running || shift > clockShift || shift < clockShift - 60000) clockShift = shift;
      lastPrice = price;
      running   = true;
   }
   return((datetime)((passed + clockShift) / 1000));
}

//--- the market sleeps: the newest price was already old when we started
bool Asleep(void) { return(!running && TimeTradeServer() - lastPrice > 300); }

//--- when the running candle ends; months have no fixed length
datetime CandleEnd(const ENUM_TIMEFRAMES tf)
{
   const datetime start = iTime(_Symbol, tf, 0);
   if(start == 0) return(0);                                         // not loaded yet
   if(tf != PERIOD_MN1) return(start + PeriodSeconds(tf));
   MqlDateTime d;
   TimeToStruct(start, d);
   d.day = 1; d.hour = 0; d.min = 0; d.sec = 0;
   if(++d.mon > 12) { d.mon = 1; d.year++; }
   return(StructToTime(d));
}

//+------------------------------------------------------------------+
void Refresh(void)
{
   const datetime now   = BrokerTime();
   const color    chart = (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   const color    paper = InpPaper != clrNONE ? InpPaper : IsDark(chart) ? C'30,34,45' : clrWhite;
   const color    ink   = InpText != clrNONE ? InpText : IsDark(InpPanel ? paper : chart) ? clrWhite : clrBlack;   // rule 8

   ENUM_TIMEFRAMES frames[];
   ArrayResize(frames, 1);
   frames[0] = (ENUM_TIMEFRAMES)_Period;                             // rule 1
   AddFrame(frames, InpSecond);                                      // rule 4
   AddFrame(frames, InpThird);

   const int count = ArraySize(frames), rows = count + (InpSpread ? 1 : 0);
   string text[];
   ArrayResize(text, rows);
   for(int i = 0; i < count; i++) text[i] = FrameName(frames[i]) + "  " + TimeLeft(frames[i], now);
   color last = ink;
   if(InpSpread)                                                     // rule 6
   {
      MqlTick tick;
      const bool known  = SymbolInfoTick(_Symbol, tick) && tick.ask > 0 && tick.bid > 0;
      const int  points = known ? (int)MathRound((tick.ask - tick.bid) / _Point) : 0;
      text[count] = "Spread  " + (known ? (string)points : "...");
      if(known && InpMaxSpread > 0 && points > InpMaxSpread) last = clrRed;
   }

   Measure(text, rows);
   Box("a", InpPanel, boxX, boxY, boxW, boxH, paper, IsDark(paper) ? C'67,70,81' : C'209,212,220');
   Box("b", InpLine, boxX, boxY + boxH - 3, (int)MathRound(boxW * Passed(now)), 3, InpLineColor, InpLineColor);
   for(int i = 0; i < rows; i++) Show(i, text[i], i == count ? last : ink);
   Ring(now);
   ChartRedraw();
}

//--- how large it is, and where it stands
void Measure(const string &text[], const int rows)
{
   uint wide = 0, high = 0, w = 0, h = 0;
   for(int i = 0; i < rows; i++)
   {
      TextSetFont(RowFont(i), -InpSize * 10);
      TextGetSize(text[i], w, h);
      wide = MathMax(wide, w);
      high = MathMax(high, h);
   }
   lineH = (int)high + InpSize / 4;
   const int width = (int)wide + 2 * Pad();
   if(width > boxW || width < boxW - InpSize) boxW = width;          // a narrower second does not make it tremble
   boxH = rows * lineH + 2 * Pad();
   const int chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   boxX = MathMax(0, MathMin(OnRight() ? chartW - boxW - fromX : fromX, chartW - boxW));
   boxY = MathMax(0, MathMin(AtBottom() ? chartH - boxH - fromY : fromY, chartH - boxH));
}

int    Pad(void)              { return(InpSize * 2 / 3); }
string RowFont(const int row) { return(row == 0 && InpFont == "Segoe UI" ? "Segoe UI Semibold" : InpFont); }

//--- how much of the candle of this chart is over, 0 to 1
double Passed(const datetime now)
{
   const datetime start = iTime(_Symbol, _Period, 0), end = CandleEnd((ENUM_TIMEFRAMES)_Period);
   if(start == 0 || end <= start || Asleep()) return(0);
   return(MathMax(0.0, MathMin(1.0, (double)(now - start) / (double)(end - start))));
}

void AddFrame(ENUM_TIMEFRAMES &frames[], const ENUM_TIMEFRAMES tf)
{
   if(tf == PERIOD_CURRENT) return;
   for(int i = 0; i < ArraySize(frames); i++) if(frames[i] == tf) return;   // already there
   const int n = ArraySize(frames);
   ArrayResize(frames, n + 1);
   frames[n] = tf;
}

string FrameName(const ENUM_TIMEFRAMES tf) { return(StringSubstr(EnumToString(tf), 7)); }   // PERIOD_M15 -> M15

string TimeLeft(const ENUM_TIMEFRAMES tf, const datetime now)
{
   const datetime end = CandleEnd(tf);
   if(end == 0) return("...");
   const long left = (long)end - (long)now;
   if(Asleep() || left < -3) return("waiting for a price");          // rule 5
   if(left <= 0) return("00:00");
   const long days = left / 86400, hours = left % 86400 / 3600, minutes = left % 3600 / 60, seconds = left % 60;
   if(days > 0)  return(StringFormat("%dd %02d:%02d:%02d", (int)days, (int)hours, (int)minutes, (int)seconds));
   if(hours > 0) return(StringFormat("%d:%02d:%02d", (int)hours, (int)minutes, (int)seconds));
   return(StringFormat("%02d:%02d", (int)minutes, (int)seconds));
}

//--- rule 7: once per candle
void Ring(const datetime now)
{
   if(InpAlert == 0 || InpAlert >= PeriodSeconds() || Asleep()) return;
   const datetime start = iTime(_Symbol, _Period, 0);
   const long     left  = (long)CandleEnd((ENUM_TIMEFRAMES)_Period) - (long)now;
   if(start == 0 || start == alerted || left <= 0 || left > InpAlert) return;
   alerted = start;
   const string text = StringFormat("%s %s: the candle ends in %d seconds", _Symbol, FrameName((ENUM_TIMEFRAMES)_Period), (int)left);
   Alert(text);
   if(InpPush && !SendNotification(text)) Print("The phone did not get it. Error ", GetLastError(), ".");
}

//--- one line of text
void Show(const int row, const string text, const color ink)
{
   const string name = PREFIX + "row " + (string)row;
   if(ObjectFind(0, name) < 0)
   {
      Plain(name, OBJ_LABEL);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, InpSize);
      ObjectSetString(0, name, OBJPROP_FONT, RowFont(row));
   }
   Put(name, OBJPROP_XDISTANCE, boxX + Pad());
   Put(name, OBJPROP_YDISTANCE, boxY + Pad() + row * lineH);
   Put(name, OBJPROP_COLOR, ink);
   if(ObjectGetString(0, name, OBJPROP_TEXT) != text) ObjectSetString(0, name, OBJPROP_TEXT, text);
}

//--- the panel ("a") and the line ("b"): made before the text, so they lie under it
void Box(const string part, const bool wanted, const int x, const int y, const int w, const int h, const color paper, const color edge)
{
   if(!wanted) return;
   const string name = PREFIX + part;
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
