#define GOAT_STUDIO_UNIFIED_V147 1
#define GOAT_SEQUENCE_EXPORT_V148 1
#define GOAT_ORPHAN_RECOVERY_V149 1
#define GOAT_MONITOR_ONBOARDING_V149 1
#define GOAT_TESTER_SEMANTIC_V149 1
#define GOAT_CONTROL_FEEDBACK_V149 1
#define GOAT_RESEARCH_OUTCOME_V149 1
#define   GOAT_VERSION_LABEL "1.49"
#define   GOAT_DEFAULT_BIAS_MODE Bias_Opens
#define   GOAT_AI_SIGNAL_FILTER_V147 1
// Terminal isolation: per-terminal/account Common batch state and per-login
// credential. The shared pre-isolation credential is read only for migration.
#define GOAT_TERMINAL_ISOLATION_V149 1
#define GOAT_API_BEARER_LEGACY_FILE "GOAT\\Credentials\\api-bearer-v149.token"
#define GOAT_API_BEARER_FILE GOATApiBearerFile()
#include "GOAT_Inputs_Definitions.mqh"
// B44 item 9 (goatai#2350): no modal Alert() on a deploy-mode path. Every Alert(...) compiled after this line, in this
// file and in every include below it, goes through GoatDeployNotice (defined, with #undef Alert, at the end of this
// file): in deploy mode it is a Print plus a deployment journal line, anywhere else it is the same Alert as before.
void GoatDeployNotice(const string goat_notice_text);
#define Alert(goat_alert_text) GoatDeployNotice(goat_alert_text)
#define   GOAT_BUILD_ID "V1.49-DW1R2"
#define GOAT_CANCEL_ORIGIN_V149
#define GOAT_CONFIG_REPORT_START_V149
// FU35: bounded idle confirmation before CANCELLED_RECONCILE, and the
// EvidenceEnd export setting (one shared export boundary per batch).
#define GOAT_STOP_CONFIRM_V149
#define GOAT_EVIDENCE_END_V149
// BR41: the tester/optimization bias reader applies the live wire gate at the run's own
// Bias_threshold, so recorded bias reaches the bias logic exactly as live would (goatai#1885).
#define GOAT_RECORDED_BIAS_LIVE_GATE_V149
#include "GOAT_SequencePackage.mqh"
#include "GOATEvidenceEnd.mqh"
sinput bool Dashboard_Resume_Saved=false; // Resume saved dashboard without startup prompts
input long GOAT_FitnessRunNonce=0;         // Internal: per-run tester fitness key, set by OnTesterInit
long g_goat_fitness_nonce=0;
#define   GOAT_BUILD_MARKER "DW1R2"
//----------------------------------------------------------------------------------------------------------------------------------------------------
#property copyright        "GOATedge.ai"
#property link             "https://www.goatedge.ai"//"https://www.Biiionic.com"
#property version          version_
#property strict
#property icon             "GOAT.ico"
#property tester_no_cache
#property description      "-> Global Optimization Algorithmic Trader"
#property description      " "
#property description      " "
//----------------------------------------------------------------------------------------------------------------------------------------------------
//#include <mql4compat.mqh>
#include <Canvas\png.mqh>
#include <Math\Stat\Math.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\OrderInfo.mqh>
#include <Trade\Trade.mqh>
#include <ControlsPlus\Defines.mqh>
#undef CONTROLS_LISTITEM_COLOR_TEXT
#undef CONTROLS_LISTITEM_COLOR_TEXT_SEL
#undef CONTROLS_LISTITEM_COLOR_BG
#undef CONTROLS_LISTITEM_COLOR_BG_SEL
#undef CONTROLS_LIST_COLOR_BG
#undef CONTROLS_LIST_COLOR_BORDER
#undef CONTROLS_DIALOG_COLOR_BORDER_LIGHT
#undef CONTROLS_DIALOG_COLOR_BORDER_DARK
#undef CONTROLS_DIALOG_COLOR_BG
#undef CONTROLS_DIALOG_COLOR_CAPTION_TEXT
#undef CONTROLS_DIALOG_COLOR_CLIENT_BG
#undef CONTROLS_DIALOG_COLOR_CLIENT_BORDER
#define CONTROLS_LISTITEM_COLOR_TEXT        C'168,184,201'
#define CONTROLS_LISTITEM_COLOR_TEXT_SEL    C'238,244,250'
#define CONTROLS_LISTITEM_COLOR_BG          C'11,20,32'
#define CONTROLS_LISTITEM_COLOR_BG_SEL      C'17,47,68'
#define CONTROLS_LIST_COLOR_BG              C'8,15,25'
#define CONTROLS_LIST_COLOR_BORDER          C'35,51,72'
#define CONTROLS_DIALOG_COLOR_BORDER_LIGHT  C'43,72,96'
#define CONTROLS_DIALOG_COLOR_BORDER_DARK   C'15,29,44'
#define CONTROLS_DIALOG_COLOR_BG            C'8,19,32'
#define CONTROLS_DIALOG_COLOR_CAPTION_TEXT  C'231,238,246'
#define CONTROLS_DIALOG_COLOR_CLIENT_BG     C'6,10,18'
#define CONTROLS_DIALOG_COLOR_CLIENT_BORDER C'35,51,72'
#include "GOATOptimizationInputs.mqh"
#include "Optimizer.mqh"
#define GOAT_DASH_AI_LAUNCH_POLICY_V147 1
#define GOAT_DEPLOY_STARTUP_DIAGNOSTICS 1
#include "Dashboard.mqh"
#define GOAT_AI_WIRE_V2_RELEASE_ADMITTED_POINTER 1
#define GOAT_AI_WIRE_V2_DEMO_RAW_SUPPORTED 1
#include "GOATAIWireV2.mqh"
#include "GOAT_DecisionWindows.mqh"
#include "GOATStudioUI.mqh"
#include "GOATStudioCompletion.mqh"
#undef PANEL_WIDTH
#define PANEL_WIDTH (340)
//#include "XmlProcessor.mqh"
//#include "MTTester.mqh"
//#include <Canvas\iCanvas_CB.mqh> // https://www.mql5.com/ru/code/22164
//#include <fxsaber\MultiTester\MTTester.mqh //#include "MTTester.mqh"
//----------------------------------------------------------------------------------------------------------------------------------------------------
//string MetatraderKey="nsdqfddtlcvdusknzzlrvcpnbq468200|sbiiionic.com|47";
string MetatraderKey="xnwrqlvsugfkeglpyhndyoafci786096|sgoatalgo.com|15";
//In Case Website is Down for how many days the verified client can use the software
int ServerBreakDownDays=1;
// File to be Included
//#resource "\\Experts\\MPTS - GOAT\\Validation Libary biiionic.ex5"    // not working since its script file
//#import "Validation Libary biiionic.ex5"
//#import "Validation Libary goatalgo.ex5"
 //bool OnlineValidationFunction(string productKey,int gracePeriodDays,bool init);
//#import
//+------------------------------------------------------------------+
//#resource "\\Experts\\MPTS - Vince Eger\\G Definitions.ex5"
//#resource "\\Libraries\\G Definitions.ex5"
//#resource "\\G Definitions.ex5"
//#import   "::G Definitions.ex5"
// double func();
//#import
//#resource "\\Experts\\MPTS - GOAT\\GOAT Logo short.png" as uchar LOGO_png_data[]
//#resource "\\Experts\\MPTS - GOAT\\GOAT Name BG.png" as uchar LOGO_png_data[]
//#resource "\\Experts\\MPTS - GOAT\\KID Name BG.png" as uchar LOGO_png_data[]
//#resource "\\Experts\\MPTS - GOAT\\GOAT Gradient Logo.png" as uchar LOGO_png_data[]
#resource "GOAT Gradient Logo.png" as uchar LOGO_png_data[]
#resource "GOAT Head Transparent.png" as uchar PANEL_LOGO_png_data[]
CPng EA_LOGO(LOGO_png_data);
CPng PANEL_LOGO(PANEL_LOGO_png_data);
bool GOAT_PANEL_LOGO_READY=false;

color GOAT_UI_SECTION_BACK   =C'9,24,39';
color GOAT_UI_SECTION_BORDER =C'35,77,103';
color GOAT_UI_SECTION_TEXT   =C'97,207,244';
color GOAT_UI_MUTED_TEXT     =C'154,171,190';
color GOAT_UI_INFO_BACK      =C'10,21,35';
color GOAT_UI_BUY_HEADER     =C'11,71,58';
color GOAT_UI_SELL_HEADER    =C'78,30,43';
color GOAT_UI_AI_BACK        =C'34,28,14';
color GOAT_UI_AI_BORDER      =C'104,81,29';
color GOAT_UI_AI_TEXT        =C'245,201,91';
color GOAT_UI_BUTTON_BACK    =C'14,31,49';

bool  g_PerformanceProfileTester=false;
ulong g_PerfLotSolverUS=0,g_PerfLotSolverCalls=0;
ulong g_PerfMLPSUS=0,g_PerfMLPSCalls=0;
ulong g_PerfTrailingUS=0,g_PerfTrailingCalls=0;
ulong g_PerfSignalUS=0,g_PerfSignalCalls=0;
ulong g_TSLBuySkipped=0,g_TSLSellSkipped=0;

void GoatPerformanceReset()
  {
   g_PerfLotSolverUS=g_PerfLotSolverCalls=0;
   g_PerfMLPSUS=g_PerfMLPSCalls=0;
   g_PerfTrailingUS=g_PerfTrailingCalls=0;
   g_PerfSignalUS=g_PerfSignalCalls=0;
   g_TSLBuySkipped=g_TSLSellSkipped=0;
  }

void GoatPerformanceRecord(ulong &total_us,ulong &calls,const ulong started_us)
  {
   if(!g_PerformanceProfileTester) return;
   total_us+=GetMicrosecondCount()-started_us;
   calls++;
  }

void GoatPerformancePrintSummary()
  {
   if(!g_PerformanceProfileTester) return;

   double lot_avg=(g_PerfLotSolverCalls>0) ? (double)g_PerfLotSolverUS/(double)g_PerfLotSolverCalls : 0.0;
   double mlps_avg=(g_PerfMLPSCalls>0) ? (double)g_PerfMLPSUS/(double)g_PerfMLPSCalls : 0.0;
   double trailing_avg=(g_PerfTrailingCalls>0) ? (double)g_PerfTrailingUS/(double)g_PerfTrailingCalls : 0.0;
   double signal_avg=(g_PerfSignalCalls>0) ? (double)g_PerfSignalUS/(double)g_PerfSignalCalls : 0.0;

   PrintFormat("GOAT PERF SUMMARY: lot_solver_us=%I64u calls=%I64u avg_us=%.2f; mlps_us=%I64u calls=%I64u avg_us=%.2f; trailing_us=%I64u calls=%I64u avg_us=%.2f; signal_us=%I64u calls=%I64u avg_us=%.2f; tsl_skipped_buy=%I64u tsl_skipped_sell=%I64u",
               g_PerfLotSolverUS,g_PerfLotSolverCalls,lot_avg,
               g_PerfMLPSUS,g_PerfMLPSCalls,mlps_avg,
               g_PerfTrailingUS,g_PerfTrailingCalls,trailing_avg,
               g_PerfSignalUS,g_PerfSignalCalls,signal_avg,
               g_TSLBuySkipped,g_TSLSellSkipped);
  }
//#resource "\\Files\\GOAT_News.csv" as string abc
#resource "\\Indicators\\MACD - GOAT 2.ex5"
string MACD_Path        = "::Indicators\\MACD - GOAT 2.ex5";                    // MACD Indicator Path
//---------------------------------------------------------------------------------------------------------------------------------------------------
int DashboardTradePermissionMask(void)
  {
   int mask=0;
   if(DashboardTradeAllowBuy)  mask|=GOAT_DASH_TRADE_ALLOW_BUY;
   if(DashboardTradeAllowSell) mask|=GOAT_DASH_TRADE_ALLOW_SELL;
   return mask;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool DashboardTradeAllowed(const int op)
  {
   if(op==OP_BUY)  return DashboardTradeAllowBuy;
   if(op==OP_SELL) return DashboardTradeAllowSell;
   return true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int DashboardNormalizeExposurePolicyMode(const int mode)
  {
   if(mode<GOAT_EXPOSURE_ALLOW || mode>GOAT_EXPOSURE_CURRENCY_DIRECTION)
      return GOAT_EXPOSURE_ALLOW;
   return mode;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool DashboardSymbolCurrencies(const string symbol,string &base,string &quote)
  {
   if(StringLen(symbol)<6) return false;
   base=StringSubstr(symbol,0,3);
   quote=StringSubstr(symbol,3,3);
   StringToUpper(base);
   StringToUpper(quote);
   return(base!="" && quote!="");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int DashboardCurrencySideForTrade(const string symbol,const int op,const string currency)
  {
   string base="",quote="";
   if(!DashboardSymbolCurrencies(symbol,base,quote)) return 0;
   if(currency==base)  return(op==OP_BUY ? 1 : -1);
   if(currency==quote) return(op==OP_BUY ? -1 : 1);
   return 0;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool DashboardRegisteredPortfolioPosition(const long magic,const string symbol)
  {
   if(magic<=0 || symbol=="") return false;
   for(int i=GlobalVariablesTotal()-1;i>=0;--i)
   {
      string gv_name=GlobalVariableName(i);
      long gv_magic=0;
      string gv_symbol="",gv_field="";
      if(!GoatParseChildGVName(gv_name,gv_magic,gv_symbol,gv_field)) continue;
      if(gv_field!=GOAT_GV_FIELD_CID)                                continue;
      if(gv_magic!=magic || gv_symbol!=symbol)                        continue;
      if(GoatTruncateCidValue((long)GlobalVariableGet(gv_name))<=0)   continue;
      return true;
   }
   return false;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// A new child's magic, unique by construction (B44; Exp 03, 2026-10-12: 36 charts cold-started together,
// ChartWindowsHandle(0) returned 0 under load and two children seeded in one GetTickCount tick drew the same
// MathRand()+9+ChartWindowsHandle(0) magic, so the dashboard refused one of them on every launch).
// The value is a polynomial hash of "<n>#<chart id>#<salt>" modulo 2^31-1, a positive int. n steps on while a
// <Key>_ID_<magic>_<symbol>_CID record of another chart already holds the value. A magic restored from this chart's
// own CID record is found before this and still wins (live children keep theirs).
// B45 (GOAT-EA#227 review item 4): the salt (GoatChildMagicSalt) is the account login and a hash of this terminal's
// data path. A saved profile carries fixed chart ids (id= in each .chr), so two terminals on one login loaded from
// the same profile drew the same magic from the chart id alone; each terminal's CID records are its own, and the
// open-position check only sees a magic once one of them has traded. Upgrade: a chart with a CID record restores its
// magic before any derivation, so a running child keeps its magic and its open positions.
string GoatChildMagicSalt(void)
  {
   string salt_path=TerminalInfoString(TERMINAL_DATA_PATH);
   long salt_hash=0;
   for(int salt_k=0;salt_k<StringLen(salt_path);salt_k++)
      salt_hash=(salt_hash*48271+StringGetCharacter(salt_path,salt_k))%2147483647;
   return IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"@"+IntegerToString(salt_hash);
  }
int GoatChildMagicCandidate(const long magic_chart,const int magic_n,const string magic_salt)
  {
   string magic_text=IntegerToString(magic_n)+"#"+IntegerToString(magic_chart)+"#"+magic_salt;
   long magic_hash=0;
   for(int magic_k=0;magic_k<StringLen(magic_text);magic_k++)
      magic_hash=(magic_hash*48271+StringGetCharacter(magic_text,magic_k))%2147483647;
   return (int)magic_hash;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool GoatChildMagicHeld(const int magic_value,const long magic_chart)
  {
   // B44 condition 3 (goatai#2350 6127809765): a magic an open position or a pending order of this account already
   // carries is held too, whether or not a CID record names it (a chart closed with trades left open).
   for(int magic_p=PositionsTotal()-1;magic_p>=0;--magic_p)
      if(PositionGetTicket(magic_p)>0 && PositionGetInteger(POSITION_MAGIC)==magic_value) return true;
   for(int magic_o=OrdersTotal()-1;magic_o>=0;--magic_o)
      if(OrderGetTicket(magic_o)>0 && OrderGetInteger(ORDER_MAGIC)==magic_value) return true;
   long magic_cid=GoatTruncateCidValue(magic_chart);
   for(int magic_i=GlobalVariablesTotal()-1;magic_i>=0;--magic_i)
   {
      string magic_gv=GlobalVariableName(magic_i);
      long magic_held=0;
      string magic_symbol="",magic_field="";
      if(!GoatParseChildGVName(magic_gv,magic_held,magic_symbol,magic_field)) continue;
      if(magic_field!=GOAT_GV_FIELD_CID || magic_held!=magic_value)           continue;
      if(GoatTruncateCidValue((long)GlobalVariableGet(magic_gv))!=magic_cid)  return true;
   }
   return false;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int GoatDeriveChildMagic(const long magic_chart,const string magic_salt)
  {
   for(int magic_n=0;magic_n<1000;magic_n++)
   {
      int magic_value=GoatChildMagicCandidate(magic_chart,magic_n,magic_salt);
      if(magic_value>0 && !GoatChildMagicHeld(magic_value,magic_chart)) return magic_value;
   }
   // Unreachable short of 1000 held candidates; still a positive, chart-derived value.
   int magic_last=GoatChildMagicCandidate(magic_chart,1000,magic_salt);
   return (magic_last>0 ? magic_last : 1);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B46 (goatai#2350 6186284858, Claude-Mac's B45 review): a missing or duplicate CID record fails closed.
// Before B46 a chart with no CID record derived a fresh magic (GoatDeriveChildMagic skips the magics of open positions)
// and could start a new sequence on top of positions it no longer manages, and two CID records naming one chart and
// symbol were settled by GoatFindMagicByCid's first match. GoatCidGuardRefuses() now refuses NEW sequences while:
// - cid_duplicate: this chart and symbol has more than one <Key>_ID_<magic>_<Symbol()>_CID record, or its one record
//   names a magic other than the one it runs (MAGIC1);
// - orphan_suspected: an open position or pending order on Symbol() carries a GOAT magic, other than MAGIC1, that no
//   valid CID record of this terminal maps (a record of any symbol whose value is a chart id > 0) and that no other
//   terminal on this login has claimed (GoatCidGuardClaimPath, in Common\Files: positions are the account's, and one
//   login may run two terminals since B45).
// GOAT magic: a positive 31-bit magic (every GOAT magic is: GoatChildMagicCandidate is mod 2^31-1, the tester's
// MathRand()+9 is below 32777) that is GOAT's by evidence: a <Key>_ID_<magic>_* record of any field on this terminal, a
// claim file for it, or a GOAT level comment on the position or order ("<Strat> Buy Lvl NN" / "<Strat> Sell Lvl NN",
// OpenPosition's Desc_lvl, or a prefix of this chart's own tag where the broker cut the comment). Manual trades (magic
// 0) and other EAs' trades carry none of that. A magic another chart's valid CID record maps is normal multi-chart use.
// Only NEW sequences are refused: every new real or virtual sequence and every virtual-to-real promotion passes
// DashboardEntryAllowed, and adds to a running sequence, trailing, TP/SL, MLPS and closes never do. The refusal is
// re-checked every 5 s and at each entry decision and holds until the records are resolved. It is shown in the journal
// ("GOAT CID guard v1:" once per change, plus the deployment diagnostics line), on the panel and as the dashboard row
// status. A running chart re-writes its own CID record when it is missing (a dashboard launch or removal deletes every
// <Key>_ID_ record, GoatDeleteDashboardBusData), so that wipe does not orphan a sibling chart's positions for long.
// Live charts only: tester, optimization and forward passes never evaluate it, so backtests are unchanged.
// B47 (goatai#2350, Claude-Mac's B46 review) closes the paths that still masked an orphan:
// - a CID record maps its magic only while its chart is open in this terminal with an EA on it (GoatCidGuardLiveCharts:
//   ChartFirst/ChartNext, compared as the truncated ids the records store). A chart closed with trades open and reopened
//   under a new chart id no longer exempts the old magic through its stale record;
// - a claim carries a heartbeat: the running chart re-stamps it every GOAT_CID_CLAIM_HEARTBEAT_MS from OnTimer, and a
//   claim older than GOAT_CID_CLAIM_STALE_SEC is unowned. The clock is TimeGMT(): the PC's own clock, the same for every
//   terminal that shares this Common\Files folder (TimeCurrent is per broker and stops between ticks). A stamp more than
//   GOAT_CID_CLAIM_FUTURE_SEC ahead (the clock stepped back) is unreadable; the writer re-stamps within 5 s either way;
// - a claim file that cannot be opened or parsed is not "no claim": it is GOAT evidence with no owner, so it refuses;
// - no claim is written while the account login is 0 (not yet connected);
// - under cid_duplicate the running sequence's owner is ambiguous: its adds (grid and rescue, every real
//   SEQUENCE::Add_Level) are frozen and logged once per side (add_frozen); closes, stops, trailing and MLPS still run.
#define GOAT_CID_GUARD_RECHECK_MS 5000
#define GOAT_CID_CLAIM_HEARTBEAT_MS 5000      // B47: a running chart re-stamps its claim this often (OnTimer)
#define GOAT_CID_CLAIM_STALE_SEC    180       // B47: a claim not re-stamped for this long is unowned
#define GOAT_CID_CLAIM_FUTURE_SEC   30        // B47: a stamp further ahead than this (clock stepped back) is unreadable
#define GOAT_CID_CHART_WALK_MAX     1000      // B47: the open-chart walk stops after this many charts
#define GOAT_CID_ADD_RECHECK_MS     1000      // B47: an add re-evaluates the guard when its last check is older than this
#define GOAT_CID_CLAIM_NONE         0
#define GOAT_CID_CLAIM_FRESH        1
#define GOAT_CID_CLAIM_STALE        2
#define GOAT_CID_CLAIM_UNREADABLE   3
string g_GoatCidGuardReason="";        // "", "orphan_suspected" or "cid_duplicate"
string g_GoatCidGuardDetail="";
uint   g_GoatCidGuardCheckedMs=0;
bool   g_GoatCidGuardChecked=false;
uint   g_GoatCidGuardClaimedMs=0;
bool   g_GoatCidGuardClaimed=false;
bool   g_GoatCidGuardFreezeLogged[2]={false,false};
bool GoatCidGuardHas(const long &cidg_list[],const long cidg_value)
  {
   for(int cidg_i=ArraySize(cidg_list)-1;cidg_i>=0;--cidg_i) if(cidg_list[cidg_i]==cidg_value) return true;
   return false;
  }
void GoatCidGuardAdd(long &cidg_list[],const long cidg_value)
  {
   if(GoatCidGuardHas(cidg_list,cidg_value)) return;
   int cidg_n=ArraySize(cidg_list);
   ArrayResize(cidg_list,cidg_n+1);
   cidg_list[cidg_n]=cidg_value;
  }
string GoatCidGuardJoin(const long &cidg_list[])
  {
   string cidg_text="";
   for(int cidg_i=0;cidg_i<ArraySize(cidg_list);cidg_i++) cidg_text+=(cidg_i>0 ? "," : "")+IntegerToString(cidg_list[cidg_i]);
   return cidg_text;
  }
bool GoatCidGuardGoatComment(const string cidg_comment)
  {
   if(StringFind(cidg_comment," Buy Lvl ")>=0 || StringFind(cidg_comment," Sell Lvl ")>=0) return true;
   if(StringLen(cidg_comment)<6) return false;
   return(StringFind(Strat+" Buy Lvl ",cidg_comment)==0 || StringFind(Strat+" Sell Lvl ",cidg_comment)==0);
  }
// One claim file per login, magic and symbol: line 1 the terminal (GoatChildMagicSalt: login and data-path hash) whose
// chart runs that magic, line 2 the TimeGMT() of its last heartbeat (B47). Read only for a position no live chart's CID
// record here maps.
string GoatCidGuardClaimPath(const long cidg_magic,const string cidg_symbol)
  {
   return "GOAT\\CidGuard\\"+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"\\"+IntegerToString(cidg_magic)+"_"+cidg_symbol+".txt";
  }
// GOAT_CID_CLAIM_NONE (no file), _FRESH (cidg_owner set), _STALE (cidg_owner set, no heartbeat for
// GOAT_CID_CLAIM_STALE_SEC) or _UNREADABLE (cannot be opened, no owner or stamp, or stamped in the future).
int GoatCidGuardClaimRead(const long cidg_magic,const string cidg_symbol,string &cidg_owner)
  {
   cidg_owner="";
   string cidg_path=GoatCidGuardClaimPath(cidg_magic,cidg_symbol);
   if(!FileIsExist(cidg_path,FILE_COMMON)) return GOAT_CID_CLAIM_NONE;
   int cidg_h=FileOpen(cidg_path,FILE_READ|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ|FILE_SHARE_WRITE);
   if(cidg_h==INVALID_HANDLE) return GOAT_CID_CLAIM_UNREADABLE;
   string cidg_who=FileReadString(cidg_h);
   string cidg_when=(FileIsEnding(cidg_h) ? "" : FileReadString(cidg_h));
   FileClose(cidg_h);
   long cidg_stamp=StringToInteger(cidg_when);
   if(cidg_who=="" || cidg_stamp<=0 || IntegerToString(cidg_stamp)!=cidg_when) return GOAT_CID_CLAIM_UNREADABLE;
   long cidg_age=(long)TimeGMT()-cidg_stamp;
   if(cidg_age<-GOAT_CID_CLAIM_FUTURE_SEC) return GOAT_CID_CLAIM_UNREADABLE;
   cidg_owner=cidg_who;
   return(cidg_age>GOAT_CID_CLAIM_STALE_SEC ? GOAT_CID_CLAIM_STALE : GOAT_CID_CLAIM_FRESH);
  }
string GoatCidGuardClaimState(const int cidg_state)
  {
   if(cidg_state==GOAT_CID_CLAIM_FRESH)      return "this_terminal";
   if(cidg_state==GOAT_CID_CLAIM_STALE)      return "stale";
   if(cidg_state==GOAT_CID_CLAIM_UNREADABLE) return "unreadable";
   return "none";
  }
// This chart's heartbeat: (re)writes its claim at most every GOAT_CID_CLAIM_HEARTBEAT_MS unless forced. Never while the
// login is 0, and never over another terminal's fresh claim (a claim does not move between live terminals).
void GoatCidGuardClaim(const string cidg_terminal,const bool cidg_force)
  {
   if(AccountInfoInteger(ACCOUNT_LOGIN)<=0 || MAGIC1<=0) return;
   uint cidg_now=GetTickCount();
   if(!cidg_force && g_GoatCidGuardClaimed && cidg_now-g_GoatCidGuardClaimedMs<GOAT_CID_CLAIM_HEARTBEAT_MS) return;
   string cidg_owner="";
   if(GoatCidGuardClaimRead(MAGIC1,Symbol(),cidg_owner)==GOAT_CID_CLAIM_FRESH && cidg_owner!=cidg_terminal) return;
   FolderCreate("GOAT",FILE_COMMON);
   FolderCreate("GOAT\\CidGuard",FILE_COMMON);
   FolderCreate("GOAT\\CidGuard\\"+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)),FILE_COMMON);
   int cidg_h=FileOpen(GoatCidGuardClaimPath(MAGIC1,Symbol()),FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_COMMON|FILE_SHARE_READ);
   if(cidg_h==INVALID_HANDLE) return;
   FileWrite(cidg_h,cidg_terminal);
   FileWrite(cidg_h,IntegerToString((long)TimeGMT()));
   FileClose(cidg_h);
   g_GoatCidGuardClaimed=true;
   g_GoatCidGuardClaimedMs=cidg_now;
  }
// B58:begin chart-reads
// B58 (GOAT-EA#394; Claude-Mac goatai#2943 7469552948 item 1): no call that waits on the terminal's main thread is
// reachable from the trading roots. The 09 stop of 2026-12-06 (B57, MT5 6380) was ChartGetString on another chart, from
// this guard's walk or the direction guard's owner check (T2 probe 12-07: the exact chain). A chart now shows that it is
// live through its own temporary GlobalVariable GOAT.LIVE.<chart id>, stamped with TimeGMT() at most once a second by
// the timer heartbeat and by the guard's own evaluation. A GV set or get does not wait on the main thread (T2 probe).
// Live = a stamp no older than GOAT_CID_CLAIM_STALE_SEC and no further ahead than GOAT_CID_CLAIM_FUTURE_SEC, the claim
// file's own bounds. A chart that stops (hung, or its EA ended without OnDeinit) stops stamping and is not live after
// that bound; OnDeinit deletes the stamp when the EA really leaves the chart, so a removed EA is not live at once, as
// CHART_EXPERT_NAME was "". Live charts only: the tester, batch and dashboard charts never stamp (no backtest change).
#define GOAT_LIVE_STAMPS                              // GOAT_DirectionGuard.mqh: its owner check reads no chart either
#define GOAT_LIVE_STAMP_MS          1000      // a live chart re-stamps at most this often
bool g_GoatLiveStamped=false;
uint g_GoatLiveStampedMs=0;
string GoatLiveStampName(const long live_chart)
  {
   return "GOAT.LIVE."+IntegerToString(live_chart);
  }
void GoatLiveStampTouch(void)
  {
   uint live_now=GetTickCount();
   if(g_GoatLiveStamped && live_now-g_GoatLiveStampedMs<GOAT_LIVE_STAMP_MS) return;
   string live_name=GoatLiveStampName(ChartID());
   if(!GlobalVariableCheck(live_name) && !GlobalVariableTemp(live_name)) return; // no temporary GV, no write: Set would create a persistent one
   if(GlobalVariableSet(live_name,(double)TimeGMT())==0) return;
   g_GoatLiveStamped=true;
   g_GoatLiveStampedMs=live_now;
  }
bool GoatLiveStampFresh(const long live_chart)
  {
   string live_name=GoatLiveStampName(live_chart);
   double live_stamp=0.0;
   if(!GlobalVariableGet(live_name,live_stamp)) return false;
   long live_age=(long)TimeGMT()-(long)live_stamp;
   return(live_age>=-GOAT_CID_CLAIM_FUTURE_SEC && live_age<=GOAT_CID_CLAIM_STALE_SEC);
  }
// OnDeinit: the EA leaves this chart (removed, chart closed, template, ExpertRemove, init failed, terminal closing), so
// its stamp goes now. A re-init on the same chart (inputs, period, recompile, account) keeps it; the heartbeat re-stamps.
void GoatLiveStampClear(const int live_reason)
  {
   if(live_reason==REASON_PARAMETERS || live_reason==REASON_CHARTCHANGE || live_reason==REASON_RECOMPILE || live_reason==REASON_ACCOUNT) return;
   GlobalVariableDel(GoatLiveStampName(ChartID()));
   g_GoatLiveStamped=false;
  }
// B58:end chart-reads
// The truncated ids (as CID records store them) of this terminal's open charts that run an EA.
void GoatCidGuardLiveCharts(long &cidg_live[])
  {
   ArrayResize(cidg_live,0);
   int cidg_walked=0;
   for(long cidg_c=ChartFirst();cidg_c>=0 && cidg_walked<GOAT_CID_CHART_WALK_MAX;cidg_c=ChartNext(cidg_c))
   {
      cidg_walked++;
      if(!GoatLiveStampFresh(cidg_c)) continue; // B58 chart-reads: a fresh liveness stamp, not ChartGetString (GOAT-EA#394)
      GoatCidGuardAdd(cidg_live,GoatTruncateCidValue(cidg_c));
   }
  }
bool GoatCidGuardOrphan(const long cidg_magic,const string cidg_comment,const long &cidg_mapped[],const long &cidg_known[],
                        const string cidg_terminal,int &cidg_claim)
  {
   cidg_claim=GOAT_CID_CLAIM_NONE;
   if(cidg_magic<=0 || cidg_magic>2147483647 || cidg_magic==MAGIC1) return false;
   if(GoatCidGuardHas(cidg_mapped,cidg_magic)) return false;               // a live chart's CID record here
   string cidg_owner="";
   cidg_claim=GoatCidGuardClaimRead(cidg_magic,Symbol(),cidg_owner);
   if(cidg_claim==GOAT_CID_CLAIM_FRESH && cidg_owner!=cidg_terminal) return false;   // a live chart of another terminal
   if(cidg_claim!=GOAT_CID_CLAIM_NONE) return true;                          // this terminal's, stale or unreadable: unowned
   return(GoatCidGuardHas(cidg_known,cidg_magic) || GoatCidGuardGoatComment(cidg_comment));
  }
// The refusal reason ("" when none) and its detail. Reads GlobalVariables, positions, orders and claim files; writes
// only this chart's own CID record when it is missing, and this chart's claim file.
string GoatCidGuardEvaluate(string &cidg_detail)
  {
   cidg_detail="";
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return "";
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash || MAGIC1<=0) return "";
   long cidg_chart=GoatTruncateCidValue(ChartID());
   if(cidg_chart<=0) return "";
   GoatLiveStampTouch(); // B58 chart-reads: this chart is stamped before it reads the others
   string cidg_terminal=GoatChildMagicSalt();
   string cidg_own=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CID);
   if(!GlobalVariableCheck(cidg_own))
   {
      GlobalVariableSet(cidg_own,(double)cidg_chart);
      Print("GOAT CID guard v1: restored this chart's missing CID record "+cidg_own);
   }
   GoatCidGuardClaim(cidg_terminal,false);
   long cidg_live[];
   GoatCidGuardLiveCharts(cidg_live);
   long cidg_mapped[],cidg_known[],cidg_mine[],cidg_recorded[];
   for(int cidg_i=GlobalVariablesTotal()-1;cidg_i>=0;--cidg_i)
   {
      string cidg_name=GlobalVariableName(cidg_i);
      long cidg_magic=0;
      string cidg_symbol="",cidg_field="";
      if(!GoatParseChildGVName(cidg_name,cidg_magic,cidg_symbol,cidg_field) || cidg_magic<=0) continue;
      GoatCidGuardAdd(cidg_known,cidg_magic);
      if(cidg_field!=GOAT_GV_FIELD_CID) continue;
      long cidg_value=GoatTruncateCidValue((long)GlobalVariableGet(cidg_name));
      if(cidg_value<=0) continue;
      GoatCidGuardAdd(cidg_recorded,cidg_magic);
      if(GoatCidGuardHas(cidg_live,cidg_value)) GoatCidGuardAdd(cidg_mapped,cidg_magic);   // only a live chart's record maps
      if(cidg_symbol==Symbol() && cidg_value==cidg_chart) GoatCidGuardAdd(cidg_mine,cidg_magic);
   }
   if(ArraySize(cidg_mine)>1 || (ArraySize(cidg_mine)==1 && cidg_mine[0]!=MAGIC1))
   {
      cidg_detail="chart_cid="+IntegerToString(cidg_chart)+" record_magics="+GoatCidGuardJoin(cidg_mine)
                 +" records="+Key+"_ID_<magic>_"+Symbol()+"_"+GOAT_GV_FIELD_CID;
      return "cid_duplicate";
   }
   long cidg_orphans[],cidg_stale[];
   string cidg_positions="",cidg_orders="",cidg_claims="";
   int cidg_listed=0,cidg_claim=GOAT_CID_CLAIM_NONE;
   for(int cidg_p=PositionsTotal()-1;cidg_p>=0;--cidg_p)
   {
      ulong cidg_ticket=PositionGetTicket(cidg_p);
      if(cidg_ticket==0 || PositionGetString(POSITION_SYMBOL)!=Symbol()) continue;
      long cidg_magic=PositionGetInteger(POSITION_MAGIC);
      if(!GoatCidGuardOrphan(cidg_magic,PositionGetString(POSITION_COMMENT),cidg_mapped,cidg_known,cidg_terminal,cidg_claim)) continue;
      if(!GoatCidGuardHas(cidg_orphans,cidg_magic) && cidg_claim!=GOAT_CID_CLAIM_NONE)
         cidg_claims+=(cidg_claims=="" ? "" : ",")+IntegerToString(cidg_magic)+":"+GoatCidGuardClaimState(cidg_claim);
      GoatCidGuardAdd(cidg_orphans,cidg_magic);
      if(GoatCidGuardHas(cidg_recorded,cidg_magic)) GoatCidGuardAdd(cidg_stale,cidg_magic);
      if(cidg_listed++<16) cidg_positions+=(cidg_positions=="" ? "" : ",")+IntegerToString((long)cidg_ticket);
   }
   for(int cidg_o=OrdersTotal()-1;cidg_o>=0;--cidg_o)
   {
      ulong cidg_ticket=OrderGetTicket(cidg_o);
      if(cidg_ticket==0 || OrderGetString(ORDER_SYMBOL)!=Symbol()) continue;
      long cidg_magic=OrderGetInteger(ORDER_MAGIC);
      if(!GoatCidGuardOrphan(cidg_magic,OrderGetString(ORDER_COMMENT),cidg_mapped,cidg_known,cidg_terminal,cidg_claim)) continue;
      if(!GoatCidGuardHas(cidg_orphans,cidg_magic) && cidg_claim!=GOAT_CID_CLAIM_NONE)
         cidg_claims+=(cidg_claims=="" ? "" : ",")+IntegerToString(cidg_magic)+":"+GoatCidGuardClaimState(cidg_claim);
      GoatCidGuardAdd(cidg_orphans,cidg_magic);
      if(GoatCidGuardHas(cidg_recorded,cidg_magic)) GoatCidGuardAdd(cidg_stale,cidg_magic);
      if(cidg_listed++<16) cidg_orders+=(cidg_orders=="" ? "" : ",")+IntegerToString((long)cidg_ticket);
   }
   if(ArraySize(cidg_orphans)==0) return "";
   cidg_detail="orphan_magics="+GoatCidGuardJoin(cidg_orphans)+" positions="+(cidg_positions=="" ? "none" : cidg_positions)
              +" orders="+(cidg_orders=="" ? "none" : cidg_orders)+(cidg_listed>16 ? " listed=16/"+IntegerToString(cidg_listed) : "")
              +(ArraySize(cidg_stale)>0 ? " stale_records="+GoatCidGuardJoin(cidg_stale) : "")
              +(cidg_claims!="" ? " claims="+cidg_claims : "");
   return "orphan_suspected";
  }
// True while new sequences are refused. cidg_force re-evaluates now (an entry decision); otherwise at most every 5 s.
bool GoatCidGuardRefuses(const bool cidg_force=false)
  {
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return false;
   uint cidg_now=GetTickCount();
   if(!cidg_force && g_GoatCidGuardChecked && cidg_now-g_GoatCidGuardCheckedMs<GOAT_CID_GUARD_RECHECK_MS) return(g_GoatCidGuardReason!="");
   g_GoatCidGuardChecked=true;
   g_GoatCidGuardCheckedMs=cidg_now;
   string cidg_detail="";
   string cidg_reason=GoatCidGuardEvaluate(cidg_detail);
   if(cidg_reason!=g_GoatCidGuardReason || cidg_detail!=g_GoatCidGuardDetail)
   {
      if(cidg_reason!="")
      {
         Print("GOAT CID guard v1: refusal="+cidg_reason+" magic="+IntegerToString(MAGIC1)+" symbol="+Symbol()+" "+cidg_detail
               +" new_sequences=refused management=continues resolve="
               +(cidg_reason=="cid_duplicate" ? "keep_one_CID_record_for_this_chart_then_reattach"
                                              : "close_them_or_give_their_chart_a_CID_record_for_that_magic"));
         GoatDeploymentPhase(cidg_reason,ChartID(),Symbol()+" magic="+IntegerToString(MAGIC1)+" "+cidg_detail);
      }
      else
         Print("GOAT CID guard v1: refusal=none magic="+IntegerToString(MAGIC1)+" symbol="+Symbol()+" cleared="+g_GoatCidGuardReason);
      g_GoatCidGuardReason=cidg_reason;
      g_GoatCidGuardDetail=cidg_detail;
   }
   return(cidg_reason!="");
  }
// The dashboard row status and panel text for a refusal ("" when none).
string GoatCidGuardStatus(void)
  {
   if(g_GoatCidGuardReason=="orphan_suspected") return "Orphan Suspected";
   if(g_GoatCidGuardReason=="cid_duplicate")    return "CID Duplicate";
   return "";
  }
// B49a:begin b48
// B48 (roadmap F0; WEEKEND-1031, goatai#2587 6427654059): MT5 deletes a GlobalVariable that nothing accesses for 4
// weeks. Only OnInit and the guard's new-sequence checks touch this chart's CID record, so a chart that runs 4+ weeks
// without a restart or a new sequence loses it, and the guard then refuses (orphan_suspected). Once per UTC day (TimeGMT,
// the guard's one clock) the timer heartbeat re-sets the record to its own value; a missing one is restored to this chart's id, as
// GoatCidGuardEvaluate does. A failed write is logged once and retried no sooner than GOAT_CID_TOUCH_RETRY_MS.
// Live charts only (the heartbeat skips the tester, batch and dashboard charts): no input, no backtest change.
#define GOAT_CID_TOUCH_RETRY_MS     60000
datetime g_GoatCidTouchedDay=0;
uint     g_GoatCidTouchFailedMs=0;
bool     g_GoatCidTouchFailed=false;
void GoatCidDailyTouch(void)
  {
   datetime cidt_gmt=TimeGMT();
   datetime cidt_day=cidt_gmt-cidt_gmt%86400;
   if(cidt_day<=0 || cidt_day==g_GoatCidTouchedDay) return;
   uint cidt_now=GetTickCount();
   if(g_GoatCidTouchFailed && cidt_now-g_GoatCidTouchFailedMs<GOAT_CID_TOUCH_RETRY_MS) return;
   long cidt_chart=GoatTruncateCidValue(ChartID());
   if(cidt_chart<=0) return;
   string cidt_own=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CID);
   double cidt_value=(double)cidt_chart;
   bool cidt_had=GlobalVariableCheck(cidt_own);
   // A record wiped between the check and the read (a dashboard reset) must never be re-set to 0: GoatFindMagicByCid
   // would miss it at the next restart and orphan this chart's positions. Skip; the next heartbeat restores it.
   if(cidt_had && (!GlobalVariableGet(cidt_own,cidt_value) || cidt_value<=0.0)) return;
   if(GlobalVariableSet(cidt_own,cidt_value)==0)
   {
      if(!g_GoatCidTouchFailed)
         Print("GOAT CID touch: write failed for "+cidt_own+" (error "+IntegerToString(GetLastError())+"); retrying");
      g_GoatCidTouchFailed=true;
      g_GoatCidTouchFailedMs=cidt_now;
      return;
   }
   g_GoatCidTouchFailed=false;
   g_GoatCidTouchedDay=cidt_day;
   GlobalVariablesFlush();   // to gvariables.dat now: a hard kill or VPS reboot before a clean exit keeps the renewal
   Print("GOAT CID touch: "+(cidt_had ? "renewed " : "restored missing ")+cidt_own+" for UTC day "+TimeToString(cidt_day,TIME_DATE));
  }
// B49a:end b48
// B47: this chart's claim heartbeat, from OnTimer (GoatTimerBody), so a claim stays fresh without ticks.
void GoatCidGuardHeartbeat(void)
  {
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return;
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash || MAGIC1<=0) return;
   GoatLiveStampTouch(); // B58 chart-reads: the liveness stamp (at most once a second)
   GoatCidGuardClaim(GoatChildMagicSalt(),false);
   GoatCidDailyTouch(); // B49a (B48): the daily CID record touch
  }
// B47: true while cid_duplicate freezes the adds (grid and rescue) of a running real sequence; logged once per side.
// Re-evaluates when the last check is older than GOAT_CID_ADD_RECHECK_MS. Never in the tester.
bool GoatCidGuardAddFrozen(const int cidg_dir,const int cidg_level)
  {
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return false;
   GoatCidGuardRefuses(!g_GoatCidGuardChecked || GetTickCount()-g_GoatCidGuardCheckedMs>=GOAT_CID_ADD_RECHECK_MS);
   int cidg_side=(cidg_dir==OP_SELL ? 1 : 0);
   if(g_GoatCidGuardReason!="cid_duplicate")
   {
      g_GoatCidGuardFreezeLogged[cidg_side]=false;
      return false;
   }
   if(!g_GoatCidGuardFreezeLogged[cidg_side])
   {
      g_GoatCidGuardFreezeLogged[cidg_side]=true;
      Print("GOAT CID guard v1: add_frozen=cid_duplicate side="+(cidg_side==1 ? "SELL" : "BUY")+" magic="+IntegerToString(MAGIC1)
            +" symbol="+Symbol()+" level="+IntegerToString(cidg_level)+" "+g_GoatCidGuardDetail+" closes_stops_trailing=continue");
      GoatDeploymentPhase("add_frozen",ChartID(),Symbol()+" magic="+IntegerToString(MAGIC1)+" side="+(cidg_side==1 ? "SELL" : "BUY"));
   }
   return true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// Atomic asset-direction ownership at the real-order boundary.
#include "GOAT_DirectionGuard.mqh"
#include "GOAT_SequenceExport.mqh"

bool DashboardExposureConflict(const int op)
  {
   int policy=DashboardNormalizeExposurePolicyMode(DashboardExposurePolicyMode);
   if(policy==GOAT_EXPOSURE_ALLOW) return false;
   // Asset admission is atomic at the first real order, after virtual tracking.
   if(policy==GOAT_EXPOSURE_SYMBOL_DIRECTION) return false;

   string want_symbol=Symbol();
   string want_base="",want_quote="";
   bool want_currencies=DashboardSymbolCurrencies(want_symbol,want_base,want_quote);

   CPositionInfo position;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!position.SelectByIndex(i)) continue;
      string pos_symbol=position.Symbol();
      long pos_magic=position.Magic();
      if(!DashboardRegisteredPortfolioPosition(pos_magic,pos_symbol)) continue;

      int pos_op=(int)position.PositionType();
      if(pos_op!=OP_BUY && pos_op!=OP_SELL) continue;

      if(policy==GOAT_EXPOSURE_SYMBOL_DIRECTION)
      {
         if(pos_symbol==want_symbol && pos_op==op) return true;
         continue;
      }

      if(policy==GOAT_EXPOSURE_CURRENCY_DIRECTION && want_currencies)
      {
         int want_base_side=DashboardCurrencySideForTrade(want_symbol,op,want_base);
         int want_quote_side=DashboardCurrencySideForTrade(want_symbol,op,want_quote);
         if(want_base_side!=0 && DashboardCurrencySideForTrade(pos_symbol,pos_op,want_base)==want_base_side)   return true;
         if(want_quote_side!=0 && DashboardCurrencySideForTrade(pos_symbol,pos_op,want_quote)==want_quote_side) return true;
      }
   }
   return false;
  }
// B49b:begin f1-full-flags
//---------------------- B49b (F1 full; split goatai#2587 6433828681 row 2, design 6474780229): manage-only.
// A licence outage, a refused licence or an expired build on a live chart manages the positions the EA already holds
// (closes, stops, MLPS, the session and Friday closes, trailing, Lock/TP/SL) and never opens or adds, instead of
// INIT_FAILED or ExpertRemove with a basket open. An outage re-verifies from the timer and clears on success; a rejected
// credential (401/403), another refused licence or an expired build removes the EA once nothing is left to manage.
// Re-derived at every OnInit from the licence and expiry state, never carried over (Claude-Mac 6475450194). The tester, an optimization, a batch and
// the dashboard keep B49a's paths, and so does every mode but the trading chart (GoatManageOnlyLive: a licence outage
// never unlocks the report or export tools). No input.
#define GOAT_MANAGE_NONE             0
#define GOAT_MANAGE_LICENCE_DOWN     1
#define GOAT_MANAGE_LICENCE_REFUSED  2
#define GOAT_MANAGE_EXPIRED          3
#define GOAT_MANAGE_CREDENTIAL       4   // 401/403 with an open basket (Claude-Mac 6475450194); none open: B49a's reactivation
#define GOAT_LICENCE_RETRY_MS        300000
int    g_GoatManageOnly=GOAT_MANAGE_NONE;
uint   g_GoatLicenceRetriedMs=0;
bool   g_GoatStateFailed=false;                            // the state file was not written: adds freeze until it is
bool   g_GoatLastStopOutB=false,g_GoatLastStopOutS=false;  // the bias stop-out edges (OnTick statics through B49a), kept for the day
bool GoatManageOnlyLive()
  {
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return false;
   return(Mode_Operation==Operation_Standard && Mode!="EXPORT");
  }
string GoatManageOnlyReason()
  {
   if(g_GoatManageOnly==GOAT_MANAGE_LICENCE_DOWN)    return "licence_unavailable";
   if(g_GoatManageOnly==GOAT_MANAGE_LICENCE_REFUSED) return "licence_refused";
   if(g_GoatManageOnly==GOAT_MANAGE_EXPIRED)         return "expired";
   if(g_GoatManageOnly==GOAT_MANAGE_CREDENTIAL)      return "credential_rejected";
   return "none";
  }
// An expired build: on a live chart, manage-only (said once) and true; otherwise false, and B49a's expiry path runs.
bool GoatExpiryManageOnly()
  {
   if(!GoatManageOnlyLive()) return false;
   if(g_GoatManageOnly!=GOAT_MANAGE_EXPIRED)
     {
      g_GoatManageOnly=GOAT_MANAGE_EXPIRED;
      Print("GOAT manage-only: reason=expired expiry=",TimeToString(Expiry,TIME_DATE)," new_trades=refused adds=frozen closes_stops_mlps=continue");
     }
   return true;
  }
// An outage, never a refusal: no answer (<0), a server error (>=500, which includes MT5's 1003), a timeout (408) or a
// rate limit (429), the statuses GOATLicenseAuthenticatedRequest retries as transient (Claude-Mac #284 P2-2).
bool GoatLicenceTransient(const int key)
  {
   return(key<0 || key>=500 || key==408 || key==429);
  }
// VerifyLicense's answer at OnInit. On the trading chart, anything but a valid licence becomes manage-only and true, so
// init goes on to adopt: an outage (GoatLicenceTransient), a rejected credential (401/403; with nothing open, OnInit then runs
// B49a's reactivation: GoatManageOnlyAfterAdopt) or another refusal. False otherwise (0 = never checked). An expired
// build stays expired: a licence that comes back never lifts it.
bool GoatLicenceManageOnly(const int key)
  {
   if(!GoatManageOnlyLive() || key==0 || key==LICENSE_VALID) return false;
   if(g_GoatManageOnly!=GOAT_MANAGE_EXPIRED) g_GoatManageOnly=((key==401 || key==403) ? GOAT_MANAGE_CREDENTIAL : GoatLicenceTransient(key) ? GOAT_MANAGE_LICENCE_DOWN : GOAT_MANAGE_LICENCE_REFUSED);
   g_GoatLicenceRetriedMs=GetTickCount();
   Print("GOAT manage-only: reason=",GoatManageOnlyReason()," licence_status=",IntegerToString(key)," new_trades=refused adds=frozen closes_stops_mlps=continue");
   return true;
  }
// A section value of the state file, "" when absent (keys and values are parallel; GoatStateRead).
string GoatStateValue(const string &keys[],const string &values[],const string key)
  {
   for(int i=0; i<ArraySize(keys); i++) if(keys[i]==key) return values[i];
   return "";
  }
// B49b:end f1-full-flags
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool DashboardEntryAllowed(const int op)
  {
   if(GoatCidGuardRefuses(true)) return false; // B46: a missing or duplicate CID record refuses new sequences (GoatCidGuardEvaluate)
   if(g_GoatManageOnly!=GOAT_MANAGE_NONE) return false; // B49b (F1): manage-only (a licence outage or refusal, an expired build) opens nothing new
   if(GoatEntriesHeld()) return false; // B49b (LAG-A): the feed is behind or a Friday close is owed, nothing new opens
   if(!GoatStagedChildMayOpen(g_GoatStudioMonitorRunPath,MAGIC1,Symbol())) return false; // beta.25: a profile-staged child opens nothing before its dashboard policy (GOATPortfolioSetupControl.mqh)
   if(!DashboardTradeAllowed(op)) return false;
   if(DashboardExposureConflict(op)) return false;
   return true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
string DashboardCloseScopeCurrency(const int scope)
  {
   int clean_scope=GoatNormalizeCloseScope(scope);
   if(clean_scope==GOAT_CLOSE_SCOPE_USD) return "USD";
   if(clean_scope==GOAT_CLOSE_SCOPE_EUR) return "EUR";
   if(clean_scope==GOAT_CLOSE_SCOPE_GBP) return "GBP";
   if(clean_scope==GOAT_CLOSE_SCOPE_JPY) return "JPY";
   return "";
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool DashboardSymbolMatchesCloseScope(const string symbol,const int scope)
  {
   int clean_scope=GoatNormalizeCloseScope(scope);
   if(clean_scope==GOAT_CLOSE_SCOPE_ALL) return true;

   string base="",quote="";
   if(!DashboardSymbolCurrencies(symbol,base,quote)) return false;
   string currency=DashboardCloseScopeCurrency(clean_scope);
   return(base==currency || quote==currency);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int DashboardBusCountCloseScopePositions(const int scope)
  {
   int count=0;
   if(!DashboardSymbolMatchesCloseScope(Symbol(),scope)) return 0;

   CPositionInfo position;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!position.SelectByIndex(i))                         continue;
      if(position.Symbol()!=_Symbol)                          continue;
      if(position.Magic()!=MAGIC1 && MAGIC1!=0)               continue;
      count++;
   }
   return count;
  }
// B49a:begin f1-lite-defines
// F1-lite's restart record flushes the realized P/L and level count from the timer at most this often (ms).
#define GOAT_SQ_FLUSH_MS 5000
// GetSize's answer for an ATR-mode size while ATR_Buf is still empty (CopyBuffer failed: the indicator is not ready,
// as on OnInit's own first tick after a restart). Never a usable distance: a grid compare against it never adds, and a
// start whose frozen sizes would hold it is refused (SEQUENCE::SizesUnavailable). Claude-Mac GOAT-EA#266.
#define GOAT_ATR_UNAVAILABLE EMPTY_VALUE
// B49a:end f1-lite-defines
// B49b:begin start-distances-flags
// P-B49b-start-nonfinite-distances (Claude-Mac GOAT-EA#266 6430221100): one log line per side (0 buy, 1 sell) while a
// RiskperSeq start is refused for an unusable grid distance (SEQUENCE::StartDistancesUnavailable), re-armed once usable.
bool g_goat_start_distances_logged[2];
// B49b:end start-distances-flags
// B49b:begin first-order-flags
// F5 (Gate_Recheck): set per side (0 buy, 1 sell) when SEQUENCE::FirstOrderGatesRefused refused a first real order, so
// the virtual candidate that promoted it ends too (GoatFirstOrderGateReason names the gate).
bool g_goat_first_order_refused[2];
// B49b:end first-order-flags
//----------------------------------------------------------------------------------------------------------------------------------------------------
class SEQUENCE
  {
   public:
   class TRADELEVEL
   {
    public:
    long     ticket;
    double   price_level,price_trade,sl,tp,lots;

    TRADELEVEL()
    {
     ticket = 0;
     price_level=price_trade=sl=tp=lots=0.0;
    }
   };

   TRADELEVEL  TradeLevels[];
   string      Desc;
   bool        Active,Traded,Trailing,Virtual,Retrace_Triggered;
   bool        GuardRealStarted;
   ulong       TraceSequenceID;
   bool        BiasRescueActive,BiasRescueBEProtected;
   int         dir,Level_Count,Trades_Count;
   int         BiasRescuePositiveAdds;
   double      Level_Last,Level_Retrace,Level_Lock,Level_TP,Level_SL,Level_TSL,Level_Entry,LotsTotal;
   double      Size_Grid,Size_Lock,Size_TP,Size_SL,Size_TSL;
   double      StartLots,PeakLots,PeakCumLots,ScaleFactor,LotsRaw[],LotsNorm[],LotsCum[],Distances[];
   double      SequenceRealizedPL,BiasRescueBEPrice,BiasRescueSLPrice;
   ulong       LedgerPositions[],LedgerDeals[]; // B49a (F2): this sequence's position ids, and the deals already booked
   bool        Adopted,AdoptMatched,AdoptSizes,PersistFailed,ManageOnlyLogged; // B49a (F1-lite): restart adoption, manage-only
   long        PersistStartMsc; double PersistedRealized; int PersistedLevels; uint PersistFlushedMs; ulong PersistFirstTicket; datetime PersistTouchedDay; // B49a (F1-lite): the restart record
   string      ClosePendingReason; datetime ClosePendingTried; // B49b (F3): an end requested while positions stay open; its last close attempt (server second)
   //double      FirstTradeEquity;

   SEQUENCE()
   {
    dir=OP_NIL; Virtual=false; GuardRealStarted=false; TraceSequenceID=0;
    Active=Traded=Trailing=Retrace_Triggered=BiasRescueActive=BiasRescueBEProtected=false;
    Level_Count=Trades_Count=ArrayResize(TradeLevels,0,Max_Seq_Levels);
    BiasRescuePositiveAdds=0;
    Level_Last=Level_Retrace=Level_Lock=Level_TP=Level_SL=Level_TSL=Level_Entry=LotsTotal=0.0;
    Size_Grid=Size_Lock=Size_TP=Size_SL=Size_TSL=1234.5;
    StartLots=PeakLots=PeakCumLots=ScaleFactor=0.0;
    SequenceRealizedPL=BiasRescueBEPrice=BiasRescueSLPrice=0.0;
    ArrayResize(LotsRaw,0,Max_Seq_Trades); ArrayResize(LotsNorm,0,Max_Seq_Trades); ArrayResize(LotsCum,0,Max_Seq_Trades); ArrayResize(Distances,0,Max_Seq_Trades);
    PersistReset(); // B49a (F1-lite)
    ClosePendingReason=""; ClosePendingTried=0; // B49b (F3)
    //FirstTradeEquity=0.0;
   }
//----------------------
   void Init(int OP,bool v)
   {
    dir=OP; Virtual=v;
    Desc = Strat+((Virtual)?" Virtual ":" ")+((dir==OP_BUY)?"Buy":"Sell");
    if(!(Active && !Virtual && GoatManageOnlyLive())) { // B49b (F1): a live re-init (an input change) of a running sequence keeps its retrace, rescue and realized P/L (GOAT-EA#266 P3)
    Retrace_Triggered=false;
    Level_Retrace=0.0;
    ResetSequenceRiskState();
    } // B49b (F1)
    if(Active && Ledger_Mode==Ledger_PositionJoin) for(int i=0; i<Level_Count; i++) if(TradeLevels[i].ticket>0) LedgerAddPosition((ulong)TradeLevels[i].ticket); // B49a (F2): a live re-init into PositionJoin joins the running sequence's positions (Codex GOAT-EA#265)
   }
//----------------------
   void End_Sequence(string desc)
   {
    if(EndDeferredUntilFlat(desc)) return; // B49b (F3): Fix_ClosePath, a sequence ends only when its positions are flat
    if(!Virtual) GoatTrailReset(dir); // B49b (LAG-B): the next sequence on this side starts with no back-off
    if(Active)
    {
     if(Traded)// && ((dir==OP_BUY&&Last_PL_Buy>0.0)||(dir==OP_SELL&&Last_PL_Sell>0.0)) )
     {
      double PL=0.0;//,vol=0.0;
      for(int i=0;i<ArraySize(TradeLevels);i++)
      {
       if(TradeLevels[i].ticket!=0 && HistorySelectByPosition(TradeLevels[i].ticket))
       {
        ulong time=0;
        for(int j=0;j<HistoryDealsTotal();j++)
        {
         ulong deal_ticket;
         if((deal_ticket=HistoryDealGetTicket(j))>0)
         {
          //PositionSelectByTicket(TradeLevels[i].ticket))
          if(time==0) time = HistoryDealGetInteger(deal_ticket,DEAL_TIME);
          else if(Engine_Mode!=Engine_Single || j==HistoryDealsTotal()-1) // B51 (section 8.3): a single's partial close is not a position of its own in the run's statistics
          {
           ArrayResize(Position_Durations,ArraySize(Position_Durations)+1);
           Position_Durations[ArraySize(Position_Durations)-1] = (double) MathAbs(HistoryDealGetInteger(deal_ticket,DEAL_TIME)-time)/60;
           Positions++;
          }
          PL+=HistoryDealGetDouble(deal_ticket,DEAL_PROFIT)+HistoryDealGetDouble(deal_ticket,DEAL_SWAP)+HistoryDealGetDouble(deal_ticket,DEAL_COMMISSION);
          //vol+=HistoryDealGetDouble(deal_ticket,DEAL_VOLUME);
          //Print(i+" "+TradeLevels[i].ticket+" "+HistoryDealGetDouble(deal_ticket,DEAL_PROFIT)+" "+HistoryDealGetDouble(deal_ticket,DEAL_SWAP)+" "+HistoryDealGetDouble(deal_ticket,DEAL_COMMISSION));
         }
        }
       }
      }
      if(PL>0.0)
      {
       if(Level_Count-Delay_Trade_Live > 2)
       {
        ArrayResize(Sequence_Profits,ArraySize(Sequence_Profits)+1);
        Sequence_Profits[ArraySize(Sequence_Profits)-1] = PL;///vol;
       }
      }
      Sequences_PL++;
     }
     GoatTraceEnd(TraceSequenceID,desc);
     PersistEnd(); PersistReset(); // B49a (F1-lite): the restart record ends with the sequence; manage-only ends
     TraceSequenceID=0;
     if(!Virtual) GoatDirectionGuardEnd(dir);
     GuardRealStarted=false;
     Active=Traded=Trailing=Retrace_Triggered=false;
     ClosePendingReason=""; ClosePendingTried=0; // B49b (F3)
     ResetSequenceRiskState();
     Level_Count=Trades_Count=ArrayResize(TradeLevels,0,Max_Seq_Levels);
     Level_Last=Level_Retrace=Level_Lock=Level_TP=Level_SL=Level_TSL=Level_Entry=LotsTotal=0.0;
     Size_Grid=Size_Lock=Size_TP=Size_SL=Size_TSL=1234.5;
     StartLots=PeakLots=PeakCumLots=ScaleFactor=0.0;
     ArrayResize(LotsRaw,0,Max_Seq_Trades); ArrayResize(LotsNorm,0,Max_Seq_Trades); ArrayResize(LotsCum,0,Max_Seq_Trades); ArrayResize(Distances,0,Max_Seq_Trades);
     //if(DLF==100) Lots_Exponent2=Lots_Exponent; else Lots_Exponent2=DLF;
     //FirstTradeEquity=0.0;
     if(!GoatChartHeadless()) { // B58 headless: a headless chart drew no sequence lines, so it cleans none up
     ObjectsDeleteAll(0,Desc);
     if(ObjectFind(0,Desc+" LockLine")>=0)   HLineDelete(0,Desc+" LockLine");
     if(ObjectFind(0,Desc+" TSL_Level")>=0)  HLineDelete(0,Desc+" TSL_Level");
     if(ObjectFind(0,Desc+" TPLine")>=0)     HLineDelete(0,Desc+" TPLine");
     if(ObjectFind(0,Desc+" SLLine")>=0)     HLineDelete(0,Desc+" SLLine");
     } // B58 headless
     Print(Desc+" Sequence Ended"+" ("+desc+")");
     }
    }
//----------------------
   void ResetSequenceRiskState()
   {
    BiasRescueActive=false;
    BiasRescueBEProtected=false;
    BiasRescuePositiveAdds=0;
    SequenceRealizedPL=BiasRescueBEPrice=BiasRescueSLPrice=0.0;
    if(!Active) {ArrayResize(LedgerPositions,0); ArrayResize(LedgerDeals,0);} // B49a (F2): the join starts empty with a sequence (a live re-init of a running one keeps it)
   }
//---------------------- Round any raw volume to the nearest tradable lot
   double NormalizedLots(double raw_volume)
   {
    const double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP); if(step <= 0.0)  return 0.0; // e.g. 0.01
    const double v_min  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);  // e.g. 0.01
    const double v_max  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);  if(v_max <= 0.0) return 0.0; // e.g. 100.00

    double steps = raw_volume / step;           // may be ±, fractional
           steps = MathRound(steps);            // MathRound is symmetric: -1.5 → -2, 1.5 → 2
    double lots  = steps * step;

    if(MathAbs(lots)<v_min) lots =  0.0;
    if(lots>=0)             lots =  MathMin(lots, v_max);
    else                    lots = -MathMin(MathAbs(lots), v_max);
    return lots;
   }
//---------------------- currency conversion fallback for cross-currency symbols
   double GetSymbolMidPrice(string sym)
   {
    if(sym=="") return 0.0;
    SymbolSelect(sym,true);

   MqlTick tk;
   if(SymbolInfoTick(sym,tk))
   {
     double tickBid = tk.bid, tickAsk = tk.ask;
     if(tickBid>0.0 && tickAsk>0.0) return 0.5*(tickBid+tickAsk);
     if(tickBid>0.0) return tickBid;
     if(tickAsk>0.0) return tickAsk;
   }

   double symBid = SymbolInfoDouble(sym,SYMBOL_BID);
   double symAsk = SymbolInfoDouble(sym,SYMBOL_ASK);
   if(symBid>0.0 && symAsk>0.0) return 0.5*(symBid+symAsk);
   if(symBid>0.0) return symBid;
   if(symAsk>0.0) return symAsk;
   return 0.0;
   }
   double ConvertCurrencyAmount(double amount,string from,string to,string &convSym,double &convPx,bool &isInverse)
   {
    convSym=""; convPx=0.0; isInverse=false;
    if(!MathIsValidNumber(amount) || amount==0.0) return 0.0;
    if(from=="" || to=="") return 0.0;
    if(from==to) return amount;

    int total = (int)SymbolsTotal(false);
    for(int i=0;i<total;i++)
    {
     string sym = SymbolName(i,false);
     if(sym=="") continue;

     string base="", profit="";
     if(!SymbolInfoString(sym,SYMBOL_CURRENCY_BASE,base)) continue;
     if(!SymbolInfoString(sym,SYMBOL_CURRENCY_PROFIT,profit)) continue;

     double px = GetSymbolMidPrice(sym);
     if(!(px>0.0) || !MathIsValidNumber(px)) continue;

     if(base==from && profit==to)
     {
      convSym = sym;
      convPx  = px;
      isInverse = false;
      return amount * px;
     }
     if(base==to   && profit==from)
     {
      convSym = sym;
      convPx  = px;
      isInverse = true;
      return amount / px;
     }
    }
    return 0.0;
   }
//---------------------- price→money conversion for 1.0 lot per 1.0 price unit
   double PriceValuePerPointPerLot0()
   {
    double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    if(ts<=0.0) ts=_Point; // safety
    return tv/ts;
   }
   double PriceValuePerPointPerLot1()
   {
    double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    double pt = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
    if(ts<=0 || !MathIsValidNumber(ts)) ts = pt; // guard
    return (MathIsValidNumber(tv) && tv!=0.0 && MathIsValidNumber(ts) && ts>0.0 && MathIsValidNumber(pt) && pt>0.0) ? tv * (pt/ts) : 0.0;
   }
   double PriceValuePerPointPerLot()
   {
      // --- Basics
      double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      if(!(point > 0.0) || !MathIsValidNumber(point)) point = _Point;
      // --- Fast path: only use TickSize if it's non-zero; don't scale by point
      double tv = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);

      if(MathIsValidNumber(ts) && ts > 0.0 && MathIsValidNumber(tv) && tv > 0.0)
      {
         double v = tv / ts;                 // per "price unit" as provided; brokers that set these right give correct per-point money for 1 lot in practice
         if(v > 0.0 && MathIsValidNumber(v)) return v;
      }
      // If TickSize is invalid/missing but TickValue exists, use it as-is
      if(Fix_MoneyVolume==GoatFix_On && (!MathIsValidNumber(ts) || ts <= 0.0) && MathIsValidNumber(tv) && tv > 0.0) return tv/point; // B49b (F7 EX-04): money per price unit, the tick taken as one point (B49a returns money per tick)
      if((!MathIsValidNumber(ts) || ts <= 0.0) && MathIsValidNumber(tv) && tv > 0.0) return tv;
      // --- FOREX-only manual calc (no cross lookups)
      long calc = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_CALC_MODE);
      if(calc == SYMBOL_CALC_MODE_FOREX || calc == SYMBOL_CALC_MODE_FOREX_NO_LEVERAGE)
      {
         string acc   = AccountInfoString(ACCOUNT_CURRENCY);
         string base, quote;
         SymbolInfoString(_Symbol, SYMBOL_CURRENCY_BASE,   base);
         SymbolInfoString(_Symbol, SYMBOL_CURRENCY_PROFIT, quote);
         double contract = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_CONTRACT_SIZE);
         if(!(contract > 0.0)) contract = 100000.0; // assume std FX lot if missing

         double BID = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double px  = (BID > 0.0 ? BID : SymbolInfoDouble(_Symbol, SYMBOL_ASK));
         if(contract > 0.0)
         {
            // Account == quote (e.g., USD acct & EURUSD) → $1 per 0.00001 move with 100k lot (typical)
            if(Fix_MoneyVolume==GoatFix_On && acc == quote && quote != "") return contract; // B49b (F7 EX-04): per price unit (B49a: per point)
            if(acc == quote && quote != "") return contract * point;
            // Account == base (e.g., USD acct & USDJPY) → divide by price
            if(Fix_MoneyVolume==GoatFix_On && acc == base && base != "" && px > 0.0) return contract / px; // B49b (F7 EX-04): per price unit (B49a: per point)
            if(acc == base && base != "" && px > 0.0) return (contract * point) / px;

            // Cross-currency account fallback (e.g., USD acct & AUDJPY) -> convert quote currency to account currency
            string convSym="";
            double convPx=0.0;
            bool   convInverse=false;
            double cross = ConvertCurrencyAmount(contract * point, quote, acc, convSym, convPx, convInverse);
            if(cross > 0.0 && MathIsValidNumber(cross))
            {
               static string lastCrossLog = "";
               string logKey = _Symbol+"|"+quote+"|"+acc+"|"+convSym+"|"+DoubleToString(convPx,_Digits);
               if(lastCrossLog != logKey)
               {
                  lastCrossLog = logKey;
                  Print("PriceValuePerPointPerLot cross fallback: sym=",_Symbol,
                        " profit=",quote,
                        " account=",acc,
                        " via=",convSym,
                        (convInverse?" inverse":" direct"),
                        " px=",DoubleToString(convPx,_Digits),
                        " perPointPerLot=",DoubleToString(cross,6));
               }
               if(Fix_MoneyVolume==GoatFix_On) return cross/point; // B49b (F7 EX-04): the conversion is linear, so per price unit (B49a: per point)
               return cross;
            }
         }
      }
      // --- Last resort: EURUSD-like default (per 1 point, 1 lot)
      static string lastFallbackWarn = "";
      string fallbackKey = _Symbol+"|"+AccountInfoString(ACCOUNT_CURRENCY);
      if(lastFallbackWarn != fallbackKey)
      {
         lastFallbackWarn = fallbackKey;
         Print("PriceValuePerPointPerLot WARNING: using final fallback 1.0 for sym=",_Symbol,
               (GoatChartHeadless() ? "" : " account="+AccountInfoString(ACCOUNT_CURRENCY)), // B58 headless
               " tickValue=",DoubleToString(tv,6),
               " tickSize=",DoubleToString(ts,6));
      }
      if(Fix_MoneyVolume==GoatFix_On) return 1.0/point; // B49b (F7 EX-04): 1.0 per point is 1/point per price unit
      return 1.0;
   }
//---------------------- build a formatted lots/cum-lots/cum-loss string
   string BuildLotsInfoString(void)
   {
    // if StartLots not set by caller, infer it like level-1 sizing
    double startL = StartLots;
    if(startL<=0.0)
    {
          if(Mode_Lots==FixedLots)    startL = Lots;
     else if(Mode_Lots==ScaledLots)   startL = Lots * AccountInfoDouble(ACCOUNT_EQUITY) / 1000.0;
     else if(Mode_Lots==RiskperSeq)   startL = SolveStartLotsByRisk(Risk);
     else                             startL = Lots;
     StartLots = startL;
    }
    // build future series from StartLots (normalized lots are the "real" tradable volumes)
    BuildRawLots(startL);
    ScaleRawLots();
    BuildNormalizedLots();
    BuildCumulativeLots(LotsNorm); // fills LotsCum from normalized lots

    const double perUnit  = PriceValuePerPointPerLot();
    const double baseGrid = (Size_Grid==1234.5) ? GetSize(GRID) : Size_Grid;

    double standing = 0.0;   // net lots before current step’s adverse move
    double cumLoss  = 0.0;   // running cumulative loss

    string s = "GAPs=["+DoubleToString(Grid_Exponent,2)+","+DoubleToString(Grid_Factor,2)+"]"+"   LOTs=["+DoubleToString(Lots_Exponent,2)+","+DoubleToString(Lots_Factor,2)+"]\n\n";
    s+= "Peak Cumulative Lots="+DoubleToString(PeakCumLots,2)+"   Scale Factor="+DoubleToString(ScaleFactor,5)+"\n\n";
    if(Mode_Lots_Prog==Lots_Prog_CumPartial)
           s+= "NOTE: CumPartial uses this ladder as a baseline only. After retrace closes, next deeper lots are recalculated from live standing volume.\n\n";
    if(Mode_Lots_Prog==Lots_Prog_PeakSmart)
           s+= "NOTE: Smart Peak uses the Peak curve as a target map, then harvests excess live exposure on profitable retraces.\n\n";

    for(int lvl=0; lvl<Max_Seq_Trades; ++lvl)
    {
     if(lvl>0)
     {
      standing += LotsNorm[lvl-1];
      if(standing < 0.0) standing = 0.0;

      double d = GetSize(GRID_VALID, lvl, baseGrid); // step distance (price units)
      if(d < 0.0) d = -d;

      cumLoss += d * perUnit * standing;
     }
     s += "Lvl=" + IntegerToString(lvl+1,2,'0')
        + ((LotsNorm[lvl]>=0)    ?("  Lots= "    + DoubleToString(LotsNorm[lvl],2))
                                 :("  Lots="     + DoubleToString(LotsNorm[lvl],2)))
        + ((LotsCum[lvl]<=10.0)  ?("  Cum_Lots= "+ DoubleToString(LotsCum[lvl],2))
                                 :("  Cum_Lots=" + DoubleToString(LotsCum[lvl],2)))
        + "  Cum_Loss="+ DoubleToString(cumLoss,2) + "\n";
    }
    return s;
   }
//---------------------- build a formatted string from the already-open sequence levels
   string FormatCompactValue(double value,int digits=2)
   {
    string s = DoubleToString(value,digits);
    int dot = StringFind(s,".");
    if(dot>=0)
    {
     while(StringLen(s)>dot+1 && StringGetCharacter(s,StringLen(s)-1)=='0')
           s = StringSubstr(s,0,StringLen(s)-1);
     if(StringLen(s)>0 && StringGetCharacter(s,StringLen(s)-1)=='.')
           s = StringSubstr(s,0,StringLen(s)-1);
    }
    if(s=="-0") s="0";
    return s;
   }
//----------------------
   string PadRightValue(string value,int width)
   {
    while(StringLen(value)<width) value += " ";
    return value;
   }
//---------------------- build a formatted string from the already-open sequence levels
   string BuildOpenedLotsInfoString(void)
   {
    if(!Active || Level_Count<=0) return "";

    if(Traded) RefreshTicketLots();

    double point = SymbolInfoDouble(_Symbol,SYMBOL_POINT);
    if(!(point>0.0) || !MathIsValidNumber(point)) point = _Point;
    if(!(point>0.0) || !MathIsValidNumber(point)) point = 1e-8;

    double pipUnit = point*10.0;
    if(!(pipUnit>0.0) || !MathIsValidNumber(pipUnit)) pipUnit = point;

    double perUnit = PriceValuePerPointPerLot();
    double standingNow = 0.0;
    int    openLevels  = 0;
    bool   hasClosedLevels = false;

    for(int i=0; i<Level_Count; i++)
    {
     double lots = TradeLevels[i].lots;
     if(!MathIsValidNumber(lots) || lots<0.0) lots = 0.0;
     if(lots>0.0) {standingNow += lots; openLevels++;}
     else if(i<Level_Count-1) hasClosedLevels = true;
     if(Traded && TradeLevels[i].ticket==0) hasClosedLevels = true;
    }

    string state = Virtual ? "Virtual" : (Traded ? "Live" : "Delayed");
    string lockTxt = "-";
    string tpTxt   = "-";
    string slTxt   = "-";

    if(MathIsValidNumber(Level_Lock) && Level_Lock>0.0 && Level_Lock<999999.0) lockTxt = DoubleToString(Level_Lock,_Digits);
    if(MathIsValidNumber(Level_SL)   && Level_SL  >0.0 && Level_SL  <999999.0) slTxt   = DoubleToString(Level_SL,_Digits);
    if(dir==OP_BUY)
    {
     if(MathIsValidNumber(Level_TP) && Level_TP>0.0 && Level_TP<999999.0) tpTxt = DoubleToString(Level_TP,_Digits);
    }
    else if(dir==OP_SELL)
    {
     if(MathIsValidNumber(Level_TP) && Level_TP>0.0) tpTxt = DoubleToString(Level_TP,_Digits);
    }

    string s = Desc+" Open Layout\n";
           s+= "State="+state
             + "  Levels="+(string)Level_Count
             + "  OpenLevels="+(string)openLevels
             + "  StandingLots="+DoubleToString(standingNow,2)+"\n";
           s+= "Entry="+DoubleToString(Level_Entry,_Digits)
             + "  Lock="+lockTxt
             + "  TP="+tpTxt
             + "  SL="+slTxt;
    if(Level_Retrace>0.0 && MathIsValidNumber(Level_Retrace))
           s+= "  Retrace="+DoubleToString(Level_Retrace,_Digits);
           s+= "\n";

    if(Mode_Lots_Prog==Lots_Prog_CumPartial || Mode_Lots_Prog==Lots_Prog_PeakSmart || hasClosedLevels)
           s+= "NOTE: Open layout uses actual standing lots on the stored live levels, so partially closed/buried levels can show 0.00 lots.\n";
           s+= "\n";

    double standing = 0.0;
    double cumLoss  = 0.0;

    for(int lvl=0; lvl<Level_Count; ++lvl)
    {
     double lots = TradeLevels[lvl].lots;
     if(!MathIsValidNumber(lots) || lots<0.0) lots = 0.0;

     string gapTxt = "0";
     if(lvl>0)
     {
      double gap = MathAbs(TradeLevels[lvl].price_level - TradeLevels[lvl-1].price_level);
      double gapPips = gap/pipUnit;
      cumLoss += gap * perUnit * standing;
      gapTxt = FormatCompactValue(gapPips,1) + "p";
     }
     gapTxt = PadRightValue(gapTxt,5);

     double cumLots = standing + lots;
     if(cumLots<0.0) cumLots = 0.0;

     s += "Lvl=" + IntegerToString(lvl+1,2,'0')
        + "  Gap=" + gapTxt
        + ((lots<10.0)    ? ("  Lots= "    + DoubleToString(lots,2))
                          : ("  Lots="     + DoubleToString(lots,2)))
        + ((cumLots<10.0) ? ("  Cum_Lots= "+ DoubleToString(cumLots,2))
                          : ("  Cum_Lots=" + DoubleToString(cumLots,2)))
        + "  Cum_Loss="+ FormatCompactValue(cumLoss,2);

     if(Traded && TradeLevels[lvl].ticket==0) s += "  [closed]";
     s += "\n";

     standing = cumLots;
    }

    return s;
   }
//---------------------- solver for StartLots by target sequence loss (MLPS)
   double SolveStartLotsByRisk(double targetLoss)
   {
    ulong profile_started=g_PerformanceProfileTester ? GetMicrosecondCount() : 0;
    double vmin  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
    double vmax  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
    double vstep = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);

    if(vstep <= 0.0 || vmax <= 0.0) {GoatPerformanceRecord(g_PerfLotSolverUS,g_PerfLotSolverCalls,profile_started); return vmin;}
    if(targetLoss<=0.0) {GoatPerformanceRecord(g_PerfLotSolverUS,g_PerfLotSolverCalls,profile_started); return vmin;}
    // work in discrete lot-step indices to avoid a second pass
    int kmin = 0;
    int kmax = (int)MathFloor((vmax - vmin)/vstep + 1e-9);

    int    bestK   = kmin;
    double bestErr = DBL_MAX;

    for(int it=0; it<40 && kmin<=kmax; ++it)
    {
     int kmid = (kmin + kmax) / 2;
     // evaluate mid and its neighbors once per iteration
     int ks[3]; ks[0] = MathMax(kmin, kmid-1); ks[1] = kmid; ks[2] = MathMin(kmax, kmid+1);

     double loss_mid = 0.0; bool mid_set=false;

     for(int i=0; i<3; ++i)
     {
      int    ki = ks[i];
      double L0 = vmin + ki * vstep;
             L0 = NormalizedLots(L0);
      double loss = EvalLossForStart(L0);
      double err  = MathAbs(loss - targetLoss);

      if(err < bestErr) { bestErr = err; bestK = ki; }
      if(ki == kmid) { loss_mid = loss; mid_set = true; }
     }
     if(!mid_set) break; // safety (should not happen)
     // discrete monotone step: move bounds based on mid
     if(loss_mid > targetLoss) kmax = kmid - 1;
     else                      kmin = kmid + 1;

     if(kmax - kmin <= 0) break;          // converged on the step grid
    }
    double best = vmin + bestK * vstep;
    double result=NormalizedLots(best);
    GoatPerformanceRecord(g_PerfLotSolverUS,g_PerfLotSolverCalls,profile_started);
    return result;
   }
//---------------------- evaluate sequence max loss for a given StartLots (uses normalized lots)
   double EvalLossForStart(double L0)
   {
    StartLots = L0;                        // ensure ScaleRawLots() uses the candidate L0
    BuildRawLots(L0);
    ScaleRawLots();
    BuildNormalizedLots();
    BuildCumulativeLots(LotsNorm);         // standing exposure must be based on normalized lots
    BuildDistances();
    return FindCumLoss();                  // fills LossPath[], MaxLossPlanned/AtStep
   }
//----------------------
   void BuildRawLots(double InitLots)
   {
      ArrayResize(LotsRaw,Max_Seq_Trades,Max_Seq_Trades); ArrayInitialize(LotsRaw,0.0); // Re Initialize
      double cum=0.0,align = 1.0; // scales all L>=1 deltas to keep them in line with L1 target

      for(int lvl=0;lvl<Max_Seq_Trades;lvl++)
      {
       const int N = (Max_Seq_Trades>0) ? Max_Seq_Trades : 1;
       double w2 = (double)lvl / (double)N;
       double w1 = 1.0 - w2;
       double l  = 0.0;

       if(lvl==0)
       {
        LotsRaw[lvl]=InitLots;

        double Leff0 = (w1*Lots_Exponent + w2*Lots_Exponent*Lots_Factor);
        // Cum2 seed only makes sense when the first-step cumulative factor expands exposure.
        if(Mode_Lots_Prog==Lots_Prog_Cum2 && Leff0>1.0+1e-9) cum=InitLots/(1.0 - 1.0/Leff0);
        else                                                  cum=InitLots;

        continue;
       }
       switch(Mode_Lots_Prog)
       {
        case Lots_Prog_Start:
               l = InitLots*(w1*Lots_Exponent+w2*Lots_Exponent*Lots_Factor); break;
        case Lots_Prog_Last:
               if(Lots_Exponent*Lots_Factor<0.0) l = InitLots*w1*MathPow(Lots_Exponent,lvl) - InitLots*w2*MathPow(MathAbs(Lots_Exponent*Lots_Factor),lvl);
               else                              l = InitLots*w1*MathPow(Lots_Exponent,lvl) + InitLots*w2*MathPow(MathAbs(Lots_Exponent*Lots_Factor),lvl); break;
        case Lots_Prog_Cum:{
               // Effective multiplicative factor for this level (your existing shaping)
               double Leff = (w1*Lots_Exponent + w2*Lots_Exponent*Lots_Factor);
               // Standard cumulative delta rule for later steps: li = c_{i-1} * (Leff - 1)
               l   = cum * (Leff - 1.0);
               // If we are effectively flat, never generate a negative delta
               // if (cum <= 0.0 && l < 0.0) l = 0.0;
               cum += l;                 // cum *= Leff
               if(cum < 0.0) cum = 0.0;  // flooring
               break;}
        case Lots_Prog_CumPartial:{
               // CumPartial keeps Cum's signed ladder shape; retrace closes are an extra feature.
               double Leff = (w1*Lots_Exponent + w2*Lots_Exponent*Lots_Factor);
               l   = cum * (Leff - 1.0);
               cum += l;
               if(cum < 0.0) cum = 0.0;
               break;}
        case Lots_Prog_Cum2:{
               // Effective multiplicative factor for this level (your existing shaping)
               double Leff = (w1*Lots_Exponent + w2*Lots_Exponent*Lots_Factor);
               // Standard cumulative delta rule for later steps: li = c_{i-1} * (Leff - 1)
               l   = cum * (Leff - 1.0);
               // If we are effectively flat, never generate a negative delta
               // if (cum <= 0.0 && l < 0.0) l = 0.0;
               cum += l;                 // cum *= Leff
               if(cum < 0.0) cum = 0.0;  // flooring
               break;}
        case Lots_Prog_Peak:
        case Lots_Prog_PeakSmart:{
               // --- Safe bounds and anchors
               const int    Nraw   = (Max_Seq_Trades>0) ? Max_Seq_Trades : 1;
               int          pivot  = (int)MathRound(Max_Seq_Trades * Peak_Lots_Pos_PC / 100.0);
               if(pivot < 1)      pivot = 1;                 // need at least one step to rise
               if(pivot > Nraw-1) pivot = Nraw-1;            // keep inside [1..N-1]

               const double C0    = InitLots;                // cumulative at level 0 (seeded outside when lvl==0)
               const double Cpeak = InitLots * Lots_Max_Cum; // required peak cumulative
               const int    N     = Nraw;
               const int    downCnt = (N-1) - pivot;         // number of steps to descend (>=0)
               /*
               // --- Shaping controls (simple bounds; no 0.20 floor)
               double s_up_raw   = Lots_Exponent; if(s_up_raw   < -5.0) s_up_raw   = -5.0; if(s_up_raw   > 5.0) s_up_raw   = 5.0;
               double s_down_raw = Lots_Factor;   if(s_down_raw < -5.0) s_down_raw = -5.0; if(s_down_raw > 5.0) s_down_raw = 5.0;
               // Use magnitude for slope *strength*, keep direction semantics (rise then fall).
               double s_up_mag   = MathMax(1e-6, MathAbs(s_up_raw));    // [1e-6 .. 5]
               double s_down_mag = MathMax(1e-6, MathAbs(s_down_raw));  // [1e-6 .. 5]
               // --- Endpoint slopes (unchanged structure; keep a smooth, flat peak)
               double span_up   = (tp > 1e-9)       ? tp       : 1.0;
               double span_down = ((1.0-tp) > 1e-9) ? 1.0-tp   : 1.0;

               double m0  =  s_up_mag   * (Cpeak - C0) / span_up;     // ALWAYS rising on the left
               double mpL =  0.0;                                     // keep the apex flat
               double mpR =  0.0;                                     // keep the apex flat
               double m1  = -s_down_mag * (Cpeak - 0.0) / span_down;  // ALWAYS falling on the right
               */
               // --- Shaping controls (clamped to keep numerics sane)
               double s_up   = Lots_Exponent; if(s_up   < 0.01) s_up   = 0.01; if(s_up   > 5.0) s_up   = 5.0;
               double s_down = Lots_Factor;   if(s_down < 0.01) s_down = 0.01; if(s_down > 5.0) s_down = 5.0;
               // --- Normalized positions in [0..1] across the whole span (for smooth cubic parameterization)
               const double t  = (N>1) ? ((double)lvl)/((double)(N-1)) : 0.0;
               const double tp = (N>1) ? ((double)pivot)/((double)(N-1)) : 0.5;
               // --- Endpoint slopes for the Hermite segments (w.r.t. normalized t)
               // Left segment [0,tp]: C0 -> Cpeak with slope m0 at t=0 and slope 0 at t=tp
               // Right segment [tp,1]: Cpeak -> 0 with slope 0 at t=tp and slope m1 at t=1
               double span_up   = (tp > 1e-9)       ? tp        : 1.0;
               double span_down = ((1.0-tp) > 1e-9) ? (1.0-tp)  : 1.0;
               double m0  =  s_up   * (Cpeak - C0) / span_up;      // initial slope at t=0
               double mpL =  0.0;                                   // slope at peak from left
               double mpR =  0.0;                                   // slope at peak from right
               double m1  = -s_down * (Cpeak - 0.0) / span_down;    // terminal slope at t=1 (negative)
               // --- Hermite basis helper (inline)
               // H00 =  2h^3 - 3h^2 + 1
               // H10 =    h^3 - 2h^2 + h
               // H01 = -2h^3 + 3h^2
               // H11 =    h^3 -   h^2
               double target_cum;
               if(t <= tp || (N<=2))
               {
                  double a=0.0, b=tp, denom=(b-a);
                  if(denom < 1e-12)
                  {
                     target_cum = Cpeak;                       // degenerate left span
                  }
                  else
                  {
                     double h = (t - a) / denom; if(h<0.0) h=0.0; if(h>1.0) h=1.0;
                     double h2 = h*h, h3 = h2*h;
                     double H00 =  2.0*h3 - 3.0*h2 + 1.0;
                     double H10 =      h3 - 2.0*h2 + h;
                     double H01 = -2.0*h3 + 3.0*h2;
                     double H11 =      h3 -     h2;
                     target_cum = H00*C0 + H10*(denom*m0) + H01*Cpeak + H11*(denom*mpL);
                  }
               }
               else
               {
                  double a=tp, b=1.0, denom=(b-a);
                  if(denom < 1e-12)
                  {
                     target_cum = 0.0;                          // degenerate right span
                  }
                  else
                  {
                     double h = (t - a) / denom; if(h<0.0) h=0.0; if(h>1.0) h=1.0;
                     double h2 = h*h, h3 = h2*h;
                     double H00 =  2.0*h3 - 3.0*h2 + 1.0;
                     double H10 =      h3 - 2.0*h2 + h;
                     double H01 = -2.0*h3 + 3.0*h2;
                     double H11 =      h3 -     h2;
                     // Left endpoint (t=tp): value Cpeak, slope 0; Right endpoint (t=1): value 0, slope m1
                     target_cum = H00*Cpeak + H10*(denom*mpR) + H01*0.0 + H11*(denom*m1);
                  }
               }
               // --- Enforce exact anchors (numerical safety)
               if(lvl == pivot) target_cum = Cpeak;
               if(lvl == N-1)   target_cum = 0.0;
               // --- Delta needed at this level to reach the cumulative target
               l   = target_cum - cum;
               cum+= l;
               // --- Micro-correction at the pivot and final bar for perfect anchoring
               if(lvl == pivot)
               {
                  double err = Cpeak - cum;
                  if(MathAbs(err) > 1e-6) { l += err; cum = Cpeak; }
               }
               if(lvl == N-1)
               {
                  double err = 0.0 - cum;
                  if(MathAbs(err) > 1e-6) { l += err; cum = 0.0; }
               }
               break;}}
       LotsRaw[lvl] = l;
       //Print("Level="+lvl+" Lots="+DoubleToString(LotsRaw[lvl],2));
      }
   }
//----------------------
   void ScaleRawLots()
   {
    double cum=0.0, peak=0.0;
    for(int lvl=0;lvl<Max_Seq_Trades;lvl++)
    {
     cum += LotsRaw[lvl];
     if(cum<0.0) cum=0.0;
     if(cum>peak) peak=cum;
    }
    PeakCumLots = peak;

    ScaleFactor=1.0;
    if(PeakCumLots > StartLots*Lots_Max_Cum) ScaleFactor = (StartLots*Lots_Max_Cum)/PeakCumLots;

    for(int lvl=1;lvl<Max_Seq_Trades;lvl++) LotsRaw[lvl] *= ScaleFactor;
   }
//----------------------
   void BuildNormalizedLots() {ArrayResize(LotsNorm,Max_Seq_Trades,Max_Seq_Trades); for(int lvl=0;lvl<Max_Seq_Trades;lvl++) LotsNorm[lvl]=NormalizedLots(LotsRaw[lvl]);}
//----------------------
   void BuildCumulativeLots(double &LotsArr[])
   {
    ArrayResize(LotsCum,Max_Seq_Trades,Max_Seq_Trades);
    double Cum=0.0; PeakCumLots=0.0;
    for(int lvl=0;lvl<Max_Seq_Trades;lvl++)
    {
     Cum+=LotsArr[lvl];
     if(Cum<0.0) Cum=0.0;          // clamp: cannot have negative standing exposure
     LotsCum[lvl]=Cum;             // store net cumulative (standing) lots
     if(Cum>PeakCumLots) PeakCumLots=Cum;
    }
   }
//---------------------- keep ticket-backed lots aligned to live broker volume
   void RefreshTicketLots()
   {
    const double VolMin = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
    for(int i=0; i<Level_Count; i++)
    {
     ulong tk = (ulong)TradeLevels[i].ticket;
     if(tk==0) continue;
     if(!PositionSelectByTicket(tk))
     {
      TradeLevels[i].lots   = 0.0;
      TradeLevels[i].ticket = 0;
      continue;
     }
     double vol = PositionGetDouble(POSITION_VOLUME);
     if(vol < VolMin - 1e-9)
     {
      TradeLevels[i].lots   = 0.0;
      TradeLevels[i].ticket = 0;
     }
     else TradeLevels[i].lots = vol;
    }
   }
//---------------------- sum live standing volume only from ticket-backed positions
   double GetStandingLots(bool refresh=true)
   {
    if(!Traded) return 0.0;
    if(refresh) RefreshTicketLots();
    double standing = 0.0;
    for(int i=0; i<Level_Count; i++)
    {
     if(TradeLevels[i].ticket!=0 && TradeLevels[i].lots>0.0)
        standing += TradeLevels[i].lots;
    }
    return standing;
   }
//---------------------- live ticket presence for bias rescue decisions
   bool HasLiveSequenceTrades()
   {
    if(!Traded) return false;
    RefreshTicketLots();
    for(int i=0; i<Level_Count; i++)
    {
     if(TradeLevels[i].ticket!=0 && TradeLevels[i].lots>0.0) return true;
    }
    return false;
   }
//---------------------- realized P/L ledger for sequence partial/full closes
   double ClosedDealPL(const ulong deal_ticket)
   {
    return HistoryDealGetDouble(deal_ticket,DEAL_PROFIT)
          +HistoryDealGetDouble(deal_ticket,DEAL_COMMISSION)
          +HistoryDealGetDouble(deal_ticket,DEAL_SWAP);
   }
   void AccumulateSequenceDealPL(const ulong deal_ticket)
   {
    if(deal_ticket==0 || !HistoryDealSelect(deal_ticket)) return;
    if(Ledger_Mode==Ledger_PositionJoin) {AccumulateJoinedDealPL(deal_ticket); return;} // B49a (F2): Ledger_PositionJoin
    if(HistoryDealGetInteger(deal_ticket,DEAL_MAGIC)!=MAGIC1) return;
    if(HistoryDealGetString(deal_ticket,DEAL_SYMBOL)!=_Symbol) return;

    int deal_entry=(int)HistoryDealGetInteger(deal_ticket,DEAL_ENTRY);
    if(deal_entry==DEAL_ENTRY_OUT || deal_entry==DEAL_ENTRY_OUT_BY)
       SequenceRealizedPL += ClosedDealPL(deal_ticket);
   }
// B49a:begin f2-ledger
//---------------------- B49a (F2): the position join (GOAT_SequenceExport.mqh's GoatTraceDeal join, for the ledger)
   bool LedgerHasPosition(const ulong position_id)
   {
    if(position_id==0) return false;
    for(int i=ArraySize(LedgerPositions)-1; i>=0; i--) if(LedgerPositions[i]==position_id) return true;
    return false;
   }
   // A level's position joins the sequence by its identifier (the opening order's ticket on a hedging account).
   void LedgerAddPosition(const ulong position_ticket)
   {
    if(position_ticket==0) return;
    ulong position_id=position_ticket;
    if(PositionSelectByTicket(position_ticket)) position_id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
    if(position_id==0 || LedgerHasPosition(position_id)) return;
    int n=ArraySize(LedgerPositions);
    ArrayResize(LedgerPositions,n+1,Max_Seq_Levels);
    LedgerPositions[n]=position_id;
   }
   // True the first time a deal is booked; the close helpers book their result deal and OnTradeTransaction sees it again.
   bool LedgerBook(const ulong deal_ticket)
   {
    for(int i=ArraySize(LedgerDeals)-1; i>=0; i--) if(LedgerDeals[i]==deal_ticket) return false;
    int n=ArraySize(LedgerDeals);
    ArrayResize(LedgerDeals,n+1,2*Max_Seq_Levels);
    LedgerDeals[n]=deal_ticket;
    return true;
   }
   // An exit of one of this sequence's positions books its profit, commission and swap whatever magic it carries
   // (an EA close, a broker stop, a dashboard close); an entry books its commission (D15). Each deal once.
   void AccumulateJoinedDealPL(const ulong deal_ticket)
   {
    if(HistoryDealGetString(deal_ticket,DEAL_SYMBOL)!=_Symbol) return;
    long deal_type=HistoryDealGetInteger(deal_ticket,DEAL_TYPE);
    if(deal_type!=DEAL_TYPE_BUY && deal_type!=DEAL_TYPE_SELL) return;
    if(!LedgerHasPosition((ulong)HistoryDealGetInteger(deal_ticket,DEAL_POSITION_ID))) return;
    long deal_entry=HistoryDealGetInteger(deal_ticket,DEAL_ENTRY);
    if(deal_entry!=DEAL_ENTRY_IN && deal_entry!=DEAL_ENTRY_OUT && deal_entry!=DEAL_ENTRY_OUT_BY) return;
    if(!LedgerBook(deal_ticket)) return;
    if(deal_entry==DEAL_ENTRY_IN) SequenceRealizedPL += HistoryDealGetDouble(deal_ticket,DEAL_COMMISSION);
    else                          SequenceRealizedPL += ClosedDealPL(deal_ticket);
    SequenceRealizedPL += HistoryDealGetDouble(deal_ticket,DEAL_FEE);   // a fee-charging broker's per-deal fee (the export and GoatRankPF count it)
   }
// B49a:end f2-ledger
// B49a:begin f1-lite
//---------------------- B49a (F1-lite; roadmap F1/D8, WEEKEND-1031 goatai#2587 6427772701 / 6428370704): restart adoption.
// Through B47 OnInit re-created empty sequences, so after a restart an open basket kept only its broker TP/SL: MLPS
// never fired again, and a new sequence could start beside it. Live charts only (never the tester, a batch or the
// dashboard); no input.
// The restart record, per magic + symbol + direction (terminal GlobalVariables <Key>_SQ_<magic>_<symbol>_<B|S>_<field>):
// the first level's ticket (TK) and the five sizes frozen at start (G, L, TP, SL, TS), written once; the level count
// (N) and the trade count (C: the progression, closed levels included, that the lock flexibility reads), written with
// each real level; the realized P/L (R), on change, flushed from the timer at most every
// GOAT_SQ_FLUSH_MS; the first position's open time in ms (T), written last, so a record without T is incomplete. Once
// per UTC day the timer re-sets every field (MT5 drops a GlobalVariable nothing accesses for 4 weeks). Every write is
// flushed to gvariables.dat (a hard kill or VPS reboot keeps it). The sequence's end deletes the record. A failed
// write freezes adds (manage-only) until a write succeeds. Records live in the terminal's own folder: a migrated
// terminal has none, so its baskets adopt unmatched (broker SL/TP untouched). GOAT_SQ_FLUSH_MS and GOAT_ATR_UNAVAILABLE
// are defined above class SEQUENCE (the controller's function-unit parser refuses a directive inside a class body).
   // A start (or a virtual sequence's add) whose sizes are unknown because ATR_Buf is still empty is refused; the
   // unknown sizes go back to the sentinel, so the next attempt recomputes them. GetSize logs the cause once.
   bool SizesUnavailable()
   {
    if(Size_Grid!=GOAT_ATR_UNAVAILABLE && Size_Lock!=GOAT_ATR_UNAVAILABLE && Size_TP!=GOAT_ATR_UNAVAILABLE
       && Size_SL!=GOAT_ATR_UNAVAILABLE && Size_TSL!=GOAT_ATR_UNAVAILABLE) return false;
    if(Size_Grid==GOAT_ATR_UNAVAILABLE) Size_Grid=1234.5;
    if(Size_Lock==GOAT_ATR_UNAVAILABLE) Size_Lock=1234.5;
    if(Size_TP  ==GOAT_ATR_UNAVAILABLE) Size_TP  =1234.5;
    if(Size_SL  ==GOAT_ATR_UNAVAILABLE) Size_SL  =1234.5;
    if(Size_TSL ==GOAT_ATR_UNAVAILABLE) Size_TSL =1234.5;
    return true;
   }
   void PersistReset()
   {
    Adopted=AdoptMatched=AdoptSizes=PersistFailed=ManageOnlyLogged=false;
    PersistStartMsc=0; PersistedRealized=0.0; PersistedLevels=0; PersistFlushedMs=0; PersistFirstTicket=0; PersistTouchedDay=0;
   }
   bool PersistLive()
   {
    if(Virtual || MAGIC1<=0) return false;
    if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return false;
    return(Mode_Operation!=Operation_Batch && Mode_Operation!=Operation_Dash);
   }
   string PersistKey(const string field)
   {
    return Key+"_SQ_"+IntegerToString(MAGIC1)+"_"+_Symbol+"_"+(dir==OP_BUY ? "B" : "S")+"_"+field;
   }
   bool PersistWrite(const string field,const double value)
   {
    if(GlobalVariableSet(PersistKey(field),value)>0) return true;
    if(!PersistFailed)
       Alert(Desc+": GOAT restart record not written ("+PersistKey(field)+", error "+IntegerToString(GetLastError())
             +"). Adds are frozen until a write succeeds; closes, stops and MLPS continue.");
    PersistFailed=true;
    return false;
   }
   // The whole record from memory, T last (a record without T is incomplete), then flushed to gvariables.dat.
   bool PersistWriteAll(const long start_msc)
   {
    if(!(PersistWrite("TK",(double)PersistFirstTicket) && PersistWrite("G",Size_Grid) && PersistWrite("L",Size_Lock)
         && PersistWrite("TP",Size_TP) && PersistWrite("SL",Size_SL) && PersistWrite("TS",Size_TSL)
         && PersistWrite("N",(double)Level_Count) && PersistWrite("C",(double)Trades_Count) && PersistWrite("R",SequenceRealizedPL) && PersistWrite("T",(double)start_msc))) return false;
    GlobalVariablesFlush();
    PersistedRealized=SequenceRealizedPL; PersistedLevels=Level_Count;
    PersistTouchedDay=TimeGMT()-TimeGMT()%86400;
    if(PersistFailed) {PersistFailed=false; Print(Desc,": GOAT restart record written",(Adopted ? " (still manage-only)." : "; adds resume."));}
    return true;
   }
   // The first real level starts the record (retried from the timer while it fails). Any earlier record goes first,
   // so a write that fails midway leaves no mix of two records (Claude-Mac GOAT-EA#266 P2-3).
   void PersistStart(const ulong first_ticket)
   {
    if(!PersistLive() || PersistStartMsc>0 || first_ticket==0) return;
    PersistFirstTicket=first_ticket;
    long start_msc=(PositionSelectByTicket(first_ticket) ? PositionGetInteger(POSITION_TIME_MSC) : (long)TimeCurrent()*1000);
    PersistEnd();
    if(PersistWriteAll(start_msc)) PersistStartMsc=start_msc;
   }
   // Each later real level updates the record's level count at once (adds are rare; the match rule bounds by it).
   // A failed write leaves PersistedLevels behind, so the timer retries it (Codex GOAT-EA#266).
   void PersistLevels()
   {
    if(!PersistLive() || PersistStartMsc==0) return;
    if(PersistWrite("N",(double)Level_Count) && PersistWrite("C",(double)Trades_Count)) {PersistedLevels=Level_Count; GlobalVariablesFlush();}
   }
   // From the timer, at most every GOAT_SQ_FLUSH_MS (force: at once, OnDeinit): the realized P/L and level count when
   // they changed; the whole record from memory once per UTC day (every field's 4-week GlobalVariable expiry starts
   // again) and after a failed write. Adds unfreeze only once everything pending is written.
   void PersistFlush(const bool force=false)
   {
    if(!PersistLive() || !Active || !Traded) return;
    if(!force && GetTickCount()-PersistFlushedMs<GOAT_SQ_FLUSH_MS) return;
    if(PersistStartMsc==0) {if(PersistFirstTicket>0) {PersistFlushedMs=GetTickCount(); PersistStart(PersistFirstTicket);} return;}
    bool touch=(TimeGMT()-TimeGMT()%86400!=PersistTouchedDay);
    if(!touch && !PersistFailed && SequenceRealizedPL==PersistedRealized && Level_Count==PersistedLevels) return;
    PersistFlushedMs=GetTickCount();
    if(touch || PersistFailed) {PersistWriteAll(PersistStartMsc); return;}
    if(!PersistWrite("R",SequenceRealizedPL) || !PersistWrite("N",(double)Level_Count) || !PersistWrite("C",(double)Trades_Count)) return;
    GlobalVariablesFlush();
    PersistedRealized=SequenceRealizedPL; PersistedLevels=Level_Count;
   }
   void PersistEnd()
   {
    if(!PersistLive()) return;
    string fields[]={"T","TK","G","L","TP","SL","TS","N","C","R"};
    for(int i=0; i<ArraySize(fields); i++) GlobalVariableDel(PersistKey(fields[i]));
    GlobalVariablesFlush();
   }
   // Adds stay frozen while the basket is adopted (manage-only) or its record cannot be written; logged once.
   bool ManageOnlyFrozen(const int level)
   {
    if(!Adopted && !PersistFailed && !g_GoatStateFailed && g_GoatManageOnly==GOAT_MANAGE_NONE) {ManageOnlyLogged=false; return false;} // B49b (F1): manage-only and an unwritten state file freeze adds too
    if(!ManageOnlyLogged)
    {
       ManageOnlyLogged=true;
       Print("GOAT restart: add_frozen=",(g_GoatManageOnly!=GOAT_MANAGE_NONE ? GoatManageOnlyReason() : Adopted ? "manage_only" : PersistFailed ? "record_unwritten" : "state_unwritten")," side=",(dir==OP_BUY ? "BUY" : "SELL"), // B49b (F1): manage-only's reason, or the unwritten state file
             " magic=",IntegerToString(MAGIC1)," symbol=",_Symbol," level=",IntegerToString(level)," closes_stops_mlps=continue");
    }
    return true;
   }
   bool PersistRead(const string field,double &value)
   {
    return GlobalVariableGet(PersistKey(field),value);
   }
   // Under Ledger_PositionJoin a matched basket's realized P/L is recounted from history: every deal of the positions
   // this basket opened (MAGIC1, this symbol and side, at or after the record's start), so closes made while the EA was
   // down, or after its last flush, count too (Claude-Mac GOAT-EA#266 P2-2). Two passes over one selection; the
   // record's R when history cannot be selected. Every deal counted is booked, so it is never counted twice.
   double RealizedFromHistory(const long start_msc,const double fallback)
   {
    if(!HistorySelect((datetime)(start_msc/1000)-1,TimeCurrent()+86400)) return fallback;
    ulong positions[];
    double realized=0.0;
    int total=HistoryDealsTotal();
    for(int i=0; i<total; i++)
    {
     ulong deal=HistoryDealGetTicket(i);
     if(deal==0 || HistoryDealGetInteger(deal,DEAL_ENTRY)!=DEAL_ENTRY_IN) continue;
     if(HistoryDealGetInteger(deal,DEAL_MAGIC)!=MAGIC1 || HistoryDealGetString(deal,DEAL_SYMBOL)!=_Symbol) continue;
     if(HistoryDealGetInteger(deal,DEAL_TYPE)!=(dir==OP_BUY ? DEAL_TYPE_BUY : DEAL_TYPE_SELL)) continue;
     if(HistoryDealGetInteger(deal,DEAL_TIME_MSC)<start_msc) continue;
     int n=ArraySize(positions);
     ArrayResize(positions,n+1);
     positions[n]=(ulong)HistoryDealGetInteger(deal,DEAL_POSITION_ID);
     realized+=HistoryDealGetDouble(deal,DEAL_COMMISSION)+HistoryDealGetDouble(deal,DEAL_FEE);
     LedgerBook(deal);
    }
    for(int i=0; i<total; i++)
    {
     ulong deal=HistoryDealGetTicket(i);
     if(deal==0) continue;
     long entry=HistoryDealGetInteger(deal,DEAL_ENTRY);
     if(entry!=DEAL_ENTRY_OUT && entry!=DEAL_ENTRY_OUT_BY) continue;
     long type=HistoryDealGetInteger(deal,DEAL_TYPE);
     if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
     ulong position=(ulong)HistoryDealGetInteger(deal,DEAL_POSITION_ID);
     bool mine=false;
     for(int j=ArraySize(positions)-1; j>=0 && !mine; j--) if(positions[j]==position) mine=true;
     if(!mine) continue;
     realized+=ClosedDealPL(deal)+HistoryDealGetDouble(deal,DEAL_FEE);
     LedgerBook(deal);
    }
    return realized;
   }
   // OnInit: an open basket (MAGIC1, this symbol, this direction) with no running sequence is rebuilt from its live
   // positions and managed, never added to. Its record is trusted only when it matches (magic + symbol + direction by
   // its key, and ticket: the record's first ticket is still live, or every live position opened at or after its start
// and their count is within its level count).
   bool AdoptOpenPositions()
   {
    if(!PersistLive() || Active || GoatSingleAdoptHeld()) return false; // B51 (section 8.4): adoption can send a stop modify (UpdateLockTPSL), so a single's waits for a demo reading
    ulong tickets[]; long opened[];
    for(int i=PositionsTotal()-1; i>=0; i--)
    {
     ulong tk=PositionGetTicket(i);
     if(tk==0 || PositionGetInteger(POSITION_MAGIC)!=MAGIC1 || PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
     long type=PositionGetInteger(POSITION_TYPE);
     if((dir==OP_BUY && type!=POSITION_TYPE_BUY) || (dir==OP_SELL && type!=POSITION_TYPE_SELL)) continue;
     long msc=PositionGetInteger(POSITION_TIME_MSC);
     int n=ArraySize(tickets),at=n;
     while(at>0 && (opened[at-1]>msc || (opened[at-1]==msc && tickets[at-1]>tk))) at--;
     ArrayResize(tickets,n+1); ArrayResize(opened,n+1);
     for(int j=n; j>at; j--) {tickets[j]=tickets[j-1]; opened[j]=opened[j-1];}
     tickets[at]=tk; opened[at]=msc;
    }
    int count=ArraySize(tickets);
    if(count==0) return false;
    double rec_t=0.0,rec_tk=0.0,rec_r=0.0;
    double size[5];
    bool record=PersistRead("T",rec_t) && PersistRead("TK",rec_tk) && PersistRead("R",rec_r) && rec_t>0.0;
    bool matched=false;
    if(record)
    {
     // Every live position opened at or after the record's start AND no more of them than its levels (Claude-Mac
     // 6428447507: a later, unrelated basket on the same key cannot match a stale record).
     double rec_n=0.0;
     matched=(opened[0]>=(long)rec_t && PersistRead("N",rec_n) && count<=(int)rec_n);
     for(int i=0; i<count && !matched; i++) if(tickets[i]==(ulong)rec_tk) matched=true;
    }
    bool sizes=matched && PersistRead("G",size[0]) && PersistRead("L",size[1]) && PersistRead("TP",size[2])
                       && PersistRead("SL",size[3]) && PersistRead("TS",size[4]);
    for(int i=0; i<5 && sizes; i++) if(size[i]==1234.5 || !MathIsValidNumber(size[i])) sizes=false;
    Level_Count=Trades_Count=ArrayResize(TradeLevels,count,Max_Seq_Levels);
    for(int i=0; i<count; i++)
    {
     if(!PositionSelectByTicket(tickets[i])) continue;
     TradeLevels[i].ticket      = (long)tickets[i];
     TradeLevels[i].price_level = PositionGetDouble(POSITION_PRICE_OPEN);
     TradeLevels[i].price_trade = PositionGetDouble(POSITION_PRICE_OPEN);
     TradeLevels[i].lots        = PositionGetDouble(POSITION_VOLUME);
     TradeLevels[i].sl          = PositionGetDouble(POSITION_SL);
     TradeLevels[i].tp          = PositionGetDouble(POSITION_TP);
     if(Ledger_Mode==Ledger_PositionJoin) LedgerAddPosition(tickets[i]);
    }
    Level_Last=TradeLevels[count-1].price_level;
    Level_SL=TradeLevels[count-1].sl;
    // The trailing level starts at the tightest broker SL (trailing only ever tightens from there), and the transaction
    // path's position count starts at the basket's, so a broker close that empties this side ends the sequence
    // (Claude-Mac GOAT-EA#266 P1-b, P2-1).
    Level_TSL=0.0;
    for(int i=0; i<count; i++) Level_TSL=TighterBiasStop(Level_TSL,TradeLevels[i].sl);
    if(dir==OP_BUY) LastTradeCountBuy=count; else LastTradeCountSell=count;
    Active=Traded=true;
    Adopted=true; AdoptMatched=matched; AdoptSizes=sizes;
    GuardRealStarted=true; // B49b (F1): the direction guard publishes an adopted basket as an existing sequence (state 4), not as blocked exposure (2)
    if(matched)
    {
     SequenceRealizedPL=(Ledger_Mode==Ledger_PositionJoin ? RealizedFromHistory((long)rec_t,rec_r) : rec_r);
     PersistStartMsc=(long)rec_t; PersistFirstTicket=(ulong)rec_tk; PersistedRealized=rec_r; PersistedLevels=-1;
     if(sizes) {Size_Grid=size[0]; Size_Lock=size[1]; Size_TP=size[2]; Size_SL=size[3]; Size_TSL=size[4];}
     // The progression count (closed levels included) drives the lock flexibility; the live positions may be fewer
     // (Codex GOAT-EA#267 P2). A record without C, or with fewer than the live count, keeps the live count.
     double rec_c=0.0;
     if(PersistRead("C",rec_c) && (int)rec_c>=count) Trades_Count=(int)rec_c;
    }
    else
    {
     SequenceRealizedPL=0.0;
     PersistStart(tickets[0]);           // deletes the record that is not this basket's first; sizes unknown: written as the sentinel, so a later restart keeps the stops
    }
    if(sizes) UpdateLockTPSL(Trades_Count);
    // Alert is a one-argument macro here (GoatDeployNotice): one string.
    string adopted=Desc+": GOAT restart adopted "+IntegerToString(count)+" open position(s) of magic "+IntegerToString(MAGIC1)
          +" as manage-only (adds frozen). "+(matched ? "Record matched: MLPS sees realized "+DoubleToString(SequenceRealizedPL,2)+" + open P/L"
          : "No matching record: MLPS sees open P/L only")+". "+(sizes ? "Lock/TP/SL and trailing resume from the frozen sizes."
          : "The EA leaves this basket's broker SL/TP untouched.");
    Alert(adopted); GoatSingleAdoptedDisarm(dir); // B51 (section 8.4): the adopted single used up its signal episode
    GoatStateRestoreLate(dir); // B52 (review P2): adopted after OnInit (a single waits for a demo reading), it takes back its state section as OnInit's GoatStateRestore does
    return true;
   }
// B49a:end f1-lite
// B49b:begin f1-full
// The state file's section for this sequence (B49b F1 full): what the restart record cannot carry (retrace, rescue,
// trailing, a deferred close). Written for a live, traded, recorded sequence only, and keyed to its restart record by
// start time and first ticket, so a restore never applies one basket's state to another.
   string StateText()
   {
    if(!PersistLive() || !Active || !Traded || PersistStartMsc==0) return "";
    string p=(dir==OP_BUY ? "B." : "S."),reason=ClosePendingReason;
    StringReplace(reason,"\n"," "); StringReplace(reason,"\r"," ");
    return p+"start_msc="+IntegerToString(PersistStartMsc)+"\n"+p+"first_ticket="+IntegerToString((long)PersistFirstTicket)+"\n"
          +p+"level_retrace="+DoubleToString(Level_Retrace,8)+"\n"+p+"retrace_triggered="+(Retrace_Triggered ? "1" : "0")+"\n"
          +p+"rescue_active="+(BiasRescueActive ? "1" : "0")+"\n"+p+"rescue_be_protected="+(BiasRescueBEProtected ? "1" : "0")+"\n"
          +p+"rescue_positive_adds="+IntegerToString(BiasRescuePositiveAdds)+"\n"+p+"rescue_be_price="+DoubleToString(BiasRescueBEPrice,8)+"\n"
          +p+"rescue_sl_price="+DoubleToString(BiasRescueSLPrice,8)+"\n"+p+"trailing="+(Trailing ? "1" : "0")+"\n"
          +p+"close_tried="+IntegerToString((long)ClosePendingTried)+"\n"+p+"close_reason="+reason+"\n";
   }
// OnInit, after AdoptOpenPositions: a matched adopted basket takes back its section, all or nothing, when the section
// names the matched record's start and first ticket. Anything else is ignored and said; the basket stays F1-lite's.
   void StateRestore(const string &keys[],const string &values[])
   {
    if(!Adopted || !AdoptMatched) return;
    string p=(dir==OP_BUY ? "B." : "S.");
    string fields[]={"start_msc","first_ticket","level_retrace","retrace_triggered","rescue_active","rescue_be_protected",
                     "rescue_positive_adds","rescue_be_price","rescue_sl_price","trailing","close_tried"};
    string v[]; ArrayResize(v,ArraySize(fields));
    int present=0;
    for(int i=0; i<ArraySize(fields); i++) {v[i]=GoatStateValue(keys,values,p+fields[i]); if(v[i]!="") present++;}
    if(present==0) return;
    if(present<ArraySize(fields) || v[0]!=IntegerToString(PersistStartMsc) || v[1]!=IntegerToString((long)PersistFirstTicket))
    {
     Print("GOAT state: ",Desc," section ignored (",IntegerToString(present),"/",IntegerToString(ArraySize(fields))," fields, start ",v[0],
           " ticket ",v[1],"; the restart record's are ",IntegerToString(PersistStartMsc)," ",IntegerToString((long)PersistFirstTicket),")");
     return;
    }
    Level_Retrace=StringToDouble(v[2]); Retrace_Triggered=(v[3]=="1");
    BiasRescueActive=(v[4]=="1"); BiasRescueBEProtected=(v[5]=="1"); BiasRescuePositiveAdds=(int)StringToInteger(v[6]);
    BiasRescueBEPrice=StringToDouble(v[7]); BiasRescueSLPrice=StringToDouble(v[8]); Trailing=(v[9]=="1");
    ClosePendingTried=(datetime)StringToInteger(v[10]); ClosePendingReason=GoatStateValue(keys,values,p+"close_reason");
    if(AdoptSizes) UpdateLockTPSL(Trades_Count); // the rescue BE and trailing apply at once (stops still only tighten)
    Print("GOAT state: ",Desc," restored retrace=",DoubleToString(Level_Retrace,_Digits)," triggered=",v[3]," rescue=",v[4],
          " be_protected=",v[5]," trailing=",v[9]," close_pending=",(ClosePendingReason=="" ? "none" : ClosePendingReason));
   }
// B49b:end f1-full
//---------------------- true sequence P/L = realized ledger + live open P/L
   double CurrentSequencePL()
   {
    double pl=SequenceRealizedPL;
    if(!Traded) return pl;

    RefreshTicketLots();
    for(int i=0; i<Level_Count; i++)
    {
     ulong tk=(ulong)TradeLevels[i].ticket;
     if(tk==0) continue;
     if(!PositionSelectByTicket(tk)) continue;
     pl += PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
    }
    return pl;
   }
//---------------------- fast cached mark-to-market P/L used only as an optimization precheck
   bool EstimateSequencePLFromCache(double &pl_out)
   {
    pl_out=SequenceRealizedPL;
    if(!Traded) return true;

    double perUnit=PriceValuePerPointPerLot();
    if(perUnit<=0.0 || !MathIsValidNumber(perUnit)) return false;

    double px=(dir==OP_BUY) ? SymbolInfoDouble(_Symbol,SYMBOL_BID) : SymbolInfoDouble(_Symbol,SYMBOL_ASK);
    if(!(px>0.0) || !MathIsValidNumber(px)) px=(dir==OP_BUY) ? bid : ask;
    if(!(px>0.0) || !MathIsValidNumber(px)) return false;

    for(int i=0; i<Level_Count; i++)
    {
     if(TradeLevels[i].ticket==0 || TradeLevels[i].lots<=0.0) continue;

     double entry=TradeLevels[i].price_trade;
     if(!(entry>0.0) || !MathIsValidNumber(entry)) entry=TradeLevels[i].price_level;
     if(!(entry>0.0) || !MathIsValidNumber(entry)) return false;

     double delta=(dir==OP_BUY) ? (px-entry) : (entry-px);
     double openPL=delta*perUnit*TradeLevels[i].lots;
     if(!MathIsValidNumber(openPL)) return false;
     pl_out+=openPL;
    }
    return MathIsValidNumber(pl_out);
   }
//---------------------- optional live MLPS breach stop for any real sequence
   bool EnforceSequenceMLPS(const string context)
   {
    if(context=="tick" && GoatTickLoadHold(dir==OP_BUY ? 2 : 3)) return false; // B49b (LAG-B): the tick path at most once per real second; an add always checks
    ulong profile_started=g_PerformanceProfileTester ? GetMicrosecondCount() : 0;
    if(!Sequence_MLPS_Hard_Close) {GoatPerformanceRecord(g_PerfMLPSUS,g_PerfMLPSCalls,profile_started); return false;}
    if(Virtual || !Active || !Traded) {GoatPerformanceRecord(g_PerfMLPSUS,g_PerfMLPSCalls,profile_started); return false;}
    if(Risk<=0.0) {GoatPerformanceRecord(g_PerfMLPSUS,g_PerfMLPSCalls,profile_started); return false;}

    if(MQLInfoInteger(MQL_OPTIMIZATION))
    {
     double estimatedPL=0.0;
     double exactBand=MathMax(25.0,Risk*0.25);
     if(EstimateSequencePLFromCache(estimatedPL) && estimatedPL>(-Risk+exactBand))
       {GoatPerformanceRecord(g_PerfMLPSUS,g_PerfMLPSCalls,profile_started); return false;}
    }

    double pl=CurrentSequencePL();
    if(pl>-Risk) {GoatPerformanceRecord(g_PerfMLPSUS,g_PerfMLPSCalls,profile_started); return false;}

    Print(Desc,": Sequence MLPS breached. P/L=",DoubleToString(pl,2),
          " MLPS=-",DoubleToString(Risk,2),
          " Context=",context);
    CloseSequencePositions("Sequence Exit: MLPS breached");
    GoatPerformanceRecord(g_PerfMLPSUS,g_PerfMLPSCalls,profile_started);
    return true;
   }
//---------------------- price where the live basket reaches target sequence P/L
   bool ComputeBiasRescueTargetPrice(const double target_pl,const double standing_lots,const double current_pl,double &price_out)
   {
    double perUnit=PriceValuePerPointPerLot();
    if(standing_lots<=0.0 || perUnit<=0.0 || !MathIsValidNumber(perUnit)) return false;

    double ref=(dir==OP_BUY) ? SymbolInfoDouble(_Symbol,SYMBOL_BID) : SymbolInfoDouble(_Symbol,SYMBOL_ASK);
    if(!(ref>0.0) || !MathIsValidNumber(ref)) ref=(dir==OP_BUY) ? bid : ask;
    if(!(ref>0.0) || !MathIsValidNumber(ref)) return false;

    double delta=(target_pl-current_pl)/(perUnit*standing_lots);
    price_out=(dir==OP_BUY) ? ref+delta : ref-delta;
    price_out=NormalizeDouble(price_out,_Digits);
    return (price_out>0.0 && MathIsValidNumber(price_out));
   }
   int BiasRescueMinStopPoints()
   {
    int stops=(int)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
    int freeze=(int)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL);
    int base=(stops>freeze) ? stops : freeze;
    if(base<0) base=0;
    return base+1;
   }
   bool IsBiasRescueStopLegal(const double sl_price)
   {
    if(!(sl_price>0.0) || !MathIsValidNumber(sl_price)) return false;
    int minPts=BiasRescueMinStopPoints();
    double px=(dir==OP_BUY) ? SymbolInfoDouble(_Symbol,SYMBOL_BID) : SymbolInfoDouble(_Symbol,SYMBOL_ASK);
    if(!(px>0.0) || !MathIsValidNumber(px)) px=(dir==OP_BUY) ? bid : ask;
    if(!(px>0.0) || !MathIsValidNumber(px)) return false;
    if(dir==OP_BUY)  return (sl_price < NormalizeDouble(px-minPts*_Point,_Digits));
    if(dir==OP_SELL) return (sl_price > NormalizeDouble(px+minPts*_Point,_Digits));
    return false;
   }
   bool IsBiasRescueBEReached()
   {
    if(!(BiasRescueBEPrice>0.0)) return false;
    double px=(dir==OP_BUY) ? SymbolInfoDouble(_Symbol,SYMBOL_BID) : SymbolInfoDouble(_Symbol,SYMBOL_ASK);
    if(!(px>0.0) || !MathIsValidNumber(px)) px=(dir==OP_BUY) ? bid : ask;
    if(dir==OP_BUY)  return (px>=BiasRescueBEPrice);
    if(dir==OP_SELL) return (px<=BiasRescueBEPrice);
    return false;
   }
   double TighterBiasStop(const double first_sl,const double second_sl)
   {
    if(first_sl<=0.0)  return second_sl;
    if(second_sl<=0.0) return first_sl;
    if(dir==OP_BUY)  return MathMax(first_sl,second_sl);
    if(dir==OP_SELL) return MathMin(first_sl,second_sl);
    return second_sl;
   }
// B49b:begin adopt-tp
// P-B49b-adopt-rescue-tp (Claude-Mac GOAT-EA#266 6429693333): the nearer of two take-profits (0 = none). An adopted
// basket keeps a bias-rescue break-even TP set before the restart instead of going back to the normal TP.
   double TighterTakeProfit(const double first_tp,const double second_tp)
   {
    if(first_tp<=0.0)  return second_tp;
    if(second_tp<=0.0) return first_tp;
    if(dir==OP_BUY)  return MathMin(first_tp,second_tp);
    if(dir==OP_SELL) return MathMax(first_tp,second_tp);
    return second_tp;
   }
// B49b:end adopt-tp
   double EffectiveBiasRescueSL(const double normal_sl)
   {
    double sl=TighterBiasStop(normal_sl,BiasRescueSLPrice);
    if(BiasRescueBEProtected) sl=TighterBiasStop(sl,BiasRescueBEPrice);
    return (sl>0.0) ? NormalizeDouble(sl,_Digits) : 0.0;
   }
   void CloseSequencePositions(const string reason)
   {
    if(Traded && FindNumberOfPositions(dir,MAGIC1)>0) CloseAllPositions(dir,MAGIC1);
    if(!Traded || FindNumberOfPositions(dir,MAGIC1)==0) End_Sequence(reason);
    else Print(Desc,": ",reason," close requested; positions remain open.");
   }
   void CloseBiasRescue(const string reason)
   {
    CloseSequencePositions(reason);
   }
   bool RefreshBiasRescueLevels()
   {
    if(!BiasRescueActive || !Traded) return true;

    double standing=GetStandingLots(true);
    if(standing<=0.0) return true;

    double pl=CurrentSequencePL();
    if(pl<=-Risk)
    {
     CloseBiasRescue("Bias Rescue Exit: MLPS breached");
     return false;
    }

    double be=0.0, sl=0.0;
    if(!ComputeBiasRescueTargetPrice(0.0,standing,pl,be) || !ComputeBiasRescueTargetPrice(-Risk,standing,pl,sl))
    {
     CloseBiasRescue("Bias Rescue Exit: Risk gate failed");
     return false;
    }
    if(!IsBiasRescueStopLegal(sl))
    {
     CloseBiasRescue("Bias Rescue Exit: Risk gate failed");
     return false;
    }

    BiasRescueBEPrice=be;
    BiasRescueSLPrice=sl;
    if(!BiasRescueBEProtected && IsBiasRescueBEReached() && IsBiasRescueStopLegal(BiasRescueBEPrice))
       BiasRescueBEProtected=true;
    return true;
   }
   bool ArmBiasRescue()
   {
    if(!Active || !Traded) return false;
    BiasRescueActive=true;
    BiasRescueBEProtected=false;
    BiasRescuePositiveAdds=0;
    return RefreshBiasRescueLevels();
   }
   bool AllowBiasRescuePositiveAdd(const double lots_to_add)
   {
    if(!BiasRescueActive || lots_to_add<=0.0) return true;
    if(Bias_Exit_Max_Exposure_Adds>=0 && BiasRescuePositiveAdds>=Bias_Exit_Max_Exposure_Adds)
    {
     CloseBiasRescue("Bias Rescue Exit: Exposure budget exhausted");
     return false;
    }

    double standing=GetStandingLots(true)+lots_to_add;
    double perUnit=PriceValuePerPointPerLot();
    double spread=MathAbs(SymbolInfoDouble(_Symbol,SYMBOL_ASK)-SymbolInfoDouble(_Symbol,SYMBOL_BID));
    if(spread<=0.0 || !MathIsValidNumber(spread)) spread=MathAbs(ask-bid);
    double projected_pl=CurrentSequencePL()-(spread*perUnit*lots_to_add);
    if(standing<=0.0 || projected_pl<=-Risk)
    {
     CloseBiasRescue("Bias Rescue Exit: Risk gate failed");
     return false;
    }

    double projected_sl=0.0;
    if(!ComputeBiasRescueTargetPrice(-Risk,standing,projected_pl,projected_sl) || !IsBiasRescueStopLegal(projected_sl))
    {
     CloseBiasRescue("Bias Rescue Exit: Risk gate failed");
     return false;
    }
    return true;
   }
//---------------------- planned Smart Peak standing exposure at a stored level
   double PlannedPeakStandingAtLevel(const int level_index)
   {
    if(level_index<0) return 0.0;
    if(ArraySize(LotsCum)<=0 && StartLots>0.0)
    {
     BuildRawLots(StartLots);
     ScaleRawLots();
     BuildNormalizedLots();
     BuildCumulativeLots(LotsNorm);
    }
    int n=ArraySize(LotsCum);
    if(n<=0) return 0.0;
    int idx=level_index;
    if(idx>=n) idx=n-1;
    double planned=LotsCum[idx];
    if(!MathIsValidNumber(planned) || planned<0.0) planned=0.0;
    return planned;
   }
//---------------------- locate the stored level corresponding to the active retrace price
   int FindRetraceLevelIndex(const double level_price)
   {
    if(!(level_price>0.0) || !MathIsValidNumber(level_price)) return -1;

    double eps=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
    if(!(eps>0.0) || !MathIsValidNumber(eps)) eps=_Point;
    if(!(eps>0.0) || !MathIsValidNumber(eps)) eps=1e-8;
    eps*=2.0;

    int best=-1;
    double bestDiff=DBL_MAX;
    for(int i=0; i<Level_Count; i++)
    {
     double diff=MathAbs(TradeLevels[i].price_level-level_price);
     if(diff<=eps && diff<bestDiff)
     {
      best=i;
      bestDiff=diff;
     }
    }
    return best;
   }
//---------------------- dynamic next deeper lot for Smart Peak mode
   double CalcNextLotsPeakSmart()
   {
    double standing=GetStandingLots(true);
    if(!Traded)
    {
     standing=0.0;
     for(int i=0; i<Level_Count; i++)
        if(TradeLevels[i].lots>0.0) standing+=TradeLevels[i].lots;
    }

    int N=(Max_Seq_Trades>0) ? Max_Seq_Trades : 1;
    int idx=MathMin(Level_Count,N-1);
    double planned=PlannedPeakStandingAtLevel(idx);
    double nextLots=planned-standing;

    if(nextLots>0.0 && Lots_Max_Cum>0.0)
    {
     double remaining=StartLots*Lots_Max_Cum-standing;
     if(remaining<=0.0) return 0.0;
     if(nextLots>remaining) nextLots=remaining;
    }
    if(nextLots>0.0 && Lots_Max>0.01)
    {
     double tradeCap=Lots_Max*StartLots;
     if(nextLots>tradeCap) nextLots=tradeCap;
    }
    return NormalizedLots(nextLots);
   }
//---------------------- projected adverse loss after a Smart Peak positive add
   double ProjectedPeakSmartRemainingLoss(const int new_level_index,const double projected_standing)
   {
    double perUnit=PriceValuePerPointPerLot();
    if(perUnit<=0.0 || !MathIsValidNumber(perUnit)) return DBL_MAX;

    double base_grid=(Size_Grid==1234.5) ? GetSize(GRID) : Size_Grid;
    double standing=projected_standing;
    if(standing<0.0 || !MathIsValidNumber(standing)) standing=0.0;

    double loss=0.0;
    for(int i=new_level_index+1; i<Max_Seq_Trades; i++)
    {
     double d=GetSize(GRID_VALID,i,base_grid);
     if(d<0.0) d=-d;
     loss += d*perUnit*standing;
     standing=PlannedPeakStandingAtLevel(i);
    }
    return loss;
   }
//---------------------- live MLPS guard for Smart Peak positive exposure adds
   bool AllowPeakSmartPositiveAdd(const double lots_to_add)
   {
    if(Mode_Lots_Prog!=Lots_Prog_PeakSmart || lots_to_add<=0.0) return true;
    if(Risk<=0.0)
    {
     Print(Desc,": Smart Peak add blocked: Risk/MLPS > 0 is required for live MLPS gating.");
     return false;
    }
    if(EnforceSequenceMLPS("positive add")) return false;

    double standing=GetStandingLots(true);
    if(!Traded)
    {
     standing=0.0;
     for(int i=0; i<Level_Count; i++)
        if(TradeLevels[i].lots>0.0) standing+=TradeLevels[i].lots;
    }
    standing += lots_to_add;

    double perUnit=PriceValuePerPointPerLot();
    double spread=MathAbs(SymbolInfoDouble(_Symbol,SYMBOL_ASK)-SymbolInfoDouble(_Symbol,SYMBOL_BID));
    if(spread<=0.0 || !MathIsValidNumber(spread)) spread=MathAbs(ask-bid);

    double projectedPL=CurrentSequencePL()-(spread*perUnit*lots_to_add);
    double projectedLoss=ProjectedPeakSmartRemainingLoss(Level_Count,standing);
    double projectedWorstPL=projectedPL-projectedLoss;
    double tolerance=MathMax(1.0,Risk*0.01);
    if(projectedWorstPL < -Risk-tolerance)
    {
     Print(Desc,": Smart Peak add blocked by MLPS gate. ProjectedWorstPL=",DoubleToString(projectedWorstPL,2),
           " Risk=-",DoubleToString(Risk,2),
           " Lots=",DoubleToString(lots_to_add,2),
           " Standing=",DoubleToString(standing,2));
     return false;
    }
    return true;
   }
//---------------------- close excess Smart Peak exposure as prior levels are recrossed
   bool HandlePeakSmartRetrace(double price)
   {
    if(Virtual || !Active || !Traded || Mode_Lots_Prog!=Lots_Prog_PeakSmart || Peak_Smart_Release_PC<=0.0 || Level_Count<2)
       return true;
    if(EnforceSequenceMLPS("retrace")) return false;
    if(!(Level_Retrace>0.0) || !MathIsValidNumber(Level_Retrace)) return true;

    bool crossed=((dir==OP_BUY) ? (price>=Level_Retrace) : (price<=Level_Retrace));
    if(!crossed) return true;

    int retraceIdx=FindRetraceLevelIndex(Level_Retrace);
    if(retraceIdx<0) return true;

    double standing=GetStandingLots(true);
    double planned=PlannedPeakStandingAtLevel(retraceIdx);
    double excess=standing-planned;
    if(excess<=0.0)
    {
     AdvanceRetraceLevel();
     return true;
    }

    double sequencePL=CurrentSequencePL();
    if(sequencePL<=0.0) return true;

    double releaseFactor=MathMax(0.0,MathMin(100.0,Peak_Smart_Release_PC))*0.01;
    double maxCloseFactor=MathMax(0.0,MathMin(100.0,Peak_Smart_Max_Close_PC))*0.01;
    double lotsToClose=excess*releaseFactor;
    double maxClose=standing*maxCloseFactor;
    if(maxClose>0.0 && lotsToClose>maxClose) lotsToClose=maxClose;
    lotsToClose=NormalizedLots(lotsToClose);
    if(lotsToClose<=0.0)
    {
     AdvanceRetraceLevel();
     return true;
    }

    double beforePL=sequencePL;
    double closedLots=0.0;
    if(!closeLotsPeakSmart(lotsToClose,closedLots)) return false;
    if(closedLots<=0.0) return true;

    UpdateLockTPSL(Trades_Count);
    double afterPL=CurrentSequencePL();
    Print(Desc,": Smart Peak harvest retrace=",DoubleToString(Level_Retrace,_Digits),
          " planned=",DoubleToString(planned,2),
          " standing=",DoubleToString(standing,2),
          " excess=",DoubleToString(excess,2),
          " closed=",DoubleToString(closedLots,2),
          " seqPL ",DoubleToString(beforePL,2)," -> ",DoubleToString(afterPL,2));

    if(GetStandingLots(true)<=0.0)
    {
     End_Sequence("Sequence Closed: Smart Peak harvest flattened sequence");
     return false;
    }

    AdvanceRetraceLevel();
    return true;
   }
//---------------------- find the next retrace trigger that is closer to profit
   double FindNextRetraceLevel(double fromLevel)
   {
    if(Level_Count<2 || !(fromLevel>0.0) || !MathIsValidNumber(fromLevel)) return 0.0;

    double eps = SymbolInfoDouble(_Symbol,SYMBOL_POINT);
    if(!(eps>0.0) || !MathIsValidNumber(eps)) eps = _Point;
    if(!(eps>0.0) || !MathIsValidNumber(eps)) eps = 1e-8;

    double nextLevel = 0.0;
    bool found = false;
    for(int i=0; i<Level_Count; i++)
    {
     double lvl = TradeLevels[i].price_level;
     if(!(lvl>0.0) || !MathIsValidNumber(lvl)) continue;

     if(dir==OP_BUY)
     {
      if(lvl > fromLevel + eps && (!found || lvl < nextLevel))
      {
       nextLevel = lvl;
       found = true;
      }
     }
     else if(dir==OP_SELL)
     {
      if(lvl < fromLevel - eps && (!found || lvl > nextLevel))
      {
       nextLevel = lvl;
       found = true;
      }
     }
    }
    return found ? nextLevel : 0.0;
   }
//---------------------- consume the current retrace trigger and arm the next one
   void AdvanceRetraceLevel()
   {
    if(!(Level_Retrace>0.0) || !MathIsValidNumber(Level_Retrace)) return;
    Retrace_Triggered = true;
    Level_Retrace = FindNextRetraceLevel(Level_Retrace);
   }
//---------------------- dynamic next deeper lot for CumPartial mode
   double CalcNextLotsCumPartial()
   {
    double standing = GetStandingLots(true);
    if(standing<=0.0) return 0.0;

    int N = (Max_Seq_Trades>0) ? Max_Seq_Trades : 1;
    int lvl = MathMin(Level_Count,N-1);
    double w2 = (double)lvl / (double)N;
    double w1 = 1.0 - w2;
    double Leff = (w1*Lots_Exponent + w2*Lots_Exponent*Lots_Factor);

    double nextLots = standing * (Leff - 1.0);
    if(nextLots > 0.0 && Lots_Max_Cum>0.0)
    {
     double remaining = StartLots*Lots_Max_Cum - standing;
     if(remaining <= 0.0) return 0.0;
     if(nextLots > remaining) nextLots = remaining;
    }
    if(nextLots > 0.0 && Lots_Max>0.01)
    {
     double tradeCap = Lots_Max*StartLots;
     if(nextLots > tradeCap) nextLots = tradeCap;
    }
    return NormalizedLots(nextLots);
   }
//---------------------- close standing volume as prior levels are recrossed
   bool HandlePartialRetrace(double price)
   {
    if(Virtual || !Active || !Traded || Mode_Lots_Prog!=Lots_Prog_CumPartial || Partial_Profit_Factor<=0.0 || Level_Count<2)
       return true;
    if(!(Level_Retrace>0.0) || !MathIsValidNumber(Level_Retrace)) return true;

    bool crossed = ((dir==OP_BUY) ? (price >= Level_Retrace) : (price <= Level_Retrace));
    if(!crossed) return true;

    double factor = MathMax(0.0,MathMin(100.0,Partial_Profit_Factor))*0.01;
    double standing = GetStandingLots(true);
    if(standing <= 0.0)
    {
     End_Sequence("Sequence Closed: No standing lots on retrace");
     return false;
    }

    double lotsToClose = NormalizedLots(standing * factor);
    if(lotsToClose > standing) lotsToClose = NormalizedLots(standing);
    if(lotsToClose <= 0.0)
    {
     AdvanceRetraceLevel();
     return true;
    }

    if(!closeLots(lotsToClose)) return false;

    UpdateLockTPSL(Trades_Count);
    if(GetStandingLots(true) <= 0.0)
    {
     End_Sequence("Sequence Closed: Partial retrace flattened sequence");
     return false;
    }

    AdvanceRetraceLevel();
    return true;
   }
//---------------------- build cumulative adverse distances (price units)
   void BuildDistances()
   {
    ArrayResize(Distances,Max_Seq_Trades,Max_Seq_Trades); ArrayInitialize(Distances,0.0);
    double base_grid = (Size_Grid==1234.5) ? GetSize(GRID) : Size_Grid;

    for(int i=1;i<Max_Seq_Trades;i++)
    {
     double d = GetSize(GRID_VALID,i,base_grid);          // step distance (price units)
     if(d<0.0) d=-d;                                      // store magnitudes
     Distances[i] = Distances[i-1] + d;                   // cumulative adverse travel
    }
   }
// B49b:begin start-distances
// P-B49b-start-nonfinite-distances (Claude-Mac GOAT-EA#266 6430221100): the RiskperSeq solver reads Distances[]. With a
// pips Grid_Size but an ATR Grid_Min_/Grid_Max_, GetSize(GRID_VALID) answers GOAT_ATR_UNAVAILABLE (EMPTY_VALUE) while
// ATR_Buf is empty, so a distance is the sentinel or infinite and the solver settles on the minimum volume. That start is
// refused (logged once per side until the distances are usable) and keeps no sizing, like a denied candidate. B47
// indexed the empty ATR_Buf in that state (MT5 removed the EA), so a B47 run that completed never reaches the refusal.
   bool StartDistancesUnavailable()
   {
    int side=(dir==OP_SELL) ? 1 : 0;
    bool unavailable=false;
    for(int i=1; i<ArraySize(Distances) && !unavailable; i++)
     if(!MathIsValidNumber(Distances[i]) || Distances[i]>=GOAT_ATR_UNAVAILABLE) unavailable=true;
    if(!unavailable) {g_goat_start_distances_logged[side]=false; return false;}
    if(!g_goat_start_distances_logged[side])
    {
     g_goat_start_distances_logged[side]=true;
     Print("GOAT sizes: start_refused reason=grid_distance_unavailable side=",(dir==OP_BUY ? "BUY" : "SELL")," symbol=",_Symbol,
           " (RiskperSeq needs every grid distance and the ATR indicator is not ready: no order; the next start solves again)");
    }
    if(!Active && !Traded)
    {
     Size_Grid=Size_Lock=Size_TP=Size_SL=Size_TSL=1234.5;
     StartLots=PeakLots=PeakCumLots=ScaleFactor=0.0;
     ArrayResize(LotsRaw,0,Max_Seq_Trades); ArrayResize(LotsNorm,0,Max_Seq_Trades); ArrayResize(LotsCum,0,Max_Seq_Trades); ArrayResize(Distances,0,Max_Seq_Trades);
    }
    return true;
   }
// B49b:end start-distances
// B49b:begin first-order-gates
// F5 (Gate_Recheck=Gate_AtFirstOrder; anatomy 02 §5.7, EX-11): every start's first real order (an immediate start, a
// promoted virtual candidate, the delayed-live first order) passes each start gate for this sequence's own direction,
// or the candidate ends with a logged reason and keeps no sizing. Legacy: never refuses (B49a).
   bool FirstOrderGatesRefused()
   {
    if(Gate_Recheck!=Gate_AtFirstOrder || Virtual || GuardRealStarted) return false; // B52 (Codex GOAT-EA#296 4502419410): exempt once a real order opened, not once Traded: a ladder whose first levels were below the volume minimum traded nothing real
    int side=(dir==OP_SELL) ? 1 : 0;
    string reason=GoatFirstOrderGateReason(dir,(dir==OP_BUY) ? Seq_Sell.Traded : Seq_Buy.Traded);
    if(reason=="") return false;
    g_goat_first_order_refused[side]=true;
    Print("GOAT gates: first order refused side=",(dir==OP_BUY ? "BUY" : "SELL")," gate=",reason," (Gate_Recheck: every start gate holds at the first real order)");
    if(Active) End_Sequence("Gate at first order: "+reason);
    else
    {
     Size_Grid=Size_Lock=Size_TP=Size_SL=Size_TSL=1234.5;
     StartLots=PeakLots=PeakCumLots=ScaleFactor=0.0;
     ArrayResize(LotsRaw,0,Max_Seq_Trades); ArrayResize(LotsNorm,0,Max_Seq_Trades); ArrayResize(LotsCum,0,Max_Seq_Trades); ArrayResize(Distances,0,Max_Seq_Trades);
    }
    return true;
   }
// B49b:end first-order-gates
// B49b:begin close-path
// F3 (Fix_ClosePath; D3/R14): B49a ends a sequence right after a close request even when the close failed (a bias exit
// is edge-triggered, so it is never retried), leaving its positions with no MLPS, no lock and no session close. Under
// the flag an end requested while this real sequence's positions are still open is deferred: the request is kept,
// adds are frozen (Add_Level), and ClosePendingPump retries the close once per server second until flat, then ends the
// sequence with the original reason. Off: never defers (B49a).
   bool EndDeferredUntilFlat(const string desc)
   {
    if(Fix_ClosePath!=GoatFix_On || Virtual || !Active || !Traded) return false;
    if(FindNumberOfPositions(dir,MAGIC1)==0) return false;
    if(ClosePendingReason=="")
       Print(Desc,": ",desc," requested while positions remain open: the close is retried and the sequence ends when flat (Fix_ClosePath)");
    ClosePendingReason=desc;
    return true;
   }
   void ClosePendingPump()
   {
    if(ClosePendingReason=="") return;
    if(!Active) {ClosePendingReason=""; ClosePendingTried=0; return;}
    if(GoatTickLoadHold(dir==OP_BUY ? 4 : 5)) return; // B49b (LAG-B): the scan below at most once per real second
    if(FindNumberOfPositions(dir,MAGIC1)>0)
    {
     datetime now=TimeCurrent();
     if(now==ClosePendingTried) return;   // once per server second (deterministic in the tester)
     ClosePendingTried=now;
     CloseAllPositions(dir,MAGIC1);
     if(FindNumberOfPositions(dir,MAGIC1)>0) return;
    }
    string reason=ClosePendingReason;
    ClosePendingReason=""; ClosePendingTried=0;
    End_Sequence(reason);
   }
// B49b:end close-path
//---------------------- compute loss path and max loss (uses LotsCum & Distances)
   double FindCumLoss()
   {
    double LossPath[];
    ArrayResize(LossPath,Max_Seq_Trades,Max_Seq_Trades); ArrayInitialize(LossPath,0.0);
    double perUnit = PriceValuePerPointPerLot();

    double loss=0.0, maxLoss=0.0; int maxStep=0;
    for(int i=1;i<Max_Seq_Trades;i++)
    {
     double delta     = Distances[i] - Distances[i-1];    // adverse move between (i-1)→i
     double standing  = LotsCum[i-1];                     // net lots before opening level i
     if(standing<0.0) standing=0.0;                       // safety clamp
     loss += delta * perUnit * standing;                  // realized+floating unchanged at cut; equity drops only on adverse move
     LossPath[i] = loss;
     if(loss>maxLoss) {maxLoss=loss; maxStep=i;}
    }
    //MaxLossPlanned = maxLoss;//MaxLossAtStep  = maxStep;
    return maxLoss;
   }
//----------------------
   bool Add_Level(double Level_New)
   {
    if(TimeCurrent()>Expiry) {if(GoatExpiryManageOnly()) return false; Alert("This version expired on "+TimeToString(Expiry,TIME_DATE)+". Go to "+URL_Web+" to download the latest version."); ExpertRemove();} // B49b (F1): live, an expired build adds nothing and manages what it holds
  //if(!IsLicensed())        {Alert("Trial Expired"); return false;}
    if(!Virtual && GoatCidGuardAddFrozen(dir,Level_Count+1)) return false; // B47: cid_duplicate freezes adds (grid and rescue) of a real sequence
    if(!Virtual && ManageOnlyFrozen(Level_Count+1)) return false; // B49a (F1-lite): an adopted basket, or a failed restart record, freezes adds
    if(!Virtual && ClosePendingReason!="") return false; // B49b (F3): no add while an end waits for its close
    if((Virtual || Level_Count==0) && GoatEntriesHeld()) return false; // B49b (LAG-A): no virtual level, promotion or first level on an old price, before anything is built
    if(Level_Count<Max_Seq_Levels && Trades_Count<Max_Seq_Trades)
    {
     //if(StopOut_Flag || Sequence_pause_Flag) return false;
     if(Virtual && Level_Count==Delay_Trade && ((dir==OP_BUY&&!Seq_Buy.Active) || (dir==OP_SELL&&!Seq_Sell.Active)))
     {
// B50:begin b50-virtual-block
      // B50 (A0, GOAT-EA#273 P2): while the clock blocks new entries (the rollover window, a live clock mismatch) a virtual
      // sequence never becomes a real first entry; it waits, as SignalEntryTrigger does. A real sequence still adds.
      static bool b50_virtual_block_logged=false;
      if(g_GoatEntryBlocked)
        {
         if(!b50_virtual_block_logged) Print(Desc+": real start refused, new entries are blocked by the clock (B50)");
         b50_virtual_block_logged=true;
         return false;
        }
      b50_virtual_block_logged=false;
// B50:end b50-virtual-block
      bool ret=false;
      g_goat_first_order_refused[(dir==OP_SELL) ? 1 : 0]=false; // B49b (F5)
      if     (dir==OP_BUY &&MustCheck_Buy && DashboardEntryAllowed(OP_BUY))    ret=Seq_Buy.Add_Level(ask);
      else if(dir==OP_SELL&&MustCheck_Sell&& DashboardEntryAllowed(OP_SELL))   ret=Seq_Sell.Add_Level(bid);
      if(ret) End_Sequence("Real Sequence Start");
      else if(g_goat_first_order_refused[(dir==OP_SELL) ? 1 : 0]) End_Sequence("Gate at first order"); // B49b (F5): its promoted order was refused, so the candidate ends too
      return false;
     }
     // Locking levels; is this active and traded ?
     if(Size_Grid==1234.5) Size_Grid = GetSize(GRID);
     if(Size_Lock==1234.5) Size_Lock = GetSize(LOCK);
     if(Size_TP  ==1234.5) Size_TP   = GetSize(OP_TP);
     if(Size_SL  ==1234.5) Size_SL   = GetSize(OP_SL);
     if(Size_TSL ==1234.5) Size_TSL  = GetSize(TSL);
     if(SizesUnavailable()) return false; // B49a (F1-lite): no start on an ATR size GetSize could not read (Claude-Mac GOAT-EA#266)
     if(EnforceSequenceMLPS("add level")) return false;

     bool   hadPriorLevel = (Level_Count>0);
     double prevLevel     = Level_Last;

     double Lots_Calc=0.0; double Lots_Delayed=0.0;

     if(Level_Count==0)
     {
           if(Mode_Lots==FixedLots)      Lots_Calc = StartLots = Lots;
      else if(Mode_Lots==ScaledLots)     Lots_Calc = StartLots = Lots*AccountInfoDouble(ACCOUNT_EQUITY)/1000;
    //else if(Mode_Lots==PercentageRisk) {return (Risk*0.01*AccountInfoDouble(ACCOUNT_EQUITY))/((Size_SL/_Point)*SymbolInfoDouble(Symbol(),SYMBOL_TRADE_TICK_VALUE));}
      else if(Mode_Lots==RiskperSeq)     Lots_Calc = StartLots = SolveStartLotsByRisk(Risk);
      if(Mode_Lots==RiskperSeq && StartDistancesUnavailable()) return false; // B49b: P-B49b-start-nonfinite-distances (Claude-Mac GOAT-EA#266)

      BuildRawLots(StartLots); ScaleRawLots(); BuildNormalizedLots(); BuildCumulativeLots(LotsNorm);
     }
   //else {Lots_Calc = TradeLevels[Level_Count-1].lots*Lots_Exponent;}//TradeLevels[0].lots*(MathPow(Lot_Exponent,Level_Count));
     else
     {
      if(Mode_Lots_Prog==Lots_Prog_CumPartial)      Lots_Calc = CalcNextLotsCumPartial();
      else if(Mode_Lots_Prog==Lots_Prog_PeakSmart)  Lots_Calc = CalcNextLotsPeakSmart();
      else
      {
       //if(Level_Count>=ArraySize(LotsNorm)) Level_Count=ArraySize(LotsNorm)-1;
       int idx = MathMin(Level_Count, ArraySize(LotsNorm)-1);
     //Lots_Calc = LotsNorm[Level_Count];//Level_Lots(Level_Count);
       Lots_Calc = LotsNorm[idx];
      }
     }
     Lots_Calc = NormalizedLots(Lots_Calc);
     //Print("Level="+(Level_Count+1)+" LotsCalc="+DoubleToString(Lots_Calc,3)+" ");
     string Desc_lvl = Desc+" Lvl "+IntegerToString(Level_Count+1,2,'0');
     //-----------------------------------------------------------------
     //  UNWIND branch  – negative lot triggers partial close
     if(Lots_Calc<0.0 && MathAbs(Lots_Calc)>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
     {
      double lotsToCut = MathAbs(Lots_Calc);
      if(closeLots(lotsToCut))                                  //  partial close
      {
       //  write a *virtual* level so VWAP in UpdateLockTPSL stays correct
       Trades_Count++;
       //BuildTradeLevels();
       Level_Count = ArrayResize(TradeLevels,Level_Count+1,Max_Seq_Levels);
       TradeLevels[Level_Count-1].price_level = Level_Last = Level_New;
       TradeLevels[Level_Count-1].price_trade = 0.0;           // no last open
     //TradeLevels[Level_Count-1].lots        = Lots_Calc;     // negative
       TradeLevels[Level_Count-1].sl          = 0.0;
       TradeLevels[Level_Count-1].tp          = 0.0;
       TradeLevels[Level_Count-1].ticket      = 0;             // virtual tag
       if(Mode_Lots_Prog==Lots_Prog_PeakSmart && hadPriorLevel) {Level_Retrace=prevLevel; Retrace_Triggered=false;}
       UpdateLockTPSL(Trades_Count);                           // refresh Lock/TP/SL
       GoatHLineCreate(0,Desc_lvl,0,Level_New,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0); // B58 headless
       Print(Desc_lvl,": Price=",DoubleToString(Level_New,Digits())," Partial‑Closed Lot=",DoubleToString(lotsToCut,2));
       return true;
      }
      else return false;
     }
     if((Lots_Calc>0.0 || !Traded) && GoatEntriesHeld()) return false; // B49b (LAG-A): past the unwind only an add, or a level on a sequence with no real order yet, stops: a zero level on a traded ladder must advance to the cuts behind it. No level, count or price has been written yet (CalcNextLots* can refresh ticket lots and rebuild lot arrays, which is harmless); closes, stops, MLPS and unwinds never stop here
     //-----------------------------------------------------------------
     // virtual delayed lots
     if(!Virtual && !Traded && Delay_Lots_Add && Level_Count==MathAbs(Delay_Trade_Live) && Level_Count>0 && Lots_Calc>0)
     {
      for(int i=0;i<Level_Count;i++) Lots_Delayed += TradeLevels[i].lots;
                                     Lots_Delayed += Lots_Calc;
    //if(!Delay_Lots_Add)            Lots_Delayed  = Lots_Calc;
     }
     //-----------------------------------------------------------------
     if(!Virtual && Level_Count>=MathAbs(Delay_Trade_Live))
     { //int oppDir = (dir == OP_BUY) ? POSITION_TYPE_SELL : POSITION_TYPE_BUY;
     double LotsToBeSent=(Lots_Calc>0)?MathMax(Lots_Calc,Lots_Delayed):Lots_Calc;
      if((Mode_Lots_Prog==Lots_Prog_CumPartial || Mode_Lots_Prog==Lots_Prog_PeakSmart) && MathAbs(LotsToBeSent)<SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
      {
       Print(Desc_lvl,": Dynamic next lots below broker minimum");
       return false;
      }

      if(LotsToBeSent>(Lots_Max*StartLots) && Lots_Max>0.01) LotsToBeSent=Lots_Max*StartLots;
      if(LotsToBeSent>0.0 && !AllowPeakSmartPositiveAdd(LotsToBeSent)) return false;
      if(BiasRescueActive && LotsToBeSent>0.0 && !AllowBiasRescuePositiveAdd(LotsToBeSent)) return false;
      if(FirstOrderGatesRefused()) return false; // B49b (F5): Gate_Recheck, the first real order passes every start gate

      bool has_real_order=(MathAbs(LotsToBeSent)>=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN));
      bool previously_traded=GuardRealStarted;
      GoatTraceEnsureSequence(TraceSequenceID,dir,Virtual);
      g_trace_current_sequence=TraceSequenceID;
      LastRetCode=0;
      bool guard_opened=OpenPosition(dir,MAGIC1,LotsToBeSent,Level_SL,Size_SL,Size_TP,Desc_lvl,GuardRealStarted);
      g_trace_current_sequence=0;
      if(g_direction_guard_send_attempted) GoatDirectionGuardResult(dir,(uint)LastRetCode,guard_opened,previously_traded);
      if(g_direction_guard_denied)
      {
       if(!Active && !Traded)
       {
        // A denied candidate did not start a sequence: do not retain its ATR sizing.
        Size_Grid=Size_Lock=Size_TP=Size_SL=Size_TSL=1234.5;
        StartLots=PeakLots=PeakCumLots=ScaleFactor=0.0;
        ArrayResize(LotsRaw,0,Max_Seq_Trades); ArrayResize(LotsNorm,0,Max_Seq_Trades); ArrayResize(LotsCum,0,Max_Seq_Trades); ArrayResize(Distances,0,Max_Seq_Trades);
       }
       return false;
      }

      if(guard_opened && has_real_order) GuardRealStarted=true;
      if(guard_opened)
       {
        if(!Active) Print(Desc+" Sequence Started @ "+DoubleToString(Level_New,_Digits));
        if(!Traded) {Sequences++; }//FirstTradeEquity=AccountInfoDouble(ACCOUNT_EQUITY);}
        Active=Traded=true; Trades_Count++;
        GoatTraceActivate(TraceSequenceID);
        Level_Count = ArrayResize(TradeLevels,Level_Count+1,Max_Seq_Levels);
        TradeLevels[Level_Count-1].price_level = Level_Last = Level_New;
        TradeLevels[Level_Count-1].price_trade = LastOpen;
        TradeLevels[Level_Count-1].lots        = Lots_Order;//Lots_Calc;//GetNormalizedLots(Lots_Calc);     // Max Lots issue solved
        TradeLevels[Level_Count-1].sl          = Level_SL = LastSL;
        TradeLevels[Level_Count-1].tp          = LastTP;
        TradeLevels[Level_Count-1].ticket      = LastOrderTicket;
        if(Ledger_Mode==Ledger_PositionJoin && LastOrderTicket>0) {LedgerAddPosition((ulong)LastOrderTicket); AccumulateSequenceDealPL((ulong)LastDealTicket);} // B49a (F2): join the position, book its entry commission
        if(LastOrderTicket>0) {if(PersistStartMsc==0) PersistStart((ulong)LastOrderTicket); else PersistLevels();} // B49a (F1-lite): the first real level starts the restart record, each later one updates its level count
        if(BiasRescueActive && Lots_Order>0.0) BiasRescuePositiveAdds++;
        if(Mode_Lots_Prog==Lots_Prog_PeakSmart && hadPriorLevel) {Level_Retrace=prevLevel; Retrace_Triggered=false;}
        if(Mode_Lots_Prog==Lots_Prog_CumPartial && hadPriorLevel && !Retrace_Triggered) Level_Retrace = prevLevel;
        //Sleep(1000);
        UpdateLockTPSL(Trades_Count);
        GoatHLineCreate(0,Desc_lvl,0,Level_New,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0); // B58 headless
        Print(Desc_lvl,": Price=",DoubleToString(Level_New,Digits())," Lots=",DoubleToString(Lots_Order,2),"/",DoubleToString(MathMax(Lots_Calc,Lots_Delayed),2)," Filled");
        return true;
       }
       else {if(LastRetCode!=741 && LastRetCode!=742) Print(Desc_lvl,": Price=",DoubleToString(Level_New,_Digits)," Lots=",DoubleToString(Lots_Order,2),"/",DoubleToString(MathMax(Lots_Calc,Lots_Delayed),2) // B49b (F6): a pre-trade refusal is logged once a minute (GoatPreTradeRefusal), not every tick; B52 (Codex GOAT-EA#296 4502419403): its code test inlined (one use)
                           ," Failed. Return Code:",LastRetCode," ID:",GetRetcodeID(LastRetCode)); return false;}
     }
     else
     {
      if((Mode_Lots_Prog==Lots_Prog_CumPartial || Mode_Lots_Prog==Lots_Prog_PeakSmart) && MathAbs(Lots_Calc)<SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN))
      {
       Print(Desc_lvl,": Dynamic next lots below broker minimum");
       return false;
      }
      if(!Active) Print(Desc+" Sequence Started @ "+DoubleToString(Level_New,_Digits));
      Active=true;
      GoatTraceEnsureSequence(TraceSequenceID,dir,Virtual);
      GoatTraceActivate(TraceSequenceID);
      Level_Count = ArrayResize(TradeLevels,Level_Count+1,Max_Seq_Levels);
      TradeLevels[Level_Count-1].price_level = Level_Last = Level_New;
      TradeLevels[Level_Count-1].price_trade = 0.0;
      TradeLevels[Level_Count-1].lots        = Lots_Calc;//GetNormalizedLots(Lots_Calc);
    //TradeLevels[Level_Count-1].sl          = 0.0;
      TradeLevels[Level_Count-1].tp          = (dir==OP_BUY)?NormalizeDouble(ask+Size_TP,_Digits):NormalizeDouble(bid-Size_TP,_Digits);
      if(Mode_Lots_Prog==Lots_Prog_PeakSmart && hadPriorLevel) {Level_Retrace=prevLevel; Retrace_Triggered=false;}
      if(Mode_Lots_Prog==Lots_Prog_CumPartial && hadPriorLevel && !Retrace_Triggered) Level_Retrace = prevLevel;
      UpdateLockTPSL();
      GoatHLineCreate(0,Desc_lvl,0,Level_New,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0); // B58 headless
      Print(Desc_lvl,": Price=",DoubleToString(Level_New,_Digits)," Lots=",DoubleToString(Lots_Calc,2),(Virtual?" Virtual":" Delayed"));
      return true;
     }
    }
    else
    {
     if(CloseAtMaxLevels && !Virtual)
     {
      CloseAllPositions(dir,MAGIC1);
      int Trades=FindNumberOfPositions(dir,MAGIC1);
      if(Trades==0) End_Sequence("Sequence Closed: Max Levels/Trades reached");
     }
    }
    return false;
   }
//----------------------
   void UpdateLockTPSL(int count=0)
   {
    if(Adopted && !AdoptSizes) return; // B49a (F1-lite): an adopted basket without its frozen sizes keeps its broker SL/TP
    Level_Lock=Level_TP=Level_Entry=LotsTotal=0.0;
    double Lock_Factor=1;
    if(count>0 && Lock_Profit_Flexibility<1.0)
    {
     Lock_Factor = 1-(1-Lock_Profit_Flexibility)*((double)count/(double)Max_Seq_Trades);
     Lock_Factor = 1-(1-Lock_Profit_Flexibility)*MathPow(((double)count/(double)Max_Seq_Trades),2);
    }
    //Comment(Lock_Factor);
    for(int i=0; i<Level_Count; i++)
    {
     if(1)//PositionSelectByTicket(TradeLevels[i].ticket))
     {
      //if(dir==OP_BUY){
      //Level_Lock += TradeLevels[i].lots * (TradeLevels[i].price_level + Size_Lock*Lock_Factor);
                                          //(TradeLevels[i].price_level + Size_TP);}
      //Level_TP   += TradeLevels[i].lots * (TradeLevels[i].tp);}
      //if(dir==OP_SELL){
      //Level_Lock += TradeLevels[i].lots * (TradeLevels[i].price_level - Size_Lock*Lock_Factor);
                                          //(TradeLevels[i].price_level - Size_TP);}
      //Level_TP   += TradeLevels[i].lots * (TradeLevels[i].tp);}
      if(TradeLevels[i].lots <= 0.0)     continue;   // skip buried/closed levels
      Level_Entry+= TradeLevels[i].lots * (TradeLevels[i].price_level);
      LotsTotal  += TradeLevels[i].lots;
      //Print("Level="+i+" Lots="+DoubleToString(TradeLevels[i].lots,3)+" "+DoubleToString(TradeLevels[i].lots * (TradeLevels[i].price_level),2));
     }
    }
    if(LotsTotal <= 0.0)   return;      // nothing active → early exit
    Level_Entry /= LotsTotal;

    GoatHLineCreate(0,Desc+" CumulativePrice",0,Level_Entry,clrAqua,STYLE_DASHDOT,1,false,false,false,0); // B58 headless
    //------------
    if(Size_Lock!=0)
    {
     //Level_Lock /= LotsTotal;
     if     (dir==OP_BUY)  Level_Lock = Level_Entry + Size_Lock*Lock_Factor;
     else if(dir==OP_SELL) Level_Lock = Level_Entry - Size_Lock*Lock_Factor;
     Level_Lock = NormalizeDouble(Level_Lock,_Digits);
     if(Mode_Lots_Prog==Lots_Prog_PeakSmart && Traded && !BiasRescueActive)
     {
      double targetLockPL=MathAbs(Size_Lock*Lock_Factor)*PriceValuePerPointPerLot()*LotsTotal;
      double smartLock=0.0;
      if(targetLockPL>0.0 && ComputeBiasRescueTargetPrice(targetLockPL,LotsTotal,CurrentSequencePL(),smartLock))
         Level_Lock=smartLock;
     }
     //Print("Level_Entry="+DoubleToString(Level_Entry,_Digits)+" Lock="+Level_Lock+" SizeLock="+DoubleToString(Size_Lock*Lock_Factor,2));
     GoatHLineCreate(0,Desc+" LockLine",0,Level_Lock,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_SOLID,1,false,false,false,0); // B58 headless
    }
    else
    {
     if     (dir==OP_BUY)  Level_Lock=999999;
     else if(dir==OP_SELL) Level_Lock=0;
    }
    //------------
    if(Size_TP!=0)
    {
     //Level_TP   /= LotsTotal;
     if     (dir==OP_BUY)  Level_TP = Level_Entry + Size_TP;
     else if(dir==OP_SELL) Level_TP = Level_Entry - Size_TP;
     Level_TP   = NormalizeDouble(Level_TP,_Digits);
     if(!Virtual && (!Traded||Mode_Operation==Operation_Standard))
                                               GoatHLineCreate(0,Desc+" TPLine",0,Level_TP,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASH,1,false,false,false,0); // B58 headless
     else if(!GoatChartHeadless()) {if(ObjectFind(0,Desc+" TPLine")>=0) HLineDelete(0,Desc+" TPLine");} // B58 headless
    }
    else
    {
     if     (dir==OP_BUY)  Level_TP=999999;
     else if(dir==OP_SELL) Level_TP=0;
    }
    //------------
    if(Size_SL!=0)
    {
     //Level_SL   /= LotsTotal;
     if     (dir==OP_BUY)  Level_SL = Level_Entry - Size_SL;
     else if(dir==OP_SELL) Level_SL = Level_Entry + Size_SL;
     Level_SL   = NormalizeDouble(Level_SL,_Digits);
     if(!Virtual && (!Traded||Mode_Operation==Operation_Standard))
                                               GoatHLineCreate(0,Desc+" SLLine",0,Level_SL,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASHDOT,1,false,false,false,0); // B58 headless
     else if(!GoatChartHeadless()) {if(ObjectFind(0,Desc+" SLLine")>=0) HLineDelete(0,Desc+" SLLine");} // B58 headless
    }
    //------------
    if(BiasRescueActive)
    {
     if(!RefreshBiasRescueLevels()) return;

     if(Size_Lock!=0)
     {
      Level_Lock=BiasRescueBEPrice;
      GoatHLineCreate(0,Desc+" LockLine",0,Level_Lock,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_SOLID,1,false,false,false,0); // B58 headless
     }
     else
     {
      Level_TP=BiasRescueBEPrice;
      if(!Virtual && (!Traded||Mode_Operation==Operation_Standard))
                                                  GoatHLineCreate(0,Desc+" TPLine",0,Level_TP,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASH,1,false,false,false,0); // B58 headless
     }

     double normalSL=(Size_SL!=0) ? Level_SL : 0.0;
     Level_SL=EffectiveBiasRescueSL(normalSL);
     GoatHLineCreate(0,Desc+" SLLine",0,Level_SL,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASHDOT,1,false,false,false,0); // B58 headless
    }
    //------------
    if(Traded)
    {
     CTrade Trade;
     if(Ledger_Mode==Ledger_PositionJoin) Trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
     for(int i=0; i<Level_Count; i++)
     {
      double Level_TP_ = (Level_TP==999999)?0:Level_TP;
      if(PositionSelectByTicket(TradeLevels[i].ticket))
      {
       double Level_SL_ = BiasRescueActive ? TighterBiasStop(PositionGetDouble(POSITION_SL),Level_SL) : Level_SL;
       if(Adopted) Level_SL_ = TighterBiasStop(PositionGetDouble(POSITION_SL),Level_SL_); // B49a (F1-lite): an adopted basket's stop is never loosened (a trailed or rescued SL stays)
       if(Adopted) Level_TP_ = TighterTakeProfit(PositionGetDouble(POSITION_TP),Level_TP_); // B49b: P-B49b-adopt-rescue-tp, nor its TP (a rescue break-even TP stays)
       if(Fix_ClosePath==GoatFix_On && (Trailing || BiasRescueActive || !(Level_SL_>0.0))) Level_SL_ = TighterBiasStop(PositionGetDouble(POSITION_SL),Level_SL_); // B49b (F3 D2): a trailed or rescued stop is never moved back, and no stop is deleted by a computed SL of 0; the grid's averaged re-placement after an add or harvest still moves the SL as in B49a (Claude-Mac GOAT-EA#276 P1)
       if(PositionGetDouble(POSITION_TP)!=Level_TP_ || PositionGetDouble(POSITION_SL)!=Level_SL_)
       {
        int tp_errors_before=TPmodifyErrors; // B49b (LAG-A)
        if(!Trade.PositionModify(TradeLevels[i].ticket,Level_SL_,Level_TP_)) {TPmodifyErrors++; if(!MQLInfoInteger(MQL_TESTER)) PrintFormat("TP/SL modify failed: ticket=%I64d SL=%.6f TP=%.6f ret=%u (%s)",TradeLevels[i].ticket,Level_SL_,Level_TP_,Trade.ResultRetcode(),Trade.ResultRetcodeDescription());} TPSLmodifieds++; // B49b (F3 D5): a failed live modify is logged, never silent
        if(GoatModifyRejected(Trade.ResultRetcode(),TPmodifyErrors!=tp_errors_before,(ulong)TradeLevels[i].ticket,"TP/SL",Trade.ResultRetcodeDescription())) TPmodifyErrors++; // B49b (LAG-A): only the retcode says it was accepted
      }
     }
     }
    }
   }
//----------------------
   void UpdateLock()
   {
    Level_Lock=LotsTotal=0.0;

    for(int i=0; i<Level_Count; i++)
    {
     if(dir==OP_BUY)    Level_Lock += TradeLevels[i].lots * (TradeLevels[i].price_level + GetSize(LOCK));
     if(dir==OP_SELL)   Level_Lock += TradeLevels[i].lots * (TradeLevels[i].price_level - GetSize(LOCK));

     LotsTotal += TradeLevels[i].lots;
    }
    if(LotsTotal <= 0.0) {Alert("ERROR: LotsTotal==0 in UpdateLock()"); return;}
    Level_Lock /= LotsTotal; Level_Lock = NormalizeDouble(Level_Lock,_Digits);

    GoatHLineCreate(0,Desc+" LockLine",0,Level_Lock,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_SOLID,1,false,false,false,0); // B58 headless
   }
//----------------------
   void TrailingStoploss()
   {
    if(Adopted && !AdoptSizes) return; // B49a (F1-lite): an adopted basket without its frozen sizes keeps its broker SL/TP
    ulong profile_started=g_PerformanceProfileTester ? GetMicrosecondCount() : 0;
    CTrade Trade;
    if(Ledger_Mode==Ledger_PositionJoin) Trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
    double SL;
    int MIN_SL_DELTA=5, MIN_SPLVL=(int)MathMax((long)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL),(long)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL));
    MIN_SPLVL=MathMax(MIN_SPLVL,1); // atleast 1 point to avoid boundary errors
    //double tick = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    if(BiasRescueActive && !BiasRescueBEProtected && IsBiasRescueBEReached() && IsBiasRescueStopLegal(BiasRescueBEPrice))
       BiasRescueBEProtected=true;
    for(int i=0; i<Level_Count; i++)
    {
     if(dir==OP_BUY)
     {
      if(Virtual && TSL_Size_<0) SL = NormalizeDouble(bid-GetSize(TSL),_Digits);
      else                       SL = NormalizeDouble(bid-Size_TSL,_Digits);

      if(Level_TSL==0.0 || (Level_TSL!=0.0&&SL>=Level_TSL)) {Level_TSL=SL; Trailing=true;}

      if(Traded && PositionSelectByTicket(TradeLevels[i].ticket))
      {
        double currSL=PositionGetDouble(POSITION_SL);
        // clamp to nearest legal on every adjustment
        double legal = NormalizeDouble(bid-MIN_SPLVL*_Point,_Digits);
        if(BiasRescueActive && BiasRescueSLPrice>0.0)
           SL = TighterBiasStop(SL,BiasRescueBEProtected ? TighterBiasStop(BiasRescueSLPrice,BiasRescueBEPrice) : BiasRescueSLPrice);
        if(SL > legal) SL = legal;
        // min movement threshold
       double minStep = MathMax(0.0001*bid,MIN_SL_DELTA*_Point);
       // after clamping, "is SL on the legal side" is guaranteed; no need to re-check it
       if(currSL==0.0 || (SL>currSL && (SL-currSL)>=minStep))
       {
        if(GoatTrailHeld((ulong)TradeLevels[i].ticket)) continue; // B49b (LAG-B): this ticket is backing off; the broker keeps its last accepted SL
        int tsl_errors_before=TSLmodifyErrors; // B49b (LAG-A)
        if(!Trade.PositionModify(TradeLevels[i].ticket,SL,PositionGetDouble(POSITION_TP)))
        {TSLmodifyErrors++; PrintFormat("TSL BUY modify failed: ticket=%I64u newSL=%.6f ret=%d (%s)",TradeLevels[i].ticket,SL,Trade.ResultRetcode(),Trade.ResultRetcodeDescription());} TSLmodifieds++; // B49b (F3): %.6f takes the double (B49a passed a string)
        if(GoatModifyRejected(Trade.ResultRetcode(),TSLmodifyErrors!=tsl_errors_before,(ulong)TradeLevels[i].ticket,"TSL BUY",Trade.ResultRetcodeDescription())) TSLmodifyErrors++; // B49b (LAG-A): only the retcode says it was accepted
        GoatTrailNote(dir,(ulong)TradeLevels[i].ticket,Trade.ResultRetcode()); // B49b (LAG-B): per ticket; only a real refusal counts
       }
       else g_TSLBuySkipped++;
      }
     }
     if(dir==OP_SELL)
     {
      if(Virtual && TSL_Size_<0) SL = NormalizeDouble(ask+GetSize(TSL),_Digits);
      else                       SL = NormalizeDouble(ask+Size_TSL,_Digits);

      if(Level_TSL==0.0 || (Level_TSL!=0.0&&SL<=Level_TSL)) {Level_TSL=SL; Trailing=true;}

      if(Traded && PositionSelectByTicket(TradeLevels[i].ticket))
      {
        double currSL=PositionGetDouble(POSITION_SL);
        // clamp to nearest legal on every adjustment
        double legal = NormalizeDouble(ask+MIN_SPLVL*_Point,_Digits);
        if(BiasRescueActive && BiasRescueSLPrice>0.0)
           SL = TighterBiasStop(SL,BiasRescueBEProtected ? TighterBiasStop(BiasRescueSLPrice,BiasRescueBEPrice) : BiasRescueSLPrice);
        if(SL < legal) SL = legal;
       // min movement threshold
       double minStep = MathMax(0.0001*ask,MIN_SL_DELTA*_Point);
       // after clamping, "is SL on the legal side" is guaranteed; no need to re-check it
       if(currSL==0.0 || (SL<currSL && (currSL-SL)>=minStep))
       {
        if(GoatTrailHeld((ulong)TradeLevels[i].ticket)) continue; // B49b (LAG-B): this ticket is backing off; the broker keeps its last accepted SL
        int tsl_errors_before=TSLmodifyErrors; // B49b (LAG-A)
        if(!Trade.PositionModify(TradeLevels[i].ticket,SL,PositionGetDouble(POSITION_TP)))
        {TSLmodifyErrors++; PrintFormat("TSL SELL modify failed: ticket=%I64u newSL=%.6f ret=%d (%s)",TradeLevels[i].ticket,SL,Trade.ResultRetcode(),Trade.ResultRetcodeDescription());} TSLmodifieds++;
        if(GoatModifyRejected(Trade.ResultRetcode(),TSLmodifyErrors!=tsl_errors_before,(ulong)TradeLevels[i].ticket,"TSL SELL",Trade.ResultRetcodeDescription())) TSLmodifyErrors++; // B49b (LAG-A): only the retcode says it was accepted
        GoatTrailNote(dir,(ulong)TradeLevels[i].ticket,Trade.ResultRetcode()); // B49b (LAG-B): per ticket; only a real refusal counts
       }
       else g_TSLSellSkipped++;
      }
     }
    }
    if((!Traded||Mode_Operation==Operation_Standard) && Level_TSL!=0) GoatHLineCreate(0,Desc+" TSL_Level",0,Level_TSL,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASHDOT,1,false,false,false,0); // B58 headless
    GoatPerformanceRecord(g_PerfTrailingUS,g_PerfTrailingCalls,profile_started);
   }
//------------------------------------------------------------------
//  SmartVolumeShrink v3 – ticket-only, cache-free,  minimises server requests (netting or hedging)
//------------------------------------------------------------------
   bool closeLots(double lotsReq)
   {
      const double VolMin  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
      const double VolStep = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);

      lotsReq = MathFloor((lotsReq + VolStep*0.5) / VolStep) * VolStep;
      if(lotsReq < VolMin - 1e-9) return true;

      CTrade tr;
      if(Ledger_Mode==Ledger_PositionJoin) tr.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
      int     safety = 64;

      while(lotsReq >= VolMin - 1e-9 && safety-- > 0)
      {
         ulong pickTk  = 0;  double pickVol = 0.0;  int pickIdx = -1;

         for(int i = 0; i < Level_Count; i++)
         {
            ulong tk = (ulong)TradeLevels[i].ticket;   if(tk == 0) continue;
            if(!PositionSelectByTicket(tk)) { TradeLevels[i].lots = 0.0; TradeLevels[i].ticket = 0; continue; }
            double v = PositionGetDouble(POSITION_VOLUME);
            if(MathAbs(v - lotsReq) < VolStep*0.5) { pickTk=tk; pickVol=v; pickIdx=i; break; }
         }
         if(pickTk == 0)
         {
            double bestDiff = DBL_MAX;
            for(int i = 0; i < Level_Count; i++)
            {
               ulong tk = (ulong)TradeLevels[i].ticket;   if(tk == 0) continue;
               if(!PositionSelectByTicket(tk)) { TradeLevels[i].lots = 0.0; TradeLevels[i].ticket = 0; continue; }
               double v = PositionGetDouble(POSITION_VOLUME);
               double d = v - lotsReq;
               if(d >= 0.0 && d < bestDiff) { bestDiff=d; pickTk=tk; pickVol=v; pickIdx=i; }
            }
         }
         if(pickTk == 0)
         {
            for(int i = 0; i < Level_Count; i++)
            {
               ulong tk = (ulong)TradeLevels[i].ticket;   if(tk == 0) continue;
               if(!PositionSelectByTicket(tk)) { TradeLevels[i].lots = 0.0; TradeLevels[i].ticket = 0; continue; }
               double v = PositionGetDouble(POSITION_VOLUME);
               if(v > pickVol) { pickTk=tk; pickVol=v; pickIdx=i; }
            }
         }
         if(pickTk == 0) break;

         double volCut   = MathMin(lotsReq, pickVol);
                volCut   = MathFloor((volCut + VolStep*0.5) / VolStep) * VolStep;
         bool   fullClose = (pickVol - volCut) < VolMin + 1e-9;
         if(volCut < VolMin - 1e-9) { fullClose=true; volCut=pickVol; }
         Pclosed++;
         bool ok = fullClose ? tr.PositionClose(pickTk)
                             : tr.PositionClosePartial(pickTk, volCut);
         if(!ok) {PcloseErrors++; Print("Close error ",_LastError); return false; }
         AccumulateSequenceDealPL((ulong)tr.ResultDeal());

         lotsReq -= fullClose ? pickVol : volCut;

         if(pickIdx >= 0)
         {
          double liveVol = 0.0;
          if(!fullClose && PositionSelectByTicket(pickTk)) liveVol = PositionGetDouble(POSITION_VOLUME);
          else if(!fullClose)                              liveVol = MathMax(0.0,pickVol-volCut);

          TradeLevels[pickIdx].lots = liveVol;
          if(fullClose || liveVol < VolMin - 1e-9)
          {
           TradeLevels[pickIdx].lots   = 0.0;
           TradeLevels[pickIdx].ticket = 0;
          }
         }
      }
      RefreshTicketLots();
      return (lotsReq < VolMin - 1e-9);
   }
//------------------------------------------------------------------
   bool closeLotsPeakSmart(double lotsReq,double &closedLots)
   {
      closedLots=0.0;
      const double VolMin  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
      const double VolStep = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);

      lotsReq = MathFloor((lotsReq + VolStep*0.5) / VolStep) * VolStep;
      if(lotsReq < VolMin - 1e-9) return true;

      CTrade tr;
      if(Ledger_Mode==Ledger_PositionJoin) tr.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
      int safety=64;

      while(lotsReq >= VolMin - 1e-9 && safety-- > 0)
      {
         ulong  pickTk=0;
         double pickVol=0.0;
         double pickProfit=0.0;
         double pickLevel=0.0;
         int    pickIdx=-1;

         for(int i=0; i<Level_Count; i++)
         {
            ulong tk=(ulong)TradeLevels[i].ticket;
            if(tk==0) continue;
            if(!PositionSelectByTicket(tk))
            {
               TradeLevels[i].lots=0.0;
               TradeLevels[i].ticket=0;
               continue;
            }

            double v=PositionGetDouble(POSITION_VOLUME);
            double pr=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
            if(v < VolMin - 1e-9 || pr <= 0.0) continue;

            double lvl=TradeLevels[i].price_level;
            bool better=false;
            if(pickIdx<0) better=true;
            else if(dir==OP_BUY  && lvl < pickLevel-_Point) better=true;
            else if(dir==OP_SELL && lvl > pickLevel+_Point) better=true;
            else if(MathAbs(lvl-pickLevel)<=_Point && pr>pickProfit) better=true;

            if(better)
            {
               pickTk=tk;
               pickVol=v;
               pickProfit=pr;
               pickLevel=lvl;
               pickIdx=i;
            }
         }

         if(pickTk==0) break;

         double volCut=MathMin(lotsReq,pickVol);
                volCut=MathFloor((volCut + VolStep*0.5) / VolStep) * VolStep;
         bool fullClose=(pickVol-volCut) < VolMin + 1e-9;
         if(volCut < VolMin - 1e-9) { fullClose=true; volCut=pickVol; }

         Pclosed++;
         bool ok=fullClose ? tr.PositionClose(pickTk)
                           : tr.PositionClosePartial(pickTk,volCut);
         if(!ok)
         {
            PcloseErrors++;
            Print("Smart Peak close error ",_LastError);
            return false;
         }
         AccumulateSequenceDealPL((ulong)tr.ResultDeal());

         double closedVol=fullClose ? pickVol : volCut;
         closedLots+=closedVol;
         lotsReq-=closedVol;

         if(pickIdx>=0)
         {
            double liveVol=0.0;
            if(!fullClose && PositionSelectByTicket(pickTk)) liveVol=PositionGetDouble(POSITION_VOLUME);
            else if(!fullClose)                              liveVol=MathMax(0.0,pickVol-volCut);

            TradeLevels[pickIdx].lots=liveVol;
            if(fullClose || liveVol < VolMin - 1e-9)
            {
               TradeLevels[pickIdx].lots=0.0;
               TradeLevels[pickIdx].ticket=0;
            }
         }
      }

      RefreshTicketLots();
      return true;
   }
//------------------------------------------------------------------
   bool closeLots2(double lotsReq)
   {
      const double VolMin  = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
      const double VolStep = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);

      if(lotsReq < VolMin - 1e-9) return true;          // nothing to do
      lotsReq  = MathFloor(lotsReq / VolStep) * VolStep;
      CTrade tr;
      if(Ledger_Mode==Ledger_PositionJoin) tr.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
      while(lotsReq >= VolMin - 1e-9)
      {
         // --- locate largest remaining ticket -----------------------------
         int    idx     = -1;
         double maxLot  = 0.0;
         for(int i=0;i<Level_Count;i++)
            if(TradeLevels[i].ticket > 0 && TradeLevels[i].lots > maxLot)
                  { maxLot = TradeLevels[i].lots; idx = i; }

         if(idx == -1) break;                           // no more tickets

         ulong   tk       = TradeLevels[idx].ticket;
         double  volPos   = PositionSelectByTicket(tk) ? PositionGetDouble(POSITION_VOLUME) : 0.0;
         double  volCut   = MathMin(maxLot , lotsReq);
         volCut           = MathFloor(volCut / VolStep) * VolStep;
         // safeguard: if the remaining volume after cut would fall *below* the broker’s minimum,
         // simply close the position instead of leaving an unusable stub.
         bool fullClose = (volPos - volCut) < VolMin + 1e-9;
         Pclosed++;
         bool ok = fullClose ? tr.PositionClose(tk) : tr.PositionClosePartial(tk, volCut); // one server hit, ticket gone

         if(!ok) { PcloseErrors++; Print("Close error ",_LastError); return false; }

         lotsReq -= fullClose ? volPos : volCut;         // how much net volume still to cut?
         // house‑keeping ----------------------------------------------------
         TradeLevels[idx].lots -= fullClose ? volPos : volCut;
         if(fullClose || TradeLevels[idx].lots < VolMin - 1e-9)
         {
            TradeLevels[idx].lots   = 0.0;
            TradeLevels[idx].ticket = 0;                 // mark as closed so Trailing SL ignores it
         }
      }
      //CleanClosedLevels();
      return (lotsReq < VolMin - 1e-9);                  // true = achieved requested reduction
   }
//------------------------------------------------------------------
//  CleanClosedLevels – purges buried (≤0‑lot) or ticket‑less records
   void CleanClosedLevels()
   {
      int newCount = 0;
      for(int i = 0; i < Level_Count; i++)
      {
         if(TradeLevels[i].lots > 0.0 && TradeLevels[i].ticket != 0)  // keep only standing volume
         {
            if(newCount != i) TradeLevels[newCount] = TradeLevels[i];
            newCount++;
         }
      }
      Level_Count = ArrayResize(TradeLevels,newCount,Max_Seq_Levels);
      // recalc quick helpers
      //Trades_Count = 0;
      //for(int k = 0; k < newCount; k++) if(TradeLevels[k].ticket > 0) Trades_Count++;
      //if(newCount > 0)   Level_Last = TradeLevels[newCount-1].price_level;
      //else              {Level_Last = 0.0; Active = false;}
   }
//------------------------------------------------------------------
//--- Re-scan live positions and sync stored volumes ------------------------
   void BuildTradeLevels()
   {
      const double VolMin = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);

      for(int i = 0; i < Level_Count; i++)
      {
         ulong tk = TradeLevels[i].ticket;
         // 1) ticket missing OR position closed  → mark as buried
         if(tk == 0 || !PositionSelectByTicket(tk))
         {
            TradeLevels[i].lots = -MathAbs(TradeLevels[i].lots);
            continue;
         }
         // 2) position still open – copy its current size
         double vol = PositionGetDouble(POSITION_VOLUME);
         // if, for any reason, standing volume is effectively zero, also bury
         TradeLevels[i].lots = (vol >= VolMin - 1e-9) ? vol: -MathAbs(TradeLevels[i].lots);
      }
   }
//----------------------
  };
//----------------------------------------------------------------------------------------------------------------------------------------------------
SEQUENCE       Seq_Buy,Seq_Sell,Seq_Buy_Virtual,Seq_Sell_Virtual;
CPositionInfo  m_position;       // object of CPositionInfo class
COrderInfo     m_order;          // object of COrderInfo class
// B49a:begin f2-owner
// B49a (F2): is a position this chart's? Under Ledger_PositionJoin an exit counts for this chart when its position was
// opened here (entry deal: MAGIC1 on this symbol), whatever magic the exit carries. The running sequences know their
// own positions; any other answer comes from the position's history once and is kept (newest GOAT_LEDGER_OWNER_CACHE).
// HistorySelectByPosition replaces the history selection, so callers that walk a selection collect first
// (GoatLedgerCollectExit) and ask afterwards.
#define GOAT_LEDGER_OWNER_CACHE 256
ulong g_GoatLedgerOwnerPosition[];
bool  g_GoatLedgerOwnerMine[];
bool GoatLedgerPositionMine(const ulong position_id)
  {
   if(position_id==0) return false;
   if(Seq_Buy.LedgerHasPosition(position_id) || Seq_Sell.LedgerHasPosition(position_id)) return true;
   for(int i=ArraySize(g_GoatLedgerOwnerPosition)-1; i>=0; i--)
      if(g_GoatLedgerOwnerPosition[i]==position_id) return g_GoatLedgerOwnerMine[i];
   if(!HistorySelectByPosition(position_id)) return false;   // unknown now: not cached, asked again next time
   bool mine=false,seen=false;
   for(int i=0; i<HistoryDealsTotal(); i++)
   {
      ulong deal=HistoryDealGetTicket(i);
      if(deal==0 || HistoryDealGetInteger(deal,DEAL_ENTRY)!=DEAL_ENTRY_IN) continue;
      mine=(HistoryDealGetInteger(deal,DEAL_MAGIC)==MAGIC1 && HistoryDealGetString(deal,DEAL_SYMBOL)==_Symbol);
      seen=true;
      break;
   }
   // Only an answer from the entry deal is kept: an entry not yet in the loaded history is asked again next time
   // (caching "not mine" would leave that position's exits uncounted for good; Claude-Mac GOAT-EA#265 P2).
   if(!seen) return false;
   int n=ArraySize(g_GoatLedgerOwnerPosition);
   if(n>=GOAT_LEDGER_OWNER_CACHE)
   {
      ArrayRemove(g_GoatLedgerOwnerPosition,0,1);
      ArrayRemove(g_GoatLedgerOwnerMine,0,1);
      n--;
   }
   ArrayResize(g_GoatLedgerOwnerPosition,n+1);
   ArrayResize(g_GoatLedgerOwnerMine,n+1);
   g_GoatLedgerOwnerPosition[n]=position_id;
   g_GoatLedgerOwnerMine[n]=mine;
   return mine;
  }
// OnInit: the cached owners belong to the MAGIC1 they were asked for, and a live re-init may restore another one.
void GoatLedgerOwnerReset()
  {
   ArrayResize(g_GoatLedgerOwnerPosition,0);
   ArrayResize(g_GoatLedgerOwnerMine,0);
  }
// A selected deal that the magic filter skipped: keep it for the join when it is an exit on this symbol.
void GoatLedgerCollectExit(const ulong deal,ulong &positions[],double &profits[],datetime &times[])
  {
   if(HistoryDealGetString(deal,DEAL_SYMBOL)!=_Symbol) return;
   long entry=HistoryDealGetInteger(deal,DEAL_ENTRY);
   if(entry!=DEAL_ENTRY_OUT && entry!=DEAL_ENTRY_OUT_BY) return;
   long type=HistoryDealGetInteger(deal,DEAL_TYPE);
   if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) return;
   int n=ArraySize(positions);
   ArrayResize(positions,n+1); ArrayResize(profits,n+1); ArrayResize(times,n+1);
   positions[n]=(ulong)HistoryDealGetInteger(deal,DEAL_POSITION_ID);
   profits[n]=HistoryDealGetDouble(deal,DEAL_PROFIT)+HistoryDealGetDouble(deal,DEAL_COMMISSION)+HistoryDealGetDouble(deal,DEAL_SWAP)
             +HistoryDealGetDouble(deal,DEAL_FEE);
   times[n]=(datetime)HistoryDealGetInteger(deal,DEAL_TIME);
  }
// The transaction path: the one deal just added (OnTradeTransaction), an exit of this chart's position.
bool GoatLedgerJoinedExit(const ulong deal)
  {
   if(Ledger_Mode!=Ledger_PositionJoin) return false;
   ulong positions[]; double profits[]; datetime times[];
   GoatLedgerCollectExit(deal,positions,profits,times);
   return(ArraySize(positions)==1 && GoatLedgerPositionMine(positions[0]));
  }
// B49a:end f2-owner
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B44 item 4 (goatai#2350): the AI gate log. One Print per bias decision on a new entry signal: VETO where the
// signal's onset is counted as skipped by the bias (Sequence_Skipped_Bias_*), ALLOW where it starts a sequence.
// Fields come from the wire state the bias block read this evaluation, after the demo-raw rewrite (GetState).
// Print only, live only (no tester, optimization or forward run): nothing here changes a trading decision.
SGOATAIWireV2State g_GoatGateState;
bool               g_GoatGateStateRead=false;
int GoatGateActiveMask(void)
  {
   return (Seq_Buy.Active ? 1 : 0)|(Seq_Sell.Active ? 2 : 0)|(Seq_Buy_Virtual.Active ? 4 : 0)|(Seq_Sell_Virtual.Active ? 8 : 0);
  }
void GoatGateLog(const string gate_decision,const int gate_side)
  {
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return;
   bool gate_read=g_GoatGateStateRead;
   string gate_reason="actionable";
   if(Mode_Bias==Bias_Disabled || Mode_Bias==Bias_Display) gate_reason="filter_off";
   else if(!gate_read)                                     gate_reason=(GOATUsingControlTowerBias() ? "not_read" : "legacy_score");
   else if(!g_GoatGateState.verified)                      gate_reason="unverified";
   else if(!g_GoatGateState.directive_available)           gate_reason="withheld";
   else if(g_GoatGateState.direction!="BULLISH" && g_GoatGateState.direction!="BEARISH") gate_reason="neutral";
   else if(!g_GoatGateState.actionable)                    gate_reason="below_cutoff";
   else if(gate_decision=="VETO")                          gate_reason="bias_rule";
   Print("GOAT AI gate v1: decision="+gate_decision+" side="+(gate_side==OP_BUY ? "BUY" : "SELL")
         +" magic="+IntegerToString(MAGIC1)+" symbol="+Symbol()
         +" direction="+(gate_read && g_GoatGateState.direction!="" ? g_GoatGateState.direction : "NONE")
         +" probability="+(gate_read ? DoubleToString(g_GoatGateState.decision_probability,4) : "NONE")
         +" cutoff="+(gate_read ? DoubleToString(g_GoatGateState.probability_cutoff,4) : "NONE")
         +" authority="+(gate_read ? g_GoatGateState.probability_authority : "NONE")
         +" availability="+(gate_read ? g_GoatGateState.availability : "NONE")
         +" reason="+gate_reason
         +" code="+(gate_read && g_GoatGateState.reason_code!="" ? g_GoatGateState.reason_code : "NONE")
         +" wire_read_at="+(gate_read && g_GoatGateState.read_at!="" ? g_GoatGateState.read_at : "NONE")
         +" mode="+EnumToString(Mode_Bias)+" protocol="+EnumToString(Bias_Protocol));
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
#include "GOATLicenseInitRetry.mqh"
int VerifyLicense(long AccNum,string AccName,string AccServer,bool init=false)
  {
   static datetime LastLicenseCheckTime;
   if(init) ShowPrompt("Validating License..."," ",URL_Web);

   string URL = URL_API+"/api/ea/check";
   //if(Key=="GOAT") URL += "/api/metatrader/check-id/goat";
   //else            URL += "/api/metatrader/check-id";
   // brokerFacts: this terminal's trade mode and server, which GOAT's server compares with an
   // agent-approved demo pairing (GOATEADeviceActivation.mqh). Payload only.
   string json_data = "{\"id\":\""+(string)AccNum+"\",\"brokerFacts\":"+GOATBrokerFactsJson("")+"}"; // Prepare JSON payload
 //if(AccNum<999999) json_data = "{\"id\":\"000"+(string)AccNum+"\"}";
 //int json_len = StringLen(json_data);                              // Prepare the post_data array
   char post_data[],result[];
 //ArrayResize(post_data, json_len + 1);                             // Resize the array to length+1 for null terminator
 //post_data[json_len] = '\0';                                       // Manually add null terminator
 //StringToCharArray(json_data, post_data, 0, json_len);             // Convert string to char array and ensure null termination
   StringToCharArray(json_data, post_data, 0, WHOLE_ARRAY,CP_UTF8);  // Convert string to char array and ensure null termination
   ArrayResize(post_data,ArraySize(post_data)-1);                    // Removing the last character, maybe null added automatically
 //Print("Post data:"+json_data);
   string result_headers;
   int native_error=0;
   int res=GOATLicenseAuthenticatedRequest(AccNum,AccServer,init,URL,post_data,result,result_headers,native_error);
   Print("Response Code: ", res);
   if(res==-1)
   {
    Print("WebRequest failed: ", native_error);
    HidePrompt();
    if(MQLInfoInteger(MQL_VISUAL_MODE)) Print("For security purposes, visual testing mode is limited in features.");
    // 4014 is the WebRequest allow-list; anything else is the network, not a permission.
    if(native_error==4014) ShowPrompt("Allow GOAT to reach goatedge.ai","Tools > Options > Expert Advisors > Allow WebRequest","Add the URL below, click OK, then re-attach GOAT.",URL_API);
    else                   ShowPrompt("Can't reach goatedge.ai","Check this PC is online (MT5 error "+(string)native_error+").","Then re-attach GOAT to this chart.","");
    return res;
   }
   else if(res!=200&&res!=1003) Print("License check HTTP response ",res);
   HidePrompt();
   string response_text = CharArrayToString(result);
   StringTrimLeft(response_text);
   StringTrimRight(response_text);
   //Print("Result Headers: ", result_headers);
   //return LICENSE_VALID;
   // --- New contract: HTTP 200 + "<id> - yes"  OR HTTP 200 + "no"
   if(res == 200)
   {
    if(StringFind(response_text, "yes") >= 0)
    {
     // keep compatibility with checks that look for ID in response
     if(StringFind(response_text, (string)AccNum) >= 0 || Key=="KID")
     {
      Print("License verified.");
      LastLicenseCheckTime=TimeCurrent();
      return LICENSE_VALID;
     }
    }
     if(response_text=="no")
     {
      Print("License not valid for this MT5 account.");
      ShowPrompt("This MT5 account isn't licensed for GOAT","Add account "+(string)AccNum+" in your GOAT portal (EA tab).","Then approve the connection code GOAT shows next.","https://goatedge.ai/user-portal?tab=ea");
      // The legacy-compatible endpoint deliberately transports an entitlement
      // denial as HTTP 200 + "no". Preserve that wire contract while returning
      // the typed authorization result OnInit needs for safe device reactivation.
      return 403;
    }
    // unexpected 200 body
    ShowPrompt("GOAT licence check failed","GOAT sent an unexpected reply.","Try again in a minute; contact support if it repeats.","");
    return res;
   }
   if(res==400) {ShowPrompt("GOAT licence check failed","GOAT could not read this MT5 account number.","Contact GOAT support.",""); return res;}
   // 401/403 hand off to a new connection code in OnInit; say so instead of an alarm.
   if(res==401) {ShowPrompt("GOAT sign-in needs renewing","This chart will show a new connection code."," ",""); return res;}
   if(res==403) {ShowPrompt("This MT5 account isn't licensed for GOAT","Add account "+(string)AccNum+" in your GOAT portal (EA tab).","Then approve the connection code GOAT shows next.",""); return res;}
   if(res==503) {ShowPrompt("GOAT licence service unavailable","GOAT is having a server problem.","Re-attach GOAT in a few minutes.",""); return res;}
   if(res==1001){ShowPrompt("Can't reach goatedge.ai","Check this PC and MT5 are online.","GOAT needs a connection to check its licence.",""); return res;}
                 ShowPrompt("GOAT licence check failed","Unexpected reply from GOAT (HTTP "+(string)res+").","Contact GOAT support if it repeats.","");
   return res;
  }
//+------------------------------------------------------------------+
bool IsVersionExpired()
  {
   if(TimeCurrent() > Expiry) return true;
   else                       return false;
   //if(MQLInfoInteger(MQL_TESTER))                                        {ObjectSetText("006","Acc. TradeMode : Tester",Font_Size,"NULL",clr_Text); return true;}
   if(AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_DEMO)
   {
    //ObjectSetText("006","Acc. TradeMode : Demo",Font_Size,"NULL",clr_Text);
    //ObjectSetText("011","Demo Acc. License",Font_Size,"NULL",clrGreen);
    //ObjectSetText("012","No Expiry",Font_Size,"NULL",clrGreen);
    return true;
   }
   if(AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_REAL)
   {
    //ObjectSetText("006","Acc. TradeMode : Real",Font_Size,"NULL",clr_Text);
    if(Licensed_Account_Number!=0 && AccountInfoInteger(ACCOUNT_LOGIN)!=Licensed_Account_Number)
    {
     Alert("Account Number is not Licensed"); ExpertRemove();
    }
    if(Licensed_Account_Title!="" && AccountInfoString(ACCOUNT_NAME)!=Licensed_Account_Title)
    {
     Alert("Account Name/Title is not Licensed"); ExpertRemove();
    }
    if(TimeCurrent() > Expiry)
    {
     Alert("License expired"); ExpertRemove();
    }
    //ObjectSetText("011","ACC. LICENSED",Font_Size,"NULL",clrGreen);
    //ObjectSetText("012","ACC. Expiry  : "+TimeToString(License_Expiry,TIME_DATE),Font_Size,"NULL",clrGreen);
    return true;
   }
   return false;
  }
//+------------------------------------------------------------------+
void ShowPrompt(string heading,string sub_heading,string sub_heading2,string text="")
  {
   if(FastSpeed_Flag) return;
   if(GoatChartHeadless()) GoatHeadlessPrompt(heading); // B58 headless: status only, the heading goes to the Experts log, once per change
   if(GoatChartHeadless()) return; // B58 headless: no prompt objects and no chart reads on a headless chart
   Sleep(20);
   int chartWidth  = (int)ChartGetInteger(ChartID(), CHART_WIDTH_IN_PIXELS);
   int chartHeight = (int)ChartGetInteger(ChartID(), CHART_HEIGHT_IN_PIXELS);
   int promptWidth=600,promptHeight=136;
   // Calculate top-left corner to center on screen
   int left = (chartWidth  - promptWidth ) / 2;
   int top  = (chartHeight - promptHeight) / 2;
   ObjectCreate    (ChartID(), "Prompt_Rect", OBJ_RECTANGLE_LABEL, 0, 0, 0);        Sleep(10);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_XDISTANCE, left);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_YDISTANCE, top);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_XSIZE,     promptWidth);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_YSIZE,     promptHeight);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_COLOR,        clrGray);       // border color
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_BORDER_COLOR, clrGray);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_BGCOLOR,      clrWhite);      // background
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_STYLE,        STYLE_SOLID);
   ObjectSetInteger(ChartID(), "Prompt_Rect", OBJPROP_WIDTH,        2);             // border thickness
   if(MAGIC1==0) EA_LOGO.Resize(128); //EA_LOGO.Resize(W.Width/6); //EA_LOGO._CreateCanvas(W.MouseX, W.MouseY);
   Sleep(10);
   EA_LOGO._CreateCanvas(left+4,top+4,"Prompt_Logo");  // _CreateCanvas is for resized logo
   Sleep(10);
 //EA_LOGO.BmpArrayFree();
   // Position the heading near the top, to the right of the logo
   int headingLeft = left + 128 + 20;                    // 10px margin + 64px logo + maybe 10 more pixels
   int headingTop  = top + 20;                           // 20px from top edge
   ObjectCreate    (ChartID(), "Prompt_Title", OBJ_LABEL, 0, 0, 0);                 Sleep(10);
   ObjectSetString (ChartID(), "Prompt_Title", OBJPROP_TEXT,      heading);
   ObjectSetInteger(ChartID(), "Prompt_Title", OBJPROP_XDISTANCE, headingLeft);
   ObjectSetInteger(ChartID(), "Prompt_Title", OBJPROP_YDISTANCE, headingTop);
   ObjectSetInteger(ChartID(), "Prompt_Title", OBJPROP_COLOR,     clrBlack);
   ObjectSetInteger(ChartID(), "Prompt_Title", OBJPROP_FONTSIZE,  MathMax(Font_Size+3,10));
   // Sub heading
   ObjectCreate    (ChartID(), "Prompt_Descp", OBJ_LABEL, 0, 0, 0);                 Sleep(10);
   ObjectSetString (ChartID(), "Prompt_Descp", OBJPROP_TEXT,      sub_heading);
   ObjectSetInteger(ChartID(), "Prompt_Descp", OBJPROP_XDISTANCE, headingLeft);
   ObjectSetInteger(ChartID(), "Prompt_Descp", OBJPROP_YDISTANCE, headingTop+35);
   ObjectSetInteger(ChartID(), "Prompt_Descp", OBJPROP_COLOR,     clrBlack);
   ObjectSetInteger(ChartID(), "Prompt_Descp", OBJPROP_FONTSIZE,  MathMax(Font_Size+1,8));
   // Sub heading2
   ObjectCreate    (ChartID(), "Prompt_Descp2", OBJ_LABEL, 0, 0, 0);                Sleep(10);
   ObjectSetString (ChartID(), "Prompt_Descp2", OBJPROP_TEXT,      sub_heading2);
   ObjectSetInteger(ChartID(), "Prompt_Descp2", OBJPROP_XDISTANCE, headingLeft);
   ObjectSetInteger(ChartID(), "Prompt_Descp2", OBJPROP_YDISTANCE, headingTop+55);
   ObjectSetInteger(ChartID(), "Prompt_Descp2", OBJPROP_COLOR,     clrBlack);
   ObjectSetInteger(ChartID(), "Prompt_Descp2", OBJPROP_FONTSIZE, MathMax(Font_Size+1,8));
   if(text != ""){
   int editBoxTop  = top + promptHeight - 30;       // 40 px from bottom edge
   ObjectCreate    (ChartID(), "Prompt_Edit", OBJ_EDIT, 0, 0, 0);                   Sleep(10);
   ObjectSetString (ChartID(), "Prompt_Edit", OBJPROP_TEXT, text);
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_XDISTANCE, headingLeft);
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_YDISTANCE, editBoxTop);
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_XSIZE,     400);
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_YSIZE,     20);
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_COLOR,     clrBlack);  // text color
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_BGCOLOR,   clrWhite);  // background
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_BORDER_COLOR, clrBlack);
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_FONTSIZE,  MathMax(Font_Size+0,7));
   // Read-only so a stray keystroke cannot corrupt a link or URL the user copies.
   ObjectSetInteger(ChartID(), "Prompt_Edit", OBJPROP_READONLY,  true);
   }
   Sleep(20); ChartRedraw(); Sleep(50);
  }
//+------------------------------------------------------------------+
void HidePrompt()
  {
   if(GoatChartHeadless()) return; // B58 headless: it showed no prompt
   ObjectDelete(ChartID(), "Prompt_Rect");   Sleep(10);
   ObjectDelete(ChartID(), "Prompt_Logo");   Sleep(10);
   ObjectDelete(ChartID(), "Prompt_Title");  Sleep(10);
   ObjectDelete(ChartID(), "Prompt_Descp");  Sleep(10);
   ObjectDelete(ChartID(), "Prompt_Descp2"); Sleep(10);
   ObjectDelete(ChartID(), "Prompt_Edit");   Sleep(10);
   ChartRedraw();                            Sleep(10);
  }
// Secure one-file activation is V1.47-only. Older release entrypoints remain immutable.
#include "GOATEADeviceActivation.mqh"
#include "GOATSetupControl.mqh"
#include "GOATPortfolioChildAudit.mqh"
#include "GOATPortfolioSetupControl.mqh"
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DashboardBusSendStatus(const string status)
  {
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return;
   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;
   if(GoatChartHeadless()) return; // B58 headless: no status event to the dashboard chart; heartbeat, P&L, trades and command acks still travel by GlobalVariables
   if(!GlobalVariableCheck("Dashboard_ChartID"))                         return;

   long dashboard_cid=(long)GlobalVariableGet("Dashboard_ChartID");
   if(dashboard_cid<=0) return;

   if(g_GoatManageOnly!=GOAT_MANAGE_NONE && status!="Offline" && status!="Close Failed") {EventChartCustom(dashboard_cid,GOAT_EVENT_CHILD_STATUS,(long)MAGIC1,(double)ChartID(),Symbol()+"|Managing only"); return;} // B49b (F1, Claude-Mac #284 P3): a manage-only row stays "Managing only" through every ack and heartbeat (Offline and Close Failed still show)
   EventChartCustom(dashboard_cid,GOAT_EVENT_CHILD_STATUS,(long)MAGIC1,(double)ChartID(),Symbol()+"|"+status);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DashboardBusRollClosedBuckets(const datetime now_time)
  {
   datetime day_start=GoatBrokerDayStart(now_time);
   datetime week_start=GoatBrokerWeekStart(now_time);

   if(DashboardBusWeekStart==0 || week_start>DashboardBusWeekStart)
      DashboardBusClosedPLWeekly=0.0;
   if(DashboardBusDayStart==0 || day_start>DashboardBusDayStart)
      DashboardBusClosedPLDaily=0.0;

   DashboardBusWeekStart=week_start;
   DashboardBusDayStart=day_start;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DashboardBusRebuildClosedStats(void)
  {
   datetime now=TimeCurrent();
   DashboardBusDayStart=GoatBrokerDayStart(now);
   DashboardBusWeekStart=GoatBrokerWeekStart(now);
   DashboardBusClosedPLDaily=0.0;
   DashboardBusClosedPLWeekly=0.0;
   DashboardBusClosedPLTotal=0.0;
   DashboardBusClosedTradesTotal=0;

   if(!HistorySelect(0,now)) return;
   int total=HistoryDealsTotal();
   ulong joinPositions[]; double joinProfits[]; datetime joinTimes[]; // B49a (F2): exits the magic filter skips

   for(int i=0;i<total;++i)
   {
      ulong ticket=HistoryDealGetTicket(i);
      if(ticket==0)                                              continue;
      if(HistoryDealGetString(ticket,DEAL_SYMBOL)!=_Symbol)      continue;
      if(HistoryDealGetInteger(ticket,DEAL_MAGIC)!=MAGIC1)       {if(Ledger_Mode==Ledger_PositionJoin) GoatLedgerCollectExit(ticket,joinPositions,joinProfits,joinTimes); continue;} // B49a (F2)

      long entry=HistoryDealGetInteger(ticket,DEAL_ENTRY);
      if(entry!=DEAL_ENTRY_OUT && entry!=DEAL_ENTRY_OUT_BY)      continue;

      long type=HistoryDealGetInteger(ticket,DEAL_TYPE);
      if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL)            continue;

      double closed_pl=HistoryDealGetDouble(ticket,DEAL_PROFIT)
                      +HistoryDealGetDouble(ticket,DEAL_COMMISSION)
                      +HistoryDealGetDouble(ticket,DEAL_SWAP);
      if(Ledger_Mode==Ledger_PositionJoin) closed_pl+=HistoryDealGetDouble(ticket,DEAL_FEE); // B49a (F2): fees count too
      datetime close_time=(datetime)HistoryDealGetInteger(ticket,DEAL_TIME);

      DashboardBusClosedPLTotal+=closed_pl;
      DashboardBusClosedTradesTotal++;
      if(close_time>=DashboardBusDayStart)  DashboardBusClosedPLDaily +=closed_pl;
      if(close_time>=DashboardBusWeekStart) DashboardBusClosedPLWeekly+=closed_pl;
   }
   // B49a:begin f2-dashboard
   // B49a (F2): this chart's exits that carry another magic, joined by position (asked after the walk: the owner
   // lookup replaces the history selection).
   for(int j=0;j<ArraySize(joinPositions);j++)
   {
      if(!GoatLedgerPositionMine(joinPositions[j])) continue;
      DashboardBusClosedPLTotal+=joinProfits[j];
      DashboardBusClosedTradesTotal++;
      if(joinTimes[j]>=DashboardBusDayStart)  DashboardBusClosedPLDaily +=joinProfits[j];
      if(joinTimes[j]>=DashboardBusWeekStart) DashboardBusClosedPLWeekly+=joinProfits[j];
   }
   // B49a:end f2-dashboard
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DashboardBusAckCommand(const long command_id,const int ack_status)
  {
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return;
   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;
   if(MAGIC1<=0)                                                         return;
   GoatDashNoteFinalAck(command_id,ack_status); // B55 (GOAT-EA#328): final, so never processed again
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_ID),(double)command_id);
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_STATUS),(double)ack_status);
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_TIME),(double)TimeCurrent());
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_PAUSED),(DashboardPortfolioPaused ? 1.0 : 0.0));
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_TRADE_MASK),(double)DashboardTradePermissionMask());
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_EXPOSURE_MODE),(double)DashboardNormalizeExposurePolicyMode(DashboardExposurePolicyMode));
   GlobalVariablesFlush();
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int DashboardBusCloseOwnPositions(int &close_errors)
  {
   close_errors=0;
   int closed_positions=0;
   CTrade m_trade;
   if(Ledger_Mode==Ledger_PositionJoin) m_trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1

   for(int i=PositionsTotal()-1;i>=0;i--)
   {
    if(!m_position.SelectByIndex(i))                                  continue;
     if(m_position.Symbol()!=_Symbol)                                  continue;
     if(m_position.Magic()!=MAGIC1 && MAGIC1!=0)                       continue;

     if(!m_trade.PositionClose(m_position.Ticket()))
        {close_errors++; GoatCloseFailureLog(m_position.Ticket(),m_trade.ResultRetcode(),m_trade.ResultRetcodeDescription());} // B49b (F3 DASH-04): logged, throttled
     else
        closed_positions++;
   }

   Pause_Flag=true;
   return closed_positions;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int DashboardBusCloseScopePositions(const int scope,int &close_errors)
  {
   close_errors=0;
   int closed_positions=0;
   int clean_scope=GoatNormalizeCloseScope(scope);
   if(!DashboardSymbolMatchesCloseScope(Symbol(),clean_scope))
      return 0;

   CTrade m_trade;
   if(Ledger_Mode==Ledger_PositionJoin) m_trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
   CPositionInfo position;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!position.SelectByIndex(i))                         continue;
      if(position.Symbol()!=_Symbol)                          continue;
      if(position.Magic()!=MAGIC1 && MAGIC1!=0)               continue;

      if(!m_trade.PositionClose(position.Ticket()))
         {close_errors++; GoatCloseFailureLog(position.Ticket(),m_trade.ResultRetcode(),m_trade.ResultRetcodeDescription());} // B49b (F3 DASH-04): logged, throttled
      else
         closed_positions++;
   }

   if(clean_scope==GOAT_CLOSE_SCOPE_ALL || closed_positions>0)
      Pause_Flag=true;
   return closed_positions;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DashboardBusAckCloseCommand(const long command_id,const int ack_status,const int closed_positions,const int close_errors,const int remaining)
  {
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return;
   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;
   if(MAGIC1<=0)                                                         return;
   if(GoatDashCloseAckUnchanged(command_id,ack_status,closed_positions,close_errors,remaining)) return; // B55 (GOAT-EA#328): a retry with nothing new neither rewrites nor flushes
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_CLOSED),(double)closed_positions);
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_ERRORS),(double)close_errors);
   GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_REMAINING),(double)remaining);
   DashboardBusAckCommand(command_id,ack_status);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49b:begin dash-close-retry
// F3 DASH-04 (audit 06 Other issue 1): a dashboard close command used to be marked applied before the close ran, so the
// one-second re-poll of its command GVs acknowledged APPLIED again after a failed close and nothing retried it. It is now
// marked applied only once the close leaves nothing open, so the re-poll retries a failed close until the command
// expires, at most every 5 s: 7 tries at 0, 5, ..., 30 s (it expires strictly after 30 s), not 31. Live only: the dashboard bus never runs in the tester.
long     g_goat_dash_close_try_id=0;
datetime g_goat_dash_close_try_at=0;
bool GoatDashCloseRetryWait(const long command_id)
  {
   if(command_id==g_goat_dash_close_try_id && TimeCurrent()-g_goat_dash_close_try_at<5) return true;
   g_goat_dash_close_try_id=command_id;
   g_goat_dash_close_try_at=TimeCurrent();
   return false;
  }
// B49b:end dash-close-retry
void DashboardBusApplyCommand(const long command_id,const int command_type,const int command_value,const datetime expires_at)
  {
   if(command_id<=0) return;
   if(command_id==DashboardPortfolioCommandIdApplied)
   {
      DashboardBusAckCommand(command_id,GOAT_DASH_ACK_APPLIED);
      return;
   }

   if(expires_at>0 && TimeCurrent()>expires_at)
   {
      DashboardBusAckCommand(command_id,GOAT_DASH_ACK_EXPIRED);
      return;
   }

   if(command_type==GOAT_DASH_CMD_PORTFOLIO_PAUSE)
   {
      DashboardPortfolioPaused=(command_value!=0);
      DashboardPortfolioCommandIdApplied=command_id;
      GlobalVariableSet(GoatPortfolioGVName("DashboardPolicyPaused"),(DashboardPortfolioPaused ? 1.0 : 0.0));
      GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_PAUSED),(DashboardPortfolioPaused ? 1.0 : 0.0));
      DashboardBusAckCommand(command_id,GOAT_DASH_ACK_APPLIED);
      DashboardBusSendStatus(DashboardPortfolioPaused ? "Paused" : "Active");
      return;
   }

   if(command_type==GOAT_DASH_CMD_PORTFOLIO_CLOSE)
   {
      if(GoatDashCloseRetryWait(command_id)) return; // B49b (F3 DASH-04): a failed close is retried, at most every 5 s
      DashboardPortfolioPaused=true;
      // B49b (F3 DASH-04): applied only once the close left nothing open (below), so a failed close is retried
      GlobalVariableSet(GoatPortfolioGVName("DashboardPolicyPaused"),1.0);
      GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_PAUSED),1.0);

      int close_errors=0;
      int closed_positions=DashboardBusCloseOwnPositions(close_errors);
      int remaining=FindNumberOfPositions(OP_BUYSELL,MAGIC1);
      int ack_status=(close_errors==0 && remaining==0 ? GOAT_DASH_ACK_APPLIED : GOAT_DASH_ACK_FAILED);
      if(ack_status==GOAT_DASH_ACK_APPLIED) DashboardPortfolioCommandIdApplied=command_id; // B49b (F3 DASH-04): flat, so done
      DashboardBusAckCloseCommand(command_id,ack_status,closed_positions,close_errors,remaining);
      DashboardBusSendStatus(remaining==0 ? "Paused" : "Close Failed");
      return;
   }

   if(command_type==GOAT_DASH_CMD_CLOSE_SCOPE)
   {
      if(GoatDashCloseRetryWait(command_id)) return; // B49b (F3 DASH-04): a failed close is retried, at most every 5 s
      int close_scope=GoatCloseCommandScope(command_value);
      int trade_mask=GoatCloseCommandTradeMask(command_value);
      DashboardTradeAllowBuy=((trade_mask&GOAT_DASH_TRADE_ALLOW_BUY)!=0);
      DashboardTradeAllowSell=((trade_mask&GOAT_DASH_TRADE_ALLOW_SELL)!=0);
      if(close_scope==GOAT_CLOSE_SCOPE_ALL)
      {
         DashboardPortfolioPaused=true;
         GlobalVariableSet(GoatPortfolioGVName("DashboardPolicyPaused"),1.0);
         GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_PAUSED),1.0);
      }

      // B49b (F3 DASH-04): applied only once the close left nothing open in the scope (below), so a failed close is retried
      GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_TRADE_MASK),(double)DashboardTradePermissionMask());

      int close_errors=0;
      int closed_positions=DashboardBusCloseScopePositions(close_scope,close_errors);
      int remaining=DashboardBusCountCloseScopePositions(close_scope);
      int ack_status=(close_errors==0 && remaining==0 ? GOAT_DASH_ACK_APPLIED : GOAT_DASH_ACK_FAILED);
      if(ack_status==GOAT_DASH_ACK_APPLIED) DashboardPortfolioCommandIdApplied=command_id; // B49b (F3 DASH-04): flat in scope, so done
      DashboardBusAckCloseCommand(command_id,ack_status,closed_positions,close_errors,remaining);

      string policy_status="Active";
      if(DashboardPortfolioPaused) policy_status="Paused";
      else if(!DashboardTradeAllowBuy && !DashboardTradeAllowSell) policy_status="Cur Paused";
      else if(DashboardTradeAllowBuy && !DashboardTradeAllowSell)  policy_status="Buy Only";
      else if(!DashboardTradeAllowBuy && DashboardTradeAllowSell)  policy_status="Sell Only";
      DashboardBusSendStatus(remaining==0 ? policy_status : "Close Failed");
      return;
   }

   if(command_type==GOAT_DASH_CMD_TRADE_PERMISSIONS)
   {
      int trade_mask=command_value&(GOAT_DASH_TRADE_ALLOW_BUY|GOAT_DASH_TRADE_ALLOW_SELL);
      DashboardTradeAllowBuy=((trade_mask&GOAT_DASH_TRADE_ALLOW_BUY)!=0);
      DashboardTradeAllowSell=((trade_mask&GOAT_DASH_TRADE_ALLOW_SELL)!=0);
      DashboardPortfolioCommandIdApplied=command_id;
      GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_TRADE_MASK),(double)DashboardTradePermissionMask());
      DashboardBusAckCommand(command_id,GOAT_DASH_ACK_APPLIED);
      string policy_status="Active";
      if(DashboardPortfolioPaused) policy_status="Paused";
      else if(!DashboardTradeAllowBuy && !DashboardTradeAllowSell) policy_status="Cur Paused";
      else if(DashboardTradeAllowBuy && !DashboardTradeAllowSell)  policy_status="Buy Only";
      else if(!DashboardTradeAllowBuy && DashboardTradeAllowSell)  policy_status="Sell Only";
      DashboardBusSendStatus(policy_status);
      return;
   }

   if(command_type==GOAT_DASH_CMD_EXPOSURE_POLICY)
   {
      DashboardExposurePolicyMode=DashboardNormalizeExposurePolicyMode(command_value);
      DashboardPortfolioCommandIdApplied=command_id;
      GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_EXPOSURE_MODE),(double)DashboardExposurePolicyMode);
      DashboardBusAckCommand(command_id,GOAT_DASH_ACK_APPLIED);
      DashboardBusSendStatus(DashboardPortfolioPaused ? "Paused" : "Active");
      return;
   }

   DashboardBusAckCommand(command_id,GOAT_DASH_ACK_REJECTED);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DashboardBusProcessCommands(void)
  {
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return;
   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;
   if(MAGIC1<=0)                                                         return;

   string cmd_id_key=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CMD_ID);
   if(!GlobalVariableCheck(cmd_id_key)) return;

   long command_id=(long)GlobalVariableGet(cmd_id_key);
   if(command_id<=0) return;
   if(GoatDashFinalAcked(command_id)) return; // B55 (GOAT-EA#328): finally acknowledged (applied, expired or rejected): nothing more, no second flush
   int command_type=(int)GlobalVariableGet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CMD_TYPE));
   int command_value=(int)GlobalVariableGet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CMD_VALUE));
   datetime expires_at=(datetime)GlobalVariableGet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CMD_EXPIRES));
   if((long)GlobalVariableGet(cmd_id_key)==command_id) DashboardBusApplyCommand(command_id,command_type,command_value,expires_at); // B55 (Codex on GOAT-EA#330): the id is read again after the fields; the dashboard clears it first and writes it last, so a changed id means the fields may be another command's: read again next time
  }
// B49b:begin f8-export
// F8 export integrity (goatai#2587 6433828681; Claude-Mac 6411161557, 6433854745 ruling 3, 6443122557): OPT-01 (the
// trim, Tester.mqh), OPT-04 (mismatched forward rows, XmlProcessor.mqh), R16 (window P/L), R17 (the equity CSV's final
// row) and R21 (the bounded tester wait). They change what an export says, never a trade, and are on in every build from
// B49b with no input. Each export says so on one more stamp line, after the B44 one: format:2 is a new evidence
// segment, readers key on it (a SET without the line is format 1), and format 1 and format 2 exports never pool.
// rank: names the trim's ranking key (the export settings' ExportRank). Like every "; EXPORT" line it holds no "=", so
// every controller writer, old or new, drops it from a deployed chart.
#define GOAT_EXPORT_FORMAT        2
#define GOAT_TESTER_READY_WAIT_MS 600000
int    g_GoatExportRank=GOAT_EXPORT_RANK_ARFxSR;   // set from EA_Desc's rank=pf on an export run
int    g_GoatExporterRank=GOAT_EXPORT_RANK_ARFxSR; // the exporter's ExportRank (StartExporter), for the stamp read-back
bool   g_GoatFwdClosed=false;                      // R16: the FWD window's end equity is its next day's open
long   g_GoatCsvLastMinute=-1;                     // R17: the minute of the equity CSV's last row
string g_GoatCsvLastValues="";                    // R17: its balance and equity columns, as written
string GoatExportFormatLine(void)
  {
   return "; EXPORT format:"+IntegerToString(GOAT_EXPORT_FORMAT)+" rank:"+(g_GoatExportRank==GOAT_EXPORT_RANK_PF ? "pf" : "arf_sr");
  }
// The exporter's read-back: the export's text holds exactly one format line, and it is this build's format with rank.
bool GoatExportStampSays(const string text,const string rank)
  {
   string stamp_lines[];
   int count=StringSplit(text,'\n',stamp_lines),found=0;
   bool match=false;
   for(int i=0;i<count;i++)
     {
      string line=stamp_lines[i]; StringTrimLeft(line); StringTrimRight(line);
      if(StringFind(line,"; EXPORT format")!=0) continue;
      found++;
      match=(line=="; EXPORT format:"+IntegerToString(GOAT_EXPORT_FORMAT)+" rank:"+rank);
     }
   return (found==1 && match);
  }
// R16: a FWD day by calendar day, dt_FWD_start's to dt_FWD_end's inclusive (both are dates). B49a compared the time
// with dt_FWD_end's midnight, so the printed end date's own day fell outside FWD.
bool GoatFwdDay(const datetime when)
  {
   if(dt_FWD_start==0 || dt_FWD_end==0) return false;
   long day=(long)when/86400;
   return (day>=(long)dt_FWD_start/86400 && day<=(long)dt_FWD_end/86400);
  }
// R16: B49a's BOOS, SAMPLE and FWD P/L ran from the equity at the first day's open to the equity at the LAST day's
// open, leaving the last day of each window out of every window. A window now closes at the next window's open (the
// day block), and one still open when the test ends closes here, at the final equity, as FOOS always did.
void GoatCloseOpenWindows(void)
  {
   double final_equity=AccountInfoDouble(ACCOUNT_EQUITY);
   if(days_BOOS>0 && days_IS==0 && days_FOOS==0) eq_BOOS_end=final_equity;
   if(days_IS>0 && days_FOOS==0)                  eq_IS_end=final_equity;
   if(days_FWD>0 && !g_GoatFwdClosed)             {eq_FWD_end=final_equity; g_GoatFwdClosed=true;}
  }
// R17: the equity CSV writes a row only on a minute whose equity or price moved enough, so its curve could stop before
// the evidence end. One final row at the test's end (balance, equity), unless the last row already says exactly that
// for that minute (Claude-Mac 6470355579: a shared minute whose equity changed still gets the final row).
void GoatEquityCsvFinalRow(void)
  {
   if(FileCSV_handle==INVALID_HANDLE) return;
   string csv_balance=DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2),csv_equity=DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY),2);
   if((long)TimeCurrent()/60==g_GoatCsvLastMinute && csv_balance+"\t"+csv_equity==g_GoatCsvLastValues) return;
   FileWrite(FileCSV_handle,TimeToString(TimeCurrent(),TIME_DATE|TIME_MINUTES),csv_balance,csv_equity,0.0);
   g_GoatCsvLastMinute=(long)TimeCurrent()/60; g_GoatCsvLastValues=csv_balance+"\t"+csv_equity;
  }
// B49b:end f8-export
//----------------------------------------------------------------------------------------------------------------------------------------------------
sinput bool Studio_ReadOnlyMonitor=false; // Optimization Studio: read-only batch monitor
sinput string Studio_MonitorRunPath=""; // Read-only run folder; blank follows active batch
// B44 item 5 (goatai#2350): appended last, append-only for SET compatibility. WriteSet never writes it.
input bool BlindExport=false; // Exporter: rank exports on fit+FWD only (BOOS/FOOS stay for the gates)
// With BlindExport on, the exporter adds blind=1 to each export run's EA_Desc @{...}. That tester run then measures
// the fit+FWD window (the SET header's SAMPLE window, dt_BOOS_end to dt_FOOS_start) on every tick and writes it on
// a "; RANKED" header line; the exporter's profit floor, SR, ARF and SetsToExport trim read that line. Definitions
// follow the controller's selectionWindow (studio_window_metrics.py equity_metrics): PL = closing - opening equity,
// the opening being the last equity before the window (else its first); ARF = the OnTester ARF (top-5 drawdown
// episodes, monthly) on the window over its Mon-Fri days; SR = returns of each Mon-Fri day's close (carried forward,
// the first against the opening), mean / sample standard deviation x sqrt(252), which is NOT MT5's STAT_SHARPE_RATIO.
// B45 (GOAT-EA#227 review item 2): the window is measured on the equity less the BOOS P/L, so every return and the
// ARF denominator start from the equity the test started with, not from one that holds BOOS results. PL and the
// drawdowns are differences, so the shift leaves them unchanged. Measurement only: no trading decision reads it.
// B58:begin headless
// B58 (Claude-Mac goatai#2943 7470056613; GOAT-EA#394): the headless live switch, appended last for SET compatibility;
// its default (false) is B57. On a trading chart it turns off everything the chart itself draws or asks: the panel (the
// chart runs as panel_unavailable, B44 item 9), the news list, the sequence and news lines, the entry arrows, the prompts
// (only each new heading goes to the Experts log) and the status events sent to the dashboard chart. Trading is unchanged.
// The dashboard and Optimization Studio charts ignore it. WriteSet never writes it; the runners pin it to its default
// unless a test asks for it; the live install sets it on each chart. Both inputs are fixed for the life of the chart.
sinput bool Chart_Headless=false; // Headless live chart: no panel, lines, prompts or dashboard status (trading unchanged)
bool GoatChartHeadless(void)
  {
   return Chart_Headless && Mode_Operation!=Operation_Dash && Mode_Operation!=Operation_Batch;
  }
string g_GoatHeadlessPromptLast=""; // status only (Claude-Mac goatai#2943 7473989594): never a code, link or account in a log
void GoatHeadlessPrompt(const string heading)
  {
   string status=(StringFind(heading,"Connection code")>=0 ? "activation required: see the panel or the activation flow" : heading);
   if(status==g_GoatHeadlessPromptLast) return;
   g_GoatHeadlessPromptLast=status;
   Print("GOAT prompt (headless): "+status);
  }
bool GoatHLineCreate(const long chart_ID,const string name,const int sub_window,double price,const color clr,
                     const ENUM_LINE_STYLE style,const int width,const bool back,const bool selection,const bool hidden,
                     const long z_order)
  {
   if(GoatChartHeadless()) return false;
   return HLineCreate(chart_ID,name,sub_window,price,clr,style,width,back,selection,hidden,z_order);
  }
bool GoatVLineCreate(const long chart_ID,const string name,const int sub_window,datetime time,const color clr,
                     const ENUM_LINE_STYLE style,const int width,const bool back,const bool selection,const bool hidden,
                     const long z_order)
  {
   if(GoatChartHeadless()) return false;
   return VLineCreate(chart_ID,name,sub_window,time,clr,style,width,back,selection,hidden,z_order);
  }
// B58:end headless
bool   g_GoatBlindExport=false;
bool   g_GoatRankOpened=false,g_GoatRankFinished=false,g_GoatRankHavePre=false,g_GoatRankHaveBase=false;
double g_GoatRankOpen=0.0,g_GoatRankClose=0.0,g_GoatRankPeak=0.0,g_GoatRankEpisode=0.0,g_GoatRankMark=0.0,g_GoatRankMaxDD=0.0;
double g_GoatRankBase=0.0,g_GoatRankPre=0.0,g_GoatRankShift=0.0,g_GoatRankSizePeak=0.0,g_GoatRankSizeDD=0.0;
double g_GoatRankTop[5]={0,0,0,0,0};
double g_GoatRankMean=0.0,g_GoatRankM2=0.0,g_GoatRankSR=0.0,g_GoatRankARF=0.0;
int    g_GoatRankReturns=0,g_GoatRankDays=0;
long   g_GoatRankDay=-1;
void GoatRankEpisodeEnd(const double rank_episode)
  {
   if(rank_episode<=0.0) return;
   for(int rank_i=0;rank_i<5;rank_i++)
      if(rank_episode>g_GoatRankTop[rank_i])
        {
         for(int rank_j=4;rank_j>rank_i;rank_j--) g_GoatRankTop[rank_j]=g_GoatRankTop[rank_j-1];
         g_GoatRankTop[rank_i]=rank_episode;
         return;
        }
  }
// Closes every day from g_GoatRankDay up to (not including) rank_until with the carried close. A Mon-Fri day
// (1970-01-01, day 0, was a Thursday) adds its return against the previous close (Welford's mean and M2).
void GoatRankCloseDays(const long rank_until)
  {
   for(;g_GoatRankDay<rank_until;g_GoatRankDay++)
     {
      if((g_GoatRankDay+3)%7>=5) continue;
      g_GoatRankDays++;
      if(g_GoatRankMark>0.0)
        {
         double rank_r=(g_GoatRankClose-g_GoatRankMark)/g_GoatRankMark,rank_delta=rank_r-g_GoatRankMean;
         g_GoatRankReturns++; g_GoatRankMean+=rank_delta/g_GoatRankReturns; g_GoatRankM2+=rank_delta*(rank_r-g_GoatRankMean);
        }
      g_GoatRankMark=g_GoatRankClose;
     }
  }
// Every tick before FOOS (FOOS is never read). The test's first equity is the base; BOOS ticks only keep the last
// equity before the window and the sizing drawdown (item 3: the deepest fall below the running peak over all
// non-FOOS ticks, which the blind file name's DD carries for AdjustLots).
void GoatRankTick(void)
  {
   if(!g_GoatBlindExport) return;
   datetime rank_now=TimeCurrent();
   if(dt_Fwrd_OOS!=0 && rank_now>=dt_Fwrd_OOS) return;
   double rank_raw=AccountInfoDouble(ACCOUNT_EQUITY);
   if(!g_GoatRankHaveBase) {g_GoatRankHaveBase=true; g_GoatRankBase=g_GoatRankSizePeak=rank_raw;}
   if(rank_raw>g_GoatRankSizePeak) g_GoatRankSizePeak=rank_raw;
   g_GoatRankSizeDD=MathMax(g_GoatRankSizeDD,g_GoatRankSizePeak-rank_raw);
   if(dt_Back_OOS!=0 && rank_now<dt_Back_OOS) {g_GoatRankPre=rank_raw; g_GoatRankHavePre=true; return;}
   long rank_day=(long)rank_now/86400;
   if(!g_GoatRankOpened)
     {
      g_GoatRankOpened=true;
      g_GoatRankShift=(g_GoatRankHavePre ? g_GoatRankPre : rank_raw)-g_GoatRankBase; // the BOOS P/L (0 without BOOS)
      g_GoatRankOpen=g_GoatRankPeak=g_GoatRankMark=g_GoatRankClose=g_GoatRankBase;
      g_GoatRankDay=(dt_Back_OOS!=0 ? (long)dt_Back_OOS/86400 : rank_day);
     }
   double rank_equity=rank_raw-g_GoatRankShift;
   if(rank_day>g_GoatRankDay) GoatRankCloseDays(rank_day);
   if(rank_equity>g_GoatRankPeak) {GoatRankEpisodeEnd(g_GoatRankEpisode); g_GoatRankPeak=rank_equity; g_GoatRankEpisode=0.0;}
   g_GoatRankEpisode=MathMax(g_GoatRankEpisode,g_GoatRankPeak-rank_equity);
   g_GoatRankMaxDD=MathMax(g_GoatRankMaxDD,g_GoatRankEpisode);
   g_GoatRankClose=rank_equity;
  }
// Closes the window once (the last episode and every day through the day before FOOS) and computes SR and ARF.
void GoatRankFinish(void)
  {
   if(g_GoatRankFinished || !g_GoatRankOpened || g_GoatRankOpen<=0.0) return;
   g_GoatRankFinished=true;
   GoatRankEpisodeEnd(g_GoatRankEpisode); g_GoatRankEpisode=0.0;
   GoatRankCloseDays((dt_Fwrd_OOS!=0 ? (long)(dt_Fwrd_OOS-1)/86400 : g_GoatRankDay)+1);
   double dds[5]; for(int i=0;i<5;i++) dds[i]=g_GoatRankTop[i];
   double mean_dd;   // OnTester's MeanDD, on the window
   if     (dds[0]==0)                                           mean_dd =  999999;
   else if(dds[1]==0 || dds[1]<0.1*dds[0] || dds[1]<0.5*dds[0]) mean_dd =  dds[0];
   else if(dds[2]==0 || dds[2]<0.1*dds[0] || dds[2]<0.5*dds[1]) mean_dd = (dds[0]*6+dds[1]*5)/11;
   else if(dds[3]==0 || dds[3]<0.1*dds[0] || dds[3]<0.5*dds[2]) mean_dd = (dds[0]*7+dds[1]*6+dds[2]*5)/18;
   else if(dds[4]==0 || dds[4]<0.1*dds[0] || dds[4]<0.5*dds[3]) mean_dd = (dds[0]*8+dds[1]*7+dds[2]*6+dds[3]*5)/26;
   else                                                         mean_dd = (dds[0]*9+dds[1]*8+dds[2]*7+dds[3]*6+dds[4]*5)/35;
   double rank_return=(g_GoatRankClose-g_GoatRankOpen)/g_GoatRankOpen;
   if(rank_return<0)  mean_dd=dds[0];
   if(mean_dd==0)     mean_dd=g_GoatRankOpen/2;
   g_GoatRankARF=(rank_return/(mean_dd/g_GoatRankOpen))/(MathMax(1,g_GoatRankDays)/21.7);
   g_GoatRankSR=0.0;
   if(g_GoatRankReturns>=2)
     {
      double rank_var=g_GoatRankM2/(g_GoatRankReturns-1);
      if(rank_var>0) g_GoatRankSR=g_GoatRankMean/MathSqrt(rank_var)*MathSqrt(252.0);
     }
  }
// The "; RANKED" header line, once at the end of a blind export run. B44 (goatai#2350 6128225191): the stamp and RANKED
// lines hold no "=" at all (key:value), so a controller writer that copies ";" lines holding "=" into a deployed chart
// (c708cae4 and before) never copies them.
string GoatRankLine(void)
  {
   string rank_from=(dt_Back_OOS!=0 ? TimeToString(dt_Back_OOS,TIME_DATE) : "start");
   string rank_to=(dt_Fwrd_OOS!=0 ? TimeToString(dt_Fwrd_OOS,TIME_DATE) : "end");
   if(!g_GoatRankOpened || g_GoatRankOpen<=0.0) return "; RANKED fit+fwd "+rank_from+"-"+rank_to+" Days:0 Trades:0 PL:0.00 SR:0.000 ARF:0.000";
   GoatRankFinish();
   return "; RANKED fit+fwd "+rank_from+"-"+rank_to+" Days:"+IntegerToString(g_GoatRankDays)+" Trades:"+IntegerToString(trd_IS)
          +" PL:"+DoubleToString(g_GoatRankClose-g_GoatRankOpen,2)+" SR:"+DoubleToString(g_GoatRankSR,3)+" ARF:"+DoubleToString(g_GoatRankARF,3);
  }
// B44 condition 1 (goatai#2350 6127809765): a blind export is blind. Its file-name metrics are the window's, so its
// name, the AdjustLots scaling (on the file name's DD) and its SET never depend on a FOOS bar. PF: winning over losing
// deal results (profit + swap + commission + fee) of the deals inside the window; 0 with no losing deal.
// B45 (GOAT-EA#227 review item 3): the name's DD is the sizing drawdown over every non-FOOS tick (BOOS + fit + FWD),
// never the window's alone, which can only be smaller and so made AdjustLots' lots larger. It is the one blind value
// that reads BOOS; nothing ranks on it (SortAndTrimExports ranks ARF x SR, the floor reads PL).
double GoatRankPF(void)
  {
   datetime rank_to=(dt_Fwrd_OOS!=0 ? dt_Fwrd_OOS-1 : TimeCurrent());
   if(!HistorySelect(dt_Back_OOS,rank_to)) return 0.0;
   double rank_won=0.0,rank_lost=0.0;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong rank_deal=HistoryDealGetTicket(i);
      if(rank_deal==0) continue;
      long rank_type=HistoryDealGetInteger(rank_deal,DEAL_TYPE);
      datetime rank_time=(datetime)HistoryDealGetInteger(rank_deal,DEAL_TIME);
      if((rank_type!=DEAL_TYPE_BUY && rank_type!=DEAL_TYPE_SELL) || rank_time<dt_Back_OOS || rank_time>rank_to) continue;
      double rank_result=HistoryDealGetDouble(rank_deal,DEAL_PROFIT)+HistoryDealGetDouble(rank_deal,DEAL_SWAP)
                         +HistoryDealGetDouble(rank_deal,DEAL_COMMISSION)+HistoryDealGetDouble(rank_deal,DEAL_FEE);
      if(rank_result>0) rank_won+=rank_result; else rank_lost-=rank_result;
     }
   return (rank_lost>0.0 ? rank_won/rank_lost : 0.0);
  }
// The blind export's file-name metrics, in the format of the full-span ones.
string GoatRankMetrix(void)
  {
   GoatRankFinish();
   return "_Trds="+IntegerToString(trd_IS)+"_Prf="+DoubleToString(g_GoatRankClose-g_GoatRankOpen,0)+"_DD="+DoubleToString(g_GoatRankSizeDD,0)
          +"_PF="+DoubleToString(GoatRankPF(),2)+"_SR="+DoubleToString(g_GoatRankSR,2)+"_ARF="+DoubleToString(g_GoatRankARF,3);
  }
// The blind export's SET header: of OnTester's description only the program line, the separators and the SAMPLE and
// FWD window lines (no full-span metric, BOOS, FOOS, news or bias line), then the stamp and the RANKED line.
// B45 (GOAT-EA#227 review item 2): the BOOS line (its PL and Trades are held out) is no longer kept.
string GoatBlindDesc(const string rank_desc)
  {
   string rank_lines[],rank_kept="";
   int rank_count=StringSplit(rank_desc,'\n',rank_lines);
   string rank_program="; "+MQLInfoString(MQL_PROGRAM_NAME)+" ";
   for(int i=0;i<rank_count;i++)
     {
      string rank_line=rank_lines[i];
      if(StringFind(rank_line,"; ---")==0 || StringFind(rank_line,rank_program)==0
         || StringFind(rank_line,"; SAMPLE:")==0 || StringFind(rank_line,"; FWD:")==0)
         rank_kept+=(rank_kept=="" ? "" : "\n")+rank_line;
     }
   return rank_kept+"\n; EXPORT blind:1 ranked:fit+fwd sr:daily_ann\n"+GoatRankLine();
  }
// Exporter side: PL, SR and ARF from an export's one "; RANKED fit+fwd" line, which must follow its
// "; EXPORT blind:1 ranked:fit+fwd sr:daily_ann" stamp. Anything else (missing, repeated, unparsable) is false.
bool GoatReadRankedLine(const string rank_text,double &rank_pl,double &rank_sr,double &rank_arf)
  {
   rank_pl=rank_sr=rank_arf=0.0;
   string rank_lines[];
   int rank_count=StringSplit(rank_text,'\n',rank_lines),rank_found=0;
   bool rank_stamped=false;
   for(int i=0;i<rank_count;i++)
     {
      string rank_line=rank_lines[i]; StringTrimLeft(rank_line); StringTrimRight(rank_line);
      if(rank_line=="; EXPORT blind:1 ranked:fit+fwd sr:daily_ann") {rank_stamped=true; continue;}
      if(StringFind(rank_line,"; RANKED fit+fwd ")!=0) continue;
      if(!rank_stamped || ++rank_found>1) return false;
      string rank_tokens[];
      int rank_n=StringSplit(rank_line,' ',rank_tokens),rank_seen=0;
      for(int t=0;t<rank_n;t++)
        {
         string rank_token=rank_tokens[t];
         int rank_eq=StringFind(rank_token,":");
         if(rank_eq<1) continue;
         string rank_key=StringSubstr(rank_token,0,rank_eq),rank_value=StringSubstr(rank_token,rank_eq+1);
         if(rank_value=="" || !MathIsValidNumber(StringToDouble(rank_value))) continue;
         if(rank_key=="PL")  {rank_pl=StringToDouble(rank_value);  rank_seen|=1;}
         if(rank_key=="SR")  {rank_sr=StringToDouble(rank_value);  rank_seen|=2;}
         if(rank_key=="ARF") {rank_arf=StringToDouble(rank_value); rank_seen|=4;}
        }
      if(rank_seen!=7) return false;
     }
   return rank_found==1;
  }
// B44 item 9 (goatai#2350): a failed panel no longer removes the chart. Before B44 "Panel GUI creation Failed" returned
// INIT_FAILED, so a deployed child removed itself (and its Alert blocked a graceful close). Now the panel is tried three
// times (250 ms, then 500 ms between tries); after that the chart stays alive without it, logs panel_unavailable, and
// every panel write is skipped (SetEdit, the news list, the panel's chart events). No trading decision reads the panel.
// GOAT_PANEL_FAIL_INJECT (never defined in a release build) forces the failure for the native harness check.
bool g_GoatPanelUnavailable=false;
bool GoatPanelCreate(const string panel_name,const int panel_x1,const int panel_y1,const int panel_x2,const int panel_y2)
  {
   if(GoatChartHeadless()) return false; // B58 headless: no panel; the chart runs as panel_unavailable (B44 item 9), without the retries, prints or phase
   for(int panel_try=1;panel_try<=3;panel_try++)
     {
      ResetLastError();
#ifdef GOAT_PANEL_FAIL_INJECT
      bool panel_made=false;
#else
      bool panel_made=PanelDialog.Create(ChartID(),panel_name,0,panel_x1,panel_y1,panel_x2,panel_y2);
#endif
      if(panel_made) return true;
      int panel_error=GetLastError();
      Print("GOAT panel creation failed, attempt ",panel_try,"/3, error ",panel_error);
      GoatDeploymentPhase("panel_retry",ChartID(),IntegerToString(panel_try),panel_error);
      PanelDialog.Destroy(REASON_INITFAILED); // removes a partial panel; not REASON_PROGRAM, so the EA stays
      if(panel_try<3) Sleep(250*panel_try);
     }
   Print("GOAT panel_unavailable: this chart keeps trading without its panel");
   GoatDeploymentPhase("panel_unavailable",ChartID());
   return false;
  }
// B49b:begin f1-full-state
//---------------------- B49b (F1 full): the state file, one per login + magic + symbol in common files
// (GOAT\State\<login>\<magic>_<symbol>.txt, the CID claim's per-login layout), written atomically by GoatStateWrite (a
// unique .pending, an exact byte count, FileMove). It carries what the F1-lite GlobalVariable record cannot: each
// sequence's retrace, rescue, trailing and deferred-close state (SEQUENCE::StateText; restored only onto the basket its
// restart record matched) and the chart's day state (the stop-out, the daily baselines, the restart cooldown and the
// bias stop-out edges; restored by the first tick's new-day block only when the file is from that server day). A file
// that is missing, unreadable, another version's or another login, magic or symbol's is ignored and said, and the
// chart behaves as B49a. Nothing is written before the first tick has stamped the day, so a fresh init never
// overwrites the file it is about to restore. A failed write freezes adds until a write succeeds. Live trading charts
// only (GoatManageOnlyLive).
#define GOAT_STATE_VERSION 1
string g_GoatStateLast="";                 // the text last written
uint   g_GoatStateWrittenMs=0;
long   g_GoatStateDay=0;                   // the server day (days since 1970) of the day state; 0 before the first tick
bool   g_GoatDayRestorePending=false;
string g_GoatDayKeys[],g_GoatDayValues[];  // the file's lines, kept for the first tick's new-day block
bool   g_GoatStateRestored=false;          // B52 (review P2): OnInit's GoatStateRestore has run, so an adoption after it restores its own section
string GoatStatePath()
  {
   return "GOAT\\State\\"+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"\\"+IntegerToString(MAGIC1)+"_"+_Symbol+".txt";
  }
bool GoatStateLive()
  {
   return(GoatManageOnlyLive() && MAGIC1>0);
  }
string GoatStateText()
  {
   return "version="+IntegerToString(GOAT_STATE_VERSION)+"\nlogin="+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"\nmagic="+IntegerToString(MAGIC1)
         +"\nsymbol="+_Symbol+"\nday="+IntegerToString(g_GoatStateDay)+"\nstopout="+(StopOut_Flag ? "1" : "0")
         +"\ndstart_equity="+DoubleToString(DStartEquity,2)+"\ndstart_local_loss="+DoubleToString(DStartLocalLoss,2)
         +"\ndstart_time="+IntegerToString((long)DStartTime)+"\nlast_stopout_time="+IntegerToString((long)LastStopoutTime)
         +"\nlast_stopout_b="+(g_GoatLastStopOutB ? "1" : "0")+"\nlast_stopout_s="+(g_GoatLastStopOutS ? "1" : "0")+"\n"
         +Seq_Buy.StateText()+Seq_Sell.StateText();
  }
// The file, atomically: a unique .pending written in FILE_BIN with an exact UTF-8 byte count, then FileMove. Not
// GoatSetupWrite: it opens FILE_TXT, which writes "\r\n" for each "\n", so a multi-line body never matches its length
// check (Claude-Mac #284 P1); its single-line JSON callers keep it. The .pending is deleted on any failure, and the
// error is kept for the alert.
int    g_GoatStateWriteError=0;
bool GoatStateWrite(const string path,const string body)
  {
   static long serial=0;
   g_GoatStateWriteError=0;
   string temporary=path+"."+IntegerToString(ChartID())+"."+IntegerToString((long)GetTickCount64())+"."+IntegerToString(++serial)+".pending";
   if(FileIsExist(temporary,FILE_COMMON)) {g_GoatStateWriteError=-1; return false;}     // -1: never truncate another writer's file
   uchar bytes[];
   int size=StringToCharArray(body,bytes,0,WHOLE_ARRAY,CP_UTF8)-1;                     // without the terminating 0
   if(size<=0) {g_GoatStateWriteError=-2; return false;}                                // -2: nothing to write
   ResetLastError();
   int h=FileOpen(temporary,FILE_WRITE|FILE_BIN|FILE_COMMON);
   if(h==INVALID_HANDLE) {g_GoatStateWriteError=GetLastError(); return false;}
   uint written=FileWriteArray(h,bytes,0,size); FileFlush(h);
   bool okay=(written==(uint)size && GetLastError()==0);
   if(!okay) g_GoatStateWriteError=GetLastError();
   FileClose(h);
   if(okay && FileMove(temporary,FILE_COMMON,path,FILE_COMMON|FILE_REWRITE)) return true;
   if(okay) g_GoatStateWriteError=GetLastError();
   FileDelete(temporary,FILE_COMMON);
   return false;
  }
// B52:begin b52-adopt-pending
// Review P2 on the final build: an open position of this magic and symbol on a side with no running sequence, while the
// single engine's OnInit deferral lasts (g_GoatSingleAccountPending: from OnInit until GoatSingleAccountWatch has seen the
// account settle; while it lasts the watch adopts on every demo reading). Meanwhile the state file is not rewritten (the
// position's section would be lost). The second read (P2-1, P2-2): the deferral itself, never the account's current
// reading, which turns demo one timer pass before the watch adopts, and after the settling reads a disconnect too.
bool GoatAdoptPending()
  {
   if(Engine_Mode!=Engine_Single || !g_GoatSingleAccountPending) return false;
   return ((!Seq_Buy.Active && FindNumberOfPositions(OP_BUY,MAGIC1)>0) || (!Seq_Sell.Active && FindNumberOfPositions(OP_SELL,MAGIC1)>0));
  }
// From AdoptOpenPositions: a sequence adopted after OnInit's GoatStateRestore takes back its own section (all or nothing,
// keyed to its restart record, as there); at OnInit itself GoatStateRestore does it.
void GoatStateRestoreLate(const int dir)
  {
   if(!g_GoatStateRestored) return;
   string keys[],values[];
   if(!GoatStateRead(keys,values)) return;
   if(dir==OP_BUY) Seq_Buy.StateRestore(keys,values); else Seq_Sell.StateRestore(keys,values);
  }
// B52:end b52-adopt-pending
// From the timer, at most every GOAT_SQ_FLUSH_MS (force: at once, OnDeinit): the file, when its text changed.
void GoatStateFlush(const bool force=false)
  {
   if(!GoatStateLive() || g_GoatStateDay==0) return;
   if(GoatAdoptPending()) return; // B52 (review P2): never rewrite the file while an open position waits for its adoption (its section would be lost)
   if(!force && GetTickCount()-g_GoatStateWrittenMs<GOAT_SQ_FLUSH_MS) return;
   string text=GoatStateText();
   text+=GoatCloseOwedText(); // B49b (LAG-A): "" unless a Friday close is owed
   if(text==g_GoatStateLast && !g_GoatStateFailed) return;
   g_GoatStateWrittenMs=GetTickCount();
   string login=IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN));
   FolderCreate("GOAT",FILE_COMMON); FolderCreate("GOAT\\State",FILE_COMMON); FolderCreate("GOAT\\State\\"+login,FILE_COMMON); // each level, as the CID claim
   if(GoatStateWrite(GoatStatePath(),text))
     {
      if(g_GoatStateFailed) Print("GOAT state: ",(GoatChartHeadless() ? "magic "+IntegerToString(MAGIC1)+" "+_Symbol : GoatStatePath())," written again; adds resume unless the chart is manage-only"); // B58 headless
      g_GoatStateLast=text; g_GoatStateFailed=false;
      return;
     }
   if(!g_GoatStateFailed) Alert("GOAT state file not written ("+(GoatChartHeadless() ? "magic "+IntegerToString(MAGIC1)+" "+_Symbol : GoatStatePath())+", error "+IntegerToString(g_GoatStateWriteError)+"). Adds are frozen until a write succeeds; closes, stops and MLPS continue."); // B58 headless
   g_GoatStateFailed=true;
  }
// The file's key=value lines; false (said) when it is missing, unreadable, or another version, login, magic or symbol's.
bool GoatStateRead(string &keys[],string &values[])
  {
   ArrayResize(keys,0); ArrayResize(values,0);
   if(!FileIsExist(GoatStatePath(),FILE_COMMON)) return false;
   string body;
   if(!GoatSetupRead(GoatStatePath(),body)) {Print("GOAT state: ",(GoatChartHeadless() ? "magic "+IntegerToString(MAGIC1)+" "+_Symbol : GoatStatePath())," unreadable; ignored (B49a behaviour)"); return false;} // B58 headless
   string state_lines[];
   int n=StringSplit(body,'\n',state_lines);
   for(int i=0; i<n; i++)
     {
      StringReplace(state_lines[i],"\r","");
      int eq=StringFind(state_lines[i],"=");
      if(eq<=0) continue;
      int k=ArraySize(keys);
      ArrayResize(keys,k+1); ArrayResize(values,k+1);
      keys[k]=StringSubstr(state_lines[i],0,eq); values[k]=StringSubstr(state_lines[i],eq+1);
     }
   if(GoatStateValue(keys,values,"version")!=IntegerToString(GOAT_STATE_VERSION) || GoatStateValue(keys,values,"login")!=IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))
      || GoatStateValue(keys,values,"magic")!=IntegerToString(MAGIC1) || GoatStateValue(keys,values,"symbol")!=_Symbol)
     {
      Print("GOAT state: ",(GoatChartHeadless() ? "magic "+IntegerToString(MAGIC1)+" "+_Symbol : GoatStatePath())," is another version, login, magic or symbol's; ignored (B49a behaviour)"); // B58 headless
      ArrayResize(keys,0); ArrayResize(values,0);
      return false;
     }
   return true;
  }
// OnInit, after AdoptOpenPositions: the adopted sequences take back their sections; the day section waits for the
// first tick's new-day block (GoatStateDayRestore).
void GoatStateRestore()
  {
   g_GoatStateRestored=true; // B52 (review P2): from here on an adoption takes back its own section (AdoptOpenPositions)
   g_GoatDayRestorePending=false;
   if(!GoatStateLive()) return;
   string keys[],values[];
   if(!GoatStateRead(keys,values)) return;
   Seq_Buy.StateRestore(keys,values); Seq_Sell.StateRestore(keys,values);
   GoatCloseOwedRestore(keys,values); // B49b (LAG-A)
   ArrayResize(g_GoatDayKeys,0); ArrayResize(g_GoatDayValues,0);
   ArrayCopy(g_GoatDayKeys,keys); ArrayCopy(g_GoatDayValues,values);
   g_GoatDayRestorePending=true;
  }
// The new-day block (right after its resets): every new day stamps the day the file is written with; on the first
// tick, today's day section comes back, all or nothing. A file from another day leaves the reset that just ran.
void GoatStateDayRestore()
  {
   g_GoatStateDay=(long)tm_cur/86400;
   if(!g_GoatDayRestorePending) return;
   g_GoatDayRestorePending=false;
   string f[]={"day","stopout","dstart_equity","dstart_local_loss","dstart_time","last_stopout_time","last_stopout_b","last_stopout_s"};
   string v[]; ArrayResize(v,ArraySize(f));
   for(int i=0; i<ArraySize(f); i++)
     {
      v[i]=GoatStateValue(g_GoatDayKeys,g_GoatDayValues,f[i]);
      if(v[i]=="") {Print("GOAT state: the day section has no ",f[i],"; the day starts fresh"); return;}
     }
   if(v[0]!=IntegerToString(g_GoatStateDay)) {Print("GOAT state: the day section is day ",v[0],"'s, not today's ",IntegerToString(g_GoatStateDay),"; the day starts fresh"); return;}
   if(!(StringToDouble(v[2])>0.0)) {Print("GOAT state: the day section has no daily start equity; the day starts fresh"); return;}
   StopOut_Flag=(v[1]=="1"); DStartEquity=StringToDouble(v[2]); DStartLocalLoss=StringToDouble(v[3]); DStartTime=(datetime)StringToInteger(v[4]);
   LastStopoutTime=(datetime)StringToInteger(v[5]); g_GoatLastStopOutB=(v[6]=="1"); g_GoatLastStopOutS=(v[7]=="1");
   Print("GOAT state: today's day state restored stopout=",v[1]," dstart_equity=",v[2]," dstart_local_loss=",v[3],
         " last_stopout_time=",v[5]," bias_edges=",v[6],v[7]);
  }
// Says manage-only loudly, once per reason: an Alert, a prompt on the chart and the dashboard row "Managing only" (never
// counted as active: Dashboard.mqh counts only Active/Linked rows). DashboardBusSendStatus sends "Managing only" in place
// of every other status while manage-only (an ack, the heartbeat), and the row is sent again every minute for a
// dashboard that started since. When manage-only ends, the prompt goes and the row is Linked again.
string g_GoatManageOnlyAnnounced="";
uint   g_GoatManageOnlyStatusMs=0;
bool   g_GoatManageOnlyHeldLogged=false;   // "not removed: positions still open", said once
string GoatManageOnlyWhy()
  {
   if(g_GoatManageOnly==GOAT_MANAGE_EXPIRED)         return "This version expired on "+TimeToString(Expiry,TIME_DATE)+" (download the latest from "+URL_Web+")";
   if(g_GoatManageOnly==GOAT_MANAGE_CREDENTIAL)      return "The GOAT sign-in for this MT5 account was rejected (re-attach GOAT to renew it)";
   if(g_GoatManageOnly==GOAT_MANAGE_LICENCE_REFUSED) return "The GOAT licence check refused this account";
   return "The GOAT licence service can't be reached (retried every 5 minutes)";
  }
void GoatManageOnlyPrompt()
  {
   ShowPrompt("GOAT is managing only",GoatManageOnlyWhy(),"Open positions are managed; nothing new opens.",URL_Web);
  }
void GoatManageOnlyAnnounce()
  {
   if(g_GoatManageOnly==GOAT_MANAGE_NONE)
     {
      if(g_GoatManageOnlyAnnounced!="") {g_GoatManageOnlyAnnounced=""; HidePrompt(); DashboardBusSendStatus("Linked");}
      return;
     }
   if(GoatManageOnlyReason()!=g_GoatManageOnlyAnnounced)
     {
      g_GoatManageOnlyAnnounced=GoatManageOnlyReason();
      Print("GOAT manage-only: announced reason=",g_GoatManageOnlyAnnounced," buy_active=",(Seq_Buy.Active ? "1" : "0")," sell_active=",(Seq_Sell.Active ? "1" : "0"));
      Alert(GoatManageOnlyWhy()+". GOAT manages its open positions (closes, stops, MLPS) and opens nothing new"
            +(g_GoatManageOnly==GOAT_MANAGE_LICENCE_DOWN ? " until the licence is verified." : "; it stops once they are closed."));
      GoatManageOnlyPrompt();
      g_GoatManageOnlyStatusMs=0;
     }
   if(g_GoatManageOnlyStatusMs!=0 && GetTickCount()-g_GoatManageOnlyStatusMs<60000) return;
   g_GoatManageOnlyStatusMs=GetTickCount();
   if(g_GoatManageOnlyStatusMs==0) g_GoatManageOnlyStatusMs=1;
   DashboardBusSendStatus("Managing only");
  }
// OnInit after adoption: -1 when init goes on. With nothing to manage, B49a's outcome stands: an expired build alerts
// and fails, a refused licence waits 20 s and fails, a rejected credential starts B49a's secure replacement
// (activation-only mode). Otherwise the chart runs manage-only and says why.
int GoatManageOnlyAfterAdopt()
  {
   if(g_GoatManageOnly==GOAT_MANAGE_NONE) return -1;
   bool holding=(Seq_Buy.Active || Seq_Sell.Active);
   if(!holding && Engine_Mode==Engine_Single && FindNumberOfPositions(OP_BUYSELL,MAGIC1)>0) holding=true; // B52 (review P2): an open single not adopted yet (it waits for a demo reading) is held too, as GoatManageOnlyTimer counts it; the grid engine keeps B49b's rule
   if(!holding && g_GoatManageOnly==GOAT_MANAGE_EXPIRED) {Alert("This version expired on "+TimeToString(Expiry,TIME_DATE)+". Go to "+URL_Web+" to download the latest version."); return INIT_FAILED;}
   if(!holding && g_GoatManageOnly==GOAT_MANAGE_LICENCE_REFUSED) {Sleep(20000); return INIT_FAILED;}
   if(!holding && g_GoatManageOnly==GOAT_MANAGE_CREDENTIAL)
     {
      g_GoatManageOnly=GOAT_MANAGE_NONE;
      Print("Stored GOAT user credential was rejected. Starting secure replacement for this MT5 account.");
      if(!GOATDeviceActivationBegin(AccountInfoInteger(ACCOUNT_LOGIN),GOAT_BUILD_ID,true)) return INIT_FAILED;
      return INIT_SUCCEEDED;
     }
   GoatManageOnlyAnnounce();
   return -1;
  }
// From the timer: announces manage-only; an outage re-verifies every GOAT_LICENCE_RETRY_MS (one attempt: no init
// retries, so the timer waits at most the request timeout) and ends manage-only on success; any other answer from the
// service becomes credential_rejected (401/403) or licence_refused. Every reason but an outage removes the EA once
// nothing is left to manage.
void GoatManageOnlyTimer()
  {
   static bool removing=false;
   if(removing) return;
   GoatManageOnlyAnnounce();
   if(g_GoatManageOnly==GOAT_MANAGE_NONE) return;
   if(g_GoatManageOnly==GOAT_MANAGE_LICENCE_DOWN)
     {
      if(GetTickCount()-g_GoatLicenceRetriedMs<GOAT_LICENCE_RETRY_MS) return;
      g_GoatLicenceRetriedMs=GetTickCount();
      int key=VerifyLicense(AccountInfoInteger(ACCOUNT_LOGIN),AccountInfoString(ACCOUNT_NAME),AccountInfoString(ACCOUNT_SERVER));
      if(key==LICENSE_VALID) {g_GoatManageOnly=GOAT_MANAGE_NONE; Print("GOAT manage-only: ended (licence verified); new trades and adds resume"); GoatManageOnlyAnnounce(); return;}
      if(GoatLicenceTransient(key)) {GoatManageOnlyPrompt(); return;}   // VerifyLicense's "re-attach" prompt never replaces it (Claude-Mac #284 P3)
      g_GoatManageOnly=((key==401 || key==403) ? GOAT_MANAGE_CREDENTIAL : GOAT_MANAGE_LICENCE_REFUSED);
      Print("GOAT manage-only: reason=",GoatManageOnlyReason()," licence_status=",IntegerToString(key));
      GoatManageOnlyAnnounce();
     }
   if(Seq_Buy.Active || Seq_Sell.Active) return;
   // Claude-Mac #284 P2-1: a sequence can end with its positions still open (with Fix_ClosePath off a failed close still
   // runs End_Sequence), so flat means no position of this magic on this symbol either. Removing then would leave them
   // unmanaged for good; the chart stays manage-only, said once.
   int open_positions=FindNumberOfPositions(OP_BUYSELL,MAGIC1);
   if(open_positions>0)
     {
      if(!g_GoatManageOnlyHeldLogged) Print("GOAT manage-only: not removed: ",IntegerToString(open_positions)," position(s) of magic ",IntegerToString(MAGIC1)," are still open on ",_Symbol," with no sequence managing them");
      g_GoatManageOnlyHeldLogged=true;
      return;
     }
   removing=true;
   Alert(GoatManageOnlyWhy()+". No positions are left to manage, so GOAT stops on this chart.");
   ExpertRemove();
  }
// B49b:end f1-full-state
bool g_GoatStudioWorkerDiagnosticPending=false;
ulong g_GoatStudioWorkerDiagnosticDeadline=0;
int OnInit()
  {
   GoatNoTickForget(); // B49b (F4): a re-init (symbol, timeframe, inputs) keeps the EA's globals, never its last tick
   g_GoatManageOnly=GOAT_MANAGE_NONE; g_GoatLicenceRetriedMs=0; // B49b (F1): manage-only is re-derived below from the licence and expiry, never carried over a re-init
   g_GoatFeedInitDone=false; // B49b (LAG-A): its own OnTick() call below is not a real tick
   GoatWarmColdClear(); // B58 warm: the previous init's cold handles are released before this init makes any handle (MT5 hands back the same handle for an identical indicator: Codex goatai#2943 7477916053 item 1)
   g_GoatStudioReadOnlyMonitor=Studio_ReadOnlyMonitor;
   g_GoatStudioMonitorRunPath=Studio_MonitorRunPath;
   if(Studio_ReadOnlyMonitor && Studio_MonitorRunPath!="" &&
      (StringFind(Studio_MonitorRunPath,"GOAT\\")!=0 || StringFind(Studio_MonitorRunPath,"..")>=0 || StringFind(Studio_MonitorRunPath,":")>=0)) return INIT_PARAMETERS_INCORRECT;
   if(Studio_ReadOnlyMonitor && (Mode_Operation!=Operation_Batch || MQLInfoInteger(MQL_TESTER)))
   {Print("Read-only Studio requires chart operation mode Optimization Studio");return INIT_PARAMETERS_INCORRECT;}
   GoatPerformanceReset();
   g_PerformanceProfileTester=(MQLInfoInteger(MQL_TESTER)!=0);
   Print("================"+Server+"-"+EA_Name+" ("+Symbol()+") Initialization Start"+"================");
   Print("GOAT_BUILD_ID="+GOAT_BUILD_ID+" PATH="+MQLInfoString(MQL_PROGRAM_PATH));
   if(GoatChartHeadless()) Print("GOAT headless: on (Chart_Headless): no panel, lines, prompts or dashboard status on this chart; trading unchanged"); // B58 headless
 //string summary = GenerateOptimizationSummary(Key+"\\"+EA_Name+"-"+Server+"\\GOAT Batch Queue."+Key, Key+"\\"+EA_Name+"-"+Server+"\\log."+Key);
 //int ret=MessageBox("Batch Summary:\n\n"+summary+"\n\nDo you want to open logs?","Batch Complete...",MB_OKCANCEL);
   ulong lastMScount=GetMicrosecondCount();
   uint  lastTickcount=GetTickCount();
   //ulongTime = GetTickCount64();
   string EA_Name_generated=Key+" V"+version_;
   if(EA_Name!=EA_Name_generated) {Alert("Name Mismatch: The Bot/EA cannot be renamed due to security reasons. Internal Name="+EA_Name_generated+" File Name="+EA_Name); ExpertRemove();}
   //ResourceCreate(abc,"abc.csv");
   //ChartSetSymbolPeriod(ChartID(),Symbol(),PERIOD_M1);
   EventSetTimer(1);
   if(GOATActivationReloadOnInit()) return INIT_SUCCEEDED;
   string names[], values[];
   Strat = ExtractFunctionKeysFromInputString(EA_Desc,names,values);
   _Symbol_ = ConvertToGOATsymbol(_Symbol); Print("Symbol="+_Symbol+" GOAT_Symbol="+_Symbol_);
   bool test_context=(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD));
   if(test_context && !GoatWindowInit()) return INIT_FAILED; // validate before claiming an export ID
   if(test_context && Mode_Bias!=Bias_Disabled && GOATUsingControlTowerBias())
     {
      Print("Live Control Tower bias is unavailable in tester, optimization, and forward contexts. Select BiasProtocol_LegacyRecorded or disable AI bias.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(Bias_Protocol==BiasProtocol_LegacyRecorded && !test_context)
     {
      Print("Legacy recorded bias is historical/test-only and cannot be selected on a live chart.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(Mode_Bias!=Bias_Disabled
      && Bias_Protocol==BiasProtocol_ControlTowerV2DemoRaw
      && !test_context
      && AccountInfoInteger(ACCOUNT_TRADE_MODE)!=ACCOUNT_TRADE_MODE_DEMO)
     {
      Print("Demo raw AI bias is restricted to demo accounts and cannot be selected on this live account.");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(!test_context)
     {
      string api_headers="";
      if(!GOATBuildAuthenticatedRequestHeaders(api_headers))
        {
         Print("GOAT activation required. Trading remains disabled until you sign in and confirm this MT5 account.");
         if(!GOATDeviceActivationBegin(AccountInfoInteger(ACCOUNT_LOGIN),GOAT_BUILD_ID))
            return INIT_FAILED;
         return INIT_SUCCEEDED;
        }
      api_headers="";
     }
   if(GOATUsingControlTowerBias())
     {
      if(!GOATBiasWireV2.SelfTest())
        {
         Print("GOAT AI wire v2 checksum self-test failed.");
         return INIT_FAILED;
        }
     }

   for(int i=0;i<ArraySize(names);i++)
   {
    string v=values[i];
    if(StringFind(names[i],"mode")!=-1||StringFind(names[i],"Mode")!=-1||StringFind(names[i],"MODE")!=-1) Mode=v;
   }
   if(Mode=="EXPORT")
   {
    Print("GOAT Mode found: "+Mode);
    // --- Examples: MQL5 built-in conversion compatibility ---
    for(int i=0;i<ArraySize(names);i++)
    {
     //Print("KV => '",names[i],"' = '",values[i],"'");
     if(names[i]=="dt_BOOS_end")
     {
      dt_Back_OOS = StringToTime(values[i]); Print("dt_BOOS_end:",TimeToString(dt_Back_OOS,TIME_DATE));
     }
     if(names[i]=="dt_FOOS_start")
     {
      dt_Fwrd_OOS = StringToTime(values[i]); Print("dt_FOOS_start:",TimeToString(dt_Fwrd_OOS,TIME_DATE));
     }
     if(names[i]=="dt_FWD_start")
     {
      dt_FWD_start = StringToTime(values[i]); Print("dt_FWD_start:",TimeToString(dt_FWD_start,TIME_DATE));
     }
     if(names[i]=="dt_FWD_end")
     {
      dt_FWD_end = StringToTime(values[i]); Print("dt_FWD_end:",TimeToString(dt_FWD_end,TIME_DATE));
     }
     if(names[i]=="blind" && values[i]=="1") {g_GoatBlindExport=true; Print("EXPORT blind:1 ranked:fit+fwd");} // B44 item 5
     if(names[i]=="rank" && values[i]=="pf") g_GoatExportRank=GOAT_EXPORT_RANK_PF; // B49b (F8): stamped on the export, see GoatExportFormatLine
    }
    if(MQLInfoInteger(MQL_TESTER))
    {
     if(dt_Back_OOS!=0 && dt_Back_OOS<TimeCurrent()) {Print("EXPORT: dt_BOOS_end:"  +TimeToString(dt_Back_OOS,TIME_DATE)+" must be after test start date"); return(INIT_PARAMETERS_INCORRECT);}
     if(dt_Fwrd_OOS!=0 && dt_Fwrd_OOS<TimeCurrent()) {Print("EXPORT: dt_FOOS_start:"+TimeToString(dt_Fwrd_OOS,TIME_DATE)+" must be after test start date"); return(INIT_PARAMETERS_INCORRECT);}
     if(dt_Back_OOS!=0 && dt_Fwrd_OOS!=0 && dt_Fwrd_OOS<=dt_Back_OOS) {Print("EXPORT: dt_FOOS_start:"+TimeToString(dt_Fwrd_OOS,TIME_DATE)+" must be after dt_BOOS_end"); return(INIT_PARAMETERS_INCORRECT);}
     if((dt_FWD_start!=0 || dt_FWD_end!=0) && (dt_FWD_start==0 || dt_FWD_end==0)) {Print("EXPORT: dt_FWD_start and dt_FWD_end must both be provided"); return(INIT_PARAMETERS_INCORRECT);}
     if(dt_FWD_start!=0 && dt_FWD_end!=0 && dt_FWD_end<dt_FWD_start) {Print("EXPORT: dt_FWD_end:"+TimeToString(dt_FWD_end,TIME_DATE)+" must be after dt_FWD_start"); return(INIT_PARAMETERS_INCORRECT);}
    }
   }
   else if(Mode=="") Strat=EA_Desc; Print("Strategy: "+Strat);

   if(Mode_Trade==Long_and_Short || Mode_Trade==Long)  Buy_EN=true;     else Buy_EN=false;
   if(Mode_Trade==Long_and_Short || Mode_Trade==Short) Sell_EN=true;    else Sell_EN=false;
//-------------------------------------------------------------------------
   do Sleep(20); while(TimeToString(TimeCurrent())=="");
   if(TimeCurrent()>Expiry && !GoatExpiryManageOnly()) {Alert("This version expired on "+TimeToString(Expiry,TIME_DATE)+". Go to "+URL_Web+" to download the latest version."); return INIT_FAILED; ExpertRemove();} // B49b (F1): live, manage-only; INIT_FAILED after adoption when nothing is open (GoatManageOnlyAfterAdopt)
//-------------------------------------------------------------------------
   if(Mode_Download==Download_News||Mode_Download==Download_NewsBias)
   {
    if(!MQLInfoInteger(MQL_TESTER)&&!MQLInfoInteger(MQL_OPTIMIZATION)&&!MQLInfoInteger(MQL_FORWARD))
    {
     string nf = NEWS_FILE;//Key+"\\"+Download_News_FileName + ".csv";
     News.Key_=Key;
     if(FileIsExist(nf, FILE_COMMON))
       {
        int ret = MessageBox("High impact news history will download and overwrite the file "+nf+" in the MT5 Common\\Files folder. Continue?","Download News File",MB_OKCANCEL);
        if(ret==IDOK) News.BacktestNewsFileDownloader(Download_StartDate);
        else          Alert("News History downloading cancelled");
       }
     else            {News.BacktestNewsFileDownloader(Download_StartDate);}
    }
    else Alert("News History download is not allowed in this mode");
    if(Mode_Download!=Download_NewsBias) ExpertRemove();
   }
   if(Mode_Download==Download_Bias||Mode_Download==Download_NewsBias)
   {
    if(!MQLInfoInteger(MQL_TESTER)&&!MQLInfoInteger(MQL_OPTIMIZATION)&&!MQLInfoInteger(MQL_FORWARD))
    {
     string bf = BIAS_FILE+Symbol()+".csv";
     Bias.Key_=Key;
     if(FileIsExist(bf, FILE_COMMON))
       {
        int ret = MessageBox("Bias sentiment history for this symbol will download and overwrite the file "+bf+" in the MT5 Common\\Files folder. Continue?","Download Bias File",MB_OKCANCEL);
        if(ret==IDOK) Bias.BacktestBiasFileDownloader(Download_StartDate);
        else          Alert("Bias History downloading cancelled");
       }
     else            {Bias.BacktestBiasFileDownloader(Download_StartDate);}
    }
    else Alert("Bias History download is not allowed in this mode");
    ExpertRemove();
   }
//-------------------------------------------------------------------------
   string sessionTxt[3]={Active_Time_ASIA,Active_Time_EU,Active_Time_US};
   int    sH[3], sM[3], eH[3], eM[3];
   string parts[2], hm[2];

   for(int i=0;i<3;i++)
     {
      if(StringSplit(sessionTxt[i],'-',parts)!=2) { Alert("Session format must be HH:MM-HH:MM"); return(INIT_FAILED); }

      if(StringSplit(parts[0],':',hm)!=2)         { Alert("Session format must be HH:MM-HH:MM"); return(INIT_FAILED); }
      sH[i]=(int)StringToInteger(hm[0]); sM[i]=(int)StringToInteger(hm[1]);

      if(StringSplit(parts[1],':',hm)!=2)         { Alert("Session format must be HH:MM-HH:MM"); return(INIT_FAILED); }
      eH[i]=(int)StringToInteger(hm[0]); eM[i]=(int)StringToInteger(hm[1]);
     }
   /* 2 ── DECODE ENUMS → plain booleans ---------------------------------- */
   bool wd_as=false, wd_eu=false, wd_us=false,
        fr_as=false, fr_eu=false, fr_us=false;
   switch(Active_Time_Weekday)
     {
      case SESS_AS     : wd_as=true;                      break;
      case SESS_AS_EU  : wd_as=wd_eu=true;                break;
      case SESS_EU     : wd_eu=true;                      break;
      case SESS_EU_US  : wd_eu=wd_us=true;                break;
      case SESS_US     : wd_us=true;                      break;
      case SESS_ALL    : wd_as=wd_eu=wd_us=true;          break;
     }
   if(Active_Time_Friday==SESSION_FRI) { fr_as=wd_as; fr_eu=wd_eu; fr_us=wd_us; }
   else
     switch(Active_Time_Friday)
       {
        case SESSION_AS     : fr_as=true;                      break;
        case SESSION_AS_EU  : fr_as=fr_eu=true;                break;
        case SESSION_EU     : fr_eu=true;                      break;
        case SESSION_EU_US  : fr_eu=fr_us=true;                break;
        case SESSION_US     : fr_us=true;                      break;
        case SESSION_ALL    : fr_as=fr_eu=fr_us=true;          break;
       }
   /* 3 ── PUT THE FLAGS INTO A REGULAR 2-D ARRAY ------------------------- */
   bool flag[2][3]={{wd_as, wd_eu, wd_us},   // 0 → Monday-Thursday
                    {fr_as, fr_eu, fr_us}};    // 1 → Friday
   /* 4 ── BUILD TRADING WINDOWS & ALERT IF GAP --------------------------- */
   int dayStartH[2]={24,24}, dayStartM[2]={0,0},
       dayEndH[2]  ={-1,-1}, dayEndM[2]  ={-1,-1};

   for(int d=0; d<2; d++)                         // d=0 weekdays, d=1 Friday
     {
      int prevEH=-1, prevEM=-1; bool first=true, gap=false;

      for(int j=0;j<3;j++) if(flag[d][j])         // j: 0=AS 1=EU 2=US
        {
         /* earliest start */
         if( sH[j] < dayStartH[d] ||
            (sH[j]==dayStartH[d] && sM[j] < dayStartM[d]) )
              { dayStartH[d]=sH[j]; dayStartM[d]=sM[j]; }
         /* latest end */
         if( eH[j] > dayEndH[d] ||
            (eH[j]==dayEndH[d] && eM[j] > dayEndM[d]) )
              { dayEndH[d]=eH[j]; dayEndM[d]=eM[j]; }
         /* gap check (non-overlap) */
         if(!first) if(sH[j] > prevEH || (sH[j]==prevEH && sM[j] > prevEM)) gap=true;
         prevEH=eH[j]; prevEM=eM[j]; first=false;
        }
      if(first) dayStartH[d]=dayStartM[d]=dayEndH[d]=dayEndM[d]=0;
      if(gap)   Alert((d==0?"Weekday":"Friday")+" sessions are NOT contiguous – trading gap detected.");
     }
   /* 5 ── WRITE TO ARRAYS USED BY OnTick() ------------------------------- */
   for(int idx=0; idx<5; idx++)
     {
      bool fri = (idx==4);
      Hour_Start[idx]   = fri ? dayStartH[1] : dayStartH[0];
      Minute_Start[idx] = fri ? dayStartM[1] : dayStartM[0];
      Hour_End[idx]     = fri ? dayEndH[1]   : dayEndH[0];
      Minute_End[idx]   = fri ? dayEndM[1]   : dayEndM[0];
     }
   Print("Mon:"+IntegerToString(Hour_Start[0],2,'0')+":"+IntegerToString(Minute_Start[0],2,'0')+"-"+IntegerToString(Hour_End[0],2,'0')+":"+IntegerToString(Minute_End[0],2,'0'));
   Print("Tue:"+IntegerToString(Hour_Start[1],2,'0')+":"+IntegerToString(Minute_Start[1],2,'0')+"-"+IntegerToString(Hour_End[1],2,'0')+":"+IntegerToString(Minute_End[1],2,'0'));
   Print("Wed:"+IntegerToString(Hour_Start[2],2,'0')+":"+IntegerToString(Minute_Start[2],2,'0')+"-"+IntegerToString(Hour_End[2],2,'0')+":"+IntegerToString(Minute_End[2],2,'0'));
   Print("Thu:"+IntegerToString(Hour_Start[3],2,'0')+":"+IntegerToString(Minute_Start[3],2,'0')+"-"+IntegerToString(Hour_End[3],2,'0')+":"+IntegerToString(Minute_End[3],2,'0'));
   Print("Fri:"+IntegerToString(Hour_Start[4],2,'0')+":"+IntegerToString(Minute_Start[4],2,'0')+"-"+IntegerToString(Hour_End[4],2,'0')+":"+IntegerToString(Minute_End[4],2,'0'));
   /*for(int i=0;i<5;i++)
   {
    string time[],hourMin[];
    if(StringSplit(times[i],'-',time) != 2)     {Alert("Active time input format not correct, it should be like startTime-endTime (01:00-23:00)"); return INIT_FAILED;}

    if(StringSplit(time[0],':',hourMin) != 2)   {Alert("Active time input format not correct, it should be like startTime-endTime (01:00-23:00)"); return INIT_FAILED;}
    Hour_Start[i] = StringToInteger(hourMin[0]); Minute_Start[i] = StringToInteger(hourMin[1]);
    if(StringSplit(time[1],':',hourMin) != 2)   {Alert("Active time input format not correct, it should be like startTime-endTime (01:00-23:00)"); return INIT_FAILED;}
    Hour_End[i]   = StringToInteger(hourMin[0]); Minute_End[i]   = StringToInteger(hourMin[1]);
   }*/
//-------------------------------------------------------------------------
   if(1)
   {
    Grid_Min_     = Grid_Min;
    Grid_Max_     = Grid_Max;
    LP_Size_      = Lock_Profit_Size;
    TP_Pips_      = TP_Pips*LP_Size_;
    TSL_Size_     = TSL_Size;
   }
   else
   {
    Grid_Min_     = Grid_Min*Grid_Size;
    Grid_Max_     = Grid_Max*Grid_Size;
    LP_Size_      = Lock_Profit_Size*Grid_Size;    //if(LP_Size_>0 && LP_Size_<5) LP_Size_=5.0;
    TP_Pips_      = TP_Pips*LP_Size_;
    TSL_Size_     = TSL_Size*Grid_Size;
   }
   SL_Pips_       = SL_Pips;
   //Lots_Max_      = Lots_Max*Lots_Input;
   //Print("Lots Max set to "+DoubleToString(Lots_Max_,2));
//-------------------------------------------------------------------------
   if( (MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD) || MQLInfoInteger(MQL_TESTER)) ) FastSpeed_Flag=true; //&&!MQLInfoInteger(MQL_VISUAL_MODE)
   else
   {
    Print("Expiry: ", Expiry);
    Font_Size=Font_Size_Base;
    double dpi = TerminalInfoInteger(TERMINAL_SCREEN_DPI);
    if(dpi<72) dpi=96;
    double dpiFactor = dpi/96.0;
    Font_Size=(int)MathCeil(Font_Size*1.0/dpiFactor); Print("Font Size=",Font_Size);//Font_Size_Header=Font_Size+3;
  //Print("BaseFontSize="+(string)Font_Size_Base+" ScaleRatio="+(string)scaleRatio+" DPIfactor="+(string)dpiFactor+" FontSize="+(string)Font_Size);
  //Font_Size=MathMax(MathMin(Font_Size,40),8);//(int)MathRound(floatSize); //Print(Font_Size);
  //if(Mode_Operation==Operation_Export)
    if(Mode=="EXPORT")
    {
     Alert("Export is only allowed in back testing mode");
     return INIT_PARAMETERS_INCORRECT; ExpertRemove();
    }
    //MessageBox("Press Ok and Please Wait...","Verifying Online License",MB_OK);
    //if(OnlineValidationFunction(MetatraderKey,ServerBreakDownDays,true))  MessageBox("Online License Validation Successful","Licensed",MB_OK);
    //else                                                                  MessageBox("Online License Validation Failed"    ,"Validation Failed",MB_OK);
    if(Mode_Download!=Download_News&&Mode_Download!=Download_NewsBias)
    LicenseKey = VerifyLicense(AccountInfoInteger(ACCOUNT_LOGIN),AccountInfoString(ACCOUNT_NAME),AccountInfoString(ACCOUNT_SERVER),true);

    if(LicenseKey==LICENSE_VALID || GoatLicenceManageOnly(LicenseKey)) // B49b (F1): an outage or a refusal on the trading chart inits manage-only (was INIT_FAILED below)
    {
     if(Mode_Operation==Operation_Report)
     {
      string filenames[];
      int ret = FileSelectDialog("Select both back and forward xml files",NULL,"xml files (*.xml)|*.xml|All files (*.*)|*.*",FSD_FILE_MUST_EXIST|FSD_ALLOW_MULTISELECT|FSD_COMMON_FOLDER,filenames,NULL);
      if(ret<=0) {Alert("Failure: No Files."); return INIT_FAILED;}
      if(ReportAnalyzerCombiner(filenames,false,Key,EA_Name,Server))
      {
       ret = MessageBox("Combined Report saved in the same folder.\nDo you want to run the exporter on the Combined report?","Success",MB_YESNO|MB_ICONQUESTION);
       if(ret==IDYES) {StartExporter(false); Sleep(5000); return INIT_FAILED;}
       if(ret==IDNO||ret==IDCANCEL) return INIT_FAILED;
      }
      return INIT_FAILED;
     }
     //while(GetMicrosecondCount()-lastMScount<2000000) Sleep(500);
     //while(GetTickCount()-lastTickcount<2000) Sleep(500);
     if(MAGIC1==0 && (Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash))
     {
      if(!g_GoatStudioReadOnlyMonitor && !MQLInfoInteger(MQL_DLLS_ALLOWED))
      {int ret=MessageBox("Optimization Studio and the Dashboard need DLL imports.\n\nRe-attach GOAT and tick 'Allow DLL imports' on its Common tab (or in Tools > Options > Expert Advisors).","Allow DLL imports for GOAT",MB_OK|MB_ICONERROR); Sleep(5000); return(INIT_FAILED);}
    //string filename; int handle=FileFindFirst("*",filename,FILE_COMMON); Print(filename); FileFindNext(handle,filename);
      if(!ChartGetInteger(0,CHART_IS_MAXIMIZED,0)) Sleep(999);
      int chartWidth  = (int)ChartGetInteger(ChartID(), CHART_WIDTH_IN_PIXELS);
      int chartHeight = (int)ChartGetInteger(ChartID(), CHART_HEIGHT_IN_PIXELS);
      bool preserveBatchStudioSize=(!g_GoatStudioReadOnlyMonitor && Mode_Operation==Operation_Batch && GlobalVariableGet("BatchOnGoing")!=0.0);
      // The command surfaces need enough horizontal room to keep controls legible.
      // Let MT5 scale the requested canvas down to the available chart width, but
      // never design the Dashboard or Optimization Studio against the legacy
      // narrow canvas.
      int baseWidth=((Mode_Operation==Operation_Dash || Mode_Operation==Operation_Batch) ? MathMax(DWidth,1500) : DWidth);
      int baseHeight=DHeight;
      double marginW = 0.05*chartWidth, usableWidth =chartWidth -(2.0*marginW), scaleW=usableWidth/(double)baseWidth;
      double marginH = 0.05*chartHeight,usableHeight=chartHeight-(2.0*marginH), scaleH=usableHeight/(double)baseHeight;
      double scaleFactor=MathMin(MathMin(scaleW,scaleH),1.5);
      if(scaleFactor<=0.0) scaleFactor=1.0;
      int newWidth =MathMin((int)MathRound(baseWidth *scaleFactor),(int)MathRound(usableWidth));
      int newHeight=(int)MathRound(baseHeight*scaleFactor);
      if(preserveBatchStudioSize)
      {
       int savedWidth=(int)MathRound(GlobalVariableGet("GOAT_OPT_STUDIO_WIDTH"));
       int savedHeight=(int)MathRound(GlobalVariableGet("GOAT_OPT_STUDIO_HEIGHT"));
       if(savedWidth<=0) savedWidth=baseWidth;
       if(savedHeight<=0) savedHeight=baseHeight;
       // Migrate legacy/temporarily collapsed Studio dimensions to the minimum
       // usable V1.45 command-surface canvas.  Preserve larger operator sizes,
       // while keeping the result bounded by the current chart.
       int studioWidthFloor=(int)MathMin((double)baseWidth,usableWidth);
       int studioHeightFloor=(int)MathMin((double)baseHeight,usableHeight);
       savedWidth=MathMax(savedWidth,studioWidthFloor);
       savedHeight=MathMax(savedHeight,studioHeightFloor);
       newWidth=savedWidth;
       newHeight=savedHeight;
       scaleFactor=(double)newHeight/(double)baseHeight;
      }
      int left=(newWidth >= (int)MathRound(usableWidth) ? (int)MathRound(marginW) : (chartWidth  - newWidth ) / 2);
      if(preserveBatchStudioSize && newWidth>chartWidth) left=0;
      int dialogFramePadding=MathMax(28,(int)MathRound(newHeight*0.06));
      int dialogOuterHeight=newHeight+dialogFramePadding;
      int top =(dialogOuterHeight >= chartHeight ? 0 : (chartHeight - dialogOuterHeight) / 2);
      Font_Size=(int)MathCeil(Font_Size_Base*scaleFactor/dpiFactor); //Font_Size_Header=Font_Size+3;
      if(Mode_Operation==Operation_Batch) Font_Size=(int)MathMax(Font_Size,8);
      if(preserveBatchStudioSize)
      {
       int savedFont=(int)MathRound(GlobalVariableGet("GOAT_OPT_STUDIO_FONT"));
       if(savedFont>0) Font_Size=savedFont;
      }
      Print("ChartWidth="+(string)chartWidth+" ChartHeight="+(string)chartHeight);
      Print("BaseWidth="+(string)baseWidth+" BaseHeight="+(string)baseHeight+" NewWidth="+(string)newWidth+" NewHeight="+(string)newHeight+" DialogOuterHeight="+(string)dialogOuterHeight);
      Print("BaseFontSize="+(string)Font_Size_Base+" ScaleFactor="+DoubleToString(scaleFactor,2)+" DPIfactor="+(string)dpiFactor+" FontSize="+(string)Font_Size);
      Sleep(100); ObjectsDeleteAll(ChartID(),0); Sleep(100);
      if(Mode_Operation==Operation_Batch)
      {
      // One-time move of shared pre-isolation batch state into this terminal's folder.
      string isolation=GoatOptMigrateLegacyBatchState(EA_Name,Server);
      if(isolation!="") Print("GOAT state: "+isolation);
      TesterDialog.SetFlags(Key,EA_Name,Server,Font_Size,newWidth,newHeight);
      if(!TesterDialog.Create(ChartID(),"StrategyTesterGUI",0, left,top,left+newWidth,top+dialogOuterHeight)) {Alert("Tester GUI creation Failed, please try again."); return(INIT_FAILED);}
      TesterDialog.Caption("GOAT  /  OPTIMIZATION STUDIO  /  V"+GOAT_VERSION_LABEL+" "+GOAT_BUILD_MARKER+(g_GoatStudioReadOnlyMonitor ? "  /  READ-ONLY MONITOR" : ""));
       GUI_BG_Display();
       Sleep(100); TesterDialog.Run(); Sleep(100);
       if(g_GoatStudioReadOnlyMonitor)
       {
          // The idle readback is separate from native Start and its consumed request.
          g_GoatStudioWorkerDiagnosticPending=true;
          g_GoatStudioWorkerDiagnosticDeadline=GetTickCount64()+10000;
       }
       return (INIT_SUCCEEDED);
      }
      bool fresh_dashboard_launch=false;
      bool resume_dashboard_launch=false;
      if(Mode_Operation==Operation_Dash)
      {
       DashboardDialog.SetFlags(Key,EA_Name,Server,version_,Font_Size,ChartID());
       // Explicit persistent resume never deletes charts or selects a new portfolio.
       if(Dashboard_Resume_Saved && (ChartID()!=ChartFirst() || !DashboardDialog.DashboardStateExists()))
       {
          Print("Dashboard resume refused: saved state and first chart are required.");
          return INIT_FAILED;
       }
       if(ChartID() != ChartFirst())
       {
        int ret=MessageBox("Dashboard mode must run on the first/oldest chart of the terminal for proper navigation and deployment.\nThis is not the first/oldest chart."+
                           "\n\n""Close all other charts now? This closes every other chart in this MT5, including other GOAT charts.","Close other charts?",MB_YESNO|MB_ICONWARNING|MB_DEFBUTTON2);
        if(ret==IDYES)
        {
         long id = ChartFirst();                      // first chart in terminal
         while(id != -1)                              // <- stop when ChartNext() says -1
         {
            long next = ChartNext(id);                // get next before we kill current
            if(id != ChartID()) ChartClose(id);       // close unwanted window
            id = next;
         }
         ChartRedraw();                               // force GUI refresh
        }
        else {ShowPrompt("Wrong Chart Position"," ","Open Dashboard on the first/oldest chart.",""); Sleep(10000); return(INIT_FAILED); ExpertRemove();}
       }
       if(Dashboard_Resume_Saved)
          resume_dashboard_launch=true;
       else if(DashboardDialog.DashboardStateExists())
       {
        string prompt="A previously deployed dashboard configuration was found for this terminal.\n\n"
                     +"Yes = resume the saved dashboard.\n"
                     +"No = deploy a new dashboard and delete the old configuration.\n"
                     +"Cancel = abort dashboard launch.";
        int resume_ret=MessageBox(prompt,"Dashboard Resume",MB_YESNOCANCEL|MB_ICONQUESTION|MB_DEFBUTTON1);
        if(resume_ret==IDYES)
           resume_dashboard_launch=true;
        else if(resume_ret==IDNO)
        {
           GoatDeleteDashboardBusData();
           DashboardDialog.DeleteDashboardConfig();
           fresh_dashboard_launch=true;
        }
        else
        {
           ShowPrompt("Dashboard Launch Cancelled","","The saved dashboard configuration was left untouched.","");
           Sleep(10000);
           return(INIT_FAILED);
           ExpertRemove();
        }
       }

       int SetsTotal=(resume_dashboard_launch ? DashboardDialog.LoadDashboardConfig() : DashboardDialog.LoadSetFiles());
       if(SetsTotal<=0)
       {
        if(Dashboard_Resume_Saved) Print("Dashboard resume refused: saved configuration could not be loaded.");
        else if(resume_dashboard_launch) Alert("Saved dashboard configuration could not be loaded.");
        else                        Alert("No valid .set files found.");
        return(INIT_FAILED);
       }
       if(!resume_dashboard_launch)
          DashboardDialog.ResetPortfolioTrackingState();
       if(fresh_dashboard_launch) DashboardDialog.DeleteDashboardConfig();
       ChartSetInteger(0, CHART_EVENT_MOUSE_WHEEL, true);
       ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
       if(!DashboardDialog.Create(ChartID(),Key+"_Dashboard",0,SetsTotal,left,top,newWidth,newHeight,(int)usableHeight))
       {Alert("Dashboard GUI creation Failed, please try again."); return INIT_FAILED;}
       GUI_BG_Display();
       GlobalVariableSet("Dashboard_ChartID",(double)ChartID());
       GlobalVariablesFlush();
       Sleep(100); DashboardDialog.Run(); Sleep(100);
       return (INIT_SUCCEEDED);
      }
      }
      else {
      clr_CaptionBack   =C'8,19,32';
      clr_CaptionBorder =C'43,72,96';
      clr_ClientBack    =C'6,10,18';
      clr_ClientBorder  =C'35,51,72';
      clr_RowBack       =C'11,20,32';
      clr_RowBorders    =C'29,43,60';
      clr_Text          =C'231,238,246';
      clr_Buy           =C'27,172,127';
      clr_Sell          =C'218,72,93';
      clr_Null          =C'199,145,49';
      Font_Size         =MathMax(Font_Size,8);
      //--- create application dialog
      int x1=INDENT_HORI,     y1=INDENT_VERT;//CHART_HEIGHT-PANEL_HEIGHT-INDENT_VERT;
      int x2=x1+PANEL_WIDTH,  y2=y1+PANEL_HEIGHT;
      Sleep(100);
      if(MAGIC1==0) {
       // B44 item 9: three tries, then the chart keeps running without its panel (panel_unavailable); it is never removed for it.
       g_GoatPanelUnavailable=!GoatPanelCreate(EA_Name_generated,x1,y1,x2,y2);
       if(!g_GoatPanelUnavailable) {Sleep(100); PanelDialog.Run(); Sleep(100);}
      }
      SetEdit(PanelDialog.m_edit_Info_1,Symbol(),clr_Text,Font_Size,GOAT_UI_INFO_BACK,GOAT_UI_SECTION_BORDER,Font_SubHeader);
      SetEdit(PanelDialog.m_edit_Info_2,Strat,GOAT_UI_MUTED_TEXT,Font_Size,GOAT_UI_INFO_BACK,GOAT_UI_SECTION_BORDER,Font_Text);
      SetEdit(PanelDialog.m_edit_Buy1_1, "BUY SEQUENCE",clr_Text,Font_Size,GOAT_UI_BUY_HEADER,clr_Buy,Font_SubHeader);
      SetEdit(PanelDialog.m_edit_Sell1_1,"SELL SEQUENCE",clr_Text,Font_Size,GOAT_UI_SELL_HEADER,clr_Sell,Font_SubHeader);

      if(!Buy_EN && !FastSpeed_Flag)  {SetEdit(PanelDialog.m_edit_Buy1_2,"Disabled") ;SetEdit(PanelDialog.m_edit_Buy2_1," ");
                                       SetEdit(PanelDialog.m_edit_Buy2_2," ");SetEdit(PanelDialog.m_edit_Buy3_1," ");SetEdit(PanelDialog.m_edit_Buy3_2," ");}
      if(!Sell_EN && !FastSpeed_Flag) {SetEdit(PanelDialog.m_edit_Sell1_2,"Disabled");SetEdit(PanelDialog.m_edit_Sell2_1," ");
                                       SetEdit(PanelDialog.m_edit_Sell2_2," ");SetEdit(PanelDialog.m_edit_Sell3_1," ");SetEdit(PanelDialog.m_edit_Sell3_2," ");}

      SetEdit(PanelDialog.m_edit_Indicators,"  MARKET SIGNALS",GOAT_UI_SECTION_TEXT,Font_Size+1,GOAT_UI_SECTION_BACK,GOAT_UI_SECTION_BORDER,Font_SubHeader);
      SetEdit(PanelDialog.m_edit_Details,"  TRADING DETAILS",GOAT_UI_SECTION_TEXT,Font_Size+1,GOAT_UI_SECTION_BACK,GOAT_UI_SECTION_BORDER,Font_SubHeader);
      if(Mode_Bias!=Bias_Disabled) {SetEdit(PanelDialog.m_edit_Bias,"  GOAT AI INTELLIGENCE",GOAT_UI_AI_TEXT,Font_Size+1,GOAT_UI_AI_BACK,GOAT_UI_AI_BORDER,Font_SubHeader);}
      if(Mode_News!=News_Disabled) {SetEdit(PanelDialog.m_edit_News,"  HIGH IMPACT NEWS",GOAT_UI_SECTION_TEXT,Font_Size+1,GOAT_UI_SECTION_BACK,GOAT_UI_SECTION_BORDER,Font_SubHeader);}
    //SetEdit(PanelDialog.m_edit_Foot_1,"BIIIONIC"); SetEdit(PanelDialog.m_edit_Foot_2,"EA v");
     }
    }
    else if(LicenseKey==401 || LicenseKey==403)
    {
     Print("Stored GOAT user credential was rejected. Starting secure replacement for this MT5 account.");
     if(!GOATDeviceActivationBegin(AccountInfoInteger(ACCOUNT_LOGIN),GOAT_BUILD_ID,true))
        return INIT_FAILED;
     return INIT_SUCCEEDED;
    }
    else if(LicenseKey<0 || LicenseKey>=500)
    {
     Print("GOAT license service is temporarily unavailable. Stored credential was preserved; no reactivation was started.");
     return INIT_FAILED;
    }
    else
    {
     Sleep(20000);
     return INIT_FAILED; ExpertRemove();
    }
    //buy sell edit disabled printing to be here later
   }

   StartingEquity = AccountInfoDouble(ACCOUNT_EQUITY);
//-------------------------------------------------------------------------
   if(Mode_Lots == FixedLots)  Lots = Lots_Input;
   if(Mode_Lots == ScaledLots) Lots = Lots_Input/(AccountInfoDouble(ACCOUNT_EQUITY)/1000);
   if(Mode_Lots == RiskperSeq && Risk<10) {Alert("Initialization Stopped Manually: You have selected Risk per Sequence but your Risk Amount is too low."); return INIT_PARAMETERS_INCORRECT;}
   if(Engine_Mode!=Engine_Single && Mode_Lots == RiskperSeq && Max_Seq_Trades<=1) {Alert("Initialization Failed: Risk per Sequence lot sizing needs at least 2 sequence trades (Max_Seq_Trades)."); return INIT_PARAMETERS_INCORRECT;} // B49b (F6): validate-set refuses the pair (RISK_PER_SEQUENCE_NEEDS_TWO_TRADES); the EA did not, and sized a single trade at about half VOLUME_MAX. B52 (Codex GOAT-EA#296 4502334956): the grid engine only; a single sizes RiskperSeq from its own stop (GoatSingleOpen), as check_risk_sizing exempts it
   if(Sequence_MLPS_Hard_Close && Risk<10.0) {Alert("Initialization Failed: Sequence MLPS hard close requires Risk/MLPS amount of at least 10."); return INIT_PARAMETERS_INCORRECT;}
   if(Mode_Lots_Prog==Lots_Prog_PeakSmart)
   {
    if(Risk<10.0)
    {
     Alert("Initialization Failed: Smart Peak requires Risk/MLPS amount of at least 10.");
     return INIT_PARAMETERS_INCORRECT;
    }
    if(Peak_Smart_Release_PC<0.0 || Peak_Smart_Release_PC>100.0 || Peak_Smart_Max_Close_PC<0.0 || Peak_Smart_Max_Close_PC>100.0)
    {
     Alert("Initialization Failed: Smart Peak inputs must use 0-100 percent ranges.");
     return INIT_PARAMETERS_INCORRECT;
    }
   }
   if(Bias_Exit_Max_Exposure_Adds<-1) {Alert("Initialization Failed: Smart Rescue max positive adds cannot be less than -1."); return INIT_PARAMETERS_INCORRECT;}
   if(Mode_Bias_Exit==BiasExit_SmartRescue)
   {
    if(Mode_Lots!=RiskperSeq || Risk<=0.0)
    {
     Alert("Initialization Failed: Smart Rescue requires Risk per Sequence lot sizing and Risk > 0.");
     return INIT_PARAMETERS_INCORRECT;
    }
   }
//-------------------------------------------------------------------------
   if(Mode_RRR!=RRR_Disabled) // RRR is enabled
   {
    if(RRR<0)                                 {Alert("Initialization Failed: Risk/Reward ratio cannot be negative");                         return INIT_PARAMETERS_INCORRECT;}
    if(RRR==0)                                {Alert("Initialization Failed: Risk/Reward ratio is enabled but RRR=0");                       return INIT_PARAMETERS_INCORRECT;}
    if(Mode_RRR==RRR_SL_TP) // RRR by SL/TP
    {
     if(SL_Pips_!=0) // SL is enabled
     {
      if(TP_Pips_!=0)                         {Alert("Initialization Failed: Risk/Reward mode is SL/TP, but neither TP nor SL is zero");     return INIT_PARAMETERS_INCORRECT;}
      else            {TP_Pips_=SL_Pips_*RRR;  Print("TP Pips are set by TP = Risk/Reward Ratio x SL");}
     }
     else
     {
      if(TP_Pips_!=0) {SL_Pips_=TP_Pips_/RRR;  Print("SL Pips are set by SL = TP / Risk/Reward Ratio");}
      else                                    {Alert("Initialization Failed: Risk/Reward mode is SL/TP, but both TP and SL are zero");       return INIT_PARAMETERS_INCORRECT;}
     }
    }
    else if(Mode_RRR==RRR_SL_LP) // RRR by SL/LP
    {
     if(SL_Pips_!=0) // SL is enabled
     {
      if(LP_Size_!=0)                         {Alert("Initialization Failed: Risk/Reward mode is SL/LP, but neither LP nor SL is zero");     return INIT_PARAMETERS_INCORRECT;}
      else            {LP_Size_=SL_Pips_*RRR;  Print("LP Pips are set by LP = Risk/Reward Ratio x SL");}
     }
     else
     {
      if(LP_Size_!=0) {SL_Pips_=LP_Size_/RRR;  Print("SL Pips are set by SL = LP / Risk/Reward Ratio");}
      else                                    {Alert("Initialization Failed: Risk/Reward mode is SL/LP, but both LP and SL are zero");       return INIT_PARAMETERS_INCORRECT;}
     }
    }
    //if((TP_Pips_>0 && LP_Size_>0 && LP_Size_>=TP_Pips_)||
    //   (TP_Pips_<0 && LP_Size_<0 && LP_Size_<=TP_Pips_)) {Alert("Initialization Failed: LP size is greater than TP size, both enabled");     return INIT_PARAMETERS_INCORRECT;}
   }
   else
   {
    //if(((TP_Pips_>0 && LP_Size_>0 && LP_Size_>=TP_Pips_)||(TP_Pips_<0 && LP_Size_<0 && LP_Size_<=TP_Pips_)) && Lock_Profit_Flexibility==1)
    //                                         {Alert("Initialization Failed: LP size is greater than TP size, both enabled");                 return INIT_PARAMETERS_INCORRECT;}
   }
 //if(Mode_Lots==PercentageRisk&&SL_Pips_==0){Alert("Initialization Failed: Lot Sizing method is SL dependent but SL is set to zero");       return INIT_PARAMETERS_INCORRECT;}
   if(Grid_Size >-0.5 && Grid_Size <0.5)     {Alert("Initialization Failed: Pip Gap Size too small or zero");                                return INIT_PARAMETERS_INCORRECT;}
   if(Grid_Min_ >-0.5 && Grid_Min_ <0.5)     {Print("Grid Min Size too small or zero");                                                      Grid_Min_=-0.5;} // -ve because pips forex!=indices
   if(Grid_Max_ >-1.0 && Grid_Max_ <1.0)     {Print("Grid Max Disabled: Size too small or zero");                                            Grid_Max_=999999;}
   if(LP_Size_  >-1.0 && LP_Size_  <1.0)     {Print("Lock Profit Disabled: Size too small or zero");                                         LP_Size_=0;}
   if(TP_Pips_  >-1.0 && TP_Pips_  <1.0)     {Print("Take Profit Disabled: Size too small or zero");                                         TP_Pips_=0;}
   if(LP_Size_  ==0   && TP_Pips_  ==0)      {Alert("Initialization Failed: Both LP and TP cannot be zero/disabled.");                       return INIT_PARAMETERS_INCORRECT;}
   if(TSL_Size_ >-0.5 && TSL_Size_ <0.5)     {Print("Trailing SL Size too small or zero");                                                   TSL_Size_=-0.5;} // -ve because pips forex!=indices
//-------------------------------------------------------------------------
   ATR_TF = TF2TF(ATR_TF_);
   RSI_TF = TF2TF(RSI_TF_);
   EMA_TF = TF2TF(EMA_TF_);
   ADX_TF = TF2TF(ADX_TF_);
   BB_TF  = TF2TF(BB_TF_);
   MACD_TF= TF2TF(MACD_TF_);
   RSI2_TF= TF2TF(RSI2_TF_);
 /*switch(EMA_Periods)
   {
    case     MA_4_8_60:     EMA1_Period = 4;  EMA2_Period = 8;  EMA3_Period = 60;    break;
    case     MA_8_13_21:    EMA1_Period = 8;  EMA2_Period = 13; EMA3_Period = 21;    break;
    case     MA_9_21_55:    EMA1_Period = 9;  EMA2_Period = 21; EMA3_Period = 55;    break;
    case     MA_10_50_100:  EMA1_Period = 10; EMA2_Period = 50; EMA3_Period = 100;   break;
    case     MA_10_50_200:  EMA1_Period = 10; EMA2_Period = 50; EMA3_Period = 200;   break;
    default:                                                                         break;
   }*/
 //ArrayResize(EMA_Periods,EMA_Count);
   ArrayResize(EMA_handles,EMA_Count);
   ArrayResize(EMAs,EMA_Count);
   ArraySetAsSeries(ATR_Buf      ,true);
   ArraySetAsSeries(RSI_Buf      ,true);
   ArraySetAsSeries(EMA1_Buf     ,true);
   ArraySetAsSeries(EMA2_Buf     ,true);
   ArraySetAsSeries(EMA3_Buf     ,true);
   ArraySetAsSeries(ADX_Main_Buf ,true);
   ArraySetAsSeries(ADX_PLS_Buf  ,true);
   ArraySetAsSeries(ADX_MNS_Buf  ,true);
   ArraySetAsSeries(BB_Hi_Buf    ,true);
   ArraySetAsSeries(BB_Mi_Buf    ,true);
   ArraySetAsSeries(BB_Lo_Buf    ,true);
   ArraySetAsSeries(MACD_Main_Buf,true);
   ArraySetAsSeries(MACD_Sig_Buf ,true);
   ArraySetAsSeries(MACD_Clr_Buf ,true);
   ArraySetAsSeries(RSI2_Buf     ,true);
//-------------------------------------------------------------------------
   if(Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0){
                                    ATR_handle     = iATR(Symbol(),ATR_TF,1);
                                    if(ATR_handle == INVALID_HANDLE) {Print("iATR failed. err=",GetLastError()); return(INIT_FAILED);}
                                    ENUM_MA_METHOD mt;
                                    switch(ATR_Method){
                                       case  SMA: mt=MODE_SMA; break;
                                       case  EMA: mt=MODE_EMA; break;
                                       case  LWMA:mt=MODE_LWMA;break;
                                       default:   mt=MODE_SMA; break;}
                                    ATR_MA_handle  = iMA    (Symbol(),ATR_TF,ATR_Period,0,mt,ATR_handle);}
                                    if(ATR_MA_handle == INVALID_HANDLE) {Print("iMA-on-ATR failed. err=",GetLastError()," ATR_handle=",ATR_handle); return(INIT_FAILED);}
// B50:begin b50-init
   // B50 (A0): the single-trade engine and the New York clock refuse an incoherent SET (each rule is ported to the
   // controller's EA_INIT_RULES), parse NY_Session once, and read ATR in Single mode whatever the grid's size mode.
   g_GoatSingleArmed[0]=true; g_GoatSingleArmed[1]=true; g_GoatEntryBlocked=false; // a live re-init keeps EA globals
   if(Engine_Mode==Engine_Single && Single_SL_ATR<=0.0)     {Alert("Initialization Failed: the single-trade engine needs Single_SL_ATR > 0."); return INIT_PARAMETERS_INCORRECT;}
   if(Single_TP_ATR<0.0 || Single_TP_R<0.0)                 {Alert("Initialization Failed: Single_TP_ATR and Single_TP_R cannot be negative."); return INIT_PARAMETERS_INCORRECT;}
   if(Single_Time_Stop_Bars<0)                              {Alert("Initialization Failed: Single_Time_Stop_Bars cannot be negative."); return INIT_PARAMETERS_INCORRECT;}
   if(Rollover_Block_Minutes<0)                             {Alert("Initialization Failed: Rollover_Block_Minutes cannot be negative."); return INIT_PARAMETERS_INCORRECT;}
   if(Server_UTC_Offset<-12 || Server_UTC_Offset>14)        {Alert("Initialization Failed: Server_UTC_Offset must be between -12 and 14."); return INIT_PARAMETERS_INCORRECT;}
   if(Clock_Mode==Clock_NewYork && Server_Clock_Model!=ServerClock_NYClose && MQLInfoInteger(MQL_TESTER) && TimeCurrent()<D'2007.03.11') {Alert("Initialization Failed: the New York clock with a fixed or EU DST server model needs a test start on or after 2007.03.11 (the US DST rules it applies)."); return INIT_PARAMETERS_INCORRECT;} // GOAT-EA#273 P3
   if(Engine_Mode==Engine_Single && Mode_Bias_Exit==BiasExit_SmartRescue) {Alert("Initialization Failed: Smart Rescue cannot run with the single-trade engine (it would move the single's stop to rescue levels)."); return INIT_PARAMETERS_INCORRECT;}
   {
    // NY_Session is HH:MM-HH:MM (hours 0-23, two-digit minutes); start>end crosses midnight; start==end is refused.
    string b50_parts[],b50_hm[]; int b50_minutes[2]={-1,-1};
    if(StringSplit(NY_Session,'-',b50_parts)==2)
       for(int b50_i=0;b50_i<2;b50_i++)
          if(StringSplit(b50_parts[b50_i],':',b50_hm)==2 && StringLen(b50_hm[0])>=1 && StringLen(b50_hm[0])<=2 && StringLen(b50_hm[1])==2)
            {
             long b50_h=StringToInteger(b50_hm[0]),b50_m=StringToInteger(b50_hm[1]);
             if(IntegerToString(b50_h,StringLen(b50_hm[0]),'0')==b50_hm[0] && IntegerToString(b50_m,2,'0')==b50_hm[1]
                && b50_h>=0 && b50_h<=23 && b50_m>=0 && b50_m<=59) b50_minutes[b50_i]=(int)(b50_h*60+b50_m);
            }
    if(b50_minutes[0]<0 || b50_minutes[1]<0 || b50_minutes[0]==b50_minutes[1]) {Alert("Initialization Failed: NY_Session must be HH:MM-HH:MM with different start and end times."); return INIT_PARAMETERS_INCORRECT;}
    g_GoatNYStartMin=b50_minutes[0]; g_GoatNYEndMin=b50_minutes[1];
   }
   if(Engine_Mode==Engine_Single && GoatSingleTesterContext() && AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING) {Alert("Initialization Failed: the single-trade engine needs a hedging account (netting is not supported)."); return INIT_FAILED;} // B51 (section 8.4): an unread account answers 0, netting, so a live chart checks it in GoatSingleAccountWatch, on a settled read
   if((Engine_Mode==Engine_Single || BRK_Start_Seq) && !(Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0)) // the grid's ATR gate above did not create the handles; B57 (brk-start-seq, spec 3.3, ruling Q6): a breakout sequence's buffer reads them with pip-only sizes too
     {
      ATR_handle = iATR(Symbol(),ATR_TF,1);
      if(ATR_handle == INVALID_HANDLE) {Print("iATR failed (single-trade engine). err=",GetLastError()); return(INIT_FAILED);}
      ENUM_MA_METHOD b50_mt=MODE_SMA;
      switch(ATR_Method){
         case  SMA: b50_mt=MODE_SMA; break;
         case  EMA: b50_mt=MODE_EMA; break;
         case  LWMA:b50_mt=MODE_LWMA;break;
         default:   b50_mt=MODE_SMA; break;}
      ATR_MA_handle = iMA(Symbol(),ATR_TF,ATR_Period,0,b50_mt,ATR_handle);
      if(ATR_MA_handle == INVALID_HANDLE) {Print("iMA-on-ATR failed (single-trade engine). err=",GetLastError()," ATR_handle=",ATR_handle); return(INIT_FAILED);}
     }
// B50:end b50-init
// B51:begin b51-init
   // B51 (beta-1a): the random-direction benchmark runs only with the single-trade engine, only in the strategy tester
   // (a coin-flip side never trades a live chart), only with a non-negative seed, both directions open and the flat-only
   // eligibility; Single_Flat_Only only with the single-trade engine.
   g_GoatRandomEpisodeBar[0]=g_GoatRandomEpisodeBar[1]=0; g_GoatRandomOrdinalBar[0]=g_GoatRandomOrdinalBar[1]=0; g_GoatRandomOrdinal[0]=g_GoatRandomOrdinal[1]=0; g_GoatRandomSignal[0]=OP_BUY; g_GoatRandomSignal[1]=OP_SELL; // a live re-init keeps EA globals
   if(Random_Direction && Engine_Mode!=Engine_Single)   {Alert("Initialization Failed: Random_Direction needs the single-trade engine (Engine_Mode=Engine_Single)."); return INIT_PARAMETERS_INCORRECT;}
   if(Random_Seed<0)                                    {Alert("Initialization Failed: Random_Seed cannot be negative."); return INIT_PARAMETERS_INCORRECT;}
   if(Random_Direction && Mode_Trade!=Long_and_Short)   {Alert("Initialization Failed: Random_Direction needs Mode_Trade=Long_and_Short (a coin flip needs both sides)."); return INIT_PARAMETERS_INCORRECT;}
   if(Random_Direction && !Single_Flat_Only)            {Alert("Initialization Failed: Random_Direction needs Single_Flat_Only=true (the same eligibility for both arms)."); return INIT_PARAMETERS_INCORRECT;}
   if(Single_Flat_Only && Engine_Mode!=Engine_Single)   {Alert("Initialization Failed: Single_Flat_Only needs the single-trade engine (Engine_Mode=Engine_Single)."); return INIT_PARAMETERS_INCORRECT;}
   if(Random_Direction && !MQLInfoInteger(MQL_TESTER))  {Alert("Initialization Failed: Random_Direction is a strategy-tester benchmark; it never trades a live chart."); return INIT_FAILED;}
   if(Single_BE_ATR<0.0 || Single_Trail_Start_ATR<0.0 || Single_Trail_ATR<0.0) {Alert("Initialization Failed: Single_BE_ATR, Single_Trail_Start_ATR and Single_Trail_ATR cannot be negative."); return INIT_PARAMETERS_INCORRECT;} // B51 (beta-1b)
   if(Single_Trail_Start_ATR>0.0 && !(Single_Trail_ATR>0.0)) {Alert("Initialization Failed: Single_Trail_Start_ATR needs Single_Trail_ATR > 0 (a trailing start without a distance)."); return INIT_PARAMETERS_INCORRECT;} // B51 (beta-1b)
   if(Engine_Mode!=Engine_Single && (Single_BE_ATR>0.0 || Single_Trail_Start_ATR>0.0 || Single_Trail_ATR>0.0)) {Alert("Initialization Failed: Single_BE_ATR, Single_Trail_Start_ATR and Single_Trail_ATR need the single-trade engine (Engine_Mode=Engine_Single)."); return INIT_PARAMETERS_INCORRECT;} // B51 (beta-1b)
   if(Single_Partial_ATR<0.0 || Single_Partial_Fraction<0.0) {Alert("Initialization Failed: Single_Partial_ATR and Single_Partial_Fraction cannot be negative."); return INIT_PARAMETERS_INCORRECT;} // B51 (section 8.3)
   if(Single_Partial_Fraction>=1.0) {Alert("Initialization Failed: Single_Partial_Fraction must be below 1 (closing it all is not a partial close)."); return INIT_PARAMETERS_INCORRECT;} // B51 (section 8.3)
   if((Single_Partial_ATR>0.0)!=(Single_Partial_Fraction>0.0)) {Alert("Initialization Failed: Single_Partial_ATR and Single_Partial_Fraction need each other (a trigger and a fraction)."); return INIT_PARAMETERS_INCORRECT;} // B51 (section 8.3)
   if(Single_Partial_BE && !(Single_Partial_ATR>0.0)) {Alert("Initialization Failed: Single_Partial_BE needs Single_Partial_ATR > 0 (no partial close, nothing to move the stop on)."); return INIT_PARAMETERS_INCORRECT;} // B51 (section 8.3)
   if(Engine_Mode!=Engine_Single && Single_Partial_ATR>0.0) {Alert("Initialization Failed: Single_Partial_ATR, Single_Partial_Fraction and Single_Partial_BE need the single-trade engine (Engine_Mode=Engine_Single)."); return INIT_PARAMETERS_INCORRECT;} // B51 (section 8.3)
   if(Single_Partial_ATR>0.0 && Ledger_Mode!=Ledger_PositionJoin) {Alert("Initialization Failed: Single_Partial_ATR needs Ledger_Mode=Ledger_PositionJoin (Ledger_Legacy would drop the partial's profit from the sequence)."); return INIT_PARAMETERS_INCORRECT;} // B51 (section 8.3)
   // B51 (section 8.4): a positively read non-demo is refused and no input overrides it. Anything else on a live chart stays
   // loaded, so a running single keeps its exits, and opens nothing until GoatSingleAccountWatch has seen the account settle.
   g_GoatSingleAccountPending=false; g_GoatSingleAccountRemoved=false; g_GoatSingleDemoSinceMs=0; // a live re-init keeps EA globals
   if(Engine_Mode==Engine_Single)
     {
      string b51_account_why="";
      int    b51_account=GoatSingleAccountState(b51_account_why);
      if(b51_account==GOAT_ACCOUNT_NOT_DEMO) {Alert("Initialization Failed: the single-trade engine runs only in the strategy tester or on a broker-verified demo account ("+b51_account_why+")."); return INIT_FAILED;}
      if(!GoatSingleTesterContext())
        {
         g_GoatSingleAccountPending=true;
         if(b51_account==GOAT_ACCOUNT_DEMO_OK) {g_GoatSingleDemoSinceMs=GetTickCount64(); g_GoatSingleDemoLogin=AccountInfoInteger(ACCOUNT_LOGIN);}
         Print("Single-trade engine: no single opens until the account has settled as a demo (",(b51_account_why!="" ? b51_account_why : "settling"),"); open positions keep their exits.");
        }
     }
// B51:end b51-init
   if(Clock_Mode==Clock_NewYork && !MQLInfoInteger(MQL_TESTER)) {Alert("Initialization Failed: the New York clock is tester-only in this build (its day end, Friday close and no-tick exits are not yet integrated with B49b's live protections); use Clock_Server on a live chart."); return INIT_FAILED;} // B52 (review P1): must be tested before live use
   if(Random_Direction && Gate_Recheck==Gate_AtFirstOrder) {Alert("Initialization Failed: Random_Direction cannot run with Gate_Recheck=Gate_AtFirstOrder (the first-order gate reads the signal's side; the draw can pick the other)."); return INIT_PARAMETERS_INCORRECT;} // B52 (review P3)
// B54:begin b54-init
   // B54 (docs/b54/BREAKOUT_ENTRIES_SPEC.md 4.6): the breakout entries refuse an incoherent SET. A rule that reads input
   // values only is ported to the controller's EA_INIT_RULES (a test start rule to TESTER_INIT_RULES); one that reads the
   // chart's timeframe or the live chart is NOT_PORTED. A family's ranges (3.1, 4.1) apply while its mode is on. Lim (4.1,
   // 4.4) is 1020 (17:00 NY) under ORB_Clock_NewYork, 1260 (21:00 London) under ORB_Clock_London; each input is bounded before
   // a sum reads it (a 32-bit int wraps; Claude-Mac 6764975563). ORB_TF_ names its minutes (TF_M1=1 ... TF_H1=60).
   if(BRK_Mode!=BRK_Disabled && Engine_Mode!=Engine_Single && !BRK_Start_Seq) {Alert("Initialization Failed: BRK_Mode needs the single-trade engine (Engine_Mode=Engine_Single)."); return INIT_PARAMETERS_INCORRECT;} // B55 (spec 3.7): unless the break starts a sequence (BRK_Start_Seq; b55-init below)
   if(ORB_Mode!=ORB_Disabled && Engine_Mode!=Engine_Single) {Alert("Initialization Failed: ORB_Mode needs the single-trade engine (Engine_Mode=Engine_Single)."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Mode!=BRK_Disabled && ORB_Mode!=ORB_Disabled)     {Alert("Initialization Failed: BRK_Mode and ORB_Mode cannot both be on (one breakout family per SET)."); return INIT_PARAMETERS_INCORRECT;} // ruling 15
   if(BRK_Mode==BRK_NBar && (BRK_Bars<2 || BRK_Bars>500))   {Alert("Initialization Failed: BRK_Bars must be between 2 and 500 with BRK_Mode=BRK_NBar."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Mode!=BRK_Disabled && (BRK_Buffer_ATR<0.0 || BRK_Buffer_ATR>5.0)) {Alert("Initialization Failed: BRK_Buffer_ATR must be between 0 and 5."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Mode==BRK_PriorDay && BRK_TF_==TF_D1)             {Alert("Initialization Failed: BRK_Mode=BRK_PriorDay needs a trigger timeframe below D1 (BRK_TF_=TF_D1 is the prior day's own timeframe)."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Mode==BRK_PriorDay && BRK_TF_==TF_Cur && PeriodSeconds(PERIOD_CURRENT)>=PeriodSeconds(PERIOD_D1)) {Alert("Initialization Failed: BRK_Mode=BRK_PriorDay with BRK_TF_=TF_Cur needs a chart timeframe below D1."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Mode!=BRK_Disabled && Signal_Sample_Period==M_Current && PeriodSeconds(TF2TF(BRK_TF_))<PeriodSeconds(PERIOD_CURRENT)) {Alert("Initialization Failed: Signal_Sample_Period=M_Current checks once per chart bar, so a BRK_TF_ shorter than the chart's would skip trigger bars."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && ORB_TF_!=TF_M1 && ORB_TF_!=TF_M5 && ORB_TF_!=TF_M15 && ORB_TF_!=TF_H1) {Alert("Initialization Failed: ORB_TF_ must be TF_M1, TF_M5, TF_M15 or TF_H1 (the range is counted in its minutes)."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && (ORB_Start_Minute<0 || ORB_Start_Minute>(ORB_Clock==ORB_Clock_London ? 1260 : 1020)-5 || ORB_Start_Minute%((int)ORB_TF_)!=0)) {Alert("Initialization Failed: ORB_Start_Minute must be between 0 and Lim-5 (Lim is 1020 under ORB_Clock_NewYork, 1260 under ORB_Clock_London) and a multiple of ORB_TF_'s minutes."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && (ORB_Range_Minutes<5 || ORB_Range_Minutes>240 || ORB_Range_Minutes%((int)ORB_TF_)!=0 || ORB_Start_Minute+ORB_Range_Minutes>=(ORB_Clock==ORB_Clock_London ? 1260 : 1020))) {Alert("Initialization Failed: ORB_Range_Minutes must be between 5 and 240, a multiple of ORB_TF_'s minutes, and end before Lim (ORB_Start_Minute+ORB_Range_Minutes < Lim)."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && (ORB_Entry_Minutes<0 || ORB_Entry_Minutes>(ORB_Clock==ORB_Clock_London ? 1260 : 1020) || ORB_Start_Minute+ORB_Range_Minutes+ORB_Entry_Minutes>(ORB_Clock==ORB_Clock_London ? 1260 : 1020))) {Alert("Initialization Failed: ORB_Entry_Minutes must be between 0 and Lim, and the entry window must end by Lim (ORB_Start_Minute+ORB_Range_Minutes+ORB_Entry_Minutes <= Lim)."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && (ORB_Buffer_ATR<0.0 || ORB_Buffer_ATR>5.0)) {Alert("Initialization Failed: ORB_Buffer_ATR must be between 0 and 5."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && (ORB_Min_Range_ATR<0.0 || ORB_Max_Range_ATR<0.0)) {Alert("Initialization Failed: ORB_Min_Range_ATR and ORB_Max_Range_ATR cannot be negative (0 = off)."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && ORB_Min_Range_ATR>0.0 && ORB_Max_Range_ATR>0.0 && ORB_Max_Range_ATR<=ORB_Min_Range_ATR) {Alert("Initialization Failed: ORB_Max_Range_ATR must be above ORB_Min_Range_ATR when both are on."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && Signal_Sample_Period==M_Current && PeriodSeconds(TF2TF(ORB_TF_))<PeriodSeconds(PERIOD_CURRENT)) {Alert("Initialization Failed: Signal_Sample_Period=M_Current checks once per chart bar, so an ORB_TF_ shorter than the chart's would skip trigger bars."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && ORB_Clock==ORB_Clock_NewYork && Server_Clock_Model!=ServerClock_NYClose && MQLInfoInteger(MQL_TESTER) && TimeCurrent()<D'2007.03.11') {Alert("Initialization Failed: ORB_Clock_NewYork with a fixed or EU DST server model needs a test start on or after 2007.03.11 (the US DST rules it applies)."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && ORB_Clock==ORB_Clock_London && MQLInfoInteger(MQL_TESTER) && TimeCurrent()<D'2007.03.11') {Alert("Initialization Failed: ORB_Clock_London needs a test start on or after 2007.03.11 under every server model (its UTC comes through the 2007 US DST rules)."); return INIT_PARAMETERS_INCORRECT;}
   if(ORB_Mode!=ORB_Disabled && !MQLInfoInteger(MQL_TESTER)) {Alert("Initialization Failed: ORB_Mode is tester-only in B54 (ruling 7); use ORB_Disabled on a live chart."); return INIT_FAILED;}
// B54:end b54-init
// B55:begin b55-init
   // B55 (docs/b55/BREAKOUT_SEQUENCE_SPEC.md 3.7; Claude-Mac goatai#2750 6789761790): BRK_Start_Seq lets breakout A start a
   // grid sequence, so line 5128 above now guards only a SET that does not ask for one, with B54's alert and code. A rule
   // that reads input values only is ported to the controller's EA_INIT_RULES; the live-chart rule is NOT_PORTED. ORB needs
   // no rule here: the switch needs BRK_Mode on, and BRK_Mode with ORB_Mode is refused above (5130).
   if(BRK_Start_Seq && BRK_Mode==BRK_Disabled)              {Alert("Initialization Failed: BRK_Start_Seq needs a breakout mode (BRK_Mode=BRK_NBar or BRK_PriorDay)."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Start_Seq && Engine_Mode==Engine_Single)          {Alert("Initialization Failed: BRK_Start_Seq needs the grid engine (Engine_Mode=Engine_Grid)."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Start_Seq && (Delay_Trade!=0 || Delay_Trade_Live!=0)) {Alert("Initialization Failed: BRK_Start_Seq needs Delay_Trade=0 and Delay_Trade_Live=0 (the break opens the sequence's first position)."); return INIT_PARAMETERS_INCORRECT;}
   if(BRK_Start_Seq && !MQLInfoInteger(MQL_TESTER))         {Alert("Initialization Failed: BRK_Start_Seq is tester-only in B55; use BRK_Start_Seq=false on a live chart."); return INIT_FAILED;}
// B57:begin brk-start-seq
   GoatBrkSeqReset(); // B57 (spec 3.5 item 1, 3.7): PR A builds the start path, so the not-built refusal is gone; the re-entry key and the evidence globals start empty (a live re-init keeps EA globals)
// B57:end brk-start-seq
// B55:end b55-init
// B54:begin brk-init
   // B54 (ruling on GOAT-EA#303, condition 3): every BRK_Mode and ORB_Mode value now has its signal term, so no not-built
   // refusal is left (PR A removed BRK_NBar's and BRK_PriorDay's, PR B ORB_Breakout's; scripts/test_b54_init.cjs reads the terms).
   GoatBrkLatchRebuild(); // B54 (spec 3.5, ruling 13): BRK_Sig, the day and the PriorDay latch, from deal history (a live re-init keeps EA globals)
   GoatOrbLatchRebuild(); // B54 (spec 4.4-4.5, ruling 13): the ORB clock's evidence line; ORB_Sig, T and the T latch, from deal history
// B54:end brk-init
   if(RSI_Mode != RSI_Disabled)     RSI_handle     = iRSI   (Symbol(),RSI_TF,RSI_Period,RSI_Price);
   if(EMA_Mode != Trade_Disabled)  {for(int i=0;i<EMA_Count;i++)
                                  //EMA2_handle    = iMA    (Symbol(),EMA_TF,EMA2_Period,0,EMA_Method,EMA_Price);
                                    EMA_handles[i] = iMA    (Symbol(),EMA_TF,(int)(((double)EMA_Period)*MathPow(EMA_Exponent,i)),0,EMA_Method,EMA_Price);}
   if(ADX_Mode != Trade_Disabled)   ADX_handle     = iADX   (Symbol(),ADX_TF,ADX_Period);
   if(BB_Mode  != BB_Disabled)      BB_handle      = iBands (Symbol(),BB_TF,BB_Period,0,BB_Deviation,BB_Price);
   if(MACD_Mode!= Trade_Disabled) //MACD_handle    = iMACD  (Symbol(),MACD_TF,          MACD_Fast,MACD_Slow,MACD_Signal,MACD_Price);
                                    MACD_handle    = iCustom(Symbol(),MACD_TF,MACD_Path,MACD_Fast,MACD_Slow,MACD_Signal,0,MACD_Price,100,MACD_Deviations,MACD_Mode_Trend);
   if(RSI2_Mode!= RSI_Disabled)     RSI2_handle    = iRSI   (Symbol(),RSI2_TF,RSI2_Period,RSI2_Price);
// B49b:begin signal-handles
// B49b (F7 SIG-01): every enabled signal indicator's handle is checked, as ATR's already is. B49a went on with an invalid
// handle: CopyBuffer then fails, the empty buffer is indexed, and MT5 removes the EA (with positions possibly open).
   if(RSI_Mode != RSI_Disabled && RSI_handle == INVALID_HANDLE) {Print("iRSI failed. err=",GetLastError()); return(INIT_FAILED);}
   if(EMA_Mode != Trade_Disabled) for(int i=0;i<EMA_Count;i++) if(EMA_handles[i] == INVALID_HANDLE) {Print("iMA (EMA ",i+1,") failed. err=",GetLastError()); return(INIT_FAILED);}
   if(ADX_Mode != Trade_Disabled && ADX_handle == INVALID_HANDLE) {Print("iADX failed. err=",GetLastError()); return(INIT_FAILED);}
   if(BB_Mode  != BB_Disabled && BB_handle == INVALID_HANDLE) {Print("iBands failed. err=",GetLastError()); return(INIT_FAILED);}
   if(MACD_Mode!= Trade_Disabled && MACD_handle == INVALID_HANDLE) {Print("iCustom MACD failed. err=",GetLastError()," path=",MACD_Path); return(INIT_FAILED);}
   if(RSI2_Mode!= RSI_Disabled && RSI2_handle == INVALID_HANDLE) {Print("iRSI (RSI2) failed. err=",GetLastError()); return(INIT_FAILED);}
// B49b:end signal-handles
   if(GoatChartHeadless() && !MQLInfoInteger(MQL_TESTER)) GoatWarmHandles(); else ArrayResize(g_GoatWarmSource,0); // B58 warm: on a live headless chart the first copy of every handle the roots read is paid here, not in OnTick/OnTimer (GOAT-EA#396 PR 3); elsewhere no cache is bound, so the next live headless init frees every one (GoatWarmBind)
//-------------------------------------------------------------------------
   RSI_Sig=EMA_Sig=ADX_Sig=BB_Sig=MACD_Sig=RSI2_Sig=OP_NULL;
//-------------------------------------------------------------------------
   ArraySetAsSeries(DDs,false);        ArrayResize(DDs,99);        ArrayInitialize(DDs,0.0);
   ArraySetAsSeries(DDs_PC,false);     ArrayResize(DDs_PC,99);     ArrayInitialize(DDs_PC,0.0);
   ArraySetAsSeries(DDs_Actual,false); ArrayResize(DDs_Actual,99); ArrayInitialize(DDs_Actual,0.0);

   ArrayResize(Sequence_Profits,0);    ArrayResize(Position_Durations,0);
//-------------------------------------------------------------------------
   if(MAGIC1==0)
   {
    if(Mode_News!=News_Disabled) News.Init(Key);
    if(Mode_Bias!=Bias_Disabled && Bias_Protocol==BiasProtocol_LegacyRecorded) Bias.Init(Key);
    MathSrand(GetTickCount());//*TimeLocal());
  //randPF=(double)(MathRand()%1000)/1000.0;             // 0‥0.999
    randA =(double)(GetTickCount()%1000)/1000;
    long restored_magic=0;
    bool restored_magic_found=GoatFindMagicByCid(Symbol(),ChartID(),restored_magic);
    if(restored_magic_found)
       MAGIC1=(int)restored_magic;
     // B44: a new live child's magic comes from its chart id, unique among this terminal's CID records
     // (GoatDeriveChildMagic, never 0). The tester keeps its per-run random magic (the export CSV name carries it).
     if(MAGIC1==0 && !MQLInfoInteger(MQL_TESTER)) MAGIC1 = GoatDeriveChildMagic(ChartID(),GoatChildMagicSalt());
     // B44 item 10: nothing is seeded from a window handle any more (ChartWindowsHandle(0) gave 0 under load, MT5 error
     // 4102). This fallback is reached only in the tester (live always derives above); MAGIC2 was never read.
     if(MAGIC1==0) MAGIC1 = MathRand()+9;
     if(GlobalVariableCheck(GoatPortfolioGVName("DashboardPolicyPaused")))
        DashboardPortfolioPaused=(GlobalVariableGet(GoatPortfolioGVName("DashboardPolicyPaused"))>0.5);
     string trade_mask_key=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_TRADE_MASK);
     if(GlobalVariableCheck(trade_mask_key))
     {
        int trade_mask=((int)GlobalVariableGet(trade_mask_key))&(GOAT_DASH_TRADE_ALLOW_BUY|GOAT_DASH_TRADE_ALLOW_SELL);
        DashboardTradeAllowBuy=((trade_mask&GOAT_DASH_TRADE_ALLOW_BUY)!=0);
        DashboardTradeAllowSell=((trade_mask&GOAT_DASH_TRADE_ALLOW_SELL)!=0);
     }
     string exposure_mode_key=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_EXPOSURE_MODE);
     if(GlobalVariableCheck(exposure_mode_key))
        DashboardExposurePolicyMode=DashboardNormalizeExposurePolicyMode((int)GlobalVariableGet(exposure_mode_key));
     else if(GlobalVariableCheck(GoatPortfolioGVName("DashboardExposurePolicyMode")))
        DashboardExposurePolicyMode=DashboardNormalizeExposurePolicyMode((int)GlobalVariableGet(GoatPortfolioGVName("DashboardExposurePolicyMode")));
     GoatDashSeedFinalAck(); // B55 (GOAT-EA#328): a stored command this chart already finished is neither acknowledged nor applied again (the policy above is restored from its own variables)
                                  Seq_Buy.Init(OP_BUY,false);        Seq_Sell.Init(OP_SELL,false);
     GoatLedgerOwnerReset(); // B49a (F2): owners are cached per MAGIC1 (a live re-init may restore another)
     g_GoatStateRestored=false; // B52 (second read P3): OnInit's own adoptions restore nothing late; GoatStateRestore, next, restores them and marks the pass (a re-init that skips this block keeps it)
     Seq_Buy.AdoptOpenPositions(); Seq_Sell.AdoptOpenPositions(); // B49a (F1-lite): a restart adopts its open baskets, manage-only (live charts only)
     GoatStateRestore(); // B49b (F1): the state file's retrace/rescue/trailing/deferred-close sections for the matched baskets; its day section waits for the first tick
     if(MathAbs(Delay_Trade)>0) {Seq_Buy_Virtual.Init(OP_BUY,true); Seq_Sell_Virtual.Init(OP_SELL,true);}
     DashboardBusRebuildClosedStats();
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_CID),(double)GoatTruncateCidValue(ChartID()));
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_PAUSED),(DashboardPortfolioPaused ? 1.0 : 0.0));
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_TRADE_MASK),(double)DashboardTradePermissionMask());
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_EXPOSURE_MODE),(double)DashboardNormalizeExposurePolicyMode(DashboardExposurePolicyMode));
     if(GlobalVariableCheck("Dashboard_ChartID") && !restored_magic_found)
     {
        GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_MAGIC),(double)MAGIC1);
        DashboardBusSendStatus("Deploying");
     }
    GlobalVariablesFlush();
   }
   int manage_only_init=GoatManageOnlyAfterAdopt(); // B49b (F1): -1 = init goes on (manage-only announced when a basket is held)
   if(manage_only_init==INIT_FAILED) return INIT_FAILED; // B49b (F1): a refused licence or an expired build with nothing open keeps B49a's INIT_FAILED
   if(manage_only_init==INIT_SUCCEEDED) return INIT_SUCCEEDED; // B49b (F1): a rejected credential with nothing open keeps B49a's secure replacement
//-------------------------------------------------------------------------
 //if(Mode_Operation==Operation_Export)
   if(Mode=="EXPORT")
   {
    if(MQLInfoInteger(MQL_OPTIMIZATION)||MQLInfoInteger(MQL_FORWARD)) {Print("Exporting CSV/SET is not allowed in Optimization mode: Initialization Failed."); return INIT_PARAMETERS_INCORRECT;}
    if(!GoatSeqClaimAttempt()) {Print("Sequence export attempt already exists or has an invalid identity; preserved without overwrite.");return INIT_FAILED;}
    //if(MQLInfoInteger(MQL_TESTER)) Date_Start = TimeToString(TimeCurrent(),TIME_DATE);
    Date_Start = TimeToString(TimeCurrent(),TIME_DATE);
    if(dt_Back_OOS!=0) dt_BOOS_end = dt_Back_OOS;

    string exportRoot="TEMP\\"+EA_Name+"-"+Server;
    FileCSV_Name=exportRoot+"\\"+Strat+"\\"+Symbol()+"\\CSV+SET\\"+EA_Name+" "+Symbol()+","+TFToString(Period());
    if(GoatSeqSafeId(Sequence_Export_Id)) FileCSV_Name=GoatSeqAttemptRoot(Sequence_Export_Id)+"\\"+EA_Name+" "+Symbol()+","+TFToString(Period());
    if(Sequence_Export_Enabled && !GoatSeqPathFits(FileCSV_Name+"_"+(string)MAGIC1+".csv")) {Print("Sequence export temporary path exceeds native MT5 limit");return INIT_FAILED;}
    FileCSV_handle = FileOpen(FileCSV_Name+"_"+(string)MAGIC1+".csv",FILE_COMMON|FILE_CSV|FILE_WRITE,"\t");
    if(FileCSV_handle == INVALID_HANDLE)
    {
     Print("Failed to open/create the CSV file. Check folder permissions or path. ",GetLastError());
     return INIT_FAILED;
    }
    FileWrite(FileCSV_handle,"<DATE>","<BALANCE>","<EQUITY>","<DEPOSIT LOAD>");
   }
//-------------------------------------------------------------------------
   if(!FastSpeed_Flag)
   {
    /*&& Mode_Operation!=Operation_None)*/ AllDisplaySettings();
    //if(NEWS_FILTER && DRAW_NEWS_CHART && READ_NEWS(NEWS_TABLE) && ArraySize(NEWS_TABLE)>0) DRAW_NEWS(NEWS_TABLE);
    //TIME_CORRECTION = ((int(TimeCurrent() - TimeGMT()) + 1800) / 3600);
   }
   if(MQLInfoInteger(MQL_VISUAL_MODE)) {AllDisplaySettings(); FastSpeed_Flag=false;}
//-------------------------------------------------------------------------
   //if(Mode_Operation!=Operation_Batch) return INIT_PARAMETERS_INCORRECT;
   if(!test_context && !GoatWindowInit()) return INIT_FAILED;
   GoatTraceInit(); // Evidence failure never changes trading decisions.
   g_GoatSingleInitTick=true;  // B51 (section 8.3): this tick is OnInit's own, on quotes that may be cached
   OnTick(); Sleep(50);
   g_GoatSingleInitTick=false; // B51 (section 8.3)
   GoatNoTickForget(); // B49b (F4): OnInit's own OnTick() call is not a tick
   g_GoatFeedInitDone=true; // B49b (LAG-A)
   ChartRedraw(); Sleep(50);
   return (INIT_SUCCEEDED);
  }
// B57:begin handle-reset
//----------------------------------------------------------------------------------------------------------------------------------------------------
// GOAT-EA#361: close a global file handle only while it is valid, and always forget it. A closed handle that keeps its number
// is reused by MT5 for the next FileOpen; OnTesterDeinit's "close if not INVALID" then closed the seed-farming XML that had taken
// FileTester_handle's freed number (OnTesterInit opened and closed it under Opti_PF_MRFp / Opti_PF_MRF_SRp, the default), so a
// seed that ended below its frame target was renamed without </Table></Worksheet></Workbook> (hunt-banker-ws2b-seed-1126).
void GoatFileCloseReset(int &handle)
  {
   if(handle!=INVALID_HANDLE) FileClose(handle);
   handle=INVALID_HANDLE;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B57:end handle-reset
void OnDeinit(const int reason)
  {
   if(g_dw_file!=INVALID_HANDLE) {FileClose(g_dw_file);g_dw_file=INVALID_HANDLE;}
   GoatTraceClose(reason);
   GoatDirectionGuardDeinit();
   GoatLiveStampClear(reason); // B58 chart-reads: the stamp goes when the EA leaves the chart
   Seq_Buy.PersistFlush(true); Seq_Sell.PersistFlush(true); // B49a (F1-lite): the restart record is current when the chart stops
   GoatStateFlush(true); // B49b (F1): and the state file
   if(g_GoatStudioReadOnlyMonitor)
   {GOATDeviceActivationWithdrawCode();TesterDialog.Destroy(reason);EventKillTimer();return;}
   Print("================"+Server+"-"+EA_Name+" ("+Symbol()+") Deinit Start"+"================");
   if(GOATDeviceActivationOnly())
     {
      EventKillTimer();
      HidePrompt();
      GOATDeviceActivationScrub();
      Print("GOAT activation-only session closed safely.");
      return;
     }
   if(reason!=REASON_PARAMETERS && reason!=REASON_TEMPLATE && reason!=REASON_CHARTCHANGE)
   {
      if(Mode_Operation!=Operation_Batch && Mode_Operation!=Operation_Dash)
      {
         DashboardBusSendStatus("Offline");
         GlobalVariablesFlush();
      }
      if(Mode_Operation==Operation_Dash)
      {
         if(reason==REASON_REMOVE)
         {
            DashboardDialog.DeleteDashboardConfig();
            GoatDeleteDashboardBusData();
         }
         GlobalVariableDel("Dashboard_ChartID");
         ChartSetInteger(0,CHART_MOUSE_SCROLL,true);
      }
      if(!MQLInfoInteger(MQL_VISUAL_MODE))
      {
       if(ObjectFind(0,"RectLabel") >= 0) RectLabelDelete(0,"RectLabel");

       for(int i=1; i<=30; i++)
       {
        string OBJ_NAME = IntegerToString(i,2,'0'); if(ObjectFind(0,OBJ_NAME) >= 0) ObjectDelete(0,OBJ_NAME);
               OBJ_NAME = IntegerToString(i,3,'0'); if(ObjectFind(0,OBJ_NAME) >= 0) ObjectDelete(0,OBJ_NAME);
       }
      }
      int obj=ObjectsTotal(0)-1;
      for(int i=obj; i>=0; i--)
      {
       string name=ObjectName(0,i);
       if(StringFind(name,Key,0)>=0) ObjectDelete(0,name);
      }
      Comment("");
      GoatFileCloseReset(FileCSV_handle);   // B57 (GOAT-EA#361)
      GoatFileCloseReset(FileSET_handle);   // B57 (GOAT-EA#361)
      HidePrompt();
      EA_LOGO.BmpArrayFree();
      ObjectDelete(0,"GOAT_Panel_Logo");
      GOAT_PANEL_LOGO_READY=false;
      PANEL_LOGO.BmpArrayFree();
   //--- destroy dialogs
           if(Mode_Operation==Operation_Batch) TesterDialog.Destroy(reason);
      else if(Mode_Operation==Operation_Dash)  DashboardDialog.Destroy(reason);
      else                                     PanelDialog.Destroy(reason);
      EventKillTimer();
   }
   else Print("================"+Server+"-"+EA_Name+" ("+Symbol()+") Deinit Skipped"+"================");
   string desc="",temp="";
 //temp="--------------------------------------------------------------------------------------------------------"; Print(temp); desc+="; "+temp+"\n";
   temp=MQLInfoString(MQL_PROGRAM_NAME)+" "+Symbol()+",M"+(string)Period(); Print(temp); desc+="; "+temp+"\n";

   temp="Days="  +(string)days                 +" Weeks="      +DoubleToString(days/5,1)+" Months="+DoubleToString(days/21.7,1); Print(temp); desc+="; "+temp+"\n";
   temp="Trades="+(string)orders               +" Sequences="  +(string)Sequences; Print(temp); desc+="; "+temp+"\n";
   temp= "Orders="        +(string)(orders-orderErrors)          +"/"+(string)orders
        +" TPSL_Modified="+(string)(TPSLmodifieds-TPmodifyErrors)+"/"+(string)TPSLmodifieds
        +" TSL_Modified=" +(string)(TSLmodifieds-TSLmodifyErrors)+"/"+(string)TSLmodifieds
        +" TSL_Skipped_Buy="+(string)g_TSLBuySkipped+" TSL_Skipped_Sell="+(string)g_TSLSellSkipped
        +" Closed="       +(string)(closed-closeErrors)          +"/"+(string)closed
        +" PartialClosed="+(string)(Pclosed-PcloseErrors)        +"/"+(string)Pclosed;         Print(temp); desc+="; "+temp+"\n";
   if(ArraySize(DDs_PC)>0)     {temp="DDs_% =  " +DoubleToString(DDs_PC[0]*100,2); Print(temp); desc+="; "+temp+"\n";}
   if(ArraySize(DDs_Actual)>0) {temp="DDs_Act= " +DoubleToString(DDs_Actual[0],0); Print(temp); desc+="; "+temp+"\n";}
   temp="--------------------------------------------------------------------------------------------------------"; Print(temp); desc+="; "+temp;
   return;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
#define SEEDFARMING_MODE "SeedFarming"

bool   g_seedFarmingActive=false,g_seedFarmingCompleted=false,g_seedFarmingHeaderWritten=false,g_seedFarmingStopIssued=false;
int    g_seedFarmingTarget=0,g_seedFarmingHandle=INVALID_HANDLE,g_seedFarmingRows=0,g_seedFarmingHealthy=0,g_seedFarmingZeroTrades=0;
double g_seedFarmingFitnessSum=0.0,g_seedFarmingTradesSum=0.0,g_seedFarmingBestFitness=-DBL_MAX;
string g_seedFarmingFrom="",g_seedFarmingTo="",g_seedFarmingDir="",g_seedFarmingTmpFile="",g_seedFarmingFinalFile="",g_seedFarmingBaseFile="";
string g_seedFarmingInputNames[];

string EA_DescKeyValue(string &names[],string &values[],string key,string fallback="")
  {
   string wanted=key; StringToLower(wanted);
   for(int i=0;i<ArraySize(names);i++)
   {
    string n=names[i]; StringToLower(n);
    if(n==wanted) return values[i];
   }
   return fallback;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool RefreshEA_DescModeKeys(string &names[],string &values[])
  {
   string parsedStrat=ExtractFunctionKeysFromInputString(EA_Desc,names,values);
   string parsedMode=EA_DescKeyValue(names,values,"mode","");
   if(parsedMode!="") Mode=parsedMode;
   if(parsedStrat!="") Strat=parsedStrat;
   return (Mode!="");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
string SeedFarmingSafePart(string text)
  {
   string out="";
   for(int i=0;i<StringLen(text);i++)
   {
    int ch=StringGetCharacter(text,i);
    if((ch>='0' && ch<='9') || (ch>='A' && ch<='Z') || (ch>='a' && ch<='z'))
      out+=ShortToString((short)ch);
   }
   if(out=="") out="NA";
   return out;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
string SeedFarmingXmlEscape(string text)
  {
   StringReplace(text,"&","&amp;");
   StringReplace(text,"<","&lt;");
   StringReplace(text,">","&gt;");
   StringReplace(text,"\"","&quot;");
   return text;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool SeedFarmingLooksNumeric(string value)
  {
   StringTrimLeft(value); StringTrimRight(value);
   if(value=="") return false;
   for(int i=0;i<StringLen(value);i++)
   {
    int ch=StringGetCharacter(value,i);
    if((ch>='0' && ch<='9') || ch=='-' || ch=='+' || ch=='.' || ch=='e' || ch=='E') continue;
    return false;
   }
   return true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingWriteStringCell(int handle,string value)
  {
   FileWriteString(handle,"<Cell><Data ss:Type=\"String\">"+SeedFarmingXmlEscape(value)+"</Data></Cell>\n");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingWriteNumberCell(int handle,double value,int digits=8)
  {
   if(!MathIsValidNumber(value)) value=0.0;
   FileWriteString(handle,"<Cell><Data ss:Type=\"Number\">"+DoubleToString(value,digits)+"</Data></Cell>\n");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingWriteValueCell(int handle,string value)
  {
   if(SeedFarmingLooksNumeric(value)) SeedFarmingWriteNumberCell(handle,StringToDouble(value),8);
   else                              SeedFarmingWriteStringCell(handle,value);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool SeedFarmingIsOptimizedInput(string name)
  {
   bool enable=false;
   long lv=0,ls=0,lstep=0,lstop=0;
   ResetLastError();
   if(ParameterGetRange(name,enable,lv,ls,lstep,lstop)) return enable;

   double dv=0.0,ds=0.0,dstep=0.0,dstop=0.0;
   ResetLastError();
   if(ParameterGetRange(name,enable,dv,ds,dstep,dstop)) return enable;

   return false;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingExtractInputs(string &params[],uint count,string &names[],string &values[])
  {
   ArrayResize(names,0); ArrayResize(values,0);
   for(uint i=0;i<count;i++)
   {
    string param=params[i];
    int eq=StringFind(param,"=");
    if(eq<=0) continue;

    string name=StringSubstr(param,0,eq);
    string value=StringSubstr(param,eq+1);
    StringTrimLeft(name);  StringTrimRight(name);
    StringTrimLeft(value); StringTrimRight(value);
    if(!SeedFarmingIsOptimizedInput(name)) continue;

    int n=ArraySize(names);
    ArrayResize(names,n+1); ArrayResize(values,n+1);
    names[n]=name; values[n]=value;
   }
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
string SeedFarmingBuildBaseFile()
  {
   string range=(g_seedFarmingFrom!="" && g_seedFarmingTo!="" ? g_seedFarmingFrom+"-"+g_seedFarmingTo : "UnknownDates");
   string strategy=SeedFarmingSafePart(Strat);
   if(StringLen(strategy)>52) strategy=StringSubstr(strategy,0,52);
   return EA_Name+" "+Symbol()+","+TFToString(Period())+" "+range+" "+strategy;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool SeedFarmingPrepareReceiver()
  {
   string names[],values[];
   if(!RefreshEA_DescModeKeys(names,values) || Mode!=SEEDFARMING_MODE) return false;

   string n=EA_DescKeyValue(names,values,"n",EA_DescKeyValue(names,values,"target",EA_DescKeyValue(names,values,"count","")));
   g_seedFarmingTarget=(int)StringToInteger(n);
   if(g_seedFarmingTarget<=0)
   {
    Print("SeedFarming: target frame count key n/target/count is missing or invalid in EA_Desc. EA_Desc=",EA_Desc);
    return false;
   }

   g_seedFarmingFrom=EA_DescKeyValue(names,values,"from",EA_DescKeyValue(names,values,"fromDate",""));
   g_seedFarmingTo  =EA_DescKeyValue(names,values,"to",  EA_DescKeyValue(names,values,"toDate",""));

   g_seedFarmingActive=true;
   g_seedFarmingCompleted=false;
   g_seedFarmingHeaderWritten=false;
   g_seedFarmingStopIssued=false;
   g_seedFarmingRows=0;
   g_seedFarmingHealthy=0;
   g_seedFarmingZeroTrades=0;
   g_seedFarmingFitnessSum=0.0;
   g_seedFarmingTradesSum=0.0;
   g_seedFarmingBestFitness=-DBL_MAX;
   ArrayResize(g_seedFarmingInputNames,0);

   g_seedFarmingDir=Key+"\\SeedFarmingXML";
   EnsureCommonFolderTree(g_seedFarmingDir);
   g_seedFarmingBaseFile=SeedFarmingBuildBaseFile();
   g_seedFarmingTmpFile=g_seedFarmingDir+"\\"+g_seedFarmingBaseFile+".tmp.xml";
   g_seedFarmingFinalFile="";
   if(FileIsExist(g_seedFarmingTmpFile,FILE_COMMON)) FileDelete(g_seedFarmingTmpFile,FILE_COMMON);

   Print("SeedFarming receiver initialized. Target frames=",g_seedFarmingTarget," tmp=",g_seedFarmingTmpFile);
   return true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool SeedFarmingOpenXml(string &inputNames[])
  {
   if(g_seedFarmingHeaderWritten) return true;

   g_seedFarmingHandle=FileOpen(g_seedFarmingTmpFile,FILE_WRITE|FILE_TXT|FILE_ANSI|FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_COMMON,'\t',CP_UTF8);
   if(g_seedFarmingHandle==INVALID_HANDLE)
   {
    Print("SeedFarming: failed to create XML ",g_seedFarmingTmpFile," error=",GetLastError());
    return false;
   }

   ArrayResize(g_seedFarmingInputNames,ArraySize(inputNames));
   for(int i=0;i<ArraySize(inputNames);i++) g_seedFarmingInputNames[i]=inputNames[i];

   string range=(g_seedFarmingFrom!="" && g_seedFarmingTo!="" ? g_seedFarmingFrom+"-"+g_seedFarmingTo : "UnknownDates");
   string title=EA_Name+" "+Symbol()+","+TFToString(Period())+" "+range+" "+Strat;

   FileWriteString(g_seedFarmingHandle,"<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n");
   FileWriteString(g_seedFarmingHandle,"<?mso-application progid=\"Excel.Sheet\"?>\n");
   FileWriteString(g_seedFarmingHandle,"<Workbook xmlns=\"urn:schemas-microsoft-com:office:spreadsheet\"\n");
   FileWriteString(g_seedFarmingHandle,"xmlns:o=\"urn:schemas-microsoft-com:office:office\"\n");
   FileWriteString(g_seedFarmingHandle,"xmlns:x=\"urn:schemas-microsoft-com:office:excel\"\n");
   FileWriteString(g_seedFarmingHandle,"xmlns:ss=\"urn:schemas-microsoft-com:office:spreadsheet\"\n");
   FileWriteString(g_seedFarmingHandle,"xmlns:html=\"http://www.w3.org/TR/REC-html40\">\n");
   FileWriteString(g_seedFarmingHandle,"<DocumentProperties xmlns=\"urn:schemas-microsoft-com:office:office\">\n");
   FileWriteString(g_seedFarmingHandle,"<Title>"+SeedFarmingXmlEscape(title)+"</Title>\n");
   FileWriteString(g_seedFarmingHandle,"<Author>GOAT SeedFarming</Author>\n");
   FileWriteString(g_seedFarmingHandle,"<Created>"+TimeToString(TimeGMT(),TIME_DATE|TIME_SECONDS)+"</Created>\n");
   FileWriteString(g_seedFarmingHandle,"<Server>"+SeedFarmingXmlEscape(Server)+"</Server>\n");
   FileWriteString(g_seedFarmingHandle,"<Mode>"+SEEDFARMING_MODE+"</Mode>\n");
   FileWriteString(g_seedFarmingHandle,"<Target>"+IntegerToString(g_seedFarmingTarget)+"</Target>\n");
   FileWriteString(g_seedFarmingHandle,"<Strategy>"+SeedFarmingXmlEscape(Strat)+"</Strategy>\n");
   FileWriteString(g_seedFarmingHandle,"</DocumentProperties>\n");
   FileWriteString(g_seedFarmingHandle,"<Styles>\n");
   FileWriteString(g_seedFarmingHandle,"<Style ss:ID=\"ce2\"><NumberFormat ss:Format=\"0.00\"/></Style>\n");
   FileWriteString(g_seedFarmingHandle,"<Style ss:ID=\"ce13\"><NumberFormat ss:Format=\"0.000000\"/></Style>\n");
   FileWriteString(g_seedFarmingHandle,"</Styles>\n");
   FileWriteString(g_seedFarmingHandle,"<Worksheet ss:Name=\"Tester Optimizator Results\">\n<Table>\n<Row>\n");

   const string headers[]={"Pass","Result","Profit","Expected Payoff","Profit Factor","Recovery Factor","Sharpe Ratio","Custom","Equity DD %","Trades"};
   for(int h=0;h<ArraySize(headers);h++) SeedFarmingWriteStringCell(g_seedFarmingHandle,headers[h]);
   for(int i=0;i<ArraySize(g_seedFarmingInputNames);i++) SeedFarmingWriteStringCell(g_seedFarmingHandle,g_seedFarmingInputNames[i]);
   FileWriteString(g_seedFarmingHandle,"</Row>\n");

   g_seedFarmingHeaderWritten=true;
   return true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingRequestStop()
  {
   if(g_seedFarmingStopIssued) return;
   g_seedFarmingStopIssued=true;

   Print("SeedFarming: target reached, stopping strategy tester.");
   for(int i=0;i<5 && !MTTESTER::IsIdle();i++)
   {
    if(MTTESTER::ClickStop(30)) break;
    Sleep(500);
   }

   if(MTTESTER::IsIdle())
   {
    Sleep(500);
    TerminalClose(99);
   }
   else Print("SeedFarming: tester stop was requested, but idle state was not confirmed; terminal left open.");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingFinalize(const bool requestStop)
  {
   if(g_seedFarmingCompleted) return;

   if(!g_seedFarmingHeaderWritten)
   {
    string emptyInputNames[];
    SeedFarmingOpenXml(emptyInputNames);
   }

   if(g_seedFarmingHandle!=INVALID_HANDLE)
   {
    FileWriteString(g_seedFarmingHandle,"</Table>\n</Worksheet>\n</Workbook>\n");
    FileClose(g_seedFarmingHandle);
    g_seedFarmingHandle=INVALID_HANDLE;
   }

   double avgFit=(g_seedFarmingRows>0 ? g_seedFarmingFitnessSum/g_seedFarmingRows : 0.0);
   double health=(g_seedFarmingRows>0 ? 100.0*g_seedFarmingHealthy/g_seedFarmingRows : 0.0);
   double avgTrades=(g_seedFarmingRows>0 ? g_seedFarmingTradesSum/g_seedFarmingRows : 0.0);
   double bestFit=(g_seedFarmingRows>0 ? g_seedFarmingBestFitness : 0.0);
   string metrics="_N"+IntegerToString(g_seedFarmingRows)
                 +"_AvgFit="+DoubleToString(avgFit,3)
                 +"_Health="+DoubleToString(health,2)
                 +"_Zero="+IntegerToString(g_seedFarmingZeroTrades)
                 +"_AvgTrades="+DoubleToString(avgTrades,1)
                 +"_Best="+DoubleToString(bestFit,3);
   g_seedFarmingFinalFile=g_seedFarmingDir+"\\"+g_seedFarmingBaseFile+metrics+".xml";

   if(FileIsExist(g_seedFarmingTmpFile,FILE_COMMON))
   {
    if(!FileMove(g_seedFarmingTmpFile,FILE_COMMON,g_seedFarmingFinalFile,FILE_COMMON|FILE_REWRITE))
      Print("SeedFarming: failed to finalize XML rename. err=",GetLastError()," tmp=",g_seedFarmingTmpFile," final=",g_seedFarmingFinalFile);
    else
      Print("SeedFarming XML ready: ",g_seedFarmingFinalFile);
   }

   g_seedFarmingCompleted=true;
   if(requestStop) SeedFarmingRequestStop();
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingWriteFrame(ulong pass,double result,double &data[],string &inputNames[],string &inputValues[])
  {
   if(g_seedFarmingCompleted || g_seedFarmingRows>=g_seedFarmingTarget) return;
   if(!SeedFarmingOpenXml(inputNames)) return;

   double profit  =(ArraySize(data)>0 ? data[0] : 0.0);
   double expected=(ArraySize(data)>1 ? data[1] : 0.0);
   double pf      =(ArraySize(data)>2 ? data[2] : 0.0);
   double rf      =(ArraySize(data)>3 ? data[3] : 0.0);
   double sr      =(ArraySize(data)>4 ? data[4] : 0.0);
   double ddPc    =(ArraySize(data)>5 ? data[5] : 0.0);
   int    trades  =(ArraySize(data)>6 ? (int)data[6] : 0);

   FileWriteString(g_seedFarmingHandle,"<Row>\n");
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,(double)pass,0);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,result,8);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,profit,2);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,expected,8);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,pf,8);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,rf,8);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,sr,8);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,result,8);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,ddPc,4);
   SeedFarmingWriteNumberCell(g_seedFarmingHandle,(double)trades,0);
   for(int i=0;i<ArraySize(g_seedFarmingInputNames);i++)
   {
    string value="";
    for(int j=0;j<ArraySize(inputNames);j++) if(inputNames[j]==g_seedFarmingInputNames[i]) {value=inputValues[j]; break;}
    SeedFarmingWriteValueCell(g_seedFarmingHandle,value);
   }
   FileWriteString(g_seedFarmingHandle,"</Row>\n");
   FileFlush(g_seedFarmingHandle);

   g_seedFarmingRows++;
   g_seedFarmingFitnessSum+=result;
   g_seedFarmingTradesSum+=trades;
   if(result>g_seedFarmingBestFitness) g_seedFarmingBestFitness=result;
   if(trades>0) g_seedFarmingHealthy++;
   else         g_seedFarmingZeroTrades++;

   if(g_seedFarmingRows>=g_seedFarmingTarget) SeedFarmingFinalize(true);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingProcessFrames()
  {
   if(!g_seedFarmingActive || g_seedFarmingCompleted) return;

   ulong pass;
   string name;
   long id;
   double value;
   double data[];
   ResetLastError();

   while(g_seedFarmingRows<g_seedFarmingTarget && FrameNext(pass,name,id,value,data))
   {
    if(name!=SEEDFARMING_MODE) continue;

    string params[],inputNames[],inputValues[];
    uint count=0;
    if(!FrameInputs(pass,params,count))
    {
     Print("SeedFarming: FrameInputs failed for pass ",pass," error=",GetLastError());
     continue;
    }
    SeedFarmingExtractInputs(params,count,inputNames,inputValues);
    SeedFarmingWriteFrame(pass,value,data,inputNames,inputValues);
   }

   if(_LastError!=0 && _LastError!=4000) Print("SeedFarming: FrameNext error=",_LastError);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void SeedFarmingAddFrame(double fitness,double profit,double expected,double pf,double rf,double sr,double ddPc,int trades)
  {
   if(!MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return;
   if(Mode!=SEEDFARMING_MODE)
   {
    if(StringFind(EA_Desc,SEEDFARMING_MODE)<0) return;
    string names[],values[];
    if(!RefreshEA_DescModeKeys(names,values) || Mode!=SEEDFARMING_MODE) return;
   }

   double payload[7];
   payload[0]=profit;
   payload[1]=expected;
   payload[2]=pf;
   payload[3]=rf;
   payload[4]=sr;
   payload[5]=ddPc;
   payload[6]=(double)trades;

   if(!FrameAdd(SEEDFARMING_MODE,0,fitness,payload))
      Print("SeedFarming: FrameAdd failed. error=",GetLastError());
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool g_batchStartupAccepted=false;
//----------------------------------------------------------------------------------------------------------------------------------------------------
int OnTesterInit()
  {
   g_batchStartupAccepted=false;
   if(!GoatBatchStartAllowed()) return INIT_FAILED;
   Print(EA_Name+": "+Symbol()+" Optimization Initialization.");//,TerminalInfoString(TERMINAL_DATA_PATH));
   Sleep(100);
   if(!GoatBatchStartAllowed()) return INIT_FAILED;
   // INV-BATCH-01 tester side: one fitness file per optimization run, keyed by a
   // nonce every agent receives as GOAT_FitnessRunNonce. If the key cannot be set,
   // fall back to the value the agents will actually see so both sides agree on one
   // file (key 0 by default) and the de-noise step is kept, instead of refusing every
   // optimization in this mode. Only cross-terminal concurrency is then unprotected.
   g_goat_fitness_nonce=0;
   if(Mode_Opti==Opti_PF_MRFp || Mode_Opti==Opti_PF_MRF_SRp)
     {
      g_goat_fitness_nonce=(long)TimeGMT()*1000000+(long)(GetMicrosecondCount()%1000000);
      if(!ParameterSetRange("GOAT_FitnessRunNonce",false,g_goat_fitness_nonce,g_goat_fitness_nonce,1,g_goat_fitness_nonce))
        {
         g_goat_fitness_nonce=GOAT_FitnessRunNonce;
         Print("GOAT optimization warning: the per-run fitness key could not be set (error "+(string)GetLastError()
               +"); agents share the key-"+(string)g_goat_fitness_nonce+" fitness file; two terminals optimizing the same strategy and symbol at once could interfere.");
        }
     }
   bool seedFarming=SeedFarmingPrepareReceiver();
   if(!seedFarming && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)==0.0 && GlobalVariableGet("BatchOnGoing")!=0)
   {
    // A batch armed before this build: move its shared state here before reading it.
    string isolation=GoatOptMigrateLegacyBatchState(EA_Name,Server);
    if(isolation!="") Print("GOAT state: "+isolation);
    string axis_error="";
    string intended_inputs=GetFileContent(GoatOptStrategyDir(EA_Name,Server,EA_Desc)+"\\Inputs."+Key);
    if(!GoatStudioVerifyOptimizationInputs(intended_inputs,EA_Desc,axis_error))
      {Print("GOAT optimization refused before passes: ",axis_error);return INIT_FAILED;}
    bool terminalWasRunning=(GlobalVariableGet("TerminalRunning")!=0);
    if(!terminalWasRunning) GlobalVariableSet("TerminalRunning",1.0);
    WriteLog("INIT: ➡️➡️➡️➡️➡️ Batch Optimization Initialized, "+Symbol()+" ➡️➡️➡️➡️➡️",false,Key,EA_Name,Server);
    ShowPrompt("Optimization running...","Do not close this chart!","Batch Running.","");

    string movedFiles[];
    if(MigrateLeftOverFilesToCommon(GoatOptReportRoot(EA_Name,Server),movedFiles,GoatOptLeftoverPath(EA_Name,Server)) && ArraySize(movedFiles)>0) WriteLog("INIT: ❌ LeftOver XML(s) Found.",false,Key,EA_Name,Server);

    GlobalVariableSet("TerminalRunning",1.0);
    if(UpdateBatchQueueAndWriteConfigFile(true,false,Key,EA_Name,Server))
    {
     g_batchStartupAccepted=true;
     if(terminalWasRunning) WriteLog("INIT: Existing batch state recovered/continued for "+Symbol()+".",false,Key,EA_Name,Server);
     GlobalVariableSet("RefreshQueue",1.0);
     WriteLog("INIT: Batch Queue updated",false,Key,EA_Name,Server);
    }
    else
    {
     if(terminalWasRunning)
     {
      WriteLog("INIT: Batch is running but terminal state does not match the queue. Chance of duplicate Optimization.",true,Key,EA_Name,Server);
      ShowPrompt("Batch stopped: queue mismatch","MT5 restarted, but the queue doesn't match this item.","Nothing was rerun. Check the queue in Studio.","");
     }
     WriteLog("INIT: ❌ Batch Queue update Error",false,Key,EA_Name,Server);
     GlobalVariableDel("BatchOnGoing");
     GlobalVariableDel("TerminalRunning");
     GlobalVariableSet("RefreshQueue",1.0);
     return INIT_FAILED;
    }
     Sleep(500);
    }
   else if(!seedFarming) ShowPrompt("Optimization running...","Do not close this chart!"," ","");

   if(Mode_Opti==Opti_PF_MRFp || Mode_Opti==Opti_PF_MRF_SRp)
   {
    //if(FileIsExist(Key+"\\"+"Tester.txt",FILE_COMMON))
    FileTester_handle = FileOpen(GoatOptTesterFitnessFile(EA_Desc,Symbol(),g_goat_fitness_nonce),FILE_TXT|FILE_WRITE|FILE_READ|FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_COMMON);
    if(FileTester_handle!=INVALID_HANDLE) FileWrite(FileTester_handle,0.02);   // B57 (GOAT-EA#361)
    GoatFileCloseReset(FileTester_handle);   // B57 (GOAT-EA#361): the freed number must not stay in the global
   }
   if(!GoatBatchStartAllowed()) {g_batchStartupAccepted=false;return INIT_FAILED;}
   return INIT_SUCCEEDED;
  }
//-----------------------------------------------------------------------------------
double OnTester()
  {
   GoatTraceTesterFinished();
   if(AccountInfoDouble(ACCOUNT_EQUITY) > MaxEquity)
   {
    MaxEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    ArraySort(DDs_PC); ArraySort(DDs_Actual);
  //ArraySortMQL4(DDs,WHOLE_ARRAY,0,MODE_ASCEND);
   }
   CurrentDD = (MaxEquity-AccountInfoDouble(ACCOUNT_EQUITY))/MaxEquity; if(CurrentDD > DDs_PC[0])     DDs_PC[0]     = CurrentDD;
   CurrentDD = (MaxEquity-AccountInfoDouble(ACCOUNT_EQUITY));           if(CurrentDD > DDs_Actual[0]) DDs_Actual[0] = CurrentDD;
//-----------------------------------------------------------------------------------
 //ArraySortMQL4(DDs,WHOLE_ARRAY,0,MODE_DESCEND);
   ArraySort(DDs);        ArraySetAsSeries(DDs,true);
   ArraySort(DDs_PC);     ArraySetAsSeries(DDs_PC,true);
   ArraySort(DDs_Actual); ArraySetAsSeries(DDs_Actual,true);

 //ArrayCopy(DDs,DDs_PC,0,0,WHOLE_ARRAY);
   ArrayCopy(DDs,DDs_Actual,0,0,WHOLE_ARRAY);

   double Mean_DD;
   // improve this mean DD calculation
   if     (DDs[0]==0)                                           Mean_DD =  999999;
   else if(DDs[1]==0 || DDs[1]<0.1*DDs[0] || DDs[1]<0.5*DDs[0]) Mean_DD =  DDs[0];
   else if(DDs[2]==0 || DDs[2]<0.1*DDs[0] || DDs[2]<0.5*DDs[1]) Mean_DD = (DDs[0]*6+DDs[1]*5)/11;
   else if(DDs[3]==0 || DDs[3]<0.1*DDs[0] || DDs[3]<0.5*DDs[2]) Mean_DD = (DDs[0]*7+DDs[1]*6+DDs[2]*5)/18;
   else if(DDs[4]==0 || DDs[4]<0.1*DDs[0] || DDs[4]<0.5*DDs[3]) Mean_DD = (DDs[0]*8+DDs[1]*7+DDs[2]*6+DDs[3]*5)/26;
   else                                                         Mean_DD = (DDs[0]*9+DDs[1]*8+DDs[2]*7+DDs[3]*6+DDs[4]*5)/35;

   double Return = (AccountInfoDouble(ACCOUNT_EQUITY)-StartingEquity)/StartingEquity; // Profit % return

   if(Return<0)   Mean_DD = DDs[0];
   if(Mean_DD==0) Mean_DD = StartingEquity/2; // significant DD to discard result and avoid Divide by zero error

   Mean_DD /= StartingEquity; // Now % DD
   double ARF = (Return/Mean_DD); // Modified RF
 //double DD  = TesterStatistics(STAT_EQUITYDD_PERCENT)/100;
 //double DD  = TesterStatistics(STAT_EQUITY_DDREL_PERCENT)/100;
   int trades = (int)TesterStatistics(STAT_TRADES);
   double PF  = TesterStatistics(STAT_PROFIT_FACTOR);
   double RF  = TesterStatistics(STAT_RECOVERY_FACTOR);
   double SR  = TesterStatistics(STAT_SHARPE_RATIO);        // SR
   double profit = TesterStatistics(STAT_PROFIT);
   double expected_payoff = TesterStatistics(STAT_EXPECTED_PAYOFF);
   double PF_raw = PF;
   double SR_raw = SR;
   double dd     = TesterStatistics(STAT_EQUITY_DD);//TesterStatistics(STAT_EQUITY_DDREL_PERCENT);// %DD
   double dd_pc  = DDs_PC[0]*100.0;
   double MARF = ARF/(days/21.7);
   double mean_duration = MathMean(Position_Durations);
   //File_name   = "DDs_"+Symbol()+"_"+(string)Period()+".csv";
   //File_handle = FileOpen(File_name,FILE_CSV|FILE_WRITE,",");
   //for(int i=0; i<=DDs_Index; i++) FileWrite(File_handle,DDs[i]*100);
   //FileClose(File_handle);
//-----------------------------------------------------------------------------------
   string desc="",temp="";
   GoatCloseOpenWindows(); // B49b (F8 R16): a window still open at the test's end closes at its final equity
   temp="--------------------------------------------------------------------------------------------------------"; Print(temp); desc+="; "+temp+"\n";
   temp=MQLInfoString(MQL_PROGRAM_NAME)+" "+Symbol()+",M"+(string)Period(); Print(temp); desc+="; "+temp+"\n";

   temp="Days="  +(string)days                 +" Weeks="      +DoubleToString(days/5,1)+" Months="+DoubleToString(days/21.7,1); Print(temp); desc+="; "+temp+"\n";
   temp="Trades="+(string)trades               +" Sequences="  +(string)Sequences; Print(temp); desc+="; "+temp+"\n";
   temp="Positions="+(string)Positions         +" Avg Duration="+DoubleToString(mean_duration,0)+" Minutes"; Print(temp); desc+="; "+temp+"\n";
   temp="PF="    +DoubleToString(PF,3)         +" RF="         +DoubleToString(RF,3)+" SR="+DoubleToString(SR,3)+" ARF=" +DoubleToString(MARF,3); Print(temp); desc+="; "+temp+"\n";
 //temp="ARF="   +DoubleToString(ARF,3)        +" MonthlyARF=" +DoubleToString(MARF,3)/*+" MeanDD="+DoubleToString(Mean_DD*StartingEquity,0)*/; Print(temp); desc+="; "+temp+"\n";
   temp="Return="+DoubleToString(profit*1,0)   +" MonthlyRet=" +DoubleToString((profit*1/(days/21.7)),0)+" DD="+DoubleToString(dd*1,0); Print(temp); desc+="; "+temp+"\n";

   temp= "Orders="        +(string)(orders-orderErrors)          +"/"+(string)orders
        +" TPSL_Modified="+(string)(TPSLmodifieds-TPmodifyErrors)+"/"+(string)TPSLmodifieds
        +" TSL_Modified=" +(string)(TSLmodifieds-TSLmodifyErrors)+"/"+(string)TSLmodifieds
        +" Closed="       +(string)(closed-closeErrors)          +"/"+(string)closed
        +" PartialClosed="+(string)(Pclosed-PcloseErrors)        +"/"+(string)Pclosed;         Print(temp); desc+="; "+temp+"\n";
   temp="DDs_% =  " +DoubleToString(DDs_PC[0]*100,2) +" "+DoubleToString(DDs_PC[1]*100,2)+" "
                    +DoubleToString(DDs_PC[2]*100,2) +" "+DoubleToString(DDs_PC[3]*100,2)+" "
                    +DoubleToString(DDs_PC[4]*100,2) +" "+DoubleToString(DDs_PC[5]*100,2)+" "; Print(temp); desc+="; "+temp+"\n";
   temp="DDs_Act= " +DoubleToString(DDs_Actual[0],0) +" "+DoubleToString(DDs_Actual[1],0)+" "
                    +DoubleToString(DDs_Actual[2],0) +" "+DoubleToString(DDs_Actual[3],0)+" "
                    +DoubleToString(DDs_Actual[4],0) +" "+DoubleToString(DDs_Actual[5],0)+" "; Print(temp); desc+="; "+temp+"\n";
  /*Print("Symbols=" +(string)Symbols_Total           +" Currencies="+(string)Currencies_Total+" "
                    +Currencies[0].Name+" "+Currencies[MathMin(Currencies_Total-1,1)].Name+" "+Currencies[MathMin(Currencies_Total-1,2)].Name+" "
                    +Currencies[MathMin(Currencies_Total-1,3)].Name);
   for(int x=0;x<Symbols_Total;x++)
   Print(Symbols[x].Name+":"+" Orders="  +(string)(Symbols[x].orders-Symbols[x].orderErrors)    +"/"+(string)Symbols[x].orders
                            +" Modified="+(string)(Symbols[x].modifieds-Symbols[x].modifyErrors)+"/"+(string)Symbols[x].modifieds
                            +" Closed="  +(string)(Symbols[x].closed-Symbols[x].closeErrors)    +"/"+(string)Symbols[x].closed
                            +" PClosed=" +(string)(Symbols[x].P_closed-Symbols[x].P_closeErrors)+"/"+(string)Symbols[x].P_closed
                            +" Renewed=" +(string)(Symbols[x].renews-Symbols[x].renewErrors)    +"/"+(string)Symbols[x].renews);*/
   temp="--------------------------------------------------------------------------------------------------------";           Print(temp); desc+="; "+temp+"\n";
   if(dt_Back_OOS!=0) {
   temp="BOOS:   "+Date_Start+"-"+TimeToString(dt_Back_OOS,TIME_DATE)
                  +" Days="+(string)days_BOOS+" Trades="+(string)trd_BOOS+" PL="+DoubleToString(eq_BOOS_end-eq_BOOS_start,0); Print(temp); desc+="; "+temp+"\n";}
   string is_from = (dt_Back_OOS!=0 ? TimeToString(dt_Back_OOS,TIME_DATE) : Date_Start);
   string is_to   = (dt_Fwrd_OOS!=0 ? TimeToString(dt_Fwrd_OOS,TIME_DATE) : TimeToString(TimeCurrent(),TIME_DATE));
   temp="SAMPLE: "+is_from+"-"+is_to
                  +" Days="+(string)days_IS+" Trades="+(string)trd_IS+" PL="+DoubleToString(eq_IS_end-eq_IS_start,0);         Print(temp); desc+="; "+temp+"\n";
   if(dt_FWD_start!=0 && dt_FWD_end!=0) {
   temp="FWD:    "+TimeToString(dt_FWD_start,TIME_DATE)+"-"+TimeToString(dt_FWD_end,TIME_DATE)
                  +" Days="+(string)days_FWD+" Trades="+(string)trd_FWD+" PL="+DoubleToString(eq_FWD_end-eq_FWD_start,0);       Print(temp); desc+="; "+temp+"\n";}
   if(dt_Fwrd_OOS!=0) {
   temp="FOOS:   "+TimeToString(dt_Fwrd_OOS,TIME_DATE)+"-"+TimeToString(TimeCurrent(),TIME_DATE)
                  +" Days="+(string)days_FOOS+" Trades="+(string)trd_FOOS+" PL="+DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY)-eq_FOOS_start,0);
                                                                                                                              Print(temp); desc+="; "+temp+"\n";}
   //temp="BOOS:   "+Date_Start                         +"-"+TimeToString(dt_BOOS_end,TIME_DATE)
   //               +" Days="+(string)days_BOOS+" Trades="+(string)trd_BOOS+" PL="+DoubleToString(eq_BOOS_end-eq_BOOS_start,0); Print(temp); desc+="; "+temp+"\n";
   //temp="Sample: "+TimeToString(dt_Back_OOS,TIME_DATE)+"-"+TimeToString(dt_IS_end,TIME_DATE)
   //               +" Days="+(string)days_IS  +" Trades="+(string)trd_IS  +" PL="+DoubleToString(eq_IS_end  -eq_IS_start,0);   Print(temp); desc+="; "+temp+"\n";
   //temp="FOOS:   "+TimeToString(dt_Fwrd_OOS,TIME_DATE)+"-"+TimeToString(TimeCurrent(),TIME_DATE)
   //               +" Days="+(string)days_FOOS+" Trades="+(string)trd_FOOS+" PL="+DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY)-eq_FOOS_start,0); Print(temp); desc+="; "+temp+"\n";
   temp="--------------------------------------------------------------------------------------------------------";           Print(temp); desc+="; "+temp;
   if(Mode_News!=News_Disabled) {
   temp="NEWS: News Events="+(string)ArraySize(News.NewsList)+" SkippedSequenceStarts="+(string)Sequence_Skipped_News
                                                               +"     SkippedTrades="+(string)Trades_Skipped_News;            Print(temp); desc+="\n; "+temp;}
   if(Mode_Bias!=Bias_Disabled) {
   temp="BIAS: Bias Points="+(string)ArraySize(Bias.BiasList)+" SkippedBuySequenceStarts="+(string)Sequence_Skipped_Bias_B
                                                              +"  SkippedBuyTrades="+(string)Trades_Skipped_Bias_B;                              Print(temp); desc+="\n; "+temp+"\n";
   temp="                       SkippedSellSequenceStarts="+(string)Sequence_Skipped_Bias_S+" SkippedSellTrades="+(string)Trades_Skipped_Bias_S; Print(temp); desc+="; "+temp+"\n";
   temp="--------------------------------------------------------------------------------------------------------";           Print(temp); desc+="; "+temp;}
//-----------------------------------------------------------------------------------
   // Fitness calculation start now
   double   NOISE_PCT      = 0.10;  // 10 % *added* noise
   double   EXP_PF_BASE    = 0.50;  // √ PF
   double   EXP_MRF_BASE   = 1.50;  // MRF²
   double   EXP_SR_BASE    = 0.50;  // √ SR

   PF=MathMin(PF,25.0); ARF=MathMin(ARF,25.0); SR=MathMin(SR,25.0); // should be less than these very high absurd values

   ARF = ARF+1;                     // Minimum Value is now zero
   ARF/= (days/21.7);               // Now Monthly
 //SR  = 1.0+MathTanh(SR/2.0);      // compressed and shifted to [0,2] range (neutral=1)
   SR  = 1.0/(1.0+MathExp(-SR/2.7));// Same thing but shifted to [0,1] range; SR(0)=0.5 SR(5)=0.86 SR(-5)=0.14

   PF=MathMax(PF,0.0); ARF=MathMax(ARF,0.0); SR=MathMax(SR,0.0);

   double fitness=0,fitness_real=0,readVal=0,randC=(double)(GetTickCount()%1000)/1000;
   //bool   checkVal=false;

   double noise_PF  = NOISE_PCT * (randA-0.5) * EXP_PF_BASE;
   double noise_MRF = NOISE_PCT * (randB-0.5) * EXP_MRF_BASE;
   double noise_SR  = NOISE_PCT * (randC-0.5) * EXP_SR_BASE;

   if(!MQLInfoInteger(MQL_OPTIMIZATION)||MQLInfoInteger(MQL_FORWARD)) {noise_PF=noise_MRF=noise_SR=0.0;}

   switch(Mode_Opti)
   {
  //case Opti_PF:       fitness=PF;                                  break;
  //case Opti_RF:       fitness=RF+1;                                break;      // RF>0 but not monthly
    case Opti_MRF:      fitness=ARF;                                 break;
  //case Opti_PF_RF:    fitness=PF*RF;                               break;
  //case Opti_PF_MRF:   fitness=PF*MRF;                              break;      // MRF>0 , fitness>0
  //case Opti_SPF_MRF:  fitness=MathSqrt(PF+1)*MRF;                  break;      // PF>1
    case Opti_PF_MRF:   {
                       //fitness=MathPow(PF+1,c1)*MathPow(MRF+1,c2); break;      // PF>1 MRF>1
                         fitness     =MathPow(PF,EXP_PF_BASE+noise_PF)*MathPow(ARF,EXP_MRF_BASE+noise_MRF); break;
                        }
    case Opti_PF_MRFp:  {
                         fitness_real=MathPow(PF,EXP_PF_BASE+0)       *MathPow(ARF,EXP_MRF_BASE+0);
                         fitness     =MathPow(PF,EXP_PF_BASE+noise_PF)*MathPow(ARF,EXP_MRF_BASE+noise_MRF); break;
                        }
    case Opti_PF_MRF_SR:{
                         fitness     =MathPow(PF,EXP_PF_BASE+noise_PF)*MathPow(ARF,EXP_MRF_BASE+noise_MRF)*MathPow(SR,EXP_SR_BASE+noise_SR); break;
                        }
    case Opti_PF_MRF_SRp:{
                         fitness_real=MathPow(PF,EXP_PF_BASE+0)       *MathPow(ARF,EXP_MRF_BASE+0)        *MathPow(SR,EXP_SR_BASE+0);
                         fitness     =MathPow(PF,EXP_PF_BASE+noise_PF)*MathPow(ARF,EXP_MRF_BASE+noise_MRF)*MathPow(SR,EXP_SR_BASE+noise_SR); break;
                        }
  //case Opti_MRF_SD:
    /*{
     double Profit=0;
     for(int i=0; i<ArraySize(Sequence_Profits); i++) {Profit+=Sequence_Profits[i];}//Print(Sequence_Profits[i]);}
     Print("Total Sequences="+(string)Sequences_PL+"  Considered Sequences="+(string)ArraySize(Sequence_Profits)+"  Profit Sum="+DoubleToString(Profit,1));
     double mean= MathMean(Sequence_Profits);
     double std = MathStandardDeviation(Sequence_Profits);
     fitness=MRF;
     if(ArraySize(Sequence_Profits)>5)
     {
      double CV = std/mean;
      Print("Mean="+DoubleToString(mean,5)+" Standard Dev="+DoubleToString(std,5)+" CV="+DoubleToString(CV,9));
      double fitness_New=MRF/CV;//MathPow(CV,2);
      fitness=MRF/CV;
     }
     //if(!MQLInfoInteger(MQL_FORWARD) && ArraySize(Sequence_Profits)<9)
    }*/
    default:                              break;
   }
   //if(fitness1<0 && fitness2<0)  fitness =  fitness1+fitness2;
   //else                          fitness =  fitness1+fitness2*(fitness1*fitness2/MathAbs(fitness1*fitness2));
   //if(fitness1<0 && fitness2<0)  fitness = -fitness1*fitness2;
   //else                          fitness =  fitness1*fitness2;
   //trades = orders;
//--- If writing of optimization results is enabled
   //int hl=FileOpen("filetest",FILE_CSV|FILE_WRITE);
   //if(hl==INVALID_HANDLE) printf("Error %i creating tester file",GetLastError());
   //else
   {
    //FileWriteString(hl,StringFormat("this is a random test %i",0));
    //FileClose(hl);
    //--- Create a frame
    //if(!FrameAdd("Statistics",rndval,0,"filetest"))   printf("FrameAdd failed with error %i",GetLastError());
    //else                                              Print("Frame added");
   }
   if(fitness_real!=0)
   Print("Real Fitness="+(string)fitness_real);
   Print("Fitness before degradation="+(string)fitness);
   fitness = AdjustFitness(fitness,trades,mean_duration);

   if((Mode_Opti==Opti_PF_MRFp||Mode_Opti==Opti_PF_MRF_SRp) && MQLInfoInteger(MQL_OPTIMIZATION) && !MQLInfoInteger(MQL_FORWARD))
   {
    // Tester agents return from Sleep() at once, so waits are bounded by real
    // time. The running maximum is rewritten only after it was actually read.
    // Every agent keeps this de-noise step, keyless ones included: with key 0 they
    // share the key-0 file OnTesterInit wrote and OnTesterDeinit deletes.
    string fitness_file=GoatOptTesterFitnessFile(EA_Desc,Symbol(),GOAT_FitnessRunNonce);
    bool fitness_read=false;
    ulong fitness_deadline=GetTickCount64()+5000;
    FileTester_handle=INVALID_HANDLE;
    while(FileTester_handle==INVALID_HANDLE && GetTickCount64()<fitness_deadline)
       FileTester_handle = FileOpen(fitness_file,FILE_TXT|FILE_READ|FILE_SHARE_READ|FILE_COMMON);
    readVal=0;
    if(FileTester_handle!=INVALID_HANDLE)
      {
       string stored=FileReadString(FileTester_handle); GoatFileCloseReset(FileTester_handle);   // B57 (GOAT-EA#361)
       fitness_read=(stored!="");
       readVal=StringToDouble(stored);
      }

    if(fitness>readVal && readVal!=0)
    {
     fitness = AdjustFitness(fitness_real,trades,mean_duration);
    }
    if(fitness_read && fitness>readVal)
    {
     fitness_deadline=GetTickCount64()+5000;
     FileTester_handle=INVALID_HANDLE;
     while(FileTester_handle==INVALID_HANDLE && GetTickCount64()<fitness_deadline)
        FileTester_handle = FileOpen(fitness_file,FILE_TXT|FILE_WRITE|FILE_SHARE_WRITE|FILE_COMMON);
     if(FileTester_handle!=INVALID_HANDLE) {FileWrite(FileTester_handle,fitness); GoatFileCloseReset(FileTester_handle);}   // B57 (GOAT-EA#361)
    }
   }
//-----------------------------------------------------------------------------------
   if(Mode=="EXPORT" && !MQLInfoInteger(MQL_OPTIMIZATION) && !MQLInfoInteger(MQL_FORWARD))
   {
    if(FileCSV_handle != INVALID_HANDLE) {GoatEquityCsvFinalRow(); FileClose(FileCSV_handle); FileCSV_handle=INVALID_HANDLE;} // B49b (F8 R17): a final row

    string oldFile = FileCSV_Name+"_"+(string)MAGIC1+".csv";
    string newFile = FileCSV_Name; // Date ranges live in the exported .set header.
    string metrix =  //"_Result="  + DoubleToString(fitness,2)
                       "_Trds="  + IntegerToString(trades)
                     + "_Prf="   + DoubleToString(profit,0)
                     + "_DD="    + DoubleToString(dd,0)
                     + "_PF="    + DoubleToString(TesterStatistics(STAT_PROFIT_FACTOR),2)
                   //+ "_RF="    + DoubleToString(RF,2)
                     + "_SR="    + DoubleToString(TesterStatistics(STAT_SHARPE_RATIO),2)
                     + "_ARF="   + DoubleToString(MARF,3);//Print(metrix);
    if(g_GoatBlindExport) metrix=GoatRankMetrix(); // B44: a blind export is named by its fit+FWD metrics only
    newFile += metrix+".csv";//Print(newFile);
    string FileSET_Name=FileCSV_Name+metrix+".set";//Print(FileSET_Name);
    bool exportPathSafe=(!Sequence_Export_Enabled || (GoatSeqPathFits(newFile) && GoatSeqPathFits(FileSET_Name) && GoatSeqPathFits(GoatSeqStem(newFile)+".goatseq\\report-reconciliation.json.tmp")));
    if(!exportPathSafe) GoatTraceFail("final package path exceeds native MT5 limit; temporary data retained");
    else
    {
    if(!FileMove(oldFile,FILE_COMMON, newFile,FILE_REWRITE|FILE_COMMON)) Print("Error renaming CSV file: ", GetLastError());
    FileSET_handle = FileOpen(FileSET_Name,FILE_CSV|FILE_WRITE|FILE_COMMON,"\t");
    if(FileSET_handle == INVALID_HANDLE)
    {
     Print("Failed to open/create the SET file. Check folder permissions or path. ", GetLastError());
     //return INIT_FAILED;
    }
    else
      {
       // B44 item 5: every export says how it was ranked (an export without this line is blind=0).
       // sr= names the Sharpe the file's SR is: the window's daily annualized one, or MT5's STAT_SHARPE_RATIO.
       if(g_GoatBlindExport) WriteSet(GoatBlindDesc(desc)+"\n"+GoatExportFormatLine()); // B49b (F8): the export-format stamp follows
       else                  WriteSet(desc+"\n; EXPORT blind:0 ranked:full_span sr:mt5_stat\n"+GoatExportFormatLine()); // B49b (F8)
      }
    g_sequence_export_csv=newFile;
    g_sequence_export_set=FileSET_Name;
    }
    ChartClose(ChartID());
   }
   double final_fitness=fitness;
   if(trades==0)                      final_fitness=-0.010;
   else if(trades<=1)                 final_fitness=-0.007;
   else if(trades<=2)                 final_fitness=-0.006;
   else if(trades<=3)                 final_fitness=-0.005;
   else if(trades<=4)                 final_fitness=-0.004;
   else if(trades<=5)                 final_fitness=-0.003;
   else if(trades<=6)                 final_fitness=-0.001;
   //if(mean_duration>Minutes_Hi)      final_fitness=-0.3;

   SeedFarmingAddFrame(final_fitness,profit,expected_payoff,PF_raw,RF,SR_raw,dd_pc,trades);
//-----------------------------------------------------------------------------------
   //if(FileIsExist(Key+"\\"+EA_Name+"-"+Server+"\\"+"WriteFlag",FILE_COMMON) && !MQLInfoInteger(MQL_OPTIMIZATION) && !MQLInfoInteger(MQL_FORWARD))
   //WriteTesterStatistics(Key+"\\"+EA_Name+"-"+Server+"\\"+"Stats");
   GoatPerformancePrintSummary();
   return final_fitness;
  }
//-----------------------------------------------------------------------------------
double AdjustFitness(double fitness,int trades,double mean_duration)
  {
   double Trades_min=Trades_min_inp;//,Trades_Low;
   double Seq_min=Seq_min_inp;
   if(MQLInfoInteger(MQL_FORWARD))    {Trades_min/=3; Seq_min/=3;}
                                     //Trades_Low=Trades_min/5;
   if(fitness>0)
   {
  //if(trades<Trades_min || Sequences<Seq_min || trades>Trades_Max || mean_duration>Minutes_Max) return 0;
  //double Avg_Trades = trades/Sequences; fitness /= Avg_Trades;
    if(Sequences<=Seq_min)// && !MQLInfoInteger(MQL_FORWARD)) //&& trades>Trades_Low)
                                                            fitness = fitness*(Sequences-0)      /(Seq_min-0);             // degradation between min and 0   by Interpolation
    if(trades<=Trades_min)                                  fitness = fitness*(trades-0)         /(Trades_min-0);          // degradation between min and 0   by Interpolation
  //if(trades<=Trades_min && trades>Trades_Low)             fitness = fitness*(trades-Trades_Low)/(Trades_min-Trades_Low); // degradation between min and low by Interpolation
  //if(trades<=Trades_Low)                                 {fitness = fitness*(trades-0)         /(Trades_Low-0); fitness-= 0.5;}
  //if(trades<=Trades_Low)                                  fitness = fitness-0.5*(Trades_Low-trades)/Trades_Low;          // degradation between low and 0   by Interpolation
    double Minutes_Lo=Minutes_Max*0.70;//,Minutes_Hi=Minutes_Max*1.50;
    double Trades_Lo = Trades_Max*0.70;//,Trades_Hi = Trades_Max*1.50;
  //if     (mean_duration>Minutes_Hi)  fitness = fitness/10; else
  //if(mean_duration>Minutes_Lo)       fitness = MathMax(fitness*(Minutes_Hi-mean_duration)/(Minutes_Hi-Minutes_Lo),fitness/10);
    if(mean_duration>Minutes_Lo)       fitness *= exp((MathLog(0.1)*(mean_duration-Minutes_Lo))/(double)Minutes_Lo);
  //if     (trades>Trades_Hi)          fitness = fitness/10; else
  //if(trades>Trades_Lo)               fitness = MathMax(fitness*(Trades_Hi-trades)        /(Trades_Hi-Trades_Lo),fitness/10);
    if(trades>Trades_Lo)               fitness *= exp((MathLog(0.1)*(trades-Trades_Lo))        /(double)Trades_Lo);
   }
   else
   {
    //if(trades<10)               return -0.45;
   }
   return MathLog1p(MathMax(fitness,0.0));  // keeps GA scale friendly
 //return MathLog(fitness+1);
  }
//-----------------------------------------------------------------------------------
void OnTesterPass()
  {
   if(!g_seedFarmingActive && !SeedFarmingPrepareReceiver()) return;
   SeedFarmingProcessFrames();
  }
//-----------------------------------------------------------------------------------
void OnTesterDeinit()
  {
   Print(EA_Name+": "+Symbol()+" Optimization Ended");                     Sleep(100);
   // B57 (GOAT-EA#361): only a handle this instance still holds open is closed; every close above now forgets its number, so
   // B57: neither global can alias the seed-farming XML (or any later FileOpen) here.
   if(FileCSV_handle    != INVALID_HANDLE) {GoatFileCloseReset(FileCSV_handle);     Sleep(100);}   // B57
   if(FileTester_handle != INVALID_HANDLE) {GoatFileCloseReset(FileTester_handle);  Sleep(100);}   // B57
   FileDelete(GoatOptTesterFitnessFile(EA_Desc,Symbol(),g_goat_fitness_nonce),FILE_COMMON); Sleep(500);
   ChartSetInteger(0, CHART_BRING_TO_TOP, true);                           Sleep(100);

   bool seedFarming=g_seedFarmingActive;
   if(!seedFarming) seedFarming=SeedFarmingPrepareReceiver();
   if(seedFarming)
   {
    SeedFarmingProcessFrames();
    SeedFarmingFinalize(false);
    ShowPrompt("SeedFarming complete","Captured "+IntegerToString(g_seedFarmingRows)+" frame row(s).","XML ready in Common\\Files\\"+g_seedFarmingDir,"");
    return;
   }

   if(GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0)
   {
    ShowPrompt("Batch Terminated","Automatic continuation is disabled.","","");
    return;
   }
   if(GlobalVariableGet("BatchOnGoing")!=0)
   {
    if(!g_batchStartupAccepted)
    {
     WriteLog("DEINIT: ❌ Skipping batch XML migration/export because tester startup was not accepted for the active queue item.",true,Key,EA_Name,Server);
     ShowPrompt("Batch Startup Rejected","Tester config did not match the active queue item.","Reload Optimization Studio and start batch again.","");
     GlobalVariableDel("BatchOnGoing");
     GlobalVariableDel("TerminalRunning");
     GlobalVariableSet("RefreshQueue",1.0);
     return;
    }
    WriteLog("DEINIT: Optimization Ended, "+Symbol()+"",false,Key,EA_Name,Server);
    ShowPrompt("Optimization Ended!","Waiting a few seconds..."," ","");   Sleep(4000);
    if(GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return;
    ShowPrompt("Processing Optimization...","Migrating XML files..."," ","");
    bool error=false;
    string movedFiles[];
    if(MigrateRunReportFilesToCommon(GoatOptReportRoot(EA_Name,Server),movedFiles,Key,EA_Name,Server))
    {
     if(ArraySize(movedFiles)>1)
     {
      WriteLog("DEINIT: ✅ XML Migration completed successfully!" ,false,Key,EA_Name,Server); //for(int i=0; i<ArraySize(movedFiles); i++) Print("Moved file: ", movedFiles[i]);
      WriteLog("DEINIT: Filename: "+FileNameOnly(movedFiles[ArraySize(movedFiles)-1]),true,Key,EA_Name,Server);
      ShowPrompt("Processing Optimization...","XML files moved!","Combining and analyzing XML...",""); Sleep(999);
      // Now movedFiles[] contains all the complete paths of migrated files
      if(ReportAnalyzerCombiner(movedFiles,false,Key,EA_Name,Server))
      {
       WriteLog("DEINIT: ✅ XML files Combined and Analyzed.",false,Key,EA_Name,Server);
       ShowPrompt("Processing Optimization...","XML files Combined and Analyzed.","Running the top set for verification...",""); Sleep(999);
       error=!StartExporter(false);
       if(GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return;
       double topScore=(ArraySize(xmlData.Rows)>0 ? xmlData.Rows[0].Score : 0.0);
       GoatOptAppendItemStats(EA_Name,Server,Symbol(),Strat,(error ? "Error" : "Completed"),
                              ArraySize(xmlData.Rows),ArraySize(xmlData.RowsUnique),topScore,ArraySize(g_allExports),
                              "Export cycle finished");
       Print("Deleting Empty Folders...");
       DeleteEmptyFolders("TEMP"); DeleteEmptyFolders(GoatOptExportsPath(EA_Name,Server));
       Print("Empty Folders in TEMP and Exports, deleted.");
      }
      else {error=true;
#ifdef GOAT_RESEARCH_OUTCOME_V149
            // Passes ran but none was profitable with enough trades: a research result for
            // this window, recorded apart from real errors. The queue status stays Error.
            if(xmlData.outcome==GOAT_XML_NO_PROFITABLE_PASSES)
            {
             GoatOptAppendItemStats(EA_Name,Server,Symbol(),Strat,"NoProfitablePasses",0,0,0.0,0,xmlData.OutcomeDetails());
             WriteLog("DEINIT: "+xmlData.OutcomeSentence()+" No exports.",true,Key,EA_Name,Server);
             ShowPrompt("No profitable settings in this window","Tested "+(string)xmlData.passesSeen+" settings, "+xmlData.OutcomeWindow()+".",
                        "None profitable with 50+ trades; kept as a result.",""); Sleep(999);
            }
            // Profitable passes were kept but none scored high enough once the forward
            // period was included: also a research result for this window, not an error.
            else if(xmlData.outcome==GOAT_XML_NO_QUALIFYING_ROWS)
            {
             GoatOptAppendItemStats(EA_Name,Server,Symbol(),Strat,"NoQualifyingRows",ArraySize(xmlData.Rows),0,xmlData.bestCombinedScore,0,xmlData.OutcomeDetails());
             WriteLog("DEINIT: "+xmlData.OutcomeSentence()+" No exports.",true,Key,EA_Name,Server);
             ShowPrompt("Nothing qualified in this window","Tested "+(string)xmlData.passesSeen+" settings, "+xmlData.OutcomeWindow()+".",
                        (string)ArraySize(xmlData.Rows)+" profitable, none scored 60+; kept as a result.",""); Sleep(999);
            }
            else
#endif
            {WriteLog("DEINIT: ❌ Failed to Analyze and Combine xml reports. Aborting exports",true,Key,EA_Name,Server);
            ShowPrompt("Processing Optimization...","Failed to Analyze and Combine xml reports.","Aborting export cycle...",""); Sleep(999);}}
     }
     else {error=true; WriteLog("DEINIT: XML Migration incomplete: root="+GoatOptReportRoot(EA_Name,Server)+" files="+(string)ArraySize(movedFiles)+"; paired main/forward reports required. Aborting exports.",true,Key,EA_Name,Server);}
    }
    else {error=true; WriteLog("DEINIT: ❌ Some XML files failed to move. Aborting report processing and exports cycle...",true,Key,EA_Name,Server);}
    Sleep(999);
    if(GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return;
    if(UpdateBatchQueueAndWriteConfigFile(false,error,Key,EA_Name,Server))
    {
     GlobalVariableDel("TerminalRunning");
     GlobalVariableSet("RefreshQueue",1.0);
     Sleep(500);
     if(GlobalVariableGet("BatchOnGoing")!=0)
     {
      ShowPrompt("Restarting Terminal for next optimization...","Do not close this chart!","Batch Running...",""); Sleep(500);
      WriteLog("DEINIT: Terminal restart command queued; waiting for Strategy Tester idle before terminal close.",false,Key,EA_Name,Server); Sleep(500);
      GoatBatchRequestDeferredRestart("Next optimization config prepared",Key,EA_Name,Server);
      GoatBatchTryCloseTerminalWhenTesterIdle(Key,EA_Name,Server);
     }
     else
     {
      string batchSummary1="",batchSummary2="",batchSummary3="";
      string batchQueueFile=GoatOptQueuePath(EA_Name,Server);
      string batchLogFile=GoatOptLogPath(EA_Name,Server);
      BuildOptimizationBatchPromptSummary(batchQueueFile,batchLogFile,batchSummary1,batchSummary2,batchSummary3);
      string queueProgress="",queueNext="";
      if(GoatStudioCompletionText(EA_Name,Server,queueProgress,queueNext))
         ShowPrompt("Optimization complete",queueProgress,queueNext,batchSummary3);
      else if(FileIsExist(GoatOptBasePath(EA_Name,Server)+"\\agent-native-control-owner.json",FILE_COMMON))
         ShowPrompt("Optimization complete","Queue progress unavailable; see Optimization Studio.","Your agent is checking the result.",batchSummary3);
      else ShowPrompt("Optimization batch complete",batchSummary1,batchSummary2,batchSummary3);
      WriteLog("DEINIT: Batch Summary: "+batchSummary1+" | "+batchSummary2+" | "+batchSummary3,false,Key,EA_Name,Server);
      string summaryPath=GoatOptSummaryPath(EA_Name,Server);
      if(summaryPath!="") GoatOptWriteTextFile(summaryPath,batchSummary1+"\r\n"+batchSummary2+"\r\n"+batchSummary3+"\r\n");
      WriteLog("DEINIT: 🔵🔵🔵🔵🔵 Batch Completed 🔵🔵🔵🔵🔵",true,Key,EA_Name,Server);
      GlobalVariableDel("BatchOnGoing");
      GlobalVariableDel("GOAT_OPT_STUDIO_WIDTH");
      GlobalVariableDel("GOAT_OPT_STUDIO_HEIGHT");
      GlobalVariableDel("GOAT_OPT_STUDIO_FONT");
      GlobalVariablesFlush(); // Persist completed-batch disarm before a later terminal exit.
     }
    }
    else
    {
     ShowPrompt("Batch queue not updated","GOAT couldn't update the batch queue to continue.","Check the queue in Studio before restarting.","");
     WriteLog("DEINIT: ❌ Failed to update and continue Batch Queue.",true,Key,EA_Name,Server);
    }
   }
   else ShowPrompt("Optimization Ended"," "," ","");
   //ChartSetInteger(0, CHART_BRING_TO_TOP, true);                       Sleep(100);
   //GlobalVariableDel("BatchOnGoing");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
#ifdef GOAT_EVIDENCE_END_V149
// B38: at finish, every kept export's real end (its .set header range, i.e. the last
// tick the tester reached) is checked against the staged evidence end and journaled.
void GoatEvidenceEndCheckExports(const ExportRecord &expArr[],const string evidenceEnd,const bool reportMode)
  {
   if(evidenceEnd=="") return;
   int total=ArraySize(expArr),matched=0,earlier=0,later=0,unreadable=0;
   datetime staged=StringToTime(evidenceEnd);
   for(int i=0;i<total;i++)
     {
      string end=GoatEvidenceExportEnd(GoatExportReadTextCommon(expArr[i].setFile,0));
      if(end=="") {unreadable++; LogOrPrint(reportMode,"⚠️ Export "+FileNameOnly(expArr[i].setFile)+": its end date could not be read to check it against the evidence end "+evidenceEnd+".",Key,EA_Name,Server); continue;}
      if(end==evidenceEnd) {matched++; continue;}
      if(StringToTime(end)>staged) later++; else earlier++;
      LogOrPrint(reportMode,"⚠️ Export "+FileNameOnly(expArr[i].setFile)+" ends on "+end+", not on the evidence end "+evidenceEnd+".",Key,EA_Name,Server);
     }
   Print("GOAT_EVIDENCE_END_CHECK build_id="+GOAT_BUILD_ID+" staged="+evidenceEnd+" exports="+(string)total
         +" matched="+(string)matched+" earlier="+(string)earlier+" later="+(string)later+" unreadable="+(string)unreadable);
   if(total>0 && matched==total) LogOrPrint(reportMode,"✅ All "+(string)total+" exports end on the evidence end "+evidenceEnd+".",Key,EA_Name,Server);
  }
#endif
bool StartExporter(bool reportMode)
  {
   if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return false;
   if(InitializeTester(Key,EA_Name,Server,reportMode))
   {
    string BackOOSDate = FetchExportSetting("BackOOSDate",Key,EA_Name,Server);//Print(BackOOSDate);
    int    SetsToExport= (int)FetchExportSetting("SetsToExport",Key,EA_Name,Server); if(SetsToExport<2) SetsToExport=2;
    double MinScore    = StringToDouble(FetchExportSetting("MinScore",Key,EA_Name,Server)); if(MinScore<60) MinScore=60.0;
    double MinARF      = StringToDouble(FetchExportSetting("MinARF",Key,EA_Name,Server));//Print(MinARF);
    double MinSR       = StringToDouble(FetchExportSetting("MinSR",Key,EA_Name,Server));//Print(MinSR);
    double TargetDD    = StringToDouble(FetchExportSetting("TargetDD",Key,EA_Name,Server)); if(TargetDD<100) TargetDD=100;
    bool   AdjustLots  = StringToInteger(FetchExportSetting("AdjustLots",Key,EA_Name,Server))!=0;//Print(AdjustLots);
    bool   InclBackOOS = StringToInteger(FetchExportSetting("IncludeBackOOS",Key,EA_Name,Server))!=0;//Print(InclBackOOS);
    int    ExportRank  = GoatExportRankSetting(FetchExportSetting("ExportRank",Key,EA_Name,Server)); // B49b (F8): the trim's ranking key
    if(ExportRank<0) {LogOrPrint(reportMode,"❌ ExportRank in the export settings must be ARFxSR or PF; the export cycle did not start.",Key,EA_Name,Server); return false;} // B49b (F8)
    g_GoatExporterRank=ExportRank; // B49b (F8): RunAndStoreSet reads each PF export's stamp back
    const int EXPORT_START_ATTEMPTS = 3;
    const int EXPORT_ERROR_ABORTS   = 2;
#ifdef GOAT_EVIDENCE_END_V149
    // Resolve the shared export boundary before any tester run; a refused
    // EvidenceEnd stops the search and never falls back to another end.
    string evidenceSetting=FetchExportSetting("EvidenceEnd",Key,EA_Name,Server);
    string evidenceToDate="",evidenceEnd="",evidenceError="";
    if(evidenceSetting!="")
    {
     evidenceToDate=GoatEvidenceEndToDate(evidenceSetting,TimeTradeServer(),xmlData.endD,evidenceEnd,evidenceError);
     if(evidenceToDate=="") {LogOrPrint(reportMode,"❌ "+evidenceError+". No exports were run.",Key,EA_Name,Server); return false;}
     LogOrPrint(reportMode,"Evidence end "+evidenceEnd+" (EvidenceEnd="+evidenceSetting+"): every export ends there.",Key,EA_Name,Server);
    }
    else
    {
     // B38: an absent setting keeps the legacy end, and says so instead of failing silently.
     Print("GOAT_EVIDENCE_END_ABSENT build_id="+GOAT_BUILD_ID+" legacy_to_date="+GetLastFridayDate());
     LogOrPrint(reportMode,"⚠️ No EvidenceEnd in the export settings: exports end before "+GetLastFridayDate()+" (the legacy last-Friday end).",Key,EA_Name,Server);
    }
#endif

    if(!reportMode)
    {
     LogOrPrint(reportMode,"DEINIT: Running top Score Set on back history only",Key,EA_Name,Server);
     strT.fromDate=TimeToString(xmlData.startD,TIME_DATE); strT.toDate=TimeToString(xmlData.forwardD,TIME_DATE);
     int initExportPass=RunAndStoreSet(0,"Mode_Operation="+(string)OP_Standard+"\n"+"EA_Desc="+strT.Strat+"@{mode=EXPORT}"+"\n",reportMode,g_allExports,true,EXPORT_START_ATTEMPTS); // Just Export enabling is required here
     if(initExportPass<0) LogOrPrint(reportMode,"DEINIT: Top-set export verification could not complete; continuing with candidate exports.",Key,EA_Name,Server);
     ulong readyDeadline=GetTickCount64()+GOAT_TESTER_READY_WAIT_MS; // B49b (F8 R21): bounded; B49a waited until a cancel
     while(!MTTESTER::IsReady())
     {
      if(GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return false;
      if(GetTickCount64()>readyDeadline) {LogOrPrint(reportMode,"DEINIT: ❌ The Strategy Tester was not ready "+IntegerToString(GOAT_TESTER_READY_WAIT_MS/1000)+" s after the top-set check, so the export cycle stopped.",Key,EA_Name,Server); return false;} // B49b (F8 R21)
      Sleep(1000);
     }
    }
    if(InclBackOOS && BackOOSDate!="") {strT.fromDate=BackOOSDate; LogOrPrint(reportMode,"⚠️ Back Out-Of-Sample (OOS) history is enabled.",Key,EA_Name,Server);}
    else                                strT.fromDate=TimeToString(xmlData.startD,TIME_DATE);
#ifdef GOAT_EVIDENCE_END_V149
                                        strT.toDate=(evidenceToDate!="" ? evidenceToDate : GetLastFridayDate());
#else
                                        strT.toDate=GetLastFridayDate();//TimeToString(TimeCurrent()-7*24*3600,TIME_DATE);//TimeToString(xmlData.endD,TIME_DATE);
#endif
    LogOrPrint(reportMode,"Adjusting Test Dates, StartDate="+strT.fromDate+" EndDate="+strT.toDate,Key,EA_Name,Server);
    if(strT.Model!="4") {strT.Model="4"; LogOrPrint(reportMode,"Modelling set to ETWRT",Key,EA_Name,Server);}
    //int hndl = FileOpen(Key+"\\"+EA_Name+"-"+Server+"\\"+"WriteFlag",FILE_WRITE|FILE_COMMON); //if(hndl!=INVALID_HANDLE) return false;
    Sleep(99); ChartSetInteger(0, CHART_BRING_TO_TOP, true); Sleep(99);
    double lastScore=-1;
    const int MAX_CONSEC_NEG = 10; // early abort streak
    int i=0,passes=0,profits=0,losses=0,errors=0,duplicates=0,fitterCount=0,consecNeg=0,consecErrors=0;
    string fwdRangeMeta="";
    if(xmlData.forwardD!=0 && xmlData.endD!=0 && xmlData.forwardD<=xmlData.endD)
     fwdRangeMeta=",dt_FWD_start="+TimeToString(xmlData.forwardD,TIME_DATE)+",dt_FWD_end="+TimeToString(xmlData.endD,TIME_DATE);

    for(;i<MathMin(25,ArraySize(xmlData.RowsUnique));i++)
    {
     if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return false;
     if(xmlData.RowsUnique[i].Score!=lastScore)
     {
      lastScore=xmlData.RowsUnique[i].Score;
      ShowPrompt("Processing Optimization...","> Running unique set # ("+IntegerToString(i+1)+") to export..."
                                             ,"Set Exports stored="+(string)ArraySize(g_allExports)+"/"+IntegerToString(passes)+" Above Threshold="+IntegerToString(fitterCount),"");
      LogOrPrint(reportMode                  ,"▶ Running unique set # ("+IntegerToString(i+1)+"). With Score="+DoubleToString(lastScore,1)
                                            +" Set Exports stored="+(string)ArraySize(g_allExports)+"/"+IntegerToString(passes)+" Above Threshold="+IntegerToString(fitterCount),Key,EA_Name,Server);

      int PositivePass=RunAndStoreSet(i,"Mode_Operation="+(string)OP_Standard+"\n"+"EA_Desc="+strT.Strat+"@{mode=EXPORT,"+"dt_BOOS_end="  +TimeToString(xmlData.startD,TIME_DATE)+","
                                                                                                        +"dt_FOOS_start="+TimeToString(xmlData.endD  +24*60*60,TIME_DATE)+fwdRangeMeta+(BlindExport ? ",blind=1" : "")+(ExportRank==GOAT_EXPORT_RANK_PF ? ",rank=pf" : "")+"}\n",reportMode,g_allExports,false,EXPORT_START_ATTEMPTS); // B49b (F8): rank=pf stamps the export
      //@{mode=EXPORT,dt_BOOS_end=2025.09.01,dt_FOOS_start=2025.09.30"; // Strategy Comment datetime dt_Back_OOS=0,dt_Fwrd_OOS=0;
      if(PositivePass==1)
      {
       profits++; consecNeg=0; consecErrors=0;
       int idx = ArraySize(g_allExports)-1;   // newest record is last element only added if PositivePass is 1
       if(g_allExports[idx].arf>=MinARF && g_allExports[idx].sr>=MinSR) {fitterCount++;  LogOrPrint(reportMode,"✅ Stored Set passed thresholds.",Key,EA_Name,Server);}
       else                                                                              LogOrPrint(reportMode,"⚠️ Not passing thresholds.",Key,EA_Name,Server);
      }
      else if(PositivePass==0) {losses++; consecNeg++; consecErrors=0;}
      else {errors++; consecErrors++;}
      passes++;
     }
     else {duplicates++; continue;}
     // 0. consecutive errors
     if(consecErrors>=EXPORT_ERROR_ABORTS) {LogOrPrint(reportMode,"❌ Consecutive export/tester start errors reached "+IntegerToString(consecErrors)+" – aborting export search.",Key,EA_Name,Server); break;}
     if(errors>=MAX_CONSEC_NEG*1.5) {LogOrPrint(reportMode,"❌ Too many errors while running tests – aborting search...",Key,EA_Name,Server); break;}
     // 1. Ten consecutive non-profit runs *anywhere*
     if(consecNeg>=MAX_CONSEC_NEG) {LogOrPrint(reportMode,"❌ 10 consecutive non-profitable runs – aborting search...",Key,EA_Name,Server); break;}
     // 2. Enough high-quality (“fitter”) sets collected
     if(fitterCount>=SetsToExport) {LogOrPrint(reportMode,"✅ Reached "+(string)SetsToExport+" desired sets target – stopping search...",Key,EA_Name,Server); break;}
     // 3. Enough positive sets but still hunting for fitter ones
     if(profits>=SetsToExport && fitterCount<SetsToExport)
     {
      if(lastScore<MinScore) {LogOrPrint(reportMode,"📉 Score dipped below ("+DoubleToString(MinScore,1)+") – Aborting further search for desired Exports...",Key,EA_Name,Server); break;}
      if((profits+losses)>=SetsToExport*2) {LogOrPrint(reportMode,"ℹ️ ️Extra Look-ahead complete – Aborting further search for desired Exports....",Key,EA_Name,Server); break;}
     }
     // At least SetsToExport passes should happen for complicated scenarios
     if((profits+losses)>=SetsToExport*1.5)
     {
      // 4. Quality slump after at least a winners
      if(profits>0 && lastScore<MinScore) {LogOrPrint(reportMode,"📉 Score dipped below ("+DoubleToString(MinScore,1)+") – Aborting further search for desired Exports...",Key,EA_Name,Server); break;}
      // 5. High rejection rate after at least three winners
      if(profits>0 && (double)profits/(profits+losses)<0.2)
      {LogOrPrint(reportMode,"🚫 Profit hit-rate less than 20% ("+DoubleToString(100.0*(double)profits/(profits+losses),1)
                                                                 +"%) – Aborting further search for desired Exports...",Key,EA_Name,Server); break;}
     }
     if(i==MathMin(25,ArraySize(xmlData.RowsUnique))-1) LogOrPrint(reportMode,"⚠️ No more sets available to run.",Key,EA_Name,Server);
     Sleep(99); ChartSetInteger(0, CHART_BRING_TO_TOP, true); Sleep(99);
    }
    LogOrPrint(reportMode,StringFormat("✅✅✅✅✅ Export sequence complete: %d attempts – %d profitable, %d losses, %d errors, %d duplicates, %d passed thresholds."
                                                                               ,passes,profits,losses,errors,duplicates,fitterCount),Key,EA_Name,Server);
    if(ArraySize(g_allExports)>0)
    {
     SortAndTrimExports(SetsToExport,MinARF,MinSR,g_allExports,ExportRank); // B49b (F8 OPT-01)
     if(AdjustLots)
     {
       LogOrPrint(reportMode,"⚠️ Lot Adjustment to Target DD is enabled. Rerunning Shorlisted Exports...",Key,EA_Name,Server);
       int j=0;profits=losses=errors=fitterCount=0;
       int consecAdjustmentErrors=0;
       ExportRecord AdjustedExports[];
      for(;j<ArraySize(g_allExports);j++)
      {
       if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return false;
       const ExportRecord r = g_allExports[j];
       double Lots_Old = StringToDouble(ParseSetFileForInput("Lots_Input=",r.setFile));
       if(Lots_Old<0) {LogOrPrint(reportMode,"❌ Problem getting valid lot size from the stored export. Skipping export...",Key,EA_Name,Server); continue;}
       double Lots_Adjusted = NormalizeLots(Lots_Old * (TargetDD / MathMax(r.dd,1.0)),strT.symbol);
     /*if(MathAbs(Lots_Old-Lots_Adjusted)<SymbolInfoDouble(strT.symbol,SYMBOL_VOLUME_MIN))
       {
        int n = ArraySize(AdjustedExports); ArrayResize(AdjustedExports,n+1);
        AdjustedExports[n] = r; // Saving already existing export as it is
        LogOrPrint(reportMode,"⚠️ Export Drawdown DD="+DoubleToString(r.dd,0)+" in set ("+IntegerToString(j+1)+") is almost equal to Target DD. Skipping export...",Key,EA_Name,Server);
        profits++; continue;
       }*/
       ShowPrompt("Processing Exports...","> Re-running the already stored set # ("+IntegerToString(j+1)+") to adjust export..."
                                             ,"Adjusted Set Exports stored="+(string)ArraySize(AdjustedExports)+"/"+IntegerToString(j),"");
       LogOrPrint(reportMode,"▶ Re-run start for stored set ("+IntegerToString(j+1)+") ARF="+DoubleToString(r.arf,3)+" DD="+DoubleToString(r.dd,3)
                                                                               +" OldLots="+DoubleToString(Lots_Old,2)+" → NewLots="+DoubleToString(Lots_Adjusted,2),Key,EA_Name,Server);
       int PositivePass=RunAndStoreSet(g_allExports[j].rowIndex,"Mode_Operation="+(string)OP_Standard+"\nLots_Input="+DoubleToString(Lots_Adjusted,2)+"\n",reportMode,AdjustedExports,false,EXPORT_START_ATTEMPTS);
       if(PositivePass==1)
       {
        profits++; consecAdjustmentErrors=0;
        int idx = ArraySize(AdjustedExports)-1;   // newest record is last element only added if PositivePass is 1
        if(AdjustedExports[idx].arf>=MinARF && AdjustedExports[idx].sr>=MinSR) fitterCount++;
       }
       else if(PositivePass==0) {losses++; consecAdjustmentErrors=0;}
       else {errors++; consecAdjustmentErrors++;}
       if(PositivePass<=0) LogOrPrint(reportMode,"❌ Re-run FAILED/Negative for row "+(string)(r.rowIndex+1),Key,EA_Name,Server);
       if(consecAdjustmentErrors>=EXPORT_ERROR_ABORTS) {LogOrPrint(reportMode,"❌ Consecutive lot-adjustment export/tester start errors reached "+IntegerToString(consecAdjustmentErrors)+" – aborting adjustment reruns.",Key,EA_Name,Server); break;}
      }
      LogOrPrint(reportMode,StringFormat("✅✅✅✅✅ Export Adjustment sequence complete: %d attempts – %d profitable, %d losses, %d errors, %d passed thresholds"
                                                                                            ,j,profits,losses,errors,fitterCount),Key,EA_Name,Server);
      if(ArraySize(AdjustedExports)>0)
      {
       SortAndTrimExports(SetsToExport,MinARF,MinSR,AdjustedExports,ExportRank); // B49b (F8 OPT-01)
       if(MoveKeptExports(AdjustedExports,GoatOptDeployPath(EA_Name,Server))) LogOrPrint(reportMode,"✅ All Shortlisted and Adjusted Exports migrated & saved.",Key,EA_Name,Server);
       else                                     LogOrPrint(reportMode,"❌ Problem migrating the adjusted export package.",Key,EA_Name,Server);
#ifdef GOAT_EVIDENCE_END_V149
       GoatEvidenceEndCheckExports(AdjustedExports,evidenceEnd,reportMode);
#endif
      }
      else {LogOrPrint(reportMode,"❌ zero adjusted exports available after the export cycle.",Key,EA_Name,Server);}
     }
     else
     {
      if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return false;
      if(MoveKeptExports(g_allExports,GoatOptDeployPath(EA_Name,Server))) LogOrPrint(reportMode,"✅ All Shortlisted Exports migrated & saved.",Key,EA_Name,Server);
      else                                  LogOrPrint(reportMode,"❌ Problem migrating the finalized export package.",Key,EA_Name,Server);
#ifdef GOAT_EVIDENCE_END_V149
      GoatEvidenceEndCheckExports(g_allExports,evidenceEnd,reportMode);
#endif
     }
    }
    else {LogOrPrint(reportMode,"❌ zero exports available after the export cycle.",Key,EA_Name,Server);}
   }
   else {LogOrPrint(reportMode,"DEINIT: ❌ Failed to Initialize Tester for exporting SETs. Aborting...",Key,EA_Name,Server); return false;}
   return (ArraySize(g_allExports)>0); // true = exported ≥1 profitable set
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int RunAndStoreSet(int rowInd,string mode,bool reportMode,ExportRecord &expArr[],bool Init=false,const int startAttempts=20)
  {
   if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return -1;
   string captureId="export-"+(string)(long)TimeLocal()+"-"+(string)GetMicrosecondCount()+"-"+(string)rowInd;
   if(!GoatSeqSafeId(captureId)) {LogOrPrint(reportMode,"Invalid generated export identity; no tester start issued",Key,EA_Name,Server);return -1;}
   string attemptRoot=GoatSeqAttemptRoot(captureId);
   if(attemptRoot=="") return -1;
   string sequenceSetting=FetchExportSetting("IncludeSequenceData",Key,EA_Name,Server);
   bool capture=!Init && (sequenceSetting=="" || sequenceSetting=="1");
   if(capture)
     {
      string pendingRoot="GOATSequencePending\\"+captureId;
      GoatSeqMakePath(pendingRoot);
      if(!GoatSeqAtomicText(pendingRoot+"\\source-inputs.set",xmlData.getInputsSettingString(rowInd))) return -1;
     }
   mode="Sequence_Export_Enabled="+(capture?"true":"false")+"\nSequence_Export_Id="+captureId+
        "\nSequence_Export_Start="+strT.fromDate+"\nSequence_Export_End="+strT.toDate+
        "\nSequence_Export_Model="+strT.Model+"\n"+mode;
   mode="Sequence_Export_Account_Rows=true\n"+mode; // B58 account-rows: named, so an export never inherits a hold-up's false from the terminal's tester inputs (GOAT-EA#250)
   mode="Sequence_Export_Marks_Seconds=60\n"+mode; // B60 marks-interval: named, so an export never inherits a hold-up's 3600 from the terminal's tester inputs (GOAT-EA#250)
   mode="Sequence_Export_Event_Rows=all\n"+mode; // B61 event-rows: named, so an export never inherits a hold-up's live from the terminal's tester inputs (GOAT-EA#250)
   string exports[];
   mode="Chart_Headless=false\n"+mode; // B58 headless: named, so an export run never inherits a comparison's true from the terminal's tester inputs (GOAT-EA#250)

   if(!StartTester(rowInd,mode,reportMode,startAttempts)) {LogOrPrint(reportMode,"❌ Failed to Configure and/or Start the Strategy Tester after "+IntegerToString(startAttempts)+" start attempt(s). Skipping...",Key,EA_Name,Server); return -1;}

   const datetime t0 = TimeLocal();
   while(!GoatSeqAttemptReady(attemptRoot,capture,exports))
   {
    if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return -1;
    Sleep(500);
    if(TimeLocal()-t0 > 250) // 200 sec watchdog
    {
     if(!MTTESTER::IsIdle())
     {
      if(TimeLocal()-t0 > 500)
      {
       LogOrPrint(reportMode,"❌ Strategy Tester running for 500 seconds timed out waiting to become idle – aborting this set",Key,EA_Name,Server); return -1;
      }
      continue; // still running but <500s: keep waiting
     }
     LogOrPrint(reportMode,"❌ Export timeout 250 seconds – aborting this set",Key,EA_Name,Server); return -1;
    }
   }
   if(!reportMode && GlobalVariableGet(GOAT_BATCH_CANCELLED_GV)!=0.0) return -1;
   LogOrPrint(reportMode," Export found in "+(string)((long)TimeLocal()-(long)t0)+"s: "+FileNameOnly(exports[0]),Key,EA_Name,Server);

   double profit=FetchMetric(exports[0],"Prf");
   double trades=FetchMetric(exports[0],"Trds");

   if(Init && DoubleToString(profit,0)==DoubleToString(xmlData.Rows[0].back_profit,0)
      && DoubleToString(trades,0)==DoubleToString(xmlData.Rows[0].back_trades,0))
   {
    ShowPrompt("Processing Optimization...","Top Set Verified","Running more sets for export...",""); Sleep(999);
    LogOrPrint(reportMode,"DEINIT: ✅ Top Set Export Verified, Export Profit="+DoubleToString(profit,0)+" Back Profit="+DoubleToString(xmlData.Rows[0].back_profit,0)
                                                           +", Export Trades="+DoubleToString(trades,0)+" Back Trades="+DoubleToString(xmlData.Rows[0].back_trades,0),Key,EA_Name,Server); return 1;
   }
   else if(Init) {
    ShowPrompt("Processing Optimization...","Top set check didn't match the report.","Running more sets for export...",""); Sleep(999);
    LogOrPrint(reportMode,"DEINIT: ❌ Export verification failed, Export Profit="+DoubleToString(profit,0)+" Back Profit="+DoubleToString(xmlData.Rows[0].back_profit,0)
                                                              +", Export Trades="+DoubleToString(trades,0)+" Back Trades="+DoubleToString(xmlData.Rows[0].back_trades,0),Key,EA_Name,Server); return 0;}

   // B44 item 5: with BlindExport the profit floor, SR and ARF (so the thresholds and SortAndTrimExports) are the
   // fit+FWD window's, from the export's own "; RANKED" line. BOOS and FOOS stay in the export for the gates.
   double rank_pl=0.0,rank_sr=0.0,rank_arf=0.0;
   if(BlindExport)
   {
    string rank_set="";
    for(int k=0;k<ArraySize(exports);k++) if(StringFind(exports[k],".set",0)!=-1) rank_set=exports[k];
    if(rank_set=="" || !GoatReadRankedLine(GoatExportReadTextCommon(rank_set,0),rank_pl,rank_sr,rank_arf))
    {LogOrPrint(reportMode,"❌ Blind export has no fit+FWD ranking line: "+FileNameOnly(exports[0])+". Skipping...",Key,EA_Name,Server); return -1;}
    profit=rank_pl;
   }
   // B49b:begin f8-rank-readback
   // F8 (Claude-Mac 6469934085): with ExportRank=PF the run is told rank=pf through EA_Desc's meta. If that meta were
   // ever cut short, the export would say rank:arf_sr while the trim ranks it on PF, so it is refused, never mislabelled.
   if(g_GoatExporterRank==GOAT_EXPORT_RANK_PF)
   {
    string stamp_set="";
    for(int k=0;k<ArraySize(exports);k++) if(StringFind(exports[k],".set",0)!=-1) stamp_set=exports[k];
    if(stamp_set=="" || !GoatExportStampSays(GoatExportReadTextCommon(stamp_set,0),"pf"))
    {LogOrPrint(reportMode,"❌ Export is not stamped rank:pf while ExportRank=PF: "+FileNameOnly(exports[0])+". Skipping...",Key,EA_Name,Server); return -1;}
   }
   // B49b:end f8-rank-readback
   if(profit>0)
   {
    // move first, because MoveExports rewrites paths
    string exportSrcRoot=attemptRoot;
    if(!MoveExportsFromRoot(exportSrcRoot,GoatOptExportsPath(EA_Name,Server)+"\\"+strT.Strat+"\\"+strT.symbol,exports)) {LogOrPrint(reportMode,"❌ Failed to move Exports: "+FileNameOnly(exports[0]),Key,EA_Name,Server); return -1;}
    // identify csv vs set in their new locations
    string csv="",set="";
    for(int k=0;k<ArraySize(exports);k++)
    {
     if(StringFind(exports[k],".csv",0)!=-1) csv=exports[k];
     if(StringFind(exports[k],".set",0)!=-1) set=exports[k];
    }
    if(csv=="" || set=="") {LogOrPrint(reportMode," ❌ csv/set pair incomplete for Set # "+(string)rowInd,Key,EA_Name,Server); return -1;}
    // allocate new slot & fill
    int n = ArraySize(expArr); ArrayResize(expArr,n+1);

    expArr[n].csvFile  = csv;
    expArr[n].setFile  = set;
    expArr[n].rowIndex = rowInd;
    expArr[n].trds     = FetchMetric(exports[0],"Trds");
    expArr[n].prf      = FetchMetric(exports[0],"Prf");
    expArr[n].dd       = FetchMetric(exports[0],"DD");
    expArr[n].pf       = FetchMetric(exports[0],"PF");
    expArr[n].sr       = (BlindExport ? rank_sr  : FetchMetric(exports[0],"SR"));
    expArr[n].arf      = (BlindExport ? rank_arf : FetchMetric(exports[0],"ARF"));

    LogOrPrint(reportMode,"✅ Stored Set "+(string)(rowInd+1)+" Profit="+DoubleToString(expArr[n].prf,0)+" DD=" +DoubleToString(expArr[n].dd,0)
                                                             +" SR="    +DoubleToString(expArr[n].sr,2) +" ARF="+DoubleToString(expArr[n].arf,3)
                                                             +(BlindExport ? " (ranked on fit+FWD: PL="+DoubleToString(rank_pl,0)+")" : ""),Key,EA_Name,Server);
    return 1;
   }
   else
   {
    DeleteExports(exports);
    LogOrPrint(reportMode,"⚠️ Export Profit="+DoubleToString(profit,0)+(BlindExport ? " on fit+FWD" : "")+"<0, Discarding completed Set (incomplete evidence retained)",Key,EA_Name,Server); return 0;
   }
   return -1;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49b:begin F4
// F4, exits without a tick (goatai#2587 6433828681; Claude-Mac 6433854745 ruling 2: live-only, no input, a demo drill;
// round 2, Claude-Mac 6463573729).
// B49a runs the session end, the Friday close and the money and equity stops only inside OnTick's per-second block, so
// a symbol that stops ticking inside an open session (a quiet Friday close, a feed gap) keeps its positions. On a live
// trading chart, once no real tick has arrived for GOAT_NO_TICK_MS, the timer runs that block, and nothing else of
// OnTick: no trailing, no signals, no entries (GoatTickBody returns right after it). The bias exits are not covered: the
// bias wire is read only in the minute block, which the timer skips, and a timer run never handles a bias stop-out edge,
// so it never arms a bias rescue or moves SL/TP on a stale quote (the next real tick handles the edge). It runs only when:
// - a real OnTick event has arrived on this chart since OnInit (OnInit's own OnTick() call is not one) and the terminal
//   is connected (GoatNoTickDue);
// - its clock, the last real tick's TimeCurrent() plus the GetTickCount64() time elapsed since (monotonic and anchored to
//   the broker's quotes, never the PC's clock), is still on that tick's server day: the day's start (IsNewDay, which the
//   timer answers false) is never skipped, so the daily stops never read yesterday's start across midnight;
// - the symbol's trade session is open at that clock (SymbolInfoSessionTrade): never over a weekend or a closed session,
//   so the account equity moving off-session (crypto on the same account) never latches a stop at the Sunday gap;
// - no market-closed refusal is backing it off (GOAT_NO_TICK_BACKOFF_MIN_MS, doubling to _MAX_MS; a real tick clears it).
// At most once per GOAT_NO_TICK_MS; each ticket it tries to close is logged at most once a minute. Never in the tester, a
// read-only monitor or the batch/dashboard modes, so tester parity holds by construction.
#define GOAT_NO_TICK_MS 5000
#define GOAT_NO_TICK_BACKOFF_MIN_MS 60000
#define GOAT_NO_TICK_BACKOFF_MAX_MS 900000
ulong    g_GoatLastTickMs=0,g_GoatLastNoTickRunMs=0,g_GoatNoTickBackoffUntilMs=0,g_GoatNoTickBackoffMs=0;
datetime g_GoatLastTickTime=0;
ulong    g_GoatNoTickLogTicket[16],g_GoatNoTickLogMs[16];
void GoatNoTickStamp(void) // OnTick: a real tick event
  {
   g_GoatLastTickMs=GetTickCount64(); g_GoatLastTickTime=TimeCurrent();
   g_GoatNoTickBackoffUntilMs=0; g_GoatNoTickBackoffMs=0;
  }
void GoatNoTickForget(void) // OnInit: a (re-)init has seen no tick yet, whatever an earlier symbol or timeframe saw
  {
   g_GoatLastTickMs=0; g_GoatLastTickTime=0;
   g_GoatNoTickBackoffUntilMs=0; g_GoatNoTickBackoffMs=0;
  }
datetime GoatNoTickClock(const ulong now_ms)
  {
   return g_GoatLastTickTime+(datetime)((now_ms-g_GoatLastTickMs)/1000);
  }
bool GoatNoTickDue(const bool tester,const bool monitor,const bool connected,const ulong now_ms)
  {
   if(tester || monitor || !connected || g_GoatLastTickMs==0) return false; // the stamp sets and clears both
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return false;
   if(now_ms<g_GoatNoTickBackoffUntilMs) return false;
   return now_ms-g_GoatLastTickMs>=GOAT_NO_TICK_MS && now_ms-g_GoatLastNoTickRunMs>=GOAT_NO_TICK_MS;
  }
bool GoatNoTickSameDay(const datetime clock)
  {
   return (long)clock/86400==(long)g_GoatLastTickTime/86400;
  }
bool GoatNoTickSessionOpen(const string symbol,const datetime clock)
  {
   if(SymbolInfoInteger(symbol,SYMBOL_TRADE_MODE)==SYMBOL_TRADE_MODE_DISABLED) return false;
   MqlDateTime s; TimeToStruct(clock,s);
   long sec=s.hour*3600+s.min*60+s.sec;
   datetime from,to;
   for(uint i=0;SymbolInfoSessionTrade(symbol,(ENUM_DAY_OF_WEEK)s.day_of_week,i,from,to);i++)
     {
      long f=(long)from,t=(long)to;
      if(f<t ? (sec>=f && sec<t) : (sec>=f || sec<t)) return true; // a session past midnight ends before it starts
     }
   return false;
  }
void GoatNoTickTimer(void)
  {
   ulong now_ms=GetTickCount64();
   if(!GoatNoTickDue(MQLInfoInteger(MQL_TESTER)!=0,g_GoatStudioReadOnlyMonitor,TerminalInfoInteger(TERMINAL_CONNECTED)!=0,now_ms)) return;
   datetime clock=GoatNoTickClock(now_ms);
   if(!GoatNoTickSameDay(clock) || !GoatNoTickSessionOpen(_Symbol,clock)) return;
   g_GoatLastNoTickRunMs=now_ms;
   g_GoatNoTickRun=true;
   GoatTickBody();
   g_GoatNoTickRun=false;
  }
// A close the market refuses backs the timer off; one refusal per back-off window counts, however many tickets it tried.
void GoatNoTickRefused(const uint retcode)
  {
   if(retcode!=TRADE_RETCODE_MARKET_CLOSED && retcode!=TRADE_RETCODE_TRADE_DISABLED) return;
   ulong now_ms=GetTickCount64();
   if(now_ms<g_GoatNoTickBackoffUntilMs) return;
   ulong next=g_GoatNoTickBackoffMs*2;
   if(next<GOAT_NO_TICK_BACKOFF_MIN_MS) next=GOAT_NO_TICK_BACKOFF_MIN_MS;
   if(next>GOAT_NO_TICK_BACKOFF_MAX_MS) next=GOAT_NO_TICK_BACKOFF_MAX_MS;
   g_GoatNoTickBackoffMs=next; g_GoatNoTickBackoffUntilMs=now_ms+next;
  }
// Once a minute per ticket; a 17th ticket inside its minute shares the slots' silence.
void GoatNoTickCloseLog(const ulong ticket,const int op)
  {
   ulong now_ms=GetTickCount64();
   int slot=-1,spare=-1;
   for(int i=0;i<16 && slot<0;i++)
     {
      if(g_GoatNoTickLogTicket[i]==ticket) slot=i;
      else if(spare<0 && (g_GoatNoTickLogTicket[i]==0 || now_ms-g_GoatNoTickLogMs[i]>=60000)) spare=i;
     }
   if(slot<0) {if(spare<0) return; slot=spare; g_GoatNoTickLogTicket[slot]=ticket; g_GoatNoTickLogMs[slot]=0;}
   if(g_GoatNoTickLogMs[slot]!=0 && now_ms-g_GoatNoTickLogMs[slot]<60000) return;
   g_GoatNoTickLogMs[slot]=now_ms;
   Print(StringFormat("GOAT no-tick close: ticket=%I64u op=%d magic=%d clock=%s last_tick_age_ms=%I64u build_id=%s",
      ticket,op,MAGIC1,TimeToString(GoatNoTickClock(g_GoatLastNoTickRunMs),TIME_DATE|TIME_SECONDS),now_ms-g_GoatLastTickMs,GOAT_BUILD_ID));
  }
// B49b:end F4
// B49b:begin lag-a
// LAG-A, the lag hotfix's safeguards (Fix_FeedGuard, default Off): right whatever makes a terminal fall behind, the EA's
// work or the host. All time logic keys on TimeCurrent(), the last tick the terminal has processed, so a terminal hours
// behind ends its sessions hours late, sends the Friday close into a closed market, drops it at the next day's reset and
// can open on old signals. On a live trading chart (GoatManageOnlyLive: never the tester, optimization, forward pass,
// batch, dashboard or an export), under the flag:
// - a server clock, TimeTradeServer() and never earlier than the broker's last tick (GoatServerClock), decides the day's
//   reset and the per-second block's session, Friday and day-end logic. The block is entered exactly as before: IsNewSecond
//   and every sampler stay on the feed's clock (GoatFeedClockServer swaps the clock inside the day and per-second blocks
//   only, GoatFeedClockFeed puts it back), so this group changes WHEN a session ends, never how often anything is checked;
// - the no-tick timer's clock counts from the server clock at the last tick, not from a stale tick's time (GoatFeedGuardStamp);
// - feed age is that clock minus the newest tick of the chart's symbol, read at each real tick: over GOAT_FEED_AGE_GUARD_S,
//   or unreadable, no new sequence, promotion, virtual level or positive add (GoatEntriesHeld, in DashboardEntryAllowed and
//   SEQUENCE::Add_Level, the only way to OpenPosition). Anything that reduces exposure passes: closes, stops, MLPS and trailing
//   never read it, and Add_Level's negative-lot unwind runs ahead of its second check. An OnTick on a quiet symbol carries a fresh
//   tick, so a quiet market does not trip it; a PC clock more than 30 s from the broker's does, and says so;
// - a Friday close that leaves positions open stays owed (GoatCloseOwed*): it survives the day reset and a restart (the state
//   file) and holds entries. On the day it armed it retries while the session is open, backing off on a market-closed refusal.
//   After the weekend it goes on the first tick at least GOAT_CLOSE_OWED_SETTLE_MS after the first later quote, unconditionally:
//   no session table and no spread check, so neither can stall it (a spread check is ruled out; the wait is the open's wide
//   spread). A quote that is not the open must not spend the wait: a market-shut refusal restarts it, and so does a tick after a gap
//   of GOAT_CLOSE_OWED_QUOTE_GAP_MS, since a stray tick before the open would otherwise leave no wait on the real first tick. Another
//   stop's close is never withheld for it. F3's GoatCloseFailureLog still logs each failing ticket; F3's
//   ClosePendingPump only covers an ended sequence, and a stop-out's close never reaches it, so nothing here repeats it;
// - until the first real tick after connect a real tick's body does not run (g_GoatFeedSynced): TimeTradeServer's offset is not
//   known before it, so a restart would stamp the wrong server day (losing the day's state and a latched stop), could read a true
//   Saturday 00:00-02:00 as Friday and arm an owed close, or read a negative-offset server ahead. TimeTradeServer minus TimeGMT
//   cannot tell, since a UTC broker reads 0. A disconnect re-arms it. F4's no-tick run is exempt: its clock is the last real tick's
//   server clock plus the monotonic time since, and it cannot run before a real tick (GoatNoTickDue), so a blip never costs the exits;
// - raw TimeTradeServer minus TimeCurrent is watched at each real tick and written as clock_skew_s. Below -10 s the PC is behind
//   the broker: logged once per episode, at most once a minute. Below -30 s for GOAT_CLOCK_SLOW_HOLD_MS: entries held. A PC ahead moves
//   every end early by that much and cannot be told from lag, so it is never refused on; clock_skew_floor_s, the lowest skew since the
//   last status write, shows it as a steady positive number, and a floor at or over GOAT_CLOCK_FAST_LOG_S for GOAT_CLOCK_FAST_WRITES
//   writes in a row logs once per episode;
// - when a hold starts, virtual candidates end, and so do real sequences still on a paper level (Active, not Traded), so an old
//   candidate never places its first order once the hold lifts;
// - a status file (GoatStatusFlush, every GOAT_STATUS_WRITE_MS from the timer) says the feed age. It is new: this build had
//   no per-chart status file, and the restart state file must not rewrite itself on a number that always changes.
#define GOAT_FEED_AGE_GUARD_S 30
#define GOAT_CLOSE_OWED_RETRY_MS 1000
#define GOAT_STATUS_VERSION 1
#define GOAT_STATUS_WRITE_MS 15000
#define GOAT_CLOSE_OWED_SETTLE_MS 300000
#define GOAT_CLOSE_OWED_QUOTE_GAP_MS 1800000
#define GOAT_CLOCK_FAST_LOG_S 10
#define GOAT_CLOCK_FAST_WRITES 4
#define GOAT_CLOCK_SLOW_LOG_S 10
#define GOAT_CLOCK_SLOW_HOLD_S 30
#define GOAT_CLOCK_SLOW_HOLD_MS 60000
datetime    g_GoatServerNow=0;                // the server clock of this GoatTickBody run
datetime    g_GoatFeedTmSaved=0;              // the feed clock while the server clock is swapped in
MqlDateTime g_GoatFeedStmSaved;
int         g_GoatFeedAgeS=-1;                // at the last real tick; -1: unreadable, or no tick yet
bool        g_GoatFeedHeldLogged=false;
ulong       g_GoatFeedLogMs=0;
bool        g_GoatCloseOwed=false;            // a Friday close left positions open
bool        g_GoatCloseOwedStop=false;        // the owed close raised StopOut_Flag itself, so settling lowers it
bool        g_GoatCloseFridayFired=false;     // this per-second block's Friday action was Close
datetime    g_GoatCloseOwedSince=0;
ulong       g_GoatCloseOwedNextMs=0,g_GoatCloseOwedBackoffMs=0;
ulong       g_GoatCloseOwedQuoteMs=0;         // when the first quote after the weekend was seen; 0: not yet
ulong       g_GoatCloseOwedTickMs=0;          // the last real tick while owed
bool        g_GoatCloseOwedDue=false;         // this block's answer: read by the send straight after it is set
datetime    g_GoatCloseOwedStopTime=0;        // LastStopoutTime when the owed close raised its stop: settling puts it back
bool        g_GoatCloseRealStop=false;        // this block's stop-out came from somewhere other than the Friday close
bool        g_GoatFeedSynced=false;           // a real tick has arrived since connect
bool        g_GoatEntriesWereHeld=false;
long        g_GoatClockSkewS=0,g_GoatClockFloorS=0;
bool        g_GoatClockFloorSet=false,g_GoatClockSlowLogged=false,g_GoatClockSlowHeld=false;
ulong       g_GoatClockSlowSinceMs=0,g_GoatClockSlowLogMs=0;
int         g_GoatClockFastWrites=0;
bool        g_GoatClockFastLogged=false;
ulong       g_GoatStatusWrittenMs=0;
bool        g_GoatStatusFailLogged=false;
bool GoatFeedGuardLive(void)
  {
   return(Fix_FeedGuard==GoatFix_On && GoatManageOnlyLive());
  }
datetime GoatServerClock(void)
  {
   datetime srv_clock=TimeTradeServer(),srv_last=TimeCurrent();
   return(srv_clock>srv_last ? srv_clock : srv_last);
  }
int GoatFeedAge(const datetime srv_clock)
  {
   MqlTick feed_tick;
   if(!SymbolInfoTick(_Symbol,feed_tick) || feed_tick.time==0) return -1;
   long feed_age=(long)srv_clock-(long)feed_tick.time;
   return (feed_age<0 ? 0 : (int)feed_age);
  }
// OnTick, right after GoatNoTickStamp: the no-tick timer's clock counts from here.
void GoatFeedGuardStamp(void)
  {
   if(!GoatFeedGuardLive()) return;
   if(g_GoatFeedInitDone && TerminalInfoInteger(TERMINAL_CONNECTED)!=0) g_GoatFeedSynced=true;
   if(g_GoatFeedSynced) g_GoatLastTickTime=GoatServerClock();
  }
// At each real tick: the raw skew, whatever GoatServerClock's floor hides. Only a PC behind the broker is provable.
void GoatClockSkewWatch(const ulong now_ms)
  {
   g_GoatClockSkewS=(long)TimeTradeServer()-(long)TimeCurrent();
   if(!g_GoatClockFloorSet || g_GoatClockSkewS<g_GoatClockFloorS) {g_GoatClockFloorS=g_GoatClockSkewS; g_GoatClockFloorSet=true;}
   if(g_GoatClockSkewS>=-GOAT_CLOCK_SLOW_LOG_S) g_GoatClockSlowLogged=false; // cleared: the next episode says so too
   if(g_GoatClockSkewS<-GOAT_CLOCK_SLOW_LOG_S && !g_GoatClockSlowLogged && (g_GoatClockSlowLogMs==0 || now_ms-g_GoatClockSlowLogMs>=60000))
     {
      g_GoatClockSlowLogged=true; g_GoatClockSlowLogMs=now_ms;
      Print("GOAT clock: this PC reads ",IntegerToString(g_GoatClockSkewS)," s against the broker's last tick. Below -",IntegerToString(GOAT_CLOCK_SLOW_HOLD_S)," s for a minute, entries are held");
     }
   if(g_GoatClockSkewS>=-GOAT_CLOCK_SLOW_HOLD_S)
     {
      g_GoatClockSlowSinceMs=0;
      if(g_GoatClockSlowHeld) Print("GOAT clock: skew ",IntegerToString(g_GoatClockSkewS)," s, no longer holding entries");
      g_GoatClockSlowHeld=false;
      return;
     }
   if(g_GoatClockSlowSinceMs==0) g_GoatClockSlowSinceMs=now_ms;
   if(g_GoatClockSlowHeld || now_ms-g_GoatClockSlowSinceMs<GOAT_CLOCK_SLOW_HOLD_MS) return;
   g_GoatClockSlowHeld=true;
   Print("GOAT clock: skew ",IntegerToString(g_GoatClockSkewS)," s sustained: new_trades=refused adds=frozen closes_stops_mlps=continue");
  }
// From the status flush, before the floor restarts: a floor that stays up is a fast clock or a terminal that stays behind. Said once
// per episode, and never refused on: the two cannot be told apart, and refusing on a fast clock would stop a healthy terminal.
void GoatClockFastWatch(void)
  {
   if(!g_GoatClockFloorSet) return;
   if(g_GoatClockFloorS<GOAT_CLOCK_FAST_LOG_S) {g_GoatClockFastWrites=0; g_GoatClockFastLogged=false; return;}
   g_GoatClockFastWrites++;
   if(g_GoatClockFastLogged || g_GoatClockFastWrites<GOAT_CLOCK_FAST_WRITES) return;
   g_GoatClockFastLogged=true;
   Print("GOAT clock: TimeTradeServer has read at least ",IntegerToString(g_GoatClockFloorS)," s ahead of the broker's last tick for a minute: a fast PC clock (session, day and Friday ends move early by that much) or a terminal behind. Nothing is refused on it");
  }
// At each real tick while owed: the first quote after the weekend starts the wait. A later day on the symbol's own tick is that
// quote. In a backlog over the open no such tick has been processed yet, and a stale tick proves nothing, so the server day and
// the session table stand in for it there; either way the send itself reads neither.
void GoatCloseOwedQuoteWatch(const bool feed_held,const ulong now_ms)
  {
   if(!g_GoatCloseOwed) return;
   if(g_GoatCloseOwedTickMs!=0 && now_ms-g_GoatCloseOwedTickMs>=GOAT_CLOSE_OWED_QUOTE_GAP_MS) g_GoatCloseOwedQuoteMs=0; // that quote was not the open
   g_GoatCloseOwedTickMs=now_ms;
   if(g_GoatCloseOwedQuoteMs!=0) return;
   long owed_day=(long)g_GoatCloseOwedSince/86400;
   MqlTick feed_tick;
   bool later_quote=(SymbolInfoTick(_Symbol,feed_tick) && (long)feed_tick.time/86400>owed_day);
   bool stale_open=(feed_held && (long)g_GoatServerNow/86400>owed_day && GoatNoTickSessionOpen(_Symbol,g_GoatServerNow));
   if(!later_quote && !stale_open) return;
   g_GoatCloseOwedQuoteMs=now_ms; g_GoatCloseOwedNextMs=0; g_GoatCloseOwedBackoffMs=0;
   Print("GOAT close owed: first quote after the weekend on ",_Symbol,"; the close goes on the first tick from ",IntegerToString(GOAT_CLOSE_OWED_SETTLE_MS/1000)," s");
  }
// GoatTickBody, right after the clock line: this run's server clock and, on a real tick, the feed age.
void GoatFeedGuardTick(void)
  {
   if(!GoatFeedGuardLive()) return;
   g_GoatServerNow=(g_GoatNoTickRun ? tm_cur : GoatServerClock());
   if(g_GoatNoTickRun) return;
   g_GoatFeedAgeS=GoatFeedAge(g_GoatServerNow);
   bool feed_held=(g_GoatFeedAgeS<0 || g_GoatFeedAgeS>GOAT_FEED_AGE_GUARD_S);
   ulong now_ms=GetTickCount64();
   GoatClockSkewWatch(now_ms);
   GoatCloseOwedQuoteWatch(feed_held,now_ms);
   // A fresh tick means quotes are flowing, not that trading is open (a broker's quote session can outlast its trade session):
   // it caps an owed close's wait at the shortest step, so it never asks every second, and never waits 15 min on a live market.
   if(!feed_held && g_GoatCloseOwedNextMs>now_ms+GOAT_NO_TICK_BACKOFF_MIN_MS) {g_GoatCloseOwedNextMs=now_ms+GOAT_NO_TICK_BACKOFF_MIN_MS; g_GoatCloseOwedBackoffMs=0;}
   if(feed_held==g_GoatFeedHeldLogged) return;
   if(g_GoatFeedLogMs!=0 && now_ms-g_GoatFeedLogMs<60000) return;
   g_GoatFeedLogMs=now_ms; g_GoatFeedHeldLogged=feed_held;
   if(feed_held) Print("GOAT feed guard: feed_age_s=",IntegerToString(g_GoatFeedAgeS)," guard_s=",IntegerToString(GOAT_FEED_AGE_GUARD_S)," symbol=",_Symbol," new_trades=refused adds=frozen closes_stops_mlps=continue");
   else          Print("GOAT feed guard: feed_age_s=",IntegerToString(g_GoatFeedAgeS)," back within guard_s=",IntegerToString(GOAT_FEED_AGE_GUARD_S)," symbol=",_Symbol,"; new trades and adds resume");
  }
// The server clock inside the day block and the per-second block only.
void GoatFeedClockServer(void)
  {
   if(!GoatFeedGuardLive()) return;
   g_GoatFeedTmSaved=tm_cur; g_GoatFeedStmSaved=stm_cur;
   tm_cur=g_GoatServerNow; TimeToStruct(tm_cur,stm_cur);
  }
void GoatFeedClockFeed(void)
  {
   if(!GoatFeedGuardLive()) return;
   tm_cur=g_GoatFeedTmSaved; stm_cur=g_GoatFeedStmSaved;
  }
bool GoatEntriesHeld(void)
  {
   if(!GoatFeedGuardLive()) return false;
   return(g_GoatCloseOwed || g_GoatClockSlowHeld || g_GoatFeedAgeS<0 || g_GoatFeedAgeS>GOAT_FEED_AGE_GUARD_S);
  }
// GoatTickBody, on a real tick: a hold that starts ends the virtual candidates, so none is promoted on an old signal when it lifts.
void GoatEntriesHoldWatch(void)
  {
   if(!GoatFeedGuardLive() || g_GoatNoTickRun) return;
   bool hold_now=GoatEntriesHeld();
   if(hold_now && !g_GoatEntriesWereHeld)
     {
      if(Seq_Buy_Virtual.Active)  Seq_Buy_Virtual.End_Sequence("Feed guard hold");
      if(Seq_Sell_Virtual.Active) Seq_Sell_Virtual.End_Sequence("Feed guard hold");
      if(Seq_Buy.Active && !Seq_Buy.Traded)   Seq_Buy.End_Sequence("Feed guard hold");
      if(Seq_Sell.Active && !Seq_Sell.Traded) Seq_Sell.End_Sequence("Feed guard hold");
     }
   g_GoatEntriesWereHeld=hold_now;
  }
void GoatCloseOwedClear(void)
  {
   g_GoatCloseOwed=false; g_GoatCloseOwedStop=false; g_GoatCloseOwedSince=0; g_GoatCloseOwedStopTime=0;
   g_GoatCloseOwedNextMs=0; g_GoatCloseOwedBackoffMs=0; g_GoatCloseOwedQuoteMs=0; g_GoatCloseOwedTickMs=0;
  }
// Before the stop-out block: once due, the owed close takes B49a's own close path, past the day reset that cleared the flag. Due, the
// day it armed: while the session is open. After the weekend: the first tick from the wait, reading no session table or spread.
void GoatCloseOwedAssert(const int open_count)
  {
   if(!g_GoatCloseOwed || !GoatFeedGuardLive()) return;
   ulong now_ms=GetTickCount64();
   g_GoatCloseOwedDue=(now_ms>=g_GoatCloseOwedNextMs && (g_GoatCloseOwedQuoteMs!=0 ? now_ms-g_GoatCloseOwedQuoteMs>=GOAT_CLOSE_OWED_SETTLE_MS
                       : ((long)g_GoatServerNow/86400==(long)g_GoatCloseOwedSince/86400 && GoatNoTickSessionOpen(_Symbol,g_GoatServerNow))));
   if(open_count==0 || StopOut_Flag || !g_GoatCloseOwedDue) return;
   StopOut_Flag=true; g_GoatCloseOwedStop=true; g_GoatCloseOwedStopTime=LastStopoutTime;
   Print("GOAT close owed: sending the Friday close owed since ",TimeToString(g_GoatCloseOwedSince,TIME_DATE|TIME_SECONDS)," open=",IntegerToString(open_count)," close_errors=",IntegerToString(closeErrors)," symbol=",_Symbol);
  }
// After the stop-out block: a Friday close that left positions open becomes owed, loudly; flat settles it.
void GoatCloseOwedAfter(const int open_count)
  {
   if(!GoatFeedGuardLive()) return;
   bool fired=g_GoatCloseFridayFired;
   g_GoatCloseFridayFired=false;
   if(fired && open_count>0)
     {
      if(!g_GoatCloseRealStop) {g_GoatCloseOwedStop=true; g_GoatCloseOwedStopTime=LastStopoutTime;} // the Friday stop is the owed close's own, unless a real one is up
      if(g_GoatCloseOwed) return;
      g_GoatCloseOwed=true; g_GoatCloseOwedSince=g_GoatServerNow;
      string owed_line="GOAT close owed: the Friday close left "+IntegerToString(open_count)+" position(s) open on "+_Symbol+", close_errors="+IntegerToString(closeErrors)
                      +". It stays owed past the day reset, and no new trade opens until flat.";
      Print(owed_line); Alert(owed_line);
      return;
     }
   if(!g_GoatCloseOwed || open_count>0) return;
   Print("GOAT close owed: settled, flat on ",_Symbol," close_errors=",IntegerToString(closeErrors)," owed since ",TimeToString(g_GoatCloseOwedSince,TIME_DATE|TIME_SECONDS));
   if(g_GoatCloseOwedStop) {StopOut_Flag=false; LastStopoutTime=g_GoatCloseOwedStopTime;} // only its own stop, and a Mode_Restart cooldown stays
   GoatCloseOwedClear();
  }
// CloseAllPositions, each attempt while owed: a closed market backs off (F4's 60 s doubling to 15 min, one step per window; a
// fresh tick caps it at 60 s), any other refusal waits GOAT_CLOSE_OWED_RETRY_MS.
void GoatCloseOwedRefused(const uint retcode)
  {
   if(retcode==TRADE_RETCODE_DONE || retcode==TRADE_RETCODE_DONE_PARTIAL || retcode==TRADE_RETCODE_PLACED) return;
   ulong now_ms=GetTickCount64();
   if(now_ms<g_GoatCloseOwedNextMs) return;
   bool market_shut=(retcode==TRADE_RETCODE_MARKET_CLOSED || retcode==TRADE_RETCODE_TRADE_DISABLED);
   if(!market_shut) {g_GoatCloseOwedNextMs=now_ms+GOAT_CLOSE_OWED_RETRY_MS; return;}
   g_GoatCloseOwedQuoteMs=0; // the market was not open after all: the next tick starts the wait again
   ulong owed_wait=g_GoatCloseOwedBackoffMs*2;
   if(owed_wait<GOAT_NO_TICK_BACKOFF_MIN_MS) owed_wait=GOAT_NO_TICK_BACKOFF_MIN_MS;
   if(owed_wait>GOAT_NO_TICK_BACKOFF_MAX_MS) owed_wait=GOAT_NO_TICK_BACKOFF_MAX_MS;
   g_GoatCloseOwedBackoffMs=owed_wait; g_GoatCloseOwedNextMs=now_ms+owed_wait;
  }
// The state file's owed section: nothing unless owed, so the file is B49a's otherwise.
string GoatCloseOwedText(void)
  {
   if(!g_GoatCloseOwed) return "";
   return "close_owed=1\nclose_owed_since="+IntegerToString((long)g_GoatCloseOwedSince)+"\nclose_owed_stop="+(g_GoatCloseOwedStop ? "1" : "0")+"\nclose_owed_stop_time="+IntegerToString((long)g_GoatCloseOwedStopTime)+"\n";
  }
// OnInit, GoatStateRestore: an owed close survives a restart whatever the day.
void GoatCloseOwedRestore(const string &keys[],const string &values[])
  {
   if(GoatStateValue(keys,values,"close_owed")!="1") return;
   if(!GoatFeedGuardLive() || Action_Friday!=Action_Close) {Print("GOAT close owed: the state file owes a Friday close, ignored (Fix_FeedGuard off or Action_Friday not Close)"); GoatCloseOwedClear(); return;} // a re-init keeps the globals
   g_GoatCloseOwed=true; g_GoatCloseOwedStop=(GoatStateValue(keys,values,"close_owed_stop")=="1");
   g_GoatCloseOwedSince=(datetime)StringToInteger(GoatStateValue(keys,values,"close_owed_since"));
   g_GoatCloseOwedStopTime=(datetime)StringToInteger(GoatStateValue(keys,values,"close_owed_stop_time"));
   string owed_line="GOAT close owed: restored, a Friday close owed since "+TimeToString(g_GoatCloseOwedSince,TIME_DATE|TIME_SECONDS)+" on "+_Symbol+". No new trade opens until flat.";
   Print(owed_line); Alert(owed_line);
  }
// PositionModify's and PositionClose's bool is OrderSend's, which can be true on a server rejection; only ResultRetcode()
// decides. Nothing in the grid's trailing or TP/SL state reads the answer (Level_TSL and Trailing are set before the send, and
// the next pass re-reads POSITION_SL), so a rejection cannot corrupt a stop; it only went uncounted and unlogged, booked as a
// success in the counters and reports. Under the flag it is counted and said. Off: B49a's bool-only count.
bool GoatModifyRejected(const uint retcode,const bool counted,const ulong ticket,const string what,const string description)
  {
   if(!GoatFeedGuardLive() || counted || retcode==TRADE_RETCODE_DONE) return false;
   PrintFormat("%s modify rejected though it returned true: ticket=%I64u ret=%u (%s)",what,ticket,retcode,description);
   return true;
  }
bool GoatCloseRejected(const uint retcode,const bool counted,const ulong ticket,const string description)
  {
   if(!GoatFeedGuardLive() || counted || retcode==TRADE_RETCODE_DONE || retcode==TRADE_RETCODE_DONE_PARTIAL || retcode==TRADE_RETCODE_PLACED) return false;
   GoatCloseFailureLog(ticket,retcode,description);
   return true;
  }
string GoatStatusText(void)
  {
   MqlTick feed_tick;
   bool feed_read=SymbolInfoTick(_Symbol,feed_tick);
   datetime srv_clock=GoatServerClock();
   return "version="+IntegerToString(GOAT_STATUS_VERSION)+"\nlogin="+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+"\nmagic="+IntegerToString(MAGIC1)+"\nsymbol="+_Symbol+"\nbuild_id="+GOAT_BUILD_ID
         +"\nserver_time="+IntegerToString((long)srv_clock)+"\ntick_time="+IntegerToString(feed_read ? (long)feed_tick.time : 0)+"\nfeed_age_s="+IntegerToString(GoatFeedAge(srv_clock))
         +"\nguard_s="+IntegerToString(GOAT_FEED_AGE_GUARD_S)+"\nlast_ontick_age_ms="+IntegerToString(g_GoatLastTickMs==0 ? -1 : (long)(GetTickCount64()-g_GoatLastTickMs))
         +"\nsession_open="+(GoatNoTickSessionOpen(_Symbol,srv_clock) ? "1" : "0")+"\nconnected="+IntegerToString(TerminalInfoInteger(TERMINAL_CONNECTED))
         +"\nfeed_guard="+(GoatFeedGuardLive() ? "1" : "0")+"\nentries_held="+(GoatEntriesHeld() ? "1" : "0")
         +"\nclose_owed="+(g_GoatCloseOwed ? "1" : "0")+"\nclose_owed_since="+IntegerToString((long)g_GoatCloseOwedSince)
         +"\nclock_synced="+(g_GoatFeedSynced ? "1" : "0")+"\nclock_skew_s="+IntegerToString((long)TimeTradeServer()-(long)TimeCurrent())+"\nclock_skew_floor_s="+(g_GoatClockFloorSet ? IntegerToString(g_GoatClockFloorS) : "na")+"\nclock_slow_held="+(g_GoatClockSlowHeld ? "1" : "0")
         +"\nclosed="+IntegerToString(closed)+"\nclose_errors="+IntegerToString(closeErrors)
         +"\ntsl_modifies="+IntegerToString(TSLmodifieds)+"\ntsl_modify_errors="+IntegerToString(TSLmodifyErrors)
         +"\npositions_account="+IntegerToString(PositionsTotal())+"\n"+GoatTimingText(); // LAG-T: "" unless Diag_TickTiming
  }
// From the timer. It never touches trading: a failed write logs once and freezes nothing, unlike the restart state file.
void GoatStatusFlush(void)
  {
   if((!GoatFeedGuardLive() && !GoatTimingLive()) || MAGIC1<=0) return; // LAG-T: timing alone writes the file too
   ulong now_ms=GetTickCount64();
   if(g_GoatStatusWrittenMs!=0 && now_ms-g_GoatStatusWrittenMs<GOAT_STATUS_WRITE_MS) return;
   g_GoatStatusWrittenMs=now_ms;
   GoatClockFastWatch();
   string login=IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN));
   FolderCreate("GOAT",FILE_COMMON);
   FolderCreate("GOAT\\State",FILE_COMMON);
   FolderCreate("GOAT\\State\\"+login,FILE_COMMON);
   string status_path="GOAT\\State\\"+login+"\\"+IntegerToString(MAGIC1)+"_"+_Symbol+".status.txt";
   if(GoatStateWrite(status_path,GoatStatusText())) {g_GoatStatusFailLogged=false; g_GoatClockFloorSet=false; return;} // the floor restarts each write
   if(!g_GoatStatusFailLogged) Print("GOAT status file not written (",status_path,", error ",IntegerToString(g_GoatStateWriteError),"); nothing else changes");
   g_GoatStatusFailLogged=true;
  }
// B49b:end lag-a
// B49b:begin lag-t
// LAG-T, read-only timing (Diag_TickTiming, default Off): where a chart's time goes, so the bench can show whether per-tick
// work is the bottleneck at all before group B is ever turned on. Whether a terminal falls behind because of the EA's work or
// because of its host is not proven. It reads a microsecond clock around OnTick, OnTimer and six sections of GoatTickBody,
// keeps counters, adds them to the status file and logs one line a minute. It sends nothing, selects nothing and sets no
// trading state. Off, each call is one input compare. Live trading charts only (GoatManageOnlyLive); with it on and the other
// flags off the chart trades as the base, plus the file and the log line. busy_pct is this chart's share of one core: a
// terminal's EAs each run on their own thread, so sum the charts and compare with the host's CPU, and with feed_age_s.
#define GOAT_TIMING_SLOTS 7   // 0 per-second block, 1 minute block, 2 trailing, 3 signals, 4 exits (close pump, MLPS), 5 grid and sequence, 6 OnTimer
#define GOAT_TIMING_LOG_MS 60000
ulong g_GoatTimingSlotUS[GOAT_TIMING_SLOTS],g_GoatTimingSlotCalls[GOAT_TIMING_SLOTS];
ulong g_GoatTimingTicks=0,g_GoatTimingTickUS=0,g_GoatTimingTickMaxUS=0;
ulong g_GoatTimingWindowMs=0,g_GoatTimingWindowUS=0,g_GoatTimingWindowTicks=0;
bool GoatTimingLive(void)
  {
   return(Diag_TickTiming==GoatFix_On && GoatManageOnlyLive());
  }
ulong GoatTimingStart(void)
  {
   return(GoatTimingLive() ? GetMicrosecondCount() : 0);
  }
void GoatTimingSlot(const int slot,const ulong started_us)
  {
   if(started_us==0 || slot<0 || slot>=GOAT_TIMING_SLOTS) return;
   ulong spent_us=GetMicrosecondCount()-started_us;
   g_GoatTimingSlotUS[slot]+=spent_us; g_GoatTimingSlotCalls[slot]++;
   if(slot==6) g_GoatTimingWindowUS+=spent_us;
  }
void GoatTimingTick(const ulong started_us)
  {
   if(started_us==0) return;
   ulong spent_us=GetMicrosecondCount()-started_us;
   g_GoatTimingTicks++; g_GoatTimingTickUS+=spent_us; g_GoatTimingWindowTicks++; g_GoatTimingWindowUS+=spent_us;
   if(spent_us>g_GoatTimingTickMaxUS) g_GoatTimingTickMaxUS=spent_us;
  }
string GoatTimingText(void)
  {
   if(!GoatTimingLive()) return "";
   string slot_names[GOAT_TIMING_SLOTS]={"second","minute","trailing","signal","exits","sequence","timer"};
   string timing_text="timing_ticks="+IntegerToString((long)g_GoatTimingTicks)+"\ntiming_tick_us="+IntegerToString((long)g_GoatTimingTickUS)+"\ntiming_tick_max_us="+IntegerToString((long)g_GoatTimingTickMaxUS)+"\n";
   for(int s=0;s<GOAT_TIMING_SLOTS;s++)
      timing_text+="timing_"+slot_names[s]+"_us="+IntegerToString((long)g_GoatTimingSlotUS[s])+"\ntiming_"+slot_names[s]+"_calls="+IntegerToString((long)g_GoatTimingSlotCalls[s])+"\n";
   return timing_text;
  }
// From the timer: one line a minute, the window's busy share against the feed age it ran at.
void GoatTimingFlush(void)
  {
   if(!GoatTimingLive()) return;
   ulong now_ms=GetTickCount64();
   if(g_GoatTimingWindowMs==0) {g_GoatTimingWindowMs=now_ms; return;}
   if(now_ms-g_GoatTimingWindowMs<GOAT_TIMING_LOG_MS) return;
   ulong window_ms=now_ms-g_GoatTimingWindowMs;
   Print(StringFormat("GOAT tick timing: symbol=%s window_ms=%I64u ticks=%I64u busy_pct=%.2f tick_max_us=%I64u feed_age_s=%d positions_account=%d",
      _Symbol,window_ms,g_GoatTimingWindowTicks,100.0*(double)g_GoatTimingWindowUS/((double)window_ms*1000.0),g_GoatTimingTickMaxUS,GoatFeedAge(GoatServerClock()),PositionsTotal()));
   g_GoatTimingWindowMs=now_ms; g_GoatTimingWindowUS=0; g_GoatTimingWindowTicks=0;
  }
// B49b:end lag-t
// B49b:begin lag-b
// LAG-B, load changes (Fix_TickLoad, default Off): justified only if the EA's own per-tick work is what puts a terminal behind,
// which is not proven. Measure first (Diag_TickTiming, the bench); nothing in group A needs this. It reads the PC's monotonic
// clock, never the server clock. Live trading charts only (GoatManageOnlyLive). The hot path it bounds, on this base: the
// per-second block runs on each new FEED second, so in a backlog nearly every tick; it walks every position on the account
// (PositionsTotal, not this chart's), plus HistorySelect when a daily limit is set and about 14 GlobalVariableSet with a
// dashboard. Trailing is per feed second and sends a synchronous modify per level; MLPS walks the levels every tick; the close
// pump walks the account every tick while an end is deferred.
// WHAT CHANGES WITH IT ON: this changes how often exits and trails are evaluated, so it can change trades.
// - Every stop in the per-second block (MaxLoss*, daily limits, equity levels, session, Friday and day ends) is evaluated at most
//   once per real second instead of once per feed second. A tick inside the second is not evaluated; if no later tick comes the
//   check waits for one, or for F4's no-tick timer (5 s).
// - Trailing (Level_TSL and the broker SL) moves at most once per real second, even with Trailing_Sample_Period=Tick. A stop can
//   trail less tightly, so a reversal can exit at a worse price, including a rescue's break-even protection, which trailing sets.
// - Sequence_MLPS_Hard_Close is evaluated at most once per real second on the tick path (an add still checks it). A spike between
//   checks can close later and past the limit, as it could between ticks.
// - A deferred close (F3) retries at most once per real second.
// - After GOAT_TRAIL_FAIL_LIMIT consecutive refused modifies on a ticket, that ticket backs off 1, 5, 30 then 60 s. Per ticket, as
//   #287 is for singles: a refused ticket never blocks a healthy level, and one refused pass on a big basket trips nothing. A
//   modify that would have been accepted inside a wait is not sent, so that ticket's stop can sit up to 60 s behind; the broker keeps
//   its last accepted SL. TRADE_RETCODE_DONE or NO_CHANGES clears the ticket; PLACED and DONE_PARTIAL neither count nor clear; anything
//   else is a refusal. The bound is per ticket, so N stuck tickets send N requests a minute: the bench must read tsl_modifies.
// - With the session closed no tick arrives, so MLPS and trailing wait for the next tick, with or without this flag; the F4 timer runs
//   the per-second block only.
// Unchanged: signals, entries, sizes, the grid's own sampling, the minute block, every broker-held SL/TP.
#define GOAT_TICK_LOAD_HOLD_MS 1000
#define GOAT_TICK_LOAD_SLOTS 6     // 0 per-second block, 1 trailing, 2-3 MLPS buy/sell, 4-5 the deferred-close pump buy/sell
#define GOAT_TRAIL_FAIL_LIMIT 5
ulong g_GoatTickLoadMs[GOAT_TICK_LOAD_SLOTS];
// Only the tickets currently refused: a row is keyed by ticket and freed when it clears, so nothing here is ever indexed by a side.
ulong g_GoatTrailTicket[],g_GoatTrailNextMs[];
int   g_GoatTrailSide[],g_GoatTrailFails[];
bool GoatTickLoadLive(void)
  {
   return(Fix_TickLoad==GoatFix_On && GoatManageOnlyLive());
  }
// True while this slot ran under GOAT_TICK_LOAD_HOLD_MS ago. Off: false, and no clock is read.
bool GoatTickLoadHold(const int slot)
  {
   if(!GoatTickLoadLive() || slot<0 || slot>=GOAT_TICK_LOAD_SLOTS) return false;
   ulong now_ms=GetTickCount64();
   if(g_GoatTickLoadMs[slot]!=0 && now_ms-g_GoatTickLoadMs[slot]<GOAT_TICK_LOAD_HOLD_MS) return true;
   g_GoatTickLoadMs[slot]=now_ms;
   return false;
  }
int GoatTrailSlot(const ulong ticket)
  {
   for(int t=0;t<ArraySize(g_GoatTrailTicket);t++) if(g_GoatTrailTicket[t]==ticket) return t;
   return -1;
  }
bool GoatTrailHeld(const ulong ticket)
  {
   if(!GoatTickLoadLive()) return false;
   int trail_slot=GoatTrailSlot(ticket);
   if(trail_slot<0 || g_GoatTrailFails[trail_slot]<GOAT_TRAIL_FAIL_LIMIT) return false;
   return(GetTickCount64()<g_GoatTrailNextMs[trail_slot]);
  }
void GoatTrailNote(const int side,const ulong ticket,const uint retcode)
  {
   if(!GoatTickLoadLive() || retcode==TRADE_RETCODE_PLACED || retcode==TRADE_RETCODE_DONE_PARTIAL) return;
   int trail_slot=GoatTrailSlot(ticket);
   if(retcode==TRADE_RETCODE_DONE || retcode==TRADE_RETCODE_NO_CHANGES)
     {
      if(trail_slot<0) return;
      if(g_GoatTrailFails[trail_slot]>=GOAT_TRAIL_FAIL_LIMIT) Print("GOAT trail back-off: recovered ticket=",IntegerToString((long)ticket)," symbol=",_Symbol," after ",IntegerToString(g_GoatTrailFails[trail_slot])," refusals");
      g_GoatTrailTicket[trail_slot]=0; g_GoatTrailFails[trail_slot]=0; g_GoatTrailNextMs[trail_slot]=0;
      return;
     }
   if(trail_slot<0)
     {
      trail_slot=GoatTrailSlot(0);
      if(trail_slot<0)
        {
         trail_slot=ArraySize(g_GoatTrailTicket);
         ArrayResize(g_GoatTrailTicket,trail_slot+1); ArrayResize(g_GoatTrailNextMs,trail_slot+1); ArrayResize(g_GoatTrailSide,trail_slot+1); ArrayResize(g_GoatTrailFails,trail_slot+1);
        }
      g_GoatTrailTicket[trail_slot]=ticket; g_GoatTrailSide[trail_slot]=side; g_GoatTrailFails[trail_slot]=0; g_GoatTrailNextMs[trail_slot]=0;
     }
   g_GoatTrailFails[trail_slot]++;
   if(g_GoatTrailFails[trail_slot]<GOAT_TRAIL_FAIL_LIMIT) return;
   int back_step=g_GoatTrailFails[trail_slot]-GOAT_TRAIL_FAIL_LIMIT;
   int wait_s=(back_step==0 ? 1 : back_step==1 ? 5 : back_step==2 ? 30 : 60);
   g_GoatTrailNextMs[trail_slot]=GetTickCount64()+(ulong)wait_s*1000;
   Print("GOAT trail back-off: ticket=",IntegerToString((long)ticket)," symbol=",_Symbol," consecutive=",IntegerToString(g_GoatTrailFails[trail_slot])," retcode=",IntegerToString(retcode)," wait_s=",IntegerToString(wait_s));
  }
// End_Sequence calls this for a sequence that may never have been Init-ed (Delay_Trade=0 leaves the virtuals at dir=OP_NIL): off, it
// writes nothing, and on, the side only selects rows, so no value of it can reach an array index.
void GoatTrailReset(const int side)
  {
   if(!GoatTickLoadLive()) return;
   for(int t=0;t<ArraySize(g_GoatTrailTicket);t++) if(g_GoatTrailTicket[t]!=0 && g_GoatTrailSide[t]==side) {g_GoatTrailTicket[t]=0; g_GoatTrailFails[t]=0; g_GoatTrailNextMs[t]=0;}
  }
// B49b:end lag-b
void OnTimer(void)
  {
   ulong timing_timer=GoatTimingStart(); // B49b (LAG-T)
   GoatTimerBody();
   GoatTraceTimer();
   GoatTimingSlot(6,timing_timer); // B49b (LAG-T)
  }

// B55:begin dash-ack-once
// GOAT-EA#328: one final acknowledgement per dashboard command id. The one-second timer re-reads this chart's stored
// command id (it stays in the terminal's store for good), and every pass acknowledged it again: APPLIED for the applied
// id, EXPIRED for any stored command after a restart (the applied id starts at 0, the command is past its 30 s), REJECTED
// for an unknown type. Each acknowledgement ends in GlobalVariablesFlush, a rewrite of the terminal's whole store: one
// per chart per second, for ever (33 rewrites a second on a 36-chart terminal).
// - g_goat_dash_final_ack_id is the last command id this chart gave a FINAL acknowledgement. DashboardBusProcessCommands
//   returns on it, so a command is acknowledged (and flushed) once. Final = the command needs nothing more from this
//   chart: APPLIED (every path sets it only with the work done; a close only once flat), EXPIRED and REJECTED (nothing
//   will ever be done). FAILED is not final: it is only written by a close that left positions open, which B49b's
//   F3 DASH-04 retries every 5 s until flat (APPLIED) or until the command expires (EXPIRED).
// - OnInit seeds it from the chart's own stored acknowledgement when that is final, so a restart neither acknowledges
//   nor applies a second time a command this chart already finished. The policy a command set (paused, trade mask,
//   exposure mode) is restored in OnInit from its own variables, never by applying the command again.
// - A retrying close writes (and flushes) its FAILED acknowledgement only when the status or a count changed since the
//   one it wrote last; the retry itself, its 5 s spacing and its end at the command's expiry are B49b's, unchanged.
// - A final acknowledgement is only ever given to a whole command (Codex on GOAT-EA#330). The dashboard (another chart,
//   another thread) writes a command as four variables; when this chart's timer read them mid-publish it could take the
//   new id with the older command's expiry, acknowledge it EXPIRED, and the guard above would then skip it for good
//   (before B55 the next pass applied it). So each Dashboard.mqh publish clears the id (0) first and writes it last, and
//   DashboardBusProcessCommands reads the id again after the fields and applies only if it is unchanged: a read that
//   overlaps a publish sees 0, or a changed id, and waits for the next pass.
// - Placed below OnInit and its rules, and called from above through GoatDashNoteFinalAck / GoatDashFinalAcked /
//   GoatDashCloseAckUnchanged on lines that replace a blank line: no OnInit rule line moves, so every rule's cited line
//   and the B55 gate 0 comparison with B54 stay as they were.
// Live only, no input: the dashboard bus never runs in a batch, on the dashboard chart or in an optimization.
long     g_goat_dash_final_ack_id=0;
long     g_goat_dash_close_ack_id=0;
int      g_goat_dash_close_ack_status=0,g_goat_dash_close_ack_closed=0,g_goat_dash_close_ack_errors=0,g_goat_dash_close_ack_remaining=0;
bool GoatDashAckIsFinal(const int ack_status)
  {
   return(ack_status==GOAT_DASH_ACK_APPLIED || ack_status==GOAT_DASH_ACK_REJECTED || ack_status==GOAT_DASH_ACK_EXPIRED);
  }
void GoatDashSeedFinalAck(void)
  {
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return;
   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;
   if(MAGIC1<=0)                                                         return;

   string ack_id_key=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_ID);
   string ack_status_key=GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_ACK_STATUS);
   if(!GlobalVariableCheck(ack_id_key) || !GlobalVariableCheck(ack_status_key)) return;

   long ack_id=(long)GlobalVariableGet(ack_id_key);
   if(ack_id>0 && GoatDashAckIsFinal((int)GlobalVariableGet(ack_status_key))) g_goat_dash_final_ack_id=ack_id;
  }
bool GoatDashCloseAckUnchanged(const long command_id,const int ack_status,const int closed_positions,const int close_errors,const int remaining)
  {
   if(!GoatDashAckIsFinal(ack_status) && command_id==g_goat_dash_close_ack_id && ack_status==g_goat_dash_close_ack_status &&
      closed_positions==g_goat_dash_close_ack_closed && close_errors==g_goat_dash_close_ack_errors && remaining==g_goat_dash_close_ack_remaining) return true;
   g_goat_dash_close_ack_id=command_id;           g_goat_dash_close_ack_status=ack_status;
   g_goat_dash_close_ack_closed=closed_positions; g_goat_dash_close_ack_errors=close_errors; g_goat_dash_close_ack_remaining=remaining;
   return false;
  }
void GoatDashNoteFinalAck(const long command_id,const int ack_status)
  {
   if(GoatDashAckIsFinal(ack_status)) g_goat_dash_final_ack_id=command_id;
  }
bool GoatDashFinalAcked(const long command_id)
  {
   return(command_id==g_goat_dash_final_ack_id);
  }
// B55:end dash-ack-once
// B55:begin dash-policy-touch
// GOAT-EA#328 follow-up: MT5 deletes a GlobalVariable that nothing accesses for 4 weeks. The every-second acknowledgement
// that dash-ack-once removed also re-set this chart's three policy variables, which kept them alive by accident. Without
// it a chart that runs 4+ weeks with no dashboard command and no restart could lose them, and the next OnInit would
// restore "allow both, not paused" in place of a Buy Only or paused rule. Once per UTC hour (TimeGMT, as the CID touch)
// the timer READS each policy variable OnInit restores from: this chart's paused, trade mask and exposure mode, and the
// portfolio's DashboardPolicyPaused and DashboardExposurePolicyMode. A read is an access. MQL5 Reference, "Global
// Variables of the Terminal" (https://www.mql5.com/en/docs/globals): "Global variables are kept in the client terminal
// for 4 weeks since the last access, then they will be deleted automatically. An access to a global variable is not only
// setting of a new value, but reading of the global variable value, as well."
// Nothing is written, created, deleted or flushed. A write-back here would race the dashboard on the portfolio variables
// across up to 36 charts: a pause set between one chart's read and its write would be overwritten with the stale value,
// and charts restarting after it would come up unpaused (Claude-Mac, GOAT-EA#330). A variable that does not exist is
// not touched, so OnInit's defaults stay the defaults.
// Live only, no input: the bus's own three guards (never in a batch, on the dashboard chart or in an optimization).
datetime g_goat_dash_policy_touched_hour=0;
void GoatDashPolicyTouchOne(const string dpt_name)
  {
   double dpt_value=0.0;
   if(GlobalVariableCheck(dpt_name)) GlobalVariableGet(dpt_name,dpt_value); // a read only: it renews the lifetime
  }
void GoatDashPolicyHourlyTouch(void)
  {
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return;
   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;
   if(MAGIC1<=0)                                                         return;

   datetime dpt_gmt=TimeGMT();
   datetime dpt_hour=dpt_gmt-dpt_gmt%3600;
   if(dpt_hour<=0 || dpt_hour==g_goat_dash_policy_touched_hour) return;

   GoatDashPolicyTouchOne(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_PAUSED));
   GoatDashPolicyTouchOne(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_TRADE_MASK));
   GoatDashPolicyTouchOne(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_POLICY_EXPOSURE_MODE));
   GoatDashPolicyTouchOne(GoatPortfolioGVName("DashboardPolicyPaused"));
   GoatDashPolicyTouchOne(GoatPortfolioGVName("DashboardExposurePolicyMode"));
   g_goat_dash_policy_touched_hour=dpt_hour;
  }
// B55:end dash-policy-touch
void GoatTimerBody(void)
  {
   GoatSetupControlPoll();
   // Activation timers must run even before the read-only monitor exists.
   if(GOATDeviceActivationOnly())
   {
    GOATDeviceActivationTimer();
    return;
   }
   GoatCidGuardHeartbeat(); // B47: the claim heartbeat (every GOAT_CID_CLAIM_HEARTBEAT_MS; live trading charts only)
   Seq_Buy.PersistFlush(); Seq_Sell.PersistFlush(); // B49a (F1-lite): the restart record's realized P/L (at most every GOAT_SQ_FLUSH_MS)
   GoatStateFlush(); GoatManageOnlyTimer(); // B49b (F1): the state file when it changed; manage-only's licence retry and its end
   GoatSingleAccountWatch(); // B51 (section 8.4): every second, so a silent feed cannot hide a dropout or a non-demo reading
   if(GoatFeedGuardLive() && TerminalInfoInteger(TERMINAL_CONNECTED)==0) g_GoatFeedSynced=false; // B49b (LAG-A): a disconnect loses the clock until the next real tick
   GoatNoTickTimer(); // B49b (F4): exits without a tick (live trading charts only)
   GoatStatusFlush(); // B49b (LAG-A): the feed-age status file (at most every GOAT_STATUS_WRITE_MS; live trading charts only)
   GoatTimingFlush(); // B49b (LAG-T): one timing line a minute
   GoatWarmRecover(); // B58 warm: once a second, a cold handle goes back into its slot when GoatWarmReady shows every bar its roots read calculated (an empty list: nothing)
   if(g_GoatStudioReadOnlyMonitor)
   {
      if(g_GoatStudioWorkerDiagnosticPending)
      {
         // Match the controller/native dispatch lock so a request cannot appear
         // and disappear during this bounded read-only menu probe.
         int diagnostic_gate=FileOpen("GOATStudio\\native-gate\\launch.lock",FILE_READ|FILE_WRITE|FILE_BIN);
         if(diagnostic_gate==INVALID_HANDLE)
         {
            if(GetTickCount64()>=g_GoatStudioWorkerDiagnosticDeadline)
            {
               g_GoatStudioWorkerDiagnosticPending=false;
               Print("GOAT_STUDIO_IDLE_WORKER_DIAGNOSTIC build_id="+GOAT_BUILD_ID+" status=GATE_BUSY");
            }
         }
         else
         {
         bool unsafe_runtime=(IsStopped() || !MQLInfoInteger(MQL_DLLS_ALLOWED)
            || !TerminalInfoInteger(TERMINAL_CONNECTED) || TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)
            || AccountInfoInteger(ACCOUNT_TRADE_MODE)!=ACCOUNT_TRADE_MODE_DEMO
            || GlobalVariableGet("BatchOnGoing")!=0 || GlobalVariableGet("GOAT_BatchRestartPending")!=0
            || FileIsExist("GOATStudio\\native-gate\\request.json")
            || FileIsExist("GOATStudio\\native-gate\\permit.json"));
         string tester_state=GoatStudioTesterState();
         if(unsafe_runtime || tester_state=="running" || GetTickCount64()>=g_GoatStudioWorkerDiagnosticDeadline)
         {
            g_GoatStudioWorkerDiagnosticPending=false;
            Print("GOAT_STUDIO_IDLE_WORKER_DIAGNOSTIC build_id="+GOAT_BUILD_ID+" status=REFUSED_OR_UNAVAILABLE tester="+tester_state);
         }
         else if(tester_state=="idle")
         {
            g_GoatStudioWorkerDiagnosticPending=false;
            bool worker_local=false,worker_remote=false,worker_cloud=false;
            bool readback=GoatStudioReadWorkerPolicy(worker_local,worker_remote,worker_cloud);
            bool algo_off=!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED);
            string after_state=GoatStudioTesterState();
            bool still_idle=(algo_off && !IsStopped() && TerminalInfoInteger(TERMINAL_CONNECTED)
               && AccountInfoInteger(ACCOUNT_TRADE_MODE)==ACCOUNT_TRADE_MODE_DEMO
               && after_state=="idle" && GlobalVariableGet("BatchOnGoing")==0
               && GlobalVariableGet("GOAT_BatchRestartPending")==0
               && !FileIsExist("GOATStudio\\native-gate\\request.json")
               && !FileIsExist("GOATStudio\\native-gate\\permit.json"));
            Print("GOAT_STUDIO_IDLE_WORKER_DIAGNOSTIC build_id="+GOAT_BUILD_ID
               +" pid="+(string)kernel32::GetCurrentProcessId()
               +" account="+(string)AccountInfoInteger(ACCOUNT_LOGIN)
               +" server="+AccountInfoString(ACCOUNT_SERVER)
               +" mt5_build="+(string)TerminalInfoInteger(TERMINAL_BUILD)
               +" algo_off="+(string)(int)algo_off+" tester="+after_state
               +" status="+(readback && still_idle ? "READBACK_OK" : "READBACK_UNAVAILABLE")
               +" local="+(string)(int)worker_local+" remote="+(string)(int)worker_remote+" cloud="+(string)(int)worker_cloud);
         }
         FileClose(diagnostic_gate);
         }
      }
      TesterDialog.OnClickRefresh(true);
      // One caption names the mode first (MT5 cuts edit text at 63 characters, so a long
      // server name can only cut the build), then the account and build. "agent" only while
      // the agent really holds control; two terminals on one broker are never confused.
      string studio_mode=!GoatStudioManaged() ? "read-only" : (TesterDialog.m_studioOwner=="agent" ? "agent control"
                         : (TesterDialog.m_studioOwner=="human" ? "your control" : "connecting"));
      TesterDialog.Caption("GOAT "+studio_mode+" | "+(string)AccountInfoInteger(ACCOUNT_LOGIN)+" "+AccountInfoString(ACCOUNT_SERVER)
                           +" | V"+GOAT_VERSION_LABEL+" "+GOAT_BUILD_MARKER);
      return;
   }
   if(Mode_Operation==Operation_Batch && GoatBatchDeferredRestartPending())
   {
    ShowPrompt("Restarting Terminal for next optimization...","Waiting for Strategy Tester to stop.","Batch Running...","");
    GoatBatchTryCloseTerminalWhenTesterIdle(Key,EA_Name,Server);
   }

   if(Mode_Operation==Operation_Batch && GlobalVariableGet("RefreshQueue")!=0)
   {
    TesterDialog.OnClickRefresh(true);
    GlobalVariableDel("RefreshQueue");
    ChartRedraw(0);
   }

   if(Mode_Operation==Operation_Dash)
   {
    DashboardDialog.ProcessTimerCycle();
    GoatPortfolioSetupPoll();
    ChartRedraw(0);
   }
   if(Mode_Operation!=Operation_Batch && Mode_Operation!=Operation_Dash)
     {
      DashboardBusProcessCommands();
      GoatDashPolicyHourlyTouch(); // B55 (GOAT-EA#328): once an hour the policy variables OnInit restores from are re-set to their own values, unflushed, so none ages out of the terminal's store
      if(MAGIC1!=0) GoatDirectionGuardPublish(Seq_Buy.GuardRealStarted,Seq_Sell.GuardRealStarted);
      if(MAGIC1!=0 && GlobalVariableCheck("Dashboard_ChartID"))
      {
       GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"SETUP_UTC"),(double)TimeGMT());
       GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"SETUP_CID_HI"),(double)(ChartID()/1000000000));
       GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"SETUP_CID_LO"),(double)(ChartID()%1000000000));
       GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"EA_TRADE_ALLOWED"),(double)MQLInfoInteger(MQL_TRADE_ALLOWED));
      }
     }
   GoatWindowRefresh(); // after protective management and dashboard commands
   timer++;
   }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
  {
   GoatTradeTransactionBody(trans,request,result);
   if(trans.type==TRADE_TRANSACTION_DEAL_ADD) GoatTraceBoundary(true);
  }

void GoatTradeTransactionBody(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
  {
   if(g_GoatStudioReadOnlyMonitor) return;
   if(GOATDeviceActivationOnly()) return;
   if(trans.type!=TRADE_TRANSACTION_DEAL_ADD) return;
   GoatDirectionGuardDeal(trans.deal,Seq_Buy.GuardRealStarted,Seq_Sell.GuardRealStarted);
   if(Ledger_Mode==Ledger_PositionJoin) {Seq_Buy.AccumulateSequenceDealPL(trans.deal); Seq_Sell.AccumulateSequenceDealPL(trans.deal);} // B49a (F2): every exit (and entry commission) of a sequence's positions, once

   int TradeCount = FindNumberOfPositions(OP_BUY,MAGIC1);
   if(Seq_Buy.Active && LastTradeCountBuy!=TradeCount && TradeCount==0 && Seq_Buy.Traded)//Seq_Buy.Level_Count>=Delay_Trade)
   {
    Seq_Buy.End_Sequence(Seq_Buy.BiasRescueActive ? "Bias Rescue Exit" : "Trade(s) closed");
   }
   LastTradeCountBuy = TradeCount;

   TradeCount = FindNumberOfPositions(OP_SELL,MAGIC1);
   if(Seq_Sell.Active && LastTradeCountSell!=TradeCount && TradeCount==0 && Seq_Sell.Traded)//Seq_Sell.Level_Count>=Delay_Trade)
   {
    Seq_Sell.End_Sequence(Seq_Sell.BiasRescueActive ? "Bias Rescue Exit" : "Trade(s) closed");
   }
   LastTradeCountSell = TradeCount;

   if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return;
   if(!HistoryDealSelect(trans.deal)) return;
   if(HistoryDealGetInteger(trans.deal,DEAL_MAGIC)!=MAGIC1 && !GoatLedgerJoinedExit(trans.deal)) return; // B49a (F2): or an exit of this chart's position
   if(HistoryDealGetString(trans.deal,DEAL_SYMBOL)!=_Symbol) return;

   int deal_type=(int)HistoryDealGetInteger(trans.deal,DEAL_TYPE);
   if(deal_type!=DEAL_TYPE_BUY && deal_type!=DEAL_TYPE_SELL) return;
   if(HistoryDealGetDouble(trans.deal,DEAL_VOLUME)<=0.0)     return;

   int deal_entry=(int)HistoryDealGetInteger(trans.deal,DEAL_ENTRY);
   datetime deal_time=(datetime)HistoryDealGetInteger(trans.deal,DEAL_TIME);

   if(deal_entry==DEAL_ENTRY_OUT || deal_entry==DEAL_ENTRY_OUT_BY)
   {
    DashboardBusRollClosedBuckets(deal_time);
    double closed_pl=HistoryDealGetDouble(trans.deal,DEAL_PROFIT)
                    +HistoryDealGetDouble(trans.deal,DEAL_COMMISSION)
                    +HistoryDealGetDouble(trans.deal,DEAL_SWAP);
    if(Ledger_Mode==Ledger_PositionJoin) closed_pl+=HistoryDealGetDouble(trans.deal,DEAL_FEE); // B49a (F2): fees count too
    DashboardBusClosedPLTotal+=closed_pl;
    DashboardBusClosedTradesTotal++;
    if(deal_time>=DashboardBusDayStart)  DashboardBusClosedPLDaily +=closed_pl;
    if(deal_time>=DashboardBusWeekStart) DashboardBusClosedPLWeekly+=closed_pl;
    return;
   }

   if(deal_entry!=DEAL_ENTRY_IN) return;
   if(HistoryDealGetInteger(trans.deal,DEAL_REASON)!=DEAL_REASON_EXPERT) return;

        if(TimeCurrent()<dt_Back_OOS && dt_Back_OOS!=0) trd_BOOS++;
   else if(TimeCurrent()>=dt_Fwrd_OOS && dt_Fwrd_OOS!=0) trd_FOOS++; // B45 item 2: FOOS starts at dt_Fwrd_OOS, as days_FOOS and the RANKED window
   else                                                 trd_IS++;
   if(GoatFwdDay(TimeCurrent())) trd_FWD++; // B49b (F8 R16): the FWD line's days and trades share one calendar-day window
   return;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void OnChartEvent(const int id,         // event ID
                  const long& lparam,   // event parameter of the long type
                  const double& dparam, // event parameter of the double type
                  const string& sparam) // event parameter of the string type
  {
   if(g_GoatStudioReadOnlyMonitor)
   {TesterDialog.ChartEvent(id,lparam,dparam,sparam);
      if(id==CHARTEVENT_CHART_CHANGE) TesterDialog.maximizeWindow();return;}
   if(GOATDeviceActivationOnly()) return;
   if(id==GOAT_EVENT_DASHBOARD_COMMAND)
   {
    DashboardBusProcessCommands();
    return;
   }
   if(GoatChartHeadless()) return; // B58 headless: no panel and no chart objects, so no panel or object events (dashboard commands above still run)
   if(!FastSpeed_Flag)
   {
         if(Mode_Operation==Operation_Batch) TesterDialog.ChartEvent(id,lparam,dparam,sparam);
    else if(Mode_Operation==Operation_Dash)  DashboardDialog.HandleChartEvent(id,lparam,dparam,sparam);
    else if(!g_GoatPanelUnavailable) // B44 item 9: no panel, no panel events
      {
       PanelDialog.HandleChartEvent(id,lparam,dparam,sparam);
       if(GOAT_PANEL_LOGO_READY && (id==CHARTEVENT_MOUSE_MOVE || id==CHARTEVENT_OBJECT_DRAG || id==CHARTEVENT_CHART_CHANGE))
         {
          PANEL_LOGO._MoveCanvas(PanelDialog.Left()+7,PanelDialog.Top()+4);
         }
      }
  //Panel_Seq2.ChartEvent(id,lparam,dparam,sparam);
    if(id==CHARTEVENT_CHART_CHANGE)
    {
          if(Mode_Operation==Operation_Batch)   TesterDialog.maximizeWindow();
     else if(Mode_Operation!=Operation_Dash && !g_GoatPanelUnavailable) PanelDialog.maximizeWindow();
    }
  //if(id==CHARTEVENT_OBJECT_DRAG  && sparam==ExtDialog.Name()+"Caption") { ss=0;Comment(ss);}
    if(id==CHARTEVENT_OBJECT_CLICK)
    {
     if(Mode_Operation!=Operation_Batch && Mode_Operation!=Operation_Dash && !g_GoatPanelUnavailable) {for(int i=0; i<ArraySize(Obj_names); i++) if(sparam==Obj_names[i]) PanelDialog.OnClickCaption();}
   //Print(sparam); Print(Key+"_BackToDB_"+(string)MAGIC1);
     //if(sparam==Key+"_BackToDB_"+(string)MAGIC1 && GlobalVariableCheck("Dashboard_ChartID"))
     //{
     //  Print("Return to DB button pressed");
     ////double DB_CID=GlobalVariableGet("Dashboard_ChartID");Print(DB_CID);Print((long)DB_CID);Print((ulong)DB_CID);Print(ChartID());
     //  if(!ChartSetInteger(ChartFirst(),CHART_BRING_TO_TOP,0,true))
     //  {
     //   Print(__FUNCTION__+", Error Code = ",GetLastError()); return;
     //  }
     //  Sleep(100); ChartRedraw(); Sleep(100); ChartRedraw(ChartFirst()); Sleep(100);
     //  ObjectSetInteger(0,sparam,OBJPROP_STATE,false);
     //}
     //if(id==CHARTEVENT_OBJECT_CLICK && StringFind(s,PFX+"BTN_")==0) DashboardDialog.DoActivate((int)StringToInteger(StringSubstr(s,StringLen(PFX+"BTN_"))));
    }
   }
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void InitializeFlags()
  {
   timer=0;
 //TrendSig    = OP_NULL;
   BuySig      = SellSig       = false;
   PrevBuySig  = PrevSellSig   = false;
   BuyExit     = SellExit      = false;
   PrevBuyExit = PrevSellExit  = false;
   //ObjectSetText("06","- - -",Font_Size,"NULL",clrDarkGray);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void DrawBiasExitLine(const string side)
  {
   if(!FastSpeed_Flag)
      GoatVLineCreate(0,Key+"_STOPOUT_BIAS_"+side+"_"+TimeToString(TimeCurrent(),TIME_DATE)+" "+TimeToString(TimeCurrent(),TIME_MINUTES),0,iTime(NULL,Period(),0),clrOrangeRed,STYLE_DASH,2,false,false,false,0); // B58 headless
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void HandleBiasExitBuy(const int buys)
  {
   if(Mode_Bias_Exit==BiasExit_HardClose)
   {
    if(buys>0 && FindNumberOfPositions(OP_BUY,MAGIC1)>0) CloseAllPositions(OP_BUY,MAGIC1);
    if     (Seq_Buy.Active)         Seq_Buy.End_Sequence("Bias StopOut");
    else if(Seq_Buy_Virtual.Active) Seq_Buy_Virtual.End_Sequence("Bias StopOut");
    DrawBiasExitLine("B");
    return;
   }

   if(Mode_Lots!=RiskperSeq || Risk<=0.0)
   {
    if(buys>0) CloseAllPositions(OP_BUY,MAGIC1);
    if(Seq_Buy.Active) Seq_Buy.End_Sequence("Bias Rescue Exit: Invalid MLPS");
    DrawBiasExitLine("B");
    return;
   }

   if(Seq_Buy.Active && Seq_Buy.Traded && Seq_Buy.HasLiveSequenceTrades())
   {
    double pl=Seq_Buy.CurrentSequencePL();
    if(pl>=0.0)
    {
     if(buys>0) CloseAllPositions(OP_BUY,MAGIC1);
     Seq_Buy.End_Sequence("Bias Profit Exit");
    }
    else if(pl<=-Risk)
    {
     if(buys>0) CloseAllPositions(OP_BUY,MAGIC1);
     Seq_Buy.End_Sequence("Bias Rescue Exit: MLPS breached");
    }
    else if(Seq_Buy.ArmBiasRescue())
    {
     Seq_Buy.UpdateLockTPSL(Seq_Buy.Trades_Count);
     Print("Buy sequence SmartRescue armed. P/L=",DoubleToString(pl,2)," BE=",DoubleToString(Seq_Buy.BiasRescueBEPrice,_Digits)," MLPS SL=",DoubleToString(Seq_Buy.BiasRescueSLPrice,_Digits));
    }
   }
   else
   {
    if(buys>0) CloseAllPositions(OP_BUY,MAGIC1);
    if     (Seq_Buy.Active)         Seq_Buy.End_Sequence("Bias Rescue Exit: No trades");
    else if(Seq_Buy_Virtual.Active) Seq_Buy_Virtual.End_Sequence("Bias Rescue Exit: No trades");
   }
   DrawBiasExitLine("B");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void HandleBiasExitSell(const int sells)
  {
   if(Mode_Bias_Exit==BiasExit_HardClose)
   {
    if(sells>0 && FindNumberOfPositions(OP_SELL,MAGIC1)>0) CloseAllPositions(OP_SELL,MAGIC1);
    if     (Seq_Sell.Active)         Seq_Sell.End_Sequence("Bias StopOut");
    else if(Seq_Sell_Virtual.Active) Seq_Sell_Virtual.End_Sequence("Bias StopOut");
    DrawBiasExitLine("S");
    return;
   }

   if(Mode_Lots!=RiskperSeq || Risk<=0.0)
   {
    if(sells>0) CloseAllPositions(OP_SELL,MAGIC1);
    if(Seq_Sell.Active) Seq_Sell.End_Sequence("Bias Rescue Exit: Invalid MLPS");
    DrawBiasExitLine("S");
    return;
   }

   if(Seq_Sell.Active && Seq_Sell.Traded && Seq_Sell.HasLiveSequenceTrades())
   {
    double pl=Seq_Sell.CurrentSequencePL();
    if(pl>=0.0)
    {
     if(sells>0) CloseAllPositions(OP_SELL,MAGIC1);
     Seq_Sell.End_Sequence("Bias Profit Exit");
    }
    else if(pl<=-Risk)
    {
     if(sells>0) CloseAllPositions(OP_SELL,MAGIC1);
     Seq_Sell.End_Sequence("Bias Rescue Exit: MLPS breached");
    }
    else if(Seq_Sell.ArmBiasRescue())
    {
     Seq_Sell.UpdateLockTPSL(Seq_Sell.Trades_Count);
     Print("Sell sequence SmartRescue armed. P/L=",DoubleToString(pl,2)," BE=",DoubleToString(Seq_Sell.BiasRescueBEPrice,_Digits)," MLPS SL=",DoubleToString(Seq_Sell.BiasRescueSLPrice,_Digits));
    }
   }
   else
   {
    if(sells>0) CloseAllPositions(OP_SELL,MAGIC1);
    if     (Seq_Sell.Active)         Seq_Sell.End_Sequence("Bias Rescue Exit: No trades");
    else if(Seq_Sell_Virtual.Active) Seq_Sell_Virtual.End_Sequence("Bias Rescue Exit: No trades");
   }
   DrawBiasExitLine("S");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void OnTick()
  {
   ulong timing_tick=GoatTimingStart(); // B49b (LAG-T)
   GoatNoTickStamp(); // B49b (F4): a real tick event (OnInit's own OnTick() call is forgotten right after it)
   GoatFeedGuardStamp(); // B49b (LAG-A): the no-tick clock counts from the server clock, never a stale tick
   GoatTickBody();
   GoatTraceBoundary();
   GoatTimingTick(timing_tick); // B49b (LAG-T)
  }

void GoatTickBody()
  {
   if(GOATDeviceActivationOnly()) return;
   if(Mode_Operation==Operation_Batch || Mode_Operation==Operation_Dash) return; //return; // returning for testing
   if(GoatFeedGuardLive() && !g_GoatFeedSynced && (!g_GoatNoTickRun || DStartEquity==0.0)) return; // B49b (LAG-A): no tick body on an unknown clock until the first real tick after connect; a no-tick run reads the monotonic clock and needs a real tick to exist at all, and DStartEquity 0 means the day block never ran, as when the first real tick came while disconnected: the block below divides by it
   //if(!IsLicensed())    {Alert("Trial Expired"); return;}
   //if(!FastSpeed_Flag) OnlineValidationFunction(MetatraderKey,ServerBreakDownDays,false);
   bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   tm_cur = TimeCurrent(); TimeCurrent(stm_cur);
   if(g_GoatNoTickRun) {tm_cur=GoatNoTickClock(g_GoatLastNoTickRunMs); TimeToStruct(tm_cur,stm_cur);} // B49b (F4): no tick, so the clock is the last tick's plus the time since
   GoatRankTick(); // B44 item 5: blind export runs only (returns at once otherwise); measures, never trades
   if(GoatSingleAccountWatch()) return; // B51 (section 8.4): a positively read non-demo removes the EA and this tick does nothing more; a settled demo adopts
   GoatFeedGuardTick(); // B49b (LAG-A): this run's server clock and feed age
   GoatEntriesHoldWatch(); // B49b (LAG-A): a hold that starts ends the virtual candidates
//-------------------------------------------------------------------------
   GoatFeedClockServer(); // B49b (LAG-A): the day resets on the server clock
   if(IsNewDay())
   {
    days++;
    if(days==9) randB=(double)(GetTickCount()%1000)/1000;
    //if(CurrentDDD>=MaxDD) MCount=0;
    LastStopoutTime=0;
    StopOut_Flag = false;
    DStartLocalLoss = 99999;
    //ObjectSetText("06","- - -",Font_Size,"NULL",clrDarkGray);
    static datetime DLastTime;
    DStartEquity=AccountInfoDouble(ACCOUNT_EQUITY);
    if(GoatStateLive()) GoatStateDayRestore(); // B49b (F1): stamps the day; on the first tick, today's saved stop-out, baselines and cooldown come back

    if(TimeCurrent()<dt_Back_OOS && dt_Back_OOS!=0)
    {
     days_BOOS++;
     if(eq_BOOS_start==0) eq_BOOS_start = DStartEquity;
     eq_BOOS_end = DStartEquity;
     //dt_BOOS_end = DLastTime;
    }
    else if(TimeCurrent()>=dt_Fwrd_OOS && dt_Fwrd_OOS!=0)
    {
     if(days_FOOS==0 && days_IS>0) eq_IS_end = DStartEquity; // B49b (F8 R16): SAMPLE closes at the FOOS open, its last day included
     if(days_FOOS==0 && days_IS==0 && days_BOOS>0) eq_BOOS_end = DStartEquity; // B49b (F8 R16, Mac 6470355579): BOOS straight into FOOS closes at the FOOS open
     days_FOOS++;
     if(eq_FOOS_start==0) eq_FOOS_start = DStartEquity;
     //eq_FOOS_end = DStartEquity; // fetch realtime
    }
    else
    {
     if(days_IS==0 && days_BOOS>0) eq_BOOS_end = DStartEquity; // B49b (F8 R16): BOOS closes at the SAMPLE open, its last day included
     days_IS++;
     if(eq_IS_start==0) eq_IS_start = DStartEquity;
     eq_IS_end = DStartEquity;
     dt_IS_end = DLastTime;
    }
    if(GoatFwdDay(TimeCurrent())) // B49b (F8 R16): by calendar day, so the printed end date's day counts
    {
     days_FWD++;
     if(eq_FWD_start==0) eq_FWD_start = DStartEquity;
     eq_FWD_end = DStartEquity;
    }
    else if(days_FWD>0 && !g_GoatFwdClosed) {eq_FWD_end = DStartEquity; g_GoatFwdClosed=true;} // B49b (F8 R16): FWD closes at the next day's open
    DLastTime=TimeCurrent();
   }
   GoatFeedClockFeed(); // B49b (LAG-A): the samplers below stay on the feed's clock
//-------------------------------------------------------------------------
   /* tick-by-tick: remember the lowest equity seen since the last bar-open */
   static double MinuteLowEquity = DBL_MAX;
   if(!g_GoatNoTickRun) MinuteLowEquity = MathMin(MinuteLowEquity,AccountInfoDouble(ACCOUNT_EQUITY)); // B49b (F4): real ticks only
//-------------------------------------------------------------------------
   if(IsNewMinute())
   {
    ulong timing_minute=GoatTimingStart(); // B49b (LAG-T)
    if(Mode=="EXPORT" && !MQLInfoInteger(MQL_OPTIMIZATION))
    {
     static double LastEquity=0,LastBalance=0,LastBid=bid*1.1,LastAsk=ask*1.1; // avoid divide by zero
     if(AccountInfoDouble(ACCOUNT_EQUITY)!=LastEquity || AccountInfoDouble(ACCOUNT_BALANCE)!=LastBalance)
     {
      double changeBid = MathAbs((bid-LastBid)/LastBid);
      double changeAsk = MathAbs((ask-LastAsk)/LastAsk);
      double change    = MathMax(changeBid,changeAsk);
      if(change>0.001 || (change>0.0001 && AccountInfoDouble(ACCOUNT_EQUITY)<LastEquity) || AccountInfoDouble(ACCOUNT_EQUITY)<MinuteLowEquity)
      {
       FileWrite(FileCSV_handle,TimeToString(TimeCurrent(),TIME_DATE|TIME_MINUTES)
                               ,DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)
                               ,DoubleToString(MinuteLowEquity,2)
                               ,0.0);//(AccountInfoDouble(ACCOUNT_MARGIN)/AccountInfoDouble(ACCOUNT_EQUITY))*100.0;
       g_GoatCsvLastMinute=(long)TimeCurrent()/60; g_GoatCsvLastValues=DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)+"\t"+DoubleToString(MinuteLowEquity,2); // B49b (F8 R17): the final row never repeats this row
       LastBid=bid; LastAsk=ask;
       LastEquity=AccountInfoDouble(ACCOUNT_EQUITY); LastBalance=AccountInfoDouble(ACCOUNT_BALANCE);
      }
     }
    }
    MinuteLowEquity = AccountInfoDouble(ACCOUNT_EQUITY);   // reset for the next minute
//-------
    // sees if symbol has news
    int indices[];
    bool IsNewsTime=News.IsNewsTime(Symbol(),News_threshold,indices);   // Change Symbol to the symbol traded
    int max_news_score=0;
    for(int i=0;i<ArraySize(indices);++i)
    {
     if(indices[i]<0 || indices[i]>=ArraySize(News.TodaysNewsList)) continue;
     max_news_score=MathMax(max_news_score,News.TodaysNewsList[indices[i]].impact_score);
    }
    DashboardBusNewsScore=max_news_score;
    // We have news
    if(IsNewsTime)
    {
     if(Mode_News!=News_Display) {
     if(Mode_News==News_Avoid)
     {
      Sequence_New_News = false;
     }
     if(Mode_News==News_Pause)
     {
      Sequence_New_News = false; Sequence_Pause_News = true;
     }
     if(Mode_News==News_Close)
     {
      Sequence_New_News = false; Sequence_Pause_News = true; StopOut_Flag = true; // News own stopout
     }
     if(Mode_News==News_Only)
     {
      Sequence_New_News = true; Sequence_Pause_News = false;
     } }
     //if(!ObjectFind(0,(string)BackTestNewsStructArray[backtestnewsindex].Time))
     //VLineCreate(0,(string)BackTestNewsStructArray[backtestnewsindex].Time,0,BackTestNewsStructArray[backtestnewsindex].Time,C'80,0,0',STYLE_SOLID,3,false,false,false,0);
     if(!GoatChartHeadless() && !FastSpeed_Flag && DrawVLines)// && MQLInfoInteger(MQL_VISUAL_MODE)) // B58 headless
     {
      if(IsNewBar2(Period()) && ObjectGetInteger(0,IntegerToString(lines_news,4,'N'),OBJPROP_TIME) != iTime(NULL,Period(),0))
      {// this printing of news window region continuous lines
       VLineCreate(0,IntegerToString(lines_news++,4,'N'),0,iTime(NULL,Period(),0),C'0,0,60',STYLE_SOLID,3,true,false,true,0);  if(lines_news>999) lines_news=0;
      }
      if(ArraySize(News.TodaysNewsList)>0)
      {
       for(int i=0;i<ArraySize(News.TodaysNewsList);i++)
       {
        datetime et = News.TodaysNewsList[i].time;

        string s = TimeToString(et,TIME_MINUTES)+" "+News.TodaysNewsList[i].currency+" "+(string)News.TodaysNewsList[i].impact_score+" "+News.TodaysNewsList[i].name;

        string Lname = "L_"+s;
        if(ObjectFind(0,Lname) < 0 || (datetime)ObjectGetInteger(0,Lname,OBJPROP_TIME) != et) VLineCreate(0,Lname,0,et,clrCrimson,STYLE_DOT,1,false,false,false,0);

        string Tname = "T_"+s;
        if(ObjectFind(0,Tname) < 0 || (datetime)ObjectGetInteger(0,Tname,OBJPROP_TIME) != et)
        {
         int    n = ArraySize(News.TodaysNewsList);
         double pmax = ChartGetDouble(0, CHART_PRICE_MAX, 0);
         double pmin = ChartGetDouble(0, CHART_PRICE_MIN, 0);
         // limit vertical placement to 20%..80% of visible price range
         double frac = (n <= 1) ? 0.5 : ((double)i / (double)(n - 1));
         double f2   = 0.2 + 0.6 * frac;                 // 0.20..0.80
         double py   = pmax - f2 * (pmax - pmin);
         TextCreate(0,Tname,0,et,py,s,"Arial",Font_Size,clrCrimson,0.0,ANCHOR_LEFT_UPPER,false,false,true,0);
        }
       }
      }
     }
    }
    else
    {
     if(Mode_News==News_Only) Sequence_New_News = false;
     else                    {Sequence_New_News = true; Sequence_Pause_News = false;}

     if(!GoatChartHeadless() && !FastSpeed_Flag && DrawVLines && InActive && !(stm_cur.hour==0&&stm_cur.min<=15) && !(stm_cur.hour==23&&stm_cur.min>=45)) // MQLInfoInteger(MQL_VISUAL_MODE) // B58 headless
     {
      // if news lines are not printed then we can draw inactive lines if inactive time
      if(IsNewBar2(Period()) && ObjectGetInteger(0,IntegerToString(lines,4,'L'),OBJPROP_TIME) != iTime(NULL,Period(),0))
      {//C'60,0,0'
       VLineCreate(0,IntegerToString(lines++,4,'L'),0,iTime(NULL,Period(),0),clrDarkSlateGray,STYLE_SOLID,3,true,false,true,0); if(lines>999) lines=0;
      }
     }
    }
    if(!FastSpeed_Flag) NewsDisplayFunction(true,clrGold);
//-------
    int idx=0;
    static int LastBias=0;
    bool control_tower_v2=GOATUsingControlTowerBias();
    SGOATAIWireV2State control_tower_state;
    bool control_tower_verified=false;
    int CurBias=-999;
    g_GoatGateStateRead=false;
    if(control_tower_v2)
      {
       if(Mode_Bias!=Bias_Disabled)
         {
          control_tower_verified=GOATBiasWireV2.GetState(Symbol(),control_tower_state);
          g_GoatGateState=control_tower_state; g_GoatGateStateRead=true; // B44 item 4: the gate log's fields (log only)
          if(control_tower_verified && control_tower_state.actionable)
             CurBias=control_tower_state.signed_probability_percent;
         }
      }
    else CurBias=Bias.GetCurentBiasScore(Symbol(),idx);
    if(GlobalVariableCheck("Dashboard_ChartID") && MAGIC1!=0)
    {
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_VERIFIED"),(control_tower_verified ? 1.0 : 0.0));
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_AVAILABLE"),(control_tower_verified && control_tower_state.directive_available ? 1.0 : 0.0));
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_AT"),(double)TimeGMT());
    }
    DashboardBusBiasSentiment=0.0;
    if(control_tower_v2 && control_tower_verified && control_tower_state.directive_available)
       DashboardBusBiasSentiment=control_tower_state.signed_probability_percent;

    if(CurBias>=-100 && CurBias<=100) // We have valid bias
    {
     DashboardBusBiasSentiment=CurBias;
     if(Mode_Bias!=Bias_Display) {
     // we disregard Bias_Disabled and Bias_Display as they are covered indirectly in other functions
     int bias_dir = 0;
     if(Bias_threshold > 0)
     {
      if(CurBias >=  Bias_threshold) bias_dir =  1;
      if(CurBias <= -Bias_threshold) bias_dir = -1;
     }
     else
     {
      if(CurBias > 0) bias_dir =  1;
      if(CurBias < 0) bias_dir = -1;
     }
     // defaults
     Sequence_New_Bias_B   = true;  Sequence_New_Bias_S   = true;    // by default, new sequence is allowed
     Sequence_Pause_Bias_B = false; Sequence_Pause_Bias_S = false;   // trade pausing is disabled
     StopOut_Flag_B        = false; StopOut_Flag_S        = false;   // stopout is disabled

     static int Bias_LastSign = 0; // used by Bias_Close_high sentiment-flip stopout

     if(Mode_Bias==Bias_Opens) // Only add sequences in bias direction
     {
      // here only opening sequence and its trades in bias direction is ensured but with threshold check if non zero threshold
      // Sequence_Pause flags are only set if Mode_Bias_Trades includes trades
      if(bias_dir ==  1) {
       Sequence_New_Bias_S = false;
       if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_S = true;
      }
      else if(bias_dir == -1) {
       Sequence_New_Bias_B = false;
       if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_B = true;
      }
      else
      {
       Sequence_New_Bias_B = false; Sequence_New_Bias_S = false;
       if(Mode_Bias_Trades==Bias_SeqTrade) {Sequence_Pause_Bias_B = true; Sequence_Pause_Bias_S = true;}
      }
     }
     if(Mode_Bias==Bias_Close_low) // open restrictions with low level closing trigger
     {
      // close dormant with open abundant, opening with bias and closing on opposite extream
      if(CurBias > 0) {
       Sequence_New_Bias_S = false;
       if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_S = true;
      }
      if(CurBias < 0) {
       Sequence_New_Bias_B = false;
       if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_B = true;
      }
      if(Bias_threshold > 0)
      {
       if(CurBias >=  Bias_threshold) StopOut_Flag_S = true;
       if(CurBias <= -Bias_threshold) StopOut_Flag_B = true;
      }
     }
     if(Mode_Bias==Bias_Close_med) // med trade numbers since opening and closing with bias extremes
     {
      if(Bias_threshold > 0)
      {
       if(CurBias >=  Bias_threshold) {
        Sequence_New_Bias_S = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_S = true;
        StopOut_Flag_S = true;
       }
       else if(CurBias <= -Bias_threshold) {
        Sequence_New_Bias_B = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_B = true;
        StopOut_Flag_B = true;
       }
       else {
        Sequence_New_Bias_B = false; Sequence_New_Bias_S = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) {Sequence_Pause_Bias_B = true; Sequence_Pause_Bias_S = true;}
       }
      }
      else
      {
       if(CurBias > 0) {
        Sequence_New_Bias_S = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_S = true;
       }
       if(CurBias < 0) {
        Sequence_New_Bias_B = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_B = true;
       }
      }
     }
     if(Mode_Bias==Bias_Close_high) // Most restrictive: open only at extremes (if threshold>0) - stopout on sentiment flip (sign change)
     {
      bool extreme_ok = true;
      if(Bias_threshold > 0) extreme_ok = (MathAbs(CurBias) >= Bias_threshold);

      if(!extreme_ok)
      {
       Sequence_New_Bias_B = false; Sequence_New_Bias_S = false;
       if(Mode_Bias_Trades==Bias_SeqTrade) {Sequence_Pause_Bias_B = true; Sequence_Pause_Bias_S = true;}
      }
      else
      {
       if(CurBias > 0) {
        Sequence_New_Bias_S = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_S = true;
       }
       else if(CurBias < 0) {
        Sequence_New_Bias_B = false;
        if(Mode_Bias_Trades==Bias_SeqTrade) Sequence_Pause_Bias_B = true;
       }
      }
      int sign = 0;
      if(CurBias > 0) sign = 1;
      else if(CurBias < 0) sign = -1;
      if(sign != 0 && Bias_LastSign != 0 && sign != Bias_LastSign)
      {
       if(sign > 0) StopOut_Flag_S = true;   // flipped to bullish -> stop sells
       else         StopOut_Flag_B = true;   // flipped to bearish -> stop buys
      }
      if(sign != 0) Bias_LastSign = sign;
     }
     if(StopOut_Flag_B)
     {
      Sequence_New_Bias_B   = false;
      Sequence_Pause_Bias_B = true;
     }
     if(StopOut_Flag_S)
     {
      Sequence_New_Bias_S   = false;
      Sequence_Pause_Bias_S = true;
     }
     if(Seq_Buy.BiasRescueActive)  Sequence_New_Bias_B = false;
     if(Seq_Sell.BiasRescueActive) Sequence_New_Bias_S = false;
     }
     if(!GoatChartHeadless() && !FastSpeed_Flag && DrawVLines)// && MQLInfoInteger(MQL_VISUAL_MODE)) // B58 headless
     {
      if(IsNewBar2(Period()) && ObjectGetInteger(0,IntegerToString(lines_bias,4,'B'),OBJPROP_TIME) != iTime(NULL,Period(),0))
      {// no specific bias bar in bias case but the general bias color coded lines -100 all red to 100 all green
       // only draw bias lines if inactive lines have not been drawn first on the same bar in the news section
       int x = CurBias + 100; if(x<0) x=0; if(x>200) x=200;
       color c = (color)(((100*(200-x))/200) | (((100*x)/200)<<8));
       if(CurBias==0) c = clrGray;
       VLineCreate(0,IntegerToString(lines_bias++,4,'B'),0,iTime(NULL,Period(),0),c,STYLE_SOLID,3,true,false,true,0);  if(lines_bias>4999) lines_bias=0;
      }
      if(CurBias!=LastBias)
      {
        static int inc=0;
        string tname = "B_"+(string)inc++;

        if(ObjectFind(0,tname) < 0)
        {
         double ph = iHigh(NULL,Period(),iHighest(NULL,Period(),MODE_HIGH,30));
         double pl = iLow(NULL,Period(),iLowest(NULL,Period(),MODE_LOW,30));

         ObjectCreate(0,tname,OBJ_TEXT,0,TimeCurrent(),(bid>ph)?pl:ph);
         ObjectSetString(0,tname,OBJPROP_TEXT,"Bias="+(string)CurBias);
         ObjectSetInteger(0,tname,OBJPROP_COLOR,(CurBias>0)?clrCornflowerBlue:clrOrangeRed);//clrCrimson);
         ObjectSetInteger(0,tname,OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
         ObjectSetInteger(0,tname,OBJPROP_FONTSIZE,Font_Size);
         ObjectSetInteger(0,tname,OBJPROP_BACK,false);
        }
      }
     }
     LastBias=CurBias;
    }
    else
    {
     DashboardBusBiasSentiment=0.0;
     // Wire-v2 unavailable, withheld, neutral, or below-cutoff state cannot add risk.
     // It never force-closes an existing position. Live legacy behavior remains unchanged.
     bool bias_filter_active = (Mode_Bias!=Bias_Display && Mode_Bias!=Bias_Disabled);
     Sequence_New_Bias_B   = !bias_filter_active; Sequence_New_Bias_S = !bias_filter_active;
     bool pause_v2_additions=(bias_filter_active
                              && control_tower_v2
                              && Mode_Bias_Trades==Bias_SeqTrade);
#ifdef GOAT_RECORDED_BIAS_LIVE_GATE_V149
     // Tester/optimization replays recorded live bias through the live gate, so a point live
     // would not act on also pauses additions here as it does live. Live is unchanged.
     if(!control_tower_v2 && (MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)))
        pause_v2_additions=(bias_filter_active && Mode_Bias_Trades==Bias_SeqTrade);
#endif
     Sequence_Pause_Bias_B = pause_v2_additions; Sequence_Pause_Bias_S = pause_v2_additions;
     StopOut_Flag_B        = false; StopOut_Flag_S        = false;
     // no need to redraw inactive lines as that is already covered in the news section
    }
    if(!FastSpeed_Flag)
      {
       if(control_tower_v2 && Mode_Bias!=Bias_Disabled)
         {
           SetEdit(PanelDialog.m_edit_Bias1,"  "+GOATBiasWireV2.DisplayLine(control_tower_state),GOAT_UI_AI_TEXT);
           SetEdit(PanelDialog.m_edit_Bias2,"  "+GOATBiasWireV2.DetailLine(control_tower_state),GOAT_UI_MUTED_TEXT);
         }
       else BiasDisplayFunction(true,clrGold,idx);
      }
    GoatTimingSlot(1,timing_minute); // B49b (LAG-T)
   }
//-------------------------------------------------------------------------
   if(IsNewSecond())
   {
    GoatFeedClockServer(); // B49b (LAG-A): session, Friday and day-end logic on the server clock
    ulong timing_second=GoatTimingStart(); // B49b (LAG-T)
    int k;
         if(stm_cur.day_of_week==1)                         k=0;
    else if(stm_cur.day_of_week==2)                         k=1;
    else if(stm_cur.day_of_week==3)                         k=2;
    else if(stm_cur.day_of_week==4)                         k=3;
    else if(stm_cur.day_of_week==5)                         k=4;
    else                                                    k=4;  // Sat-Sun same as Friday

// B50:begin b50-server-session
    // B50 (A0): the server session table sets Active, InActive and Sequence_Pause_Close only under the server clock;
    // under Clock_NewYork GoatNYClockApply sets them from the New York session (A2), below.
    if(Clock_Mode!=Clock_NewYork)
    {
    if((stm_cur.hour>Hour_Start[k]||(stm_cur.hour==Hour_Start[k]&&stm_cur.min>=Minute_Start[k])) &&
       (stm_cur.hour<Hour_End[k]  ||(stm_cur.hour==Hour_End[k]  &&stm_cur.min<Minute_End[k])))
    {
     Active=true; SetEdit(PanelDialog.m_edit_Info_2,Strat,clr_Text,Font_Size); //clr_Text=clrWhite;
     if(InActive) {Sequence_Pause_Close=false;}
    }
    else {Active=false; InActive=true; SetEdit(PanelDialog.m_edit_Info_2,"INACTIVE",clrRed,Font_Size);}//clr_Text=clrRed;}
    }
// B50:end b50-server-session
    if(GoatCidGuardRefuses()) SetEdit(PanelDialog.m_edit_Info_2,"REFUSED: "+g_GoatCidGuardReason,clrRed,Font_Size); // B46: CID refusal on the panel

    if(!Trade_Friday && (stm_cur.day_of_week==5 || stm_cur.day_of_week==5))      Sequence_New_Friday=false;
    else                                                                         Sequence_New_Friday=true;

    if(!Trade_December && FastSpeed_Flag && stm_cur.mon==12)                     Sequence_New_Dec=false;
    else                                                                         Sequence_New_Dec=true;
    GoatNYClockApply(k); // B50 (A0): the New York clock (A2: GOAT_NYClock.mqh); with Clock_Server and no rollover block it changes nothing
//-------
    int Trades=0,Buys=0,Sells=0;
    double OpenLots=0.0,PL_Total=0.0,PL_Buy=0.0,PL_Sell=0.0,PL_Closed=0.0,PL_Today=0.0;

    //if(MaxLossLocal!=0.0 || MaxDailyLossLocal!=0.0 || MaxDailyProfitLocal!=0.0 || !FastSpeed_Flag)
    {
     for(int i=PositionsTotal()-1; i>=0; i--)
     {
      //if(PositionGetTicket(i)>0)
      if(m_position.SelectByIndex(i))
      {
     //if(PositionGetString(POSITION_SYMBOL) != _Symbol)                        continue;
       if(m_position.Symbol() != _Symbol)                                       continue;
     //if(PositionGetInteger(POSITION_MAGIC) != magic && magic != 0)            continue;
       if(m_position.Magic() != MAGIC1 && MAGIC1 != 0)                          continue;

       Trades++;
       OpenLots+=m_position.Volume();
       if(m_position.PositionType() == POSITION_TYPE_BUY)    {Buys++;  PL_Buy += (m_position.Profit()+m_position.Commission()+m_position.Swap());}
       if(m_position.PositionType() == POSITION_TYPE_SELL)   {Sells++; PL_Sell+= (m_position.Profit()+m_position.Commission()+m_position.Swap());}
      }
     }
     PL_Total = PL_Buy+PL_Sell;//Comment(m_position.Commission());
     if(DStartLocalLoss==99999 && GoatFeedGuardLive()) {DStartLocalLoss=PL_Total; DStartTime=g_GoatServerNow;} // B49b (LAG-A): the day that reset on the server clock starts on it
     if(DStartLocalLoss==99999) {DStartLocalLoss=PL_Total; DStartTime=TimeCurrent();}
    }
//-------
    if(MaxDailyLossLocal!=0.0 || MaxDailyProfitLocal!=0.0)
    {
     if(GoatFeedGuardLive()) HistorySelect(DStartTime,g_GoatServerNow); else // B49b (LAG-A): a stale end would miss today's closed deals from the daily stops
     HistorySelect(DStartTime,TimeCurrent());
     uint     total=HistoryDealsTotal();
     ulong    ticket=0;
     ulong    joinPositions[]; double joinProfits[]; datetime joinTimes[]; // B49a (F2): exits the magic filter skips

     for(uint i=0;i<total;i++)
     {
      if((ticket=HistoryDealGetTicket(i))>0)
      {
       if(HistoryDealGetString(ticket,DEAL_SYMBOL) != _Symbol)       continue;
       if(HistoryDealGetInteger(ticket,DEAL_MAGIC) != MAGIC1)        {if(Ledger_Mode==Ledger_PositionJoin) GoatLedgerCollectExit(ticket,joinPositions,joinProfits,joinTimes); continue;} // B49a (F2)
       //entry =HistoryDealGetInteger(ticket,DEAL_ENTRY);
       PL_Closed+=HistoryDealGetDouble(ticket,DEAL_PROFIT)+HistoryDealGetDouble(ticket,DEAL_COMMISSION)+HistoryDealGetDouble(ticket,DEAL_SWAP);
       if(Ledger_Mode==Ledger_PositionJoin) PL_Closed+=HistoryDealGetDouble(ticket,DEAL_FEE); // B49a (F2): fees count too
      }
     }
     for(int j=0;j<ArraySize(joinPositions);j++) if(GoatLedgerPositionMine(joinPositions[j])) PL_Closed+=joinProfits[j]; // B49a (F2): this chart's exits, joined by position
     PL_Today = PL_Total-DStartLocalLoss+PL_Closed;
    }//Comment("PLTot=",PL_Total," DStart=",DStartLocalLoss," PLCld=",PL_Closed);
//-------
    double DChangeEquity = AccountInfoDouble(ACCOUNT_EQUITY)-DStartEquity;
    CurrentDDD = 100*-1*DChangeEquity/DStartEquity;

    if(!FastSpeed_Flag)
    {
     PrintTradeStatus(k,Buys,Sells,PL_Buy,PL_Sell);

     if     (CurrentDDD>0) {SetEdit(PanelDialog.m_edit_Det3_1,"Daily Change");
                            SetEdit(PanelDialog.m_edit_Det3_2,DoubleToString(DChangeEquity,1)+"  "+DoubleToString(-CurrentDDD,2)+"%",clr_Sell,Font_Size);}
     else if(CurrentDDD<0) {SetEdit(PanelDialog.m_edit_Det3_1,"Daily Change");
                            SetEdit(PanelDialog.m_edit_Det3_2,DoubleToString(DChangeEquity,1)+"  "+DoubleToString(-CurrentDDD,2)+"%",clr_Buy,Font_Size);}
     else                  {SetEdit(PanelDialog.m_edit_Det3_1,"Daily Change");
                            SetEdit(PanelDialog.m_edit_Det3_2,DoubleToString(DChangeEquity,1)+"  "+DoubleToString(-CurrentDDD,2)+"%",clr_Text,Font_Size);}

                        SetEdit(PanelDialog.m_edit_Det4_1,"Running P&L / Max");     SetEdit(PanelDialog.m_edit_Det4_2,DoubleToString(PL_Total,1)+" / "+(MaxLossLocal!=0.0 ? DoubleToString(MaxLossLocal,0) : "no limit"));
     //if(PL_Today==0)   {SetEdit(PanelDialog.m_edit_Det5_1,"Magic Number");          SetEdit(PanelDialog.m_edit_Det5_2,(string)MAGIC1);}
     //else              {SetEdit(PanelDialog.m_edit_Det5_1,"Daily Local P&L / Max"); SetEdit(PanelDialog.m_edit_Det5_2,DoubleToString(PL_Today,1)+" / "+DoubleToString(MaxDailyLossLocal,0));}
     SetEdit(PanelDialog.m_edit_Det5_1,"Volume Method");          //SetEdit(PanelDialog.m_edit_Det5_2,Volume_mode_String);
     switch(Mode_Lots_Prog)
     {
      case Lots_Prog_Start:SetEdit(PanelDialog.m_edit_Det5_2,"Start Lots"); break;
      case Lots_Prog_Last: SetEdit(PanelDialog.m_edit_Det5_2,"Exponential Lots"); break;
      case Lots_Prog_Cum:  SetEdit(PanelDialog.m_edit_Det5_2,"Cumulative Lots"); break;
      case Lots_Prog_Cum2: SetEdit(PanelDialog.m_edit_Det5_2,"Front-Loaded Cumulative"); break;
      case Lots_Prog_CumPartial: SetEdit(PanelDialog.m_edit_Det5_2,"Cum + Partial"); break;
      case Lots_Prog_Peak: SetEdit(PanelDialog.m_edit_Det5_2,"Peak Lots"); break;
      case Lots_Prog_PeakSmart: SetEdit(PanelDialog.m_edit_Det5_2,"Smart Peak"); break;
      default:             SetEdit(PanelDialog.m_edit_Det5_2,"Unknown Mode"); break;
     }
    }
//-------
    if(g_GoatCloseOwedStop && GoatFeedGuardLive()) {StopOut_Flag=false; g_GoatCloseOwedStop=false;} // B49b (LAG-A): the owed close's stop comes down, so these stops read as if it were not there; one that fires owns the flag
    if(!StopOut_Flag && MaxLossLocal!=0.0 && PL_Total<=-MaxLossLocal)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Exit Reason: Max Local Running loss",Font_Size,"NULL",clrMagenta);
     Alert("Max Local Running Loss : Trading Stopped");
    }
    if(!StopOut_Flag && MaxLossGlobal!=0.0 && (AccountInfoDouble(ACCOUNT_BALANCE)-AccountInfoDouble(ACCOUNT_EQUITY))>=MaxLossGlobal)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Exit Reason: Max Global Running loss",Font_Size,"NULL",clrMagenta);
     Alert("Max Global Running Loss : Trading Stopped");
    }
    if(!StopOut_Flag && MaxDailyLossLocal!=0.0 && PL_Today<=-MaxDailyLossLocal)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Exit Reason: Max Local Running loss",Font_Size,"NULL",clrMagenta);
     Alert("Max Daily Local Loss Reached : Trading Stopped");
    }
    if(!StopOut_Flag && MaxDailyProfitLocal!=0.0 && PL_Today>=MaxDailyProfitLocal)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Exit Reason: Max Local Running loss",Font_Size,"NULL",clrMagenta);
     Alert("Max Daily Local Profit Reached : Trading Stopped");
    }
    if(!StopOut_Flag && MinLevelEquity!=0.0 && AccountInfoDouble(ACCOUNT_EQUITY)<=MinLevelEquity)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Low Equity Level Reached",Font_Size,"NULL",clrMagenta);
     Alert("Low Equity Level Reached : Trading Stopped");
    }
    if(!StopOut_Flag && MaxLevelEquity!=0.0 && AccountInfoDouble(ACCOUNT_EQUITY)>=MaxLevelEquity)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Equity Target Level Reached",Font_Size,"NULL",clrMagenta);
     Alert("Equity Target Level Reached : Trading Stopped");
    }
  /*if(!StopOut_Flag && CurrentDDD>=MaxDD)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Exit Reason: Max Daily DD",Font_Size,"NULL",clrMagenta);
     Alert("Max Daily DD Hit : Trading Stopped");
    }
    if(!StopOut_Flag && -CurrentDDD>=MaxDP)
    {
     StopOut_Flag = true;
     //ObjectSetText("06","Exit Reason: Daily Target Reached",Font_Size,"NULL",clrMagenta);
     Alert("Daily Target Reached : Trading Stopped");
    }*/
    if(GoatFeedGuardLive()) g_GoatCloseRealStop=StopOut_Flag; // B49b (LAG-A): whatever is up before the day and Friday actions is another stop's
    // End of Day/session
    if(Clock_Mode!=Clock_NewYork && InActive && stm_cur.hour>=Hour_End[k])//&& FindNumberOfPositions(OP_BUYSELL,MAGIC1)>0) B50 (A0): the NY clock runs its own day end (GoatNYClockApply)
    {
     if(Action_Dayend==Action_Close) StopOut_Flag = true;
     if(Action_Dayend==Action_Pause) Sequence_Pause_Close = true;
     //ObjectSetText("06","Exit Reason: Inactive time",Font_Size,"NULL",clrMagenta);
    }
    // End of day/session on friday
    if(Clock_Mode!=Clock_NewYork && InActive && stm_cur.day_of_week==5 && stm_cur.hour>=Hour_End[k])//&& FindNumberOfPositions(OP_BUYSELL,MAGIC1)>0) B50 (A0): the NY clock runs its own Friday close (GoatNYClockApply)
    {
     if(Action_Friday==Action_Close) StopOut_Flag = true;
     if(Action_Friday==Action_Close && GoatFeedGuardLive()) g_GoatCloseFridayFired=true; // B49b (LAG-A)
     if(Action_Friday==Action_Pause) Sequence_Pause_Close = true;
     //ObjectSetText("06","Exit Reason: Weekend Close",Font_Size,"NULL",clrMagenta);
    }
    //Comment(Sequence_Pause_Close);
//-------
    GoatCloseOwedAssert(Trades); // B49b (LAG-A): a Friday close still owed goes once the session is open
    if(StopOut_Flag)
    {
     if(Trades>0)
     {
      if(!g_GoatCloseOwed || !GoatFeedGuardLive() || g_GoatCloseRealStop || g_GoatCloseOwedDue) // B49b (LAG-A): a Friday close owed and not due is not sent, so a closed market is not asked every second; another stop's close always goes
      CloseAllPositions(OP_BUYSELL,MAGIC1);
      Trades=FindNumberOfPositions(OP_BUYSELL,MAGIC1);
     }
     if(Trades==0 && LastStopoutTime==0)
     {
      LastStopoutTime = TimeCurrent();
      Seq_Buy.End_Sequence ("Day/Weekend Close"); Seq_Buy_Virtual.End_Sequence ("Day/Weekend Close");
      Seq_Sell.End_Sequence("Day/Weekend Close"); Seq_Sell_Virtual.End_Sequence("Day/Weekend Close");
      if(!FastSpeed_Flag) GoatVLineCreate(0,Key+"_STOPOUT_"+TimeToString(TimeCurrent(),TIME_DATE)+" "+TimeToString(TimeCurrent(),TIME_MINUTES),0,iTime(NULL,Period(),0),clrDarkOrange,STYLE_SOLID,3,false,false,false,0); // B58 headless
     }
     if(Trades==0 && LastStopoutTime!=0 && (TimeCurrent()>(LastStopoutTime+Mode_Restart*60*60)) ) StopOut_Flag = false;
    }
    GoatCloseOwedAfter(Trades); // B49b (LAG-A): a Friday close that left positions open is owed; flat settles it
//-------
    if(!g_GoatNoTickRun) { // B49b (F4): a timer run never handles a bias edge (no rescue, no SL/TP on a stale quote); the next real tick does
    // Direction-specific Bias StopOut handling - Buy
    if(StopOut_Flag_B && !g_GoatLastStopOutB) // B49b (F1): the edge is a global (was a static), so the state file keeps it across a restart
    {
     HandleBiasExitBuy(Buys);
    }
    g_GoatLastStopOutB = StopOut_Flag_B; // B49b (F1)
//-------
    // Direction-specific Bias StopOut handling - Sell
    if(StopOut_Flag_S && !g_GoatLastStopOutS) // B49b (F1)
    {
     HandleBiasExitSell(Sells);
    }
    g_GoatLastStopOutS = StopOut_Flag_S; // B49b (F1)
    } // B49b (F4)
//-------
    if(AccountInfoDouble(ACCOUNT_EQUITY) > MaxEquity)
    {
     MaxEquity = AccountInfoDouble(ACCOUNT_EQUITY);
     ArraySort(DDs_PC); ArraySort(DDs_Actual);
     //ArraySortMQL4(DDs,WHOLE_ARRAY,0,MODE_ASCEND);
    }
    CurrentDD = (MaxEquity-AccountInfoDouble(ACCOUNT_EQUITY))/MaxEquity; if(CurrentDD > DDs_PC[0])     DDs_PC[0]     = CurrentDD;
    CurrentDD = (MaxEquity-AccountInfoDouble(ACCOUNT_EQUITY));           if(CurrentDD > DDs_Actual[0]) DDs_Actual[0] = CurrentDD;

    DashboardBusRollClosedBuckets(TimeCurrent());
    if(GlobalVariableCheck("Dashboard_ChartID"))
    {
     GlobalVariableSet(GoatSymbolGVName(Symbol(),GOAT_GV_FIELD_NEWS),DashboardBusNewsScore);
     GlobalVariableSet(GoatSymbolGVName(Symbol(),GOAT_GV_FIELD_BIAS),DashboardBusBiasSentiment);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_OPEN_TRADES),(double)Trades);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_OPEN_LOTS),OpenLots);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_OPEN_PL),PL_Total);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_PL_DAILY),DashboardBusClosedPLDaily);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_PL_WEEKLY),DashboardBusClosedPLWeekly);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_PL_TOTAL),DashboardBusClosedPLTotal);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_TRADES_TOTAL),(double)DashboardBusClosedTradesTotal);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_MODE"),(double)Mode_Bias);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_PROTOCOL"),(double)Bias_Protocol);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_THRESHOLD"),(double)Bias_threshold);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),"AI_SCOPE"),(double)Mode_Bias_Trades);
     GlobalVariableSet(GoatChildGVName(MAGIC1,Symbol(),GOAT_GV_FIELD_HEARTBEAT),(double)TimeCurrent());

     GoatDirectionGuardPublish(Seq_Buy.GuardRealStarted,Seq_Sell.GuardRealStarted);
     string dashboard_status="Active";
     if(DashboardPortfolioPaused) dashboard_status="Paused";
     else if(!Active || InActive) dashboard_status="Inactive";
     if(!DashboardPortfolioPaused && (StopOut_Flag || Pause_Flag || Sequence_Pause_Close || Sequence_Pause_News || Sequence_Pause_Bias_B || Sequence_Pause_Bias_S))
        dashboard_status="Paused";
     if(GoatCidGuardStatus()!="") dashboard_status=GoatCidGuardStatus(); // B46: the dashboard row shows a CID refusal
     if(g_GoatSingleQuotesStale && dashboard_status=="Active") dashboard_status="Stale quotes"; // B51 (section 8.3): a single's partial, break-even and trailing are holding; a CID refusal, paused or inactive says more
     DashboardBusSendStatus(dashboard_status);
    }
  //PartialClose();
    GoatTimingSlot(0,timing_second); // B49b (LAG-T)
    GoatFeedClockFeed(); // B49b (LAG-A)
   }
   if(g_GoatNoTickRun) return; // B49b (F4): the no-tick timer runs only the per-second block above: never trails, signals or enters
//-------------------------------------------------------------------------
   if(CheckTrailingLockTPNow())// && Active)
   {
    ulong timing_trailing=GoatTimingStart(); // B49b (LAG-T)
    GoatSinglePartial(); // B51 (section 8.3): the single's one partial close, before its stop moves
    GoatSingleModify(); // B51 (beta-1b): the single's break-even and trailing (TrailingStoploss never runs for a single: its lock is parked)
    if(Seq_Buy.Active && bid > Seq_Buy.Level_Lock)
    {
     if(Mode_Trail==Trail_Lock_Pro) {if(bid>Seq_Buy.Level_Lock+Seq_Buy.Size_TSL)    Seq_Buy.TrailingStoploss();}
     else                                                                           Seq_Buy.TrailingStoploss();
    }
    if(Seq_Sell.Active && ask < Seq_Sell.Level_Lock)
    {
     if(Mode_Trail==Trail_Lock_Pro) {if(ask<Seq_Sell.Level_Lock-Seq_Sell.Size_TSL)  Seq_Sell.TrailingStoploss();}
     else                                                                           Seq_Sell.TrailingStoploss();
    }

    if(LP_Size_<0)
    {
     if(Seq_Buy_Virtual.Active)  Seq_Buy_Virtual.UpdateLock();
     if(Seq_Sell_Virtual.Active) Seq_Sell_Virtual.UpdateLock();
    }

    if(Seq_Buy_Virtual.Active &&       (bid>=Seq_Buy_Virtual.Level_Lock || Seq_Buy_Virtual.Trailing))
    {
     if(Mode_Trail==Trail_Lock_Pro) {if(bid>=Seq_Buy_Virtual.Level_Lock+Seq_Buy_Virtual.Size_TSL)    Seq_Buy_Virtual.TrailingStoploss();}
     else                                                                                            Seq_Buy_Virtual.TrailingStoploss();
    }
    if(Seq_Sell_Virtual.Active &&      (ask<=Seq_Sell_Virtual.Level_Lock || Seq_Sell_Virtual.Trailing)) //ask<Seq_Sell_Virtual.Level_Lock || Seq_Sell_Virtual.Trailing)
    {
     if(Mode_Trail==Trail_Lock_Pro) {if(ask<=Seq_Sell_Virtual.Level_Lock-Seq_Sell_Virtual.Size_TSL)  Seq_Sell_Virtual.TrailingStoploss();}
     else                                                                                            Seq_Sell_Virtual.TrailingStoploss();
    }
    GoatTimingSlot(2,timing_trailing); // B49b (LAG-T)
   }
//-------------------------------------------------------------------------
   if(Seq_Buy.Active  && !Seq_Buy.Traded)
   {
    if(Seq_Buy.Level_TSL!=0.0 && bid<=Seq_Buy.Level_TSL)          Seq_Buy.End_Sequence("Trailing Virtual");
    if(Seq_Buy.Level_TP!=0.0  && bid>=Seq_Buy.Level_TP)           Seq_Buy.End_Sequence("Virtual TP");       // confirmed Bid>=
   }
   if(Seq_Sell.Active && !Seq_Sell.Traded)
   {
    if(Seq_Sell.Level_TSL!=0.0 && ask>=Seq_Sell.Level_TSL)        Seq_Sell.End_Sequence("Trailing Virtual");
    if(Seq_Sell.Level_TP!=0.0  && ask<=Seq_Sell.Level_TP)         Seq_Sell.End_Sequence("Virtual TP");
   }

   if(Seq_Buy_Virtual.Active)
   {
    if(InActive) Seq_Buy_Virtual.End_Sequence("InActive Time");
    if(Seq_Buy_Virtual.Level_TSL!=0.0 && bid<=Seq_Buy_Virtual.Level_TSL)   Seq_Buy_Virtual.End_Sequence("Trailing Virtual");  //confirmed Bid<=
    //if(Seq_Buy_Virtual.Level_TP!=0.0  && bid>=Seq_Buy_Virtual.Level_TP)    Seq_Buy_Virtual.End_Sequence("Virtual TP");
   }
   if(Seq_Sell_Virtual.Active)
   {
    if(InActive) Seq_Sell_Virtual.End_Sequence("InActive Time");
    if(Seq_Sell_Virtual.Level_TSL!=0.0 && ask>=Seq_Sell_Virtual.Level_TSL)  Seq_Sell_Virtual.End_Sequence("Trailing Virtual");
    //if(Seq_Sell_Virtual.Level_TP!=0.0  && ask<=Seq_Sell_Virtual.Level_TP)   Seq_Sell_Virtual.End_Sequence("Virtual TP");
   }
//-------------------------------------------------------------------------
   if( CheckSignalNow() )//|| Check_Forced)
   {
    ulong timing_signal=GoatTimingStart(); // B49b (LAG-T)
    ulong profile_started=g_PerformanceProfileTester ? GetMicrosecondCount() : 0;
    bool checked=false;
    Shift_Sig = 1;

    if(!Sequence_Pause_Close&&!Sequence_Pause_News) // no need to waste computing while paused
    {
     UpdateRSI(Shift_Sig);

     if(EMA_MustCheck||ADX_MustCheck||BB_MustCheck||MACD_MustCheck||RSI2_MustCheck) {UpdateCurrentSignals(Shift_Sig); checked=true;}
    }
    GoatSingleSignalExits(checked); // B50 (A0): the single's opposite-signal exit, on the signal cadence, in or out of session (A3)

    if(Active)
    {
     // an adjustment for good comparison Weekend Close
     //if(Active && CloseTradesWeekend && stm_cur.day_of_week==1 && stm_cur.hour==Hour_Start[0] && stm_cur.min==Minute_Start[0]) {if(FirstRun) FirstRun=false; else return;}
     if(TimeCurrent()>Expiry && !GoatExpiryManageOnly()) {Alert("This version expired on "+TimeToString(Expiry,TIME_DATE)+". Go to "+URL_Web+" to download the latest version."); ExpertRemove();} // B49b (F1): live, manage-only (no start passes DashboardEntryAllowed)
     //if(!IsLicensed())    {Alert("Trial Expired"); return;}
     //if(!FastSpeed_Flag) OnlineValidationFunction(MetatraderKey,ServerBreakDownDays,false);
     SetEdit(PanelDialog.m_edit_Info_2,"Active: Checking...",clrLime,Font_Size);

     if(InActive) InitializeFlags();

     if(!checked) UpdateCurrentSignals(Shift_Sig);

      if(!DashboardPortfolioPaused&&Allow_New_Sequence&&Sequence_New_Friday&&Sequence_New_Dec&&(DashboardTradeAllowBuy||DashboardTradeAllowSell)&&!g_GoatEntryBlocked) SignalEntryTrigger();//Buys,Sells); B50 (A0): no new entry while the clock blocks it (rollover, live clock mismatch)
     //SignalExitTrigger();
     //OrderUpdate();
     //File_update=true;
     //if(ChartAdjust) AllDisplaySettings();
     InActive=false;
    }
    if(MQLInfoInteger(MQL_VISUAL_MODE)) ChartRedraw(0);
    GoatTimingSlot(3,timing_signal); // B49b (LAG-T)
    GoatPerformanceRecord(g_PerfSignalUS,g_PerfSignalCalls,profile_started);
   }
 //else ObjectSetText(IntegerToString(TotalText_Trade-2,2,'0')," ",Font_Size-1,"NULL",clrLime);
//-------------------------------------------------------------------------
   static bool LastBuyTradeSignal=false,LastSellTradeSignal=false;

   ulong timing_exits=GoatTimingStart(); // B49b (LAG-T)
   GoatSingleTimeStop(); // B50 (A0): the single's time stop, on each new bar of Single_Time_Stop_TF (A3)
   Seq_Buy.ClosePendingPump(); Seq_Sell.ClosePendingPump(); // B49b (F3): an end deferred until flat retries its close
   bool buyMlpsExit=false,sellMlpsExit=false;
   if(Seq_Buy.Active)  buyMlpsExit  = Seq_Buy.EnforceSequenceMLPS("tick");
   if(Seq_Sell.Active) sellMlpsExit = Seq_Sell.EnforceSequenceMLPS("tick");
   GoatTimingSlot(4,timing_exits); // B49b (LAG-T)

   GoatDirectionGuardMaintenance(Seq_Buy.Active,Seq_Sell.Active);
   ulong timing_sequence=GoatTimingStart(); // B49b (LAG-T)
   bool sequenceCheckNow=CheckSequenceNow();
   if(sequenceCheckNow && !Sequence_Pause_Close)// && Active) // close or inactivity pause takes precedence over other pause types
   {
    if(Seq_Buy.Active)
    {
     if(buyMlpsExit)
        LastBuyTradeSignal = false;
     else
     {
      if(Seq_Buy.Traded && Mode_Lots_Prog==Lots_Prog_CumPartial && Partial_Profit_Factor>0.0 && ask >= Seq_Buy.Level_Retrace && Seq_Buy.Level_Retrace>0.0)
         Seq_Buy.HandlePartialRetrace(ask);
      if(Seq_Buy.Traded && Mode_Lots_Prog==Lots_Prog_PeakSmart && Peak_Smart_Release_PC>0.0 && bid >= Seq_Buy.Level_Retrace && Seq_Buy.Level_Retrace>0.0)
         Seq_Buy.HandlePeakSmartRetrace(bid);

      if(Engine_Mode==Engine_Single) LastBuyTradeSignal = false; else // B50 (A0): a single never adds a grid level
      if(Seq_Buy.Adopted) LastBuyTradeSignal = false; else // B49a (F1-lite): an adopted basket's adds are frozen, so no grid check and no GetSize (OnInit's own tick runs before the ATR indicator is ready; Claude-Mac GOAT-EA#266)
      if(ask < (Seq_Buy.Level_Last-GetSize(GRID_VALID,Seq_Buy.Level_Count,Seq_Buy.Size_Grid)) && ((RSI_Mode==RSI_Disabled) || RSI_Sig==OP_BUY) )// && BuySig)
      {
       if(Sequence_Pause_News)
       {
        if(!LastBuyTradeSignal) Trades_Skipped_News++;
       }
       else if(Sequence_Pause_Bias_B && !Seq_Buy.BiasRescueActive)
       {
        if(!LastBuyTradeSignal) Trades_Skipped_Bias_B++;
       }
        else if(DashboardPortfolioPaused || !DashboardTradeAllowed(OP_BUY))
        {
        }
       else
       {
        Seq_Buy.Add_Level(ask); //return;
       }
       LastBuyTradeSignal = true; // we are currently in add trade condition so Last TradeSignal is true
      }
      else LastBuyTradeSignal = false; // last time sequence conditions didnt try adding a new trade
     }
    }
    else LastBuyTradeSignal = false; // last time sequence conditions didnt try adding a new trade
//--------
    if(Seq_Sell.Active)
    {
     if(sellMlpsExit)
        LastSellTradeSignal = false;
     else
     {
      if(Seq_Sell.Traded && Mode_Lots_Prog==Lots_Prog_CumPartial && Partial_Profit_Factor>0.0 && bid <= Seq_Sell.Level_Retrace && Seq_Sell.Level_Retrace>0.0)
         Seq_Sell.HandlePartialRetrace(bid);
      if(Seq_Sell.Traded && Mode_Lots_Prog==Lots_Prog_PeakSmart && Peak_Smart_Release_PC>0.0 && ask <= Seq_Sell.Level_Retrace && Seq_Sell.Level_Retrace>0.0)
         Seq_Sell.HandlePeakSmartRetrace(ask);

      if(Engine_Mode==Engine_Single) LastSellTradeSignal = false; else // B50 (A0): a single never adds a grid level
      if(Seq_Sell.Adopted) LastSellTradeSignal = false; else // B49a (F1-lite): an adopted basket's adds are frozen, so no grid check and no GetSize (Claude-Mac GOAT-EA#266)
      if(bid > (Seq_Sell.Level_Last+GetSize(GRID_VALID,Seq_Sell.Level_Count,Seq_Sell.Size_Grid)) && ((RSI_Mode==RSI_Disabled) || RSI_Sig==OP_SELL) )// && SellSig)
      {
       if(Sequence_Pause_News)
       {
        if(!LastSellTradeSignal) Trades_Skipped_News++;
       }
       else if(Sequence_Pause_Bias_S && !Seq_Sell.BiasRescueActive)
       {
        if(!LastSellTradeSignal) Trades_Skipped_Bias_S++;
       }
        else if(DashboardPortfolioPaused || !DashboardTradeAllowed(OP_SELL))
        {
        }
       else
       {
        Seq_Sell.Add_Level(bid); //return;
       }
       LastSellTradeSignal = true; // we are currently in add trade condition so Last TradeSignal is true
      }
      else LastSellTradeSignal = false; // last time sequence conditions didnt try adding a new trade
     }
    }
    else LastSellTradeSignal = false; // last time sequence conditions didnt try adding a new trade
//----------------------
    if(Seq_Buy_Virtual.Active && !DashboardPortfolioPaused && DashboardTradeAllowed(OP_BUY) && !Sequence_Pause_News && !Sequence_Pause_Bias_B)
    {
     if(ask < (Seq_Buy_Virtual.Level_Last-GetSize(GRID_VALID,Seq_Buy_Virtual.Level_Count,GetSize(GRID))) && ((RSI_Mode==RSI_Disabled) || RSI_Sig==OP_BUY) )// && BuySig)
     {
      Seq_Buy_Virtual.Add_Level(ask); //return;
     }
    }
    if(Seq_Sell_Virtual.Active && !DashboardPortfolioPaused && DashboardTradeAllowed(OP_SELL) && !Sequence_Pause_News && !Sequence_Pause_Bias_S)
    {
     if(bid > (Seq_Sell_Virtual.Level_Last+GetSize(GRID_VALID,Seq_Sell_Virtual.Level_Count,GetSize(GRID))) && ((RSI_Mode==RSI_Disabled) || RSI_Sig==OP_SELL) )// && SellSig)
     {
      Seq_Sell_Virtual.Add_Level(bid); //return;
     }
    }
   }
   GoatTimingSlot(5,timing_sequence); // B49b (LAG-T)
//-------------------------------------------------------------------------
   return;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49b:begin signal-ready
// B49b (F7 SIG-02): no CopyBuffer return was checked. A copy that fails while the buffer holds fewer values than the
// indicator then reads (an empty one before its first successful copy, or a partial copy near the start of history) is
// indexed out of range and MT5 removes the EA. Each indicator's evaluation is now gated on a probe copy with the real
// call's arguments: ready when it yields every value read, or when it fails over a buffer that already holds them (B49a
// then reuses those values, so does B49b). Not ready: the signal is NEUTRAL (OP_NULL, no entry on it) until the next
// evaluation, logged once per indicator. Every B49a run that did not crash takes the same branch as before.
bool g_goat_signal_short_logged[6];   // 0 RSI, 1 EMA, 2 ADX, 3 BB, 4 MACD, 5 RSI2
bool GoatSignalBufferReady(const int handle,const int buffer,const int shift,const int count,const int need,double &buf[]) // B49b (F7, Codex GOAT-EA#270 P2): copies into the buffer it judges
  {
   int copied=CopyBuffer(handle,buffer,shift,count,buf); // B49b (F7, Codex GOAT-EA#270 P2): the one copy the evaluation reads
   return copied>=need || (copied<0 && ArraySize(buf)>=need);
  }
bool GoatSignalReady(const int id,const string name,const bool ready,int &sig)
  {
   if(ready) {g_goat_signal_short_logged[id]=false; return true;}
   sig=OP_NULL;
   if(!g_goat_signal_short_logged[id])
     {
      g_goat_signal_short_logged[id]=true;
      Print("GOAT signals: ",name," buffer not ready err=",IntegerToString(GetLastError())," symbol=",_Symbol,
            " (signal NEUTRAL, no entry on it until the indicator reads)");
     }
   return false;
  }
bool GoatEmaBuffersReady(const int shift)
  {
   // Claude-Mac 6439600461: the trend loop only compares pairs (i!=j), so with one EMA no buffer is read and B49a never
   // indexes it; it then signals by mode. Each EMA is still copied, as in B49a, but one EMA needs no value.
   int need=(EMA_Count>=2 ? 1 : 0);
   for(int i=0;i<EMA_Count;i++) if(!GoatSignalBufferReady(EMA_handles[i],0,shift-0,1,need,EMAs[i].Buf)) return false;
   return true;
  }
// B49b:end signal-ready
// B58:begin warm
// B58 PR 3 (GOAT-EA#396 rows 3, 9, 31, 33, 34; Claude-Mac goatai#2943 7475662419). The first CopyBuffer of a handle whose
// series is not built yet waits inside MT5, in a timed poll on the EA thread, until the indicator has data: probe pass 4b
// measured 49.8 s on a cold MN1 series, in OnTimer. On a live headless chart OnInit copies every handle the roots read
// once, so that wait is paid there. In probe pass 4c each OnInit copy returned data on its first call (3.9 s at most), and
// the next copy took 2-7 us. The copies go into a local array, so no buffer the roots read changes. A handle that is not
// ready after its first copy is copied again every 100 ms, for up to GOAT_WARM_POLL_MS in all.
// Ready (GoatWarmReady; Codex goatai#2943 7477916053 item 2, Claude-Mac 7477928356), in this order: BarsCalculated is
// above 0 (nothing else is asked of a handle without data); every bar of its series is calculated (BarsCalculated >= Bars),
// so every index a root can ask is calculated, GoatBrkATR's time-derived one included (it copies only an index below Bars:
// GoatBrkBarAt's, or the bar after it when that one was still forming, if the series holds it; Codex 7480711956 item 2);
// the series holds the deepest bar the other roots read (GoatWarmDepth); and every buffer the roots read from the
// handle copies in full, from the current bar to that deepest one.
// A handle not ready by the bound is cold (Codex goatai#2943 7476340361: no root may copy it to find out it is still not
// ready). It is logged by name, kept on the cold list, and its global (the slot the roots read) is set to INVALID_HANDLE,
// so each root's CopyBuffer fails at once, without touching the series, and the root takes the failed-copy path it already
// has (GoatSignalBufferReady: NEUTRAL, or B49b's reuse of the values it holds from the same indicator; GoatBrkATR: 0;
// GoatSingleOpen: refused, "no ATR on the closed bar"; GetSize: GoatAtrUnavailable while ATR_Buf is empty). Once a second
// OnTimer asks each cold handle GoatWarmReady (probe pass 5: BarsCalculated never waits with the main thread held, 4 us at
// most; passes 6 and 6c: nor do Bars, the readiness copies or a copy of the deepest bar, on built series of every kind: no
// call reached 100 ms in six 700 ms holds). Ready, the handle goes back into its slot, with one log line, and the roots copy
// it as before.
// A live re-init keeps EA globals, the roots' caches too (Codex 7477916053 item 3): GoatWarmBind frees a slot's cache when
// the indicator behind it changed (symbol, timeframe, inputs, made or not; a PERIOD_CURRENT timeframe is the chart's own
// period, GoatWarmTfKey, Codex 7480711956 item 1), so a failed copy never reuses another
// indicator's values; an unchanged indicator keeps them (B49b's reuse). The cold list is released at the top of OnInit,
// before any handle is made (item 1: MT5 hands back the same handle for an identical indicator; probe pass 6 found it counts
// references (after one release the other request's handle kept calculating), so either order keeps this init's handles;
// releasing first does not rely on that count).
// Never in the tester, never with the switch off: the list stays empty, no slot or cache changes, and OnInit, OnTimer and
// every root copy are B57's.
#define GOAT_WARM_POLL_MS 30000
int    g_GoatWarmColdHandle[];   // the handles OnInit could not warm, out of their slots
int    g_GoatWarmColdSlot[];     // the slot each one goes back into (GoatWarmSlotSet)
string g_GoatWarmColdName[];     // its name, for the log
string g_GoatWarmSource[];       // per slot, the indicator whose values its cache holds (GoatWarmSource); kept over a re-init
void GoatWarmAdd(int &handles[],int &slots[],string &names[],const int handle,const int slot,const string name)
  {
   int k=ArraySize(handles);
   ArrayResize(handles,k+1); ArrayResize(slots,k+1); ArrayResize(names,k+1);
   handles[k]=handle; slots[k]=slot; names[k]=name;
  }
bool GoatWarmCopy(const int handle,const int buffer)
  {
   double v[];
   return CopyBuffer(handle,buffer,0,1,v)>0;
  }
// The global a root reads for each slot: 0 ATR_MA_handle, 1 RSI_handle, 2 ADX_handle, 3 BB_handle, 4 MACD_handle,
// 5 RSI2_handle, 10+i EMA_handles[i].
void GoatWarmSlotSet(const int slot,const int handle)
  {
   if(slot==0) ATR_MA_handle=handle;
   if(slot==1) RSI_handle=handle;
   if(slot==2) ADX_handle=handle;
   if(slot==3) BB_handle=handle;
   if(slot==4) MACD_handle=handle;
   if(slot==5) RSI2_handle=handle;
   if(slot>=10 && slot-10<ArraySize(EMA_handles)) EMA_handles[slot-10]=handle;
  }
// What the roots read from each slot (Shift_Sig is 1 on every signal path): its timeframe; its buffers (ADX: main, +DI,
// -DI; BB: base, upper, lower; MACD: buffer 1; the others: 0); and how many bars, from the current one, reach the deepest
// they read: RSI, RSI2 and BB shift 1 count 2 (3); ADX, MACD and each EMA shift 1 count 1 (2); ATR bars 0 and 1 in GetSize
// and GoatSingleOpen (2), and GoatBrkATR's time-derived index, below Bars, which BarsCalculated >= Bars covers.
ENUM_TIMEFRAMES GoatWarmTf(const int slot)
  {
   if(slot==0) return ATR_TF;
   if(slot==1) return RSI_TF;
   if(slot==2) return ADX_TF;
   if(slot==3) return BB_TF;
   if(slot==4) return MACD_TF;
   if(slot==5) return RSI2_TF;
   return EMA_TF;
  }
int GoatWarmBuffer(const int slot,const int k)
  {
   if(slot==2) return (k==0 ? MAIN_LINE : (k==1 ? PLUSDI_LINE : (k==2 ? MINUSDI_LINE : -1)));
   if(slot==3) return (k==0 ? BASE_LINE : (k==1 ? UPPER_BAND : (k==2 ? LOWER_BAND : -1)));
   if(k>0) return -1;
   return (slot==4 ? 1 : 0);
  }
int GoatWarmDepth(const int slot)
  {
   return ((slot==1 || slot==3 || slot==5) ? 3 : 2);
  }
// The bars calculated when the handle is ready, else 0.
int GoatWarmReady(const int handle,const int slot)
  {
   int calc=BarsCalculated(handle);
   if(calc<=0) return 0;
   int bars=Bars(_Symbol,GoatWarmTf(slot)),depth=GoatWarmDepth(slot);
   if(calc<bars || bars<depth) return 0;
   for(int k=0;GoatWarmBuffer(slot,k)>=0;k++)
     {
      double v[];
      if(CopyBuffer(handle,GoatWarmBuffer(slot,k),0,depth,v)!=depth) return 0;
     }
   return calc;
  }
void GoatWarmColdRemove(const int i)
  {
   int n=ArraySize(g_GoatWarmColdHandle);
   for(int j=i;j<n-1;j++) {g_GoatWarmColdHandle[j]=g_GoatWarmColdHandle[j+1]; g_GoatWarmColdSlot[j]=g_GoatWarmColdSlot[j+1]; g_GoatWarmColdName[j]=g_GoatWarmColdName[j+1];}
   ArrayResize(g_GoatWarmColdHandle,n-1); ArrayResize(g_GoatWarmColdSlot,n-1); ArrayResize(g_GoatWarmColdName,n-1);
  }
// Every OnInit, whatever the chart, before it makes any handle: a live re-init keeps EA globals, so the previous init's cold
// handles are released and the list emptied.
void GoatWarmColdClear()
  {
   for(int i=0;i<ArraySize(g_GoatWarmColdHandle);i++) IndicatorRelease(g_GoatWarmColdHandle[i]);
   ArrayResize(g_GoatWarmColdHandle,0); ArrayResize(g_GoatWarmColdSlot,0); ArrayResize(g_GoatWarmColdName,0);
  }
// The timeframe a slot's indicator runs on, for its key: PERIOD_CURRENT (TF_Cur) is the chart's own period, so on the same
// symbol a chart period change is a new indicator and frees the cache; a fixed timeframe keys as itself, so its reuse is
// kept when only the chart period changes (Codex goatai#2943 7480711956 item 1).
string GoatWarmTfKey(const ENUM_TIMEFRAMES tf)
  {
   return (string)(tf==PERIOD_CURRENT ? Period() : tf);
  }
// The indicator behind each slot in this init, from the arguments OnInit makes it with; "" when OnInit does not make it.
string GoatWarmSource(const int slot)
  {
   string s=_Symbol+"|";
   if(slot==0) return (((Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0) || Engine_Mode==Engine_Single || BRK_Start_Seq) ? s+"ATR|"+GoatWarmTfKey(ATR_TF)+"|"+(string)ATR_Period+"|"+(string)ATR_Method : "");
   if(slot==1) return (RSI_Mode !=RSI_Disabled   ? s+"RSI|"+GoatWarmTfKey(RSI_TF)+"|"+(string)RSI_Period+"|"+(string)RSI_Price : "");
   if(slot==2) return (ADX_Mode !=Trade_Disabled ? s+"ADX|"+GoatWarmTfKey(ADX_TF)+"|"+(string)ADX_Period : "");
   if(slot==3) return (BB_Mode  !=BB_Disabled    ? s+"BB|"+GoatWarmTfKey(BB_TF)+"|"+(string)BB_Period+"|"+(string)BB_Deviation+"|"+(string)BB_Price : "");
   if(slot==4) return (MACD_Mode!=Trade_Disabled ? s+"MACD|"+GoatWarmTfKey(MACD_TF)+"|"+MACD_Path+"|"+(string)MACD_Fast+"|"+(string)MACD_Slow+"|"+(string)MACD_Signal+"|"+(string)MACD_Price+"|"+(string)MACD_Deviations+"|"+(string)MACD_Mode_Trend : "");
   if(slot==5) return (RSI2_Mode!=RSI_Disabled   ? s+"RSI2|"+GoatWarmTfKey(RSI2_TF)+"|"+(string)RSI2_Period+"|"+(string)RSI2_Price : "");
   return (EMA_Mode!=Trade_Disabled ? s+"EMA|"+GoatWarmTfKey(EMA_TF)+"|"+(string)EMA_Period+"|"+(string)EMA_Exponent+"|"+(string)(slot-10)+"|"+(string)EMA_Method+"|"+(string)EMA_Price : "");
  }
// The cache each slot's roots copy into and reuse after a failed copy.
void GoatWarmCacheFree(const int slot)
  {
   if(slot==0) ArrayResize(ATR_Buf,0);
   if(slot==1) ArrayResize(RSI_Buf,0);
   if(slot==2) {ArrayResize(ADX_Main_Buf,0); ArrayResize(ADX_PLS_Buf,0); ArrayResize(ADX_MNS_Buf,0);}
   if(slot==3) {ArrayResize(BB_Mi_Buf,0); ArrayResize(BB_Hi_Buf,0); ArrayResize(BB_Lo_Buf,0);}
   if(slot==4) ArrayResize(MACD_Clr_Buf,0);
   if(slot==5) ArrayResize(RSI2_Buf,0);
   if(slot>=10 && slot-10<ArraySize(EMAs)) ArrayResize(EMAs[slot-10].Buf,0);
  }
// Every live headless OnInit, before the warm-up: a slot whose indicator is not the one its cache was filled from loses
// the cache; an unchanged one keeps it.
void GoatWarmBind()
  {
   int n=10+ArraySize(EMA_handles);
   ArrayResize(g_GoatWarmSource,n);
   for(int s=0;s<n;s++)
     {
      if(s>5 && s<10) continue;
      string src=GoatWarmSource(s);
      if(src==g_GoatWarmSource[s]) continue;
      GoatWarmCacheFree(s);
      g_GoatWarmSource[s]=src;
     }
  }
int GoatWarmHandles()
  {
   GoatWarmBind();
   int handles[],slots[]; string names[];
   // ATR_MA_handle exists only when OnInit made it: for the grid's ATR sizes, the single-trade engine or a breakout sequence.
   if((Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0) || Engine_Mode==Engine_Single || BRK_Start_Seq)
      GoatWarmAdd(handles,slots,names,ATR_MA_handle,0,"ATR");
   if(RSI_Mode !=RSI_Disabled)   GoatWarmAdd(handles,slots,names,RSI_handle,1,"RSI");
   if(EMA_Mode !=Trade_Disabled) for(int i=0;i<EMA_Count;i++) GoatWarmAdd(handles,slots,names,EMA_handles[i],10+i,"EMA "+IntegerToString(i+1));
   if(ADX_Mode !=Trade_Disabled) GoatWarmAdd(handles,slots,names,ADX_handle,2,"ADX");
   if(BB_Mode  !=BB_Disabled)    GoatWarmAdd(handles,slots,names,BB_handle,3,"BB");
   if(MACD_Mode!=Trade_Disabled) GoatWarmAdd(handles,slots,names,MACD_handle,4,"MACD");
   if(RSI2_Mode!=RSI_Disabled)   GoatWarmAdd(handles,slots,names,RSI2_handle,5,"RSI2");
   int n=ArraySize(handles),open=0;
   bool read[];
   ArrayResize(read,n);
   uint t0=GetTickCount();
   for(int i=0;i<n;i++) {read[i]=GoatWarmCopy(handles[i],GoatWarmBuffer(slots[i],0)) && GoatWarmReady(handles[i],slots[i])>0; if(!read[i]) open++;}
   uint p0=GetTickCount();
   while(open>0 && GetTickCount()-p0<GOAT_WARM_POLL_MS && !IsStopped())
     {
      Sleep(100);
      for(int i=0;i<n;i++) if(!read[i] && GoatWarmCopy(handles[i],GoatWarmBuffer(slots[i],0)) && GoatWarmReady(handles[i],slots[i])>0) {read[i]=true; open--;}
     }
   for(int i=0;i<n;i++) if(!read[i])
     {
      Print("GOAT warm-up: ",names[i]," is not ready after ",IntegerToString(GOAT_WARM_POLL_MS/1000)," s; no root copies it until every bar it reads is calculated (until then its signal is NEUTRAL, or the ATR size is unavailable)");
      int k=ArraySize(g_GoatWarmColdHandle);
      ArrayResize(g_GoatWarmColdHandle,k+1); ArrayResize(g_GoatWarmColdSlot,k+1); ArrayResize(g_GoatWarmColdName,k+1);
      g_GoatWarmColdHandle[k]=handles[i]; g_GoatWarmColdSlot[k]=slots[i]; g_GoatWarmColdName[k]=names[i];
      GoatWarmSlotSet(slots[i],INVALID_HANDLE);
     }
   Print("GOAT warm-up: ",IntegerToString(n-open)," of ",IntegerToString(n)," indicator handles read in OnInit, ",IntegerToString(GetTickCount()-t0)," ms");
   return open;
  }
// OnTimer, once a second: a cold handle that is ready goes back into its slot.
void GoatWarmRecover()
  {
   for(int i=ArraySize(g_GoatWarmColdHandle)-1;i>=0;i--)
     {
      int calc=GoatWarmReady(g_GoatWarmColdHandle[i],g_GoatWarmColdSlot[i]);
      if(calc<=0) continue;
      GoatWarmSlotSet(g_GoatWarmColdSlot[i],g_GoatWarmColdHandle[i]);
      Print("GOAT warm-up: ",g_GoatWarmColdName[i]," is ready now (",IntegerToString(calc)," bars calculated, every one its series holds); the roots read it again");
      GoatWarmColdRemove(i);
     }
  }
// B58:end warm
// B54:begin brk-signal
// B54 (docs/b54/BREAKOUT_ENTRIES_SPEC.md 3.2-3.5): entry A, the N-bar / prior-day breakout. UpdateCurrentSignals computes
// BRK_Sig once per new BRK_TF_ bar from the closed trigger bar s (= Shift_Sig = 1) and holds it for that bar: the forming
// bar and the bid are never read, so there is no intrabar entry and no tick-model dependence. Any unreadable input gives
// OP_NULL (never a stale buy), logged once per cause.
int      BRK_Sig=OP_NULL;
datetime g_GoatBrkDay=0;              // PriorDay: D's open, the level of the last evaluated trigger bar (the latch's key)
datetime g_GoatBrkLatchDay[2]={0,0};  // PriorDay: per signal direction, the D a single opened on (BRK_Once_Per_Level)
bool     g_GoatBrkLatchUnread=false;  // PriorDay: OnInit could not read the history, so the first day read is latched both ways
string   g_GoatBrkCause="";           // the last unreadable-data cause logged
// B57:begin brk-start-seq
// B57 (docs/b55/BREAKOUT_SEQUENCE_SPEC.md 3.2, 3.5; GOAT-EA#311 ruling 6789761527 Q2, Q11): kept beside g_GoatBrkDay for
// BRK_Start_Seq. GoatBrkSignal writes the evaluated trigger bar's open time and close and the level each signal direction
// had to clear (buffer included); a breakout sequence start writes, per signal direction, the trigger bar it started on.
// Only the B57 functions below read them, and each returns at once with BRK_Start_Seq off.
datetime g_GoatBrkSigBar=0;            // the trigger bar BRK_Sig was last evaluated on (its open)
double   g_GoatBrkSigClose=0.0;        // that bar's close
double   g_GoatBrkSigLevel[2]={0.0,0.0}; // per signal direction, the level that bar had to clear, buffer included
datetime g_GoatBrkSeqBar[2]={0,0};     // per signal direction, the trigger bar a breakout sequence last started on (3.5 item 1)
// B57:end brk-start-seq
int GoatBrkNull(const string cause)
  {
   if(cause!=g_GoatBrkCause) {g_GoatBrkCause=cause; Print("GOAT signals: BRK ",cause," symbol=",_Symbol," (signal NEUTRAL, no entry on it until it reads)");}
   return OP_NULL;
  }
// The index of the tf bar holding time t (its open at or before t), found by time; -1 when there is none.
int GoatBrkBarAt(const ENUM_TIMEFRAMES tf,const datetime t)
  {
   int k=iBarShift(_Symbol,tf,t,false);
   if(k<0) return -1;
   int bars=Bars(_Symbol,tf);
   while(k<bars && iTime(_Symbol,tf,k)>t) k++;
   return (k<bars && iTime(_Symbol,tf,k)>0) ? k : -1;
  }
// ATR_MA_handle's value at the newest ATR_TF bar closed at or before t, found by time (never a shift from the current bar).
double GoatBrkATR(const datetime t)
  {
   int k=GoatBrkBarAt(ATR_TF,t-1);
   if(k<0) return 0.0;
   if(iTime(_Symbol,ATR_TF,k)+PeriodSeconds(ATR_TF)>t) k++;   // that bar was still forming at t
   if(k>=Bars(_Symbol,ATR_TF)) return 0.0; // B58 warm: no earlier closed ATR_TF bar in the series, so no copy past its oldest bar (Codex goatai#2943 7480711956 item 2)
   double b[];
   if(CopyBuffer(ATR_MA_handle,0,k,1,b)!=1) return 0.0;
   return (b[0]>0.0 && b[0]!=EMPTY_VALUE) ? b[0] : 0.0;
  }
// D for a trigger bar opening at t: the newest completed Mon-Fri broker D1 bar before the D1 bar holding t (ruling 5: a
// GMT broker's Sunday stub is skipped). Its D1 index; -1 when no D1 bar holds t, -2 when none of the 7 before is Mon-Fri.
int GoatBrkPriorDayAt(const datetime t)
  {
   int k=GoatBrkBarAt(PERIOD_D1,t);
   if(k<0) return -1;
   MqlDateTime dt;
   for(int j=k+1;j<=k+7;j++)
     {
      datetime o=iTime(_Symbol,PERIOD_D1,j);
      if(o<=0) break;
      TimeToStruct(o,dt);
      if(dt.day_of_week>=1 && dt.day_of_week<=5) return j;
     }
   return -2;
  }
int GoatBrkSignal(const int s)
  {
   ENUM_TIMEFRAMES tf=TF2TF(BRK_TF_);
   datetime open_s=iTime(_Symbol,tf,s);
   double close_s=iClose(_Symbol,tf,s);
   if(open_s<=0 || !(close_s>0.0)) return GoatBrkNull("trigger bar unreadable");
   g_GoatBrkSigBar=open_s; g_GoatBrkSigClose=close_s; g_GoatBrkSigLevel[OP_BUY]=g_GoatBrkSigLevel[OP_SELL]=0.0; // B57 (brk-start-seq, spec 3.2): the bar this evaluation reads (no trading decision reads it)
   double atr=GoatBrkATR(open_s+PeriodSeconds(tf));
   if(!(atr>0.0)) return GoatBrkNull("ATR unreadable");
   double buf=BRK_Buffer_ATR*atr;
   if(BRK_Mode==BRK_NBar)
     {
      // The channel is bars s+1..s+N (2..N+1): the trigger bar is never inside its own level.
      if(Bars(_Symbol,tf)<s+BRK_Bars+1) return GoatBrkNull("fewer than BRK_Bars+1 bars");
      double up=0.0,dn=0.0;
      bool first=true;
      for(int i=s+1;i<=s+BRK_Bars;i++)
        {
         double h=iHigh(_Symbol,tf,i),l=iLow(_Symbol,tf,i);
         if(!(h>0.0) || !(l>0.0)) return GoatBrkNull("channel bar unreadable");
         if(first || h>up) up=h;
         if(first || l<dn) dn=l;
         first=false;
        }
      g_GoatBrkSigLevel[OP_BUY]=up+buf; g_GoatBrkSigLevel[OP_SELL]=dn-buf; // B57 (brk-start-seq, spec 3.2): the levels cleared, for the evidence line
      g_GoatBrkCause="";
      if(close_s>up+buf) return OP_BUY;
      if(close_s<dn-buf) return OP_SELL;
      return OP_NULL;
     }
   if(BRK_Mode==BRK_PriorDay)
     {
      // D (GoatBrkPriorDayAt) is found from bar s's open. A fresh cross: bar s closes beyond the level and bar s+1 did not,
      // so a gap past the level still fires on the day's first trigger bar (its predecessor lies in D).
      int d=GoatBrkPriorDayAt(open_s);
      if(d==-1) return GoatBrkNull("D1 bar unreadable");
      if(d<0) return GoatBrkNull("no Mon-Fri D1 bar in the last 7");
      double pdh=iHigh(_Symbol,PERIOD_D1,d),pdl=iLow(_Symbol,PERIOD_D1,d),prev=iClose(_Symbol,tf,s+1);
      if(!(pdh>0.0) || !(pdl>0.0) || !(prev>0.0)) return GoatBrkNull("prior day unreadable");
      // The latch's key is D itself (Claude-Mac 6766613697 P2): days that read one level (a Sunday stub and Monday, or a
      // 7-day symbol's Saturday to Monday) share one latch.
      g_GoatBrkDay=iTime(_Symbol,PERIOD_D1,d);
      if(g_GoatBrkLatchUnread) {g_GoatBrkLatchDay[OP_BUY]=g_GoatBrkLatchDay[OP_SELL]=g_GoatBrkDay; g_GoatBrkLatchUnread=false;}
      g_GoatBrkSigLevel[OP_BUY]=pdh+buf; g_GoatBrkSigLevel[OP_SELL]=pdl-buf; // B57 (brk-start-seq, spec 3.2): the levels cleared, for the evidence line
      g_GoatBrkCause="";
      if(close_s>pdh+buf && prev<=pdh+buf) return OP_BUY;
      if(close_s<pdl-buf && prev>=pdl-buf) return OP_SELL;
      return OP_NULL;
     }
   return OP_NULL;
  }
// PriorDay with BRK_Once_Per_Level (spec 3.5 item 2): once a single opens for signal direction d on day D, no further
// single opens for d until D changes. Keyed by the signal's direction, as g_GoatSingleArmed is, so Reverse_Seq and
// Random_Direction (3.5 items 3-4) latch the signal whatever side the position takes.
bool GoatBrkLatched(const int signal)
  {
   return(BRK_Mode==BRK_PriorDay && BRK_Once_Per_Level && g_GoatBrkDay>0 && g_GoatBrkLatchDay[signal]==g_GoatBrkDay);
  }
void GoatBrkLatch(const int signal)
  {
   if(BRK_Mode==BRK_PriorDay) g_GoatBrkLatchDay[signal]=g_GoatBrkDay;
  }
// OnInit (spec 3.5 item 2, ruling 13): the latch is rebuilt from deal history, never from saved state. A DEAL_ENTRY_IN of
// MAGIC1 on this symbol whose trigger bar (the BRK_TF_ bar before the one holding the deal) reads the same D as the
// current trigger bar latches its signal direction: the position's side, flipped under Reverse_Seq. Random_Direction is
// tester-only, so no restart ever reads its deals. A history that cannot be read latches the first D read both ways.
void GoatBrkLatchRebuild()
  {
   BRK_Sig=OP_NULL; g_GoatBrkDay=0; g_GoatBrkLatchDay[0]=g_GoatBrkLatchDay[1]=0; g_GoatBrkLatchUnread=false; g_GoatBrkCause="";
   if(BRK_Mode!=BRK_PriorDay || !BRK_Once_Per_Level) return;
   ENUM_TIMEFRAMES tf=TF2TF(BRK_TF_);
   int k=GoatBrkPriorDayAt(iTime(_Symbol,tf,1));
   datetime day=(k>=0 ? iTime(_Symbol,PERIOD_D1,k) : 0);
   if(day<=0 || !HistorySelect(day-PeriodSeconds(PERIOD_D1),TimeCurrent()+60))
     {g_GoatBrkLatchUnread=true; Print("GOAT signals: BRK prior-day latch: history unreadable at OnInit; the first day read is latched both ways"); return;}
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong deal=HistoryDealGetTicket(i);
      if(deal==0) continue;
      if(HistoryDealGetInteger(deal,DEAL_MAGIC)!=MAGIC1 || HistoryDealGetString(deal,DEAL_SYMBOL)!=_Symbol) continue;
      if(HistoryDealGetInteger(deal,DEAL_ENTRY)!=DEAL_ENTRY_IN) continue;
      long type=HistoryDealGetInteger(deal,DEAL_TYPE);
      if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
      int held=GoatBrkBarAt(tf,(datetime)HistoryDealGetInteger(deal,DEAL_TIME));
      int dk=(held>=0 ? GoatBrkPriorDayAt(iTime(_Symbol,tf,held+1)) : -1);
      if(dk<0 || iTime(_Symbol,PERIOD_D1,dk)!=day) continue;
      int side=(type==DEAL_TYPE_BUY ? OP_BUY : OP_SELL);
      g_GoatBrkLatchDay[Reverse_Seq ? 1-side : side]=day;
     }
   g_GoatBrkDay=day;
  }
// B54:end brk-signal
// B57:begin brk-start-seq
// B57 (docs/b55/BREAKOUT_SEQUENCE_SPEC.md 3.3-3.5; GOAT-EA#311 ruling 6789761527 Q1-Q3, Q11): with BRK_Start_Seq on, breakout A
// (BRK_Mode) starts an Engine_Grid sequence. SignalEntryTrigger's combined condition already holds the term; the start is the
// grid branch's own Add_Level at the ask or bid, Delay_Trade=Delay_Trade_Live=0 being an init rule, so the break opens the
// sequence's first position; adds, locks, trails and closes are the grid's, untouched. A start additionally needs:
// - item 1 (Q2 option (b)): one start per signal direction per trigger bar, keyed by the bar's open time, so a sequence that
//   closes inside its break bar never restarts on that stale break; a new break bar is needed (whatever the run mode);
// - item 2 (Q3): PriorDay with BRK_Once_Per_Level, at most one start per signal direction per D (GoatBrkLatched/GoatBrkLatch
//   as built for the single, now called from the grid branch too).
// Both are keyed by the SIGNAL's direction, so under Reverse_Seq an up break that started a sell blocks a second faded sell
// and leaves the down break free. A refused or failed first order makes no sequence active, so it records nothing and the
// same bar stays eligible. Each returns at once with the switch off: the switch-off paths are B56's.
bool GoatBrkSeqOn()
  {
   return(BRK_Start_Seq && Engine_Mode!=Engine_Single && BRK_Mode!=BRK_Disabled);
  }
bool GoatBrkSeqSkip(const int signal)
  {
   if(!GoatBrkSeqOn()) return false;
   if(g_GoatBrkSigBar>0 && g_GoatBrkSeqBar[signal]==g_GoatBrkSigBar) return true;   // item 1: this bar already started one
   return GoatBrkLatched(signal);                                                     // item 2: PriorDay, this D already did
  }
// started: the GoatGateActiveMask bits the start attempt turned on (1 Seq_Buy, 2 Seq_Sell; with both delays 0 no virtual
// sequence starts). Q11: the evidence line, one per start, so a run's starts can be checked against its deals.
void GoatBrkSeqStarted(const int signal,const int started)
  {
   if(!GoatBrkSeqOn() || (started&3)==0) return;
   int side=((started&1)!=0 ? OP_BUY : OP_SELL);
   g_GoatBrkSeqBar[signal]=g_GoatBrkSigBar;
   GoatBrkLatch(signal);
   Print("GOAT signals: BRK sequence start signal=",(signal==OP_BUY ? "BUY" : "SELL")," side=",(side==OP_BUY ? "BUY" : "SELL"),
         " mode=",(BRK_Mode==BRK_NBar ? "NBar" : "PriorDay")," bar=",TimeToString(g_GoatBrkSigBar,TIME_DATE|TIME_MINUTES),
         " close=",DoubleToString(g_GoatBrkSigClose,_Digits)," level=",DoubleToString(g_GoatBrkSigLevel[signal],_Digits)," symbol=",_Symbol);
  }
// OnInit (b55-init's last line): a live re-init keeps EA globals, so the key starts empty, beside GoatBrkLatchRebuild.
void GoatBrkSeqReset()
  {
   g_GoatBrkSigBar=0; g_GoatBrkSigClose=0.0; g_GoatBrkSigLevel[OP_BUY]=g_GoatBrkSigLevel[OP_SELL]=0.0; g_GoatBrkSeqBar[OP_BUY]=g_GoatBrkSeqBar[OP_SELL]=0;
  }
// B57:end brk-start-seq
// B54:begin orb-signal
// B54 (docs/b54/BREAKOUT_ENTRIES_SPEC.md 4.2-4.5): entry B, the session opening-range breakout. UpdateCurrentSignals
// computes ORB_Sig once per new ORB_TF_ bar from the closed trigger bar s (= Shift_Sig = 1) and holds it for that bar, as
// entry A does: the forming bar and the bid are never read.
// - The anchor: GoatNYTime or GoatLondonTime (GOAT_NYClock.mqh) of a server time. The trade date T is the anchor's calendar
//   date, Mon-Fri only. Every DST change, and every server model's, falls on a Sunday, so on one T the anchor is a fixed
//   offset from server time and a window in anchor minutes is one span of server time.
// - The range: H and L of the M1 bars whose anchor-local open lies in W = [S, S+R), read once per T from M1 history at the
//   first evaluation after S+R, never built up from ticks. It needs at least ceil(R/2) bars (ruling 14). B8/B9 compare it
//   with atr_r, the ATR at t* (the close of the last ORB_TF_ bar at or before S+R), found by time, so a restart mid-session
//   cannot change the day's verdict.
// - Bar s is eligible when its anchor-local open is at or after S+R and its close is before the end of E (S+R plus
//   ORB_Entry_Minutes, or 17:00 NY when that is 0; no later than 16:55 NY on a Friday), so its entry, on the first tick
//   after the close, lands inside E (Claude-Mac 6777812433). The signal is held through the forming bar after s, so a
//   gated entry can still land in that one bar. It is a fresh cross of H+buf or L-buf. Any unreadable input gives OP_NULL,
//   logged once per cause.
int      ORB_Sig=OP_NULL;
datetime g_GoatOrbDay=0;              // T of the last evaluated Mon-Fri trigger bar (the latch's key)
datetime g_GoatOrbRangeDay=0;         // the T whose range verdict is held below (0 = none read yet)
bool     g_GoatOrbRangeOk=false;      // that T has an ORB: enough M1 bars, and inside B8/B9
double   g_GoatOrbHigh=0.0;           // that T's range high and low
double   g_GoatOrbLow=0.0;
datetime g_GoatOrbLatchDay[2]={0,0};  // per signal direction, the T a single opened on (ruling 11)
bool     g_GoatOrbLatchUnread=false;  // OnInit could not read the history, so the first T read is latched both ways
string   g_GoatOrbCause="";           // the last unreadable-data cause logged
int GoatOrbNull(const string cause)
  {
   if(cause!=g_GoatOrbCause) {g_GoatOrbCause=cause; Print("GOAT signals: ORB ",cause," symbol=",_Symbol," (signal NEUTRAL, no entry on it until it reads)");}
   return OP_NULL;
  }
// The anchor's wall-clock time of a server time (ORB_Clock).
datetime GoatOrbAnchor(const datetime server_time)
  {
   if(ORB_Clock==ORB_Clock_London) return GoatLondonTime(server_time);
   return GoatNYTime(server_time);
  }
// T for a server time: the anchor's calendar date, at 00:00 anchor time.
datetime GoatOrbDate(const datetime server_time)
  {
   datetime a=GoatOrbAnchor(server_time);
   return (datetime)(a-a%86400);
  }
// T's range, read once (spec 4.2): off is the anchor minus server time on T. Returns false while an input cannot be read
// (nothing is held, so the next trigger bar reads again); true once T's verdict is held in g_GoatOrbRangeOk.
bool GoatOrbReadRange(const datetime day,const long off)
  {
   datetime w0=(datetime)(day+ORB_Start_Minute*60-off);
   datetime w1=(datetime)(w0+ORB_Range_Minutes*60);
   datetime w_last=(datetime)(w1-1);                // CopyRates by start and stop time: the bars opening in [w0, w1)
   MqlRates r[];
   int n=CopyRates(_Symbol,PERIOD_M1,w0,w_last,r);
   if(n<0) {GoatOrbNull("M1 range unreadable"); return false;}
   double hi=0.0,lo=0.0;
   int m=0;
   for(int i=0;i<n;i++)
     {
      if(r[i].time<w0 || r[i].time>=w1) continue;   // W is [S, S+R): the bar opening at S+R is outside
      if(!(r[i].high>0.0) || !(r[i].low>0.0)) {GoatOrbNull("M1 range bar unreadable"); return false;}
      if(m==0 || r[i].high>hi) hi=r[i].high;
      if(m==0 || r[i].low<lo) lo=r[i].low;
      m++;
     }
   bool ok=(2*m>=ORB_Range_Minutes);                // at least ceil(R/2) M1 bars (ruling 14: holidays and short days)
   string why=(ok ? "" : "only "+IntegerToString(m)+" of "+IntegerToString(ORB_Range_Minutes)+" M1 bars in the range");
   if(ok && (ORB_Min_Range_ATR>0.0 || ORB_Max_Range_ATR>0.0))
     {
      // t*: the close of the last completed ORB_TF_ bar at or before S+R, found by time; atr_r: the ATR at t*.
      ENUM_TIMEFRAMES tf=TF2TF(ORB_TF_);
      int k=GoatBrkBarAt(tf,w1-1);
      if(k>=0 && iTime(_Symbol,tf,k)+PeriodSeconds(tf)>w1) k++;
      datetime t_star=(k>=0 ? (datetime)(iTime(_Symbol,tf,k)+PeriodSeconds(tf)) : 0);
      double atr_r=(t_star>0 ? GoatBrkATR(t_star) : 0.0);
      if(!(atr_r>0.0)) {GoatOrbNull("range ATR unreadable"); return false;}
      if(ORB_Min_Range_ATR>0.0 && hi-lo<ORB_Min_Range_ATR*atr_r) {ok=false; why="the range is below ORB_Min_Range_ATR x ATR";}
      if(ORB_Max_Range_ATR>0.0 && hi-lo>ORB_Max_Range_ATR*atr_r) {ok=false; why="the range is above ORB_Max_Range_ATR x ATR";}
     }
   g_GoatOrbRangeDay=day; g_GoatOrbRangeOk=ok; g_GoatOrbHigh=hi; g_GoatOrbLow=lo;
   if(!ok) Print("GOAT signals: ORB no trade on ",TimeToString(day,TIME_DATE),": ",why," symbol=",_Symbol);
   return true;
  }
int GoatOrbSignal(const int s)
  {
   if(ORB_Mode!=ORB_Breakout) return OP_NULL;
   ENUM_TIMEFRAMES tf=TF2TF(ORB_TF_);
   datetime open_s=iTime(_Symbol,tf,s);
   double close_s=iClose(_Symbol,tf,s),prev=iClose(_Symbol,tf,s+1);
   if(open_s<=0 || !(close_s>0.0) || !(prev>0.0)) return GoatOrbNull("trigger bar unreadable");
   datetime close_t=(datetime)(open_s+PeriodSeconds(tf));   // bar s's close
   datetime a=GoatOrbAnchor(open_s);
   datetime day=(datetime)(a-a%86400);
   int dow=GoatNYWeekday(day);
   if(dow<1 || dow>5) return OP_NULL;               // a weekend trade date has no session
   g_GoatOrbDay=day;
   if(g_GoatOrbLatchUnread) {g_GoatOrbLatchDay[OP_BUY]=g_GoatOrbLatchDay[OP_SELL]=g_GoatOrbDay; g_GoatOrbLatchUnread=false;}
   long off=(long)(a-open_s),off_ny=(long)(GoatNYTime(open_s)-open_s);
   int sr=ORB_Start_Minute+ORB_Range_Minutes;
   if(a<day+sr*60) return OP_NULL;                  // the range is still forming
   datetime e_end=(datetime)(ORB_Entry_Minutes>0 ? day+(sr+ORB_Entry_Minutes)*60-off : day+17*3600-off_ny);
   if(dow==5 && e_end>day+(16*60+55)*60-off_ny) e_end=(datetime)(day+(16*60+55)*60-off_ny);   // the Friday cutoff (clock:151)
   if(close_t>=e_end) return OP_NULL;               // bar s must close before E's end (Claude-Mac 6777812433: its entry lands after the close)
   if(g_GoatOrbRangeDay!=day && !GoatOrbReadRange(day,off)) return OP_NULL;
   if(!g_GoatOrbRangeOk) return OP_NULL;
   double atr=GoatBrkATR(close_t);                  // the buffer's ATR, found by time as in 3.2
   if(!(atr>0.0)) return GoatOrbNull("ATR unreadable");
   double buf=ORB_Buffer_ATR*atr;
   g_GoatOrbCause="";
   if(close_s>g_GoatOrbHigh+buf && prev<=g_GoatOrbHigh+buf) return OP_BUY;
   if(close_s<g_GoatOrbLow-buf && prev>=g_GoatOrbLow-buf) return OP_SELL;
   return OP_NULL;
  }
// One single per signal direction per trade date T (spec 4.5, ruling 11): keyed by T and the signal's direction, as entry
// A's latch is, so Reverse_Seq and Random_Direction (3.5 items 3-4) latch the signal whatever side the position takes.
bool GoatOrbLatched(const int signal)
  {
   return(ORB_Mode==ORB_Breakout && g_GoatOrbDay>0 && g_GoatOrbLatchDay[signal]==g_GoatOrbDay);
  }
void GoatOrbLatch(const int signal)
  {
   if(ORB_Mode==ORB_Breakout) g_GoatOrbLatchDay[signal]=g_GoatOrbDay;
  }
// OnInit (spec 4.4-4.5, ruling 13): the evidence line, and the T latch rebuilt from deal history, never from saved state. A
// DEAL_ENTRY_IN of MAGIC1 on this symbol whose trigger bar (the ORB_TF_ bar before the one holding the deal) has the
// current trigger bar's T latches its signal direction: the position's side, flipped under Reverse_Seq. A history that
// cannot be read latches the first T read both ways. The range is not held: the first evaluation reads it again.
void GoatOrbLatchRebuild()
  {
   ORB_Sig=OP_NULL; g_GoatOrbDay=0; g_GoatOrbRangeDay=0; g_GoatOrbRangeOk=false; g_GoatOrbHigh=0.0; g_GoatOrbLow=0.0;
   g_GoatOrbLatchDay[0]=g_GoatOrbLatchDay[1]=0; g_GoatOrbLatchUnread=false; g_GoatOrbCause="";
   if(ORB_Mode!=ORB_Breakout) return;
   Print("GOAT signals: ORB clock: the tester trusts Server_Clock_Model=",(int)Server_Clock_Model,", Server_UTC_Offset=",Server_UTC_Offset,
         ", ORB_Clock=",(int)ORB_Clock," (range ",ORB_Start_Minute,"+",ORB_Range_Minutes," min, entry ",ORB_Entry_Minutes," min)");
   ENUM_TIMEFRAMES tf=TF2TF(ORB_TF_);
   datetime open_1=iTime(_Symbol,tf,1);
   datetime day=(open_1>0 ? GoatOrbDate(open_1) : 0);
   long off=(open_1>0 ? (long)(GoatOrbAnchor(open_1)-open_1) : 0);
   if(day<=0 || !HistorySelect((datetime)(day-off-PeriodSeconds(PERIOD_D1)),TimeCurrent()+60))
     {g_GoatOrbLatchUnread=true; Print("GOAT signals: ORB latch: history unreadable at OnInit; the first trade date read is latched both ways"); return;}
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong deal=HistoryDealGetTicket(i);
      if(deal==0) continue;
      if(HistoryDealGetInteger(deal,DEAL_MAGIC)!=MAGIC1 || HistoryDealGetString(deal,DEAL_SYMBOL)!=_Symbol) continue;
      if(HistoryDealGetInteger(deal,DEAL_ENTRY)!=DEAL_ENTRY_IN) continue;
      long type=HistoryDealGetInteger(deal,DEAL_TYPE);
      if(type!=DEAL_TYPE_BUY && type!=DEAL_TYPE_SELL) continue;
      int held=GoatBrkBarAt(tf,(datetime)HistoryDealGetInteger(deal,DEAL_TIME));
      if(held<0 || GoatOrbDate(iTime(_Symbol,tf,held+1))!=day) continue;
      int side=(type==DEAL_TYPE_BUY ? OP_BUY : OP_SELL);
      g_GoatOrbLatchDay[Reverse_Seq ? 1-side : side]=day;
     }
   g_GoatOrbDay=day;
  }
// B54:end orb-signal
void UpdateRSI(int shift)
  {
   if((RSI_Mode!=RSI_Disabled) && GoatSignalReady(0,"RSI",GoatSignalBufferReady(RSI_handle,0,shift+0,2,(RSI_Mode==RSI_OverBS) ? 1 : 2,RSI_Buf),RSI_Sig)) // B49b (F7 SIG-02)
   {
    // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check (RSI_Buf)

    if(RSI_Mode==RSI_OverBS)
    {
          if(RSI_Buf[0]<=(100-RSI_Level))                                                       RSI_Sig=OP_BUY;
     else if(RSI_Buf[0]>=RSI_Level)                                                             RSI_Sig=OP_SELL;
     else                                                                                       RSI_Sig=OP_NULL;
    }
  //if(RSI_Mode==RSI_Trend)
  //{
  //      if(RSI_Buf[0]>RSI_Level)                                                              RSI_Sig=OP_BUY;
  // else if(RSI_Buf[0]<(100-RSI_Level))                                                        RSI_Sig=OP_SELL;
  // else                                                                                       RSI_Sig=OP_NULL;
  //}
    else if(RSI_Mode==RSI_OverBSCross)
    {
          if(RSI_Buf[1]<=(100-RSI_Level) && RSI_Buf[0]>(100-RSI_Level) && RSI_Buf[0]<50.0)      RSI_Sig=OP_BUY;
     else if(RSI_Buf[1]>=RSI_Level       && RSI_Buf[0]<RSI_Level       && RSI_Buf[0]>50.0)      RSI_Sig=OP_SELL;
     else                                                                                       RSI_Sig=OP_NULL;
    }
    else if(RSI_Mode==RSI_OBSCEngulf)
    {
     double CurrClose=iClose(Symbol(),RSI_TF,shift);
     double PrevOpen =iOpen(Symbol(),RSI_TF,shift+1);

          if(RSI_Buf[1]<=(100-RSI_Level) && RSI_Buf[0]>(100-RSI_Level) && CurrClose>PrevOpen)   RSI_Sig=OP_BUY;
     else if(RSI_Buf[1]>=RSI_Level       && RSI_Buf[0]<RSI_Level       && CurrClose<PrevOpen)   RSI_Sig=OP_SELL;
     else                                                                                       RSI_Sig=OP_NULL;
    }
    SetEdit(PanelDialog.m_edit_Ind1_1,"RSI Trend",clr_Text,Font_Size,(RSI_Sig==OP_BUY)?clr_Buy:(RSI_Sig==OP_SELL)?clr_Sell:clr_Null,(RSI_Sig==OP_BUY)?clr_Buy:(RSI_Sig==OP_SELL)?clr_Sell:clr_Null);
    SetEdit(PanelDialog.m_edit_Ind1_2,(RSI_Sig==OP_BUY)?"BUY":(RSI_Sig==OP_SELL)?"SELL":"NEUTRAL"+" ("+DoubleToString(RSI_Buf[0],1)+")"
                         ,clr_Text,Font_Size,(RSI_Sig==OP_BUY)?clr_Buy:(RSI_Sig==OP_SELL)?clr_Sell:clr_Null,(RSI_Sig==OP_BUY)?clr_Buy:(RSI_Sig==OP_SELL)?clr_Sell:clr_Null);
   }
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void UpdateCurrentSignals(int shift)
  {
   if(Engine_Mode!=Engine_Single) // B50 (A3): a single keeps its signals current in optimization (FastSpeed_Flag), or its opposite exit and its re-arm would run only in visual runs
   if(FastSpeed_Flag && (!Buy_EN||Seq_Buy.Traded) && (!Sell_EN||Seq_Sell.Traded) ) return;
 //if(FastSpeed_Flag && (!Buy_EN||Seq_Buy.Active) && (!Sell_EN||Seq_Sell.Active) ) return;
//-------------------------------------------------------------------------
   double CurrBar=iClose(Symbol(),PERIOD_CURRENT,shift);
   double PrevBar=iClose(Symbol(),PERIOD_CURRENT,shift+1);
//-------------------------------------------------------------------------
   if(EMA_Mode != Trade_Disabled)
   {
    static INTERVAL EMA_Sample;
    if(EMA_Sample.CheckTF(EMA_TF) && GoatSignalReady(1,"EMA",GoatEmaBuffersReady(shift),EMA_Sig)) { // B49b (F7 SIG-02)

    int EMA_trend=OP_NULL;
    bool voidBuy=false,voidSell=false;
    // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check (every EMAs[i].Buf)
    for(int i=0;i<EMA_Count;i++)
    {
     for(int j=0;j<EMA_Count;j++)
     {
      if(i>j && EMAs[i].Buf[0]>EMAs[j].Buf[0]) voidBuy=true;
      if(i<j && EMAs[i].Buf[0]>EMAs[j].Buf[0]) voidSell=true;
     }
    }
  //CopyBuffer(EMA1_handle,0,shift-0,1,EMA1_Buf); EMA1_Buf[0] = NormalizeDouble(EMA1_Buf[0],_Digits);
  //if     (EMA1_Buf[0]>EMA2_Buf[0]&&EMA2_Buf[0]>EMA3_Buf[0])
    if     (!voidBuy)                                          {EMA_trend=OP_BUY;  SetEdit(PanelDialog.m_edit_Ind2_1,"MA Trend",clr_Text,Font_Size,clr_Buy,clr_Buy);
                                                                                   SetEdit(PanelDialog.m_edit_Ind2_2,"BUY"     ,clr_Text,Font_Size,clr_Buy,clr_Buy);}
    else if(!voidSell)                                         {EMA_trend=OP_SELL; SetEdit(PanelDialog.m_edit_Ind2_1,"MA Trend",clr_Text,Font_Size,clr_Sell,clr_Sell);
                                                                                   SetEdit(PanelDialog.m_edit_Ind2_2,"SELL"    ,clr_Text,Font_Size,clr_Sell,clr_Sell);}
    else                                                       {EMA_trend=OP_NULL; SetEdit(PanelDialog.m_edit_Ind2_1,"MA Trend",clr_Text,Font_Size,clr_Null,clr_Null);
                                                                                   SetEdit(PanelDialog.m_edit_Ind2_2,"NEUTRAL" ,clr_Text,Font_Size,clr_Null,clr_Null);}
    //if     (EMA_trend==OP_BUY  && EMA_prev_trend!=OP_BUY  && EMA_prev_trend!=OP_NIL) EMA_Sig = OP_BUY;
    //else if(EMA_trend==OP_SELL && EMA_prev_trend!=OP_SELL && EMA_prev_trend!=OP_NIL) EMA_Sig = OP_SELL;
    //else                                                                             EMA_Sig = OP_NULL;
    EMA_Sig = OP_NULL;

    if(EMA_trend==OP_BUY)
    {
     if(EMA_Mode==Trade_Trend   || EMA_Mode==Trade_Trend_Range)   EMA_Sig=EMA_trend;
     if(EMA_Mode==Trade_Counter || EMA_Mode==Trade_Counter_Range) EMA_Sig=OP_SELL;
    }
    else if(EMA_trend==OP_SELL)
    {
     if(EMA_Mode==Trade_Trend   || EMA_Mode==Trade_Trend_Range)   EMA_Sig=EMA_trend;
     if(EMA_Mode==Trade_Counter || EMA_Mode==Trade_Counter_Range) EMA_Sig=OP_BUY;
    }
    else if(EMA_Mode==Trade_Range || EMA_Mode==Trade_Trend_Range || EMA_Mode==Trade_Counter_Range) EMA_Sig = OP_BUYSELL;}
   }
//-------------------------------------------------------------------------
   if(ADX_Mode != Trade_Disabled)
   {
    static INTERVAL ADX_Sample;
    if(ADX_Sample.CheckTF(ADX_TF) && GoatSignalReady(2,"ADX",GoatSignalBufferReady(ADX_handle,MAIN_LINE,shift+0,1,1,ADX_Main_Buf) // B49b (F7 SIG-02)
       && GoatSignalBufferReady(ADX_handle,PLUSDI_LINE,shift+0,1,1,ADX_PLS_Buf) && GoatSignalBufferReady(ADX_handle,MINUSDI_LINE,shift+0,1,1,ADX_MNS_Buf),ADX_Sig)) { // B49b (F7 SIG-02)

    ADX_Main_Buf[0] = NormalizeDouble(ADX_Main_Buf[0],_Digits); // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check
    ADX_PLS_Buf[0]  = NormalizeDouble(ADX_PLS_Buf[0],_Digits); // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check
    ADX_MNS_Buf[0]  = NormalizeDouble(ADX_MNS_Buf[0],_Digits); // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check
    int ADX_trend=OP_NULL;
    if     (ADX_Main_Buf[0]>=ADX_Level&&ADX_PLS_Buf[0]>ADX_MNS_Buf[0])     {ADX_trend=OP_BUY;   SetEdit(PanelDialog.m_edit_Ind3_1,"ADX Trend",clr_Text,Font_Size,clr_Buy,clr_Buy);
                                                                                                SetEdit(PanelDialog.m_edit_Ind3_2,"BUY"      ,clr_Text,Font_Size,clr_Buy,clr_Buy);}
    else if(ADX_Main_Buf[0]>=ADX_Level&&ADX_PLS_Buf[0]<ADX_MNS_Buf[0])     {ADX_trend=OP_SELL;  SetEdit(PanelDialog.m_edit_Ind3_1,"ADX Trend",clr_Text,Font_Size,clr_Sell,clr_Sell);
                                                                                                SetEdit(PanelDialog.m_edit_Ind3_2,"SELL"     ,clr_Text,Font_Size,clr_Sell,clr_Sell);}
    else                                                                   {ADX_trend=OP_NULL;  SetEdit(PanelDialog.m_edit_Ind3_1,"ADX Trend",clr_Text,Font_Size,clr_Null,clr_Null);
                                                                                                SetEdit(PanelDialog.m_edit_Ind3_2,"NEUTRAL"  ,clr_Text,Font_Size,clr_Null,clr_Null);}
    ADX_Sig = OP_NULL;

    if(ADX_trend==OP_BUY)
    {
     if(ADX_Mode==Trade_Trend   || ADX_Mode==Trade_Trend_Range)   ADX_Sig=ADX_trend;
     if(ADX_Mode==Trade_Counter || ADX_Mode==Trade_Counter_Range) ADX_Sig=OP_SELL;
    }
    else if(ADX_trend==OP_SELL)
    {
     if(ADX_Mode==Trade_Trend   || ADX_Mode==Trade_Trend_Range)   ADX_Sig=ADX_trend;
     if(ADX_Mode==Trade_Counter || ADX_Mode==Trade_Counter_Range) ADX_Sig=OP_BUY;
    }
    else if(ADX_Mode==Trade_Range || ADX_Mode==Trade_Trend_Range || ADX_Mode==Trade_Counter_Range) ADX_Sig = OP_BUYSELL;}
   }
//-------------------------------------------------------------------------
   if(BB_Mode != BB_Disabled)
   {
    static INTERVAL BB_Sample;
    if(BB_Sample.CheckTF(BB_TF) && GoatSignalReady(3,"BB",GoatSignalBufferReady(BB_handle,BASE_LINE,shift,2,1,BB_Mi_Buf) // B49b (F7 SIG-02)
       && GoatSignalBufferReady(BB_handle,UPPER_BAND,shift,2,1,BB_Hi_Buf) && GoatSignalBufferReady(BB_handle,LOWER_BAND,shift,2,1,BB_Lo_Buf),BB_Sig)) { // B49b (F7 SIG-02)

    BB_Mi_Buf[0] = NormalizeDouble(BB_Mi_Buf[0],_Digits); // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check
    BB_Hi_Buf[0] = NormalizeDouble(BB_Hi_Buf[0],_Digits); // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check
    BB_Lo_Buf[0] = NormalizeDouble(BB_Lo_Buf[0],_Digits); // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check
    //     if(CurrBar>BB_Hi_Buf[0])      {ObjectSetText("10","Price above Bollinger Channel" ,Font_Size,"NULL",clr_Text);}
    //else if(CurrBar<BB_Lo_Buf[0])      {ObjectSetText("10","Price below Bollinger Channel" ,Font_Size,"NULL",clr_Text);}
    //else                               {ObjectSetText("10","Price within Bollinger Channel",Font_Size,"NULL",clr_Text);}
    BB_Sig = OP_NULL;

    if(BB_Mode==BB_Channel && CurrBar>BB_Lo_Buf[0] && CurrBar<BB_Hi_Buf[0])
    {
     BB_Sig=OP_BUYSELL;
     SetEdit(PanelDialog.m_edit_Ind4_1,"BB Trend",clr_Text,Font_Size,clr_Null,clr_Null);
     SetEdit(PanelDialog.m_edit_Ind4_2,"Within Channel",clr_Text,Font_Size,clr_Null,clr_Null);
    }
    else if(BB_Mode==BB_OverBS)
    {
     if(CurrBar<BB_Lo_Buf[0]) BB_Sig=OP_BUY;
     if(CurrBar>BB_Hi_Buf[0]) BB_Sig=OP_SELL;
    }
    else if(BB_Mode==BB_Trend)
    {
     if(CurrBar<BB_Lo_Buf[0]) BB_Sig=OP_SELL;
     if(CurrBar>BB_Hi_Buf[0]) BB_Sig=OP_BUY;
    }
    if     (BB_Sig==OP_BUY)  {SetEdit(PanelDialog.m_edit_Ind4_1,"BB Trend",clr_Text,Font_Size,clr_Buy,clr_Buy);   SetEdit(PanelDialog.m_edit_Ind4_2,"BUY",clr_Text,Font_Size,clr_Buy,clr_Buy);}
    else if(BB_Sig==OP_SELL) {SetEdit(PanelDialog.m_edit_Ind4_1,"BB Trend",clr_Text,Font_Size,clr_Sell,clr_Sell); SetEdit(PanelDialog.m_edit_Ind4_2,"SELL",clr_Text,Font_Size,clr_Sell,clr_Sell);}
    else if(BB_Sig==OP_NULL) {SetEdit(PanelDialog.m_edit_Ind4_1,"BB Trend",clr_Text,Font_Size,clr_Null,clr_Null); SetEdit(PanelDialog.m_edit_Ind4_2,"NEUTRAL",clr_Text,Font_Size,clr_Null,clr_Null);}}
   }
//-------------------------------------------------------------------------
   if(MACD_Mode != Trade_Disabled)
   {
    static INTERVAL MACD_Sample;
    if(MACD_Sample.CheckTF(MACD_TF) && GoatSignalReady(4,"MACD",GoatSignalBufferReady(MACD_handle,1,shift+0,1,1,MACD_Clr_Buf),MACD_Sig)) { // B49b (F7 SIG-02)
  //CopyBuffer(MACD_handle,MAIN_LINE   ,shift+0,1,MACD_Main_Buf); MACD_Main_Buf[0] = NormalizeDouble(MACD_Main_Buf[0],_Digits);
  //CopyBuffer(MACD_handle,SIGNAL_LINE ,shift+0,1,MACD_Sig_Buf);  MACD_Sig_Buf[0]  = NormalizeDouble(MACD_Sig_Buf[0],_Digits);
  //CopyBuffer(MACD_handle,3           ,shift+0,1,MACD_Main_Buf);//MACD_Main_Buf[0] = NormalizeDouble(MACD_Main_Buf[0],_Digits);
  //CopyBuffer(MACD_handle,3           ,shift+0,1,MACD_Sig_Buf); //MACD_Sig_Buf[0]  = NormalizeDouble(MACD_Sig_Buf[0],_Digits);
    // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check (MACD_Clr_Buf)

    int MACD_trend=OP_NULL;

    if(MACD_Clr_Buf[0]==3)  MACD_trend=OP_BUY;
    if(MACD_Clr_Buf[0]==4)  MACD_trend=OP_SELL;

    if     (MACD_trend==OP_BUY)    {SetEdit(PanelDialog.m_edit_Ind5_1,"MACD Trend",clr_Text,Font_Size,clr_Buy,clr_Buy);
                                    SetEdit(PanelDialog.m_edit_Ind5_2,"BUY"       ,clr_Text,Font_Size,clr_Buy,clr_Buy);}
    else if(MACD_trend==OP_SELL)   {SetEdit(PanelDialog.m_edit_Ind5_1,"MACD Trend",clr_Text,Font_Size,clr_Sell,clr_Sell);
                                    SetEdit(PanelDialog.m_edit_Ind5_2,"SELL"      ,clr_Text,Font_Size,clr_Sell,clr_Sell);}
    else if(MACD_trend==OP_NULL)   {SetEdit(PanelDialog.m_edit_Ind5_1,"MACD Trend",clr_Text,Font_Size,clr_Null,clr_Null);
                                    SetEdit(PanelDialog.m_edit_Ind5_2,"NEUTRAL"   ,clr_Text,Font_Size,clr_Null,clr_Null);}
    MACD_Sig = OP_NULL;

    if(MACD_trend==OP_BUY)
    {
     if(MACD_Mode==Trade_Trend   || MACD_Mode==Trade_Trend_Range)   MACD_Sig=MACD_trend;
     if(MACD_Mode==Trade_Counter || MACD_Mode==Trade_Counter_Range) MACD_Sig=OP_SELL;
    }
    else if(MACD_trend==OP_SELL)
    {
     if(MACD_Mode==Trade_Trend   || MACD_Mode==Trade_Trend_Range)   MACD_Sig=MACD_trend;
     if(MACD_Mode==Trade_Counter || MACD_Mode==Trade_Counter_Range) MACD_Sig=OP_BUY;
    }
    else if(MACD_Mode==Trade_Range || MACD_Mode==Trade_Trend_Range || MACD_Mode==Trade_Counter_Range) MACD_Sig = OP_BUYSELL;}
   }
//-------------------------------------------------------------------------
   if(RSI2_Mode != RSI_Disabled)
   {
    static INTERVAL RSI2_Sample;
    if(RSI2_Sample.CheckTF(RSI2_TF) && GoatSignalReady(5,"RSI2",GoatSignalBufferReady(RSI2_handle,0,shift+0,2,(RSI2_Mode==RSI_OverBS) ? 1 : 2,RSI2_Buf),RSI2_Sig)) { // B49b (F7 SIG-02)

    // B49b (F7, Codex GOAT-EA#270 P2): copied once, by the readiness check (RSI2_Buf)

    if(RSI2_Mode==RSI_OverBS)
    {
          if(RSI2_Buf[0]<=(100-RSI2_Level))                                                     RSI2_Sig=OP_BUY;
     else if(RSI2_Buf[0]>=RSI2_Level)                                                           RSI2_Sig=OP_SELL;
     else                                                                                       RSI2_Sig=OP_NULL;
    }
  //if(RSI2_Mode==RSI_Trend)
  //{
  //      if(RSI2_Buf[0]>RSI2_Level)                                                            RSI2_Sig=OP_BUY;
  // else if(RSI2_Buf[0]<(100-RSI2_Level))                                                      RSI2_Sig=OP_SELL;
  // else                                                                                       RSI2_Sig=OP_NULL;
  //}
    else if(RSI2_Mode==RSI_OverBSCross)
    {
          if(RSI2_Buf[1]<=(100-RSI2_Level) && RSI2_Buf[0]>(100-RSI2_Level) && RSI2_Buf[0]<50.0) RSI2_Sig=OP_BUY;
     else if(RSI2_Buf[1]>=RSI2_Level       && RSI2_Buf[0]<RSI2_Level       && RSI2_Buf[0]>50.0) RSI2_Sig=OP_SELL;
     else                                                                                       RSI2_Sig=OP_NULL;
    }
    else if(RSI2_Mode==RSI_OBSCEngulf)
    {
     double CurrClose=iClose(Symbol(),RSI2_TF,shift);
     double PrevOpen =iOpen(Symbol(),RSI2_TF,shift+1);

          if(RSI2_Buf[1]<=(100-RSI2_Level) && RSI2_Buf[0]>(100-RSI2_Level) && CurrClose>PrevOpen)  RSI2_Sig=OP_BUY;
     else if(RSI2_Buf[1]>=RSI2_Level       && RSI2_Buf[0]<RSI2_Level       && CurrClose<PrevOpen)  RSI2_Sig=OP_SELL;
     else                                                                                          RSI2_Sig=OP_NULL;
    }
    SetEdit(PanelDialog.m_edit_Ind6_1,"RSI2 Trend",clr_Text,Font_Size,(RSI2_Sig==OP_BUY)?clr_Buy:(RSI2_Sig==OP_SELL)?clr_Sell:clr_Null,(RSI2_Sig==OP_BUY)?clr_Buy:(RSI2_Sig==OP_SELL)?clr_Sell:clr_Null);
    SetEdit(PanelDialog.m_edit_Ind6_2,(RSI2_Sig==OP_BUY)?"BUY":(RSI2_Sig==OP_SELL)?"SELL":"NEUTRAL"+" ("+DoubleToString(RSI2_Buf[0],1)+")"
                         ,clr_Text,Font_Size,(RSI2_Sig==OP_BUY)?clr_Buy:(RSI2_Sig==OP_SELL)?clr_Sell:clr_Null,(RSI2_Sig==OP_BUY)?clr_Buy:(RSI2_Sig==OP_SELL)?clr_Sell:clr_Null);}
   }
// B54:begin brk-sample
   // B54 (spec 3.3): entry A's term, computed once per new BRK_TF_ bar and held for that bar, as the six terms are. It feeds
   // only SignalEntryTrigger and GoatSignalAll, never the MustCheck lines below (they serve the grid's virtual promotion).
   if(BRK_Mode != BRK_Disabled)
   {
    static INTERVAL BRK_Sample;
    if(BRK_Sample.CheckTF(TF2TF(BRK_TF_))) BRK_Sig=GoatBrkSignal(shift);
   }
// B54:end brk-sample
// B54:begin orb-sample
   // B54 (spec 4.3): entry B's term, computed once per new ORB_TF_ bar and held for that bar, as entry A's is.
   if(ORB_Mode != ORB_Disabled)
   {
    static INTERVAL ORB_Sample;
    if(ORB_Sample.CheckTF(TF2TF(ORB_TF_))) ORB_Sig=GoatOrbSignal(shift);
   }
// B54:end orb-sample
//-------------------------------------------------------------------------
   if(   ( EMA_Mode==Trade_Disabled|| !EMA_MustCheck || EMA_Sig==OP_BUY || EMA_Sig==OP_BUYSELL)
      && ( ADX_Mode==Trade_Disabled|| !ADX_MustCheck || ADX_Sig==OP_BUY || ADX_Sig==OP_BUYSELL)
      && (  BB_Mode==BB_Disabled   || !BB_MustCheck  ||  BB_Sig==OP_BUY ||  BB_Sig==OP_BUYSELL)
      && (MACD_Mode==Trade_Disabled|| !MACD_MustCheck||MACD_Sig==OP_BUY ||MACD_Sig==OP_BUYSELL)
      && (RSI2_Mode==RSI_Disabled  || !RSI2_MustCheck||RSI2_Sig==OP_BUY ||RSI2_Sig==OP_BUYSELL) ) MustCheck_Buy=true; else MustCheck_Buy=false;

   if(   ( EMA_Mode==Trade_Disabled|| !EMA_MustCheck || EMA_Sig==OP_SELL|| EMA_Sig==OP_BUYSELL)
      && ( ADX_Mode==Trade_Disabled|| !ADX_MustCheck || ADX_Sig==OP_SELL|| ADX_Sig==OP_BUYSELL)
      && (  BB_Mode==BB_Disabled   || !BB_MustCheck  ||  BB_Sig==OP_SELL||  BB_Sig==OP_BUYSELL)
      && (MACD_Mode==Trade_Disabled|| !MACD_MustCheck||MACD_Sig==OP_SELL||MACD_Sig==OP_BUYSELL)
      && (RSI2_Mode==RSI_Disabled  || !RSI2_MustCheck||RSI2_Sig==OP_SELL||RSI2_Sig==OP_BUYSELL) ) MustCheck_Sell=true; else MustCheck_Sell=false;
//-------------------------------------------------------------------------
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49b:begin first-order-gate-reason
// F5 (Gate_Recheck): the start gates of OnTick's signal block and SignalEntryTrigger, for the position's direction
// (pos_dir: the sequence that sends the order, so a Reverse_Seq start reads its own side's bias, EX-11). "" = all hold.
string GoatFirstOrderGateReason(const int pos_dir,const bool opposite_traded)
  {
   if(!Active)                                    return "session";
   if(!Allow_New_Sequence)                        return "allow_new_sequence";
   if(!Sequence_New_Friday)                       return "friday";
   if(!Sequence_New_Dec)                          return "december";
   if(DashboardPortfolioPaused)                   return "dashboard_paused";
   if(!DashboardTradeAllowed(pos_dir))            return "dashboard_direction";
   if(!Sequence_New_News)                         return "news";
   if(pos_dir==OP_BUY  && !Sequence_New_Bias_B)   return "bias";
   if(pos_dir==OP_SELL && !Sequence_New_Bias_S)   return "bias";
   if(pos_dir==OP_BUY  && !(Mode_Trade==Long_and_Short || Mode_Trade==Long))  return "mode_trade";
   if(pos_dir==OP_SELL && !(Mode_Trade==Long_and_Short || Mode_Trade==Short)) return "mode_trade";
   if(!Allow_Opposite_Seq && opposite_traded)     return "opposite_sequence";
   if(!DashboardEntryAllowed(pos_dir))            return "dashboard_entry";
   if(g_GoatEntryBlocked)                         return "clock_blocked"; // B52 (review P2): B50's rollover block and a live CLOCK MISMATCH, as the signal block and the virtual promotion read it
   return "";
  }
// Under Gate_AtFirstOrder a Reverse_Seq signal starts the opposite position, so SignalEntryTrigger's bias pre-gate and its
// skip counters read the POSITION's side too, as the recheck does (Claude-Mac and Codex GOAT-EA#271 P1: reading the
// signal's side there made the two mutually exclusive under a directional bias, so reversed starts never traded).
// Legacy, or no Reverse_Seq: the signal's side, as B49a.
int GoatStartBiasSide(const int signal_side)
  {
   if(Gate_Recheck==Gate_AtFirstOrder && Reverse_Seq) return (signal_side==OP_BUY) ? OP_SELL : OP_BUY;
   return signal_side;
  }
bool GoatStartBiasOpen(const int side)
  {
   return (side==OP_BUY) ? Sequence_New_Bias_B : Sequence_New_Bias_S;
  }
// B49b:end first-order-gate-reason
void SignalEntryTrigger()//int Buys,int Sells)
  {
   static bool LastBuySignal=false,LastSellSignal=false;
   if(//!Seq_Buy_Virtual.Active && !Seq_Buy.Active && (Mode_Trade==Long_and_Short || Mode_Trade==Long)
         ( RSI_Mode==RSI_Disabled  || RSI_Sig==OP_BUY)
      && ( EMA_Mode==Trade_Disabled|| EMA_Sig==OP_BUY|| EMA_Sig==OP_BUYSELL)
      && ( ADX_Mode==Trade_Disabled|| ADX_Sig==OP_BUY|| ADX_Sig==OP_BUYSELL)
      && (  BB_Mode==BB_Disabled   ||  BB_Sig==OP_BUY||  BB_Sig==OP_BUYSELL)
      && (MACD_Mode==Trade_Disabled||MACD_Sig==OP_BUY||MACD_Sig==OP_BUYSELL)
      && (RSI2_Mode==RSI_Disabled  ||RSI2_Sig==OP_BUY||RSI2_Sig==OP_BUYSELL) // B54: the term below closes the condition
      && ( BRK_Mode==BRK_Disabled  || BRK_Sig==OP_BUY) // B54 (spec 3.6): entry A's term, ANDed with the six
      && ( ORB_Mode==ORB_Disabled  || ORB_Sig==OP_BUY)) // B54 (spec 4.3): entry B's term, likewise
   {
    if(Engine_Mode==Engine_Single && Random_Direction && g_GoatRandomEpisodeBar[OP_BUY]==0) GoatSingleRandomRecord(OP_BUY); // B51 (beta-1a): the episode starts: its signal bar and ordinal (the draw's)
    if(Sequence_New_News&&GoatStartBiasOpen(GoatStartBiasSide(OP_BUY))) // B49b (F5): the position's bias side under Gate_AtFirstOrder + Reverse_Seq; Legacy reads Sequence_New_Bias_B
    {
     int gate_active_b=GoatGateActiveMask();
     bool b54_armed_b=(Engine_Mode==Engine_Single && g_GoatSingleArmed[OP_BUY]); // B54 (spec 3.5): a single opened below for this buy signal latches its D
     if(BRK_Start_Seq && GoatBrkSeqSkip(OP_BUY)) {} else // B57 (brk-start-seq, spec 3.5): a breakout sequence, one start per buy signal per trigger bar and, PriorDay, per D
     if(Engine_Mode==Engine_Single && GoatBrkLatched(OP_BUY)) {} else // B54 (spec 3.5): PriorDay, one single per buy signal per level D (before the draw)
     if(Engine_Mode==Engine_Single && GoatOrbLatched(OP_BUY)) {} else // B54 (spec 4.5, ruling 11): ORB, one single per buy signal per trade date T (before the draw)
     if(Engine_Mode==Engine_Single && Random_Direction) GoatSingleRandomEntry(OP_BUY); else // B51 (beta-1a): the benchmark's coin-flip side for this buy-signal episode (same timing and gates)
     if(Reverse_Seq)
     {
      //virtual or real sequences not open, correct direction, no open trades in the same direction from other charts
       if(DashboardEntryAllowed(OP_SELL) && !Seq_Sell_Virtual.Active && !Seq_Sell.Active && (Mode_Trade==Long_and_Short || Mode_Trade==Short))
      {
       if(Engine_Mode==Engine_Single && Single_Flat_Only && !GoatSingleBothFree()) {} else // B51 (beta-1a): Single_Flat_Only: a single opens only while both sides are free
       if(Engine_Mode==Engine_Single) {if(g_GoatSingleArmed[OP_BUY] && (Allow_Opposite_Seq || !Seq_Buy.Traded) && GoatSingleOpen(Seq_Sell,bid)) g_GoatSingleArmed[OP_BUY]=false;} else // B50 (A1): a single opens at once (no virtual leg), one per buy-signal episode
       if(MathAbs(Delay_Trade)>0)                      Seq_Sell_Virtual.Add_Level(bid);
       else if(Allow_Opposite_Seq || !Seq_Buy.Traded)  Seq_Sell.Add_Level(bid);
      }
     }
      else if(DashboardEntryAllowed(OP_BUY) && !Seq_Buy_Virtual.Active && !Seq_Buy.Active && (Mode_Trade==Long_and_Short || Mode_Trade==Long))
     {
      if(Engine_Mode==Engine_Single && Single_Flat_Only && !GoatSingleBothFree()) {} else // B51 (beta-1a): Single_Flat_Only: a single opens only while both sides are free
      if(Engine_Mode==Engine_Single) {if(g_GoatSingleArmed[OP_BUY] && (Allow_Opposite_Seq || !Seq_Sell.Traded) && GoatSingleOpen(Seq_Buy,ask)) g_GoatSingleArmed[OP_BUY]=false;} else // B50 (A1): a single opens at once (no virtual leg), one per buy-signal episode
      if(MathAbs(Delay_Trade)>0)                       Seq_Buy_Virtual.Add_Level(ask);
      else if(Allow_Opposite_Seq || !Seq_Sell.Traded)  Seq_Buy.Add_Level(ask);
     }
     if(b54_armed_b && !g_GoatSingleArmed[OP_BUY]) GoatBrkLatch(OP_BUY); // B54 (spec 3.5): the single opened (either side, or the draw's)
     if(b54_armed_b && !g_GoatSingleArmed[OP_BUY]) GoatOrbLatch(OP_BUY); // B54 (spec 4.5): likewise, entry B's T
     if(BRK_Start_Seq) GoatBrkSeqStarted(OP_BUY,GoatGateActiveMask()&~gate_active_b); // B57 (brk-start-seq, spec 3.3): a sequence this buy signal started records its bar (and D) and prints the evidence line
     if((GoatGateActiveMask()&~gate_active_b)!=0) GoatGateLog("ALLOW",OP_BUY); // B44 item 4: log only
    }
    else
    {
     if(!Sequence_New_News&&!LastBuySignal)   Sequence_Skipped_News++;
     if(!GoatStartBiasOpen(GoatStartBiasSide(OP_BUY))&&!LastBuySignal) {if(GoatStartBiasSide(OP_BUY)==OP_BUY) Sequence_Skipped_Bias_B++; else Sequence_Skipped_Bias_S++; GoatGateLog("VETO",GoatStartBiasSide(OP_BUY));} // B44 item 4: log only; B49b (F5): counted on the bias side that vetoed
    }
    LastBuySignal=true; // whether skipped of not the signal was present
   }
   else LastBuySignal=false;
   if(!LastBuySignal) g_GoatSingleArmed[OP_BUY]=true; // B50 (A1): the combined buy signal reads false, so the next buy-signal episode may open a single
   if(!LastBuySignal) g_GoatRandomEpisodeBar[OP_BUY]=0; // B51 (beta-1a): the episode ends; the next one records its own start bar
//-------------------------------------------------------------------------
   if(//!Seq_Sell_Virtual.Active && !Seq_Sell.Active && (Mode_Trade==Long_and_Short || Mode_Trade==Short)
         ( RSI_Mode==RSI_Disabled  || RSI_Sig==OP_SELL)
      && ( EMA_Mode==Trade_Disabled|| EMA_Sig==OP_SELL|| EMA_Sig==OP_BUYSELL)
      && ( ADX_Mode==Trade_Disabled|| ADX_Sig==OP_SELL|| ADX_Sig==OP_BUYSELL)
      && (  BB_Mode==BB_Disabled   ||  BB_Sig==OP_SELL||  BB_Sig==OP_BUYSELL)
      && (MACD_Mode==Trade_Disabled||MACD_Sig==OP_SELL||MACD_Sig==OP_BUYSELL)
      && (RSI2_Mode==RSI_Disabled  ||RSI2_Sig==OP_SELL||RSI2_Sig==OP_BUYSELL) // B54: the term below closes the condition
      && ( BRK_Mode==BRK_Disabled  || BRK_Sig==OP_SELL) // B54 (spec 3.6): entry A's term, ANDed with the six
      && ( ORB_Mode==ORB_Disabled  || ORB_Sig==OP_SELL)) // B54 (spec 4.3): entry B's term, likewise
   {
    if(Engine_Mode==Engine_Single && Random_Direction && g_GoatRandomEpisodeBar[OP_SELL]==0) GoatSingleRandomRecord(OP_SELL); // B51 (beta-1a): the episode starts: its signal bar and ordinal (the draw's)
    if(Sequence_New_News&&GoatStartBiasOpen(GoatStartBiasSide(OP_SELL))) // B49b (F5): the position's bias side under Gate_AtFirstOrder + Reverse_Seq; Legacy reads Sequence_New_Bias_S
    {
     int gate_active_s=GoatGateActiveMask();
     bool b54_armed_s=(Engine_Mode==Engine_Single && g_GoatSingleArmed[OP_SELL]); // B54 (spec 3.5): a single opened below for this sell signal latches its D
     if(BRK_Start_Seq && GoatBrkSeqSkip(OP_SELL)) {} else // B57 (brk-start-seq, spec 3.5): a breakout sequence, one start per sell signal per trigger bar and, PriorDay, per D
     if(Engine_Mode==Engine_Single && GoatBrkLatched(OP_SELL)) {} else // B54 (spec 3.5): PriorDay, one single per sell signal per level D (before the draw)
     if(Engine_Mode==Engine_Single && GoatOrbLatched(OP_SELL)) {} else // B54 (spec 4.5, ruling 11): ORB, one single per sell signal per trade date T (before the draw)
     if(Engine_Mode==Engine_Single && Random_Direction) GoatSingleRandomEntry(OP_SELL); else // B51 (beta-1a): the benchmark's coin-flip side for this sell-signal episode (same timing and gates)
     if(Reverse_Seq)
     {
       if(DashboardEntryAllowed(OP_BUY) && !Seq_Buy_Virtual.Active && !Seq_Buy.Active && (Mode_Trade==Long_and_Short || Mode_Trade==Long))
      {
       if(Engine_Mode==Engine_Single && Single_Flat_Only && !GoatSingleBothFree()) {} else // B51 (beta-1a): Single_Flat_Only: a single opens only while both sides are free
       if(Engine_Mode==Engine_Single) {if(g_GoatSingleArmed[OP_SELL] && (Allow_Opposite_Seq || !Seq_Sell.Traded) && GoatSingleOpen(Seq_Buy,ask)) g_GoatSingleArmed[OP_SELL]=false;} else // B50 (A1): a single opens at once (no virtual leg), one per sell-signal episode
       if(MathAbs(Delay_Trade)>0)                      Seq_Buy_Virtual.Add_Level(ask);
       else if(Allow_Opposite_Seq || !Seq_Sell.Traded) Seq_Buy.Add_Level(ask);
      }
     }
      else if(DashboardEntryAllowed(OP_SELL) && !Seq_Sell_Virtual.Active && !Seq_Sell.Active && (Mode_Trade==Long_and_Short || Mode_Trade==Short))
     {
      if(Engine_Mode==Engine_Single && Single_Flat_Only && !GoatSingleBothFree()) {} else // B51 (beta-1a): Single_Flat_Only: a single opens only while both sides are free
      if(Engine_Mode==Engine_Single) {if(g_GoatSingleArmed[OP_SELL] && (Allow_Opposite_Seq || !Seq_Buy.Traded) && GoatSingleOpen(Seq_Sell,bid)) g_GoatSingleArmed[OP_SELL]=false;} else // B50 (A1): a single opens at once (no virtual leg), one per sell-signal episode
      if(MathAbs(Delay_Trade)>0)                       Seq_Sell_Virtual.Add_Level(bid);
      else if(Allow_Opposite_Seq || !Seq_Buy.Traded)   Seq_Sell.Add_Level(bid);
     }
     if(b54_armed_s && !g_GoatSingleArmed[OP_SELL]) GoatBrkLatch(OP_SELL); // B54 (spec 3.5): the single opened (either side, or the draw's)
     if(b54_armed_s && !g_GoatSingleArmed[OP_SELL]) GoatOrbLatch(OP_SELL); // B54 (spec 4.5): likewise, entry B's T
     if(BRK_Start_Seq) GoatBrkSeqStarted(OP_SELL,GoatGateActiveMask()&~gate_active_s); // B57 (brk-start-seq, spec 3.3): a sequence this sell signal started records its bar (and D) and prints the evidence line
     if((GoatGateActiveMask()&~gate_active_s)!=0) GoatGateLog("ALLOW",OP_SELL); // B44 item 4: log only
    }
    else
    {
     if(!Sequence_New_News&&!LastSellSignal)   Sequence_Skipped_News++;
     if(!GoatStartBiasOpen(GoatStartBiasSide(OP_SELL))&&!LastSellSignal) {if(GoatStartBiasSide(OP_SELL)==OP_BUY) Sequence_Skipped_Bias_B++; else Sequence_Skipped_Bias_S++; GoatGateLog("VETO",GoatStartBiasSide(OP_SELL));} // B44 item 4: log only; B49b (F5): counted on the bias side that vetoed
    }
    LastSellSignal=true; // whether skipped of not the signal was present
   }
   else LastSellSignal=false;
   if(!LastSellSignal) g_GoatSingleArmed[OP_SELL]=true; // B50 (A1): the combined sell signal reads false, so the next sell-signal episode may open a single
   if(!LastSellSignal) g_GoatRandomEpisodeBar[OP_SELL]=0; // B51 (beta-1a): the episode ends; the next one records its own start bar
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B50:begin b50-single-open
// B50 (A1; docs/b50/B50_ALPHA_DESIGN.md section 1): open the one position of a single in s, a real one-level sequence,
// at price (ask for a buy, bid for a sell). Called from SignalEntryTrigger's Single branches in place of Add_Level
// (Add_Level cannot send a first order while Delay_Trade_Live>=1). It follows Add_Level in order: the expiry check,
// the CID freeze and manage-only, then the real-order branch (tracing, OpenPosition, the direction guard; Active=Traded,
// Sequences, the level; the ledger join and the entry commission, the restart record, UpdateLockTPSL). Returns true
// when it opened.
// Sizes at start: Size_SL = Single_SL_ATR x the closed bar's ATR (shift 1 of ATR_MA_handle, read into a local buffer:
// ATR_Buf and GetSize's state never change); Size_TP = Single_TP_R x Size_SL, else Single_TP_ATR x ATR, else 0; the
// lock, trailing and grid sizes are 0 (UpdateLockTPSL parks the lock at 999999 or 0, so nothing trails).
// Lots: RiskperSeq floors Risk / (Size_SL x tick value / tick size) to the volume step, caps it at the volume
// maximum and refuses below the volume minimum (never rounded up past the risk); FixedLots and ScaledLots as Add_Level.
// Refused, and logged once per side until the reason changes or a single opens: no ATR, a stop inside the stops level
// plus the spread, a TP inside the stops level, no tick value or size, lots below the volume minimum, a failed order.
void GoatSingleRefusal(const int side,const int code,const string desc,const string why)
  {
   static int b50_logged[2];
   if(code==0) {b50_logged[side]=0; return;}
   if(b50_logged[side]==code) return;
   b50_logged[side]=code;
   Print(desc,": Single refused (",why,")");
  }
bool GoatSingleOpen(SEQUENCE &s,double price)
  {
   int b50_side=(s.dir==OP_SELL ? 1 : 0);
   if(s.Virtual || s.Active || s.Traded) return false;            // only an idle real sequence: never a grid add, never a virtual leg
   {string b51_why=""; if(!GoatSingleAccountReady(b51_why) || g_GoatSingleAccountPending) {GoatSingleRefusal(b50_side,8,s.Desc,(b51_why!="" ? b51_why : "the account is being verified")); return false;}} // B51 (section 8.4): the tester or a settled demo, asked on every attempt
   if(TimeCurrent()>Expiry) {if(GoatExpiryManageOnly()) return false; Alert("This version expired on "+TimeToString(Expiry,TIME_DATE)+". Go to "+URL_Web+" to download the latest version."); ExpertRemove(); return false;} // B51 (merge with B49b F1): as Add_Level, a live expired build opens nothing and manages what it holds
   if(GoatCidGuardAddFrozen(s.dir,s.Level_Count+1)) return false; // B47: cid_duplicate freezes a real sequence's adds (as Add_Level)
   if(GoatSingleAdoptLate(s.dir)) return false;                   // B51 (section 8.4): positions the terminal loaded late are managed, never opened beside (live charts only)
   if(s.ManageOnlyFrozen(s.Level_Count+1)) return false;          // B49a (F1-lite): an unwritten restart record freezes adds (as Add_Level)
   if(GoatEntriesHeld()) return false;                            // B51 (merge with B49b): as Add_Level, no first level on an old price while the feed guard holds entries // B49b (LAG-A)
   //---- sizes, from the closed bar's ATR
   double b50_atr_buf[];
   if(CopyBuffer(ATR_MA_handle,0,1,1,b50_atr_buf)<1) {GoatSingleRefusal(b50_side,1,s.Desc,"no ATR on the closed bar"); return false;}
   double b50_atr=b50_atr_buf[0];
   if(!MathIsValidNumber(b50_atr) || b50_atr<=0.0 || b50_atr>=EMPTY_VALUE) {GoatSingleRefusal(b50_side,1,s.Desc,"no ATR on the closed bar"); return false;}
   double b50_size_sl=Single_SL_ATR*b50_atr;
   double b50_size_tp=0.0;
   if(Single_TP_R>0.0)        b50_size_tp=Single_TP_R*b50_size_sl; // the TP in R wins over the ATR TP
   else if(Single_TP_ATR>0.0) b50_size_tp=Single_TP_ATR*b50_atr;
   double b50_min_stop=((double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)+(double)SymbolInfoInteger(_Symbol,SYMBOL_SPREAD))*_Point;
   if(b50_size_sl<=b50_min_stop)
     {
      GoatSingleRefusal(b50_side,2,s.Desc,"stop "+DoubleToString(b50_size_sl,_Digits)+" inside the stops level plus the spread "+DoubleToString(b50_min_stop,_Digits));
      return false;
     }
   // A buy's TP (ask + Size_TP) must clear bid + the stops level, a sell's likewise: Size_TP + the spread above the stops level.
   if(b50_size_tp>0.0 && b50_size_tp+(double)SymbolInfoInteger(_Symbol,SYMBOL_SPREAD)*_Point<=(double)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL)*_Point)
     {
      GoatSingleRefusal(b50_side,6,s.Desc,"take profit "+DoubleToString(b50_size_tp,_Digits)+" inside the stops level");
      return false;
     }
   //---- lots
   double b50_vmin=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double b50_vmax=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double b50_vstep=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   double b50_lots=0.0;
   if(Mode_Lots==RiskperSeq)
     {
      // Money per 1.0 price unit per lot from the tick alone (GOAT-EA#272 P1): PriceValuePerPointPerLot's fallbacks answer
      // per tick or per point (EX-04), which sizes ~1/point too large, so at the volume maximum. No tick value or size: refused.
      double b50_tv=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE);
      double b50_ts=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
      double b50_value=((MathIsValidNumber(b50_tv) && MathIsValidNumber(b50_ts) && b50_tv>0.0 && b50_ts>0.0) ? b50_tv/b50_ts : 0.0);
      if(!MathIsValidNumber(b50_value) || !(b50_value>0.0) || !(b50_vstep>0.0) || !(b50_vmax>0.0))
        {
         GoatSingleRefusal(b50_side,3,s.Desc,"no tick value or tick size (value "+DoubleToString(b50_tv,8)+", size "+DoubleToString(b50_ts,8)+") or no volume step");
         return false;
        }
      double b50_risk_lots=Risk/(b50_size_sl*b50_value);
      b50_lots=MathMin(MathFloor(b50_risk_lots/b50_vstep+1e-9)*b50_vstep,b50_vmax);
      // OpenPosition sends multiples of the volume minimum (GetNormalizedLots): never one rounded up past the risk, and
      // never one rounded down from what the single records (GOAT-EA#272 P3).
      if(b50_vmin>0.0 && MathAbs(GetNormalizedLots(b50_lots)-b50_lots)>b50_vstep*1e-6) b50_lots=MathFloor(b50_lots/b50_vmin+1e-9)*b50_vmin;
      b50_lots=NormalizeDouble(b50_lots,8);
      if(b50_lots<=0.0 || b50_lots<b50_vmin)
        {
         GoatSingleRefusal(b50_side,4,s.Desc,"risk "+DoubleToString(Risk,2)+" buys "+DoubleToString(b50_risk_lots,4)+" lots at a stop of "
                           +DoubleToString(b50_size_sl,_Digits)+", below the volume minimum "+DoubleToString(b50_vmin,2));
         return false;
        }
     }
   else
     {
      if(Mode_Lots==ScaledLots) b50_lots=Lots*AccountInfoDouble(ACCOUNT_EQUITY)/1000;
      else                      b50_lots=Lots;
      b50_lots=s.NormalizedLots(b50_lots);
      if(b50_lots<=0.0 || b50_lots<b50_vmin) {GoatSingleRefusal(b50_side,4,s.Desc,"lots below the volume minimum "+DoubleToString(b50_vmin,2)); return false;}
     }
   s.StartLots=b50_lots;
   s.Size_SL=b50_size_sl; s.Size_TP=b50_size_tp; s.Size_Lock=0.0; s.Size_TSL=0.0; s.Size_Grid=0.0;
   //---- the order (Add_Level's real-order branch)
   string b50_desc=s.Desc+" Lvl "+IntegerToString(s.Level_Count+1,2,'0');
   bool   b50_previously_traded=s.GuardRealStarted;
   GoatTraceEnsureSequence(s.TraceSequenceID,s.dir,s.Virtual);
   g_trace_current_sequence=s.TraceSequenceID;
   LastRetCode=0;
   bool b50_opened=(OpenPosition(s.dir,MAGIC1,b50_lots,0.0,s.Size_SL,s.Size_TP,b50_desc,s.GuardRealStarted)>0);
   g_trace_current_sequence=0;
   if(g_direction_guard_send_attempted) GoatDirectionGuardResult(s.dir,(uint)LastRetCode,b50_opened,b50_previously_traded);
   if(g_direction_guard_denied || !b50_opened)
     {
      // A denied or failed candidate did not start a single: it keeps none of its sizes.
      s.Size_Grid=s.Size_Lock=s.Size_TP=s.Size_SL=s.Size_TSL=1234.5;
      s.StartLots=0.0;
      if(!g_direction_guard_denied) // once per return code while it repeats (a spread cap or a stop-out returns 0 on every check)
         GoatSingleRefusal(b50_side,1000+(int)LastRetCode,b50_desc,"order failed at "+DoubleToString(price,_Digits)+", lots "+DoubleToString(b50_lots,2)
                           +", return code "+IntegerToString((int)LastRetCode)+" "+GetRetcodeID((int)LastRetCode));
      return false;
     }
   s.GuardRealStarted=true;
   Print(s.Desc+" Sequence Started @ "+DoubleToString(price,_Digits));
   Sequences++;
   s.Active=s.Traded=true; s.Trades_Count++;
   GoatTraceActivate(s.TraceSequenceID);
   s.Level_Count=ArrayResize(s.TradeLevels,s.Level_Count+1,Max_Seq_Levels);
   s.TradeLevels[s.Level_Count-1].price_level = s.Level_Last = price;
   s.TradeLevels[s.Level_Count-1].price_trade = LastOpen;
   s.TradeLevels[s.Level_Count-1].lots        = Lots_Order;
   s.TradeLevels[s.Level_Count-1].sl          = s.Level_SL = LastSL;
   s.TradeLevels[s.Level_Count-1].tp          = LastTP;
   s.TradeLevels[s.Level_Count-1].ticket      = LastOrderTicket;
   if(Ledger_Mode==Ledger_PositionJoin && LastOrderTicket>0) {s.LedgerAddPosition((ulong)LastOrderTicket); s.AccumulateSequenceDealPL((ulong)LastDealTicket);} // B49a (F2): join the position, book its entry commission
   if(LastOrderTicket>0) {if(s.PersistStartMsc==0) s.PersistStart((ulong)LastOrderTicket); else s.PersistLevels();} // B49a (F1-lite): the restart record
   s.UpdateLockTPSL(s.Trades_Count);
   GoatHLineCreate(0,b50_desc,0,price,(s.dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0); // B58 headless
   Print(b50_desc,": Price=",DoubleToString(price,_Digits)," Lots=",DoubleToString(Lots_Order,2)," SL=",DoubleToString(s.Size_SL,_Digits),
         " TP=",DoubleToString(s.Size_TP,_Digits)," Single Filled");
   GoatSingleRefusal(b50_side,0,"","");
   return true;
  }
// B50:end b50-single-open
// B51:begin b51-random
// B51 (beta-1a; docs/b50/B50_ALPHA_DESIGN.md section 8.1): the random-direction benchmark (rulings of the reviews of
// GOAT-EA#286). The comparison is the strategy (Engine_Single, Single_Flat_Only, Random_Direction off) against the
// benchmark (Engine_Single, Single_Flat_Only, Random_Direction on): the same signal timing, the same sizing and exits,
// and the same eligibility; only the side is drawn.
// - Eligibility (Single_Flat_Only, GoatSingleBothFree): a single may open only while both sides are free (no running
//   single and no virtual sequence on either side) and the dashboard permits both sides. Random_Direction requires it
//   (OnInit), because any rule that looks at one side would make whether an episode trades depend on the draw: with a
//   single open on side X, a draw for X would be blocked and a draw for the other side would open, so the trades opened
//   during an overlap would always be against the running single (a counter-trend bias in a trend).
// - The decision is made first, at alpha's moment for the signal (SignalEntryTrigger's Single branch, after the news and
//   bias gates and the episode's arm flag) and before the draw, from those side-free conditions only; the draw cannot
//   change it. Then the draw only picks the side: GoatSingleRandomSide(Random_Seed, episode-start bar, signal, ordinal),
//   where the episode-start bar is the open time of the signal bar (PERIOD_CURRENT at shift Shift_Sig) of the episode's
//   first signal check, and the ordinal counts this signal's episodes recorded on that chart bar (0, 1, ...; reset on a
//   new bar), so two episodes of one signal inside one chart bar (an indicator timeframe finer than the chart) draw
//   independently (GoatSingleRandomRecord, called from SignalEntryTrigger; g_GoatRandomEpisodeBar is cleared on the
//   signal's false edge). One draw per episode, the same in every tick model, on every replay and on a retry after a
//   refused order (a refusal after the decision, such as the CID freeze, the direction guard or a failed order, keeps
//   the episode armed with that draw, as alpha keeps it armed). Nothing is consumed by the draw.
// - The exits: the opposite-signal exit reads the opening episode's signal (GoatSingleSignalExits), as the strategy's
//   single of that episode would. Entries can still diverge from the strategy's: the time stop is the same, but a stop
//   or TP depends on the side, so a random single can end earlier or later and the occupancy that follows differs.
// MathRand and MathSrand are never read or seeded here: OnInit's MathSrand(GetTickCount()) and the tester magic
// (MathRand()+9) own that stream, and a benchmark must not perturb it or depend on it.
// GoatSingleRandomSide(seed,bar,signal,ordinal): 0 = buy, 1 = sell, the low bit of SplitMix64 (Steele, Lea and Flood
// 2014; Vigna's splitmix64.c, whose first output for the state 0 is 0xE220A8397B1DCDAF) of the state
// (ulong)seed XOR (ulong)bar XOR ((ulong)signal << 62) XOR ((ulong)ordinal << 40): a seed and a bar time stay below
// 2^32, so the ordinal (bits 40+) and the signal (bit 62) never overlap them, and a buy-signal and a sell-signal
// episode, or two episodes of one signal, starting on the same bar draw independently: z=state+0x9E3779B97F4A7C15; z=(z^(z>>30))*0xBF58476D1CE4E5B9; z=(z^(z>>27))*0x94D049BB133111EB;
// z^=z>>31; side=z&1. Pure and stateless; ulong arithmetic wraps modulo 2^64. Each 64-bit constant is built from its
// two 32-bit halves, so no literal exceeds the long range. OnInit refuses a negative seed (no sign-extension question).
int GoatSingleRandomSide(const int seed,const datetime bar,const int signal,const int ordinal)
  {
   ulong b51_z=((ulong)seed)^((ulong)bar)^(((ulong)signal)<<62)^(((ulong)ordinal)<<40);
   b51_z+=((((ulong)0x9E3779B9)<<32)|((ulong)0x7F4A7C15));
   b51_z=(b51_z^(b51_z>>30))*((((ulong)0xBF58476D)<<32)|((ulong)0x1CE4E5B9));
   b51_z=(b51_z^(b51_z>>27))*((((ulong)0x94D049BB)<<32)|((ulong)0x133111EB));
   b51_z^=(b51_z>>31);
   return (int)(b51_z&1);
  }
// GoatSingleRandomRecord(signal): an episode of this signal starts (its first signal check, driven by closed indicator
// and chart bars): record its start bar, the chart's closed bar, and its ordinal among this signal's episodes recorded
// on that bar (0 for the first; review of GOAT-EA#286 round 3, P1-A). A failed bar read records nothing.
void GoatSingleRandomRecord(const int signal)
  {
   datetime b51_bar=iTime(_Symbol,PERIOD_CURRENT,(int)(Shift_Sig));
   if(b51_bar<=0) return;
   if(b51_bar==g_GoatRandomOrdinalBar[signal]) g_GoatRandomOrdinal[signal]++;
   else {g_GoatRandomOrdinalBar[signal]=b51_bar; g_GoatRandomOrdinal[signal]=0;}
   g_GoatRandomEpisodeBar[signal]=b51_bar;
  }
// Single_Flat_Only's rule, the same for the strategy's single and the benchmark's: both sides free and permitted.
bool GoatSingleBothFree()
  {
   return(!Seq_Buy.Active && !Seq_Sell.Active && !Seq_Buy_Virtual.Active && !Seq_Sell_Virtual.Active
          && DashboardEntryAllowed(OP_BUY) && DashboardEntryAllowed(OP_SELL));
  }
// GoatSingleRandomEntry(signal): SignalEntryTrigger's Single branch for one signal episode (signal = OP_BUY or OP_SELL,
// the signal's direction) when Random_Direction is on, in place of alpha's branches for that episode.
void GoatSingleRandomEntry(const int signal)
  {
   if(!g_GoatSingleArmed[signal]) return;                         // one position per signal episode, as alpha
   if(!GoatSingleBothFree()) return;                              // the decision, before the draw: both sides free (Single_Flat_Only)
   datetime b51_bar=g_GoatRandomEpisodeBar[signal];               // the episode-start signal bar, never the tick's time
   if(b51_bar<=0) {GoatSingleRefusal(signal,7,(signal==OP_BUY ? Seq_Buy.Desc : Seq_Sell.Desc),"random direction: no signal-bar time"); return;}
   int  b51_side=GoatSingleRandomSide(Random_Seed,b51_bar,signal,g_GoatRandomOrdinal[signal]); // the draw only picks the side
   bool b51_opened=false;
   if(b51_side==OP_BUY) b51_opened=GoatSingleOpen(Seq_Buy,ask);
   else                 b51_opened=GoatSingleOpen(Seq_Sell,bid);
   if(b51_opened) {g_GoatRandomSignal[b51_side]=signal; g_GoatSingleArmed[signal]=false;} // a refused order keeps the episode armed (alpha) and its draw
  }
// B51:end b51-random
// B51:begin b51-modify
// B51 (beta-1b; docs/b50/B50_ALPHA_DESIGN.md section 8.2): the single's break-even and trailing, in their own function
// (TrailingStoploss is untouched, and never runs for a single: GoatSingleOpen parks its lock). GoatSingleModify runs on
// the trailing cadence (CheckTrailingLockTPNow), for the two single sequences only, and returns at once unless
// Engine_Single and Single_BE_ATR or Single_Trail_ATR is on.
// ATR is the entry's: GoatSingleOpen sets Size_SL = Single_SL_ATR x the closed bar's ATR, and the restart record freezes
// Size_SL, so ATR = Size_SL / Single_SL_ATR, the same after a restart; ATR_Buf and GetSize's state are never touched.
// - Break-even (Single_BE_ATR>0): once the price is Single_BE_ATR x ATR in the trade's favour (bid - open for a buy,
//   open - ask for a sell), the SL goes to the entry price exactly (POSITION_PRICE_OPEN; no spread or commission added).
// - Trailing (Single_Trail_ATR>0): once the price is Single_Trail_Start_ATR x ATR in favour, the SL trails
//   Single_Trail_ATR x ATR behind the price (bid for a buy, ask for a sell).
// The target is the better of the two, clamped to the nearest legal level max(STOPS_LEVEL, FREEZE_LEVEL, 1) points from
// the price (as TrailingStoploss), and is sent only when it moves the SL in the trade's favour: a break-even move by any
// amount of at least a point, a trailing move by at least the grid's minimum step (max(0.01% of the price, 5 points)).
// The TP is sent unchanged. Both are read from the current price at each check (nothing latches), so a failed move is
// retried only while its condition holds. A moved SL lives at the broker: a restart adopts the position with its
// POSITION_SL, and UpdateLockTPSL never loosens an adopted stop (B49a F1-lite), so it carries on from there; an adopted
// single without its frozen sizes keeps its broker SL/TP, as TrailingStoploss does.
// A failed PositionModify (register row P-b49b-tsl-modify-failure-diagnose-backoff) logs one line: the ticket, bid, ask,
// SYMBOL_TRADE_STOPS_LEVEL, SYMBOL_TRADE_FREEZE_LEVEL, the current SL and TP, the requested SL, the return code and the
// consecutive count. From the GOAT_SINGLE_MODIFY_FAIL_LIMIT-th consecutive failure on a ticket it backs off 1 s, 5 s,
// 30 s, then 60 s steady: inside a wait there is no attempt and no line, and each failed attempt from the limit on
// logs its one line with the next wait (one line per back-off step, never one per tick). One success clears the count
// and logs the recovery; each ticket keeps its own count and wait; a stuck ticket keeps logging once a minute.
#define GOAT_SINGLE_MODIFY_FAIL_LIMIT  5   // consecutive failed modifies on one ticket before it backs off
#define GOAT_SINGLE_BACKOFF_1_S        1   // the first wait (seconds)
#define GOAT_SINGLE_BACKOFF_2_S        5   // the second
#define GOAT_SINGLE_BACKOFF_3_S       30   // the third
#define GOAT_SINGLE_BACKOFF_STEADY_S  60   // every later wait, for as long as the ticket keeps failing
#define GOAT_SINGLE_MODIFY_SLOTS       8   // failing tickets tracked at once (a ticket whose position is gone frees its slot)
// Send one SL move for ticket tk (its current SL and TP given), under the ticket's failure count and back-off. True when
// the broker accepted it.
bool GoatSingleModifySend(SEQUENCE &s,const ulong tk,const double sl,const double cur_sl,const double cur_tp)
  {
   static ulong    b51_tk[GOAT_SINGLE_MODIFY_SLOTS];
   static int      b51_fails[GOAT_SINGLE_MODIFY_SLOTS];
   static datetime b51_next[GOAT_SINGLE_MODIFY_SLOTS];
   int b51_k=-1;
   for(int j=0;j<GOAT_SINGLE_MODIFY_SLOTS;j++) if(b51_tk[j]==tk) b51_k=j;
   datetime b51_now=TimeCurrent();
   if(b51_k>=0 && b51_now<b51_next[b51_k]) return false;   // backing off: no attempt, no line
   CTrade b51_trade;
   if(Ledger_Mode==Ledger_PositionJoin) b51_trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
   TSLmodifieds++;                                          // the run's trailing counters (TSL_Modified, TSLs) count a single's moves too
   // True from PositionModify only means the request went through: the server can still reject it, and only the retcode
   // says so (review of GOAT-EA#287). Anything else takes the failure path; POSITION_SL is read again at the next check, so
   // a stop that did move (a TRADE_RETCODE_NO_CHANGES or PLACED answer) sends nothing more.
   if(b51_trade.PositionModify(tk,sl,cur_tp) && b51_trade.ResultRetcode()==TRADE_RETCODE_DONE)
     {
      if(b51_k>=0)
        {
         Print(s.Desc,": Single SL modify recovered: ticket=",IntegerToString((long)tk)," after ",IntegerToString(b51_fails[b51_k]),
               " consecutive failures, sl=",DoubleToString(sl,_Digits));
         b51_tk[b51_k]=0; b51_fails[b51_k]=0; b51_next[b51_k]=0;
        }
      return true;
     }
   TSLmodifyErrors++;
   if(b51_k<0) // a newly failing ticket takes a free slot: an empty one, or one whose position is gone
      for(int j=0;j<GOAT_SINGLE_MODIFY_SLOTS && b51_k<0;j++)
         if(b51_tk[j]==0 || !PositionSelectByTicket(b51_tk[j])) {b51_k=j; b51_tk[j]=tk; b51_fails[j]=0; b51_next[j]=0;}
   int b51_count=(b51_k>=0 ? ++b51_fails[b51_k] : 1);
   string b51_line=s.Desc+": Single SL modify failed: ticket="+IntegerToString((long)tk)
                   +" bid="+DoubleToString(SymbolInfoDouble(_Symbol,SYMBOL_BID),_Digits)+" ask="+DoubleToString(SymbolInfoDouble(_Symbol,SYMBOL_ASK),_Digits)
                   +" stops_level="+IntegerToString(SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL))
                   +" freeze_level="+IntegerToString(SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL))
                   +" sl="+DoubleToString(cur_sl,_Digits)+" tp="+DoubleToString(cur_tp,_Digits)+" requested_sl="+DoubleToString(sl,_Digits)
                   +" retcode="+IntegerToString((int)b51_trade.ResultRetcode())+" consecutive="+IntegerToString(b51_count);
   if(b51_k<0) b51_line+=" (untracked: every back-off slot holds a live failing ticket)";
   else if(b51_count>=GOAT_SINGLE_MODIFY_FAIL_LIMIT)
     {
      int b51_step=b51_count-GOAT_SINGLE_MODIFY_FAIL_LIMIT;
      int b51_wait=(b51_step==0 ? GOAT_SINGLE_BACKOFF_1_S : (b51_step==1 ? GOAT_SINGLE_BACKOFF_2_S : (b51_step==2 ? GOAT_SINGLE_BACKOFF_3_S : GOAT_SINGLE_BACKOFF_STEADY_S)));
      b51_next[b51_k]=b51_now+b51_wait;
      b51_line+=" backoff="+IntegerToString(b51_wait)+"s";
     }
   Print(b51_line);
   return false;
  }
// The break-even and trailing of one single sequence (every live level; a single has one).
void GoatSingleModifySequence(SEQUENCE &s)
  {
   if(s.Virtual || !s.Active || !s.Traded) return;
   if(s.Adopted && !s.AdoptSizes) return;                    // as TrailingStoploss: no frozen sizes, the broker SL/TP stay
   if(!MathIsValidNumber(s.Size_SL) || !(s.Size_SL>0.0) || s.Size_SL==1234.5) return;
   double b51_atr=s.Size_SL/Single_SL_ATR;                   // the entry's ATR (see above)
   bool   b51_buy=(s.dir==OP_BUY);
   double b51_px=(b51_buy ? bid : ask);
   double b51_eps=_Point*0.001;                              // normalized prices compared without their binary rounding
   int    b51_lvl=(int)MathMax((long)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL),(long)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_FREEZE_LEVEL));
   b51_lvl=MathMax(b51_lvl,1);                               // at least 1 point, as TrailingStoploss
   double b51_legal=(b51_buy ? NormalizeDouble(bid-b51_lvl*_Point,_Digits) : NormalizeDouble(ask+b51_lvl*_Point,_Digits));
   double b51_min_step=MathMax(0.0001*b51_px,5*_Point);      // TrailingStoploss's minimum step
   for(int i=0;i<s.Level_Count;i++)
     {
      ulong b51_tk=(ulong)s.TradeLevels[i].ticket;
      if(b51_tk==0 || !PositionSelectByTicket(b51_tk)) continue;
      double b51_open=PositionGetDouble(POSITION_PRICE_OPEN);
      double b51_sl=PositionGetDouble(POSITION_SL),b51_tp=PositionGetDouble(POSITION_TP);
      double b51_favour=(b51_buy ? b51_px-b51_open : b51_open-b51_px);
      bool   b51_be=(Single_BE_ATR>0.0 && b51_favour>=Single_BE_ATR*b51_atr-b51_eps);
      bool   b51_trail=(Single_Trail_ATR>0.0 && b51_favour>=Single_Trail_Start_ATR*b51_atr-b51_eps);
      // B51 (section 8.3): Single_Partial_BE: the partial has filled and the entry itself is a legal stop. This condition
      // latches, so unlike Single_BE_ATR it never clamps: after a reversal it waits instead of squeezing the stop under the price.
      if(!b51_be && Single_Partial_BE && GoatSinglePartialDone(b51_tk) && (b51_buy ? b51_open<=b51_legal+b51_eps : b51_open>=b51_legal-b51_eps)) b51_be=true;
      if(!b51_be && !b51_trail) continue;
      double b51_target=b51_open;
      if(b51_trail)
        {
         double b51_t=NormalizeDouble(b51_buy ? b51_px-Single_Trail_ATR*b51_atr : b51_px+Single_Trail_ATR*b51_atr,_Digits);
         if(!b51_be || (b51_buy ? b51_t>b51_target : b51_t<b51_target)) b51_target=b51_t;
        }
      b51_target=NormalizeDouble(b51_target,_Digits);
      if(b51_buy ? b51_target>b51_legal : b51_target<b51_legal) b51_target=b51_legal; // the nearest legal level
      // Only in the trade's favour: by at least a point, and by at least the minimum step unless it is the move to the
      // entry itself (break-even is the entry, or the closest legal level: a clamped break-even moves by the minimum
      // step like the trailing, so it never sends a modify a second while the price creeps up; review of GOAT-EA#287 P3-9).
      double b51_gain=(b51_sl==0.0 ? DBL_MAX : (b51_buy ? b51_target-b51_sl : b51_sl-b51_target));
      bool   b51_be_move=(b51_be && MathAbs(b51_target-b51_open)<b51_eps && (b51_sl==0.0 || (b51_buy ? b51_sl<b51_open-b51_eps : b51_sl>b51_open+b51_eps)));
      if(b51_gain<_Point-b51_eps) continue;
      if(!b51_be_move && b51_gain<b51_min_step-b51_eps) continue;
      if(GoatSingleModifySend(s,b51_tk,b51_target,b51_sl,b51_tp)) {s.TradeLevels[i].sl=b51_target; s.Level_SL=b51_target;}
     }
  }
void GoatSingleModify()
  {
   if(Engine_Mode!=Engine_Single || !(Single_SL_ATR>0.0) || (!(Single_BE_ATR>0.0) && !(Single_Trail_ATR>0.0) && !Single_Partial_BE)) return; // B51 (section 8.3): Single_Partial_BE moves a stop too
   if(!GoatSingleQuotesFresh()) return; // B51 (section 8.3): no stop moves on a cached or empty quote
   GoatSingleModifySequence(Seq_Buy);
   GoatSingleModifySequence(Seq_Sell);
  }
// B51:end b51-modify
// B51:begin b51-partial
// B51 (docs/b50/B50_ALPHA_DESIGN.md section 8.3): the single's one partial close, on the trailing cadence, before its
// stop moves. Once the price is Single_Partial_ATR x the entry's ATR in favour, Single_Partial_Fraction of the position
// closes, once per position.
// - Fresh quotes only (GoatSingleQuotesFresh): OnInit's own tick and a cached quote after a reconnect must not use up the
//   one partial or move a stop.
// - Once only, across restarts: the broker decides. A position with an exit deal in its history, or with less volume than
//   its entry deals, has had its partial (ours, one whose reply was lost, or a manual one). That read runs once per
//   position in each run of the EA and again before every send; an unreadable history sends nothing. The slot below only
//   saves reads, so no new field joins the restart record and a crash between the fill and any write cannot double-close.
// - Legal volumes: the close and the remainder must each be at least the volume minimum and a multiple of the step, and
//   the close at most the maximum. Otherwise the position skips its partial for good, logged once; a broker's
//   TRADE_RETCODE_INVALID_VOLUME does the same.
// - A refused close logs one line per attempt and waits 5 s, 30 s, then 60 s steady, per ticket, from the first failure. An
//   answer that leaves the outcome open (a timeout, a placed order, DONE with the volume unmoved) waits
//   GOAT_SINGLE_PARTIAL_OPEN_WAIT_S before any send, as a lost reply may still fill, and its history is read every 5 s meanwhile.
//   No close goes out while an order of the position is open.
// - The remainder: the same ticket, SL and TP; GoatSingleModify carries on managing it with the entry's ATR. With
//   Single_Partial_BE its stop goes to the entry through GoatSingleModifySequence, but never clamped (see there).
#define GOAT_PARTIAL_UNREAD        0   // this run has not read the position's history
#define GOAT_PARTIAL_PENDING       1   // read: no partial yet
#define GOAT_PARTIAL_DONE          2   // read or filled: the position has had its partial
#define GOAT_PARTIAL_SKIPPED       3   // illegal volumes: this position never closes a part
#define GOAT_SINGLE_PARTIAL_SLOTS  8   // positions tracked at once (a slot whose position is gone is reused)
ulong    g_GoatPartialTicket[GOAT_SINGLE_PARTIAL_SLOTS];
int      g_GoatPartialState[GOAT_SINGLE_PARTIAL_SLOTS];
int      g_GoatPartialFails[GOAT_SINGLE_PARTIAL_SLOTS];
datetime g_GoatPartialNext[GOAT_SINGLE_PARTIAL_SLOTS];
datetime g_GoatPartialReadNext[GOAT_SINGLE_PARTIAL_SLOTS];   // after a failed attempt: the next history read
bool     g_GoatPartialNoted[GOAT_SINGLE_PARTIAL_SLOTS];
// Fresh: not OnInit's own tick, a bid and an ask above 0, and on a live chart the symbol's last tick at most
// GOAT_SINGLE_QUOTE_MAX_AGE_S seconds behind the server clock. TimeTradeServer runs on while the feed is silent or replaying
// a backlog; TimeCurrent stops with it, so it could not show the age. A terminal clock over the limit ahead also reads as
// stale, so it repeats a line and shows "Stale quotes" on the dashboard row rather than holding in silence. The tester's
// clock is the tick's: it has no age to read, and its trades do not depend on this.
#define GOAT_SINGLE_QUOTE_MAX_AGE_S     30
#define GOAT_SINGLE_QUOTE_LOG_EVERY_S  300
#define GOAT_SINGLE_PARTIAL_OPEN_WAIT_S 120  // an answer that leaves the outcome open: the close may still fill
bool GoatSingleQuotesFresh()
  {
   static ulong b51_logged=0;
   if(g_GoatSingleInitTick) return false;
   bool b51_fresh=(bid>0.0 && ask>0.0);
   long b51_age=0;
   if(b51_fresh && !GoatSingleTesterContext())
     {
      MqlTick b51_tick;
      if(SymbolInfoTick(_Symbol,b51_tick))
        {
         b51_age=(long)TimeTradeServer()-(long)b51_tick.time;
         b51_fresh=(b51_age<=GOAT_SINGLE_QUOTE_MAX_AGE_S);
        }
      else b51_fresh=false;
     }
   if(!b51_fresh && (!g_GoatSingleQuotesStale || GetTickCount64()-b51_logged>=(ulong)GOAT_SINGLE_QUOTE_LOG_EVERY_S*1000))
     {
      b51_logged=GetTickCount64();
      Print("Single: partial close, break-even and trailing are holding: bid=",DoubleToString(bid,_Digits)," ask=",DoubleToString(ask,_Digits),
            " last_tick_age=",IntegerToString(b51_age),"s (limit ",IntegerToString(GOAT_SINGLE_QUOTE_MAX_AGE_S),"s; a silent feed, a backlog, or this terminal's clock ahead of the server)");
     }
   g_GoatSingleQuotesStale=!b51_fresh;
   return b51_fresh;
  }
int GoatSinglePartialSlot(const ulong tk)
  {
   for(int b51_j=0;b51_j<GOAT_SINGLE_PARTIAL_SLOTS;b51_j++) if(g_GoatPartialTicket[b51_j]==tk) return b51_j;
   for(int b51_j=0;b51_j<GOAT_SINGLE_PARTIAL_SLOTS;b51_j++)
      if(g_GoatPartialTicket[b51_j]==0 || !PositionSelectByTicket(g_GoatPartialTicket[b51_j]))
        {
         g_GoatPartialTicket[b51_j]=tk; g_GoatPartialState[b51_j]=GOAT_PARTIAL_UNREAD; g_GoatPartialFails[b51_j]=0;
         g_GoatPartialNext[b51_j]=0; g_GoatPartialReadNext[b51_j]=0; g_GoatPartialNoted[b51_j]=false;
         return b51_j;
        }
   return -1;                                                // every slot holds a live position: no record, so no close
  }
// Has this ticket had its partial, as far as this run has read? (Single_Partial_BE, from GoatSingleModifySequence.)
bool GoatSinglePartialDone(const ulong tk)
  {
   for(int b51_j=0;b51_j<GOAT_SINGLE_PARTIAL_SLOTS;b51_j++)
      if(g_GoatPartialTicket[b51_j]==tk) return (g_GoatPartialState[b51_j]==GOAT_PARTIAL_DONE);
   return false;
  }
// The broker's answer for one position: 1 it has had a partial, 0 it has not, -1 unknown now (no entry deal in the loaded
// history yet, or the read failed), which sends nothing. b51_entry: its entry deals' volume.
int GoatSinglePartialTruth(const ulong tk,double &b51_entry)
  {
   b51_entry=0.0;
   if(!PositionSelectByTicket(tk)) return -1;
   ulong  b51_id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
   double b51_vol=PositionGetDouble(POSITION_VOLUME);
   if(b51_id==0 || !HistorySelectByPosition(b51_id)) return -1;
   double b51_in=0.0;
   bool   b51_out=false;
   for(int b51_j=0;b51_j<HistoryDealsTotal();b51_j++)
     {
      ulong b51_deal=HistoryDealGetTicket(b51_j);
      if(b51_deal==0) return -1;
      long b51_kind=HistoryDealGetInteger(b51_deal,DEAL_ENTRY);
      if(b51_kind==DEAL_ENTRY_IN) b51_in+=HistoryDealGetDouble(b51_deal,DEAL_VOLUME);
      else if(b51_kind==DEAL_ENTRY_OUT || b51_kind==DEAL_ENTRY_OUT_BY) b51_out=true;
     }
   if(b51_out) return 1;
   if(!(b51_in>0.0)) return -1;
   b51_entry=b51_in;
   return (b51_vol<b51_in-1e-8 ? 1 : 0);
  }
// Why this close cannot be sent ("" = it can), and the close and remainder it would leave.
string GoatSinglePartialIllegal(const double b51_vol,double &b51_cut,double &b51_rest)
  {
   double b51_vmin=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double b51_vmax=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double b51_vstep=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   b51_cut=0.0; b51_rest=b51_vol;
   if(!(b51_vmin>0.0) || !(b51_vstep>0.0)) return "no volume minimum or step";
   b51_cut=NormalizeDouble(MathFloor(b51_vol*Single_Partial_Fraction/b51_vstep+1e-9)*b51_vstep,8);
   b51_rest=NormalizeDouble(b51_vol-b51_cut,8);
   if(b51_cut<b51_vmin-1e-9)  return "the close is below the volume minimum "+DoubleToString(b51_vmin,2);
   if(b51_rest<b51_vmin-1e-9) return "the remainder is below the volume minimum "+DoubleToString(b51_vmin,2);
   if(b51_vmax>0.0 && b51_cut>b51_vmax+1e-9) return "the close is above the volume maximum "+DoubleToString(b51_vmax,2);
   if(MathAbs(b51_rest/b51_vstep-MathRound(b51_rest/b51_vstep))>1e-6) return "the remainder is not a multiple of the volume step "+DoubleToString(b51_vstep,2);
   return "";
  }
// Is an order of this position still open? A close in flight has this position's id, or this chart's magic, this symbol and
// the closing side, so a resend now could fill as well.
bool GoatSinglePartialInFlight(const ulong b51_id,const bool b51_buy)
  {
   for(int b51_j=OrdersTotal()-1;b51_j>=0;b51_j--)
     {
      if(OrderGetTicket(b51_j)==0) continue;
      if((ulong)OrderGetInteger(ORDER_POSITION_ID)==b51_id) return true;
      long b51_type=OrderGetInteger(ORDER_TYPE);
      if(OrderGetString(ORDER_SYMBOL)==_Symbol && OrderGetInteger(ORDER_MAGIC)==MAGIC1 && (b51_buy ? b51_type==ORDER_TYPE_SELL : b51_type==ORDER_TYPE_BUY)) return true;
     }
   return false;
  }
void GoatSinglePartialClose(SEQUENCE &s,const int b51_slot,const ulong tk,const double b51_entry)
  {
   if(!PositionSelectByTicket(tk)) return;
   double b51_vol=PositionGetDouble(POSITION_VOLUME);
   // A late fill can land after the history read. CTrade clamps a close to the position's volume, so a second close here
   // could take the whole remainder: the volume must still be the entry's, read now.
   if(b51_vol<b51_entry-1e-8)
     {
      g_GoatPartialState[b51_slot]=GOAT_PARTIAL_DONE;
      s.RefreshTicketLots();
      Print(s.Desc,": Single partial close already done: ticket=",IntegerToString((long)tk),": the volume fell to ",DoubleToString(b51_vol,2)," (a late fill)");
      return;
     }
   double b51_cut=0.0,b51_rest=0.0;
   string b51_why=GoatSinglePartialIllegal(b51_vol,b51_cut,b51_rest);
   if(b51_why!="")
     {
      g_GoatPartialState[b51_slot]=GOAT_PARTIAL_SKIPPED;
      Print(s.Desc,": Single partial close skipped: ticket=",IntegerToString((long)tk)," volume=",DoubleToString(b51_vol,2),
            " close=",DoubleToString(b51_cut,2)," remainder=",DoubleToString(b51_rest,2),": ",b51_why);
      return;
     }
   if(GoatSinglePartialInFlight((ulong)PositionGetInteger(POSITION_IDENTIFIER),s.dir==OP_BUY))
     {
      if(!g_GoatPartialNoted[b51_slot])
         Print(s.Desc,": Single partial close held: ticket=",IntegerToString((long)tk),": an order of this position is still open; nothing is sent until it is gone");
      g_GoatPartialNoted[b51_slot]=true;
      g_GoatPartialNext[b51_slot]=TimeCurrent()+GOAT_SINGLE_BACKOFF_2_S;
      return;
     }
   CTrade b51_trade;
   if(Ledger_Mode==Ledger_PositionJoin) b51_trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
   Pclosed++;
   // True from PositionClosePartial only means the request went through (review of GOAT-EA#287). It filled when the retcode
   // says so and the position's own volume confirms it. TRADE_RETCODE_DONE_PARTIAL filled less than asked, and that is still
   // this position's one partial. Anything else takes the failure path, whose retry reads the broker's history first.
   bool   b51_sent=b51_trade.PositionClosePartial(tk,b51_cut);
   int    b51_ret=(int)b51_trade.ResultRetcode();
   double b51_left=(PositionSelectByTicket(tk) ? PositionGetDouble(POSITION_VOLUME) : 0.0);
   if(b51_sent && (b51_ret==TRADE_RETCODE_DONE || b51_ret==TRADE_RETCODE_DONE_PARTIAL) && b51_left<b51_vol-1e-8)
     {
      g_GoatPartialState[b51_slot]=GOAT_PARTIAL_DONE; g_GoatPartialFails[b51_slot]=0; g_GoatPartialNext[b51_slot]=0;
      s.AccumulateSequenceDealPL((ulong)b51_trade.ResultDeal());
      s.RefreshTicketLots();
      Print(s.Desc,": Single partial close: ticket=",IntegerToString((long)tk)," closed=",DoubleToString(b51_vol-b51_left,2),
            " remainder=",DoubleToString(b51_left,2)," retcode=",IntegerToString(b51_ret)," bid=",DoubleToString(bid,_Digits)," ask=",DoubleToString(ask,_Digits));
      return;
     }
   bool b51_done=(b51_ret==TRADE_RETCODE_DONE || b51_ret==TRADE_RETCODE_DONE_PARTIAL);   // accepted, and the position's view lags
   if(!b51_done) PcloseErrors++;
   if(b51_ret==TRADE_RETCODE_INVALID_VOLUME)
     {
      g_GoatPartialState[b51_slot]=GOAT_PARTIAL_SKIPPED;
      Print(s.Desc,": Single partial close skipped: ticket=",IntegerToString((long)tk)," close=",DoubleToString(b51_cut,2),
            " retcode=",IntegerToString(b51_ret),": the broker refuses the volume");
      return;
     }
   int b51_count=++g_GoatPartialFails[b51_slot];
   int b51_wait=(b51_count==1 ? GOAT_SINGLE_BACKOFF_2_S : (b51_count==2 ? GOAT_SINGLE_BACKOFF_3_S : GOAT_SINGLE_BACKOFF_STEADY_S));
   bool b51_open_end=(b51_done || b51_ret==0 || b51_ret==TRADE_RETCODE_TIMEOUT || b51_ret==TRADE_RETCODE_ERROR || b51_ret==TRADE_RETCODE_PLACED);
   if(b51_open_end) b51_wait=GOAT_SINGLE_PARTIAL_OPEN_WAIT_S;
   g_GoatPartialNext[b51_slot]=TimeCurrent()+b51_wait;
   g_GoatPartialReadNext[b51_slot]=0;   // this send may fill: the next check reads the history, whatever the earlier wait left
   Print(s.Desc,(b51_open_end ? ": Single partial close unconfirmed: ticket=" : ": Single partial close failed: ticket="),IntegerToString((long)tk)," bid=",DoubleToString(bid,_Digits)," ask=",DoubleToString(ask,_Digits),
         " volume=",DoubleToString(b51_vol,2)," close=",DoubleToString(b51_cut,2)," retcode=",IntegerToString(b51_ret),
         " consecutive=",IntegerToString(b51_count)," backoff=",IntegerToString(b51_wait),"s");
  }
void GoatSinglePartialSequence(SEQUENCE &s,const bool b51_may_send)
  {
   if(s.Virtual || !s.Active || !s.Traded) return;
   if(s.Adopted && !s.AdoptSizes) return;                    // as GoatSingleModifySequence: no frozen sizes, no entry ATR
   if(!MathIsValidNumber(s.Size_SL) || !(s.Size_SL>0.0) || s.Size_SL==1234.5) return;
   double b51_atr=s.Size_SL/Single_SL_ATR;                   // the entry's ATR, the same after a restart
   bool   b51_buy=(s.dir==OP_BUY);
   double b51_px=(b51_buy ? bid : ask);
   double b51_eps=_Point*0.001;
   for(int i=0;i<s.Level_Count;i++)
     {
      ulong b51_tk=(ulong)s.TradeLevels[i].ticket;
      if(b51_tk==0) continue;
      int b51_k=GoatSinglePartialSlot(b51_tk);               // before the select: a slot search selects other tickets
      if(b51_k<0 || !PositionSelectByTicket(b51_tk)) continue;
      int b51_state=g_GoatPartialState[b51_k];
      if(b51_state==GOAT_PARTIAL_DONE || b51_state==GOAT_PARTIAL_SKIPPED) continue;
      double b51_open=PositionGetDouble(POSITION_PRICE_OPEN);
      bool   b51_due=((b51_buy ? b51_px-b51_open : b51_open-b51_px)>=Single_Partial_ATR*b51_atr-b51_eps);
      if(!b51_may_send) b51_due=false;
      if(b51_due && GoatCidGuardAddFrozen(s.dir,s.Level_Count+1)) b51_due=false;   // cid_duplicate: another chart may be closing it too
      // A failed attempt may still have filled: its history is read on its own timer, every 5 s during its wait and every
      // minute after it, wherever the price is, so a late fill is recognised and Single_Partial_BE moves. Only a send needs the
      // trigger and the end of the wait, so a price that comes back retries at once.
      bool     b51_tried=(g_GoatPartialFails[b51_k]>0);
      datetime b51_now=TimeCurrent();
      bool     b51_may_close=(b51_due && b51_now>=g_GoatPartialNext[b51_k]);
      if(b51_state==GOAT_PARTIAL_PENDING && !b51_may_close && !b51_tried) continue;
      if(b51_state==GOAT_PARTIAL_PENDING && !b51_may_close && b51_now<g_GoatPartialReadNext[b51_k]) continue;   // backing off: no read, no attempt, no line
      if(b51_tried) g_GoatPartialReadNext[b51_k]=b51_now+(b51_now<g_GoatPartialNext[b51_k] ? GOAT_SINGLE_BACKOFF_2_S : GOAT_SINGLE_BACKOFF_STEADY_S);
      double b51_entry=0.0;
      int b51_truth=GoatSinglePartialTruth(b51_tk,b51_entry);
      if(b51_truth<0)
        {
         if(b51_due && !g_GoatPartialNoted[b51_k])
            Print(s.Desc,": Single partial close held: ticket=",IntegerToString((long)b51_tk),": its deal history cannot be read yet; nothing is sent until it can");
         if(b51_due) g_GoatPartialNoted[b51_k]=true;
         continue;
        }
      if(b51_truth>0)
        {
         g_GoatPartialState[b51_k]=GOAT_PARTIAL_DONE;
         s.RefreshTicketLots();
         Print(s.Desc,": Single partial close already done: ticket=",IntegerToString((long)b51_tk),": the broker's history shows it (a restart, a lost reply or a manual close)");
         continue;
        }
      g_GoatPartialState[b51_k]=GOAT_PARTIAL_PENDING;
      if(b51_may_close) GoatSinglePartialClose(s,b51_k,b51_tk,b51_entry);
     }
  }
void GoatSinglePartial()
  {
   if(Engine_Mode!=Engine_Single || !(Single_SL_ATR>0.0) || !(Single_Partial_ATR>0.0)) return;
   string b51_why="";
   bool b51_may_send=(GoatSingleQuotesFresh() && GoatSingleAccountReady(b51_why));   // a closing order, so only on a settled demo
   GoatSinglePartialSequence(Seq_Buy,b51_may_send);
   GoatSinglePartialSequence(Seq_Sell,b51_may_send);
  }
// B51:end b51-partial
// B51:begin b51-account
// B51 (section 8.4): the single-trade engine runs in the strategy tester or on a broker-verified demo account, never on
// anything else, and no input changes that. Three answers, with the reason in b51_why:
// - GOAT_ACCOUNT_DEMO_OK: the tester, or a demo mode read on a synced account: TERMINAL_CONNECTED, ACCOUNT_BALANCE above 0
//   and ACCOUNT_TRADE_ALLOWED set.
// - GOAT_ACCOUNT_NOT_DEMO: a clean read of any other mode, with a login. 0 is the only value an unsynced terminal answers, so
//   this holds while disconnected. OnInit refuses it and GoatSingleAccountWatch removes the EA.
// - GOAT_ACCOUNT_UNKNOWN: anything else. The EA stays loaded so a running single keeps its exits.
// Why the sync fields: an MT5 probe on a demo (goatai#2750, 6702118905) shows ACCOUNT_TRADE_MODE answering 0 with GetLastError 0
// for about a second before the terminal synchronizes, with the login and server already filled from its config, while the
// connection, balance and trade-allowed are still empty; all three fill in the same sample as "terminal synchronized". So a
// real account reads as a demo in that second, and the login and server name prove nothing.
// GoatSingleAccountReady then wants the reading unbroken for GOAT_SINGLE_ACCOUNT_SETTLE_S after OnInit or any dropout, and a
// second read after it that agrees. Whether account fields stay cached through a reconnect is untested, so a dropout restarts it.
#define GOAT_SINGLE_ACCOUNT_SETTLE_S 60
bool GoatSingleTesterContext()
  {
   return (MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD));
  }
// A Studio or dashboard chart never trades (GoatTickBody returns first), so GoatSingleAccountWatch has nothing to remove it for.
bool GoatSingleChartTrades()
  {
   return (Mode_Operation!=Operation_Batch && Mode_Operation!=Operation_Dash);
  }
int GoatSingleAccountState(string &b51_why)
  {
   b51_why="";
   if(GoatSingleTesterContext()) return GOAT_ACCOUNT_DEMO_OK;
   ResetLastError();
   long   b51_login=AccountInfoInteger(ACCOUNT_LOGIN);
   long   b51_mode=AccountInfoInteger(ACCOUNT_TRADE_MODE);
   long   b51_allowed=AccountInfoInteger(ACCOUNT_TRADE_ALLOWED);
   double b51_balance=AccountInfoDouble(ACCOUNT_BALANCE);
   int    b51_err=GetLastError();
   if(b51_err!=0) {b51_why="the account mode cannot be read, error "+IntegerToString(b51_err); return GOAT_ACCOUNT_UNKNOWN;}
   if(b51_login<=0) {b51_why="the account has no login yet"; return GOAT_ACCOUNT_UNKNOWN;}
   if(b51_mode!=ACCOUNT_TRADE_MODE_DEMO) {b51_why="this account is not a demo account"; return GOAT_ACCOUNT_NOT_DEMO;}
   if(!TerminalInfoInteger(TERMINAL_CONNECTED)) {b51_why="the terminal is not connected to the broker"; return GOAT_ACCOUNT_UNKNOWN;}
   if(!(b51_balance>0.0) || b51_allowed!=1) {b51_why="the account has not synchronized (no balance or trade permission yet)"; return GOAT_ACCOUNT_UNKNOWN;}
   return GOAT_ACCOUNT_DEMO_OK;
  }
// May an order go? The tester, or a demo reading unbroken for the settling period. Any other reading restarts the period.
bool GoatSingleAccountReady(string &b51_why)
  {
   int b51_state=GoatSingleAccountState(b51_why);
   if(GoatSingleTesterContext()) return true;
   if(b51_state!=GOAT_ACCOUNT_DEMO_OK) {g_GoatSingleDemoSinceMs=0; return false;}
   ulong b51_now=GetTickCount64();
   long  b51_login=AccountInfoInteger(ACCOUNT_LOGIN);
   if(g_GoatSingleDemoSinceMs==0 || g_GoatSingleDemoLogin!=b51_login) {g_GoatSingleDemoSinceMs=b51_now; g_GoatSingleDemoLogin=b51_login;}   // this read and the one after the settling must agree
   if(b51_now-g_GoatSingleDemoSinceMs<(ulong)GOAT_SINGLE_ACCOUNT_SETTLE_S*1000)
     {
      b51_why="the account has read as a demo for under "+IntegerToString(GOAT_SINGLE_ACCOUNT_SETTLE_S)+" s";
      return false;
     }
   return true;
  }
// Adoption can send a stop modify, so a single's waits for a demo reading (the settling is for orders and partials).
bool GoatSingleAdoptHeld()
  {
   if(Engine_Mode!=Engine_Single) return false;
   string b51_why="";
   return (GoatSingleAccountState(b51_why)!=GOAT_ACCOUNT_DEMO_OK);
  }
// An adopted single used up its signal episode: the signal must read false before the next one opens.
void GoatSingleAdoptedDisarm(const int b51_dir)
  {
   if(Engine_Mode!=Engine_Single) return;
   g_GoatSingleArmed[Reverse_Seq ? 1-b51_dir : b51_dir]=false;
  }
// From GoatSingleOpen: adopt positions loaded since, on both sides, as Single_Flat_Only and Allow_Opposite_Seq read both. True: do not open.
bool GoatSingleAdoptLate(const int b51_dir)
  {
   bool b51_buy=Seq_Buy.AdoptOpenPositions();
   bool b51_sell=Seq_Sell.AdoptOpenPositions();
   if((Single_Flat_Only || !Allow_Opposite_Seq) && (b51_buy || b51_sell)) return true;
   return (b51_dir==OP_SELL ? b51_sell : b51_buy);
  }
void GoatSingleAccountRemove(const string b51_why)
  {
   g_GoatSingleAccountRemoved=true;
   Alert("The single-trade engine is removing the EA ("+b51_why+"). Open positions keep their broker SL and TP, and nothing manages them until it is attached again.");
   ExpertRemove();
  }
// On every tick and every second. True: the EA is being removed, and the caller must do nothing more (a positively read
// non-demo, or netting on a settled read). A pending account adopts on its first demo reading, and once settled gets what
// OnInit could not trust: alpha's margin-mode check. Opens and partials wait for the settling.
bool GoatSingleAccountWatch()
  {
   static int b51_last=-2;
   if(Engine_Mode!=Engine_Single || !GoatSingleChartTrades()) return false;
   if(g_GoatSingleAccountRemoved) return true;
   if(GoatSingleTesterContext()) return false;
   string b51_why="";
   int    b51_state=GoatSingleAccountState(b51_why);
   if(b51_state!=b51_last)
      Print("Single-trade engine: account state ",IntegerToString(b51_state)," (1 demo, 0 unknown, -1 not demo)",(GoatChartHeadless() ? "" : ": mode="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE))), // B58 headless
            (GoatChartHeadless() ? "" : " login="+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+" balance="+DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)+" allowed="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))), // B58 headless
            " connected=",IntegerToString(TerminalInfoInteger(TERMINAL_CONNECTED))," ",b51_why);
   b51_last=b51_state;
   if(b51_state==GOAT_ACCOUNT_NOT_DEMO) {GoatSingleAccountRemove(b51_why); return true;}
   if(b51_state==GOAT_ACCOUNT_DEMO_OK && g_GoatSingleAccountPending) {Seq_Buy.AdoptOpenPositions(); Seq_Sell.AdoptOpenPositions();}
   if(!GoatSingleAccountReady(b51_why) || !g_GoatSingleAccountPending) return false;
   if(AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING) {GoatSingleAccountRemove("netting is not supported"); return true;}
   g_GoatSingleAccountPending=false;
   Print("Single-trade engine: the account has settled as a demo account.");
   return false;
  }
// B51:end b51-account
// B49b:begin close-failure-log
// F3 (D4; Claude-Mac GOAT-EA#276 P2): a failed live close is never silent, but a closed market or disabled trading must
// not log once per position per second forever (ClosePendingPump retries every second). One Alert on the first failure
// of the run, then at most one line per ticket per minute, with the attempts since its last line. Never in the tester.
ulong    g_goat_close_fail_ticket[16];
datetime g_goat_close_fail_time[16];
int      g_goat_close_fail_count[16];
bool     g_goat_close_fail_alerted=false;
// Codex GOAT-EA#276 P2: a slot is reused only once its ticket's minute has passed, so evicting it never logs early; while
// all 16 hold a ticket inside its minute, any other ticket's failures share one overflow line, also once a minute.
datetime g_goat_close_fail_overflow_time=0;
int      g_goat_close_fail_overflow_count=0;
void GoatCloseFailureLog(const ulong ticket,const uint ret,const string desc)
  {
   if(MQLInfoInteger(MQL_TESTER)) return;
   if(!g_goat_close_fail_alerted)
     {
      g_goat_close_fail_alerted=true;
      Alert("GOAT: a close failed (ticket "+IntegerToString((long)ticket)+", "+IntegerToString((int)ret)+" "+desc+"); the EA retries it (an ended sequence every second, a dashboard close every 5 s) and logs each failing ticket once a minute");
     }
   int slot=-1,spare=-1;
   for(int i=0;i<16 && slot<0;i++)
     {
      if(g_goat_close_fail_ticket[i]==ticket) slot=i;
      else if(spare<0 && (g_goat_close_fail_ticket[i]==0 || TimeCurrent()-g_goat_close_fail_time[i]>=60)) spare=i;
     }
   if(slot<0 && spare<0)
     {
      g_goat_close_fail_overflow_count++;
      if(g_goat_close_fail_overflow_time!=0 && TimeCurrent()-g_goat_close_fail_overflow_time<60) return;
      PrintFormat("Close failed: %d attempt(s) on positions beyond the 16 logged each minute, latest ticket=%I64u ret=%u (%s)",
                  g_goat_close_fail_overflow_count,ticket,ret,desc);
      g_goat_close_fail_overflow_time=TimeCurrent(); g_goat_close_fail_overflow_count=0;
      return;
     }
   if(slot<0) {slot=spare; g_goat_close_fail_ticket[slot]=ticket; g_goat_close_fail_time[slot]=0; g_goat_close_fail_count[slot]=0;}
   g_goat_close_fail_count[slot]++;
   if(g_goat_close_fail_time[slot]!=0 && TimeCurrent()-g_goat_close_fail_time[slot]<60) return;
   PrintFormat("Close failed: ticket=%I64u ret=%u (%s), %d attempt(s) since the last line",ticket,ret,desc,g_goat_close_fail_count[slot]);
   g_goat_close_fail_time[slot]=TimeCurrent(); g_goat_close_fail_count[slot]=0;
  }
// B49b:end close-failure-log
void CloseAllPositions(int OP,int magic=0)
  {
   CTrade m_trade;
   if(Ledger_Mode==Ledger_PositionJoin) m_trade.SetExpertMagicNumber(MAGIC1); // B49a (F2): the EA's closes carry MAGIC1
   //CPositionInfo   m_position;                   // object of CPositionInfo class
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
    //if(PositionGetTicket(i)>0)
    if(m_position.SelectByIndex(i))
    {
   //if(PositionGetString(POSITION_SYMBOL) != _Symbol)                        continue;
     if(m_position.Symbol() != _Symbol)                                       continue;
   //if(PositionGetInteger(POSITION_MAGIC) != magic && magic != 0)            continue;
     if(m_position.Magic() != magic && magic != 0)                            continue;
     if(m_position.PositionType() != OP && OP != OP_BUYSELL)                  continue;
     if(g_GoatNoTickRun) GoatNoTickCloseLog(m_position.Ticket(),OP); // B49b (F4): the no-tick timer's close attempts are logged, once a minute per ticket

     int close_errors_before=closeErrors; // B49b (LAG-A)
     if(!m_trade.PositionClose(m_position.Ticket())) // close a position by the specified symbol
      {closeErrors++; GoatCloseFailureLog(m_position.Ticket(),m_trade.ResultRetcode(),m_trade.ResultRetcodeDescription());} // B49b (F3 D4): a failed live close is logged (throttled), never silent
     if(GoatCloseRejected(m_trade.ResultRetcode(),closeErrors!=close_errors_before,m_position.Ticket(),m_trade.ResultRetcodeDescription())) closeErrors++; // B49b (LAG-A): only the retcode says it was accepted
     if(g_GoatNoTickRun) GoatNoTickRefused(m_trade.ResultRetcode()); // B49b (F4): a market-closed refusal backs the no-tick timer off
     if(g_GoatCloseOwed) GoatCloseOwedRefused(m_trade.ResultRetcode()); // B49b (LAG-A): an owed close's refusal paces its retries
     closed++;
    }
   }
   Pause_Flag=true;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
int FindNumberOfPositions(int OP,int magic=0)
  {
   //CPositionInfo   m_position;                   // object of CPositionInfo class
   int Buys=0,Sells=0;

   for(int i=PositionsTotal()-1; i>=0; i--)
   {
    //if(PositionGetTicket(i)>0)
    if(m_position.SelectByIndex(i))
    {
   //if(PositionGetString(POSITION_SYMBOL) != _Symbol)                        continue;
     if(m_position.Symbol() != _Symbol)                                       continue;
   //if(PositionGetInteger(POSITION_MAGIC) != magic && magic != 0)            continue;
     if(m_position.Magic() != magic && magic != 0)                            continue;

     if(m_position.PositionType() == POSITION_TYPE_BUY)     Buys++;
     if(m_position.PositionType() == POSITION_TYPE_SELL)    Sells++;
    }
   }

   if(OP == OP_BUY)         return Buys;
   if(OP == OP_SELL)        return Sells;
   if(OP == OP_BUYSELL)  return Buys+Sells;
   return Buys+Sells;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
ulong ResolveLivePositionTicket(int OP,int magic,double expectedVolume,string desc,ulong orderTicket,ulong dealTicket)
  {
   if(orderTicket>0 && PositionSelectByTicket(orderTicket))
      return (ulong)PositionGetInteger(POSITION_TICKET);

   if(dealTicket>0 && HistoryDealSelect(dealTicket))
   {
    ulong position_id = (ulong)HistoryDealGetInteger(dealTicket,DEAL_POSITION_ID);
    if(position_id>0 && PositionSelectByTicket(position_id))
       return (ulong)PositionGetInteger(POSITION_TICKET);
   }

   double volTol = SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(volTol<=0.0) volTol = 0.01;

   for(int attempt=0; attempt<10; attempt++)
   {
    ulong bestTicket = 0;
    long  bestTime = -1;
    for(int i=PositionsTotal()-1; i>=0; i--)
    {
     if(!m_position.SelectByIndex(i)) continue;
     if(m_position.Symbol()!=_Symbol) continue;
     if(m_position.Magic()!=magic && magic!=0) continue;
     if(m_position.PositionType()!=OP) continue;

     double posVol = PositionGetDouble(POSITION_VOLUME);
     string posComment = PositionGetString(POSITION_COMMENT);
     bool volMatch = (expectedVolume<=0.0 || MathAbs(posVol-expectedVolume)<=volTol*0.5);
     bool descMatch = (desc!="" && posComment==desc);
     if(!volMatch && !descMatch) continue;

     long posTime = (long)PositionGetInteger(POSITION_TIME);
     if(descMatch) posTime += 1000000000;
     if(posTime>=bestTime)
     {
      bestTime = posTime;
      bestTicket = (ulong)PositionGetInteger(POSITION_TICKET);
     }
    }
    if(bestTicket>0) return bestTicket;
    Sleep(50);
   }

   return orderTicket;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
void CalculateAllPendingOrders(int &count_buy_limits,int &count_sell_limits,int &count_buy_stops,int &count_sell_stops)
  {
   count_buy_limits  = 0;
   count_sell_limits = 0;
   count_buy_stops   = 0;
   count_sell_stops  = 0;
   for(int i=OrdersTotal()-1; i>=0; i--) // returns the number of current orders
      if(m_order.SelectByIndex(i))     // selects the pending order by index for further access to its properties
         //if(m_order.Symbol()==m_symbol.Name() && m_order.Magic()==InpMagic)
        {
         if(m_order.OrderType()==ORDER_TYPE_BUY_LIMIT)
            count_buy_limits++;
         else
            if(m_order.OrderType()==ORDER_TYPE_SELL_LIMIT)
               count_sell_limits++;
            else
               if(m_order.OrderType()==ORDER_TYPE_BUY_STOP)
                  count_buy_stops++;
               else
                  if(m_order.OrderType()==ORDER_TYPE_SELL_STOP)
                     count_sell_stops++;
        }
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49b:begin pre-trade
// F6 (roadmap EX-07 area; anatomy 05): B49a's spread cap is a fixed 9999 points (MaxSP) and its margin check is commented
// out. Max_Spread_Points (when set) tightens MaxSP: the gate is the lower of the two (Claude-Mac GOAT-EA#281: a cap may
// only tighten). Min_Margin_Level_PC (when set) refuses an order whose projected margin level, equity over (current margin
// + this order's OrderCalcMargin), would fall below it, and refuses when that margin cannot be computed; on a broker with
// tiered margin the projection can under-state the margin, since OrderCalcMargin prices the order alone. Both inputs
// default to 0, which is B49a's path exactly. A refusal is logged at most once a minute per kind, and only live (the
// tester's journal stays B49a's); it carries its own LastRetCode (742 spread, 741 margin), for which Add_Level skips its
// per-tick "Failed" line (B52: its code test is inlined there).
datetime g_goat_pretrade_logged[2];   // 0 spread, 1 margin
void GoatPreTradeRefusal(const int kind,const string text)
  {
   if(MQLInfoInteger(MQL_TESTER) || TimeCurrent()-g_goat_pretrade_logged[kind]<60) return;
   g_goat_pretrade_logged[kind]=TimeCurrent();
   Print("GOAT pre-trade: ",text," symbol=",_Symbol);
  }
long GoatSpreadCap(void) {return((Max_Spread_Points>0 && Max_Spread_Points<MaxSP) ? (long)Max_Spread_Points : (long)MaxSP);}
bool GoatSpreadRefused(void)
  {
   long spread=SymbolInfoInteger(Symbol(),SYMBOL_SPREAD);
   if(spread<=GoatSpreadCap()) return false;
   if(Max_Spread_Points>0)
     {
      LastRetCode=742;
      GoatPreTradeRefusal(0,StringFormat("order refused: spread %d > cap %d (Max_Spread_Points %d)",(int)spread,(int)GoatSpreadCap(),Max_Spread_Points));
     }
   return true;
  }
bool GoatMarginLevelRefused(const int op,const double volume)
  {
   if(!(Min_Margin_Level_PC>0.0)) return false;
   double need=0.0,price=(op==POSITION_TYPE_BUY ? SymbolInfoDouble(_Symbol,SYMBOL_ASK) : SymbolInfoDouble(_Symbol,SYMBOL_BID));
   if(!OrderCalcMargin(op==POSITION_TYPE_BUY ? ORDER_TYPE_BUY : ORDER_TYPE_SELL,_Symbol,volume,price,need) || !MathIsValidNumber(need) || need<0.0)
     {
      GoatPreTradeRefusal(1,"order refused: its margin could not be computed (Min_Margin_Level_PC is set)");
      return true;
     }
   double margin=AccountInfoDouble(ACCOUNT_MARGIN)+need;
   if(!(margin>0.0)) return false;
   double level=100.0*AccountInfoDouble(ACCOUNT_EQUITY)/margin;
   if(level>=Min_Margin_Level_PC) return false;
   GoatPreTradeRefusal(1,StringFormat("order refused: margin level after it %.1f%% < Min_Margin_Level_PC %.1f%%",level,Min_Margin_Level_PC));
   return true;
  }
// B49b:end pre-trade
int OpenPosition(int OP,int magic,double lots,double Level_SL,double Size_SL,double Size_TP,string desc,const bool guard_previously_traded)
  {
   g_direction_guard_send_attempted=false;
   g_direction_guard_denied=false;
   //if((100*AccountInfoDouble(ACCOUNT_MARGIN))/AccountInfoDouble(ACCOUNT_EQUITY)>=Max_Margin) {LastRetCode=741; return 0;}
   if(GoatSpreadRefused()) return 0; // B49b (F6): Max_Spread_Points tightens the fixed MaxSP when set
   if(StopOut_Flag) {LastRetCode=740; return 0;}

   int ret=0;
   ulong resolvedPositionTicket=0;
   double SL=0,TP=0;
   Lots_Order=lots;
   double requestedVolume = GetNormalizedLots(Lots_Order);
   static ENUM_ORDER_TYPE_FILLING TypeFillingOpen = -1;//ORDER_FILLING_IOC;

   if(MathAbs(lots)<SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN)) {Lots_Order=LastOpen=LastSL=LastTP=0; LastOrderTicket=0; return 1;} // 0 lots added successfully
   if(GoatMarginLevelRefused(OP,requestedVolume)) {LastRetCode=741; return 0;} // B49b (F6): Min_Margin_Level_PC (741 = "Max Allowed Margin Reached")

   MqlTradeRequest request;   ZeroMemory(request);
   MqlTradeResult  result;    ZeroMemory(result);

   if(OP == POSITION_TYPE_BUY)
   {
    if(!GoatChartHeadless() && ArrowDraw){ // B58 headless
     ArrowCreate(0,IntegerToString(arrows++,3,'U'),0,0,bid,233,ANCHOR_TOP,clrBlue,STYLE_DOT,1,false,false,true,0);
     if(ObjectFind(0,IntegerToString(arrows-99,3,'U')) >= 0) ArrowDelete(0,IntegerToString(arrows-99,3,'U'));}

    if(Level_SL==0) {SL=NormalizeDouble(ask-Size_SL,_Digits); if(SL>ask) {LastRetCode=TRADE_RETCODE_INVALID_STOPS;return 0;} if(SL==ask) SL=0;}
    else             SL=Level_SL;

    double TP=NormalizeDouble(ask+Size_TP,_Digits); if(TP==ask) TP=0;

    request.action = TRADE_ACTION_DEAL;                  // Immediate Deal in
    request.magic = magic;                               // Magic Number
  //request.order = ;                                    // Order ticket
    request.symbol = _Symbol;                            // Symbol
    request.volume = requestedVolume;                    // Requested volume for a deal in lots
    request.price = NormalizeDouble(ask,_Digits);        // Lastest Bid price
  //request.stoplimit = ;                                // StopLimit level of the order
    request.sl = SL;                                     // Stop Loss
    request.tp = TP;                                     // Take Profit
    request.deviation = 5;                               // Maximal possible deviation from the requested price
    request.type = ORDER_TYPE_BUY;                       // Sell order
  //if(TypeFillingOpen==0)  TypeFillingOpen=
    SetTypeFillingBySymbol(Symbol(),TypeFillingOpen);
    FillingCheckAndSet(Symbol(),TypeFillingOpen,request,result);
    request.type_filling = TypeFillingOpen;              // Order execution type
  //request.type_filling = ORDER_FILLING_FOK|ORDER_FILLING_IOC;   // Order execution type
  //request.type_time = ;                                // Order expiration type
  //request.expiration = ;                               // Order expiration time (for the orders of ORDER_TIME_SPECIFIED type)
    request.comment = FastSpeed_Flag?"":desc;
  //request.position = ;                                 // Position ticket
  //request.position_by = ;                              // The ticket of an opposite position

    if(!GoatDirectionGuardBegin(OP,guard_previously_traded)) {g_direction_guard_denied=true;return 0;}
    if(GoatWindowVeto(request))
      {
       // Release the durable reservation as a definite rejection. No broker send or fill.
       GoatDirectionGuardResult(OP,10006,false,guard_previously_traded);
       g_direction_guard_denied=true;
       return 0;
      }
    g_direction_guard_send_attempted=true;
    bool sent = OrderSend(request,result);
    GoatTraceOrderResult(OP,request,result,sent);
    GoatDirectionGuardCaptureOrder(OP,(ulong)result.order);
    if(result.retcode!=10008&&result.retcode!=10009&&result.retcode!=10010) orderErrors++;
    else{
     ret++;
     LastSL=SL; LastTP=TP;
     resolvedPositionTicket=ResolveLivePositionTicket(OP,magic,requestedVolume,desc,(ulong)result.order,(ulong)result.deal);
     LastOrderTicket=(long)resolvedPositionTicket; // B49a: 64-bit ticket
     LastDealTicket=LastBuyTicket=(long)result.deal; // B49a: 64-bit ticket
   //Print(PositionSelectByTicket(LastOrderTicket)+" "+LastOrderTicket+" "+LastDealTicket+" "+PositionGetInteger(POSITION_TICKET)+" "+PositionGetInteger(POSITION_IDENTIFIER));
   //LastTradeTime = tm_cur;
   //TradesInSession++;
   //TradesInDay++;
    }
    LastRetCode=result.retcode;
    orders++;
   }
//-------------------------------------------------------------------------
   if(OP == POSITION_TYPE_SELL)
   {
    if(!GoatChartHeadless() && ArrowDraw){ // B58 headless
     ArrowCreate(0,IntegerToString(arrows++,3,'D'),0,0,ask,234,ANCHOR_BOTTOM,clrRed,STYLE_DOT,1,false,false,true,0);
     if(ObjectFind(0,IntegerToString(arrows-99,3,'D')) >= 0) ArrowDelete(0,IntegerToString(arrows-99,3,'D'));}

    if(Level_SL==0) {SL=NormalizeDouble(bid+Size_SL,_Digits); if(SL<bid) {LastRetCode=TRADE_RETCODE_INVALID_STOPS;return 0;} if(SL==bid) SL=0;}
    else             SL=Level_SL;

    double TP=NormalizeDouble(bid-Size_TP,_Digits); if(TP==bid) TP=0;

    request.action = TRADE_ACTION_DEAL;                  // Immediate Deal in
    request.magic = magic;                               // Magic Number
  //request.order = ;                                    // Order ticket
    request.symbol = _Symbol;                            // Symbol
    request.volume = requestedVolume;                    // Requested volume for a deal in lots
    request.price = NormalizeDouble(bid,_Digits);        // Lastest Bid price
  //request.stoplimit = ;                                // StopLimit level of the order
    request.sl = SL;                                     // Stop Loss
    request.tp = TP;                                     // Take Profit
    request.deviation = 5;                               // Maximal possible deviation from the requested price
    request.type = ORDER_TYPE_SELL;                      // Sell order
  //if(TypeFillingOpen==0)  TypeFillingOpen=
    SetTypeFillingBySymbol(Symbol(),TypeFillingOpen);
    FillingCheckAndSet(Symbol(),TypeFillingOpen,request,result);
    request.type_filling = TypeFillingOpen;              // Order execution type
  //request.type_filling = ORDER_FILLING_FOK|ORDER_FILLING_IOC;   // Order execution type
  //request.type_time = ;                                // Order expiration type
  //request.expiration = ;                               // Order expiration time (for the orders of ORDER_TIME_SPECIFIED type)
    request.comment = FastSpeed_Flag?"":desc;
  //request.position = ;                                 // Position ticket
  //request.position_by = ;                              // The ticket of an opposite position

    if(!GoatDirectionGuardBegin(OP,guard_previously_traded)) {g_direction_guard_denied=true;return 0;}
    if(GoatWindowVeto(request))
      {
       // Release the durable reservation as a definite rejection. No broker send or fill.
       GoatDirectionGuardResult(OP,10006,false,guard_previously_traded);
       g_direction_guard_denied=true;
       return 0;
      }
    g_direction_guard_send_attempted=true;
    bool sent = OrderSend(request,result);
    GoatTraceOrderResult(OP,request,result,sent);
    GoatDirectionGuardCaptureOrder(OP,(ulong)result.order);
    if(result.retcode!=10008&&result.retcode!=10009&&result.retcode!=10010) orderErrors++;
    else{
     ret++;
     LastSL=SL; LastTP=TP;
     resolvedPositionTicket=ResolveLivePositionTicket(OP,magic,requestedVolume,desc,(ulong)result.order,(ulong)result.deal);
     LastOrderTicket=(long)resolvedPositionTicket; // B49a: 64-bit ticket
     LastDealTicket=LastSellTicket=(long)result.deal; // B49a: 64-bit ticket
   //LastTradeTime = tm_cur;
   //TradesInSession++;
   //TradesInDay++;
    }
    LastRetCode=result.retcode;
    orders++;
   }
   // Partial-fill sequence metadata must remain representable by the existing
   // int-ticket lifecycle. Preserve broker evidence, but do not fabricate success.
   if(result.retcode==TRADE_RETCODE_DONE_PARTIAL)
     {
      LastOpen=result.price;
      Lots_Order=result.volume;
      bool mapped=(resolvedPositionTicket>0 && resolvedPositionTicket<=2147483647 &&
                   PositionSelectByTicket(resolvedPositionTicket));
      if(mapped)
        {
         ulong position_id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
         mapped=(PositionGetString(POSITION_SYMBOL)==_Symbol && PositionGetInteger(POSITION_MAGIC)==magic &&
                 PositionGetInteger(POSITION_TYPE)==OP &&
                 ((ulong)result.order==resolvedPositionTicket ||
                  ((ulong)result.deal>0 && HistoryDealSelect((ulong)result.deal) &&
                   (ulong)HistoryDealGetInteger((ulong)result.deal,DEAL_POSITION_ID)==position_id)));
        }
      if(mapped)
        {
         LastOpen=PositionGetDouble(POSITION_PRICE_OPEN);
         Lots_Order=PositionGetDouble(POSITION_VOLUME);
        }
      if(!mapped || LastOpen<=0.0 || Lots_Order<=0.0)
        {
         ret=0;
         GoatDirectionGuardStatus(OP,"Check: partial fill requires manual sequence reconciliation");
        }
     }
   else if(LastOrderTicket>0 && PositionSelectByTicket((ulong)LastOrderTicket))
     {
      LastOpen=PositionGetDouble(POSITION_PRICE_OPEN);
      Lots_Order=PositionGetDouble(POSITION_VOLUME);
     }
   else
      LastOpen=0.0;
   Pause_Flag=true;
   //ObjectSetText("06","- - -",Font_Size,"NULL",clr_Text);
   return ret;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool SetTypeFillingBySymbol(const string symbol,ENUM_ORDER_TYPE_FILLING &m_type_filling)
  {
//--- get possible filling policy types by symbol
   uint filling=(uint)SymbolInfoInteger(symbol,SYMBOL_FILLING_MODE);
   if((filling&SYMBOL_FILLING_FOK)==SYMBOL_FILLING_FOK)
     {
      m_type_filling=ORDER_FILLING_FOK;
      return(true);
     }
   if((filling&SYMBOL_FILLING_IOC)==SYMBOL_FILLING_IOC)
     {
      m_type_filling=ORDER_FILLING_IOC;
      return(true);
     }
//---
   return(false);
  }
//-------------------------------------------------------------------------
bool FillingCheckAndSet(string symbol,ENUM_ORDER_TYPE_FILLING &m_type_filling,MqlTradeRequest &m_request,MqlTradeResult &m_result)
  {
   /*int F_M = (int)SymbolInfoInteger(sym,SYMBOL_FILLING_MODE);
   switch(F_M)
   {
    case SYMBOL_FILLING_FOK: return Filling_M = SYMBOL_FILLING_FOK;   // 1. Fill or Kill
    case SYMBOL_FILLING_IOC: return Filling_M = SYMBOL_FILLING_IOC;   // 2. Immediate or Cancel
    case SYMBOL_FILLING_BOC: return Filling_M = SYMBOL_FILLING_BOC;   // 4. Passive (Book-or-Cancel)
    default:                 return Filling_M = SYMBOL_FILLING_IOC;   // 2. Most Cases
   }*/
//--- get execution mode of orders by symbol
   ENUM_SYMBOL_TRADE_EXECUTION exec=(ENUM_SYMBOL_TRADE_EXECUTION)SymbolInfoInteger(symbol,SYMBOL_TRADE_EXEMODE);
//--- check execution mode
   if(exec==SYMBOL_TRADE_EXECUTION_REQUEST || exec==SYMBOL_TRADE_EXECUTION_INSTANT)
     {
      //--- neccessary filling type will be placed automatically
      return(true);
     }
//--- get possible filling policy types by symbol
   uint filling=(uint)SymbolInfoInteger(symbol,SYMBOL_FILLING_MODE);
//--- check execution mode again
   if(exec==SYMBOL_TRADE_EXECUTION_MARKET)
     {
      //--- for the MARKET execution mode
      //--- analyze order
      if(m_request.action!=TRADE_ACTION_PENDING)
        {
         //--- in case of instant execution order
         //--- if the required filling policy is supported, add it to the request
         if((filling&SYMBOL_FILLING_FOK)==SYMBOL_FILLING_FOK)
           {
            m_type_filling=ORDER_FILLING_FOK;
            m_request.type_filling=m_type_filling;
            return(true);
           }
         if((filling&SYMBOL_FILLING_IOC)==SYMBOL_FILLING_IOC)
           {
            m_type_filling=ORDER_FILLING_IOC;
            m_request.type_filling=m_type_filling;
            return(true);
           }
         //--- wrong filling policy, set error code
         m_result.retcode=TRADE_RETCODE_INVALID_FILL;
         return(false);
        }
      return(true);
     }
//--- EXCHANGE execution mode
   switch(m_type_filling)
     {
      case ORDER_FILLING_FOK:
         //--- analyze order
         if(m_request.action==TRADE_ACTION_PENDING)
           {
            //--- in case of pending order
            //--- add the expiration mode to the request
            if(!ExpirationCheck(symbol,m_request,m_result))
               m_request.type_time=ORDER_TIME_DAY;
            //--- stop order?
            if(m_request.type==ORDER_TYPE_BUY_STOP || m_request.type==ORDER_TYPE_SELL_STOP ||
               m_request.type==ORDER_TYPE_BUY_LIMIT || m_request.type==ORDER_TYPE_SELL_LIMIT)
              {
               //--- in case of stop order
               //--- add the corresponding filling policy to the request
               m_request.type_filling=ORDER_FILLING_RETURN;
               return(true);
              }
           }
         //--- in case of limit order or instant execution order
         //--- if the required filling policy is supported, add it to the request
         if((filling&SYMBOL_FILLING_FOK)==SYMBOL_FILLING_FOK)
           {
            m_request.type_filling=m_type_filling;
            return(true);
           }
         //--- wrong filling policy, set error code
         m_result.retcode=TRADE_RETCODE_INVALID_FILL;
         return(false);
      case ORDER_FILLING_IOC:
         //--- analyze order
         if(m_request.action==TRADE_ACTION_PENDING)
           {
            //--- in case of pending order
            //--- add the expiration mode to the request
            if(!ExpirationCheck(symbol,m_request,m_result))
               m_request.type_time=ORDER_TIME_DAY;
            //--- stop order?
            if(m_request.type==ORDER_TYPE_BUY_STOP || m_request.type==ORDER_TYPE_SELL_STOP ||
               m_request.type==ORDER_TYPE_BUY_LIMIT || m_request.type==ORDER_TYPE_SELL_LIMIT)
              {
               //--- in case of stop order
               //--- add the corresponding filling policy to the request
               m_request.type_filling=ORDER_FILLING_RETURN;
               return(true);
              }
           }
         //--- in case of limit order or instant execution order
         //--- if the required filling policy is supported, add it to the request
         if((filling&SYMBOL_FILLING_IOC)==SYMBOL_FILLING_IOC)
           {
            m_request.type_filling=m_type_filling;
            return(true);
           }
         //--- wrong filling policy, set error code
         m_result.retcode=TRADE_RETCODE_INVALID_FILL;
         return(false);
      case ORDER_FILLING_RETURN:
         //--- add filling policy to the request
         m_request.type_filling=m_type_filling;
         return(true);
     }
//--- unknown execution mode, set error code
   m_result.retcode=TRADE_RETCODE_ERROR;
   return(false);
  }
//+------------------------------------------------------------------+
//| Check expiration type of pending order                           |
//-------------------------------------------------------------------------
bool ExpirationCheck(const string symbol,MqlTradeRequest &m_request,MqlTradeResult &m_result)
  {
//--- check symbol
   string symbol_name=(symbol==NULL) ? _Symbol : symbol;
//--- get flags
   long tmp_long;
   int  flags=0;
   if(SymbolInfoInteger(symbol_name,SYMBOL_EXPIRATION_MODE,tmp_long))
      flags=(int)tmp_long;
//--- check type
   switch(m_request.type_time)
     {
      case ORDER_TIME_GTC:
         if((flags&SYMBOL_EXPIRATION_GTC)!=0)
            return(true);
         break;
      case ORDER_TIME_DAY:
         if((flags&SYMBOL_EXPIRATION_DAY)!=0)
            return(true);
         break;
      case ORDER_TIME_SPECIFIED:
         if((flags&SYMBOL_EXPIRATION_SPECIFIED)!=0)
            return(true);
         break;
      case ORDER_TIME_SPECIFIED_DAY:
         if((flags&SYMBOL_EXPIRATION_SPECIFIED_DAY)!=0)
            return(true);
         break;
      default:
         Print(__FUNCTION__+": Unknown expiration type");
     }
//--- failed
   return(false);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49b:begin step-volume
// B49b (F7 EX-05/R9): the order volume on the broker's own grid. B49a rounds it to multiples of VOLUME_MIN (with min 0.10
// and step 0.01, 0.15 becomes 0.20, above the risk-solved size) and never clamps it to VOLUME_MAX (a delayed-lot sum can
// exceed it: a 10014 refusal). Under Fix_MoneyVolume: rounded DOWN to VOLUME_STEP (a risk-solved lot never rounds up past
// its risk; Claude-Mac GOAT-EA#270), then clamped to VOLUME_MIN..VOLUME_MAX, sign kept. A size below VOLUME_MIN never reaches here as an order (OpenPosition's zero-lot branch).
double GoatStepNormalizedLots(double size)
  {
   double vmin=SymbolInfoDouble(Symbol(),SYMBOL_VOLUME_MIN),vmax=SymbolInfoDouble(Symbol(),SYMBOL_VOLUME_MAX);
   double step=SymbolInfoDouble(Symbol(),SYMBOL_VOLUME_STEP);
   if(!(step>0.0)) step=vmin;
   if(!(step>0.0)) return size;
   double sign=(size<0.0) ? -1.0 : 1.0;
   double v=MathFloor(MathAbs(size)/step+1e-9)*step;   // floor; the 1e-9 keeps 0.13/0.01=12.999... at 13 steps
   if(vmin>0.0 && v<vmin) v=(MathAbs(size)>=vmin) ? vmin : 0.0;   // never raises a size that was below the minimum
   if(vmax>0.0 && v>vmax) v=vmax;
   return sign*NormalizeDouble(v,8);
  }
// B49b:end step-volume
double GetNormalizedLots(double size)
  {
   if(Fix_MoneyVolume==GoatFix_On) return GoatStepNormalizedLots(size); // B49b (F7 EX-05/R9)
   size /= SymbolInfoDouble(Symbol(),SYMBOL_VOLUME_MIN);
   size = MathRound(size);
   return size*SymbolInfoDouble(Symbol(),SYMBOL_VOLUME_MIN);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
//double GetOrderLots(int OP,double Size_SL,int magic=0)
//  {
//        if(Mode_Lots == FixedLots)     return Lots_Order = Lots;
//   else if(Mode_Lots == ScaledLots)    return Lots_Order = Lots*AccountInfoDouble(ACCOUNT_EQUITY)/1000;
//   //if(Size_SL==0) {Print("Failure: Lot Sizing method is SL dependent but SL is set to zero"); ExpertRemove();}
//   else if(Mode_Lots == PercentageRisk)return (Risk*0.01*AccountInfoDouble(ACCOUNT_EQUITY))/((Size_SL/_Point)*SymbolInfoDouble(Symbol(),SYMBOL_TRADE_TICK_VALUE));
//   else if(Mode_Lots == FixedRisk)     return (Risk)/((Size_SL/_Point)*SymbolInfoDouble(Symbol(),SYMBOL_TRADE_TICK_VALUE));
//   return Lots_Order;
//  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B49a:begin atr-ready
// B49a (F1-lite; Claude-Mac GOAT-EA#266): GetSize never indexes an empty ATR_Buf. An adopted basket is active from
// OnInit, and OnInit's own first tick can reach GetSize before the ATR indicator is ready (CopyBuffer fails, the buffer
// stays empty). The sizes that read ATR_Buf[0] answer GOAT_ATR_UNAVAILABLE instead, logged once until it fills: a grid
// compare against it never adds, and a start refuses (SEQUENCE::SizesUnavailable). B47 indexed the empty array here
// (array out of range: MT5 removes the EA), so a B47 run that did not crash never reaches this branch.
bool g_goat_atr_unavailable_logged=false;
bool GoatSizeNeedsAtr(const int type)
  {
   if(type==GRID)       return !(Grid_Size>0);
   if(type==GRID_MIN)   return !(Grid_Min_>0);
   if(type==GRID_MAX)   return !(Grid_Max_>0);
   if(type==GRID_VALID) return (Grid_Exponent<=0.0) ? GoatSizeNeedsAtr(GRID) : (GoatSizeNeedsAtr(GRID_MIN) || GoatSizeNeedsAtr(GRID_MAX));
   if(type==LOCK)       return LP_Size_<0;
   if(type==OP_TP)      return TP_Pips_<0;
   if(type==OP_SL)      return SL_Pips_<0;
   if(type==TSL)        return TSL_Size_<0;
   return false;
  }
double GoatAtrUnavailable(const int type)
  {
   if(!g_goat_atr_unavailable_logged)
     {
      g_goat_atr_unavailable_logged=true;
      Print("GOAT sizes: atr_unavailable type=",IntegerToString(type)," symbol=",_Symbol," err=",IntegerToString(GetLastError()),
            " (the ATR indicator is not ready: no add and no start on an ATR size until it is; closes, stops and MLPS continue)");
     }
   return GOAT_ATR_UNAVAILABLE;
  }
// B49a:end atr-ready
double GetSize(int type,int level_count=0,double grid_size=0)
  {
   if(Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0)
   {
    static double LastATRBid,LastATRAsk;
    if(((bid!=LastATRBid || ask!=LastATRAsk) && !Seq_Buy.Active && !Seq_Sell.Active) || ArraySize(ATR_Buf)==0) // B49a (F1-lite): an adopted basket is active from OnInit, before any refresh filled ATR_Buf (Claude-Mac GOAT-EA#266 P1-a)
    {/*
      int bc = BarsCalculated(ATR_MA_handle);
      bool need_fix = (bc<=0 || !MathIsValidNumber(ATR_Buf[0]) || ATR_Buf[0]==0.0);
      if(need_fix)
      {
         ChartRedraw(0);                         // force redraw (nudge calc)
         MqlTick tk; SymbolInfoTick(_Symbol, tk); // refresh tick snapshot
         double tmp[1] = {0.0};
         if(CopyBuffer(ATR_MA_handle, 0, 0, 1, tmp)!=1 || !MathIsValidNumber(tmp[0]) || tmp[0]==0.0)
         {
            IndicatorRelease(ATR_MA_handle);
            ATR_MA_handle = iATR(_Symbol, _Period, ATR_Period);
            uint t0 = GetTickCount();
            while(BarsCalculated(ATR_MA_handle)<=0 && (GetTickCount()-t0)<250) ChartRedraw(0);
            if(CopyBuffer(ATR_MA_handle, 0, 0, 1, tmp)==1 && MathIsValidNumber(tmp[0]) && tmp[0]!=0.0) ATR_Buf[0] = tmp[0];
         }
         else {ATR_Buf[0] = tmp[0];}
      }*/
     CopyBuffer(ATR_MA_handle,0,1,1,ATR_Buf); if(ArraySize(ATR_Buf)>0) ATR_Pips = NormalizeDouble(ATR_Buf[0]/(_Point*10.0),1); // B49a (F1-lite): never index an empty ATR_Buf
     if(!FastSpeed_Flag) SetEdit(PanelDialog.m_edit_Det6_2,DoubleToString(ATR_Pips,1));
     CopyBuffer(ATR_MA_handle,0,0,1,ATR_Buf); if(ArraySize(ATR_Buf)>0) ATR_Pips = NormalizeDouble(ATR_Buf[0]/(_Point*10),1); // B49a (F1-lite): never index an empty ATR_Buf
     LastATRBid=bid; LastATRAsk=ask;
    }
   }
   if(ArraySize(ATR_Buf)==0) {if(GoatSizeNeedsAtr(type)) return GoatAtrUnavailable(type);} else g_goat_atr_unavailable_logged=false; // B49a (F1-lite): Claude-Mac GOAT-EA#266
   if(type==GRID)
   {
    if(Grid_Size>0)        return  Grid_Size*10*Point();//*(MathPow(Grid_Exponent,StepCount-1));
    else                   return -Grid_Size*ATR_Buf[0];//ATR_Pips*10*Point();//*(MathPow(Grid_Exponent,StepCount-1));
   }
   if(type==GRID_MIN)
   {
    if(Grid_Min_>0)        return  Grid_Min_*10*Point();
    else                   return -Grid_Min_*ATR_Buf[0];
   }
   if(type==GRID_MAX)
   {
    if(Grid_Max_>0)        return  Grid_Max_*10*Point();
    else                   return -Grid_Max_*ATR_Buf[0];
   }
   if(type==GRID_VALID)
   {
      const int N = (Max_Seq_Trades>0) ? Max_Seq_Trades : 1;
      double w2=(double)level_count/(double)N, w1=1.0-w2;
      // convert exponents → frequencies, blend, then invert
      if(Grid_Exponent <= 0.0) return GetSize(GRID);        // fallback
      double f_eff = w1*(1.0/Grid_Exponent) + w2*(1.0/(Grid_Exponent*Grid_Factor));
      if(f_eff <= 1e-12 && f_eff >= -1e-12) f_eff = (f_eff<0 ? -1e-12 : 1e-12); // chatGPT recommended check
      double g_eff = 1.0 / f_eff;
    //double size  = grid_size*MathPow(Grid_Exponent,level_count-1);
      double size  = grid_size * MathPow(g_eff,level_count-1);
      size = MathMax(size,GetSize(GRID_MIN));
      size = MathMin(size,GetSize(GRID_MAX));
      return size;
   }
   if(type==LOCK)
   {
         if(LP_Size_>0)    return  LP_Size_*10*Point();
    else if(LP_Size_==0)   return  0;
    else                   return -LP_Size_*ATR_Buf[0];
   }
   if(type==OP_TP)
   {
         if(TP_Pips_>0)    return  TP_Pips_*10*Point();
    else if(TP_Pips_==0)   return  0;
    else                   return -TP_Pips_*ATR_Buf[0];
   }
   if(type==OP_SL)
   {
         if(SL_Pips_>0)    return  SL_Pips_*10*Point();
    else if(SL_Pips_==0)   return  0;
    else                   return -SL_Pips_*ATR_Buf[0];
   }
   if(type==TSL)
   {
         if(TSL_Size_>0)   return  TSL_Size_*10*Point();
    else if(TSL_Size_==0)  return  0;
    else                   return -TSL_Size_*ATR_Buf[0];
   }
   return 0;
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B50:begin b50-exits
// B50 (A3; docs/b50/B50_ALPHA_DESIGN.md section 3): the single's two exits. Each closes through the sequence's own
// CloseSequencePositions, so the ledger, the restart record and the trace end as they do for every other exit.
// GoatSignalAll(op): the combined entry signal for direction op, the same six terms as SignalEntryTrigger's, copied
// verbatim (scripts/test_b50_exits.cjs asserts the text matches the entry conditions, so the two cannot drift).
bool GoatSignalAll(const int op)
  {
   if(op==OP_BUY)
      return(  ( RSI_Mode==RSI_Disabled  || RSI_Sig==OP_BUY)
            && ( EMA_Mode==Trade_Disabled|| EMA_Sig==OP_BUY|| EMA_Sig==OP_BUYSELL)
            && ( ADX_Mode==Trade_Disabled|| ADX_Sig==OP_BUY|| ADX_Sig==OP_BUYSELL)
            && (  BB_Mode==BB_Disabled   ||  BB_Sig==OP_BUY||  BB_Sig==OP_BUYSELL)
            && (MACD_Mode==Trade_Disabled||MACD_Sig==OP_BUY||MACD_Sig==OP_BUYSELL)
            && (RSI2_Mode==RSI_Disabled  ||RSI2_Sig==OP_BUY||RSI2_Sig==OP_BUYSELL) // B54: the term below closes the condition
            && ( BRK_Mode==BRK_Disabled  || BRK_Sig==OP_BUY) // B54 (spec 5): in lockstep with SignalEntryTrigger
            && ( ORB_Mode==ORB_Disabled  || ORB_Sig==OP_BUY)); // B54 (spec 5): entry B's term, likewise
   if(op==OP_SELL)
      return(  ( RSI_Mode==RSI_Disabled  || RSI_Sig==OP_SELL)
            && ( EMA_Mode==Trade_Disabled|| EMA_Sig==OP_SELL|| EMA_Sig==OP_BUYSELL)
            && ( ADX_Mode==Trade_Disabled|| ADX_Sig==OP_SELL|| ADX_Sig==OP_BUYSELL)
            && (  BB_Mode==BB_Disabled   ||  BB_Sig==OP_SELL||  BB_Sig==OP_BUYSELL)
            && (MACD_Mode==Trade_Disabled||MACD_Sig==OP_SELL||MACD_Sig==OP_BUYSELL)
            && (RSI2_Mode==RSI_Disabled  ||RSI2_Sig==OP_SELL||RSI2_Sig==OP_BUYSELL) // B54: the term below closes the condition
            && ( BRK_Mode==BRK_Disabled  || BRK_Sig==OP_SELL) // B54 (spec 5): in lockstep with SignalEntryTrigger
            && ( ORB_Mode==ORB_Disabled  || ORB_Sig==OP_SELL)); // B54 (spec 5): entry B's term, likewise
   return false;
  }
// GoatSingleSignalExits(checked): the single's opposite-signal exit on the signal cadence, before the entry check, in
// or out of session (ruling 5); it refreshes the signals first when checked is false, and then sets it. A single exits
// when the signal that opens the other side reads true AND its own signal reads false, so a range mode, where both read
// true, never exits. Under Reverse_Seq a buy opens on the sell signal, so the two are swapped.
void GoatSingleSignalExits(bool &checked)
  {
   if(Engine_Mode!=Engine_Single || !Single_Exit_Opposite) return;
   if(!Seq_Buy.Traded && !Seq_Sell.Traded) return; // no single open: nothing to exit, and no extra signal refresh
   if(!checked)
     {
      if(Sequence_Pause_Close || Sequence_Pause_News) UpdateRSI(Shift_Sig); // paused, the tick skipped the RSI refresh
      UpdateCurrentSignals(Shift_Sig);
      checked=true;
     }
   bool b50_rev=Reverse_Seq;
   bool b50_long =(b50_rev ? GoatSignalAll(OP_SELL) : GoatSignalAll(OP_BUY));  // the signal that opens a buy
   bool b50_short=(b50_rev ? GoatSignalAll(OP_BUY)  : GoatSignalAll(OP_SELL)); // the signal that opens a sell
// B51:begin b51-exit
   // B51 (beta-1a, review of GOAT-EA#286 P1-2): a random single exits against the signal of the episode that opened it,
   // not against its side, so it exits exactly when alpha's single of that episode would.
   if(Random_Direction)
     {
      if(Seq_Buy.Traded  && GoatSignalAll(1-g_GoatRandomSignal[OP_BUY])  && !GoatSignalAll(g_GoatRandomSignal[OP_BUY]))  Seq_Buy.CloseSequencePositions("Single Exit: opposite signal");
      if(Seq_Sell.Traded && GoatSignalAll(1-g_GoatRandomSignal[OP_SELL]) && !GoatSignalAll(g_GoatRandomSignal[OP_SELL])) Seq_Sell.CloseSequencePositions("Single Exit: opposite signal");
      return;
     }
// B51:end b51-exit
   if(Seq_Buy.Traded  && b50_short && !b50_long)  Seq_Buy.CloseSequencePositions("Single Exit: opposite signal");
   if(Seq_Sell.Traded && b50_long  && !b50_short) Seq_Sell.CloseSequencePositions("Single Exit: opposite signal");
  }
// GoatSingleTimeStop(): on each new bar of Single_Time_Stop_TF, a single whose entry bar is Single_Time_Stop_Bars or
// more bars back is due. The entry time is the position's own POSITION_TIME (TradeLevels[0].ticket), so the count
// survives a restart. A due single is closed on every tick until it is (a failed close is retried at once, not a bar
// later). An unknown bar count (iBarShift -1, cold history) never closes: the single keeps its stop, the EA logs it
// once, and the count is retried every tick until it is known. Both marks end with the position.
void GoatSingleTimeStop()
  {
   if(Engine_Mode!=Engine_Single || Single_Time_Stop_Bars<=0) return;
   static INTERVAL b50_TimeStop_Sample;
   static long b50_due_buy=0,b50_due_sell=0;         // the ticket whose time stop is due (closed every tick until it is)
   static long b50_unknown_buy=0,b50_unknown_sell=0; // the ticket whose bar count is unknown (retried every tick)
   ENUM_TIMEFRAMES b50_tf=TF2TF(Single_Time_Stop_TF);
   bool b50_newbar=b50_TimeStop_Sample.CheckTF(b50_tf);
   if(!b50_newbar && b50_due_buy==0 && b50_due_sell==0 && b50_unknown_buy==0 && b50_unknown_sell==0) return;
   long b50_tk_buy=0;
   if(Seq_Buy.Traded && ArraySize(Seq_Buy.TradeLevels)>0 && PositionSelectByTicket((ulong)Seq_Buy.TradeLevels[0].ticket)) b50_tk_buy=Seq_Buy.TradeLevels[0].ticket;
   if(b50_due_buy!=b50_tk_buy)     b50_due_buy=0;     // the position ended (or another one runs): its marks end with it
   if(b50_unknown_buy!=b50_tk_buy) b50_unknown_buy=0;
   if(b50_tk_buy!=0 && b50_due_buy==0 && (b50_newbar || b50_unknown_buy==b50_tk_buy))
     {
      datetime b50_entry=(datetime)PositionGetInteger(POSITION_TIME);
      int b50_bars=iBarShift(_Symbol,b50_tf,b50_entry,false);
      if(b50_bars<0)
        {
         if(b50_unknown_buy!=b50_tk_buy) Print(Seq_Buy.Desc,": time stop: no bar for the entry time ",TimeToString(b50_entry),"; the single keeps its stop, and the count is retried every tick.");
         b50_unknown_buy=b50_tk_buy;
        }
      else
        {
         b50_unknown_buy=0;
         if(b50_bars>=Single_Time_Stop_Bars) b50_due_buy=b50_tk_buy;
        }
     }
   if(b50_tk_buy!=0 && b50_due_buy==b50_tk_buy) Seq_Buy.CloseSequencePositions("Single Exit: time stop");
   long b50_tk_sell=0;
   if(Seq_Sell.Traded && ArraySize(Seq_Sell.TradeLevels)>0 && PositionSelectByTicket((ulong)Seq_Sell.TradeLevels[0].ticket)) b50_tk_sell=Seq_Sell.TradeLevels[0].ticket;
   if(b50_due_sell!=b50_tk_sell)     b50_due_sell=0;     // the position ended (or another one runs): its marks end with it
   if(b50_unknown_sell!=b50_tk_sell) b50_unknown_sell=0;
   if(b50_tk_sell!=0 && b50_due_sell==0 && (b50_newbar || b50_unknown_sell==b50_tk_sell))
     {
      datetime b50_entry=(datetime)PositionGetInteger(POSITION_TIME);
      int b50_bars=iBarShift(_Symbol,b50_tf,b50_entry,false);
      if(b50_bars<0)
        {
         if(b50_unknown_sell!=b50_tk_sell) Print(Seq_Sell.Desc,": time stop: no bar for the entry time ",TimeToString(b50_entry),"; the single keeps its stop, and the count is retried every tick.");
         b50_unknown_sell=b50_tk_sell;
        }
      else
        {
         b50_unknown_sell=0;
         if(b50_bars>=Single_Time_Stop_Bars) b50_due_sell=b50_tk_sell;
        }
     }
   if(b50_tk_sell!=0 && b50_due_sell==b50_tk_sell) Seq_Sell.CloseSequencePositions("Single Exit: time stop");
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B50:end b50-exits
void PrintTradeStatus(int k,int buys,int sells,double PL_Buy,double PL_Sell)
  {
     if(Seq_Buy_Virtual.Active)
     {
      SetEdit(PanelDialog.m_edit_Buy1_2,"Active (Virtual)");
      SetEdit(PanelDialog.m_edit_Buy2_1,"Virtual Positions"); SetEdit(PanelDialog.m_edit_Buy2_2,(string)Seq_Buy_Virtual.Level_Count+"/"+(string)Delay_Trade);
      SetEdit(PanelDialog.m_edit_Buy3_1," ");                 SetEdit(PanelDialog.m_edit_Buy3_2," ");
     }
     else if(Seq_Buy.Active)
     {
      SetEdit(PanelDialog.m_edit_Buy1_2,(Seq_Buy.Traded)?"Active":"Active (Delayed)");
      SetEdit(PanelDialog.m_edit_Buy2_1,(Seq_Buy.Traded)?"Open Positions":"Delayed Positions");
      SetEdit(PanelDialog.m_edit_Buy2_2,(Seq_Buy.Traded)?(string)buys+"/"+(string)(Seq_Buy.Level_Count-Delay_Trade_Live):(string)Seq_Buy.Level_Count+"/"+(string)Delay_Trade_Live);
      SetEdit(PanelDialog.m_edit_Buy3_1,"Open P/L");          SetEdit(PanelDialog.m_edit_Buy3_2,DoubleToString(PL_Buy,1));
     }
     else if(Buy_EN)
     {
      SetEdit(PanelDialog.m_edit_Buy1_2,"Enabled");
      SetEdit(PanelDialog.m_edit_Buy2_1,Active?"Searching for signal...":"Waiting...");   SetEdit(PanelDialog.m_edit_Buy2_2," ");
      SetEdit(PanelDialog.m_edit_Buy3_1," ");                                             SetEdit(PanelDialog.m_edit_Buy3_2," ");
     }
//-------------------------------------------------------------------------
     if(Seq_Sell_Virtual.Active)
     {
      SetEdit(PanelDialog.m_edit_Sell1_2,"Active (Virtual)");
      SetEdit(PanelDialog.m_edit_Sell2_1,"Virtual Positions"); SetEdit(PanelDialog.m_edit_Sell2_2,(string)Seq_Sell_Virtual.Level_Count+"/"+(string)Delay_Trade);
      SetEdit(PanelDialog.m_edit_Sell3_1," ");                 SetEdit(PanelDialog.m_edit_Sell3_2," ");
     }
     else if(Seq_Sell.Active)
     {
      SetEdit(PanelDialog.m_edit_Sell1_2,(Seq_Sell.Traded)?"Active":"Active (Delayed)");
      SetEdit(PanelDialog.m_edit_Sell2_1,(Seq_Sell.Traded)?"Open Positions":"Delayed Positions");
      SetEdit(PanelDialog.m_edit_Sell2_2,(Seq_Sell.Traded)?(string)sells+"/"+(string)(Seq_Sell.Level_Count-Delay_Trade_Live):(string)Seq_Sell.Level_Count+"/"+(string)Delay_Trade_Live);
      SetEdit(PanelDialog.m_edit_Sell3_1,"Open P/L");          SetEdit(PanelDialog.m_edit_Sell3_2,DoubleToString(PL_Sell,1));
     }
     else if(Sell_EN)
     {
      SetEdit(PanelDialog.m_edit_Sell1_2,"Enabled");
      SetEdit(PanelDialog.m_edit_Sell2_1,Active?"Searching for signal...":"Waiting...");  SetEdit(PanelDialog.m_edit_Sell2_2," ");
      SetEdit(PanelDialog.m_edit_Sell3_1," ");                                            SetEdit(PanelDialog.m_edit_Sell3_2," ");
     }
//-------------------------------------------------------------------------
   SetEdit(PanelDialog.m_edit_Det1_1,"Current Time");       SetEdit(PanelDialog.m_edit_Det1_2,((stm_cur.hour<10)?("0"+(string)stm_cur.hour):(string)stm_cur.hour)+":"
                                                                     +((stm_cur.min<10) ?("0"+(string)stm_cur.min) :(string)stm_cur.min)+":"
                                                                     +((stm_cur.sec<10) ?("0"+(string)stm_cur.sec) :(string)stm_cur.sec)     );
   int x = MathMax(0,stm_cur.day_of_week-1);
   string times=IntegerToString(Hour_Start[x],2,'0')+":"+IntegerToString(Minute_Start[x],2,'0')+"-"+IntegerToString(Hour_End[x],2,'0')+":"+IntegerToString(Minute_End[x],2,'0');
   SetEdit(PanelDialog.m_edit_Det2_1,"Today's Schedule");   SetEdit(PanelDialog.m_edit_Det2_2,times);

   if(Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0)
   SetEdit(PanelDialog.m_edit_Det6_1,"ATR pips");
   //if(MQLInfoInteger(MQL_OPTIMIZATION)) return;
   //if(MQLInfoInteger(MQL_TESTER) && !MQLInfoInteger(MQL_VISUAL_MODE)) return;
   /*
   ObjectSetText("01","Sp="+(string)SymbolInfoInteger(Symbol(),SYMBOL_SPREAD)+" | "
                           +((stm_cur.hour<10)?("0"+(string)stm_cur.hour):(string)stm_cur.hour)+":"
                           +((stm_cur.min<10) ?("0"+(string)stm_cur.min) :(string)stm_cur.min)+":"
                           +((stm_cur.sec<10) ?("0"+(string)stm_cur.sec) :(string)stm_cur.sec)                                ,Font_Size_Header,"NULL",clrOlive);
   ObjectSetText("02","Orders="       +(string)(orders-orderErrors)          +"/"+(string)orders
                     +" TPs="         +(string)(TPmodifieds-TPmodifyErrors)  +"/"+(string)TPmodifieds
                     +" TSLs="        +(string)(TSLmodifieds-TSLmodifyErrors)+"/"+(string)TSLmodifieds
                     +" Closed="      +(string)(closed-closeErrors)          +"/"+(string)closed                              ,Font_Size,"NULL",clr_Text);
 //ObjectSetText("03","Triggers="+(string)(Triggers-TriggerDiscarded)+"/"+(string)Triggers
 //                 +" Signals=" +(string)(Signals-SignalDiscarded)  +"/"+(string)Signals                                     ,Font_Size,"NULL",clr_Text);
   ObjectSetText("03","Equity="+DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY),1)
                    +" Margin="+DoubleToString(100*AccountInfoDouble(ACCOUNT_MARGIN)/AccountInfoDouble(ACCOUNT_EQUITY),1)+"%",Font_Size,"NULL",clr_Text);
   if(SymbolInfoInteger(Symbol(),SYMBOL_SPREAD)>GoatSpreadCap())  ObjectSetText("05","Spread Filter Active, Sp="  +(string)SymbolInfoInteger(Symbol(),SYMBOL_SPREAD),Font_Size,"NULL",clrMagenta); // B49b (F6): the effective cap, as the gate
   else                                                  ObjectSetText("05","Spread Filter Inactive, Sp="+(string)SymbolInfoInteger(Symbol(),SYMBOL_SPREAD),Font_Size,"NULL",clr_Text);
   if(TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))       ObjectSetText(IntegerToString(TotalText_Trade-3,2,'0'),"Algo Trading ON" ,Font_Size,"NULL",clrGreen);
   else                                                  ObjectSetText(IntegerToString(TotalText_Trade-3,2,'0'),"Algo Trading OFF",Font_Size,"NULL",clrRed);
   if(MQLInfoInteger(MQL_TRADE_ALLOWED))                 ObjectSetText(IntegerToString(TotalText_Trade-4,2,'0'),"EA Allowed"      ,Font_Size,"NULL",clrGreen);
   else                                                  ObjectSetText(IntegerToString(TotalText_Trade-4,2,'0'),"EA not Allowed"  ,Font_Size,"NULL",clrRed);*/
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool chartShowGrid = false;
bool chartShowPeriodSep = true;
bool chartAutoScroll = true;
bool chartShift = true;
bool chartShowAsk = true;
bool chartShowBid = true;
color clr_chart_back=clrBlack,clr_chart_fore=clrWhite,clr_bull=clrLime,clr_bear=clrWhite;

void AllDisplaySettings()
  {
   if(Mode_Operation==Operation_Standard)
   {
    clr_chart_back=C'22,26,37'; clr_bull=C'42,162,154'; clr_bear=C'231,86,83';
    ChartSetInteger(0,CHART_COLOR_CHART_LINE,clrWhite);
    if(!MQLInfoInteger(MQL_VISUAL_MODE))
    ChartSetInteger(0,CHART_COLOR_STOP_LEVEL,clrNONE);
    ChartSetInteger(0,CHART_SHOW_TRADE_LEVELS,0);
    ChartSetInteger(0,CHART_SCALE,0);
   }
   ChartSetInteger(0,CHART_SHOW_GRID      ,chartShowGrid);
   ChartSetInteger(0,CHART_SHOW_PERIOD_SEP,chartShowPeriodSep);
   ChartSetInteger(0,CHART_AUTOSCROLL     ,chartAutoScroll);
 //if(TextCorner==CORNER_RIGHT_LOWER||CORNER_RIGHT_UPPER) chartShift=true;
   ChartSetInteger(0,CHART_SHIFT          ,chartShift);
   ChartSetDouble (0,CHART_SHIFT_SIZE     ,5);
   ChartSetInteger(0,CHART_SHOW_ASK_LINE  ,chartShowAsk);
   ChartSetInteger(0,CHART_SHOW_BID_LINE  ,chartShowBid);

   ChartSetInteger(0,CHART_MODE,CHART_CANDLES);

   ChartSetInteger(0,CHART_COLOR_CHART_UP   ,clr_bull);
   ChartSetInteger(0,CHART_COLOR_CANDLE_BULL,clr_bull);
   ChartSetInteger(0,CHART_COLOR_CHART_DOWN ,clr_bear);
   ChartSetInteger(0,CHART_COLOR_CANDLE_BEAR,clr_bear);

   ChartSetInteger(0,CHART_COLOR_BACKGROUND,clr_chart_back);
   ChartSetInteger(0,CHART_COLOR_FOREGROUND,clr_chart_fore);

   ChartRedraw();
  }
void GUI_BG_Display()
  {
   ChartSetInteger(0,CHART_COLOR_CHART_LINE,clrNONE);
   ChartSetInteger(0,CHART_COLOR_STOP_LEVEL,clrNONE);
   ChartSetInteger(0,CHART_SHOW_TRADE_LEVELS,0);

   ChartSetInteger(0,CHART_SHOW_GRID      ,false);
   ChartSetInteger(0,CHART_SHOW_PERIOD_SEP,false);
   ChartSetInteger(0,CHART_SHOW_ASK_LINE  ,false);
   ChartSetInteger(0,CHART_SHOW_BID_LINE  ,false);
 //ChartSetInteger(0,CHART_MODE,CHART_CANDLES);
   ChartSetInteger(0,CHART_COLOR_CHART_UP   ,clrNONE);
   ChartSetInteger(0,CHART_COLOR_CANDLE_BULL,clrNONE);
   ChartSetInteger(0,CHART_COLOR_CHART_DOWN ,clrNONE);
   ChartSetInteger(0,CHART_COLOR_CANDLE_BEAR,clrNONE);

   ChartSetInteger(0,CHART_COLOR_BACKGROUND,clrBlack);
   ChartSetInteger(0,CHART_COLOR_FOREGROUND,clrWhite);

   ChartRedraw();
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
class CPanelDialog : public CAppDialog
{
//private:
public:
   CRect             m_rect_Minimized;

   CButton           m_button_DB;
   CButton           m_button_Buy_close, m_button_Buy_allow;
   CButton           m_button_Sell_close,m_button_Sell_allow;
   CButton           m_button_Lots_Viewer;

   CEdit             m_edit_Dash_1 ,m_edit_Dash_2;
   CEdit             m_edit_Info_1 ,m_edit_Info_2;
   CEdit             m_edit_Buy1_1 ,m_edit_Buy1_2;
   CEdit             m_edit_Buy2_1 ,m_edit_Buy2_2;
   CEdit             m_edit_Buy3_1 ,m_edit_Buy3_2;
   CEdit             m_edit_Sell1_1,m_edit_Sell1_2;
   CEdit             m_edit_Sell2_1,m_edit_Sell2_2;
   CEdit             m_edit_Sell3_1,m_edit_Sell3_2;
   CEdit             m_edit_Indicators;
   CEdit             m_edit_Ind1_1 ,m_edit_Ind1_2;
   CEdit             m_edit_Ind2_1 ,m_edit_Ind2_2;
   CEdit             m_edit_Ind3_1 ,m_edit_Ind3_2;
   CEdit             m_edit_Ind4_1 ,m_edit_Ind4_2;
   CEdit             m_edit_Ind5_1 ,m_edit_Ind5_2;
   CEdit             m_edit_Ind6_1 ,m_edit_Ind6_2;
   CEdit             m_edit_Ind7_1 ,m_edit_Ind7_2;
   CEdit             m_edit_Ind8_1 ,m_edit_Ind8_2;
   CEdit             m_edit_Ind9_1 ,m_edit_Ind9_2;
   CEdit             m_edit_Details;
   CEdit             m_edit_Det1_1 ,m_edit_Det1_2;
   CEdit             m_edit_Det2_1 ,m_edit_Det2_2;
   CEdit             m_edit_Det3_1 ,m_edit_Det3_2;
   CEdit             m_edit_Det4_1 ,m_edit_Det4_2;
   CEdit             m_edit_Det5_1 ,m_edit_Det5_2;
   CEdit             m_edit_Det6_1 ,m_edit_Det6_2;
   CEdit             m_edit_Det7_1 ,m_edit_Det7_2;
   CEdit             m_edit_Det8_1 ,m_edit_Det8_2;
   CEdit             m_edit_Det9_1 ,m_edit_Det9_2;
   CEdit             m_edit_Bias;      // (used as BIAS header)
   CEdit             m_edit_Bias1;     // (used as BIAS: Current)
   CEdit             m_edit_Bias2;     // (used as BIAS: Last)
   CEdit             m_edit_Bias3;     // spacer
   //--- NEWS section
   CEdit             m_edit_News;      // NEWS header
   CListView         m_list_News;      // 5-row listview
   CEdit             m_edit_New1;      // spacer
   //CButton           m_button1;                       // the button object
   //CButton           m_button2;                       // the button object
   //CBmpButton        m_bmpbutton1;                    // CBmpButton object
   // Layout parameters
   string Key_,EA_Name_,Server_;
   int D_Width,D_Height;//,Font_Size;
   //color clr_CaptionBack,clr_CaptionBorder,clr_ClientBack,clr_ClientBorder,clr_Text;
   CPanelDialog(void) {}
  ~CPanelDialog(void) {/*Typically Destroy is called in OnDeinit*/}
   //--- create
   virtual bool      Create(const long chart,const string name,const int subwin,const int x1,const int y1,const int x2,const int y2);
   void              SetFlags(const string _Key_,const string _EA_Name_,const string _Server_,const int _Font_Size_,const int D_Width_,const int D_Height_)
                     {/*Key_=_Key_; EA_Name_=_EA_Name_; Server_=_Server_; Font_Size=_Font_Size_; D_Width=D_Width_; D_Height=D_Height_;*/}
   //--- chart event handler
   virtual bool      OnEvent(const int id,const long &lparam,const double &dparam,const string &sparam);
   bool              HandleChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam);
   void              OnClickCaption(void)
   {
    //if(m_minimized) ExtDialog.maximizeWindow();
    //else            ExtDialog.minimizeWindow();
   }
   void maximizeWindow(void)   {this.Maximize();}
   void minimizeWindow(void)   {this.Minimize();}
   protected:
   void              SetCaptionClientColors();
   bool              CreateBiEditRow(CEdit &edit1,CEdit &edit2   ,int height,bool readOnly,color cback,color cborder,color ctext,int Fsize,ENUM_FONT font);
   bool              CreateEditRow  (CEdit &edit1                ,int height,bool readOnly,color cback,color cborder,color ctext,int Fsize,ENUM_FONT font);
   bool              CreateButton   (CButton &Button1,string text,int height,int width,int y,bool readOnly,color cback,color cborder,color ctext,int Fsize,ENUM_FONT font);
   //bool            CreateButton2(void);
   //bool            CreateBmpButton1(void);
   //--- handlers of the dependent controls events
   void              OnClickCloseBuy(void);
   void              OnClickCloseSell(void);
   void              OnClickLotsViewer(void);
   void              OnClickBackToDB(void);
   //void            OnClickButton2(void);
   //void            OnClickBmpButton1(void);
   //void            WriteLog(string text,bool print,string Key_,string EA_Name_,string Server_);
   //bool            UpdateBatchQueueAndWriteConfigFile(bool init)
private:
   // Helper creation methods
   //void CreateLabel(CLabel &lbl, const string text, int x, int y, int width=130);
   //void CreateCombo(CComboBox &cmb, const string name, int x, int y, int width=160);
   //void CreateDatePick(CDatePicker &dtp, const string name, int x, int y, int width=160);
   //void CreateEditBox(CEdit &edt, const string name, int x, int y, int width=60, string def="");
   //void CreateButtonCtrl(CButton &btn, const string name, int x, int y, int width, int height, string caption);
   //void CreateListView(CListView &listV, const string name, int x, int y, int width, int height, string caption);
   bool CreateListView(CListView &listV, const string name, int x, int y, int width, int height);
};
//+------------------------------------------------------------------+
EVENT_MAP_BEGIN(CPanelDialog)
   ON_EVENT(ON_CLICK,m_button_Buy_close ,OnClickCloseBuy)
   ON_EVENT(ON_CLICK,m_button_Sell_close,OnClickCloseSell)
   ON_EVENT(ON_CLICK,m_button_Lots_Viewer,OnClickLotsViewer)
   ON_EVENT(ON_CLICK,m_button_DB,OnClickBackToDB)
   //ON_EVENT(ON_CLICK,CaptionObjPanel,OnClickCaption)
   //ON_EVENT(ON_CLICK,m_bmpbutton1,OnClickBmpButton1)
EVENT_MAP_END(CAppDialog)
//+------------------------------------------------------------------+
CPanelDialog PanelDialog;
CEdit CaptionObjPanel;
//+------------------------------------------------------------------+
bool CPanelDialog::HandleChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   // Route compact-panel commands explicitly. Branded canvas objects can alter
   // the order in which MT5 bubbles child-control clicks, so command delivery
   // must not depend on that ordering.
   if(id==CHARTEVENT_OBJECT_CLICK)
     {
      if(sparam==m_button_Buy_close.Name())   { OnClickCloseBuy();   return(true); }
      if(sparam==m_button_Sell_close.Name())  { OnClickCloseSell();  return(true); }
      if(sparam==m_button_Lots_Viewer.Name()) { OnClickLotsViewer(); return(true); }
      if(sparam==m_button_DB.Name())          { OnClickBackToDB();   return(true); }
     }

   ChartEvent(id,lparam,dparam,sparam);
   return(false);
  }
//----------------------------------------------------------------------------------------------------------------------------------------------------
bool CPanelDialog::Create(const long chart,const string name,const int subwin,const int x1,const int y1,const int x2,const int y2)
  {
   if(TimeCurrent()>Expiry && !GoatExpiryManageOnly()) {Alert("This version expired on "+TimeToString(Expiry,TIME_DATE)+". Go to "+URL_Web+" to download the latest version."); ExpertRemove();} // B49b (F1): live, manage-only
   Vertical_Pointer=INDENT_TOP;
   //GlobalVariableSet("CaptionHeight",0.05*D_Height);
   GoatDeploymentPhase("panel_base_begin",chart);
   ResetLastError();
   if(!CAppDialog::Create(chart,name,subwin,x1,y1,x2,y2))
      return GoatPanelCreateFailed("Create","base_dialog",GetLastError());
   GoatDeploymentPhase("panel_base_ready",chart);
   //GlobalVariableDel("CaptionHeight");
   //Caption(Key_+" - Optimization Studio");
   GoatDeploymentPhase("panel_caption_begin",chart);
   SetCaptionClientColors();
   GoatDeploymentPhase("panel_caption_ready",chart);
 //--- create dependent controls
   // Always offer navigation, including children restored before the dashboard.
   if(!CreateBiEditRow(m_edit_Dash_1,m_edit_Dash_2,26,true,GOAT_UI_INFO_BACK,GOAT_UI_SECTION_BORDER,clr_Text,Font_Size,Font_Text)) return false;
   if(!CreateButton(m_button_DB,"Dashboard",22,BUTTON_WIDTH*4,24,true,GOAT_UI_BUTTON_BACK,GOAT_UI_SECTION_BORDER,GOAT_UI_SECTION_TEXT,Font_Size,Font_Text)) return false;
   Vertical_Pointer+=GAP_Y;
   if(!CreateBiEditRow(PanelDialog.m_edit_Info_1 ,m_edit_Info_2 ,24,true,GOAT_UI_INFO_BACK,GOAT_UI_SECTION_BORDER,clr_Text,Font_Size,Font_Text)) return(false); Vertical_Pointer+=GAP_Y;
   if(Buy_EN) {
   if(!CreateBiEditRow(PanelDialog.m_edit_Buy1_1 ,m_edit_Buy1_2 ,22,true,GOAT_UI_BUY_HEADER,clr_Buy,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateButton   (m_button_Buy_close,"Close",18,BUTTON_WIDTH,20,true,GOAT_UI_BUTTON_BACK,clr_Buy,clr_Buy,Font_Size,Font_Text)) return(false);
   if(!CreateBiEditRow(PanelDialog.m_edit_Buy2_1 ,m_edit_Buy2_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateBiEditRow(PanelDialog.m_edit_Buy3_1 ,m_edit_Buy3_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);} //Vertical_Pointer++;
   if(Sell_EN) {
   if(!CreateBiEditRow(PanelDialog.m_edit_Sell1_1,m_edit_Sell1_2,22,true,GOAT_UI_SELL_HEADER,clr_Sell,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateButton   (m_button_Sell_close,"Close",18,BUTTON_WIDTH,20,true,GOAT_UI_BUTTON_BACK,clr_Sell,clr_Sell,Font_Size,Font_Text)) return(false);
   if(!CreateBiEditRow(PanelDialog.m_edit_Sell2_1,m_edit_Sell2_2,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateBiEditRow(PanelDialog.m_edit_Sell3_1,m_edit_Sell3_2,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);} Vertical_Pointer+=GAP_Y;

   if(!CreateEditRow  (PanelDialog.m_edit_Indicators            ,24,true,GOAT_UI_SECTION_BACK,GOAT_UI_SECTION_BORDER,GOAT_UI_SECTION_TEXT,Font_Size+1,Font_SubHeader)) return(false);
   m_edit_Indicators.TextAlign(ALIGN_LEFT);

   if(RSI_Mode!=RSI_Disabled)
  {if(!CreateBiEditRow(PanelDialog.m_edit_Ind1_1 ,m_edit_Ind1_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}
   if(EMA_Mode!=Trade_Disabled)
  {if(!CreateBiEditRow(PanelDialog.m_edit_Ind2_1 ,m_edit_Ind2_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}
   if(ADX_Mode!=Trade_Disabled)
  {if(!CreateBiEditRow(PanelDialog.m_edit_Ind3_1 ,m_edit_Ind3_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}
   if(BB_Mode!=BB_Disabled)
  {if(!CreateBiEditRow(PanelDialog.m_edit_Ind4_1 ,m_edit_Ind4_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}
   if(MACD_Mode!=Trade_Disabled)
  {if(!CreateBiEditRow(PanelDialog.m_edit_Ind5_1 ,m_edit_Ind5_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}
   if(RSI2_Mode!=RSI_Disabled)
  {if(!CreateBiEditRow(PanelDialog.m_edit_Ind6_1 ,m_edit_Ind6_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}

   if(!CreateBiEditRow(PanelDialog.m_edit_Ind7_1 ,m_edit_Ind7_2 ,8,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false); Vertical_Pointer+=GAP_Y;

   if(!CreateEditRow  (PanelDialog.m_edit_Details               ,24,true,GOAT_UI_SECTION_BACK,GOAT_UI_SECTION_BORDER,GOAT_UI_SECTION_TEXT,Font_Size+1,Font_SubHeader)) return(false); Vertical_Pointer++;
   m_edit_Details.TextAlign(ALIGN_LEFT);

   if(!CreateBiEditRow(PanelDialog.m_edit_Det1_1 ,m_edit_Det1_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   //m_edit_Det1_1.TextAlign(ALIGN_CENTER); m_edit_Det1_2.TextAlign(ALIGN_CENTER);
   if(!CreateBiEditRow(PanelDialog.m_edit_Det2_1 ,m_edit_Det2_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   //m_edit_Det2_1.TextAlign(ALIGN_CENTER); m_edit_Det2_2.TextAlign(ALIGN_CENTER);
   if(!CreateBiEditRow(PanelDialog.m_edit_Det3_1 ,m_edit_Det3_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   //m_edit_Det3_1.TextAlign(ALIGN_CENTER); m_edit_Det3_2.TextAlign(ALIGN_CENTER);
   if(!CreateBiEditRow(PanelDialog.m_edit_Det4_1 ,m_edit_Det4_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateBiEditRow(PanelDialog.m_edit_Det5_1 ,m_edit_Det5_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateButton   (m_button_Lots_Viewer,"View",18,BUTTON_WIDTH,20,true,GOAT_UI_BUTTON_BACK,GOAT_UI_SECTION_BORDER,GOAT_UI_SECTION_TEXT,Font_Size,Font_Text)) return(false);
   if(Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0)
   if(!CreateBiEditRow(PanelDialog.m_edit_Det6_1 ,m_edit_Det6_2 ,20,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);
   if(!CreateBiEditRow(PanelDialog.m_edit_Det7_1 ,m_edit_Det7_2 ,8,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);

   if(Mode_Bias!=Bias_Disabled) {                                                                                                                              Vertical_Pointer+=GAP_Y;
   if(!CreateEditRow  (PanelDialog.m_edit_Bias                  ,24,true,GOAT_UI_AI_BACK,GOAT_UI_AI_BORDER,GOAT_UI_AI_TEXT,Font_Size+1,Font_SubHeader)) return(false); Vertical_Pointer++;
   m_edit_Bias.TextAlign(ALIGN_LEFT);
   if(!CreateEditRow  (PanelDialog.m_edit_Bias1                 ,20,true,GOAT_UI_AI_BACK,GOAT_UI_AI_BORDER,GOAT_UI_AI_TEXT,Font_Size,Font_Text)) return(false); m_edit_Bias1.TextAlign(ALIGN_LEFT);
   if(!CreateEditRow  (PanelDialog.m_edit_Bias2                 ,20,true,GOAT_UI_AI_BACK,GOAT_UI_AI_BORDER,GOAT_UI_MUTED_TEXT,Font_Size,Font_Text)) return(false); m_edit_Bias2.TextAlign(ALIGN_LEFT);
   if(!CreateEditRow  (PanelDialog.m_edit_Bias3                 ,8,true,GOAT_UI_AI_BACK,GOAT_UI_AI_BORDER,GOAT_UI_AI_TEXT,Font_Size,Font_Text)) return(false);}

   if(Mode_News!=News_Disabled) {                                                                                                                              Vertical_Pointer+=GAP_Y;
   if(!CreateEditRow  (PanelDialog.m_edit_News                  ,24,true,GOAT_UI_SECTION_BACK,GOAT_UI_SECTION_BORDER,GOAT_UI_SECTION_TEXT,Font_Size+1,Font_SubHeader)) return(false); Vertical_Pointer++;
   m_edit_News.TextAlign(ALIGN_LEFT);
   int list_x      = INDENT_LEFT+1;
   int list_y      = Vertical_Pointer+1;
   int list_w      = (PANEL_WIDTH-10) - INDENT_RIGHT - INDENT_LEFT;
   int list_h      = 3*22 + 2; // 3 visible rows

   if(!CreateListView(PanelDialog.m_list_News,"list_news",list_x,list_y,list_w,list_h))                                                      return(false);    Vertical_Pointer += list_h;
   if(!CreateEditRow (PanelDialog.m_edit_New1                   ,8,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size,Font_Text)) return(false);}

   //if(!CreateBiEditRow(PanelDialog.m_edit_Foot_1 ,m_edit_Foot_2 ,22,true,clr_RowBack,clr_RowBorders,clr_Text,Font_Size+2,Font_Header))       return(false);    //Vertical_Pointer+=3;
   //if(!CreateButton1())                                     return(false);
   //if(!CreateButton2())                                     return(false);
   GoatDeploymentPhase("panel_controls_ready",chart);
   int PANEL_HEIGHT_NEW = CONTROLS_DIALOG_CAPTION_HEIGHT+Vertical_Pointer+6;  // 3+3 pixel border top+bottom

   m_norm_rect.Height(PANEL_HEIGHT_NEW);
 //ExtDialog.Height(Vertical_Pointer);
 //ExtDialog.Move  (INDENT_HORI,CHART_HEIGHT-PANEL_HEIGHT_NEW-INDENT_VERT);
   PanelDialog.Move  (INDENT_HORI,20);
 //m_norm_rect.Move(INDENT_HORI,CHART_HEIGHT-PANEL_HEIGHT_NEW-INDENT_VERT);
   m_norm_rect.Move(INDENT_HORI,20);
   //ExtDialog.minimizeWindow();
   //ExtDialog.maximizeWindow();
   //Comment(ExtDialog.Left()," ",ExtDialog.Top());
   m_min_rect.SetBound(PanelDialog.Left(),
                       PanelDialog.Top(),
                       PanelDialog.Left()+PANEL_WIDTH,
                       //m_min_rect.bottom
                       PanelDialog.Top()+CONTROLS_DIALOG_CAPTION_HEIGHT+4);
   m_min_rect.Width(PANEL_WIDTH);
   PanelDialog.maximizeWindow();
   //Rebound();
   ChartSetInteger(0,CHART_SHOW_ONE_CLICK,false);
   GoatDeploymentPhase("panel_redraw_begin",chart);
   ChartRedraw();
   GoatDeploymentPhase("panel_redraw_ready",chart);
   // Show the dialog
   Show(); Sleep(50);
   PANEL_LOGO.Resize(18);
   GoatDeploymentPhase("panel_logo_begin",chart);
   GOAT_PANEL_LOGO_READY=PANEL_LOGO._CreateCanvas(PanelDialog.Left()+7,PanelDialog.Top()+4,"GOAT_Panel_Logo");
   if(GOAT_PANEL_LOGO_READY)
     {
      ObjectSetInteger(0,"GOAT_Panel_Logo",OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,"GOAT_Panel_Logo",OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,"GOAT_Panel_Logo",OBJPROP_BACK,false);
      ObjectSetInteger(0,"GOAT_Panel_Logo",OBJPROP_ZORDER,1000);
     }
   GoatDeploymentPhase("panel_ready",chart);
   return(true);
  }
//+------------------------------------------------------------------+
void CPanelDialog::SetCaptionClientColors(void)
  {
   string prefix=Name();
   int total=PanelDialog.ControlsTotal();
   for(int i=0;i<total;i++)
   {
    CWnd*obj=PanelDialog.Control(i);
    string name=obj.Name();
    //---
    if(name==prefix+"Caption")
    {
     CEdit *edit=(CEdit*) obj;
     CaptionObjPanel = edit;
     //color clr=(color)GETRGB(XRGB(rand()%255,rand()%255,rand()%255));
     edit.ColorBackground(clr_CaptionBack);
      edit.ColorBorder(clr_CaptionBorder);
      edit.Color(clr_Text);
      edit.Font(GetFontName(Font_Header));
      edit.FontSize(Font_Size+2);
      edit.Text("        GOAT V"+GOAT_VERSION_LABEL+" "+GOAT_BUILD_MARKER);
    }
    //---
    if(name==prefix+"Client")
    {
     CWndClient *wndclient=(CWndClient*) obj;
     //color clr=(color)GETRGB(XRGB(rand()%255,rand()%255,rand()%255));
     wndclient.ColorBackground(clr_ClientBack);
     wndclient.ColorBorder(clr_ClientBorder);
    }
   }
   ChartRedraw();
   return;
  }
//+------------------------------------------------------------------+
string Obj_names[];
bool CPanelDialog::CreateBiEditRow(CEdit &edit1,CEdit &edit2,int height,bool readOnly,color cback,color cborder,color ctext,int Fsize,ENUM_FONT font)
  {
//--- coordinates
   int x1=INDENT_LEFT,                                            y1=Vertical_Pointer;
   int x2=(PANEL_WIDTH-8)/2,                                      y2=Vertical_Pointer=y1+height;

   static int x=0;
   string number=IntegerToString(x,2,'0');      x++;

   GoatDeploymentPhase("panel_control_Create_begin",ChartID(),"edit_L_"+number);
   ResetLastError();
   if(!edit1.Create(0,"edit_L_"+number,0,x1,y1,x2-GAP_X,y2)) return GoatPanelCreateFailed("Create","edit_L_"+number,GetLastError());
   GoatDeploymentPhase("panel_control_Add_begin",ChartID(),edit1.Name());
   ResetLastError();
   if(!Add(edit1)) return GoatPanelCreateFailed("Add",edit1.Name(),GetLastError());

   edit1.ReadOnly(true);edit1.Text(" ");edit1.ColorBackground(cback); edit1.ColorBorder(cborder); edit1.Color(ctext); edit1.Font(GetFontName(font)); edit1.FontSize(Fsize); edit1.TextAlign(ALIGN_LEFT);

   GoatDeploymentPhase("panel_control_Create_begin",ChartID(),"edit_R_"+number);
   ResetLastError();
   if(!edit2.Create(0,"edit_R_"+number,0,x2+GAP_X,y1,x2*2-INDENT_RIGHT,y2)) return GoatPanelCreateFailed("Create","edit_R_"+number,GetLastError());
   GoatDeploymentPhase("panel_control_Add_begin",ChartID(),edit2.Name());
   ResetLastError();
   if(!Add(edit2)) return GoatPanelCreateFailed("Add",edit2.Name(),GetLastError());

   edit2.ReadOnly(true);edit2.Text(" ");edit2.ColorBackground(cback); edit2.ColorBorder(cborder); edit2.Color(ctext); edit2.Font(GetFontName(font)); edit2.FontSize(Fsize); edit2.TextAlign(ALIGN_RIGHT);

   ArrayResize(Obj_names,ArraySize(Obj_names)+1); Obj_names[ArraySize(Obj_names)-1]="edit_L_"+number;
   ArrayResize(Obj_names,ArraySize(Obj_names)+1); Obj_names[ArraySize(Obj_names)-1]="edit_R_"+number;
//--- succeed
   return(true);
  }
//+------------------------------------------------------------------+
bool CPanelDialog::CreateEditRow(CEdit &edit1,int height,bool readOnly,color cback,color cborder,color ctext,int Fsize,ENUM_FONT font)
  {
//--- coordinates
   int x1=INDENT_LEFT,                                            y1=Vertical_Pointer;
   int x2=(PANEL_WIDTH-8),                                        y2=Vertical_Pointer=y1+height;

   static int x=0;
   string number=IntegerToString(x,2,'0');      x++;

   GoatDeploymentPhase("panel_control_Create_begin",ChartID(),"edit_"+number);
   ResetLastError();
   if(!edit1.Create(0,"edit_"+number,0,x1,y1,x2-INDENT_RIGHT,y2)) return GoatPanelCreateFailed("Create","edit_"+number,GetLastError());
   GoatDeploymentPhase("panel_control_Add_begin",ChartID(),edit1.Name());
   ResetLastError();
   if(!Add(edit1)) return GoatPanelCreateFailed("Add",edit1.Name(),GetLastError());

   edit1.ReadOnly(true);edit1.Text(" ");edit1.ColorBackground(cback); edit1.ColorBorder(cborder); edit1.Color(ctext); edit1.Font(GetFontName(font)); edit1.FontSize(Fsize); edit1.TextAlign(ALIGN_CENTER);

   ArrayResize(Obj_names,ArraySize(Obj_names)+1); Obj_names[ArraySize(Obj_names)-1]="edit_"+number;
//--- succeed
   return(true);
  }
//+------------------------------------------------------------------+
bool CPanelDialog::CreateButton(CButton &Button1,string text,int height,int width,int y,bool readOnly,color cback,color cborder,color ctext,int Fsize,ENUM_FONT font)
  {
//--- coordinates
   int x1=(PANEL_WIDTH-8)/2-width/2,                       y1=Vertical_Pointer-y;
   int x2=(PANEL_WIDTH-8)/2+width/2,                       y2=y1+height;

   static int x=0;
   string number=IntegerToString(x,2,'0');      x++;

   GoatDeploymentPhase("panel_control_Create_begin",ChartID(),"Button_"+number);
   ResetLastError();
   if(!Button1.Create(0,"Button_"+number,0,x1,y1,x2,y2)) return GoatPanelCreateFailed("Create","Button_"+number,GetLastError());
   GoatDeploymentPhase("panel_control_Text_begin",ChartID(),"Button_"+number);
   ResetLastError();
   if(!Button1.Text(text)) return GoatPanelCreateFailed("Text","Button_"+number,GetLastError());
   GoatDeploymentPhase("panel_control_Add_begin",ChartID(),"Button_"+number);
   ResetLastError();
   if(!Add(Button1)) return GoatPanelCreateFailed("Add","Button_"+number,GetLastError());
 //button.ReadOnly(true);
 //Button1.BringToTop();
   Button1.ColorBackground(cback); Button1.ColorBorder(cborder); Button1.Color(ctext); Button1.Font(GetFontName(font)); Button1.FontSize(Fsize);
 //Button1.TextAlign(ALIGN_CENTER);
   ArrayResize(Obj_names,ArraySize(Obj_names)+1); Obj_names[ArraySize(Obj_names)-1]="Button_"+number;
//--- succeed
   return(true);
  }
//+------------------------------------------------------------------+
bool CPanelDialog::CreateListView(CListView &listV,const string name,int x,int y,int width,int height)
  {
   int x1=x,            y1=y;
   int x2=x+width,      y2=y+height;

   GoatDeploymentPhase("panel_control_Create_begin",ChartID(),name);
   ResetLastError();
   if(!listV.Create(0,name,0,x1,y1,x2,y2)) return GoatPanelCreateFailed("Create",name,GetLastError());
   GoatDeploymentPhase("panel_control_Add_begin",ChartID(),name);
   ResetLastError();
   if(!Add(listV)) return GoatPanelCreateFailed("Add",name,GetLastError());
   //listV.ColorBackground(clr_RowBack);
   //listV.ColorBorder(clr_RowBorders);
   // IMPORTANT: set text style (otherwise it can look “empty” on dark backgrounds)
   listV.FontSizeFHD(Font_Size);
   listV.ItemHeightFHD(18);
   // show exactly 3 rows (scroll for more)
   //if(!listV.TotalView(3))                                        return(false);
   //listV.Move(x1,y1); // re-apply bounds after TotalView/rows init (fixes “1-row canvas” cases)
   //listV.BringToTop();
   //listV.Show();
   //listV.SetColorMode(true);
   // Do NOT pre-fill blank rows here.
   // We'll append 5-row “blocks” from NewsDisplayFunction (no DeleteAllItems / no Redraw required).
   // pre-fill 5 placeholder rows once (we will re-create the control when content changes)
 //for(int i=0;i<5;i++) if(!listV.AddItem(" ",i))                 return(false);
 //for(int i=0;i<5;i++) if(!listV.AddItem(" "))                   return(false);
 //listV.Select(0);
   return(true);
  }
//+------------------------------------------------------------------+
/*bool CPanelDialog::CreateBmpButton1(void)
  {
//--- coordinates
   int x1=(PANEL_WIDTH-8)/2,                                      y1=Vertical_Pointer-20;
   int x2=(PANEL_WIDTH-8)/2+500,                                   y2=y1+500;
//--- create
   if(!m_bmpbutton1.Create(0,"BmpButton1",0,10,10,100,100))         return(false);
//--- sets the name of bmp files of the control CBmpButton
   //m_bmpbutton1.BmpNames("\\Images\\Biiionic Font Logo White@4x-8_24-bit.bmp","\\Images\\dollar.bmp");
   m_bmpbutton1.BmpNames("\\Images\\euro.bmp","\\Images\\dollar.bmp");
   if(!Add(m_bmpbutton1)) return(false);
   m_bmpbutton1.BringToTop();
//--- succeed
   return(true);
  }*/
//+------------------------------------------------------------------+
bool SetEdit(CEdit &edit1,string text,color ctext=clrNONE,int Fsize=0,color cback=clrNONE,color cborder=clrNONE,ENUM_FONT font=0)
  {
   if(GoatChartHeadless()) return false; // B58 headless: no panel
   if(FastSpeed_Flag || g_GoatPanelUnavailable) return false; // B44 item 9: no panel, nothing to draw

   edit1.Text(text);

   if(ctext!=clrNONE)   edit1.Color(ctext);
   if(Fsize!=0)         edit1.FontSize(Fsize);
   if(cback!=clrNONE)   edit1.ColorBackground(cback);
   if(cborder!=clrNONE) edit1.ColorBorder(cborder);
   if(font!=0)          edit1.Font(GetFontName(font));
//--- succeed
   return(true);
  }
//+------------------------------------------------------------------+
void NewsDisplayFunction(bool active,color clrtext)
  {
   if(GoatChartHeadless()) return; // B58 headless: no panel list
   if(Mode_News==News_Disabled || g_GoatPanelUnavailable) return; // B44 item 9: no panel list to fill

   datetime now = TimeCurrent();
   int total    = ArraySize(News.TodaysNewsList);
   int rows     = total; if(rows<3) rows=3;

   static string cache[];
   bool changed = false;

   if(ArraySize(cache)!=rows) changed=true;

   for(int i=0; !changed && i<rows; i++)
     {
      string s=" ";
      if(i<total)
         s = TimeToString(News.TodaysNewsList[i].time,TIME_MINUTES)+" "+News.TodaysNewsList[i].currency+" "+(string)News.TodaysNewsList[i].impact_score+" "+News.TodaysNewsList[i].name;
      if(cache[i]!=s) changed=true;
     }

   if(changed)
     {
      PanelDialog.m_list_News.ItemsClear();
      ArrayResize(cache, rows);

      for(int i=0;i<rows;i++)
        {
         string s=" ";
         if(i<total)
            s = TimeToString(News.TodaysNewsList[i].time,TIME_MINUTES)+" "+News.TodaysNewsList[i].currency+" "+(string)News.TodaysNewsList[i].impact_score+" "+News.TodaysNewsList[i].name;

         PanelDialog.m_list_News.AddItem(s,i);
         cache[i]=s;
        }
     }

   int sel=0;
   if(total>0)
     {
      sel=total-1;
      for(int i=0;i<total;i++)
        {
         if(News.TodaysNewsList[i].time>=now) {sel=i; break;}
        }
     }
   PanelDialog.m_list_News.Select(sel);
   ChartRedraw();
  }
//+------------------------------------------------------------------+
void BiasDisplayFunction(bool active,color clrtext,int idx)
  {
   if(Mode_Bias==Bias_Disabled) return;
   //Print(idx);
   if(idx>=0&&idx<ArraySize(Bias.BiasList))
   SetEdit(PanelDialog.m_edit_Bias1,"  Latest Bias: "+(string)Bias.BiasList[idx].sentiment_score+" ("+(string)((int)(TimeCurrent()-Bias.BiasList[idx].time)/60)+" mins ago)",clrtext);
   //Print(Bias.BiasList[size-1].time);
   if((idx-1)>=0&&(idx-1)<ArraySize(Bias.BiasList)-1)
   SetEdit(PanelDialog.m_edit_Bias2,"Previous Bias: "+(string)Bias.BiasList[idx-1].sentiment_score+" ("+(string)((int)(TimeCurrent()-Bias.BiasList[idx-1].time)/60)+" mins ago)",clr_Text);
  }
//+------------------------------------------------------------------+
void CPanelDialog::OnClickCloseBuy(void)
  {
   if(Seq_Buy.Active)
   {
    if(Seq_Buy.Traded)
    {
     if(FindNumberOfPositions(OP_BUY,MAGIC1)>0) CloseAllPositions(OP_BUY,MAGIC1);
     Seq_Buy.End_Sequence("Manually Closed");
    }
    else Seq_Buy.End_Sequence("Manually Closed");
   }
   else if(Seq_Buy_Virtual.Active) Seq_Buy_Virtual.End_Sequence("Manually Closed");
  }
void CPanelDialog::OnClickCloseSell(void)
  {
   if(Seq_Sell.Active)
   {
    if(Seq_Sell.Traded)
    {
     if(FindNumberOfPositions(OP_SELL,MAGIC1)>0) CloseAllPositions(OP_SELL,MAGIC1);
     Seq_Sell.End_Sequence("Manually Closed");
    }
    else Seq_Sell.End_Sequence("Manually Closed");
   }
   else if(Seq_Sell_Virtual.Active) Seq_Sell_Virtual.End_Sequence("Manually Closed");
  }
void CPanelDialog::OnClickLotsViewer(void)
  {
   SEQUENCE tempSEQ;  // temp seq created
   string LotsInfo = tempSEQ.BuildLotsInfoString();  // method infers StartLots internally
   string OpenInfo = "";

   if(Seq_Buy.Active)       OpenInfo += Seq_Buy.BuildOpenedLotsInfoString();
   if(Seq_Sell.Active)
   {
    if(OpenInfo!="") OpenInfo += "\n";
    OpenInfo += Seq_Sell.BuildOpenedLotsInfoString();
   }
   if(OpenInfo=="")
   {
    if(Seq_Buy_Virtual.Active)  OpenInfo += Seq_Buy_Virtual.BuildOpenedLotsInfoString();
    if(Seq_Sell_Virtual.Active)
    {
     if(OpenInfo!="") OpenInfo += "\n";
     OpenInfo += Seq_Sell_Virtual.BuildOpenedLotsInfoString();
    }
   }

   if(OpenInfo!="") LotsInfo += "\n\nCURRENT OPENED SEQUENCE LAYOUT\n\n" + OpenInfo;
   MessageBox(LotsInfo,"Sequence Levels Viewer",MB_OK);
  }
void CPanelDialog::OnClickBackToDB(void)
  {
   m_button_DB.Pressed(false);
   // A chart ID is a hint, not proof. Inspect the actual dashboard caption;
   // never fall back to the first strategy chart or create a second dashboard.
   long dashboard_cid=GoatFindDashboardChart(Key);
   if(dashboard_cid<0)
     {
      MessageBox("No portfolio dashboard is open in this terminal. Open or resume the saved dashboard first.","Dashboard",MB_OK|MB_ICONINFORMATION);
      return;
     }
   if(!ChartSetInteger(dashboard_cid,CHART_BRING_TO_TOP,0,true))
      PrintFormat("Dashboard navigation failed: chart=%I64d error=%d",dashboard_cid,GetLastError());
   else ChartRedraw(dashboard_cid);
  }
//+------------------------------------------------------------------+
string ExtractFunctionKeysFromInputString(const string inputString, string &names[], string &values[])
  {
   ArrayResize(names,0); ArrayResize(values,0);
   // Base is everything before '@'
   int at = StringFind(inputString,"@");
   string base = (at<0 ? inputString : StringSubstr(inputString,0,at));
   StringTrimLeft(base); StringTrimRight(base);
   if(at<0) return base; // no "@{...}" section
   // Find @{...}
   int open = StringFind(inputString,"{",at);
   if(open<0) return base; // require braces

   int close = StringFind(inputString,"}",open);
   if(close<0) return base; // malformed, no closing brace
   // Inner = between braces
   string inner = StringSubstr(inputString, open+1, close-open-1);
   StringTrimLeft(inner); StringTrimRight(inner);
   // If caller wrote a trailing ';' after '}', ignore it safely
   // (e.g., EA_Desc=EA_Strategy@{...};
   //  we already cut at '}', but just in case there are residual chars)
   // No-op here because we sliced only between braces.
   // Tokenize by comma ONLY, respecting quotes so we don't split inside quoted values
   string cur=""; bool in_s=false, in_d=false;
   for(int i=0, n=StringLen(inner); i<n; i++)
     {
      string chs = StringSubstr(inner,i,1);
      int    ch  = StringGetCharacter(inner,i);

      if(ch=='\'' && !in_d) { in_s = !in_s; cur += chs; continue; }
      if(ch=='"'  && !in_s) { in_d = !in_d; cur += chs; continue; }

      if(!in_s && !in_d && ch==',')
        {
         string t = cur; StringTrimLeft(t); StringTrimRight(t);
         if(StringLen(t)>0)
           {
            int eq = StringFind(t,"=");
            if(eq>=0)
              {
               string key = StringSubstr(t,0,eq);
               string val = StringSubstr(t,eq+1);
               StringTrimLeft(key); StringTrimRight(key);
               StringTrimLeft(val); StringTrimRight(val);
               // strip optional quotes around value
               int L = StringLen(val);
               if(L>=2)
                 {
                  int c0=StringGetCharacter(val,0), c1=StringGetCharacter(val,L-1);
                  if((c0=='\'' && c1=='\'') || (c0=='"' && c1=='"')) val = StringSubstr(val,1,L-2);
                 }
               int sz = ArraySize(names);
               ArrayResize(names,sz+1); ArrayResize(values,sz+1);
               names[sz]  = key;      // exact case preserved
               values[sz] = val;
              }
           }
         cur = "";
         continue;
        }
      cur += chs;
     }
   // flush last token (after final comma or when there were no commas)
   string t = cur; StringTrimLeft(t); StringTrimRight(t);
   if(StringLen(t)>0)
     {
      int eq = StringFind(t,"=");
      if(eq>=0)
        {
         string key = StringSubstr(t,0,eq);
         string val = StringSubstr(t,eq+1);
         StringTrimLeft(key); StringTrimRight(key);
         StringTrimLeft(val); StringTrimRight(val);

         int L = StringLen(val);
         if(L>=2)
           {
            int c0=StringGetCharacter(val,0), c1=StringGetCharacter(val,L-1);
            if((c0=='\'' && c1=='\'') || (c0=='"' && c1=='"')) val = StringSubstr(val,1,L-2);
           }
         int sz = ArraySize(names);
         ArrayResize(names,sz+1); ArrayResize(values,sz+1);
         names[sz]  = key;
         values[sz] = val;
        }
     }
   return base;
  }
//+------------------------------------------------------------------+
//----------------------------------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------------------------------
//----------------------------------------------------------------------------------------------------------------------------------------------------
// B50:begin b50-include
// B50 (A0): the New York clock (A2 owns the file), included before the Alert redirection ends like every other include.
#include "GOAT_NYClock.mqh"
// B50:end b50-include
// B44 item 9 (goatai#2350): the end of the Alert redirection that starts after the input header include.
#undef Alert
// Deploy mode: a live chart of a deployed portfolio, where a modal Alert window would block a graceful close of the
// terminal. That is a live child (Operation_Standard) that the controller staged (Studio_MonitorRunPath "deploy=...")
// or that runs on a terminal with a dashboard (Dashboard_ChartID), or the dashboard itself resumed by a deploy
// (Dashboard_Resume_Saved). Never the tester, optimization or forward runs.
bool GoatDeployMode(void)
  {
   if(MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD)) return false;
   if(Mode_Operation==Operation_Dash) return Dashboard_Resume_Saved;
   if(Mode_Operation!=Operation_Standard) return false;
   return (StringFind(Studio_MonitorRunPath,"deploy=")==0 || GlobalVariableCheck("Dashboard_ChartID"));
  }
void GoatDeployNotice(const string goat_notice_text)
  {
   if(!GoatDeployMode()) {Alert(goat_notice_text); return;}
   Print("GOAT notice (deploy mode, no modal): "+goat_notice_text);
   GoatDeploymentPhase("notice",ChartID(),StringSubstr(goat_notice_text,0,160));
  }
