// B46 (goatai#2350 6186284858, Claude-Mac's review of B45): a missing or duplicate CID record fails closed.
// Before B46 a chart with no CID record derived a fresh magic (GoatDeriveChildMagic skips the magics of open positions)
// and could start a new sequence on top of positions it no longer manages, and two CID records for one chart and symbol
// were settled by GoatFindMagicByCid's first match. GOAT V1.49.mq5 now refuses NEW sequences (DashboardEntryAllowed)
// while GoatCidGuardEvaluate finds orphan_suspected or cid_duplicate, and only new sequences.
// This runs the production functions (GoatCidGuard*, DashboardEntryAllowed, DashboardTradeAllowed, GoatChildMagicSalt,
// and the real GoatParseChildGVName, GoatTruncateCidValue and GoatChildGVName from the input header) after a
// syntax-only MQL-to-JS conversion, against a modelled terminal: GlobalVariables, the account's positions and orders,
// and Common\Files shared by the terminals of one PC. It also runs GoatTickBody's add-to-a-running-sequence branch
// while the guard refuses. Source semantics only: native MT5 GlobalVariables, files and trading are not exercised.
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const ROOT=process.env.GOAT_EA_ROOT||path.join(__dirname,'..');
const read=f=>fs.readFileSync(path.join(ROOT,f),'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
const main=read('GOAT V1.49.mq5'),header=read('GOAT_Inputs_Definitions.mqh');
let passed=0;const ok=()=>passed++;

function bodyOf(text,signature){
 const a=text.indexOf(signature);assert.ok(a>=0,'missing '+signature);
 assert.equal(text.indexOf(signature,a+1),-1,'one definition of '+signature);
 let i=text.indexOf('{',a),depth=1,j=i+1;for(;depth&&j<text.length;j++){if(text[j]==='{')depth++;if(text[j]==='}')depth--;}
 return text.slice(i+1,j-1);
}
function region(text,start,end){
 const a=text.indexOf(start);assert.ok(a>=0,'missing '+start);assert.equal(text.indexOf(start,a+1),-1,'one '+start);
 const b=text.indexOf(end,a+start.length);assert.ok(b>a,'missing '+end);
 return text.slice(a,b);
}
const once=(text,from,to,label)=>{assert.equal(text.split(from).length,2,'exactly one '+label);return text.replace(from,()=>to);};
const TYPES='(?:const )?(?:string|int|uint|long|ulong|bool|ushort|double|datetime)';
function js(text){
 return text.replace(/\/\/.*$/gm,'')
  .replace(/'([^'\\])'/g,(_,c)=>String(c.charCodeAt(0)))   // MQL char literals ('_') are ushort codes
  .replace(new RegExp('\\b'+TYPES+' ','g'),'let ')
  .replace(/\((?:long|int|uint|ulong|double)\)/g,'')
  .replace(/\b(cidg_\w+)\[\]/g,'$1=[]')
  // By-reference outputs become setter callbacks.
  .replace(/GoatParseChildGVName\((\w+),(\w+),(\w+),(\w+)\)/g,'GoatParseChildGVName($1,v=>$2=v,v=>$3=v,v=>$4=v)');
}
const fn=(name,args,body)=>'function '+name+'('+args.join(',')+'){'+js(body)+'}\n';

// ---- the production functions, converted ----
const PARSE=bodyOf(header,'bool GoatParseChildGVName(const string gv_name,long &magic,string &symbol,string &field)');
const TRUNC=bodyOf(header,'long GoatTruncateCidValue(const long cid)');
const GVNAME=bodyOf(header,'string GoatChildGVName(const long magic,const string symbol,const string field)');
const SALT=bodyOf(main,'string GoatChildMagicSalt(void)');
const G={
 has:bodyOf(main,'bool GoatCidGuardHas(const long &cidg_list[],const long cidg_value)'),
 add:bodyOf(main,'void GoatCidGuardAdd(long &cidg_list[],const long cidg_value)'),
 join:bodyOf(main,'string GoatCidGuardJoin(const long &cidg_list[])'),
 comment:bodyOf(main,'bool GoatCidGuardGoatComment(const string cidg_comment)'),
 claimPath:bodyOf(main,'string GoatCidGuardClaimPath(const long cidg_magic,const string cidg_symbol)'),
 claimRead:bodyOf(main,'int GoatCidGuardClaimRead(const long cidg_magic,const string cidg_symbol,string &cidg_owner)'),
 claimState:bodyOf(main,'string GoatCidGuardClaimState(const int cidg_state)'),
 claim:bodyOf(main,'void GoatCidGuardClaim(const string cidg_terminal,const bool cidg_force)'),
 liveCharts:bodyOf(main,'void GoatCidGuardLiveCharts(long &cidg_live[])'),
 orphan:bodyOf(main,'bool GoatCidGuardOrphan('),
 evaluate:bodyOf(main,'string GoatCidGuardEvaluate(string &cidg_detail)'),
 refuses:bodyOf(main,'bool GoatCidGuardRefuses(const bool cidg_force=false)'),
 status:bodyOf(main,'string GoatCidGuardStatus(void)'),
 heartbeat:bodyOf(main,'void GoatCidGuardHeartbeat(void)'),
 touch:bodyOf(main,'void GoatCidDailyTouch(void)'),   // B49a (B48)
 addFrozen:bodyOf(main,'bool GoatCidGuardAddFrozen(const int cidg_dir,const int cidg_level)'),
 // B58 chart-reads (GOAT-EA#394): a chart's liveness is its own temporary GV stamp, never ChartGetString.
 liveName:bodyOf(main,'string GoatLiveStampName(const long live_chart)'),
 liveTouch:bodyOf(main,'void GoatLiveStampTouch(void)'),
 liveFresh:bodyOf(main,'bool GoatLiveStampFresh(const long live_chart)'),
 liveClear:bodyOf(main,'void GoatLiveStampClear(const int live_reason)'),
};
const ENTRY=bodyOf(main,'bool DashboardEntryAllowed(const int op)');
const TRADE=bodyOf(main,'bool DashboardTradeAllowed(const int op)');
// Every GOAT_CID_* define (B46 cadence, B47 thresholds and claim states), named as in the source.
const DEFS=Object.fromEntries([...main.matchAll(/^#define (GOAT_CID_\w+)\s+(\d+)/gm)].map(m=>[m[1],Number(m[2])]));
const RECHECK=DEFS.GOAT_CID_GUARD_RECHECK_MS;assert.equal(RECHECK,5000);
// B58 chart-reads: the stamp cadence, and MT5's deinit reasons (the MQL5 reference's values).
const LIVE_MS=Number((main.match(/^#define GOAT_LIVE_STAMP_MS\s+(\d+)/m)||[])[1]);assert.equal(LIVE_MS,1000);
const REASONS={REASON_PROGRAM:0,REASON_REMOVE:1,REASON_RECOMPILE:2,REASON_CHARTCHANGE:3,REASON_CHARTCLOSE:4,REASON_PARAMETERS:5,REASON_ACCOUNT:6,REASON_TEMPLATE:7,REASON_INITFAILED:8,REASON_CLOSE:9};
assert.deepEqual([DEFS.GOAT_CID_CLAIM_HEARTBEAT_MS,DEFS.GOAT_CID_CLAIM_STALE_SEC,DEFS.GOAT_CID_CLAIM_FUTURE_SEC,DEFS.GOAT_CID_ADD_RECHECK_MS],[5000,180,30,1000]);
// By-reference outputs: the converted body writes an enclosing variable, handed back through a setter.
const byRef=(name,args,body,out,init)=>'function '+name+'('+args.join(',')+',__o){let '+out+'='+init+';const __r=(()=>{'+js(body)+'})();__o('+out+');return __r;}\n';
const refArgs=t=>t.replace(/GoatCidGuardClaimRead\(([^,()]+),([^,()]+\(\)),(\w+)\)/g,'GoatCidGuardClaimRead($1,$2,v=>$3=v)')
 .replace(/GoatCidGuardOrphan\(([^;]*?),cidg_terminal,cidg_claim\)/g,'GoatCidGuardOrphan($1,cidg_terminal,v=>cidg_claim=v)');
const code=
 'function GoatParseChildGVName(gv_name,__m,__s,__f){let magic=0,symbol="",field="";'
  +js(once(PARSE,'return(symbol!="" && field!="");','__m(magic);__s(symbol);__f(field);return(symbol!="" && field!="");','parse return'))+'}\n'
 +fn('GoatTruncateCidValue',['cid'],TRUNC)+fn('GoatChildGVName',['magic','symbol','field'],GVNAME)+fn('GoatChildMagicSalt',[],SALT)
 +fn('GoatCidGuardHas',['cidg_list','cidg_value'],G.has)+fn('GoatCidGuardAdd',['cidg_list','cidg_value'],G.add)
 +fn('GoatCidGuardJoin',['cidg_list'],G.join)+fn('GoatCidGuardGoatComment',['cidg_comment'],G.comment)
 +fn('GoatCidGuardClaimPath',['cidg_magic','cidg_symbol'],G.claimPath)
 +byRef('GoatCidGuardClaimRead',['cidg_magic','cidg_symbol'],G.claimRead,'cidg_owner','""')
 +fn('GoatCidGuardClaimState',['cidg_state'],G.claimState)
 +fn('GoatCidGuardClaim',['cidg_terminal','cidg_force'],refArgs(G.claim))
 // B58 chart-reads: the bool GlobalVariableGet(name,&value) overload becomes a setter callback, as for the B48 touch.
 +fn('GoatLiveStampName',['live_chart'],G.liveName)+fn('GoatLiveStampTouch',[],G.liveTouch)
 +fn('GoatLiveStampFresh',['live_chart'],G.liveFresh.replace(/GlobalVariableGet\((\w+),(\w+)\)/g,'GlobalVariableGetRef($1,v=>$2=v)'))
 +fn('GoatLiveStampClear',['live_reason'],G.liveClear)
 +fn('GoatCidGuardLiveCharts',['cidg_live'],G.liveCharts)
 +byRef('GoatCidGuardOrphan',['cidg_magic','cidg_comment','cidg_mapped','cidg_known','cidg_terminal'],refArgs(G.orphan),'cidg_claim','0')
 // The detail is a by-reference output: the converted body writes the enclosing cidg_detail.
 +'function GoatCidGuardEvaluate(__box){let cidg_detail="";const __r=(()=>{'+js(refArgs(G.evaluate))+'})();__box.v=cidg_detail;return __r;}\n'
 +'function GoatCidGuardRefuses(cidg_force=false){'
  +once(js(G.refuses),'let cidg_reason=GoatCidGuardEvaluate(cidg_detail);','const __b={v:""};let cidg_reason=GoatCidGuardEvaluate(__b);cidg_detail=__b.v;','evaluate call')+'}\n'
 +fn('GoatCidGuardStatus',[],G.status)+fn('GoatCidGuardHeartbeat',[],G.heartbeat)+fn('GoatCidGuardAddFrozen',['cidg_dir','cidg_level'],G.addFrozen)
 // B49a (B48): the bool GlobalVariableGet(name,&value) overload becomes a setter callback.
 +fn('GoatCidDailyTouch',[],G.touch.replace(/GlobalVariableGet\((\w+),(\w+)\)/g,'GlobalVariableGetRef($1,v=>$2=v)'))
 +fn('DashboardEntryAllowed',['op'],ENTRY)+fn('DashboardTradeAllowed',['op'],TRADE);

const KEY=(header.match(/^#define\s+Key\s+"(\w+)"/m)||[])[1];assert.equal(KEY,'GOAT');
const CID=(header.match(/^#define GOAT_GV_FIELD_CID\s+"(\w+)"/m)||[])[1];assert.equal(CID,'CID');
const DATA_A='C:\\Users\\Administrator\\AppData\\Roaming\\MetaQuotes\\Terminal\\D0E8209F77C8CF37AD8BF550E51FF075';
const DATA_B='C:\\Users\\Administrator\\AppData\\Roaming\\MetaQuotes\\Terminal\\5B9A1E3C0D44F2A7B61C93E8A02D7F11';
const CHART=128604373052183041n,OTHER_CHART=128604373052183077n,LOGIN=3000107825;
const GMT0=1792050000;   // a TimeGMT() on 2026-10-15
// One account (positions and orders), one PC (Common\Files, one clock); each terminal has its own GlobalVariables
// and charts. A chart is {id, expert}: the open chart walk (ChartFirst/ChartNext) and whether a GOAT EA runs on it.
// B58 chart-reads: the guard no longer asks the chart (ChartGetString throws here); it reads the chart's own liveness
// stamp, GOAT.LIVE.<id>. This chart's stamp is a real GV that the production code writes; another chart with an EA on
// it stamps through its own heartbeat, modelled as TimeGMT() minus its stampAge (0 = it stamped just now; null = it
// never stamped). A chart with expert '' has no stamp: its EA left and OnDeinit deleted it.
function account(){return {positions:[],orders:[],common:new Map(),clock:{gmt:GMT0},locked:new Set()};}
function terminal({acct=account(),gv=new Map(),login=LOGIN,dataPath=DATA_A,chart=CHART,symbol='EURUSD',magic=0,tester=false,mode=0,strat='Trend',
  charts=[{id:CHART,expert:'GOAT V1.49'},{id:OTHER_CHART,expert:'GOAT V1.49'}]}={}){
 const logs=[],phases=[],reads={gv:0,files:0,writes:0},handles=new Map();let next=0;
 const c={...DEFS,Key:KEY,GOAT_GV_FIELD_CID:CID,
  MQL_TESTER:1,MQL_OPTIMIZATION:2,MQL_FORWARD:3,MQLInfoInteger:k=>(k===1&&tester)?1:0,
  Mode_Operation:mode,Operation_Batch:6,Operation_Dash:7,Strat:strat,MAGIC1:magic,
  ACCOUNT_LOGIN:7,TERMINAL_DATA_PATH:8,AccountInfoInteger:k=>{assert.equal(k,7);return c.login;},login,
  TerminalInfoString:k=>{assert.equal(k,8);return dataPath;},
  StringFind:(s,t,from=0)=>s.indexOf(t,from),StringLen:s=>s.length,StringSubstr:(s,a,n)=>n===undefined?s.slice(a):s.slice(a,a+n),
  StringGetCharacter:(s,i)=>s.charCodeAt(i),IntegerToString:v=>String(v),StringFormat:(f,v)=>{assert.equal(f,'%I64d');return String(v);},
  StringToInteger:s=>{const m=String(s).match(/^\s*-?\d+/);if(!m)return 0;const b=BigInt(m[0]);return b>=-(2n**53n)&&b<=2n**53n?Number(b):b;},
  ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n;},
  GlobalVariablesTotal:()=>{reads.gv++;return gv.size;},GlobalVariableName:i=>[...gv.keys()][i],GlobalVariableGet:k=>gv.get(k)??0,
  // B49a (B48): wipeAfterCheck deletes the named record right after GlobalVariableCheck answers (a dashboard reset
  // between the check and the read); GlobalVariableGetRef is the bool GlobalVariableGet(name,&value) overload.
  GlobalVariableCheck:k=>{const has=gv.has(k);if(c.wipeAfterCheck===k){gv.delete(k);c.wipeAfterCheck=null;}return has;},wipeAfterCheck:null,
  GlobalVariableGetRef:(k,set)=>{if(gv.has(k)){set(gv.get(k));return true;}
   const s=String(k).match(/^GOAT\.LIVE\.(\d+)$/),x=s&&c.charts.find(x=>String(x.id)===s[1]&&x.id!==chart);   // B58: another chart's heartbeat
   if(x&&x.expert!==''&&x.stampAge!==null){set(acct.clock.gmt-(x.stampAge||0));return true;}
   return false;},
  GlobalVariablesFlush:()=>{reads.gvFlush=(reads.gvFlush||0)+1;},
  // B49a (B48): every write is counted; gvSetFails makes the terminal refuse writes (GlobalVariableSet returns 0).
  // B58 chart-reads: liveness stamp writes are counted apart (reads.liveSet), so the record-write counts stay exact.
  GlobalVariableSet:(k,v)=>{if(String(k).startsWith('GOAT.LIVE.'))reads.liveSet=(reads.liveSet||0)+1;else reads.gvSet=(reads.gvSet||0)+1;
   if(c.gvSetFails)return 0;gv.set(k,Number(v));return 1;},gvSetFails:false,
  GlobalVariableTemp:k=>{reads.liveTemp=(reads.liveTemp||0)+1;if(c.tempFails||gv.has(k))return false;gv.set(k,0);c.temps.add(k);return true;},temps:new Set(),tempFails:false,
  GlobalVariableDel:k=>{c.temps.delete(k);return gv.delete(k);},...REASONS,GOAT_LIVE_STAMP_MS:LIVE_MS,g_GoatLiveStamped:false,g_GoatLiveStampedMs:0,
  GetLastError:()=>4501,TIME_DATE:1,
  TimeToString:(t,f)=>{assert.equal(f,1);return new Date(Number(t)*1000).toISOString().slice(0,10).replace(/-/g,'.');},
  g_GoatCidTouchedDay:0,g_GoatCidTouchFailedMs:0,g_GoatCidTouchFailed:false,
  Symbol:()=>symbol,ChartID:()=>chart,charts,CHART_EXPERT_NAME:31,
  ChartFirst:()=>c.charts.length?c.charts[0].id:-1n,
  ChartNext:id=>{const i=c.charts.findIndex(x=>x.id===id);return i>=0&&i+1<c.charts.length?c.charts[i+1].id:-1n;},
  ChartGetString:()=>{throw new Error('B58 chart-reads: ChartGetString is never called (GOAT-EA#394)');},
  TimeGMT:()=>acct.clock.gmt,
  POSITION_SYMBOL:11,POSITION_COMMENT:12,POSITION_MAGIC:13,ORDER_SYMBOL:21,ORDER_COMMENT:22,ORDER_MAGIC:23,
  PositionsTotal:()=>acct.positions.length,PositionGetTicket:i=>{c.selP=acct.positions[i];return c.selP.ticket;},
  PositionGetString:k=>{assert.ok(k===11||k===12);return k===11?c.selP.symbol:c.selP.comment;},
  PositionGetInteger:k=>{assert.equal(k,13);return c.selP.magic;},
  OrdersTotal:()=>acct.orders.length,OrderGetTicket:i=>{c.selO=acct.orders[i];return c.selO.ticket;},
  OrderGetString:k=>{assert.ok(k===21||k===22);return k===21?c.selO.symbol:c.selO.comment;},
  OrderGetInteger:k=>{assert.equal(k,23);return c.selO.magic;},
  FILE_READ:1,FILE_WRITE:2,FILE_TXT:16,FILE_ANSI:32,FILE_SHARE_READ:64,FILE_SHARE_WRITE:128,FILE_COMMON:4096,INVALID_HANDLE:-1,
  FileIsExist:(p,f)=>{assert.equal(f,4096,'Common files only');return acct.common.has(p);},
  // A text file: FileReadString reads its next line; FileWrite appends a line ending with CRLF.
  FileOpen:(p,flags)=>{assert.ok(flags&4096,'Common files only');if(acct.locked.has(p))return -1;
   if(flags&2){acct.common.set(p,'');reads.writes++;}else{if(!acct.common.has(p))return -1;reads.files++;}
   handles.set(++next,{p,lines:(flags&2)?[]:acct.common.get(p).split('\r\n'),at:0});return next;},
  FileReadString:h=>{const x=handles.get(h);return x.at<x.lines.length?x.lines[x.at++]:'';},
  FileIsEnding:h=>{const x=handles.get(h);return x.at>=x.lines.length||(x.at===x.lines.length-1&&x.lines[x.at]==='');},
  FileWrite:(h,s)=>{const x=handles.get(h);acct.common.set(x.p,acct.common.get(x.p)+s+'\r\n');return s.length+2;},
  FileClose:h=>{handles.delete(h);},FolderCreate:(p,f)=>{assert.equal(f,4096);return true;},
  Print:s=>logs.push(s),GoatDeploymentPhase:(phase,target,control)=>phases.push({phase,target,control}),
  now:500000,GetTickCount:()=>c.now,
  // DashboardEntryAllowed's other gates, open: only the guard decides here.
  g_GoatStudioMonitorRunPath:'',GoatStagedChildMayOpen:()=>true,DashboardExposureConflict:()=>false,
  GoatEntriesHeld:()=>false,g_GoatManageOnly:0,GOAT_MANAGE_NONE:0,   // B49b PR-2 (F1 full): not manage-only (test_b49b_f1.cjs covers it)
  DashboardTradeAllowBuy:true,DashboardTradeAllowSell:true,OP_BUY:0,OP_SELL:1,
  g_GoatCidGuardReason:'',g_GoatCidGuardDetail:'',g_GoatCidGuardCheckedMs:0,g_GoatCidGuardChecked:false,
  g_GoatCidGuardClaimedMs:0,g_GoatCidGuardClaimed:false,g_GoatCidGuardFreezeLogged:[false,false]};
 vm.createContext(c);vm.runInContext(code,c);
 const record=(m,sym,cid)=>gv.set(KEY+'_ID_'+m+'_'+sym+'_'+CID,Number(c.GoatTruncateCidValue(cid)));
 // OnInit's own CID record write (GOAT V1.49.mq5, the MAGIC1==0 block).
 if(magic>0&&!tester)record(magic,symbol,chart);
 const refusal=()=>logs.filter(l=>l.startsWith('GOAT CID guard v1: refusal='));
 return {c,gv,acct,logs,phases,reads,record,refusal,entry:(op=0)=>c.DashboardEntryAllowed(op)};
}
const pos=(ticket,magic,comment='Trend Buy Lvl 01',symbol='EURUSD')=>({ticket,magic,comment,symbol});
const M=1843920117,O=907113355,Y=1210448821;   // this chart's magic, an orphaned magic, a sibling chart's magic

// 1. Orphan present -> refused. A GOAT magic on Symbol() that no CID record here maps and no other terminal claimed:
// new sequences are refused, orphan_suspected is logged once with the magic and the tickets, and it holds until resolved.
{const t=terminal({magic:M});t.acct.positions=[pos(501,O),pos(502,O,'Trend Buy Lvl 02'),pos(503,M)];
 assert.equal(t.entry(0),false,'buy entry refused');assert.equal(t.entry(1),false,'sell entry refused');
 assert.equal(t.c.g_GoatCidGuardReason,'orphan_suspected');assert.equal(t.c.GoatCidGuardStatus(),'Orphan Suspected');
 assert.equal(t.c.g_GoatCidGuardDetail,'orphan_magics='+O+' positions=502,501 orders=none');
 assert.deepEqual(t.refusal(),['GOAT CID guard v1: refusal=orphan_suspected magic='+M+' symbol=EURUSD orphan_magics='+O+' positions=502,501 orders=none'
  +' new_sequences=refused management=continues resolve=close_them_or_give_their_chart_a_CID_record_for_that_magic'],'one line per change');
 assert.deepEqual(t.phases.map(p=>p.phase),['orphan_suspected']);assert.equal(t.phases[0].target,CHART);
 // Still refused later, with no new line while nothing changed.
 t.c.now+=60000;assert.equal(t.entry(0),false);assert.equal(t.refusal().length,1);
 // Resolved by closing them: the next entry decision is allowed and the clearance is logged.
 t.acct.positions=[pos(503,M)];assert.equal(t.entry(0),true);
 assert.equal(t.refusal().at(-1),'GOAT CID guard v1: refusal=none magic='+M+' symbol=EURUSD cleared=orphan_suspected');
 assert.equal(t.c.GoatCidGuardStatus(),'');
 // Or resolved by a CID record that maps it (the chart that should manage it).
 const r=terminal({magic:M});r.acct.positions=[pos(501,O)];assert.equal(r.entry(0),false);
 r.record(O,'EURUSD',OTHER_CHART);assert.equal(r.entry(0),true);assert.match(r.refusal().at(-1),/refusal=none .* cleared=orphan_suspected$/);
 ok();}

// 1b. What counts as a GOAT magic: a positive 31-bit magic with GOAT evidence. Each kind of evidence refuses alone.
{const cases=[
  ['GOAT level comment, sell side',t=>{t.acct.positions=[pos(601,O,'MR fade Sell Lvl 07')];}],
  ['a GOAT record of any other field (HB) for that magic',t=>{t.acct.positions=[pos(601,O,'from #12345')];t.gv.set(KEY+'_ID_'+O+'_EURUSD_HB',1);}],
  ['a zeroed CID record (known, maps no chart)',t=>{t.acct.positions=[pos(601,O,'')];t.gv.set(KEY+'_ID_'+O+'_EURUSD_'+CID,0);}],
  ['this chart\'s own tag cut by the broker',t=>{t.c.Strat='EURUSD_O3_eagle_trend_breakout_v2';t.acct.positions=[pos(601,O,'EURUSD_O3_eagle_trend_breakout')];}],
  ['a pending order',t=>{t.acct.orders=[pos(901,O,'Trend Sell Lvl 01')];}],
  ['this terminal\'s own claim file (its chart ran it, the record is gone)',t=>{t.acct.positions=[pos(601,O,'x')];t.acct.common.set(t.c.GoatCidGuardClaimPath(O,'EURUSD'),t.c.GoatChildMagicSalt());}]];
 for(const [label,setup] of cases){const t=terminal({magic:M});setup(t);
  assert.equal(t.entry(0),false,label);assert.equal(t.c.g_GoatCidGuardReason,'orphan_suspected',label);}
 const o=terminal({magic:M});o.acct.orders=[pos(901,O,'Trend Sell Lvl 01')];o.entry(0);assert.equal(o.c.g_GoatCidGuardDetail,'orphan_magics='+O+' positions=none orders=901');
 // Many tickets: 16 listed, the count kept.
 const many=terminal({magic:M});many.acct.positions=Array.from({length:20},(_,i)=>pos(700+i,O));many.entry(0);
 assert.match(many.c.g_GoatCidGuardDetail,/^orphan_magics=907113355 positions=(\d+,){15}\d+ orders=none listed=16\/20$/);
 ok();}

// 2. Another chart's valid magic -> not refused (normal multi-chart use), nor anything that is not a GOAT magic.
{const allowed=[
  ['another chart on this symbol maps it',t=>{t.record(Y,'EURUSD',OTHER_CHART);t.acct.positions=[pos(801,Y)];}],
  ['a CID record of another symbol maps it',t=>{t.record(Y,'GBPUSD',OTHER_CHART);t.acct.positions=[pos(801,Y)];}],
  ['this chart\'s own magic',t=>{t.acct.positions=[pos(801,M),pos(802,M,'Trend Sell Lvl 03')];}],
  ['a manual trade (magic 0)',t=>{t.acct.positions=[pos(801,0,'Trend Buy Lvl 01')];}],
  ['another EA\'s trade (no GOAT evidence)',t=>{t.acct.positions=[pos(801,777,'grid bot #3')];t.acct.orders=[pos(802,778,'')];}],
  ['an orphan on another symbol',t=>{t.acct.positions=[pos(801,O,'Trend Buy Lvl 01','GBPUSD')];}],
  ['a magic above the 31-bit range',t=>{t.acct.positions=[pos(801,4294967296,'Trend Buy Lvl 01')];}]];
 for(const [label,setup] of allowed){const t=terminal({magic:M});setup(t);
  assert.equal(t.entry(0),true,label);assert.equal(t.c.g_GoatCidGuardReason,'',label);assert.deepEqual(t.refusal(),[],label);}
 // Same-login second terminal (B45 lifted the same-login two-terminal deploy): its chart claims its magic in
 // Common\Files, so this terminal does not call that terminal's positions orphans. Its own orphan still refuses.
 const acct=account(),a=terminal({acct,magic:M}),b=terminal({acct,dataPath:DATA_B,chart:OTHER_CHART,magic:Y});
 acct.positions=[pos(801,Y),pos(802,M)];
 // Cold start: until B's chart has run its check once, A cannot tell B's positions from orphans, so A refuses (fail closed).
 assert.equal(a.entry(0),false,'terminal A before B has claimed Y');assert.equal(a.c.g_GoatCidGuardDetail,'orphan_magics='+Y+' positions=801 orders=none');
 assert.equal(b.entry(0),true,'terminal B: M is claimed by terminal A, Y is its own');
 // B47: a claim is the terminal, then its TimeGMT() heartbeat.
 assert.equal(acct.common.get(b.c.GoatCidGuardClaimPath(Y,'EURUSD')),b.c.GoatChildMagicSalt()+'\r\n'+GMT0+'\r\n','B claimed Y');
 assert.equal(acct.common.get(a.c.GoatCidGuardClaimPath(M,'EURUSD')),a.c.GoatChildMagicSalt()+'\r\n'+GMT0+'\r\n','A claimed M');
 assert.notEqual(a.c.GoatChildMagicSalt(),b.c.GoatChildMagicSalt());
 assert.match(b.c.GoatCidGuardClaimPath(Y,'EURUSD'),/^GOAT\\CidGuard\\3000107825\\1210448821_EURUSD\.txt$/);
 assert.equal(a.entry(0),true,'terminal A: Y is claimed by terminal B on this login');
 acct.positions.push(pos(803,O));assert.equal(a.entry(0),false,'an unclaimed orphan still refuses on A');
 assert.equal(a.c.g_GoatCidGuardDetail,'orphan_magics='+O+' positions=803 orders=none');
 // A claim never moves: A does not overwrite B's claim file, and a claim by this same terminal is no exemption (1b).
 const before=new Map(acct.common);a.c.MAGIC1=Y;a.entry(0);assert.equal(acct.common.get(b.c.GoatCidGuardClaimPath(Y,'EURUSD')),before.get(b.c.GoatCidGuardClaimPath(Y,'EURUSD')));
 // Tester, optimization and forward passes never evaluate (no GlobalVariable read; backtests unchanged).
 const tester=terminal({tester:true,magic:M});tester.acct.positions=[pos(801,O)];
 assert.equal(tester.entry(0),true);assert.equal(tester.reads.gv,0);assert.deepEqual(tester.logs,[]);
 // The dashboard and Studio charts trade nothing and are never evaluated.
 for(const mode of [6,7]){const d=terminal({mode,magic:M});d.acct.positions=[pos(801,O)];assert.equal(d.c.GoatCidGuardRefuses(true),false);assert.equal(d.reads.gv,0);}
 ok();}

// 3. Existing-position management still runs while new sequences are refused. GoatTickBody's add-to-a-running-sequence
// branch is run as written: it never consults DashboardEntryAllowed, so the add still happens; only a new sequence or a
// virtual-to-real promotion (DashboardEntryAllowed) is refused.
{const t=terminal({magic:M});t.acct.positions=[pos(501,O),pos(502,M)];
 assert.equal(t.entry(0),false,'the guard refuses');assert.equal(t.c.DashboardTradeAllowed(0),true,'the add branch gate is unaffected');
 const BRANCH=region(main,'    if(Seq_Buy.Active)\n    {\n     if(buyMlpsExit)','//--------\n    if(Seq_Sell.Active)');
 for(const banned of ['DashboardEntryAllowed','GoatCidGuard'])assert.ok(!BRANCH.includes(banned),'the add branch never reads '+banned);
 const adds=[];
 Object.assign(t.c,{Engine_Mode:0,Engine_Single:1,buyMlpsExit:false,LastBuyTradeSignal:false,Mode_Lots_Prog:0,Lots_Prog_CumPartial:1,Lots_Prog_PeakSmart:2,Partial_Profit_Factor:0,
  Peak_Smart_Release_PC:0,ask:1.0850,bid:1.0848,GRID_VALID:3,GetSize:()=>0.0020,RSI_Mode:0,RSI_Disabled:0,RSI_Sig:-1,
  Sequence_Pause_News:false,Sequence_Pause_Bias_B:false,Trades_Skipped_News:0,Trades_Skipped_Bias_B:0,DashboardPortfolioPaused:false,
  Seq_Buy:{Active:true,Traded:true,Level_Last:1.0900,Level_Count:2,Size_Grid:0.0020,Level_Retrace:0,BiasRescueActive:false,
   Add_Level:p=>{adds.push(p);return true;},HandlePartialRetrace(){},HandlePeakSmartRetrace(){}}});
 vm.runInContext('(function(){'+js(BRANCH)+'})()',t.c);
 assert.deepEqual(adds,[1.0850],'the running sequence adds its next level while new sequences are refused');
 // The guard's code changes no position, order or sequence.
 for(const [name,body] of Object.entries(G))
  for(const banned of ['OrderSend','PositionClose','PositionModify','OrderDelete','CTrade','Add_Level','End_Sequence','CloseAllPositions','ExpertRemove','Seq_'])
   assert.ok(!body.includes(banned),'GoatCidGuard '+name+' must not call '+banned);
 // DashboardEntryAllowed is the gate of every new sequence and of every virtual-to-real promotion, and of nothing else:
 // four SignalEntryTrigger starts, B51's flat-only rule for a single (GoatSingleBothFree: both sides, a new sequence
 // too) and the two promotions in SEQUENCE::Add_Level.
 const calls=main.replace(/\/\/.*$/gm,'').split('\n').filter(l=>/DashboardEntryAllowed\(OP_(BUY|SELL)\)/.test(l)).map(l=>l.trim());
 assert.equal(calls.length,7);
 assert.equal(calls.filter(l=>/Seq_(Buy|Sell)(_Virtual)?\.Active/.test(l)&&/Mode_Trade/.test(l)).length,4,'SignalEntryTrigger: new real or virtual sequences');
 assert.equal(calls.filter(l=>l==='&& DashboardEntryAllowed(OP_BUY) && DashboardEntryAllowed(OP_SELL));').length,1,'GoatSingleBothFree: both sides');
 assert.equal(calls.filter(l=>/MustCheck_(Buy|Sell)\s*&&\s*DashboardEntryAllowed/.test(l)).length,2,'Add_Level: virtual-to-real promotion');
 const SIGNAL=bodyOf(main,'void SignalEntryTrigger()');assert.equal((SIGNAL.match(/DashboardEntryAllowed\(/g)||[]).length,4);
 // The guard is consulted at the entry gate (forced) and by the panel line (throttled); the status by the dashboard row.
 assert.equal(ENTRY.trim().split('\n')[0].trim(),'if(GoatCidGuardRefuses(true)) return false; // B46: a missing or duplicate CID record refuses new sequences (GoatCidGuardEvaluate)');
 const uses=main.split('\n').filter(l=>/GoatCidGuardRefuses\(|GoatCidGuardStatus\(\)/.test(l)&&!/^\s*(bool|string) GoatCidGuard/.test(l)&&!/^\s*\/\//.test(l)).map(l=>l.trim());
 assert.deepEqual(uses,[
  // B47: the add freeze (above the entry gate in the file) re-evaluates when its last check is older than GOAT_CID_ADD_RECHECK_MS.
  'GoatCidGuardRefuses(!g_GoatCidGuardChecked || GetTickCount()-g_GoatCidGuardCheckedMs>=GOAT_CID_ADD_RECHECK_MS);',
  'if(GoatCidGuardRefuses(true)) return false; // B46: a missing or duplicate CID record refuses new sequences (GoatCidGuardEvaluate)',
  'if(GoatCidGuardRefuses()) SetEdit(PanelDialog.m_edit_Info_2,"REFUSED: "+g_GoatCidGuardReason,clrRed,Font_Size); // B46: CID refusal on the panel',
  'if(GoatCidGuardStatus()!="") dashboard_status=GoatCidGuardStatus(); // B46: the dashboard row shows a CID refusal']);
 ok();}

// 4. Duplicate CID -> refused. Two records name this chart and symbol (GoatFindMagicByCid, unchanged in the pinned input
// header, would take whichever it meets first): new sequences are refused with cid_duplicate until one is removed.
{const t=terminal({magic:M});t.record(Y,'EURUSD',CHART);
 assert.equal(t.entry(0),false);assert.equal(t.c.g_GoatCidGuardReason,'cid_duplicate');assert.equal(t.c.GoatCidGuardStatus(),'CID Duplicate');
 const want='chart_cid='+t.c.GoatTruncateCidValue(CHART)+' record_magics='+Y+','+M+' records=GOAT_ID_<magic>_EURUSD_CID';
 assert.equal(t.c.g_GoatCidGuardDetail,want);
 assert.deepEqual(t.refusal(),['GOAT CID guard v1: refusal=cid_duplicate magic='+M+' symbol=EURUSD '+want
  +' new_sequences=refused management=continues resolve=keep_one_CID_record_for_this_chart_then_reattach']);
 assert.deepEqual(t.phases.map(p=>p.phase),['cid_duplicate']);
 t.gv.delete(KEY+'_ID_'+Y+'_EURUSD_'+CID);assert.equal(t.entry(0),true,'resolved');assert.match(t.refusal().at(-1),/cleared=cid_duplicate$/);
 // A duplicate outranks an orphan (the chart's own identity is in doubt first).
 const both=terminal({magic:M});both.record(Y,'EURUSD',CHART);both.acct.positions=[pos(501,O)];both.entry(0);assert.equal(both.c.g_GoatCidGuardReason,'cid_duplicate');
 // This chart's one record names another magic than the one it runs: refused too. (Its own record is restored first,
 // so this is two records, e.g. a hand-made record for the old magic while the chart runs a newly derived one.)
 const other=terminal({magic:M});other.gv.clear();other.record(O,'EURUSD',CHART);
 assert.equal(other.entry(0),false);assert.equal(other.c.g_GoatCidGuardReason,'cid_duplicate');
 assert.ok(other.gv.has(KEY+'_ID_'+M+'_EURUSD_'+CID),'its own record restored');
 // Not a duplicate: the same chart id under another symbol, or another chart's record on this symbol.
 const fine=terminal({magic:M});fine.record(Y,'GBPUSD',CHART);fine.record(O,'EURUSD',OTHER_CHART);assert.equal(fine.entry(0),true);
 ok();}

// 5. A dashboard launch or removal deletes every GOAT_ID_ record (GoatDeleteDashboardBusData). Running charts re-write
// their own CID record, so a sibling chart's positions are refused only until that sibling has run its check.
{const acct=account(),gv=new Map();
 const a=terminal({acct,gv,magic:Y,chart:OTHER_CHART}),b=terminal({acct,gv,magic:M});
 acct.positions=[pos(801,Y),pos(802,M)];
 assert.equal(a.entry(0),true);assert.equal(b.entry(0),true);
 for(const k of [...gv.keys()])if(k.startsWith(KEY+'_ID_'))gv.delete(k);
 assert.equal(b.entry(0),false,'right after the wipe, the sibling\'s positions have no record yet');
 assert.equal(b.c.g_GoatCidGuardReason,'orphan_suspected');assert.ok(gv.has(KEY+'_ID_'+M+'_EURUSD_'+CID),'b restored its own record');
 assert.ok(b.logs.includes('GOAT CID guard v1: restored this chart\'s missing CID record GOAT_ID_'+M+'_EURUSD_CID'));
 assert.equal(a.entry(0),true,'a restores its record');assert.equal(gv.get(KEY+'_ID_'+Y+'_EURUSD_'+CID),Number(a.c.GoatTruncateCidValue(OTHER_CHART)));
 assert.equal(b.entry(0),true,'and b clears');assert.match(b.refusal().at(-1),/cleared=orphan_suspected$/);
 ok();}

// 6. Re-check cadence: an entry decision always re-evaluates; the panel's per-second call re-reads at most every 5 s.
{const t=terminal({magic:M});
 assert.equal(t.c.GoatCidGuardRefuses(),false);const first=t.reads.gv;
 t.acct.positions=[pos(501,O)];t.c.now+=RECHECK-1;assert.equal(t.c.GoatCidGuardRefuses(),false,'cached within 5 s');assert.equal(t.reads.gv,first);
 t.c.now+=1;assert.equal(t.c.GoatCidGuardRefuses(),true,'re-read at 5 s');
 t.acct.positions=[];assert.equal(t.c.GoatCidGuardRefuses(),true,'cached');assert.equal(t.c.GoatCidGuardRefuses(true),false,'forced');
 ok();}

// 7. Source pins: the build identity (B53); the input header (contract pin, and GoatFindMagicByCid in it) is unchanged.
{assert.match(main,/^#define   GOAT_BUILD_ID "V1\.49-BETA17-60"$/m);assert.match(main,/^#define   GOAT_BUILD_MARKER "B60"$/m); // B60 marks-interval: the build identity
 const sha=crypto.createHash('sha256').update(fs.readFileSync(path.join(ROOT,'GOAT_Inputs_Definitions.mqh'))).digest('hex');
 const deps=JSON.parse(fs.readFileSync(path.join(ROOT,'controller/contracts/v149/dependencies.json'),'utf8').replace(/^\uFEFF/,''));
 assert.equal(sha,deps.header_sha256,'the input contract pins this GOAT_Inputs_Definitions.mqh (B49a changes it; test_b49a_no_drift.cjs)');
 // No new input, and the guard's claim files stay inside Common\Files\GOAT\CidGuard.
 assert.ok(!/cidg|CidGuard/i.test(main.split('\n').filter(l=>/^\s*s?input\b/.test(l)).join('\n')),'no B46/B47 input');
 assert.match(G.claimPath,/return "GOAT\\\\CidGuard\\\\"\+/);
 ok();}

// ---- B47 (Claude-Mac's B46 review): the remaining masking paths ----
const claimPath=(t,m)=>t.c.GoatCidGuardClaimPath(m,'EURUSD');
const addLogs=t=>t.logs.filter(l=>l.startsWith('GOAT CID guard v1: add_frozen='));

// 8. Stale CID records no longer mask an orphan. A record maps its magic only while its chart is open in this terminal
// with an EA on it (ChartFirst/ChartNext, compared as the truncated id the record stores; B58: a fresh liveness stamp).
{const closed=terminal({magic:M,charts:[{id:CHART,expert:'GOAT V1.49'}]});closed.record(O,'EURUSD',OTHER_CHART);closed.acct.positions=[pos(501,O)];
 assert.equal(closed.entry(0),false,'the record\'s chart was closed with trades open: refused');
 assert.equal(closed.c.g_GoatCidGuardDetail,'orphan_magics='+O+' positions=501 orders=none stale_records='+O);
 // The chart is reopened under a new chart id (MT5 gives a new chart a new id): the old record still names the old id.
 closed.c.charts.push({id:128604373052199999n,expert:'GOAT V1.49'});assert.equal(closed.entry(0),false,'reopened under a new id: still refused');
 // The record's chart open again: it maps, and the refusal clears.
 closed.c.charts.push({id:OTHER_CHART,expert:'GOAT V1.49'});assert.equal(closed.entry(0),true);assert.match(closed.refusal().at(-1),/cleared=orphan_suspected$/);
 // The chart is open but its EA was removed: the record maps nothing.
 const bare=terminal({magic:M,charts:[{id:CHART,expert:'GOAT V1.49'},{id:OTHER_CHART,expert:''}]});bare.record(O,'EURUSD',OTHER_CHART);bare.acct.positions=[pos(501,O,'manual note')];
 assert.equal(bare.entry(0),false,'chart open without an EA: refused (the record itself is GOAT evidence)');
 // A record of any symbol still maps while its chart is live (normal multi-chart use, B46 section 2 unchanged).
 const live=terminal({magic:M});live.record(O,'GBPUSD',OTHER_CHART);live.acct.positions=[pos(501,O)];assert.equal(live.entry(0),true);
 // The walk compares truncated ids: an 18-digit chart id matches the 16-digit value its record stores.
 assert.equal(live.c.GoatTruncateCidValue(OTHER_CHART),8604373052183077);
 // The walk is bounded.
 const many=terminal({magic:M,charts:Array.from({length:1500},(_,i)=>({id:128604373052100000n+BigInt(i),expert:'GOAT V1.49'})).concat([{id:CHART,expert:'GOAT V1.49'}])});
 const ids=[];many.c.GoatCidGuardLiveCharts(ids);assert.equal(ids.length,DEFS.GOAT_CID_CHART_WALK_MAX);
 ok();}

// 9. Claims carry a heartbeat (TimeGMT, the PC's one clock), re-stamped every 5 s from OnTimer; a claim older than
// GOAT_CID_CLAIM_STALE_SEC is unowned, and a stamp more than GOAT_CID_CLAIM_FUTURE_SEC ahead is unreadable.
{const acct=account(),a=terminal({acct,magic:M}),b=terminal({acct,dataPath:DATA_B,chart:OTHER_CHART,magic:Y});
 acct.positions=[pos(801,Y),pos(802,M)];
 b.c.GoatCidGuardHeartbeat();a.c.GoatCidGuardHeartbeat();
 assert.equal(acct.common.get(claimPath(b,Y)),b.c.GoatChildMagicSalt()+'\r\n'+GMT0+'\r\n','the timer heartbeat writes the claim');
 assert.equal(a.entry(0),true,'B\'s fresh claim exempts Y on A');
 acct.clock.gmt+=DEFS.GOAT_CID_CLAIM_STALE_SEC;assert.equal(a.entry(0),true,'exactly 180 s old: still owned');
 acct.clock.gmt+=1;assert.equal(a.entry(0),false,'B\'s chart stopped its heartbeat 181 s ago: unowned, refused');
 assert.equal(a.c.g_GoatCidGuardDetail,'orphan_magics='+Y+' positions=801 orders=none claims='+Y+':stale');
 // B's heartbeat: at most every 5 s (no write 4.999 s after the last), then it re-stamps and A clears.
 const w=b.reads.writes;b.c.now+=DEFS.GOAT_CID_CLAIM_HEARTBEAT_MS-1;b.c.GoatCidGuardHeartbeat();assert.equal(b.reads.writes,w,'no write within 5 s');
 b.c.now+=1;b.c.GoatCidGuardHeartbeat();assert.equal(b.reads.writes,w+1,'re-stamped at 5 s');
 assert.equal(acct.common.get(claimPath(b,Y)),b.c.GoatChildMagicSalt()+'\r\n'+(GMT0+181)+'\r\n');
 assert.equal(a.entry(0),true,'fresh again');assert.match(a.refusal().at(-1),/cleared=orphan_suspected$/);
 // Clock skew on one PC (the clock stepped back): a stamp up to 30 s ahead is fresh, further ahead is unreadable.
 acct.common.set(claimPath(b,Y),b.c.GoatChildMagicSalt()+'\r\n'+(acct.clock.gmt+DEFS.GOAT_CID_CLAIM_FUTURE_SEC)+'\r\n');assert.equal(a.entry(0),true,'30 s ahead: fresh');
 acct.common.set(claimPath(b,Y),b.c.GoatChildMagicSalt()+'\r\n'+(acct.clock.gmt+DEFS.GOAT_CID_CLAIM_FUTURE_SEC+1)+'\r\n');assert.equal(a.entry(0),false,'31 s ahead: unreadable');
 assert.match(a.c.g_GoatCidGuardDetail,/ claims=1210448821:unreadable$/);
 // A stale claim by another terminal is taken over by the chart that runs the magic; a fresh one never is.
 const c2=terminal({acct,dataPath:DATA_B,chart:OTHER_CHART,magic:Y});
 acct.common.set(claimPath(b,Y),a.c.GoatChildMagicSalt()+'\r\n'+(acct.clock.gmt-DEFS.GOAT_CID_CLAIM_STALE_SEC-1)+'\r\n');c2.c.GoatCidGuardHeartbeat();
 assert.equal(acct.common.get(claimPath(b,Y)),b.c.GoatChildMagicSalt()+'\r\n'+acct.clock.gmt+'\r\n','stale claim re-stamped by its running chart');
 const fresh=a.c.GoatChildMagicSalt()+'\r\n'+acct.clock.gmt+'\r\n';acct.common.set(claimPath(b,Y),fresh);c2.c.now+=DEFS.GOAT_CID_CLAIM_HEARTBEAT_MS;c2.c.GoatCidGuardHeartbeat();
 assert.equal(acct.common.get(claimPath(b,Y)),fresh,'another terminal\'s fresh claim is never overwritten');
 // The source clock is TimeGMT() for both the stamp and the age, and the heartbeat runs on the timer.
 assert.ok(G.claim.includes('IntegerToString((long)TimeGMT())')&&G.claimRead.includes('(long)TimeGMT()-cidg_stamp'));
 for(const body of Object.values(G))assert.ok(!/TimeCurrent|TimeLocal|TimeTradeServer/.test(body),'one clock: TimeGMT only');
 const TIMER=bodyOf(main,'void GoatTimerBody(void)');
 assert.match(TIMER,/    GOATDeviceActivationTimer\(\);\n    return;\n   \}\n   GoatCidGuardHeartbeat\(\); \/\/ B47: /,'the heartbeat runs on every timer tick after the activation-only return');
 ok();}

// 10. An unreadable claim (cannot be opened, empty, no stamp, a B46 one-line claim) is GOAT evidence with no owner: it
// refuses. It never counts as "no claim".
{const base=terminal({magic:M});base.acct.positions=[pos(501,O,'manual note')];
 assert.equal(base.entry(0),true,'no claim, no record, no GOAT comment: not a GOAT magic');
 const cases=[['locked (cannot be opened)',t=>{t.acct.common.set(claimPath(t,O),'x\r\n'+GMT0+'\r\n');t.acct.locked.add(claimPath(t,O));}],
  ['empty',t=>t.acct.common.set(claimPath(t,O),'')],
  ['no stamp (a B46 claim)',t=>t.acct.common.set(claimPath(t,O),'3000107825@1179426635')],
  ['garbled stamp',t=>t.acct.common.set(claimPath(t,O),'3000107825@1179426635\r\n17920x0000\r\n')],
  ['no owner',t=>t.acct.common.set(claimPath(t,O),'\r\n'+GMT0+'\r\n')]];
 for(const [label,setup] of cases){const t=terminal({magic:M});t.acct.positions=[pos(501,O,'manual note')];setup(t);
  assert.equal(t.entry(0),false,label);assert.equal(t.c.g_GoatCidGuardDetail,'orphan_magics='+O+' positions=501 orders=none claims='+O+':unreadable',label);}
 ok();}

// 11. No claim is written while the account login is 0 (not yet connected); it is written once the login is known.
{const t=terminal({magic:M,login:0});t.c.GoatCidGuardHeartbeat();t.entry(0);
 assert.equal(t.acct.common.size,0);assert.equal(t.reads.writes,0);
 t.c.login=LOGIN;t.c.GoatCidGuardHeartbeat();assert.ok(t.acct.common.has(claimPath(t,M)));assert.match(claimPath(t,M),/^GOAT\\CidGuard\\3000107825\\/);
 for(const opts of [{tester:true},{mode:6},{mode:7}]){const x=terminal({magic:M,...opts});x.c.GoatCidGuardHeartbeat();assert.equal(x.reads.writes,0,JSON.stringify(opts));}
 ok();}

// 12. Under cid_duplicate the running sequence's adds (grid and rescue: every real SEQUENCE::Add_Level) are frozen and
// logged once per side; closes, stops, trailing and MLPS never consult the freeze. orphan_suspected does not freeze.
{const t=terminal({magic:M});
 assert.equal(t.c.GoatCidGuardAddFrozen(0,3),false,'no duplicate: adds run');assert.deepEqual(addLogs(t),[]);
 t.record(Y,'EURUSD',CHART);
 t.c.now+=DEFS.GOAT_CID_ADD_RECHECK_MS-1;assert.equal(t.c.GoatCidGuardAddFrozen(0,3),false,'within 1 s the cached state holds');
 t.c.now+=1;assert.equal(t.c.GoatCidGuardAddFrozen(0,3),true,'re-evaluated at 1 s: frozen');
 assert.equal(t.c.GoatCidGuardAddFrozen(0,4),true);assert.equal(t.c.GoatCidGuardAddFrozen(1,2),true);
 assert.deepEqual(addLogs(t),['GOAT CID guard v1: add_frozen=cid_duplicate side=BUY magic='+M+' symbol=EURUSD level=3 '+t.c.g_GoatCidGuardDetail+' closes_stops_trailing=continue',
  'GOAT CID guard v1: add_frozen=cid_duplicate side=SELL magic='+M+' symbol=EURUSD level=2 '+t.c.g_GoatCidGuardDetail+' closes_stops_trailing=continue'],'once per side');
 assert.deepEqual(t.phases.map(p=>p.phase),['cid_duplicate','add_frozen','add_frozen']);
 t.gv.delete(KEY+'_ID_'+Y+'_EURUSD_'+CID);t.c.now+=DEFS.GOAT_CID_ADD_RECHECK_MS;
 assert.equal(t.c.GoatCidGuardAddFrozen(0,4),false,'resolved: adds run again');
 t.record(Y,'EURUSD',CHART);t.c.now+=DEFS.GOAT_CID_ADD_RECHECK_MS;assert.equal(t.c.GoatCidGuardAddFrozen(0,4),true);assert.equal(addLogs(t).length,3,'a new episode logs again');
 const orphan=terminal({magic:M});orphan.acct.positions=[pos(501,O)];assert.equal(orphan.c.GoatCidGuardAddFrozen(0,3),false,'orphan_suspected: the chart\'s own sequence keeps adding');
 assert.equal(orphan.c.g_GoatCidGuardReason,'orphan_suspected');
 const tester=terminal({tester:true,magic:M});tester.record(Y,'EURUSD',CHART);assert.equal(tester.c.GoatCidGuardAddFrozen(0,3),false,'never in the tester');
 // Where it sits: the first statement of SEQUENCE::Add_Level after the expiry check, for real sequences only. Every
 // order goes through it: OpenPosition's one caller is Add_Level, which also counts the rescue adds.
 const ADD=bodyOf(main,'   bool Add_Level(double Level_New)');
 assert.deepEqual(ADD.split('\n').filter(l=>l.trim()&&!/^\s*\/\//.test(l)).slice(0,2).map(l=>l.trim().slice(0,40)),
  ['if(TimeCurrent()>Expiry) {if(GoatExpiryM','if(!Virtual && GoatCidGuardAddFrozen(dir']);   // B49b PR-2 (F1 full): live, an expired build adds nothing (test_b49b_f1.cjs)
 assert.ok(ADD.includes('    if(!Virtual && GoatCidGuardAddFrozen(dir,Level_Count+1)) return false; // B47: '));
 assert.ok(ADD.includes('OpenPosition(dir,MAGIC1,')&&ADD.includes('BiasRescuePositiveAdds++'));
 // B50 (A1): the single's entry, GoatSingleOpen, is OpenPosition's other caller; it consults the freeze first too.
 const SINGLE=bodyOf(main,'bool GoatSingleOpen(SEQUENCE &s,double price)');
 const freeze=SINGLE.indexOf('   if(GoatCidGuardAddFrozen(s.dir,s.Level_Count+1)) return false; // B47: ');
 assert.ok(freeze>=0&&freeze<SINGLE.indexOf('OpenPosition(s.dir,MAGIC1,'),'GoatSingleOpen: the freeze before the order');
 assert.equal((main.match(/\bOpenPosition\(/g)||[]).length,3,'OpenPosition: defined once, called in Add_Level and GoatSingleOpen (B50)');
 assert.equal((main.match(/GoatCidGuardAddFrozen\(/g)||[]).length,4,'the freeze: defined once, called in Add_Level, GoatSingleOpen (B50) and the single\'s partial (B51)');
 ok();}

// 13. B49a (B48): the daily CID touch. MT5 drops a GlobalVariable after 4 weeks without access, so once per UTC day
// the timer heartbeat re-sets this chart's own record to its own value (a missing one is restored to this chart's id).
// A failed write is logged once and retried no sooner than 60 s. Live charts only, through the B47 heartbeat.
{const DAY=86400,own=KEY+'_ID_'+M+'_EURUSD_'+CID;
 assert.equal(DEFS.GOAT_CID_TOUCH_RETRY_MS,60000);
 const touchLogs=t=>t.logs.filter(l=>l.startsWith('GOAT CID touch: '));
 const t=terminal({magic:M});const value=t.gv.get(own);assert.ok(value>0,'OnInit wrote the record');
 const sets=()=>t.reads.gvSet||0;
 t.c.GoatCidGuardHeartbeat();
 assert.equal(sets(),1,'the first heartbeat of the UTC day re-sets the record');assert.equal(t.gv.get(own),value,'to its own value');
 assert.equal(t.reads.gvFlush,1,'and flushes it to disk (Ops/Mac GOAT-EA#264: a hard kill keeps the renewal)');
 assert.deepEqual(touchLogs(t),['GOAT CID touch: renewed '+own+' for UTC day 2026.10.15']);
 t.c.now+=DEFS.GOAT_CID_CLAIM_HEARTBEAT_MS;t.acct.clock.gmt+=DAY/2;t.c.GoatCidGuardHeartbeat();
 assert.equal(sets(),1,'not again the same UTC day');
 t.acct.clock.gmt+=DAY/2;t.c.now+=DEFS.GOAT_CID_CLAIM_HEARTBEAT_MS;t.c.GoatCidGuardHeartbeat();
 assert.equal(sets(),2,'once on the next UTC day');assert.equal(touchLogs(t).at(-1),'GOAT CID touch: renewed '+own+' for UTC day 2026.10.16');
 // A missing record (dropped by MT5) is restored to this chart's id, the value GoatCidGuardEvaluate writes.
 t.gv.delete(own);t.acct.clock.gmt+=DAY;t.c.GoatCidGuardHeartbeat();
 assert.equal(t.gv.get(own),Number(t.c.GoatTruncateCidValue(CHART)));
 assert.equal(touchLogs(t).at(-1),'GOAT CID touch: restored missing '+own+' for UTC day 2026.10.17');
 // A refused write: logged once, retried no sooner than 60 s, and the day is only marked once a write succeeds.
 t.acct.clock.gmt+=DAY;t.c.gvSetFails=true;const before=sets();
 t.c.GoatCidGuardHeartbeat();assert.equal(sets(),before+1);
 assert.equal(touchLogs(t).at(-1),'GOAT CID touch: write failed for '+own+' (error 4501); retrying');
 assert.equal(t.reads.gvFlush,3,'a refused write is not flushed');
 t.c.now+=DEFS.GOAT_CID_TOUCH_RETRY_MS-1;t.c.GoatCidGuardHeartbeat();assert.equal(sets(),before+1,'no retry within 60 s');
 t.c.now+=1;t.c.GoatCidGuardHeartbeat();assert.equal(sets(),before+2,'retried at 60 s');
 assert.equal(touchLogs(t).filter(l=>l.includes('write failed')).length,1,'the failure is logged once');
 t.c.gvSetFails=false;t.c.now+=DEFS.GOAT_CID_TOUCH_RETRY_MS;t.c.GoatCidGuardHeartbeat();assert.equal(sets(),before+3);
 assert.equal(touchLogs(t).at(-1),'GOAT CID touch: renewed '+own+' for UTC day 2026.10.18');
 t.c.now+=DEFS.GOAT_CID_TOUCH_RETRY_MS;t.c.GoatCidGuardHeartbeat();assert.equal(sets(),before+3,'done for the day');
 // Claude-Mac GOAT-EA#264 P2: a record wiped between the check and the read is never re-set to 0 (that would orphan
 // this chart's positions at the next restart); the touch skips, and the next heartbeat restores it to the chart id.
 {const w=terminal({magic:M}),wsets=()=>w.reads.gvSet||0;
  w.c.wipeAfterCheck=own;w.c.GoatCidGuardHeartbeat();
  assert.equal(wsets(),0,'no write after the record vanished between check and read');assert.equal(w.gv.has(own),false);
  assert.equal(w.c.g_GoatCidTouchedDay,0,'the day is not marked');
  w.c.now+=DEFS.GOAT_CID_CLAIM_HEARTBEAT_MS;w.c.GoatCidGuardHeartbeat();
  assert.equal(w.gv.get(own),Number(w.c.GoatTruncateCidValue(CHART)),'the next heartbeat restores the chart id, never 0');
  // A record that holds 0 or less is not renewed either (it is not this chart's id).
  const z=terminal({magic:M});z.gv.set(own,0);z.c.GoatCidGuardHeartbeat();
  assert.equal(z.reads.gvSet||0,0,'a 0 record is never re-set');assert.equal(z.gv.get(own),0);}
 // Never in the tester, a batch or the dashboard (the B47 heartbeat returns first), and never without a magic.
 for(const opts of [{tester:true,magic:M},{mode:6,magic:M},{mode:7,magic:M},{magic:0}]){
  const x=terminal(opts);x.c.GoatCidGuardHeartbeat();assert.equal(x.reads.gvSet||0,0,JSON.stringify(opts));
 }
 // Where it runs: GoatCidGuardHeartbeat, which only GoatTimerBody calls, so it needs no tick.
 assert.ok(G.heartbeat.includes('   GoatCidDailyTouch(); // B49a (B48): the daily CID record touch'));
 assert.equal((main.match(/\bGoatCidDailyTouch\(/g)||[]).length,2,'GoatCidDailyTouch: defined once, called once (the heartbeat)');
 assert.equal((main.match(/\bGoatCidGuardHeartbeat\(\);/g)||[]).length,1,'the heartbeat: called once');
 assert.ok(bodyOf(main,'void GoatTimerBody(void)').includes('GoatCidGuardHeartbeat();'),'from the timer');
 ok();}

// 14. B58 chart-reads (GOAT-EA#394; Claude-Mac goatai#2943 7469552948 item 1): the walk never waits on the terminal's main
// thread. A chart is live when its own GOAT.LIVE.<id> stamp (TimeGMT) is no older than GOAT_CID_CLAIM_STALE_SEC and no
// further ahead than GOAT_CID_CLAIM_FUTURE_SEC, the claim file's bounds; ChartGetString is never called (it throws here).
{const S=DEFS.GOAT_CID_CLAIM_STALE_SEC,F=DEFS.GOAT_CID_CLAIM_FUTURE_SEC,stamp=id=>'GOAT.LIVE.'+String(id);
 assert.equal(S,180);assert.equal(F,30);
 // 14a. A sibling that stopped stamping (hung in a call, or its EA ended without OnDeinit) maps its record until the
 // bound and not after: its positions then count as orphans and new sequences here are refused.
 for(const [age,live] of [[0,true],[S,true],[S+1,false],[-F,true],[-F-1,false],[null,false]]){
  const t=terminal({magic:M,charts:[{id:CHART,expert:'GOAT V1.49'},{id:OTHER_CHART,expert:'GOAT V1.49',stampAge:age}]});
  t.record(O,'EURUSD',OTHER_CHART);t.acct.positions=[pos(501,O)];
  assert.equal(t.entry(0),live,'sibling stamp age '+age+(live?': live, its record maps':': not live, refused'));
  if(!live)assert.equal(t.c.g_GoatCidGuardDetail,'orphan_magics='+O+' positions=501 orders=none stale_records='+O,'age '+age);
 }
 // 14b. The evaluation stamps this chart first (TimeGMT, a temporary GV), so an entry decision needs no heartbeat.
 {const t=terminal({magic:M});assert.equal(t.entry(0),true);
  assert.equal(t.gv.get(stamp(CHART)),GMT0,'this chart stamped with TimeGMT()');assert.ok(t.c.temps.has(stamp(CHART)),'as a temporary GV');
  assert.equal(t.reads.liveSet,1);assert.equal(t.reads.liveTemp,1);
  // At most once a second, whoever asks (the evaluation or the heartbeat).
  t.c.now+=LIVE_MS-1;t.acct.clock.gmt+=1;t.c.GoatCidGuardRefuses(true);t.c.GoatCidGuardHeartbeat();assert.equal(t.reads.liveSet,1,'not within 1 s');
  t.c.now+=1;t.c.GoatCidGuardHeartbeat();assert.equal(t.reads.liveSet,2,'again at 1 s');assert.equal(t.gv.get(stamp(CHART)),GMT0+1);
  assert.equal(t.reads.liveTemp,1,'created once; later stamps only set it');
  // A refused write is retried at the next call, not a second later.
  t.c.gvSetFails=true;t.c.now+=LIVE_MS;t.c.GoatLiveStampTouch();t.c.gvSetFails=false;t.c.GoatLiveStampTouch();assert.equal(t.reads.liveSet,4);}
 // A failed temporary creation writes nothing (GlobalVariableSet would create a persistent GV, kept in gvariables.dat)
 // and is retried at the next call (Codex goatai#2943 7470465936).
 {const t=terminal({magic:M});t.c.tempFails=true;t.c.GoatLiveStampTouch();
  assert.equal(t.reads.liveSet||0,0,'no Set without the temporary GV');assert.equal(t.gv.has(stamp(CHART)),false);assert.equal(t.c.g_GoatLiveStamped,false,'not marked stamped');
  t.c.tempFails=false;t.c.GoatLiveStampTouch();assert.equal(t.reads.liveSet,1,'retried at the next call');assert.ok(t.c.temps.has(stamp(CHART)),'as a temporary GV');
  assert.equal(t.gv.get(stamp(CHART)),GMT0);}
 // 14c. The timer heartbeat stamps a live trading chart; never the tester, a batch or dashboard chart, or magic 0.
 {const t=terminal({magic:M});t.c.GoatCidGuardHeartbeat();assert.equal(t.gv.get(stamp(CHART)),GMT0);assert.equal(t.reads.liveSet,1);
  for(const opts of [{tester:true,magic:M},{mode:6,magic:M},{mode:7,magic:M},{magic:0}]){
   const x=terminal(opts);x.c.GoatCidGuardHeartbeat();x.c.GoatCidGuardRefuses(true);
   assert.equal(x.reads.liveSet||0,0,JSON.stringify(opts));assert.equal(x.gv.has(stamp(CHART)),false,JSON.stringify(opts));}}
 // 14d. OnDeinit: the stamp goes when the EA leaves the chart; a re-init on the same chart keeps it.
 for(const [reason,kept] of [['REASON_REMOVE',false],['REASON_CHARTCLOSE',false],['REASON_TEMPLATE',false],['REASON_PROGRAM',false],
   ['REASON_INITFAILED',false],['REASON_CLOSE',false],['REASON_PARAMETERS',true],['REASON_CHARTCHANGE',true],['REASON_RECOMPILE',true],['REASON_ACCOUNT',true]]){
  const t=terminal({magic:M});t.c.GoatCidGuardHeartbeat();t.c.GoatLiveStampClear(REASONS[reason]);
  assert.equal(t.gv.has(stamp(CHART)),kept,reason);
  if(!kept){t.c.now+=1;t.c.GoatLiveStampTouch();assert.equal(t.gv.get(stamp(CHART)),GMT0,reason+': the next stamp is not throttled by the old one');}
 }
 // 14e. Where it runs: the stamp before the walk in the evaluation, in the heartbeat, and the clear in OnDeinit; the walk
 // reads the stamp; the direction guard's owner check reads no chart either (GOAT_LIVE_STAMPS, defined before its include).
 assert.ok(G.evaluate.includes('   GoatLiveStampTouch(); // B58 chart-reads')&&G.evaluate.indexOf('GoatLiveStampTouch()')<G.evaluate.indexOf('GoatCidGuardLiveCharts(cidg_live)'));
 assert.ok(G.heartbeat.includes('   GoatLiveStampTouch(); // B58 chart-reads'));
 assert.ok(bodyOf(main,'void OnDeinit(const int reason)').includes('   GoatLiveStampClear(reason); // B58 chart-reads'));
 assert.ok(G.liveCharts.includes('if(!GoatLiveStampFresh(cidg_c)) continue;')&&!/ChartGetString|ChartGetInteger|ObjectGet/.test(G.liveCharts.replace(/\/\/[^\n]*/g,'')),'the walk reads no chart (comments aside)');
 const dg=read('GOAT_DirectionGuard.mqh'),owner=bodyOf(dg,'bool GuardOwnerAlive(const double token)');
 assert.ok(/#ifdef GOAT_LIVE_STAMPS[^\n]*\n\s*if\(chart==chart_id\) return true;[^\n]*\n#else/.test(owner),'under GOAT_LIVE_STAMPS an open owner chart is alive');
 assert.ok(main.indexOf('#define GOAT_LIVE_STAMPS')>=0&&main.indexOf('#define GOAT_LIVE_STAMPS')<main.indexOf('#include \"GOAT_DirectionGuard.mqh\"'),'defined before the include');
 // 14f. The direction guard never reclaims a lock on a stamp (Codex goatai#2943 7470465936; Claude-Mac 7470482212: a
 // missing or unreadable stamp is owner alive, and a reclaim needs positive evidence and a fence). Two charts of one
 // terminal run the production GoatDirectionGuardBegin, GoatGuardClaim and GuardOwnerAlive (its GOAT_LIVE_STAMPS branch)
 // over one GlobalVariable store. A wins the claim; B runs its whole Begin just before A marks its request pending (A's
 // GlobalVariableSet of its PB field). The pending files are modelled per request, as in test_direction_guard.cjs's
 // adapter: their check-then-write is not atomic across two EA threads, so the claim alone must keep B out. While A's
 // chart is open and its token record matches, B is refused whatever A's stamp is: absent, one second past the bound,
 // or fresh. Only a closed chart frees the lock, as B57's ChartGetString did for a chart without an EA.
 {const dg=read('GOAT_DirectionGuard.mqh'),core=read('GOAT_DirectionGuardCore.mqh');
  const live=dg.replace(/#ifdef GOAT_LIVE_STAMPS[^\n]*\n([\s\S]*?)#else[^\n]*\n[\s\S]*?#endif[^\n]*\n/g,'$1');   // main defines GOAT_LIVE_STAMPS
  // The bool GlobalVariableGet(name,&value) overload becomes a setter callback (its first argument may hold a call).
  const getRef=t=>{let out='',i=0;for(;;){const k=t.indexOf('GlobalVariableGet(',i);if(k<0)return out+t.slice(i);
   let d=1,j=k+18,comma=-1;for(;d;j++){const ch=t[j];if(ch==='(')d++;else if(ch===')')d--;else if(ch===','&&d===1)comma=j;}
   out+=t.slice(i,k)+(comma<0?t.slice(k,j):'GlobalVariableGetRef('+t.slice(k+18,comma)+',v=>'+t.slice(comma+1,j-1).trim()+'=v)');i=j;}};
  const part=(text,sig,name,args)=>'function '+name+'('+args.join(',')+'){'+getRef(js(bodyOf(text,sig)))+'}\n';
  const dgCode=part(live,'string GoatGuardOwnerKey(const double token,const string field)','GoatGuardOwnerKey',['token','field'])
   +part(live,'bool GuardStoreEnsure(const string key)','GuardStoreEnsure',['key'])+part(live,'double GuardStoreRead(const string key)','GuardStoreRead',['key'])
   +part(live,'bool GuardStoreCAS(const string key,const double value,const double expected)','GuardStoreCAS',['key','value','expected'])
   +part(live,'bool GuardOwnerPending(const double token,const int direction)','GuardOwnerPending',['token','direction'])
   +part(live,'bool GuardOwnerAlive(const double token)','GuardOwnerAlive',['token'])
   +part(core,'bool GoatGuardClaim(const string key,const double token,const int direction)','GoatGuardClaim',['key','token','direction'])
   +part(core,'bool GoatGuardRelease(const string key,const double token,const int direction)','GoatGuardRelease',['key','token','direction'])
   +part(live,'bool GoatDirectionGuardBegin(const int direction,const bool already_traded)','GoatDirectionGuardBegin',['direction','already_traded'])
   +part(live,'void GoatDirectionGuardEnd(const int direction)','GoatDirectionGuardEnd',['direction'])
   // The production stamp reader too, so a mutant that reads it here runs against the real bound.
   +fn('GoatLiveStampName',['live_chart'],G.liveName)+part(main,'bool GoatLiveStampFresh(const long live_chart)','GoatLiveStampFresh',['live_chart']);
  const A_ID=1001,B_ID=1002,KB='GOAT.DG2.K.B';   // small chart ids: high word 0 (the JS shift is 32-bit)
  let gv,files,open,gmt;const failRead=new Set();
  const reset=()=>{gv=new Map();files=new Set();open=[A_ID,B_ID];gmt=GMT0;
   for(const [id,token] of [[A_ID,1],[B_ID,2]]){for(const f of ['H','PB','PS'])gv.set('GOAT.DG2.O.'+token+'.'+f,0);gv.set('GOAT.DG2.O.'+token+'.L',id);gv.set('GOAT.DG2.C.'+id,token);}};
  const chart=(id,token)=>{const c={OP_BUY:0,OP_SELL:1,DashboardExposurePolicyMode:1,GOAT_EXPOSURE_SYMBOL_DIRECTION:1,MQL_TESTER:1,TERMINAL_CONNECTED:1,
    ACCOUNT_MARGIN_MODE:10,ACCOUNT_MARGIN_MODE_RETAIL_HEDGING:2,AccountInfoInteger:()=>2,MQLInfoInteger:()=>false,TerminalInfoInteger:()=>true,
    GoatPortfolioGVName:n=>'GOAT.P.'+n,DoubleToString:v=>String(v),IntegerToString:v=>String(v),TimeGMT:()=>gmt,
    GOAT_CID_CLAIM_STALE_SEC:DEFS.GOAT_CID_CLAIM_STALE_SEC,GOAT_CID_CLAIM_FUTURE_SEC:DEFS.GOAT_CID_CLAIM_FUTURE_SEC,
    GlobalVariableCheck:k=>gv.has(k),GlobalVariableGet:k=>gv.has(k)?gv.get(k):0,GlobalVariableGetRef:(k,set)=>{if(failRead.has(k)||!gv.has(k))return false;set(gv.get(k));return true;},
    GlobalVariableTemp:k=>{if(gv.has(k))return false;gv.set(k,0);return true;},GlobalVariableSet:(k,v)=>{c.beforeSet(k,v);gv.set(k,v);return 1;},beforeSet:()=>{},
    GlobalVariableSetOnCondition:(k,v,e)=>{if(!gv.has(k)||gv.get(k)!==e)return false;gv.set(k,v);return true;},
    ChartFirst:()=>open.length?open[0]:-1,ChartNext:x=>{const i=open.indexOf(x);return i>=0&&i+1<open.length?open[i+1]:-1;},
    ChartGetString:()=>{throw new Error('B58 chart-reads: ChartGetString is never called (GOAT-EA#394)');},
    GuardActualExposure:()=>false,GoatDirectionGuardInit:()=>true,GoatDirectionGuardStatus:()=>{},
    GoatGuardDurablePending:d=>[...files].some(f=>f.endsWith(':'+d)),GoatGuardWritePending:d=>{files.add(id+':'+d);return true;},
    GoatGuardPendingPath:d=>id+':'+d,FileIsExist:p=>files.has(p),
    g_direction_guard_token:token,g_direction_guard_keys:[KB,'GOAT.DG2.K.S'],g_direction_guard_held:[false,false],g_direction_guard_pending_order:[0,0],
    g_direction_guard_tracking:[false,false],g_direction_guard_manual_reconcile:[false,false],g_direction_guard_current_request:false};
   vm.runInNewContext(dgCode,c);return c;};
  for(const [label,age] of [['absent',null],['one second past the bound',DEFS.GOAT_CID_CLAIM_STALE_SEC+1],['fresh',0]]){
   reset();if(age!==null)gv.set('GOAT.LIVE.'+A_ID,gmt-age);
   const a=chart(A_ID,1),b=chart(B_ID,2);let bBegan=null;
   a.beforeSet=(k,v)=>{if(k==='GOAT.DG2.O.1.PB'&&v===1&&bBegan===null)bBegan=b.GoatDirectionGuardBegin(0,false);};
   const aBegan=a.GoatDirectionGuardBegin(0,false);
   assert.equal(bBegan,false,'A\'s stamp '+label+': B is refused while A\'s chart is open and its token matches');
   assert.equal(aBegan,true,'A\'s stamp '+label+': A goes on');assert.equal(gv.get(KB),1,'A\'s stamp '+label+': the lock stays A\'s');
   assert.equal(gv.get('GOAT.DG2.O.2.PB'),0,'B marked nothing pending');}
  // A closed chart frees the lock once its request is resolved (no pending marker, no exposure), as in B57.
  {reset();const a=chart(A_ID,1),b=chart(B_ID,2);assert.equal(a.GoatDirectionGuardBegin(0,false),true);
   assert.equal(b.GoatDirectionGuardBegin(0,false),false,'A open, request pending: B refused');
   gv.set('GOAT.DG2.O.1.PB',0);files.delete(A_ID+':0');assert.equal(b.GoatDirectionGuardBegin(0,false),false,'A open, request resolved: B still refused');
   open=[B_ID];assert.equal(b.GoatDirectionGuardBegin(0,false),true,'A\'s chart closed: B claims');assert.equal(gv.get(KB),2);}
  // An unreadable owner mapping is no proof the owner left (Codex goatai#2943 7470950562). With A's chart open, B is
  // refused in the interleave when A's chart-to-token record is absent, or when every read of it fails during B's Begin.
  // A released generation (A's OnDeinit set the record to 0) or a newer token on A's chart frees the lock.
  for(const [label,setup] of [['absent',()=>gv.delete('GOAT.DG2.C.'+A_ID)],['unreadable',()=>failRead.add('GOAT.DG2.C.'+A_ID)]]){
   reset();const a=chart(A_ID,1),b=chart(B_ID,2);let bBegan=null;
   a.beforeSet=(k,v)=>{if(k==='GOAT.DG2.O.1.PB'&&v===1&&bBegan===null){setup();bBegan=b.GoatDirectionGuardBegin(0,false);failRead.clear();}};
   const aBegan=a.GoatDirectionGuardBegin(0,false);
   assert.equal(bBegan,false,'A\'s mapping '+label+', A\'s chart open: B is refused');
   assert.equal(aBegan,true,'A\'s mapping '+label+': A goes on');assert.equal(gv.get(KB),1,'A\'s mapping '+label+': the lock stays A\'s');
   assert.equal(gv.get('GOAT.DG2.O.2.PB'),0,'A\'s mapping '+label+': B marked nothing pending');}
  for(const [label,value] of [['released (A\'s OnDeinit set it to 0)',0],['displaced by a newer token on A\'s chart',3]]){
   reset();const a=chart(A_ID,1),b=chart(B_ID,2);assert.equal(a.GoatDirectionGuardBegin(0,false),true);
   gv.set('GOAT.DG2.O.1.PB',0);files.delete(A_ID+':0');gv.set('GOAT.DG2.C.'+A_ID,value);
   assert.equal(b.GoatDirectionGuardBegin(0,false),true,'A\'s generation '+label+', A\'s chart open: B claims');assert.equal(gv.get(KB),2);}
  // The owner check never asks a chart: no ChartGetString, no stamp.
  assert.ok(!/ChartGetString|GoatLiveStampFresh/.test(bodyOf(live,'bool GuardOwnerAlive(const double token)').replace(/\/\/[^\n]*/g,'')),'GuardOwnerAlive reads no chart and no stamp');
  // 14g. A held lock whose owner has stopped stamping is printed, once an hour per direction (Claude-Mac goatai#2943
  // 7470966124: the readback and the freeze detector's daily flag it). Up to GOAT_DG_STALE_OWNER_SEC (600 s) old: silent;
  // one second more: one line; again within the hour: silent; the other direction: its own hour; an hour later: again;
  // no stamp: "no stamp"; the owner's record unreadable: silent. The line says what was seen and gives no recovery advice
  // (Codex goatai#2943 7471862256): an open owner chart, or an owner token on no open chart with its request pending.
  {const STALE=Number((dg.match(/^#define GOAT_DG_STALE_OWNER_SEC\s+(\d+)/m)||[])[1]);assert.equal(STALE,600);
   const code=part(live,'string GoatGuardOwnerKey(const double token,const string field)','GoatGuardOwnerKey',['token','field'])
    +fn('GoatLiveStampName',['live_chart'],G.liveName)
    +part(live,'void GoatDirectionGuardStaleOwner(const int direction,const double owner,const bool owner_open)','GoatDirectionGuardStaleOwner',['direction','owner','owner_open']);
   const mk=()=>{const g=new Map([['GOAT.DG2.O.1.H',0],['GOAT.DG2.O.1.L',A_ID]]);
    const c={OP_BUY:0,OP_SELL:1,_Symbol:'EURCAD',now:GMT0,lines:[],gv:g,TimeGMT:()=>c.now,Print:s=>c.lines.push(s),
     DoubleToString:v=>String(v),IntegerToString:v=>String(v),GOAT_DG_STALE_OWNER_SEC:STALE,g_direction_guard_stale_printed:[0,0],
     GlobalVariableGetRef:(k,set)=>{if(!g.has(k))return false;set(g.get(k));return true;}};
    vm.runInNewContext(code,c);return c;};
   const stampKey='GOAT.LIVE.'+A_ID;
   const OPEN='; the owner chart is open, so the lock stays held',SHUT='; the owner token is on no open chart but its request is still pending, so the lock stays held';
   {const c=mk();c.gv.set(stampKey,GMT0-STALE);c.GoatDirectionGuardStaleOwner(0,1,true);assert.equal(c.lines.length,0,STALE+' s: silent');
    c.gv.set(stampKey,GMT0-STALE-1);c.GoatDirectionGuardStaleOwner(0,1,true);assert.equal(c.lines.length,1,(STALE+1)+' s: one line');
    assert.equal(c.lines[0],'GOAT DG stale owner: EURCAD Buy lock held by token 1 on chart '+A_ID+', last stamp '+(STALE+1)+' s ago'+OPEN);
    c.now+=3599;c.GoatDirectionGuardStaleOwner(0,1,true);assert.equal(c.lines.length,1,'again within the hour: silent');
    c.GoatDirectionGuardStaleOwner(1,1,true);assert.equal(c.lines.length,2,'the other direction has its own hour');assert.match(c.lines[1],/ EURCAD Sell lock /);
    c.now+=1;c.GoatDirectionGuardStaleOwner(0,1,true);assert.equal(c.lines.length,3,'an hour later: again');}
   {const c=mk();c.GoatDirectionGuardStaleOwner(0,1,true);assert.equal(c.lines.length,1,'no stamp: one line');assert.match(c.lines[0],/ on chart \d+, no stamp; /);}
   {const c=mk();c.gv.delete('GOAT.DG2.O.1.L');c.GoatDirectionGuardStaleOwner(0,1,true);assert.equal(c.lines.length,0,'the owner\'s record unreadable: silent');}
   // The two observations, word for word; neither says how the lock ends (Codex goatai#2943 7471862256).
   {const c=mk();c.GoatDirectionGuardStaleOwner(0,1,false);
    assert.deepEqual(c.lines,['GOAT DG stale owner: EURCAD Buy lock held by token 1 on chart '+A_ID+', no stamp'+SHUT],'an owner token on no open chart: says so');}
   for(const s of [OPEN,SHUT])assert.ok(!/until|restart|closes/.test(s),'no recovery advice: '+s);
   // The publisher checks every direction another chart holds, whatever state it shows (Codex goatai#2943 7471323147: the
   // first cut checked only the blocked-display branch, so a position, a trade or a durable request of the chart's own in
   // that direction hid the stuck lock). The production GoatDirectionGuardPublish, GoatDirectionGuardStaleHeld,
   // GuardStoreRead, GuardOwnerAlive and GuardOwnerPending run on chart B (token 2); A (token 1) holds Buy, A's chart is
   // open and its stamp is one second past the bound unless a case says otherwise. Each publish is one call per direction.
   assert.ok(/^   if\(MQLInfoInteger\(MQL_TESTER\)\) return;/m.test(bodyOf(dg,'void GoatDirectionGuardPublish(const bool buy_traded,const bool sell_traded)')),'the tester never publishes');
   const pubText=dg.replace(/^#ifdef GOAT_LIVE_STAMPS[^\n]*\n/gm,'').replace(/^#endif[^\n]*\n/gm,'');   // main defines GOAT_LIVE_STAMPS
   const pubCode=code+part(live,'double GuardStoreRead(const string key)','GuardStoreRead',['key'])
    +part(live,'bool GuardOwnerPending(const double token,const int direction)','GuardOwnerPending',['token','direction'])
    +part(live,'bool GuardOwnerAlive(const double token)','GuardOwnerAlive',['token'])
    +part(live,'void GoatDirectionGuardStaleHeld(const int direction)','GoatDirectionGuardStaleHeld',['direction'])
    +part(pubText,'void GoatDirectionGuardPublish(const bool buy_traded,const bool sell_traded)','GoatDirectionGuardPublish',['buy_traded','sell_traded']);
   const publish=({exposure=[false,false],durable=[false,false],held=[false,false],traded=[false,false],lock=1,stamp=GMT0-STALE-1,charts=[A_ID,B_ID],pendingA=0,tester=false,displaceA=false}={})=>{
    const g=new Map([[KB,lock],['GOAT.DG2.K.S',0]]);
    for(const [id,token] of [[A_ID,1],[B_ID,2]]){g.set('GOAT.DG2.O.'+token+'.H',0);g.set('GOAT.DG2.O.'+token+'.L',id);g.set('GOAT.DG2.O.'+token+'.PS',0);g.set('GOAT.DG2.C.'+id,token);}
    g.set('GOAT.DG2.O.1.PB',pendingA);g.set('GOAT.DG2.O.2.PB',0);if(stamp!==null)g.set('GOAT.LIVE.'+A_ID,stamp);if(displaceA)g.set('GOAT.DG2.C.'+A_ID,0);
    const c={OP_BUY:0,OP_SELL:1,_Symbol:'EURCAD',MAGIC1:7,MQL_TESTER:1,lines:[],states:{},TimeGMT:()=>GMT0,TimeCurrent:()=>GMT0,Print:s=>c.lines.push(s),
     DoubleToString:v=>String(v),IntegerToString:v=>String(v),GOAT_DG_STALE_OWNER_SEC:STALE,g_direction_guard_stale_printed:[0,0],
     MQLInfoInteger:()=>tester,DashboardExposurePolicyMode:1,GOAT_EXPOSURE_SYMBOL_DIRECTION:1,GoatDirectionGuardInit:()=>true,
     GoatChildGVName:(m,s,n)=>'GOAT.P.'+m+'.'+s+'.'+n,GlobalVariableSet:(k,v)=>{const m=/\.(DG[BS])$/.exec(k);if(m)c.states[m[1]]=v;return 1;},
     GlobalVariableGetRef:(k,set)=>{if(!g.has(k))return false;set(g.get(k));return true;},
     ChartFirst:()=>charts.length?charts[0]:-1,ChartNext:x=>{const i=charts.indexOf(x);return i>=0&&i+1<charts.length?charts[i+1]:-1;},
     ChartGetString:()=>{throw new Error('B58 chart-reads: ChartGetString is never called (GOAT-EA#394)');},
     GoatGuardDurablePending:d=>durable[d],GuardActualExposure:d=>exposure[d],
     g_direction_guard_token:2,g_direction_guard_keys:[KB,'GOAT.DG2.K.S'],g_direction_guard_held:held};
    vm.runInNewContext(pubCode,c);c.GoatDirectionGuardPublish(traded[0],traded[1]);return c;};
   const LINE='GOAT DG stale owner: EURCAD Buy lock held by token 1 on chart '+A_ID+', last stamp '+(STALE+1)+' s ago'+OPEN;   // A's chart is open
   for(const [label,opts,state] of [['flat: shown blocked',{},2],['a position of its own: shown blocked by exposure',{exposure:[true,false]},2],
     ['a durable request of its own: shown uncertain',{durable:[true,false]},3],['a running sequence of its own: shown existing',{traded:[true,false]},4]]){
    const c=publish(opts);assert.equal(c.states.DGB,state,label+': the Buy state shown');assert.equal(c.states.DGS,0,label+': Sell is free');
    assert.deepEqual(c.lines,[LINE],label+': one stale-owner line for A\'s Buy lock, none for Sell');}
   for(const [label,opts] of [['A\'s stamp at the bound',{stamp:GMT0-STALE}],['the lock is this chart\'s own',{lock:2,held:[true,false]}],['the lock is released',{lock:0}],
     ['A\'s chart closed with nothing pending (the next claim takes the lock)',{charts:[B_ID]}],['the tester',{tester:true}]])
    assert.deepEqual(publish(opts).lines,[],label+': silent');
   {const c=publish({charts:[B_ID],pendingA:1,stamp:null});assert.equal(c.states.DGB,2,'A\'s chart closed, its request pending: Buy blocked');
    assert.deepEqual(c.lines,['GOAT DG stale owner: EURCAD Buy lock held by token 1 on chart '+A_ID+', no stamp'+SHUT],'A\'s chart closed, its request pending: one line that says so');}
   // A's token released on its own open chart (its EA removed or reinitialised: C set to 0), its request pending: A's token
   // is on no open chart, though the chart is.
   {const c=publish({pendingA:1,stamp:GMT0-STALE-1,displaceA:true});assert.equal(c.states.DGB,2,'A displaced, its request pending: Buy blocked');
    assert.deepEqual(c.lines,['GOAT DG stale owner: EURCAD Buy lock held by token 1 on chart '+A_ID+', last stamp '+(STALE+1)+' s ago'+SHUT],'A displaced, its request pending: on no open chart');}}}
 ok();}

console.log(JSON.stringify({passed,test:'cid_guard',productionFunctions:Object.keys(G).map(k=>'GoatCidGuard.'+k).concat(['DashboardEntryAllowed','DashboardTradeAllowed','GoatChildMagicSalt','GoatParseChildGVName','GoatTruncateCidValue','GoatChildGVName','GoatTickBody add branch'])}));
