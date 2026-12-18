'use strict';
// Execute the production parser, ledger, clock and veto with the repository's
// MQL converter. Only broker, clock, file and network primitives are modelled.
const fs = require('node:fs'), path = require('node:path'), vm = require('node:vm');
const assert = require('node:assert/strict'), crypto = require('node:crypto');
const H = require('./b50_tick_harness.cjs');
const root = path.resolve(__dirname,'..');
const read = name => fs.readFileSync(path.join(root,name),'utf8');
const source = read('GOAT_DecisionWindows.mqh');
const start = 1797559200, end = 1797568200, midnight = 1797519600;
const row = {key:'JP_BOJ_DECISION_2026-12-18',currency:'JPY',start,end,score:85,denyDay:false};
const payload = {version:1,readAt:1797558420,coverageStart:midnight,coverageEnd:1798815599,
  revision:1797558300,complete:true,expectedCount:1,windows:[row]};
const fixture = (r={},p={}) => JSON.stringify({...payload,windows:[{...row,...r}],...p});
const request = {symbol:'USDJPY',type:'BUY',magic:7,volume:0.1,action:'DEAL',order:0,price:123};

function world(text=source) {
  const u=H.parseUnit(H.tokenize(text)), c=new H.Converter(u,()=>[]);
  const methods=Array.from(u.classes.get('GoatWindowReader').methods.values(),m=>c.convert(m,{asMethod:true}));
  const names=['GoatWindowFX','GoatWindowInit','GoatWindowRenewal','GoatWindowFailure','GoatWindowAccept','GoatWindowReason','GoatWindowVeto','GoatWindowRefresh','GoatWindowReplayTime'];
  const functions=names.map(name=>c.convert(u.functions.get(name)[0]));
  const book=()=>({count:0,last:0,readAt:0,revision:0,rows:Array.from({length:15},()=>({}))});
  const queue=[], logs=[];
  const s={g_dw:book(),g_dw_active:true,g_dw_tester:false,g_dw_login:7,g_dw_epoch:start,g_dw_retry:0,g_dw_uncertainty:0,
    g_dw_file:1,g_dw_next:'',g_dw_offset:7200,g_dw_dst:0,g_dw_next_at:0,g_dw_mark:0,
    g_dw_warned:false,g_dw_log_after:0,g_dw_reject:'',g_dw_path:'',_Symbol:'USDJPY',Mode_Operation:9,
    SYMBOL_TRADE_CALC_MODE:6,SYMBOL_CALC_MODE_FOREX:0,SYMBOL_CALC_MODE_FOREX_NO_LEVERAGE:5,
    MQL_TESTER:1,MQL_OPTIMIZATION:2,MQL_FORWARD:3,Operation_Batch:10,Operation_Dash:11,ACCOUNT_SERVER:0,
    Key:'GOAT',FILE_COMMON:1,FILE_READ:2,FILE_TXT:4,FILE_ANSI:8,FILE_SHARE_READ:16,CP_UTF8:65001,
    GMT_OFFSET_FILE:'clock',DST_FILE:'dst',FileOpen:()=>1,GoatWindowClockField:()=>true,
    SymbolInfoInteger:()=>5,MQLInfoInteger:()=>0,AccountInfoString:()=>'',GOATSha256Utf8:()=>true,
    Print:(...args)=>logs.push(args),GoatWindowRestore:()=>{},ArraySize:a=>a.length,
    CharArrayToString:a=>a.join(''),GoatWindowSave:()=>{},
    Decision_Windows:true,now:start,SYMBOL_CURRENCY_BASE:0,SYMBOL_CURRENCY_PROFIT:3,TIME_DATE:1,ACCOUNT_LOGIN:1,
    TRADE_ACTION_PENDING:'PENDING',ORDER_TIME_SPECIFIED:2,INVALID_HANDLE:-1,URL_API:'fixture',queue,logs,
    __cast_long:Math.trunc,__cast_int:Math.trunc,__cast_datetime:Number,__cast_string:String,__arr:()=>[],
    __new:name=>{assert.equal(name,'GoatWindowBook');return book();},
    StringSubstr:(s,i,n)=>s.slice(i,i+n),StringLen:s=>s.length,StringGetCharacter:(s,i)=>s.charCodeAt(i),
    StringToInteger:Number,MathAbs:Math.abs,TimeToString:t=>new Date(t*1000).toISOString().slice(0,10).replaceAll('-','.'),
    SymbolInfoString:(sym,i)=>sym.slice(i,i+3),AccountInfoInteger:()=>7,EnumToString:String,PrintFormat:(...a)=>logs.push(a),
    GetTickCount64:()=>(s.now-s.g_dw_epoch)*1000,TimeGMT:()=>s.now,TimeTradeServer:()=>s.now+7200,TimeCurrent:()=>s.now+7200,
    FileIsEnding:()=>!queue.length,FileReadString:()=>queue.shift(),FileClose:()=>{},
    GOATBuildAuthenticatedRequestHeaders:()=>true,WebRequest:()=>503};
  // MQL mutates StringReplace's first argument by reference. Bind that primitive.
  const code=['class Reader {',...methods,'}',...functions].join('\n')
    .replace('StringReplace(date,".","-")','date=date.replaceAll(".","-")')
    .replaceAll('__new("GoatWindowReader")','new Reader()');
  vm.runInNewContext(code,s);
  s.check=(at,req={})=>{s.now=at;return s.GoatWindowVeto({...request,...req});};
  return s;
}
function exercise(text) {
  const s=world(text);
  assert.equal(s.check(start),true);
  assert.equal(s.check(start,{symbol:'EURUSD'}),false);
  s.Decision_Windows=false;
  assert.equal(s.check(start),false);
  s.Decision_Windows=true;
  assert(s.GoatWindowAccept(fixture(),start-1));
  assert.equal(s.check(start-1),false);
  for(const symbol of ['USDJPY','JPYUSD']) for(const type of ['BUY','SELL']) {
    for(const t of [start,start+1,end-1,end]) {
      assert.equal(s.check(t,{symbol,type}),true);
      assert.deepEqual(s.logs.at(-1).slice(1,7),[row.key+'/WINDOW',t,symbol,type,7,0.1]);
    }
  }
  assert.equal(s.check(end+1),false);
  const weak=world(text);
  assert(weak.GoatWindowAccept(fixture({score:84}),start-1));
  assert.equal(weak.check(start),false);
  assert.equal(s.GoatWindowAccept(fixture({score:84}),start+1),false);
  const pending={action:'PENDING',type_time:2,expiration:start-1+7200};
  assert.equal(s.check(start-20,pending),false);
  assert.equal(s.check(start-20,{...pending,expiration:start+7200}),true);
  assert.equal(s.check(start-20,{...pending,type_time:0}),true);
  assert.equal(s.check(end+1,{...pending,expiration:payload.coverageEnd+7200}),true);
  s.GoatWindowRefresh(); // outage
  assert.equal(s.check(end+60),false);
  assert.equal(s.check(payload.coverageEnd),false);
  assert.equal(s.check(payload.coverageEnd+1),true);
  assert.equal(s.GoatWindowAccept(fixture({}, {expectedCount:0,windows:[]}),start-1),false);
  const restart=world(text);
  assert(restart.GoatWindowAccept(fixture(),end)); // cached bytes at restart
  assert.equal(restart.check(end),true);
  assert.equal(restart.check(end+1),false);
  const skew=world(text);
  assert(skew.GoatWindowAccept(fixture(),start-1));
  assert.equal(skew.GoatWindowAccept(fixture({score:84},{readAt:end-30}),end+15,true),false);
  skew.g_dw_epoch=start-2;
  skew.g_dw_uncertainty=2;
  skew.GetTickCount64=()=>960;
  assert.equal(skew.check(start),true);
  assert.equal(world(text).GoatWindowAccept(fixture({},{windows:[],expectedCount:0}),start),false);
  const day=world(text);
  const denied=fixture({start:midnight,end:midnight+86399,score:100,denyDay:true},{readAt:midnight,revision:midnight});
  assert(day.GoatWindowAccept(denied,midnight));
  for(const t of [midnight,midnight+32399,midnight+32400,midnight+86399]) assert.equal(day.check(t),true);
  assert.equal(day.check(midnight+86400),false);
  const replay=world(text);
  replay.g_dw_tester=true;
  replay.queue.push(fixture());
  assert.equal(replay.check(payload.readAt-1),true);
  assert.equal(replay.check(payload.readAt),false);
  assert.equal(replay.check(start),true);
  assert.equal(replay.check(end+1),false);
  for(const early of [true,false]){
    const changed=world(text);
    changed.g_dw_tester=true;
    changed.queue.push(fixture(),fixture({score:84},{readAt:start-20,revision:start-21}));
    if(early) assert.equal(changed.check(start-10),false);
    assert.equal(changed.check(start+1),false);
  }
  for(const raw of [fixture()+']',fixture().slice(0,-1),fixture({currency:'USD'}),fixture({start:end}),
    fixture({score:101}),fixture({score:'99'}),fixture({key:row.key+'x'}),fixture({denyDay:true}),
    fixture({},{coverageEnd:payload.coverageEnd-1}),fixture({},{complete:false}),fixture({},{expectedCount:0}),
    fixture({},{expectedCount:2,windows:[row,row]}),fixture({},{revision:0}),fixture({},{readAt:0})]) {
    assert.equal(restart.GoatWindowAccept(raw,start),false,raw);
    assert.equal(restart.check(start),true);
  }
}
exercise(source);
for(const [a,b] of [['if(!Decision_Windows) return false;','return false;'],['score<85','score<86'],
  ['now>b.rows[i].end','now>=b.rows[i].end'],['base!="JPY" && quote!="JPY"','base!="JPY"'],
  ['return "NO_COVERAGE";','return "";']]) {
  assert(source.includes(a));
  assert.throws(()=>exercise(source.replaceAll(a,b)),assert.AssertionError,a);
}
assert.match(source,/sinput bool Decision_Windows = true;/);
console.log('Decision windows: threshold, currency, inclusive edges, cache, replay, scoped denial and pending expiry passed. Five mutants rejected.');

// DW1 follows the frozen B61 tree. Verify all old inputs against its receipt,
// pin the three touched sources and the new header, then count broker sends.
const b61=JSON.parse(read('candidate-builds/beta17-B61/identity.json').trim());
const pins=JSON.parse(read('scripts/dw1-source.json'));
const hashes={...b61.sources,...pins};
for(const [name,digest] of Object.entries(hashes))
  assert.equal(crypto.createHash('sha256').update(fs.readFileSync(path.join(root,name))).digest('hex'),digest,name);
const main=read('GOAT V1.49.mq5');
const deps=JSON.parse(read('controller/contracts/v149/dependencies.json').trim());
assert.equal(deps.main_sha256,pins['GOAT V1.49.mq5']);
assert.equal(deps.header_sha256,hashes['GOAT_Inputs_Definitions.mqh']);
const all=Object.keys(hashes).filter(k=>/\.mq[5h]$/.test(k)).map(read).join('\n')
  .replace(/\/\*[\s\S]*?\*\/|\/\/[^\n]*/g,'');
assert.equal((all.match(/\bOrderSend(?:Async)?\s*\(/g)||[]).length,2);
assert.doesNotMatch(all,/\.\s*(?:Buy|Sell|OrderOpen|PositionOpen|(?:Buy|Sell)(?:Limit|Stop|StopLimit))\s*\(/);
assert.equal((main.match(/if\(GoatWindowVeto\(request\)\)\s*\{[^}]*GoatDirectionGuardResult\(OP,10006,false,guard_previously_traded\);[^}]*return 0;\s*\}\s*g_direction_guard_send_attempted=true;\s*bool sent = OrderSend\(request,result\);/g)||[]).length,2);
assert(main.includes('#include "GOAT_DecisionWindows.mqh"'));
assert(main.includes('if(test_context && !GoatWindowInit()) return INIT_FAILED;'));
assert(main.includes('if(!test_context && !GoatWindowInit()) return INIT_FAILED;'));
assert(main.indexOf('if(test_context && !GoatWindowInit())') < main.indexOf('if(!GoatSeqClaimAttempt()'));
assert(main.includes('GoatWindowRefresh();'));
assert(!source.includes('Mode_News') && !source.includes('IsNewsTime'));
console.log('DW1 input hashes and send sites verified.');


// Cold start, service charts, non-FX, both FX calc modes and the runner's
// complete reconstructed schedule. The platform primitives are synthetic.
const kit=require('./decision_windows_fixture.cjs');
const rawKit=fs.readFileSync(kit.fixture,'utf8');
assert.equal(rawKit,kit.generate());
const lines=rawKit.trim().split('\r\n');
const tester=()=>{ const s=world(); s.MQLInfoInteger=k=>k===1; return s; };
for(const mode of [0,5]){
  const s=tester();
  s.SymbolInfoInteger=()=>mode;
  s.FileOpen=()=>-1;
  assert.equal(s.GoatWindowInit(),false);
  assert.match(s.logs.at(-1)[0],/TESTER_FIXTURE_MISSING/);
  const nonfx=tester();
  nonfx.SymbolInfoInteger=()=>2;
  nonfx.SymbolInfoString=()=>'';
  nonfx.FileOpen=()=>assert.fail('non-FX must not open a fixture');
  assert(nonfx.GoatWindowInit());
  assert(!nonfx.check(start));
}
for(const first of [[],['bad'],[fixture({}, {readAt:start+1})]]){
  const s=tester();
  s.queue.push(...first);
  assert.equal(s.GoatWindowInit(),false);
  assert.match(s.logs.at(-1)[0],/NO_START_COVERAGE/);
}
{
  const s=tester();
  s.queue.push(...lines);
  s.now=Date.parse('2020-01-01T00:00:00Z')/1000;
  assert(s.GoatWindowInit());
  const seen=[];
  for(const date of kit.days){
    const start=Date.parse(date+'T02:00:00Z')/1000;
    assert.equal(s.check(start-1),false,date);
    assert.equal(s.check(start),true,date);
    assert.equal(s.check(start+9000),true,date);
    assert.equal(s.check(start+9001),false,date);
    seen.push(s.logs.at(-1)[1]);
  }
  assert.equal(new Set(seen).size,65);
  assert.equal(s.check(Date.parse('2027-12-31T14:59:59Z')/1000),false);
  assert.equal(s.check(Date.parse('2027-12-31T15:00:00Z')/1000),true);
}
for(const mode of [9,12,17,99]){
  const s=world();
  s.Mode_Operation=mode;
  assert(s.GoatWindowInit() && s.g_dw_active);
  assert(s.check(start));
}
{
  const s=world();
  s.SymbolInfoString=()=>'';
  assert(s.GoatWindowInit() && s.check(start));
  assert.match(s.logs[0][0],/UNKNOWN_FX_LEG/);
  for(const mode of [s.Operation_Batch,s.Operation_Dash]){
    s.Mode_Operation=mode;
    assert(s.GoatWindowInit() && !s.g_dw_active);
  }
}
{
  const s=world();
  s.GoatWindowRenewal(1822661999);
  assert.equal(s.logs.length,0);
  s.GoatWindowRenewal(1822662000);
  s.GoatWindowRenewal(1827846000);
  assert.equal(s.logs.length,1);
  assert.match(s.logs[0][0],/RENEWAL_DUE.*2027-10-01/);
}
{
  const s=world();
  let tick=0;
  s.GetTickCount64=()=>tick;
  s.GoatWindowRefresh();
  assert.equal(s.logs[0][1],'HTTP_503');
  tick=3599999;
  s.GoatWindowRefresh();
  assert.equal(s.logs.length,1);
  s.WebRequest=(method,url,h,limit,empty,result)=>{result.push('x');return 200;};
  tick=3660000;
  s.GoatWindowRefresh();
  assert.equal(s.logs[1][1],'PARSE');
  s.WebRequest=(method,url,h,limit,empty,result)=>{result.push(...fixture());return 200;};
  tick+=3600000;
  s.now=payload.readAt+61;
  s.GoatWindowRefresh();
  assert.equal(s.logs[2][1],'CLOCK_SKEW_OVER_60S');
  tick+=60000;
  s.now=payload.readAt+60;
  s.GoatWindowRefresh();
  assert.equal(s.g_dw_epoch,payload.readAt);
}
console.log('DW1R2: tester kit 65 dates, missing and invalid fixtures, live modes, FX scope, UTC renewal and refresh diagnostics passed.');
