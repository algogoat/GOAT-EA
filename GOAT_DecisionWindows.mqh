// Decision windows v1. Separate from the exact-minute news list and its modes.
// The only registered rule in v1 is JP_BOJ_DECISION (publisher clock UTC+9).
sinput bool Decision_Windows = true; // Block new exposure during decision windows

struct GoatWindowRow
  {
   string key;
   long start,end;
   int score;
   bool denyDay;
  };

struct GoatWindowBook
  {
   long readAt,first,last,revision;
   int count;
   GoatWindowRow rows[15];
  };

GoatWindowBook g_dw;
bool g_dw_tester=false,g_dw_active=false;
long g_dw_login=0,g_dw_epoch=0,g_dw_uncertainty=0;
ulong g_dw_mark=0,g_dw_retry=0;
string g_dw_path="";
int g_dw_offset=0,g_dw_dst=0;

// Consume every byte in the v1 canonical order. Never pick a substring out
// of an error body, silently coerce a number or admit a prefix of the list.
class GoatWindowReader
  {
private:
   string body;
   int pos,matched;
   bool Meeting(const GoatWindowBook &b,const long day)
     {
      if(day<b.first || day>b.last) return true;
      if(matched>=b.count || b.rows[matched].start<day || b.rows[matched].end>=day+86400) return false;
      matched++;
      return true;
     }

   bool Take(const string literal)
     {
      if(StringSubstr(body,pos,StringLen(literal))!=literal) return false;
      pos+=StringLen(literal);
      return true;
     }

   long Number()
     {
      int from=pos;
      while(pos<StringLen(body))
        {
         ushort c=StringGetCharacter(body,pos);
         if(c<48 || c>57) break;
         pos++;
        }
      if(pos==from || pos-from>10 || (pos-from>1 && StringGetCharacter(body,from)==48)) return -1;
      return StringToInteger(StringSubstr(body,from,pos-from));
     }

   bool Row(GoatWindowRow &r,const long first,const long last)
     {
      if(!Take("{\"key\":\"")) return false;
      r.key=StringSubstr(body,pos,26);
      pos+=26;
      if(!Take("\",\"currency\":\"JPY\",\"start\":")) return false;
      r.start=Number();
      if(!Take(",\"end\":")) return false;
      r.end=Number();
      if(!Take(",\"score\":")) return false;
      long score=Number();
      if(score<0 || score>100 || !Take(",\"denyDay\":")) return false;
      r.score=(int)score;
      r.denyDay=Take("true");
      if(!r.denyDay && !Take("false")) return false;
      if(!Take("}") || r.start<first || r.end>last || r.end<=r.start) return false;
      long day=r.start-(r.start+32400)%86400;
      string date=TimeToString((datetime)(day+32400),TIME_DATE);
      StringReplace(date,".","-");
      if(r.key!="JP_BOJ_DECISION_"+date) return false;
      if(r.denyDay) return r.start==day && r.end==day+86399 && score==100;
      return r.start==day+39600 && r.end==day+48600;
     }

public:
   bool Parse(const string raw,GoatWindowBook &b)
     {
      if(StringLen(raw)>8192) return false;
      body=raw;
      pos=0;
      if(!Take("{\"version\":1,\"readAt\":")) return false;
      b.readAt=Number();
      if(!Take(",\"coverageStart\":")) return false;
      b.first=Number();
      if(!Take(",\"coverageEnd\":")) return false;
      b.last=Number();
      if(!Take(",\"revision\":")) return false;
      b.revision=Number();
      if(b.first<946684800 || (b.first+32400)%86400!=0 || b.last!=b.first+15*86400-1 ||
         b.readAt<b.first || b.readAt>=b.first+86400 || b.revision<=0 || b.revision>b.readAt) return false;
      if(!Take(",\"complete\":true,\"expectedCount\":")) return false;
      long count=Number();
      if(count<0 || count>15 || !Take(",\"windows\":[")) return false;
      b.count=(int)count;
      for(int i=0;i<b.count;i++)
        {
         if(i>0 && !Take(",")) return false;
         if(!Row(b.rows[i],b.first,b.last)) return false;
         if(i>0 && b.rows[i-1].end>=b.rows[i].start) return false;
        }
      // Offline fixtures and cold starts also have to prove quiet days.
      // Publisher midnights. Coverage is bounded by the versioned registry.
      if(b.first<1767193200 || b.last>=1829055600) return false;
      matched=0;
      if(!Meeting(b,1769094000)) return false; // 2026-01-23
      if(!Meeting(b,1773846000)) return false; // 2026-03-19
      if(!Meeting(b,1777302000)) return false; // 2026-04-28
      if(!Meeting(b,1781535600)) return false; // 2026-06-16
      if(!Meeting(b,1785423600)) return false; // 2026-07-31
      if(!Meeting(b,1789657200)) return false; // 2026-09-18
      if(!Meeting(b,1793286000)) return false; // 2026-10-30
      if(!Meeting(b,1797519600)) return false; // 2026-12-18
      if(!Meeting(b,1800543600)) return false; // 2027-01-22
      if(!Meeting(b,1805295600)) return false; // 2027-03-18
      if(!Meeting(b,1808838000)) return false; // 2027-04-28
      if(!Meeting(b,1812639600)) return false; // 2027-06-11
      if(!Meeting(b,1816182000)) return false; // 2027-07-22
      if(!Meeting(b,1821538800)) return false; // 2027-09-22
      if(!Meeting(b,1824735600)) return false; // 2027-10-29
      if(!Meeting(b,1828969200)) return false; // 2027-12-17
      return matched==b.count && Take("]}") && pos==StringLen(body);
     }
  };

// Inclusive seconds. Check the broker's pending-order expiry against both
// the next veto and the end of verified coverage. Never amend an order here.
string GoatWindowReason(const GoatWindowBook &b,const long now,const bool pending,const long expires)
  {
   if(now<=0 || now<b.readAt || now<b.first || now>b.last) return "NO_COVERAGE";
   for(int i=0;i<b.count;i++)
     {
      if(b.rows[i].score<85 || now>b.rows[i].end) continue;
      if(now>=b.rows[i].start || (pending && (expires<=now || expires>=b.rows[i].start)))
         return b.rows[i].key+(b.rows[i].denyDay ? "/DAY" : "/WINDOW");
     }
   if(pending && (expires<=now || expires>=b.last)) return "PENDING_EXPIRY";
   return "";
  }

bool GoatWindowAccept(const string raw,const long now,const bool live=false)
  {
   GoatWindowBook next;
   GoatWindowReader reader;
   if(!reader.Parse(raw,next) || (!live && next.readAt>now) || (live && MathAbs(now-next.readAt)>60) || next.last<now) return false;
   long check=live ? next.readAt : now;
   if(g_dw.readAt>next.readAt || g_dw.revision>next.revision) return false;
   // Never silently lose a known meeting during an overlapping refresh.
   for(int i=0;i<g_dw.count;i++)
     {
      if(g_dw.rows[i].end<next.first) continue;
      bool found=false;
      for(int j=0;j<next.count;j++)
         if(g_dw.rows[i].key==next.rows[j].key)
           {
            // Never shorten a veto already in progress, including a day denial.
            if(g_dw.rows[i].score>=85 && g_dw.rows[i].start<=check && check<=g_dw.rows[i].end &&
               (next.rows[j].score<85 || next.rows[j].start>check || next.rows[j].end<g_dw.rows[i].end)) return false;
            found=true;
           }
      if(!found) return false;
     }
   g_dw=next;
   return true;
  }

void GoatWindowRestore()
  {
   int h=FileOpen(g_dw_path,FILE_READ|FILE_BIN|FILE_ANSI|FILE_SHARE_READ);
   if(h==INVALID_HANDLE) return;
   ulong size=FileSize(h);
   string record="";
   if(size>64 && size<=8256) record=FileReadString(h,(int)size);
   FileClose(h);
   if(StringLen(record)<65) return;
   string raw=StringSubstr(record,64),digest;
   if(GOATSha256Utf8(raw,digest) && digest==StringSubstr(record,0,64))
     {
      // Across a restart the process clock is gone. Bracket the accepted
      // +/-60s local UTC skew, then advance on uptime until resynchronised.
      long utc=(long)TimeGMT();
      if(!GoatWindowAccept(raw,utc)) return;
      g_dw_epoch=utc-60;
      if(g_dw_epoch<g_dw.readAt) g_dw_epoch=g_dw.readAt;
      g_dw_mark=GetTickCount64();
      g_dw_uncertainty=utc+60-g_dw_epoch;
     }
  }

void GoatWindowSave(const string raw)
  {
   string digest;
   if(!GOATSha256Utf8(raw,digest)) return;
   string part=g_dw_path+"."+(string)ChartID()+".tmp";
   int h=FileOpen(part,FILE_WRITE|FILE_BIN|FILE_ANSI);
   if(h==INVALID_HANDLE) return;
   uint written=FileWriteString(h,digest+raw);
   FileClose(h);
   if(written!=(uint)(64+StringLen(raw)) || !FileMove(part,0,g_dw_path,FILE_REWRITE))
      Print("GOAT decision window cache not persisted");
  }

// Timer only. No network, disk write or backoff sleep inside the send guard.
// Uptime keeps the authenticated UTC anchor advancing between responses.
// A restart uses UTC and the verified disk copy until first successful sync.
void GoatWindowRefresh()
  {
   if(!g_dw_active || g_dw_tester || g_dw_login!=AccountInfoInteger(ACCOUNT_LOGIN)) return;
   ulong started=GetTickCount64();
   if(started<g_dw_retry) return;
   g_dw_retry=started+60000;
   string headers;
   if(!GOATBuildAuthenticatedRequestHeaders(headers)) return;
   char empty[],result[];
   string response;
   int status=WebRequest("GET",URL_API+"/api/ea/calendar-windows?id="+(string)g_dw_login,headers,1500,empty,result,response);
   if(status!=200 || ArraySize(result)>8192) return;
   string raw=CharArrayToString(result,0,ArraySize(result),CP_UTF8);
   long utc=(long)TimeGMT();
   if(StringLen(raw)!=ArraySize(result) || !GoatWindowAccept(raw,utc,true)) return;
   g_dw_epoch=g_dw.readAt;
   g_dw_mark=GetTickCount64();
   // readAt and elapsed time are floored separately. Include the lost fraction.
   g_dw_uncertainty=1+(long)((g_dw_mark-started+999)/1000);
   g_dw_retry=started+1800000;
   GoatWindowSave(raw);
  }

// Replay is offline. Consume chronological snapshots as they become known.
// Future snapshots must never change a historical decision.
int g_dw_file=INVALID_HANDLE;
string g_dw_next="";
long g_dw_next_at=0;
bool GoatWindowClockField(const string path,int &value)
  {
   int h=FileOpen(path,FILE_READ|FILE_TXT|FILE_COMMON|FILE_SHARE_READ);
   if(h==INVALID_HANDLE) return false;
   string token=FileReadString(h);
   FileClose(h);
   value=(int)StringToInteger(token);
   return token==(string)value;
  }

long GoatWindowReplayTime()
  {
   long base=(long)TimeCurrent()-g_dw_offset;
   if(g_dw_dst==1)
     {
      bool standard=!IsInUSDST((datetime)base);
      bool summer=IsInUSDST((datetime)(base-3600));
      if(standard==summer) return 0; // ambiguous or nonexistent broker hour
      if(summer) base-=3600;
     }
   while(g_dw_file!=INVALID_HANDLE)
     {
      if(g_dw_next=="")
        {
         if(FileIsEnding(g_dw_file)) break;
         g_dw_next=FileReadString(g_dw_file);
         GoatWindowReader reader;
         GoatWindowBook next;
         if(!reader.Parse(g_dw_next,next))
           {
            FileClose(g_dw_file);
            g_dw_file=INVALID_HANDLE;
            break;
           }
         g_dw_next_at=next.readAt;
        }
      if(g_dw_next_at>base) break;
      GoatWindowAccept(g_dw_next,g_dw_next_at);
      g_dw_next="";
     }
   return base;
  }

void GoatWindowInit()
  {
   g_dw_active=false;
   g_dw.readAt=0;
   g_dw.count=0;
   g_dw.last=0;
   g_dw.revision=0;
   g_dw_retry=0;
   g_dw_epoch=0;
   g_dw_uncertainty=0;
   g_dw_next="";
   if(!Decision_Windows) return;
   string base=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE);
   string quote=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_PROFIT);
   if(base!="JPY" && quote!="JPY" && base!="" && quote!="") return;
   g_dw_tester=MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD);
   g_dw_login=AccountInfoInteger(ACCOUNT_LOGIN);
   if(g_dw_tester)
     {
      if(!GoatWindowClockField(GMT_OFFSET_FILE,g_dw_offset) || g_dw_offset%1800!=0 || g_dw_offset < -43200 || g_dw_offset>50400 ||
         !GoatWindowClockField(DST_FILE,g_dw_dst) || (g_dw_dst!=0 && g_dw_dst!=1)) return;
      g_dw_file=FileOpen(Key+"\\GOAT_DecisionWindows_v1.jsonl",FILE_COMMON|FILE_READ|FILE_TXT|FILE_ANSI|FILE_SHARE_READ,0,CP_UTF8);
      g_dw_active=(g_dw_file!=INVALID_HANDLE);
      return;
     }
   if(!GoatManageOnlyLive() || g_dw_login<=0) return;
   string scope;
   if(!GOATSha256Utf8(AccountInfoString(ACCOUNT_SERVER)+"|"+(string)g_dw_login,scope)) return;
   g_dw_path="GOAT\\DecisionWindows\\v1-"+scope+".dat";
   g_dw_active=true;
   GoatWindowRestore();
  }

bool GoatWindowVeto(const MqlTradeRequest &request)
  {
   if(!Decision_Windows) return false;
   string base=SymbolInfoString(request.symbol,SYMBOL_CURRENCY_BASE);
   string quote=SymbolInfoString(request.symbol,SYMBOL_CURRENCY_PROFIT);
   if(base!="JPY" && quote!="JPY" && base!="" && quote!="") return false;
   long now=0;
   if(g_dw_active && g_dw_login==AccountInfoInteger(ACCOUNT_LOGIN))
     {
      if(g_dw_tester) now=GoatWindowReplayTime();
      else if(g_dw_epoch>0) now=g_dw_epoch+(long)((GetTickCount64()-g_dw_mark)/1000);
      else now=0;
     }
   bool pending=request.action==TRADE_ACTION_PENDING;
   long expires=0;
   if(pending && request.type_time==ORDER_TIME_SPECIFIED && !g_dw_tester)
      expires=(long)request.expiration-((long)TimeTradeServer()-(long)TimeGMT());
   string reason=GoatWindowReason(g_dw,now,pending,expires);
   // Cover both ends of the WebRequest time uncertainty interval.
   if(reason=="" && g_dw_uncertainty>0)
      reason=GoatWindowReason(g_dw,now+g_dw_uncertainty,pending,expires);
   if(base=="" || quote=="") reason="UNKNOWN_LEG";
   if(reason=="") return false;
   PrintFormat("GOAT decision veto key=%s utc=%I64d symbol=%s type=%s magic=%I64u lots=%.8f price=%.10f order=%I64u",
               reason,now,request.symbol,EnumToString(request.type),request.magic,request.volume,request.price,request.order);
   return true;
  }
