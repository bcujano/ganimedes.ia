#property copyright "Proyecto Ganimedes"
#property version   "1.00"
#property indicator_chart_window
#property indicator_buffers 5
#property indicator_plots   5
#property indicator_label1  "EMA 20"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrDodgerBlue
#property indicator_label2  "EMA 50"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrGoldenrod
#property indicator_label3  "EMA 200"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrMediumOrchid
#property indicator_label4  "Barrido venta"
#property indicator_type4   DRAW_ARROW
#property indicator_color4  clrRed
#property indicator_width4  2
#property indicator_label5  "Barrido compra"
#property indicator_type5   DRAW_ARROW
#property indicator_color5  clrLime
#property indicator_width5  2

input double InpRiesgo      = 1.0;  // Riesgo por operacion (%)
input int    InpAsiaInicio  = 0;    // Inicio rango asiatico (hora del servidor)
input int    InpAsiaFin     = 7;    // Fin rango asiatico (hora del servidor)
input bool   InpAlertas     = true; // Alerta al confirmar un barrido en M15
input int    InpVelas       = 2000; // Velas en las que se buscan barridos

double ema20[], ema50[], ema200[], sellArrow[], buyArrow[];
int h20, h50, h200;
datetime lastAlert = 0;
const string STOP = "GAN_STOP";

int OnInit()
  {
   SetIndexBuffer(0, ema20);
   SetIndexBuffer(1, ema50);
   SetIndexBuffer(2, ema200);
   SetIndexBuffer(3, sellArrow);
   SetIndexBuffer(4, buyArrow);
   PlotIndexSetInteger(3, PLOT_ARROW, 234);
   PlotIndexSetInteger(4, PLOT_ARROW, 233);
   PlotIndexSetInteger(3, PLOT_ARROW_SHIFT, -12);
   PlotIndexSetInteger(4, PLOT_ARROW_SHIFT, 12);
   for(int p = 0; p < 5; p++)
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   h20  = iMA(_Symbol, _Period, 20, 0, MODE_EMA, PRICE_CLOSE);
   h50  = iMA(_Symbol, _Period, 50, 0, MODE_EMA, PRICE_CLOSE);
   h200 = iMA(_Symbol, _Period, 200, 0, MODE_EMA, PRICE_CLOSE);
   if(h20 == INVALID_HANDLE || h50 == INVALID_HANDLE || h200 == INVALID_HANDLE)
      return INIT_FAILED;
   EventSetTimer(1);
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   Comment("");
   ObjectsDeleteAll(0, "GAN_");
   IndicatorRelease(h20);
   IndicatorRelease(h50);
   IndicatorRelease(h200);
  }

// Maximo y minimo del dia habil anterior a la fecha t (ignora la sesion corta del domingo)
bool PrevDay(datetime t, double &hi, double &lo)
  {
   int s = iBarShift(_Symbol, PERIOD_D1, t);
   if(s < 0) return false;
   for(int k = s + 1; k < s + 5; k++)
     {
      datetime d = iTime(_Symbol, PERIOD_D1, k);
      if(d == 0) return false;
      MqlDateTime m;
      TimeToStruct(d, m);
      if(m.day_of_week == 0 && StringFind(_Symbol, "BTC") < 0)
         continue;
      hi = iHigh(_Symbol, PERIOD_D1, k);
      lo = iLow(_Symbol, PERIOD_D1, k);
      return true;
     }
   return false;
  }

// Rango asiatico del dia de t; solo vale cuando ya termino
bool Asia(datetime t, double &hi, double &lo)
  {
   datetime day = t - (t % 86400);
   if(t < day + InpAsiaFin * 3600) return false;
   double h[], l[];
   datetime from = day + InpAsiaInicio * 3600, to = day + InpAsiaFin * 3600 - 1;
   if(CopyHigh(_Symbol, PERIOD_M15, from, to, h) <= 0) return false;
   if(CopyLow(_Symbol, PERIOD_M15, from, to, l) <= 0) return false;
   hi = h[ArrayMaximum(h)];
   lo = l[ArrayMinimum(l)];
   return true;
  }

int OnCalculate(const int rates_total, const int prev_calculated,
                const datetime &time[], const double &open[], const double &high[],
                const double &low[], const double &close[], const long &tick_volume[],
                const long &volume[], const int &spread[])
  {
   if(rates_total < 200) return 0;
   int n = (prev_calculated == 0) ? rates_total : rates_total - prev_calculated + 1;
   if(CopyBuffer(h20, 0, 0, n, ema20) <= 0) return 0;
   if(CopyBuffer(h50, 0, 0, n, ema50) <= 0) return 0;
   if(CopyBuffer(h200, 0, 0, n, ema200) <= 0) return 0;

   int start = (prev_calculated == 0) ? 0 : prev_calculated - 2;
   for(int i = start; i < rates_total; i++)
     {
      sellArrow[i] = EMPTY_VALUE;
      buyArrow[i]  = EMPTY_VALUE;
      // solo velas M15 cerradas
      if(_Period != PERIOD_M15 || i >= rates_total - 1 || i < rates_total - InpVelas) continue;
      double ph, pl, ah, al;
      bool day  = PrevDay(time[i], ph, pl);
      bool asia = Asia(time[i], ah, al);
      bool sell = (day && high[i] > ph && close[i] < ph && open[i] < ph) ||
                  (asia && high[i] > ah && close[i] < ah && open[i] < ah);
      bool buy  = (day && low[i] < pl && close[i] > pl && open[i] > pl) ||
                  (asia && low[i] < al && close[i] > al && open[i] > al);
      if(sell) sellArrow[i] = high[i];
      if(buy)  buyArrow[i]  = low[i];
      if(InpAlertas && prev_calculated > 0 && i == rates_total - 2 && (sell || buy) && time[i] != lastAlert)
        {
         lastAlert = time[i];
         Alert(_Symbol, ": barrido de ", sell ? "maximos (posible venta)" : "minimos (posible compra)",
               ". Falta confirmar en M5.");
        }
     }
   return rates_total;
  }

void Level(string name, double price, color c, ENUM_LINE_STYLE style, string text)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_HLINE, 0, 0, price);
      ObjectSetInteger(0, name, OBJPROP_COLOR, c);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
     }
   ObjectSetDouble(0, name, OBJPROP_PRICE, price);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
  }

void Panel()
  {
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID), ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(bid <= 0) return;

   double ph, pl, ah, al;
   if(PrevDay(TimeCurrent(), ph, pl))
     {
      Level("GAN_PDH", ph, clrSilver, STYLE_SOLID, "Maximo de ayer");
      Level("GAN_PDL", pl, clrSilver, STYLE_SOLID, "Minimo de ayer");
     }
   if(Asia(TimeCurrent(), ah, al))
     {
      Level("GAN_AH", ah, clrOrange, STYLE_DASH, "Maximo asiatico");
      Level("GAN_AL", al, clrOrange, STYLE_DASH, "Minimo asiatico");
     }
   else
     {
      ObjectDelete(0, "GAN_AH");
      ObjectDelete(0, "GAN_AL");
     }

   // Linea de stop que se arrastra con el mouse
   if(ObjectFind(0, STOP) < 0)
     {
      Level(STOP, NormalizeDouble(bid * 0.998, _Digits), clrRed, STYLE_DOT, "STOP (arrastrar)");
      ObjectSetInteger(0, STOP, OBJPROP_SELECTABLE, true);
      ObjectSetInteger(0, STOP, OBJPROP_SELECTED, true);
     }
   double sl = ObjectGetDouble(0, STOP, OBJPROP_PRICE);
   bool isBuy = sl < bid;
   double entry = isBuy ? ask : bid;
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double risk = balance * InpRiesgo / 100.0;
   string cur = AccountInfoString(ACCOUNT_CURRENCY);

   double loss = 0;
   string plan = "Stop demasiado cerca del precio";
   if((isBuy ? entry - sl : sl - entry) > 0 &&
      OrderCalcProfit(isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL, _Symbol, 1.0, entry, sl, loss) && loss < 0)
     {
      double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      double minv = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double maxv = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
      double lot = MathMin(MathFloor(risk / -loss / step + 1e-9) * step, maxv);
      double tp = entry + (isBuy ? 2.0 : -2.0) * MathAbs(entry - sl);
      if(lot >= minv - 1e-9)
         plan = StringFormat("%s  lote %.2f\nObjetivo 2R: %s\nArriesgas %.2f %s",
                             isBuy ? "COMPRA" : "VENTA", lot, DoubleToString(tp, _Digits), lot * -loss, cur);
      else
         plan = StringFormat("NO ENTRAR: el lote minimo arriesga %.2f %s", minv * -loss, cur);
     }

   Comment(StringFormat("GANIMEDES\nSaldo %.2f %s   Riesgo maximo %.2f %s\nSpread %s\n%s\nVelas: cierra en %d s",
                        balance, cur, risk, cur, DoubleToString(ask - bid, _Digits), plan,
                        (int)MathMax(0, iTime(_Symbol, _Period, 0) + PeriodSeconds() - TimeCurrent())));
   ChartRedraw();
  }

void OnTimer() { Panel(); }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_OBJECT_DRAG && sparam == STOP) Panel();
  }
