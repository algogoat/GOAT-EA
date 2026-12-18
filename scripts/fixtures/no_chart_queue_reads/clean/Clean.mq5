// Clean fixture for scripts/test_no_chart_queue_reads.cjs (B58 source check v1): the four roots (OnTick, OnTimer,
// OnChartEvent, OnTradeTransaction) reach only builtins classified free, trade or pure, so the check must PASS here.
// Forbidden names inside comments must not count: ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0); ObjectFind(0,"CLEAN");
/* EventChartCustom(0,0,0,0.0,""); ObjectsDeleteAll(0,"CLEAN"); ChartGetString(0,CHART_COMMENT); */
// The /*MUT:...*/ markers are comments here; scripts/test_no_chart_queue_reads_mutations.cjs swaps each one for code.
#property strict
#include "CleanLib.mqh"

#define CLEAN_MID(sym) ((SymbolInfoDouble(sym,SYMBOL_BID)+SymbolInfoDouble(sym,SYMBOL_ASK))/2.0)
/*MUT:define*/

input double InpLots=0.01;
CCleanBook   g_book;

// OnInit and OnDeinit are out of scope by the ruling: these calls are reached from no root.
int OnInit()
  {
   long width=ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);
   EventSetTimer(1);
   return(width>=0 ? INIT_SUCCEEDED : INIT_FAILED);
  }

void OnDeinit(const int reason)
  {
   ObjectsDeleteAll(0,"CLEAN");
  }

// Never called: a forbidden call placed here is unreachable, so it must not count.
void CleanNeverCalled()
  {
   /*MUT:unreached*/
  }

double CleanSpreadPoints(const string sym)
  {
   double point=SymbolInfoDouble(sym,SYMBOL_POINT);
   if(point<=0.0) return(0.0);
   return(NormalizeDouble((SymbolInfoDouble(sym,SYMBOL_ASK)-SymbolInfoDouble(sym,SYMBOL_BID))/point,1));
  }

// Reached only from OnTimer.
void CleanTimerOnly()
  {
   /*MUT:timer*/
   if(!GlobalVariableCheck("CLEAN_HEARTBEAT")) GlobalVariableSet("CLEAN_HEARTBEAT",0.0);
   GlobalVariableSet("CLEAN_HEARTBEAT",(double)TimeGMT());
  }

bool CleanOpen(const string sym,const double lots)
  {
   MqlTradeRequest req;
   MqlTradeResult  res;
   ZeroMemory(req);
   ZeroMemory(res);
   req.action=TRADE_ACTION_DEAL;
   req.symbol=sym;
   req.volume=lots;
   req.type=ORDER_TYPE_BUY;
   req.price=SymbolInfoDouble(sym,SYMBOL_ASK);
   req.comment="ObjectFind(0,\"CLEAN\") inside a string literal must not count";
   return(OrderSend(req,res));
  }

void OnTick()
  {
   /*MUT:tick*/
   string note="ChartGetString(0,CHART_COMMENT) and EventChartCustom(0,0,0,0.0,\"x\") are text here";
   double mid=CLEAN_MID(_Symbol);
   g_book.Step(mid);
   if(PositionsTotal()==0 && CleanSpreadPoints(_Symbol)<20.0 && StringLen(note)>0)
      CleanOpen(_Symbol,InpLots);
  }

void OnTimer()
  {
   CleanTimerOnly();
   double equity=AccountInfoDouble(ACCOUNT_EQUITY);
   if(equity>0.0 && TerminalInfoInteger(TERMINAL_CONNECTED)!=0) g_book.Mark(MathMax(equity,0.0));
  }

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(id==CHARTEVENT_KEYDOWN && lparam==27) g_book.Reset();
   if(id==CHARTEVENT_CUSTOM+1) GlobalVariableSet("CLEAN_EVENT",(double)StringToInteger(sparam));
  }

void OnTradeTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,const MqlTradeResult &result)
  {
   /*MUT:transaction*/
   if(trans.type!=TRADE_TRANSACTION_DEAL_ADD) return;
   if(HistoryDealSelect(trans.deal))
      g_book.Book(HistoryDealGetDouble(trans.deal,DEAL_PROFIT));
  }
