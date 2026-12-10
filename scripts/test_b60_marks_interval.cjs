// B60 marks-interval (goatai docs/preregs/loser-backcast-20261203.md section 15 entry 7; Claude-Mac goatai#3136 7579454537):
// the sinput Sequence_Export_Marks_Seconds (default 60, B58's behaviour; 3600 the only other value) writes the periodic
// "minute" marks frame only on hour ends. A frame the 60/300 s cadence would write but the input skips writes nothing and
// adds no bytes, but advances g_trace_ordinal and g_trace_rows exactly as if its rows were written, so every other file
// keeps its ordinals, the B44 1M-row switch lands at the same frame and completion.csv's row count is a 60 s run's.
// This runs the production GoatTraceFail, GoatTraceWritten, GoatTraceMarks, GoatTraceTimer and GoatTraceCompletion and the
// manifest statement of GoatTracePublish after the syntax-only MQL-to-JS conversion of scripts/test_b58_account_rows.cjs,
// driven by a modelled one-second timer, account, positions and writer: from this tree at 60 and at 3600, each with account
// rows on and off, and from B58's compiled commit (d237c16c), on the same inputs.
// 0. Shape: GoatTraceWritten (the 512 MiB bound) and GoatTraceFail are B58's; GoatTraceMarks and GoatTraceTimer are B58's
//    but for their marked blocks; the downsample constants are B58's.
// 1. At 60 every write (file, bytes, order), the ordinal, the row and byte counts and the failure state are B58's, with
//    account rows on and off; nothing is counted as skipped.
// 2. At 3600: marks.csv is the 60 s run's rows with the skipped minute frames' rows taken out, every kept row byte for byte
//    (same ordinal); account.csv likewise (on), or header-only as before (off); the ordinal and the row count end where the
//    60 s run's end; the bytes are less by exactly the rows not written; the counter is the number of skipped frames.
// 3. The registered read (build_rows.read_paths: the last mark at or before every hour end, per sequence) is the 60 s run's.
// 4. The 1M-row switch: it lands at the same frame and time; after it, 3600 keeps only the hour-end 300 s frames.
// 5. The 512 MiB bound: a run the 60 s cadence stops at the bound is not stopped at 3600.
// 6. completion.csv: at 60, B58's lines; at 3600, B58's plus marks_seconds,3600 and marks_frames_skipped,<n> after the
//    marks_interval_changed_at footer (and after B58's account-rows footers when those are written).
// 7. manifest.json: at 60, B58's text; at 3600, B58's with "marksSeconds":3600,"marksFramesSkipped":<n> inserted in the
//    sampling block (before B58's accountRows keys when those are written), nothing else.
// Not proven here: the native tester. That is gate 4 on T3 (minute vs hourly on one XAGUSD window), entry 7's measurement.
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=process.env.GOAT_EA_ROOT||path.join(__dirname,'..');
const B58_SOURCE='d237c16c519af973a723c3211ea0cf27cbc25def';
const clean=t=>t.replace(/^﻿/,'').replace(/\r\n/g,'\n');
// B61 line: B60's own capture, read from its compiled commit (c6cad38c, the compile receipt's source_head), as
// test_b60_no_drift.cjs now reads it; scripts/test_b61_event_rows.cjs proves the working tree against it.
const B60_TREE='c6cad38c82e74cc8ae7c49ac501746d5b0b33803';
const TREE=clean(execFileSync('git',['show',B60_TREE+':GOAT_SequenceExport.mqh'],{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']}).toString('utf8'));
const B58=clean(execFileSync('git',['show',B58_SOURCE+':GOAT_SequenceExport.mqh'],{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']}).toString('utf8'));
let passed=0;const ok=()=>passed++;
function unit(src,signature){
 const a=src.indexOf(signature);assert.ok(a>=0,'missing '+signature);
 let i=src.indexOf('{',a),depth=1,j=i+1;for(;depth&&j<src.length;j++){if(src[j]==='{')depth++;if(src[j]==='}')depth--;}
 return src.slice(i+1,j-1);
}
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
const define=(src,name)=>{const m=src.match(new RegExp('^#define '+name+'\\s+(\\d+)\\s*$','m'));assert.ok(m,'missing define '+name);return Number(m[1]);};
const stripB60=body=>body.replace(/\n[ \t]*\/\/ B60:begin marks-interval\n[\s\S]*?\n[ \t]*\/\/ B60:end marks-interval/g,'');
const fmt=v=>typeof v==='boolean'?(v?'true':'false'):String(v);
const T0=1767225600;   // 2026-01-01 00:00:00, an hour end
assert.equal(T0%3600,0);
// One capture: a model of the terminal around the production functions of one source. marks=null runs B58 (no input).
function capture(src,marks,accountRows,opts={}){
 const writes=[],footers=[];
 const s={clock:T0,positions:[],positionSeq:{},balance:100000,equity:100000,margin:0,orders:0};
 const c={g_trace_enabled:true,g_trace_last_time:0,g_trace_ordinal:0,g_trace_rows:opts.startRows||0,g_trace_bytes:opts.startBytes||0,
  g_trace_initial_balance:100000,g_trace_files:[10,11,12,13,14,15],g_trace_sequences:[],g_trace_failed:false,g_trace_error:'',
  g_trace_tester_finished:false,g_trace_marks_changed_at:0,g_trace_marks_seconds:60,g_trace_last_frame:-1,g_trace_dirty:false,
  g_trace_deals:[1,2,3],g_trace_entry_deals:3,g_trace_path:'GOATSequencePending\\x\\',_Symbol:'XAGUSD',MAGIC1:7319,
  GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS:define(src,'GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS'),GOAT_TRACE_MARKS_COARSE_SECONDS:define(src,'GOAT_TRACE_MARKS_COARSE_SECONDS'),
  POSITION_SYMBOL:1,POSITION_MAGIC:2,POSITION_IDENTIFIER:3,POSITION_VOLUME:4,POSITION_PROFIT:5,POSITION_SWAP:6,
  ACCOUNT_BALANCE:1,ACCOUNT_EQUITY:2,ACCOUNT_MARGIN:3,FILE_WRITE:1,FILE_CSV:2,FILE_ANSI:4,FILE_COMMON:8,CP_UTF8:65001,INVALID_HANDLE:-1,
  Print:()=>{},MathAbs:Math.abs,GoatTraceClock:()=>s.clock*1000,TimeTradeServer:()=>s.clock,
  SymbolInfoTick:(symbol,quote)=>{quote.time_msc=s.clock*1000-250;return true;},GoatTraceBoundary:()=>{},GoatTraceFlush:()=>{},
  ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n;},ArrayInitialize:(a,v)=>{a.fill(v);return a.length;},
  PositionsTotal:()=>s.positions.length,PositionGetTicket:p=>{c.selected=s.positions[p];return c.selected?c.selected.ticket:0;},
  PositionGetString:()=>c.selected.symbol,PositionGetInteger:k=>k===c.POSITION_MAGIC?c.selected.magic:c.selected.identifier,
  PositionGetDouble:k=>k===c.POSITION_VOLUME?c.selected.volume:k===c.POSITION_PROFIT?c.selected.profit:c.selected.swap,
  GoatTracePositionSequence:id=>s.positionSeq[id]||0,GoatTraceSequenceIndex:id=>c.g_trace_sequences.findIndex(q=>q.id===id),
  OrdersTotal:()=>s.orders,AccountInfoDouble:k=>k===c.ACCOUNT_BALANCE?s.balance:k===c.ACCOUNT_EQUITY?s.equity:s.margin,
  FileWrite:(h,...a)=>{const line=a.map(fmt).join(',');(h===99?footers:writes).push([h,line]);return Buffer.byteLength(line+'\r\n');},
  FileOpen:()=>99,ResetLastError:()=>{},FileFlush:()=>{},GetLastError:()=>0,FileClose:()=>{},FileMove:()=>true,
  Sequence_Export_Account_Rows:accountRows,g_trace_account_rows_omitted:0};
 if(marks!==null){c.Sequence_Export_Marks_Seconds=marks;c.g_trace_marks_frames_skipped=0;}
 vm.createContext(c);
 vm.runInContext('function GoatTraceFail(reason){'+js(unit(src,'void GoatTraceFail(const string reason)'))+'}',c);
 vm.runInContext('function GoatTraceWritten(bytes){'+js(unit(src,'void GoatTraceWritten(const uint bytes)'))+'}',c);
 vm.runInContext('function GoatTraceMarks(reason,skip){'+js(unit(src,'void GoatTraceMarks(const string reason'))+'}',c);
 vm.runInContext('function GoatTraceTimer(){'+js(unit(src,'void GoatTraceTimer()'))+'}',c);
 vm.runInContext('function GoatTraceCompletion(reason){'+js(unit(src,'bool GoatTraceCompletion(const int reason)'))+'}',c);
 return {c,s,writes,footers};
}
// A run of 3 h 10 min on a one-second timer: s1 holds a position from the start and closes at 75 min; s2 opens then and
// closes at 150 min; s3 opens at 170 min and is still open at the end; a virtual sequence is never written. One event
// lands on an hour end (7200 s) right after that second's timer frame. Then tester_finished.
const END=3*3600+600;
function run(src,marks,accountRows,opts={}){
 const m=capture(src,marks,accountRows,opts),{c,s}=m;
 const seq=(id,direction,active)=>({id,direction,virtual_sequence:false,logical_active:active,ended:false,has_real_entry:true,profit:0,commission:-1.2,fee:0,swap:0});
 const s1=seq(101,0,true),s2=seq(102,1,false),s3=seq(104,1,false),sv=Object.assign(seq(103,0,true),{virtual_sequence:true,has_real_entry:false});
 c.g_trace_sequences.push(s1,sv,s2,s3);
 s.positionSeq={9001:101,9002:102,9004:104};
 s.positions=[{ticket:5001,symbol:'XAGUSD',magic:7319,identifier:9001,volume:0.1,profit:0,swap:0}];
 const settle=()=>{const realized=c.g_trace_sequences.reduce((t,q)=>t+q.profit+q.commission+q.fee+q.swap,0);
  s.balance=100000+realized;s.equity=s.balance+s.positions.reduce((t,p)=>t+p.profit+p.swap,0);s.margin=s.positions.length*33.3;s.orders=s.positions.length?1:0;};
 const events={
  [75*60+13]:()=>{s1.profit+=25.5;s1.swap=-0.98;s1.logical_active=false;s1.ended=true;
   s2.logical_active=true;s.positions=[{ticket:5002,symbol:'XAGUSD',magic:7319,identifier:9002,volume:0.2,profit:-3.1,swap:0}];},
  [7200]:()=>{s2.commission-=0.4;},
  [150*60+7]:()=>{s2.profit-=11.25;s2.logical_active=false;s2.ended=true;s.positions=[];},
  [170*60+41]:()=>{s3.logical_active=true;s.positions=[{ticket:5004,symbol:'XAGUSD',magic:7319,identifier:9004,volume:0.3,profit:0,swap:0}];},
 };
 settle();c.GoatTraceMarks('initial');
 for(let k=1;k<=END;k++){
  s.clock=T0+k;
  if(k%60===0) for(const p of s.positions){p.profit=Math.round(Math.sin(k/60)*1000)/100;p.swap=-0.07*Math.floor(k/3600);}
  settle();c.GoatTraceTimer();
  if(events[k]){events[k]();settle();c.GoatTraceMarks('deal');}
 }
 s.clock=T0+END+1;settle();if(opts.residual)s.balance+=opts.residual;
 c.GoatTraceMarks('tester_finished');c.g_trace_tester_finished=true;
 return m;
}
const state=m=>({ordinal:m.c.g_trace_ordinal,rows:m.c.g_trace_rows,bytes:m.c.g_trace_bytes,failed:m.c.g_trace_failed,error:m.c.g_trace_error,
 enabled:m.c.g_trace_enabled,changedAt:m.c.g_trace_marks_changed_at,interval:m.c.g_trace_marks_seconds,omitted:m.c.g_trace_account_rows_omitted});
const file=(m,h)=>m.writes.filter(w=>w[0]===h).map(w=>w[1]);
const bytesOf=lines=>lines.reduce((t,l)=>t+Buffer.byteLength(l+'\r\n'),0);
// A row's frame is skipped at 3600 when it is a "minute" frame off the hour. marks.csv: stamp is field 1, reason field 15;
// account.csv: stamp field 1, reason field 3.
const kept=(line,reasonAt)=>{const f=line.split(',');return f[reasonAt]!=='minute'||(Number(f[1])/1000)%3600===0;};
const marksKept=lines=>lines.filter(l=>kept(l,15)),accountKept=lines=>lines.filter(l=>kept(l,3));
// build_rows.read_paths (goatai docs/preregs/loser-model-20261114/build_rows.py), every sequence, no close cut.
function readPaths(lines){
 const HOUR=3600,marks=new Map();
 for(const l of lines){const f=l.split(',');const sq=Number(f[3]),t=Math.floor(Number(f[1])/1000);if(!marks.has(sq))marks.set(sq,[]);marks.get(sq).push([t,Number(f[14])]);}
 const out={};
 for(const [sq,m] of marks){
  m.sort((a,b)=>a[0]-b[0]);
  const t0=(Math.floor(m[0][0]/HOUR)+1)*HOUR,t1=(Math.floor(m.at(-1)[0]/HOUR)+1)*HOUR,vals=[];let i=0,last=0;
  for(let h=t0;h<=t1;h+=HOUR){while(i<m.length&&m[i][0]<=h){last=m[i][1];i++;}vals.push(Math.round(last*100)/100);}
  out[sq]=[t0,vals];
 }
 return out;
}

// 0. Shape.
assert.equal(unit(TREE,'void GoatTraceWritten(const uint bytes)'),unit(B58,'void GoatTraceWritten(const uint bytes)'),'GoatTraceWritten (the 512 MiB bound) is B58\'s');
assert.equal(unit(TREE,'void GoatTraceFail(const string reason)'),unit(B58,'void GoatTraceFail(const string reason)'));
assert.equal(stripB60(unit(TREE,'void GoatTraceMarks(const string reason')),unit(B58,'void GoatTraceMarks(const string reason)'),'GoatTraceMarks is B58\'s but for its marked blocks');
assert.equal(stripB60(unit(TREE,'void GoatTraceTimer()')),unit(B58,'void GoatTraceTimer()').replace('\n   GoatTraceMarks("minute");GoatTraceFlush();',''),
 'GoatTraceTimer is B58\'s but for its marked block, which replaces B58\'s one marks call');
for(const d of ['GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS','GOAT_TRACE_MARKS_COARSE_SECONDS']) assert.equal(define(TREE,d),define(B58,d),d+' is B58\'s');
ok();

// 1. At 60: B58 byte for byte, account rows on and off.
for(const rowsOn of [true,false]){
 const b58=run(B58,null,rowsOn),t60=run(TREE,60,rowsOn);
 assert.deepEqual(t60.writes,b58.writes,'60, account rows '+rowsOn+': every row B58 writes, in order, byte for byte');
 assert.deepEqual(state(t60),state(b58),'60: B58\'s ordinal, rows, bytes and status');
 assert.equal(t60.c.g_trace_marks_frames_skipped,0,'60: nothing skipped');
 assert.ok(file(b58,14).length>150,'the run writes a marks row each minute a sequence is active');
}
ok();

// 2 and 3. At 3600 against 60.
let skippedFrames=0;
for(const rowsOn of [true,false]){
 const t60=run(TREE,60,rowsOn),h=run(TREE,3600,rowsOn);
 const m60=file(t60,14),mh=file(h,14),a60=file(t60,15),ah=file(h,15);
 assert.deepEqual(mh,marksKept(m60),'3600: marks.csv is the 60 s rows less the skipped frames\', byte for byte, same ordinals');
 assert.ok(mh.length<m60.length/5,'and it is much smaller (in this short run the event frames are a large share)');
 assert.ok(mh.some(l=>l.endsWith(',minute')),'hour-end minute frames are kept');
 assert.ok(mh.filter(l=>l.endsWith(',deal')).length===m60.filter(l=>l.endsWith(',deal')).length,'every event frame is kept');
 assert.deepEqual(mh.filter(l=>l.endsWith(',tester_finished')),m60.filter(l=>l.endsWith(',tester_finished')),'the tester_finished rows are equal');
 assert.deepEqual(ah,rowsOn?accountKept(a60):[],'account.csv: the kept frames\' rows (on), none (off)');
 assert.deepEqual(h.writes.filter(w=>w[0]!==14&&w[0]!==15),t60.writes.filter(w=>w[0]!==14&&w[0]!==15),'no other write');
 const a=state(t60),b=state(h);
 assert.deepEqual([b.ordinal,b.rows,b.omitted],[a.ordinal,a.rows,a.omitted],'the ordinal, the row count and B58\'s omitted count end where the 60 s run\'s end');
 assert.equal(a.bytes-b.bytes,bytesOf(m60)-bytesOf(mh)+bytesOf(a60)-bytesOf(ah),'only the rows not written are not counted');
 assert.deepEqual([b.failed,b.error,b.enabled],[false,'',true]);
 // Skipped frames: the 60 s run's off-hour minute frames (an account row marks each frame when rows are on).
 const frames=new Set(m60.filter(l=>!kept(l,15)).map(l=>l.split(',')[1]));
 if(rowsOn){const all=new Set(a60.filter(l=>!kept(l,3)).map(l=>l.split(',')[1]));for(const f of frames)assert.ok(all.has(f));skippedFrames=all.size;
  assert.equal(h.c.g_trace_marks_frames_skipped,all.size,'the counter is the number of off-hour minute frames');}
 else assert.equal(h.c.g_trace_marks_frames_skipped,skippedFrames,'the counter does not depend on the account rows');
 assert.equal(skippedFrames,(END/60)-Math.floor(END/3600),'every off-hour minute of the run');
 // The shared ordinal: the kept rows and every skipped row's ordinal tile 1..n with account rows on.
 if(rowsOn){const ord=lines=>lines.map(l=>Number(l.split(',')[0]));
  const skipped=[...m60.filter(l=>!kept(l,15)),...a60.filter(l=>!kept(l,3))];
  assert.deepEqual([...ord(mh),...ord(ah),...ord(skipped)].sort((x,y)=>x-y),Array.from({length:a.ordinal},(_,i)=>i+1),'kept and skipped ordinals tile 1..n');}
 // 3. The registered read.
 const r60=readPaths(m60),rh=readPaths(mh);
 assert.deepEqual(rh,r60,'the registered read (last mark at or before every hour end, per sequence) is the 60 s run\'s');
 assert.deepEqual(Object.keys(r60).sort(),['101','102','104'],'every real sequence is read');
 assert.ok(Object.values(r60).reduce((t,[,v])=>t+v.length,0)>=6,'over several hour ends');
}
// The final reconciliation still runs at 3600.
{const h=run(TREE,3600,false,{residual:1.0});assert.deepEqual([h.c.g_trace_failed,h.c.g_trace_error],[true,'final native account cash/mark reconciliation residual']);}
ok();

// 4. The 1M-row switch lands at the same frame; after it 3600 keeps only the hour-end 300 s frames.
for(const rowsOn of [true,false]){
 const startRows=define(TREE,'GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS')-150;
 const b58=run(B58,null,rowsOn,{startRows}),t60=run(TREE,60,rowsOn,{startRows}),h=run(TREE,3600,rowsOn,{startRows});
 assert.deepEqual(t60.writes,b58.writes,'60 with the switch: B58\'s writes');
 assert.ok(t60.c.g_trace_marks_changed_at>T0*1000&&t60.c.g_trace_marks_changed_at<(T0+END)*1000,'the switch lands inside the run');
 assert.deepEqual([h.c.g_trace_marks_changed_at,h.c.g_trace_marks_seconds,h.c.g_trace_rows,h.c.g_trace_ordinal],
  [t60.c.g_trace_marks_changed_at,300,t60.c.g_trace_rows,t60.c.g_trace_ordinal],'3600: the same switch frame and time, the same rows and ordinal');
 const after=t60.c.g_trace_marks_changed_at;
 assert.ok(file(t60,14).some(l=>l.endsWith(',minute')&&Number(l.split(',')[1])>after&&(Number(l.split(',')[1])/1000)%3600!==0),'60: off-hour 300 s frames after the switch');
 assert.deepEqual(file(h,14),marksKept(file(t60,14)),'3600: the 60 s rows less every off-hour minute frame, before and after the switch');
 assert.deepEqual(readPaths(file(h,14)),readPaths(file(t60,14)),'the registered read is equal across the switch');
}
ok();

// 5. The 512 MiB bound: start where the 60 s cadence crosses it two thirds through the run.
{const full=state(run(TREE,60,false)).bytes,hourly=state(run(TREE,3600,false)).bytes;
 const startBytes=536870912-Math.floor(full*2/3);
 assert.ok(hourly<full*2/3,'the hourly capture is under the room left');
 const b58=run(B58,null,false,{startBytes}),t60=run(TREE,60,false,{startBytes}),h=run(TREE,3600,false,{startBytes});
 assert.deepEqual([b58.c.g_trace_failed,b58.c.g_trace_enabled,b58.c.g_trace_error],[true,false,'512 MiB capture resource limit exceeded'],'B58 stops at the bound');
 assert.deepEqual(state(t60),state(b58),'60: the same');
 assert.deepEqual([h.c.g_trace_failed,h.c.g_trace_enabled,h.c.g_trace_bytes],[false,true,startBytes+hourly],'3600: the capture goes on to the end');}
ok();

// 6. completion.csv.
{const lines=m=>{m.c.GoatTraceCompletion(1);return m.footers.map(f=>f[1]);};
 for(const rowsOn of [true,false]) for(const startRows of [0,define(TREE,'GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS')-150]){
  const b58=lines(run(B58,null,rowsOn,{startRows})),t60=lines(run(TREE,60,rowsOn,{startRows})),hRun=run(TREE,3600,rowsOn,{startRows}),h=lines(hRun);
  assert.deepEqual(t60,b58,'60: B58\'s completion.csv');
  const anchor=rowsOn?'marks_interval_changed_at,':'account_rows_omitted,';
  const at=b58.findIndex(l=>l.startsWith(anchor))+1;assert.ok(at>0);
  assert.deepEqual(h,[...b58.slice(0,at),'marks_seconds,3600','marks_frames_skipped,'+hRun.c.g_trace_marks_frames_skipped,...b58.slice(at)],
   '3600: B58\'s lines plus the two footers after '+anchor.slice(0,-1));
  assert.ok(hRun.c.g_trace_marks_frames_skipped>0);
  assert.equal(h.find(l=>l.startsWith('rows,')),b58.find(l=>l.startsWith('rows,')),'the rows footer counts the skipped rows, as if written');
  assert.equal(h.at(-2),'capture_status,complete-awaiting-external-reconciliation');
 }
 ok();}

// 7. manifest.json: GoatTracePublish's body statement on one modelled package.
{const statement=src=>{const a=src.indexOf('   string body="{\\"schemaVersion\\"');assert.ok(a>0);return src.slice(a+'   string body='.length,src.indexOf(';',a));};
 const expr=src=>statement(src).replace(/\/\/.*$/gm,'').replace(/\(long\)/g,'')
  .replace(/\(string\)([A-Za-z_]\w*\([^()]*\))/g,'S($1)').replace(/\(string\)\(/g,'S(').replace(/\(string\)([A-Za-z_]\w*)/g,'S($1)');
 const body=(src,marks,rowsOn,marksChangedAt)=>{
  const c={S:String,GoatSeqJson:v=>JSON.stringify(String(v)),DoubleToString:(v,d)=>v.toFixed(d),AccountInfoString:k=>k===1?'USD':'Darwinex-Demo',
   AccountInfoInteger:()=>100,ACCOUNT_CURRENCY:1,ACCOUNT_SERVER:2,ACCOUNT_LEVERAGE:3,g_trace_failed:false,g_trace_error:'',
   Sequence_Export_Id:'holdup-0123456789abcdef-00001',_Symbol:'XAGUSD',GOAT_BUILD_ID:'V1.49-BETA17-60',Sequence_Export_Model:4,
   g_trace_initial_balance:100000,Sequence_Export_Start:1767225600,Sequence_Export_End:1769904000,g_trace_first_time:1767225600000,
   g_trace_last_time:1769903940000,g_trace_marks_changed_at:marksChangedAt,GOAT_TRACE_MARKS_COARSE_SECONDS:300,
   csv:'{"path":"../a.csv","sha256":"00","bytes":1}',set:'{"path":"../a.set","sha256":"01","bytes":1}',source:'{"path":"source-inputs.set","sha256":"02","bytes":1}',
   effective:'{"path":"effective.set","sha256":"03","bytes":1}',actual:'{"path":"effective-inputs.set","sha256":"04","bytes":1}',
   raw:'{"path":"account.csv","sha256":"05","bytes":146}',receipt:'{"path":"report-reconciliation.json","sha256":"06","bytes":1}',
   Sequence_Export_Account_Rows:rowsOn,g_trace_account_rows_omitted:rowsOn?0:48};
  if(marks!==null){c.Sequence_Export_Marks_Seconds=marks;c.g_trace_marks_frames_skipped=marks===60?0:177;}
  vm.createContext(c);return vm.runInContext('('+expr(src)+')',c);};
 for(const rowsOn of [true,false]) for(const marksChangedAt of [0,1767229200000]){
  const b58=body(B58,null,rowsOn,marksChangedAt),t60=body(TREE,60,rowsOn,marksChangedAt),h=body(TREE,3600,rowsOn,marksChangedAt);
  assert.equal(t60,b58,'60: B58\'s manifest text');
  const pb=JSON.parse(b58),ph=JSON.parse(h);
  assert.deepEqual({...ph,sampling:null},{...pb,sampling:null},'3600: nothing outside the sampling block changes');
  const inserted=',"marksSeconds":3600,"marksFramesSkipped":177';
  assert.equal(h.replace(inserted,''),b58,'3600 is B58\'s text with the two keys inserted');
  const keys=Object.keys(ph.sampling);
  assert.deepEqual([ph.sampling.marksSeconds,ph.sampling.marksFramesSkipped],[3600,177]);
  assert.equal(keys.indexOf('marksFramesSkipped'),keys.indexOf('marksSeconds')+1);
  if(rowsOn) assert.equal(keys.at(-1),'marksFramesSkipped','at the end of the sampling block');
  else assert.deepEqual(keys.slice(-4),['marksSeconds','marksFramesSkipped','accountRows','accountRowsOmitted'],'before B58\'s account-rows keys');
 }
 ok();}
console.log(JSON.stringify({test:'b60_marks_interval',passed,baseline:B58_SOURCE,skippedFramesPerRun:skippedFrames,nativeTester:false}));
