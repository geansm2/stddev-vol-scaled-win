//+------------------------------------------------------------------+
//| StdDev_VolScaled_Win.mq5                                        |
//| Adaptacao da logica Standard Deviation + Vol-Scaled Reclaim     |
//| (Pine, MPL-2.0) para WIN/WINFUT no MT5.                          |
//| Grade de niveis sigma assimetrica a partir da abertura do dia,   |
//| semi-RMS de excursao (lookback de dias), tiers Fibonacci,        |
//| Somente niveis: grade sigma rotulada, sem setas.                 |
//| Indicador de contexto/sinal visual. Nao compilado pelo autor.    |
//+------------------------------------------------------------------+
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

input int    InpLookbackDays=200;   // Dias p/ semi-RMS
input bool   InpShowLevels   = true;

double g_tiers[15] = {0.0,0.236,0.382,0.618,0.764,1.118,1.272,1.414,1.618,2.118,2.414,2.618,3.118,3.414,3.618};
datetime g_dayStart = 0;
double g_open = 0, g_sigUp = 0, g_sigDn = 0;

int OnInit()
{
   return INIT_SUCCEEDED;
}
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, "SDV_");
}
// semi-RMS assimetrico: excursao abertura->maxima e abertura->minima
bool CalcSigma(double &sigUp, double &sigDn)
{
   MqlRates d[];
   int n = CopyRates(_Symbol, PERIOD_D1, 1, InpLookbackDays, d);
   if(n < 20) return false;
   double su = 0, sd = 0; int cu = 0, cd = 0;
   for(int i=0;i<n;i++)
   {
      if(d[i].open <= 0) continue;
      double ru = MathLog(d[i].high / d[i].open);
      double rd = MathLog(d[i].open / d[i].low);
      su += ru*ru; cu++;
      sd += rd*rd; cd++;
   }
   if(cu==0 || cd==0) return false;
   sigUp = MathSqrt(su/cu);
   sigDn = MathSqrt(sd/cd);
   return true;
}
void DrawLevels()
{
   if(!InpShowLevels || g_open<=0) return;
   for(int s=-1;s<=1;s+=2)
      for(int t=1;t<15;t++)
      {
         double sig = (s>0? g_sigUp : g_sigDn);
         double price = g_open * MathExp(s * g_tiers[t] * sig);
         string name = "SDV_" + IntegerToString(s) + "_" + IntegerToString(t);
         if(ObjectFind(0,name) < 0)
            ObjectCreate(0,name,OBJ_HLINE,0,0,price);
         ObjectSetDouble(0,name,OBJPROP_PRICE,price);
         ObjectSetInteger(0,name,OBJPROP_COLOR, s>0? clrSteelBlue : clrIndianRed);
         ObjectSetInteger(0,name,OBJPROP_STYLE, STYLE_DOT);
         ObjectSetString(0,name,OBJPROP_TEXT,
            StringFormat("%s%.3f sigma", s>0?"+":"-", g_tiers[t]));
         string lbl = name + "_lbl";
         if(ObjectFind(0,lbl) < 0)
            ObjectCreate(0,lbl,OBJ_TEXT,0,TimeCurrent(),price);
         ObjectSetDouble(0,lbl,OBJPROP_PRICE,price);
         ObjectSetInteger(0,lbl,OBJPROP_TIME,TimeCurrent());
         ObjectSetString(0,lbl,OBJPROP_TEXT,
            StringFormat("%s%.3f", s>0?"+":"-", g_tiers[t]));
         ObjectSetInteger(0,lbl,OBJPROP_COLOR, s>0? clrSteelBlue : clrIndianRed);
         ObjectSetInteger(0,lbl,OBJPROP_FONTSIZE,8);
         ObjectSetInteger(0,lbl,OBJPROP_ANCHOR,ANCHOR_LEFT_LOWER);
      }
}
int OnCalculate(const int rates_total,const int prev_calculated,
                const datetime &time[],const double &open[],
                const double &high[],const double &low[],
                const double &close[],const long &tick_volume[],
                const long &volume[],const int &spread[])
{
   if(rates_total < 50) return 0;
   // novo dia: recalcula sigma e abertura
   MqlDateTime dt; TimeToStruct(time[rates_total-1], dt);
   dt.hour=0; dt.min=0; dt.sec=0;
   datetime day = StructToTime(dt);
   if(day != g_dayStart)
   {
      g_dayStart = day;
      double o = iOpen(_Symbol, PERIOD_D1, 0);
      if(o>0) g_open = o;
      CalcSigma(g_sigUp, g_sigDn);
      DrawLevels();
   }
   return rates_total;
}
