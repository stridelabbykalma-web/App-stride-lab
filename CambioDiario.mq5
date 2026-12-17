//+------------------------------------------------------------------+
//|                                                 CambioDiario.mq5 |
//|  Muestra el cambio diario del simbolo (pips y %), separadores    |
//|  de dia, linea de referencia y el cambio de cada dia pasado.     |
//|  Compatible con MetaTrader 5 (y MT4 renombrando a .mq4).         |
//+------------------------------------------------------------------+
#property copyright "Cambio Diario"
#property version   "1.00"
#property strict
#property indicator_chart_window
#ifdef __MQL5__
#property indicator_buffers 0
#property indicator_plots   0
#endif

enum ENUM_BASE_CAMBIO
  {
   BASE_CIERRE_ANTERIOR = 0, // Cierre del dia anterior
   BASE_APERTURA_DIA    = 1  // Apertura del dia
  };

input ENUM_BASE_CAMBIO InpBase          = BASE_CIERRE_ANTERIOR; // Referencia del cambio
input int              InpDias          = 20;                   // Dias de historial a dibujar
input bool             InpSeparadores   = true;                 // Lineas verticales de cambio de dia
input bool             InpEtiquetas     = true;                 // Etiqueta con el cambio de cada dia
input bool             InpLineaRef      = true;                 // Linea horizontal de referencia de hoy
input bool             InpPanel         = true;                 // Panel con el cambio de hoy
input ENUM_BASE_CORNER InpEsquina       = CORNER_LEFT_UPPER;    // Esquina del panel
input int              InpPanelX        = 12;                   // Panel: distancia X
input int              InpPanelY        = 22;                   // Panel: distancia Y
input int              InpTamFuente     = 11;                   // Tamano de fuente del panel
input color            InpColorSube     = clrLimeGreen;         // Color dia alcista
input color            InpColorBaja     = clrTomato;            // Color dia bajista
input color            InpColorNeutro   = clrSilver;            // Color sin cambio / separadores
input double           InpAlertaPct     = 0.0;                  // Alerta si |cambio %| supera (0 = off)

string   PREF = "CambioDiario_";
datetime g_ultimoDia   = 0;
datetime g_diaAlertado = 0;

//+------------------------------------------------------------------+
int OnInit()
  {
   IndicatorSetString(INDICATOR_SHORTNAME, "Cambio Diario");
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   ObjectsDeleteAll(0, PREF);
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
double TamPip()
  {
   return((_Digits == 3 || _Digits == 5) ? _Point * 10.0 : _Point);
  }

//+------------------------------------------------------------------+
//| Cambio del dia "shift" (0 = hoy). Devuelve false si faltan datos |
//+------------------------------------------------------------------+
bool CambioDia(const int shift, double &base, double &dif, double &pct)
  {
   double cierre = iClose(_Symbol, PERIOD_D1, shift);
   base = (InpBase == BASE_APERTURA_DIA) ? iOpen(_Symbol, PERIOD_D1, shift)
                                         : iClose(_Symbol, PERIOD_D1, shift + 1);
   if(cierre <= 0.0 || base <= 0.0)
      return(false);
   dif = cierre - base;
   pct = dif / base * 100.0;
   return(true);
  }

//+------------------------------------------------------------------+
color ColorCambio(const double dif)
  {
   if(dif > 0.0) return(InpColorSube);
   if(dif < 0.0) return(InpColorBaja);
   return(InpColorNeutro);
  }

//+------------------------------------------------------------------+
string TextoPct(const double pct)
  {
   return((pct > 0.0 ? "+" : "") + DoubleToString(pct, 2) + "%");
  }

//+------------------------------------------------------------------+
void Crear(const string nombre, const ENUM_OBJECT tipo, const datetime t, const double precio)
  {
   if(ObjectFind(0, nombre) < 0)
     {
      ObjectCreate(0, nombre, tipo, 0, t, precio);
      ObjectSetInteger(0, nombre, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nombre, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nombre, OBJPROP_BACK, true);
     }
  }

//+------------------------------------------------------------------+
void DibujarDia(const int shift, const bool intradia)
  {
   datetime t = iTime(_Symbol, PERIOD_D1, shift);
   if(t <= 0)
      return;
   string id = IntegerToString(shift);

   if(InpSeparadores && intradia)
     {
      string n = PREF + "sep_" + id;
      Crear(n, OBJ_VLINE, t, 0.0);
      ObjectSetInteger(0, n, OBJPROP_TIME, 0, t);
      ObjectSetInteger(0, n, OBJPROP_COLOR, InpColorNeutro);
      ObjectSetInteger(0, n, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, n, OBJPROP_WIDTH, 1);
     }

   double base, dif, pct;
   if(InpEtiquetas && CambioDia(shift, base, dif, pct))
     {
      string n = PREF + "txt_" + id;
      double alto = iHigh(_Symbol, PERIOD_D1, shift);
      Crear(n, OBJ_TEXT, t, alto);
      ObjectSetInteger(0, n, OBJPROP_TIME, 0, t);
      ObjectSetDouble(0, n, OBJPROP_PRICE, 0, alto);
      ObjectSetInteger(0, n, OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
      ObjectSetString(0, n, OBJPROP_TEXT, " " + TextoPct(pct));
      ObjectSetString(0, n, OBJPROP_FONT, "Arial");
      ObjectSetInteger(0, n, OBJPROP_FONTSIZE, 8);
      ObjectSetInteger(0, n, OBJPROP_COLOR, ColorCambio(dif));
     }
  }

//+------------------------------------------------------------------+
void DibujarHoy()
  {
   double base, dif, pct;
   if(!CambioDia(0, base, dif, pct))
      return;

   if(InpLineaRef)
     {
      string n = PREF + "ref";
      Crear(n, OBJ_HLINE, 0, base);
      ObjectSetDouble(0, n, OBJPROP_PRICE, 0, base);
      ObjectSetInteger(0, n, OBJPROP_COLOR, InpColorNeutro);
      ObjectSetInteger(0, n, OBJPROP_STYLE, STYLE_DASH);
      ObjectSetString(0, n, OBJPROP_TEXT, "Referencia cambio diario");
     }

   if(InpPanel)
     {
      string n = PREF + "panel";
      if(ObjectFind(0, n) < 0)
        {
         ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, n, OBJPROP_HIDDEN, true);
        }
      bool derecha = (InpEsquina == CORNER_RIGHT_UPPER || InpEsquina == CORNER_RIGHT_LOWER);
      bool abajo   = (InpEsquina == CORNER_LEFT_LOWER  || InpEsquina == CORNER_RIGHT_LOWER);
      ENUM_ANCHOR_POINT ancla = derecha ? (abajo ? ANCHOR_RIGHT_LOWER : ANCHOR_RIGHT_UPPER)
                                        : (abajo ? ANCHOR_LEFT_LOWER  : ANCHOR_LEFT_UPPER);
      string texto = _Symbol + "  Cambio diario: " + TextoPct(pct) + "  (" +
                     (dif > 0.0 ? "+" : "") + DoubleToString(dif / TamPip(), 1) + " pips)";
      ObjectSetInteger(0, n, OBJPROP_CORNER, InpEsquina);
      ObjectSetInteger(0, n, OBJPROP_ANCHOR, ancla);
      ObjectSetInteger(0, n, OBJPROP_XDISTANCE, InpPanelX);
      ObjectSetInteger(0, n, OBJPROP_YDISTANCE, InpPanelY);
      ObjectSetString(0, n, OBJPROP_TEXT, texto);
      ObjectSetString(0, n, OBJPROP_FONT, "Arial Bold");
      ObjectSetInteger(0, n, OBJPROP_FONTSIZE, InpTamFuente);
      ObjectSetInteger(0, n, OBJPROP_COLOR, ColorCambio(dif));
     }

   datetime hoy = iTime(_Symbol, PERIOD_D1, 0);
   if(InpAlertaPct > 0.0 && MathAbs(pct) >= InpAlertaPct && g_diaAlertado != hoy)
     {
      g_diaAlertado = hoy;
      Alert(_Symbol, ": cambio diario ", TextoPct(pct), " (limite ", DoubleToString(InpAlertaPct, 2), "%)");
     }
  }

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
  {
   datetime hoy = iTime(_Symbol, PERIOD_D1, 0);
   if(hoy <= 0)
      return(0); // datos diarios aun no cargados: reintentar en el proximo tick

   bool intradia = (PeriodSeconds() < 86400);

   // Redibujar todo el historial al iniciar o cuando cambia el dia
   if(prev_calculated == 0 || hoy != g_ultimoDia)
     {
      ObjectsDeleteAll(0, PREF);
      int dias = MathMin(InpDias, iBars(_Symbol, PERIOD_D1) - 1);
      for(int i = 1; i < dias; i++)
         DibujarDia(i, intradia);
      g_ultimoDia = hoy;
     }

   // El dia en curso se actualiza en cada tick
   DibujarDia(0, intradia);
   DibujarHoy();
   ChartRedraw(0);
   return(rates_total);
  }
//+------------------------------------------------------------------+
