// B58 account-rows (goatai docs/preregs/loser-backcast-20261203.md section 8, storage item 6: "A capture option that skips
// account.csv is an item for the next EA build, with byte-identity tests on deals.csv and marks.csv and the shared ordinal
// kept"). This runs the production capture functions of GOAT_SequenceExport.mqh after a syntax-only MQL-to-JS conversion (as
// scripts/test_trace_marks_downsample.cjs does), against a modelled account, positions, clock and writer: from this tree with
// Sequence_Export_Account_Rows true and false, and from B57's compiled commit (63b7876c), on the same inputs.
// 1. GoatTraceMarks: with the switch on, every write (file and bytes), the ordinal, the row and byte counts and the failure
//    state are B57's. With it off: marks.csv gets the same rows (the same ordinals), account.csv none; the ordinal and the row
//    count end where they end with it on (so the B44 marks switch on g_trace_rows moves at the same row, and every later
//    deal, order or lifecycle row keeps its ordinal); the bytes are less by exactly the account rows' bytes; the counter is
//    their number; the final reconciliation still fails a residual.
// 2. The 512 MiB bound (B57's GoatTraceWritten, unchanged): a frame whose account row would cross it fails the capture with
//    the switch on, and not with it off.
// 3. completion.csv: on, B57's lines; off, the same lines plus account_rows,omitted and account_rows_omitted,<n> right after
//    marks_interval_changed_at.
// 4. manifest.json: on, B57's text (marks downsampled or not); off, valid JSON that differs only by the sampling block's
//    "accountRows":"omitted" and "accountRowsOmitted":<n>.
// Not proven here: the native tester (MetaTrader's FileWrite, the real ledger). That is the T3 parity in
// docs/b58/ACCOUNT_ROWS_PARITY.md.
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=process.env.GOAT_EA_ROOT||path.join(__dirname,'..');
const B57_SOURCE='63b7876c2f28c2ee0543aaa730b0088c94ed802f';
const clean=t=>t.replace(/^﻿/,'').replace(/\r\n/g,'\n');
// B60 line: B58's own capture, read from its compiled commit (d237c16c, the compile receipt's source_head), as
// test_b58_no_drift.cjs now reads it; scripts/test_b60_marks_interval.cjs proves the working tree against it.
const B58_TREE='d237c16c519af973a723c3211ea0cf27cbc25def';
const TREE=clean(execFileSync('git',['show',B58_TREE+':GOAT_SequenceExport.mqh'],{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']}).toString('utf8'));
const B57=clean(execFileSync('git',['show',B57_SOURCE+':GOAT_SequenceExport.mqh'],{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']}).toString('utf8'));
let passed=0;const ok=()=>passed++;
function unit(src,signature){
 const a=src.indexOf(signature);assert.ok(a>=0,'missing '+signature);
 let i=src.indexOf('{',a),depth=1,j=i+1;for(;depth&&j<src.length;j++){if(src[j]==='{')depth++;if(src[j]==='}')depth--;}
 return src.slice(i+1,j-1);
}
// MQL to JS, syntax only: comments out, the local declarations as let, casts out, the three local arrays and the tick as JS
// values, and the completion footer macro expanded where it is used.
function js(body){
 let t=body.replace(/\/\/.*$/gm,'').replace(/^\s*#(define|undef)\b.*$/gm,'');
 t=t.replace('MqlTick quote;ZeroMemory(quote);','let quote={time_msc:0};')
  .replace('double lots[],floating[],swap[];','let lots=[],floating=[],swap=[];')
  .replace(/^(\s*)GOAT_SEQ_FOOTER\((.*)\)\s*$/gm,'$1if(FileWrite(file,$2)==0) ok=false;')
  .replace(/\((?:ulong|long|uint|int|double)\)/g,'')
  .replace(/\b(?:long|ulong|uint|int|double|bool|string)\s+(?=[A-Za-z_]\w*\s*=)/g,'let ');
 assert.ok(!/\b(MqlTick|ZeroMemory|GOAT_SEQ_FOOTER)\b/.test(t),'converted');
 return t;
}
const fmt=v=>typeof v==='boolean'?(v?'true':'false'):String(v);
// One capture: a model of the terminal around the production GoatTraceFail, GoatTraceWritten, GoatTraceMarks and
// GoatTraceCompletion of one source. switchOn=null runs B57 (which has no switch).
function capture(src,switchOn,opts={}){
 const writes=[],footers=[];
 const s={clock:0,positions:[],positionSeq:{},balance:100000,equity:100000,margin:0,orders:0};
 const c={g_trace_enabled:true,g_trace_last_time:0,g_trace_ordinal:0,g_trace_rows:0,g_trace_bytes:opts.startBytes||0,
  g_trace_initial_balance:100000,g_trace_files:[10,11,12,13,14,15],g_trace_sequences:[],g_trace_failed:false,g_trace_error:'',
  g_trace_tester_finished:false,g_trace_marks_changed_at:opts.marksChangedAt||0,g_trace_deals:[1,2,3],g_trace_entry_deals:2,
  g_trace_path:'GOATSequencePending\\x\\',_Symbol:'EURUSD',MAGIC1:7319,
  POSITION_SYMBOL:1,POSITION_MAGIC:2,POSITION_IDENTIFIER:3,POSITION_VOLUME:4,POSITION_PROFIT:5,POSITION_SWAP:6,
  ACCOUNT_BALANCE:1,ACCOUNT_EQUITY:2,ACCOUNT_MARGIN:3,FILE_WRITE:1,FILE_CSV:2,FILE_ANSI:4,FILE_COMMON:8,CP_UTF8:65001,INVALID_HANDLE:-1,
  Print:()=>{},MathAbs:Math.abs,GoatTraceClock:()=>s.clock*1000,SymbolInfoTick:(symbol,quote)=>{quote.time_msc=s.clock*1000-250;return true;},
  ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n;},ArrayInitialize:(a,v)=>{a.fill(v);return a.length;},
  PositionsTotal:()=>s.positions.length,PositionGetTicket:p=>{c.selected=s.positions[p];return c.selected?c.selected.ticket:0;},
  PositionGetString:()=>c.selected.symbol,PositionGetInteger:k=>k===c.POSITION_MAGIC?c.selected.magic:c.selected.identifier,
  PositionGetDouble:k=>k===c.POSITION_VOLUME?c.selected.volume:k===c.POSITION_PROFIT?c.selected.profit:c.selected.swap,
  GoatTracePositionSequence:id=>s.positionSeq[id]||0,GoatTraceSequenceIndex:id=>c.g_trace_sequences.findIndex(q=>q.id===id),
  OrdersTotal:()=>s.orders,AccountInfoDouble:k=>k===c.ACCOUNT_BALANCE?s.balance:k===c.ACCOUNT_EQUITY?s.equity:s.margin,
  FileWrite:(h,...a)=>{const line=a.map(fmt).join(',');(h===99?footers:writes).push([h,line]);return Buffer.byteLength(line+'\r\n');},
  FileOpen:()=>99,ResetLastError:()=>{},FileFlush:()=>{},GetLastError:()=>0,FileClose:()=>{},FileMove:()=>true};
 if(switchOn!==null){c.Sequence_Export_Account_Rows=switchOn;c.g_trace_account_rows_omitted=0;}
 vm.createContext(c);
 vm.runInContext('function GoatTraceFail(reason){'+js(unit(src,'void GoatTraceFail(const string reason)'))+'}',c);
 vm.runInContext('function GoatTraceWritten(bytes){'+js(unit(src,'void GoatTraceWritten(const uint bytes)'))+'}',c);
 vm.runInContext('function GoatTraceMarks(reason){'+js(unit(src,'void GoatTraceMarks(const string reason)'))+'}',c);
 vm.runInContext('function GoatTraceCompletion(reason){'+js(unit(src,'bool GoatTraceCompletion(const int reason)'))+'}',c);
 return {c,s,writes,footers};
}
// A run: one real sequence with a standing position, a virtual one (never written), a second real one started by the
// 14-minute deal and closed by the 28-minute one, minute frames and event frames, then tester_finished. Balance and equity
// follow the sequences (no residual) unless opts.residual moves the final balance.
function run(src,switchOn,opts={}){
 const m=capture(src,switchOn,opts),{c,s}=m;
 const seq=(id,direction,active)=>({id,direction,virtual_sequence:false,logical_active:active,ended:false,has_real_entry:true,profit:0,commission:-1.2,fee:0,swap:0});
 const s1=seq(101,0,true),s2=seq(102,1,false),sv=Object.assign(seq(103,0,true),{virtual_sequence:true,has_real_entry:false});
 c.g_trace_sequences.push(s1,sv,s2);
 s.positionSeq={9001:101,9002:102};
 s.positions=[{ticket:5001,symbol:'EURUSD',magic:7319,identifier:9001,volume:0.1,profit:0,swap:0}];
 const settle=()=>{const realized=c.g_trace_sequences.reduce((t,q)=>t+q.profit+q.commission+q.fee+q.swap,0);
  s.balance=100000+realized;s.equity=s.balance+s.positions.reduce((t,p)=>t+p.profit+p.swap,0);s.margin=s.positions.length*33.3;s.orders=s.positions.length?1:0;};
 const frame=(t,reason)=>{s.clock=1767225600+t;settle();c.GoatTraceMarks(reason);};
 frame(0,'initial');
 for(let k=1;k<=40;k++){
  for(const p of s.positions){p.profit=Math.round(Math.sin(k)*1000)/100;p.swap=-0.07*k;}
  frame(k*60,'minute');
  if(k%7===0){
   if(k===14){s1.profit+=25.5;s1.swap=-0.98;s1.logical_active=false;s1.ended=true;s.positions=[];
    s2.logical_active=true;s.positions=[{ticket:5002,symbol:'EURUSD',magic:7319,identifier:9002,volume:0.2,profit:-3.1,swap:0}];}
   if(k===28){s2.profit-=11.25;s2.logical_active=false;s2.ended=true;s.positions=[];}
   frame(k*60+13,'deal');
  }
 }
 s.clock+=60;settle();if(opts.residual)s.balance+=opts.residual;
 c.GoatTraceMarks('tester_finished');c.g_trace_tester_finished=true;
 return m;
}
const state=m=>({ordinal:m.c.g_trace_ordinal,rows:m.c.g_trace_rows,bytes:m.c.g_trace_bytes,failed:m.c.g_trace_failed,error:m.c.g_trace_error,enabled:m.c.g_trace_enabled});
const file=(m,h)=>m.writes.filter(w=>w[0]===h).map(w=>w[1]);
const bytesOf=lines=>lines.reduce((t,l)=>t+Buffer.byteLength(l+'\r\n'),0);

// 0. The functions the harness runs are B57's except GoatTraceMarks' marked skip and the completion footers.
assert.equal(unit(TREE,'void GoatTraceWritten(const uint bytes)'),unit(B57,'void GoatTraceWritten(const uint bytes)'),'GoatTraceWritten (the 512 MiB bound) is B57\'s');
assert.equal(unit(TREE,'void GoatTraceFail(const string reason)'),unit(B57,'void GoatTraceFail(const string reason)'));
assert.equal(unit(TREE,'void GoatTraceMarks(const string reason)').replace(/\n   \/\/ B58:begin account-rows\n[\s\S]*?\n   \/\/ B58:end account-rows/,''),
 unit(B57,'void GoatTraceMarks(const string reason)'),'GoatTraceMarks is B57\'s but for its marked skip');
ok();

// 1. GoatTraceMarks, on vs B57 vs off.
{const b57=run(B57,null),on=run(TREE,true),off=run(TREE,false);
 assert.deepEqual(on.writes,b57.writes,'switch on: every row B57 writes, in order, byte for byte');
 assert.deepEqual(state(on),state(b57),'switch on: B57\'s ordinal, rows, bytes and status');
 const account=file(on,15);
 assert.equal(account.length,1+40+5+1,'one account row per frame: initial, 40 minutes, 5 deals, tester_finished');
 assert.equal(file(on,14).length,42,'marks rows: the active sequence each minute, every real sequence at each event frame');
 assert.deepEqual(file(off,14),file(on,14),'marks.csv: the same rows with the same ordinals');
 assert.deepEqual(file(off,15),[],'account.csv: no row');
 assert.deepEqual(off.writes,on.writes.filter(w=>w[0]!==15),'every other write unchanged, in order');
 const a=state(on),b=state(off);
 assert.deepEqual([b.ordinal,b.rows],[a.ordinal,a.rows],'the ordinal and the row count advance as if the rows were written');
 assert.equal(a.bytes-b.bytes,bytesOf(account),'only the account rows\' bytes are not counted');
 assert.equal(off.c.g_trace_account_rows_omitted,account.length,'the counter is the number of account rows not written');
 assert.equal(on.c.g_trace_account_rows_omitted,0);
 assert.deepEqual([b.failed,b.error,b.enabled],[false,'',true]);
 // The account rows' ordinals are the gaps in marks.csv's ordinals: the shared ordinal is kept.
 const ordinals=lines=>lines.map(l=>Number(l.split(',')[0]));
 assert.deepEqual([...ordinals(file(off,14)),...ordinals(account)].sort((x,y)=>x-y),Array.from({length:a.ordinal},(_,i)=>i+1),'marks and the omitted account ordinals tile 1..n');
 ok();}
// 1b. The final reconciliation still runs with the switch off.
{const b57=run(B57,null,{residual:1.0}),on=run(TREE,true,{residual:1.0}),off=run(TREE,false,{residual:1.0});
 for(const m of [b57,on,off]) assert.deepEqual([m.c.g_trace_failed,m.c.g_trace_error],[true,'final native account cash/mark reconciliation residual']);
 assert.deepEqual(on.writes,b57.writes);ok();}

// 2. The 512 MiB bound: start a run just under it, so that only the initial frame's account row crosses it.
{const initial=(src,switchOn,startBytes)=>{const m=capture(src,switchOn,{startBytes});
  m.c.g_trace_sequences.push({id:101,direction:0,virtual_sequence:false,logical_active:true,ended:false,has_real_entry:true,profit:0,commission:0,fee:0,swap:0});
  m.s.clock=1767225600;m.c.GoatTraceMarks('initial');return m;};
 const probe=initial(TREE,true,0);
 assert.deepEqual(probe.writes.map(w=>[w[0],w[1].split(',')[0]]),[[14,'1'],[15,'2']],'the initial frame writes one marks row (ordinal 1) and one account row (ordinal 2)');
 const marks0=bytesOf(file(probe,14)),account0=bytesOf(file(probe,15));
 const startBytes=536870912-marks0-Math.floor(account0/2);
 const b57=initial(B57,null,startBytes),on=initial(TREE,true,startBytes),off=initial(TREE,false,startBytes);
 assert.deepEqual([b57.c.g_trace_failed,b57.c.g_trace_enabled,b57.c.g_trace_error],[true,false,'512 MiB capture resource limit exceeded'],'B57: the account row crosses the bound');
 assert.deepEqual(state(on),state(b57),'switch on: the same');
 assert.deepEqual([off.c.g_trace_failed,off.c.g_trace_enabled,off.c.g_trace_bytes],[false,true,536870912-Math.floor(account0/2)],'switch off: the account row is not counted, the capture goes on');
 assert.deepEqual([off.c.g_trace_ordinal,off.c.g_trace_rows],[on.c.g_trace_ordinal,on.c.g_trace_rows]);
 ok();}

// 3. completion.csv.
{const lines=m=>{m.c.GoatTraceCompletion(1);return m.footers.map(f=>f[1]);};
 for(const marksChangedAt of [0,1767229200000]){
  const b57=lines(run(B57,null,{marksChangedAt})),on=lines(run(TREE,true,{marksChangedAt})),offRun=run(TREE,false,{marksChangedAt}),off=lines(offRun);
  assert.deepEqual(on,b57,'switch on: B57\'s completion.csv');
  const at=b57.findIndex(l=>l.startsWith('marks_interval_changed_at,'))+1;
  assert.ok(at>0);
  assert.deepEqual(off,[...b57.slice(0,at),'account_rows,omitted','account_rows_omitted,'+offRun.c.g_trace_account_rows_omitted,...b57.slice(at)],
   'switch off: B57\'s lines plus the two footers after marks_interval_changed_at');
  assert.equal(off.find(l=>l.startsWith('rows,')),on.find(l=>l.startsWith('rows,')),'the rows footer counts the omitted rows, as if written');
  assert.equal(off.at(-2),'capture_status,complete-awaiting-external-reconciliation');
 }
 ok();}

// 4. manifest.json: GoatTracePublish's body statement, evaluated on one modelled package.
{const statement=src=>{const a=src.indexOf('   string body="{\\"schemaVersion\\"');assert.ok(a>0);return src.slice(a+'   string body='.length,src.indexOf(';',a));};
 const expr=src=>statement(src).replace(/\/\/.*$/gm,'').replace(/\(long\)/g,'')
  .replace(/\(string\)([A-Za-z_]\w*\([^()]*\))/g,'S($1)').replace(/\(string\)\(/g,'S(').replace(/\(string\)([A-Za-z_]\w*)/g,'S($1)');
 const body=(src,switchOn,marksChangedAt)=>{
  const c={S:String,GoatSeqJson:v=>JSON.stringify(String(v)),DoubleToString:(v,d)=>v.toFixed(d),AccountInfoString:k=>k===1?'USD':'Darwinex-Demo',
   AccountInfoInteger:()=>100,ACCOUNT_CURRENCY:1,ACCOUNT_SERVER:2,ACCOUNT_LEVERAGE:3,g_trace_failed:false,g_trace_error:'',
   Sequence_Export_Id:'holdup-0123456789abcdef-00001',_Symbol:'EURUSD',GOAT_BUILD_ID:'V1.49-BETA17-57',Sequence_Export_Model:4,
   g_trace_initial_balance:100000,Sequence_Export_Start:1767225600,Sequence_Export_End:1769904000,g_trace_first_time:1767225600000,
   g_trace_last_time:1769903940000,g_trace_marks_changed_at:marksChangedAt,GOAT_TRACE_MARKS_COARSE_SECONDS:300,
   csv:'{"path":"../a.csv","sha256":"00","bytes":1}',set:'{"path":"../a.set","sha256":"01","bytes":1}',source:'{"path":"source-inputs.set","sha256":"02","bytes":1}',
   effective:'{"path":"effective.set","sha256":"03","bytes":1}',actual:'{"path":"effective-inputs.set","sha256":"04","bytes":1}',
   raw:'{"path":"account.csv","sha256":"05","bytes":146}',receipt:'{"path":"report-reconciliation.json","sha256":"06","bytes":1}'};
  if(switchOn!==null){c.Sequence_Export_Account_Rows=switchOn;c.g_trace_account_rows_omitted=switchOn?0:48;}
  vm.createContext(c);return vm.runInContext('('+expr(src)+')',c);};
 for(const marksChangedAt of [0,1767229200000]){
  const b57=body(B57,null,marksChangedAt),on=body(TREE,true,marksChangedAt),off=body(TREE,false,marksChangedAt);
  assert.equal(on,b57,'switch on: B57\'s manifest text');
  const parsedOn=JSON.parse(on),parsedOff=JSON.parse(off);
  assert.deepEqual(parsedOff.sampling,{...parsedOn.sampling,accountRows:'omitted',accountRowsOmitted:48},'switch off: the two sampling keys');
  assert.deepEqual({...parsedOff,sampling:null},{...parsedOn,sampling:null},'and nothing else');
  assert.equal(off.replace(',"accountRows":"omitted","accountRowsOmitted":48',''),on,'off is on with the two keys inserted');
  assert.equal(Object.keys(parsedOff.sampling).at(-1),'accountRowsOmitted','at the end of the sampling block');
 }
 ok();}
console.log(JSON.stringify({test:'b58_account_rows',passed,baseline:B57_SOURCE,nativeTester:false}));
