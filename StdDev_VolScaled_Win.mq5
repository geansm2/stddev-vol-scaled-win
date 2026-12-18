//+------------------------------------------------------------------+
//| StdDev_VolScaled_Win.mq5                                        |
//| Adaptacao da logica Standard Deviation + Vol-Scaled Reclaim     |
//| (Pine, MPL-2.0) para WIN/WINFUT no MT5.                          |
//| Grade de niveis sigma assimetrica a partir da abertura do dia,   |
//| semi-RMS de excursao (lookback de dias), tiers Fibonacci,        |
//| sinal breach+reclaim com filtro de eficiencia (Kaufman ER).      |
//| Indicador de contexto/sinal visual. Nao compilado pelo autor.    |
//+------------------------------------------------------------------+
#property indicator_chart_window
#property indicator_buffers 4
#property indicator_plots   2
#property indicator_type1   DRAW_ARROW
#property indicator_color1  clrLime
#property indicator_type2   DRAW_ARROW
#property indicator_color2  clrRed

input int    InpLookbackDays=200;   // Dias p/ semi-RMS
input double InpMinTier      = 0.618; // Tier minimo p/ sinal
input double InpMaxTier      = 1.618; // Teto: nao sinaliza fade em cauda
input int    InpMaxReclaim   = 3;     // Barras p/ reclaim
input double InpBreachMult   = 0.25;  // Breach minimo (x ATR14 M1 equiv: usa ATR grafico)
input int    InpERLength     = 25;    // Kaufman ER
input double InpERMax        = 0.42;  // Bloqueia fade contra tendencia
input double InpBypassTier   = 2.618; // Fade liberado em cauda
input int    InpCooldown     = 20;    // Cooldown por nivel (barras)
input bool   InpShowLevels   = true;

double BufBuy[], BufSell[];
double g_tiers[15] = {0.0,0.236,0.382,0.618,0.764,1.118,1.272,1.414,1.618,2.118,2.414,2.618,3.118,3.414,3.618};
int    g_atrHandle = INVALID_HANDLE;
datetime g_dayStart = 0;
double g_open = 0, g_sigUp = 0, g_sigDn = 0;
int    g_lastSignalBar[14];

int OnInit()
{
   SetIndexBuffer(0, BufBuy, INDICATOR_DATA);
   SetIndexBuffer(1, BufSell, INDICATOR_DATA);
   PlotIndexSetInteger(0, PLOT_ARROW, 233);
   PlotIndexSetInteger(1, PLOT_ARROW, 234);
   PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, 0.0);
   PlotIndexSetDouble(1, PLOT_EMPTY_VALUE, 0.0);
   g_atrHandle = iATR(_Symbol, PERIOD_CURRENT, 14);
   for(int i=0;i<14;i++) g_lastSignalBar[i] = -100000;
   return INIT_SUCCEEDED;
}
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, "SDV_");
   if(g_atrHandle != INVALID_HANDLE) IndicatorRelease(g_atrHandle);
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
double KaufmanER(const double &close[], int idx, int len)
{
   if(idx < len) return 0;
   double change = MathAbs(close[idx] - close[idx-len]);
   double vol = 0;
   for(int i=idx-len+1;i<=idx;i++) vol += MathAbs(close[i]-close[i-1]);
   return vol>0 ? change/vol : 0;
}
// sigma e abertura do dia de uma barra historica
bool DayParams(datetime barTime,double &open,double &sigUp,double &sigDn)
{
   MqlDateTime dt;TimeToStruct(barTime,dt);dt.hour=0;dt.min=0;dt.sec=0;
   datetime day=StructToTime(dt);
   int shift=iBarShift(_Symbol,PERIOD_D1,day,false);
   if(shift<0)return false;
   open=iOpen(_Symbol,PERIOD_D1,shift);
   MqlRates d[];int n=CopyRates(_Symbol,PERIOD_D1,shift+1,InpLookbackDays,d);
   if(n<20||open<=0)return false;
   double su=0,sd=0;int c=0;
   for(int i=0;i<n;i++){if(d[i].open<=0)continue;
      double ru=MathLog(d[i].high/d[i].open),rd=MathLog(d[i].open/d[i].low);
      su+=ru*ru;sd+=rd*rd;c++;}
   if(c==0)return false;
   sigUp=MathSqrt(su/c);sigDn=MathSqrt(sd/c);return true;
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
   if(g_open<=0 || g_sigUp<=0) return rates_total;
   double dayOpen=0,dayUp=0,dayDn=0;datetime curDay=0;
   double atr[]; ArraySetAsSeries(atr,true);
   if(CopyBuffer(g_atrHandle,0,0,1,atr)<1) return rates_total;
   double breachMin = InpBreachMult * atr[0];
   int start = MathMax(prev_calculated-1, InpERLength+InpMaxReclaim+2);
   for(int i=start;i<rates_total;i++)
   {
      BufBuy[i]=0; BufSell[i]=0;
      MqlDateTime bdt;TimeToStruct(time[i],bdt);bdt.hour=0;bdt.min=0;bdt.sec=0;
      datetime bd=StructToTime(bdt);
      if(bd!=curDay){curDay=bd;if(!DayParams(time[i],dayOpen,dayUp,dayDn))continue;}
      double er = KaufmanER(close,i,InpERLength);
      for(int s=-1;s<=1;s+=2)
      {
         double sig = (s>0? dayUp : dayDn);
         for(int t=1;t<15;t++)
         {
            if(g_tiers[t] < InpMinTier || g_tiers[t] > InpMaxTier) continue;
            double level = dayOpen * MathExp(s*g_tiers[t]*sig);
            // breach: preco passou do nivel alem do minimo, dentro da janela
            bool breached=false;
            for(int k=1;k<=InpMaxReclaim && i-k>=0;k++)
            {
               if(s>0 && high[i-k] > level+breachMin) breached=true;
               if(s<0 && low[i-k]  < level-breachMin) breached=true;
            }
            if(!breached) continue;
            // reclaim: fechamento de volta para dentro
            bool reclaim = (s>0? close[i] < level : close[i] > level);
            if(!reclaim) continue;
            // trend gate
            if(er > InpERMax && g_tiers[t] < InpBypassTier) continue;
            int slot = (s>0? t : 7+t);
            if(i - g_lastSignalBar[slot] < InpCooldown) continue;
            g_lastSignalBar[slot] = i;
            if(s>0) BufSell[i] = high[i] + atr[0]*0.2; // fade de alta
            else    BufBuy[i]  = low[i]  - atr[0]*0.2; // fade de baixa
         }
      }
   }
   return rates_total;
}
