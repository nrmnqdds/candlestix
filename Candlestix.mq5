// Candlestix - optimized MT5 candle renderer.
// Derived from ThickWick.mq4 (Linuxser, 2007), based on Heiken Ashi.
// Original copyright 2004, MetaQuotes Software Corp.

#property copyright "Copyright 2004, MetaQuotes Software Corp."
#property link      "http://www.metaquotes.net"
#property strict
#property indicator_chart_window
#property indicator_buffers 7
#property indicator_plots   6
#define CANDLESTIX_VERSION_MAJOR "1" // x-release-please-major
#define CANDLESTIX_VERSION_MINOR "0" // x-release-please-minor
#property version CANDLESTIX_VERSION_MAJOR "." CANDLESTIX_VERSION_MINOR
#property description "Candlestix v1.0.2" // x-release-please-version

#include <Canvas\Canvas.mqh>

// Preserve the original six CopyBuffer indices; the canvas handles drawing.
#property indicator_type1 DRAW_NONE
#property indicator_type2 DRAW_NONE
#property indicator_type3 DRAW_NONE
#property indicator_type4 DRAW_NONE
#property indicator_type5 DRAW_NONE
#property indicator_type6 DRAW_NONE

input int   CandleWidth = 2;
input int   WickWidth = 1;
input color BullCandle = clrBlue;
input color BearCandle = clrRed;
input color BullWick = clrBlack;
input color BearWick = clrBlack;
input color HighLowColor = clrBlack;

// MT5 zoom ranges from 0 (most zoomed out) to 5 (most zoomed in).
const int ThickCandleScale=1;

// Buffers 0/1: direction-ordered wick endpoints; 2/3: Open/Close.
// Buffers 4/5: doji Low/High, otherwise EMPTY_VALUE.
double ExtMapBuffer1[];
double ExtMapBuffer2[];
double ExtMapBuffer3[];
double ExtMapBuffer4[];
double ExtMapBuffer5[];
double ExtMapBuffer6[];

// This time buffer shifts with the terminal-managed price buffers.
double BarTimes[];
datetime LastBarTime=0;
int CalculatedBars=0;
CCanvas CandleCanvas;
string CanvasName;
bool RedrawPending=false;
bool LayoutInvalid=true;
bool ViewportValid=false;
bool ProjectionValid=false;
ulong LastFrameAt=0;
struct ViewportState
  {
   int width;
   int height;
   int left_bar;
   int visible_bars;
   int scale;
   double price_min;
   double price_max;
  };
ViewportState LastViewport;
int AnchorBar=0;
int AnchorX=0;
int PixelsPerBar=0;
int YAtPriceMin=0;
double ProjectionPriceMin=0.0;
double PixelsPerPrice=0.0;
bool ChartStateSaved=false;
long SavedChartMode=0;
long SavedForeground=0;
long SavedColors[5];
ENUM_CHART_PROPERTY_INTEGER NativeColorProperties[5]=
  {CHART_COLOR_CHART_UP,CHART_COLOR_CHART_DOWN,
   CHART_COLOR_CANDLE_BULL,CHART_COLOR_CANDLE_BEAR,CHART_COLOR_CHART_LINE};

bool BindBuffer(const int index,double &buffer[],
                const ENUM_INDEXBUFFER_TYPE type)
  {
   return(SetIndexBuffer(index,buffer,type) &&
          ArraySetAsSeries(buffer,true));
  }

int InitializationFailed(const string operation)
  {
   PrintFormat("Candlestix: failed to %s (error %d).",
               operation,GetLastError());
   return(INIT_FAILED);
  }

// Retain native high/low autoscaling while hiding the native candles.
bool HideNativeCandles()
  {
   if(!ChartGetInteger(0,CHART_MODE,0,SavedChartMode) ||
      !ChartGetInteger(0,CHART_FOREGROUND,0,SavedForeground))
      return(false);
   for(int i=0;i<5;i++)
      if(!ChartGetInteger(0,NativeColorProperties[i],0,SavedColors[i]))
         return(false);

   ChartStateSaved=true;
   for(int i=0;i<5;i++)
      if(!ChartSetInteger(0,NativeColorProperties[i],clrNONE))
         return(false);
   return(ChartSetInteger(0,CHART_MODE,CHART_CANDLES) &&
          ChartSetInteger(0,CHART_FOREGROUND,false));
  }

// Leave settings the user changed while attached untouched.
void RestoreNativeCandles()
  {
   if(!ChartStateSaved)
      return;
   for(int i=0;i<5;i++)
      if((color)ChartGetInteger(0,NativeColorProperties[i])==clrNONE)
         ChartSetInteger(0,NativeColorProperties[i],SavedColors[i]);
   if(ChartGetInteger(0,CHART_MODE)==CHART_CANDLES)
      ChartSetInteger(0,CHART_MODE,SavedChartMode);
   if(!ChartGetInteger(0,CHART_FOREGROUND))
      ChartSetInteger(0,CHART_FOREGROUND,SavedForeground);
   ChartStateSaved=false;
  }

bool PrepareCanvas(const int width,const int height)
  {
   if(width<=0 || height<=0)
      return(false);

   if(ObjectFind(0,CanvasName)<0)
     {
      CandleCanvas.Destroy();
      if(!CandleCanvas.CreateBitmapLabel(0,0,CanvasName,0,0,width,height,
                                         COLOR_FORMAT_ARGB_NORMALIZE))
         return(false);
      // Visual background and click priority are independent in MT5.
      // Non-selectable bitmaps still intercept clicks, including transparent
      // pixels. Stay below drawings' default priority (0), even when the
      // canvas is created again after those drawings already exist.
      if(!ObjectSetInteger(0,CanvasName,OBJPROP_BACK,true) ||
         !ObjectSetInteger(0,CanvasName,OBJPROP_ZORDER,-1) ||
         !ObjectSetInteger(0,CanvasName,OBJPROP_SELECTABLE,false) ||
         !ObjectSetInteger(0,CanvasName,OBJPROP_HIDDEN,true) ||
         !ObjectSetString(0,CanvasName,OBJPROP_TOOLTIP,"\n"))
         return(false);
     }
   else if(CandleCanvas.Width()!=width || CandleCanvas.Height()!=height)
     {
      if(!CandleCanvas.Resize(width,height))
         return(false);
     }
   return(true);
  }

bool ReadViewport(ViewportState &view)
  {
   view.width=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   view.height=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   view.left_bar=(int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR);
   view.visible_bars=(int)ChartGetInteger(0,CHART_VISIBLE_BARS);
   view.scale=(int)ChartGetInteger(0,CHART_SCALE);
   view.price_min=ChartGetDouble(0,CHART_PRICE_MIN,0);
   view.price_max=ChartGetDouble(0,CHART_PRICE_MAX,0);
   return(view.width>0 && view.height>0 && view.left_bar>=0 &&
          view.visible_bars>0 && view.price_max>view.price_min);
  }

bool SameViewport(const ViewportState &a,const ViewportState &b)
  {
   return(a.width==b.width && a.height==b.height &&
          a.left_bar==b.left_bar && a.visible_bars==b.visible_bars &&
          a.scale==b.scale && a.price_min==b.price_min &&
          a.price_max==b.price_max);
  }

// Bar spacing depends on zoom, not pan position. Keep it across drag frames:
// measuring adjacent bars while the UI moves can produce a false zoom.
bool UpdateProjection(const ViewportState &view,const int available)
  {
   if(available<2)
      return(false);
   const int anchor=(int)MathMin(view.left_bar,available-2);
   if(BarTimes[anchor]<=0 || BarTimes[anchor+1]<=0)
      return(false);
   int x_min,y_min,x_max,y_max;
   const datetime stamp=(datetime)BarTimes[anchor];
   if(!ChartTimePriceToXY(0,0,stamp,view.price_min,x_min,y_min) ||
      !ChartTimePriceToXY(0,0,stamp,view.price_max,x_max,y_max))
      return(false);
   if(y_min<=y_max)
      return(false);
   int spacing=PixelsPerBar;
   if(spacing<=0 || !ViewportValid || LastViewport.scale!=view.scale)
     {
      int x_older,y_older;
      if(!ChartTimePriceToXY(0,0,(datetime)BarTimes[anchor+1],
                            view.price_min,x_older,y_older) ||
         x_min<=x_older || x_min!=x_max || y_min!=y_older)
         return(false);
      spacing=x_min-x_older;
     }
   const double price_scale=(double)(y_max-y_min)/(view.price_max-view.price_min);
   AnchorBar=anchor;
   AnchorX=x_min;
   PixelsPerBar=spacing;
   YAtPriceMin=y_min;
   ProjectionPriceMin=view.price_min;
   PixelsPerPrice=price_scale;
   ProjectionValid=true;
   return(true);
  }

void DrawSegment(const int bar,const double from,const double to,
                 const int width,const color segment_color)
  {
   if(segment_color==clrNONE || from==EMPTY_VALUE || to==EMPTY_VALUE)
      return;
   const int x=AnchorX+(AnchorBar-bar)*PixelsPerBar;
   const int y1=(int)MathRound(YAtPriceMin+(from-ProjectionPriceMin)*PixelsPerPrice);
   const int y2=(int)MathRound(YAtPriceMin+(to-ProjectionPriceMin)*PixelsPerPrice);
   const int left=x-width/2;
   CandleCanvas.FillRectangle(left,y1,left+width-1,y2,
                              ColorToARGB(segment_color,255));
  }

bool RenderCandles()
  {
   const ulong now=GetMicrosecondCount();
   // Coalesce events without clearing pending work before the next frame.
   if(LastFrameAt>0 && now-LastFrameAt<16000)
      return(true);
   ViewportState view;
   if(!ReadViewport(view))
      return(false);
   const bool geometry_changed=(LayoutInvalid || !ViewportValid ||
                                 !SameViewport(view,LastViewport));
   if(!RedrawPending && !geometry_changed)
      return(true);
   if(view.scale!=ThickCandleScale)
     {
      if(ChartStateSaved)
        {
         CandleCanvas.Erase(0);
         CandleCanvas.Update(false);
         RestoreNativeCandles();
         ChartRedraw();
        }
      LastViewport=view;
      ViewportValid=true;
      ProjectionValid=false;
      LayoutInvalid=false;
      RedrawPending=false;
      LastFrameAt=now;
      return(true);
     }
   if(!PrepareCanvas(view.width,view.height))
      return(false);
   const int available=(int)MathMin(CalculatedBars,ArraySize(BarTimes));
   if(CalculatedBars>10 && (geometry_changed || !ProjectionValid))
      if(!UpdateProjection(view,available))
         return(false);
   if(!ChartStateSaved && !HideNativeCandles())
      return(false);
   CandleCanvas.Erase(0);
   if(CalculatedBars>10)
     {
      const int left_bar=view.left_bar;
      // Include edge bars whose bodies may extend into the viewport.
      const int first=(int)MathMin(available-1,left_bar+2);
      const int last=(int)MathMax(0,left_bar-view.visible_bars-2);
      // Draw all wicks, then bodies, then dojis to preserve overlap order.
      for(int pass=0;pass<3;pass++)
         for(int bar=first;bar>=last;bar--)
           {
            if(BarTimes[bar]<=0)
               continue;
            const bool doji=(ExtMapBuffer5[bar]!=EMPTY_VALUE);
            if(pass==2)
              {
               if(doji)
                  DrawSegment(bar,ExtMapBuffer5[bar],ExtMapBuffer6[bar],
                              WickWidth,HighLowColor);
              }
            else if(!doji)
              {
               const bool bullish=(ExtMapBuffer3[bar]<ExtMapBuffer4[bar]);
               if(pass==0)
                  DrawSegment(bar,ExtMapBuffer1[bar],ExtMapBuffer2[bar],
                              WickWidth,(bullish ? BullWick : BearWick));
               else
                  DrawSegment(bar,ExtMapBuffer3[bar],ExtMapBuffer4[bar],
                              CandleWidth,(bullish ? BullCandle : BearCandle));
              }
           }
     }
   CandleCanvas.Update();
   LastViewport=view;
   ViewportValid=true;
   LayoutInvalid=false;
   RedrawPending=false;
   LastFrameAt=now;
   return(true);
  }

int OnInit()
  {
   if(CandleWidth<1 || CandleWidth>5 || WickWidth<1 || WickWidth>5)
     {
      Print("Candlestix: CandleWidth and WickWidth must be from 1 to 5.");
      return(INIT_PARAMETERS_INCORRECT);
     }

   ResetLastError();
   LastBarTime=0;
   CalculatedBars=0;
   RedrawPending=false;
   LayoutInvalid=true;
   ViewportValid=false;
   ProjectionValid=false;
   LastFrameAt=0;
   ChartStateSaved=false;
   CanvasName="Candlestix_"+(string)ChartID()+"_"+(string)GetMicrosecondCount();
   if(!BindBuffer(0,ExtMapBuffer1,INDICATOR_DATA) ||
      !BindBuffer(1,ExtMapBuffer2,INDICATOR_DATA) ||
      !BindBuffer(2,ExtMapBuffer3,INDICATOR_DATA) ||
      !BindBuffer(3,ExtMapBuffer4,INDICATOR_DATA) ||
      !BindBuffer(4,ExtMapBuffer5,INDICATOR_DATA) ||
      !BindBuffer(5,ExtMapBuffer6,INDICATOR_DATA) ||
      !BindBuffer(6,BarTimes,INDICATOR_CALCULATIONS))
      return(InitializationFailed("bind indicator buffers"));

   if(!IndicatorSetString(INDICATOR_SHORTNAME,"Candlestix") ||
      !IndicatorSetInteger(INDICATOR_DIGITS,_Digits))
      return(InitializationFailed("set indicator properties"));

   for(int plot=0;plot<6;plot++)
     {
      if(!PlotIndexSetInteger(plot,PLOT_SHOW_DATA,false) ||
         !PlotIndexSetInteger(plot,PLOT_DRAW_BEGIN,0) ||
         !PlotIndexSetDouble(plot,PLOT_EMPTY_VALUE,EMPTY_VALUE))
         return(InitializationFailed("configure plot visibility"));
     }

   if(!PrepareCanvas((int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS),
                     (int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0)))
      return(InitializationFailed("create candle drawing surface"));
   CandleCanvas.Erase(0);
   CandleCanvas.Update(false);
   // Poll viewport movement between chart events; unchanged frames are skipped.
   if(!EventSetMillisecondTimer(16))
      return(InitializationFailed("start canvas refresh timer"));
   RedrawPending=true;

   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   CandleCanvas.Destroy();
   if(CanvasName!="")
      ObjectDelete(0,CanvasName);
   RestoreNativeCandles();
   ChartRedraw();
  }

void OnChartEvent(const int id,const long &lparam,const double &dparam,
                  const string &sparam)
  {
   if(id==CHARTEVENT_CHART_CHANGE)
     {
      LayoutInvalid=true;
      RenderCandles();
     }
  }

void OnTimer()
  {
   RenderCandles();
  }

void ClearBuffers()
  {
   ArrayInitialize(ExtMapBuffer1,EMPTY_VALUE);
   ArrayInitialize(ExtMapBuffer2,EMPTY_VALUE);
   ArrayInitialize(ExtMapBuffer3,EMPTY_VALUE);
   ArrayInitialize(ExtMapBuffer4,EMPTY_VALUE);
   ArrayInitialize(ExtMapBuffer5,EMPTY_VALUE);
   ArrayInitialize(ExtMapBuffer6,EMPTY_VALUE);
   ArrayInitialize(BarTimes,0.0);
  }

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
   // Index 0 is the forming candle; index 1 is the last closed candle.
   ArraySetAsSeries(time,true);
   ArraySetAsSeries(open,true);
   ArraySetAsSeries(high,true);
   ArraySetAsSeries(low,true);
   ArraySetAsSeries(close,true);

   const bool reset=(prev_calculated<=0 || prev_calculated>rates_total ||
                     (rates_total>0 && time[0]<LastBarTime));
   if(reset)
     {
      ClearBuffers();
      LastBarTime=0;
      ProjectionValid=false;
     }

   // Match the original minimum history requirement; no drawing offset.
   if(rates_total<=10)
     {
      CalculatedBars=0;
      RedrawPending=true;
      return(0);
     }

   int pos=rates_total-1;
   if(!reset)
     {
      pos=MathMin(rates_total-1,rates_total-prev_calculated);
      if(time[0]!=LastBarTime)
        {
         // Find the former live bar even when the total bar count is capped.
         int shifted=0;
         while(shifted<rates_total-1 && time[shifted]>LastBarTime)
            shifted++;
         pos=MathMax(pos,shifted);
        }
     }

   for(;pos>=0;pos--)
     {
      // The forming candle can switch between bull, bear, and doji.
      ExtMapBuffer5[pos]=EMPTY_VALUE;
      ExtMapBuffer6[pos]=EMPTY_VALUE;
      BarTimes[pos]=(double)time[pos];

      // Exact dojis have a HighLowColor wick and no open/close body.
      if(open[pos]==close[pos])
        {
         ExtMapBuffer1[pos]=EMPTY_VALUE;
         ExtMapBuffer2[pos]=EMPTY_VALUE;
         ExtMapBuffer3[pos]=EMPTY_VALUE;
         ExtMapBuffer4[pos]=EMPTY_VALUE;
         ExtMapBuffer5[pos]=low[pos];
         ExtMapBuffer6[pos]=high[pos];
        }
      else
        {
         const bool bullish=(open[pos]<close[pos]);
         ExtMapBuffer1[pos]=(bullish ? low[pos] : high[pos]);
         ExtMapBuffer2[pos]=(bullish ? high[pos] : low[pos]);
         ExtMapBuffer3[pos]=open[pos];
         ExtMapBuffer4[pos]=close[pos];
        }
     }

   LastBarTime=time[0];
   CalculatedBars=rates_total;
   RedrawPending=true;
   RenderCandles();
   return(rates_total);
  }
