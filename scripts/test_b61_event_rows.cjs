// B61 event-rows (Claude-Mac goatai#3136 7601056465): the sinput Sequence_Export_Event_Rows ("all", the default, B60's
// output; "live" the only other value). With "live" an event frame (reason "event", or "initial") writes a sequence's marks
// row unless the sequence is not logically active, holds no lots in that frame, and had no lifecycle row (allocated, active,
// first_real, end) and no deal since the previous event frame. A row not written adds no bytes but advances g_trace_ordinal
// and g_trace_rows exactly as if it were (as B60's skipped frames), so every other file keeps its ordinals. tester_finished
// and deinit still write every sequence; minute frames are unchanged.
// This runs the production capture of GOAT_SequenceExport.mqh after the syntax-only MQL-to-JS conversion of
// scripts/test_b60_marks_interval.cjs: GoatTraceFail, GoatTraceWritten, GoatTraceSequenceIndex, GoatTracePositionSequence,
// GoatTraceOrderSequence, GoatTraceBindPosition, GoatTraceEnsureSequence, GoatTraceActivate, GoatTraceOrderResult,
// GoatTraceDeal, GoatTraceDrainDeals, GoatTraceMarks, GoatTraceEnd, GoatTraceCommitEnd, GoatTraceBoundary, GoatTraceTimer,
// GoatTraceTesterFinished and GoatTraceCompletion, and the manifest statement of GoatTracePublish, driven by a modelled EA
// (orders, fills, partial closes, ends, refused and rejected orders, a virtual sequence), terminal (positions, deal history,
// account) and writer on a one-second timer: from this tree at "all" and "live", each at 60 and 3600 marks seconds with
// account rows on and off, and from B60's compiled commit (c6cad38c) on the same inputs.
// 0. Shape: this file with its B61 lines taken out is B60's, byte for byte.
// 1. "all" is B60: every write (file, bytes, order), the ordinal, the row and byte counts and the failure state, in every
//    combination; nothing is counted as skipped.
// 2. "live" against "all": lifecycle, orders, deals and account rows are the "all" run's byte for byte; marks.csv is the "all"
//    run's rows less exactly the non-live rows of event frames, every kept row byte for byte (same ordinal); the non-live rows
//    are read from the "all" run's own files (a marks row of an "event"/"initial" frame whose logical_active is false and lots
//    0, and whose sequence has no lifecycle row and no deal row since the previous event frame's account row); minute,
//    tester_finished and deinit rows are all kept; the written and skipped ordinals tile the "all" run's; the ordinal, the row
//    count, the 1M-row switch and the failure state end where "all"'s end; the bytes are less by exactly the rows not written;
//    the counter is the number of rows not written; every row not written carries exactly the values of the last row written
//    for its sequence (the read-equality induction: values change only through a deal, a lifecycle row or a position).
// 3. The registered read: every sequence's hour-end path (the last mark at or before every hour end, its whole value tuple,
//    the ended flag included) is the "all" run's; for an ended sequence, every later mark of the "all" run carries its ending
//    row's values, and in the "live" run that ending row is its last mark before tester_finished; tester_finished and deinit
//    list every sequence. Also with hourly marks (B60 3600) against the minute "all" run.
// 3b. A deal with no lifecycle row: a closing deal that enters the history only after its sequence's end frame, and a second
//    fill-and-close of a never-activated sequence (commission changes, no lifecycle row). Each changes the sequence's values in
//    an event frame where it is not active and holds no lots; "live" writes that row (a lifecycle-only rule would leave it out
//    and change the registered read), "all" is B60's, and 2 and 3 hold.
// 4. The 1M-row switch lands at the same frame and time.
// 5. The 512 MiB bound: a run "all" stops at the bound is not stopped with "live".
// 6. completion.csv: "all" is B60's lines; "live" is B60's plus event_rows,live and event_rows_skipped,<n> after B60's
//    marks footers (or B58's account-rows footers, or marks_interval_changed_at, whichever is last).
// 7. manifest.json: "all" is B60's text; "live" is B60's with "eventRows":"live","eventRowsSkipped":<n> inserted in the
//    sampling block after B60's marks keys and before B58's accountRows keys.
// 8. GoatTraceInit refuses every value but "all" and "live".
// 9. Mutants: each edit of the B61 lines below must fail 1-8. The equivalent edits (EQUIVALENT) must pass them: each is shown
//    to change nothing the proof can see, with the reason, rather than left out unseen.
// A failing capture (an end committed while its position stands, which the capture already fails) is run too: the row rule
// holds there as well (a sequence holding lots is written), but no read is claimed for it.
// Not proven here: the native tester. That is gate 5 on T3 (all vs live on one member), Claude-Mac's ruling.
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=process.env.GOAT_EA_ROOT||path.join(__dirname,'..');
const B60_SOURCE='c6cad38c82e74cc8ae7c49ac501746d5b0b33803';
const clean=t=>t.replace(/^﻿/,'').replace(/\r\n/g,'\n');
const TREE=clean(fs.readFileSync(path.join(ROOT,'GOAT_SequenceExport.mqh'),'utf8'));
const B60=clean(execFileSync('git',['show',B60_SOURCE+':GOAT_SequenceExport.mqh'],{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']}).toString('utf8'));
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
  .replace(/\((?:ulong|long|uint|int|double|datetime)\)/g,'')
  .replace(/\b(?:long|ulong|uint|int|double|bool|string)\s+(?=[A-Za-z_]\w*\s*=)/g,'let ');
 assert.ok(!/\b(MqlTick|ZeroMemory|GOAT_SEQ_FOOTER)\b/.test(t),'converted');
 return t;
}
const define=(src,name)=>{const m=src.match(new RegExp('^#define '+name+'\\s+(\\d+)\\s*$','m'));assert.ok(m,'missing define '+name);return Number(m[1]);};
// The B61 lines: its marked blocks and the lines carrying "// B61 event-rows".
const stripB61=src=>src.replace(/\n[ \t]*\/\/ B61:begin event-rows\n[\s\S]*?\n[ \t]*\/\/ B61:end event-rows/g,'').replace(/\n[^\n]*\/\/ B61 event-rows[^\n]*/g,'');
// GOAT_TRACE_SEQUENCE's fields at zero, as ZeroMemory leaves a new one.
function zeroSequence(src){
 const m=src.match(/struct GOAT_TRACE_SEQUENCE\s*\{([\s\S]*?)\};/);assert.ok(m,'the sequence struct');
 const o={};
 for(const decl of m[1].replace(/\/\/.*$/gm,'').split(';')){const d=decl.trim().match(/^(\w+)\s+([\w,\s]+)$/);if(!d)continue;
  for(const name of d[2].split(','))o[name.trim()]=d[1]==='bool'?false:0;}
 return o;
}
const fmt=v=>typeof v==='boolean'?(v?'true':'false'):String(v);
const T0=1767225600;   // 2026-01-01 00:00:00, an hour end
assert.equal(T0%3600,0);
const MAGIC=7319,SYM='XAGUSD',END=4*3600+40*60;
const FILES={run:10,lifecycle:11,orders:12,deals:13,marks:14,account:15};

// One capture: the production functions of one source around a modelled terminal. events=null runs B60 (no input).
function capture(src,o){
 const writes=[],footers=[];
 const s={clock:T0,positions:[],deals:[],ticket:5000};
 const ZERO=zeroSequence(src),dealBy=t=>s.deals.find(d=>d.ticket===t);
 const balance=()=>100000+s.deals.reduce((t,d)=>t+d.profit+d.commission+d.fee+d.swap,0);
 const c={g_trace_enabled:true,g_trace_failed:false,g_trace_error:'',g_trace_tester_finished:false,g_trace_current_sequence:0,
  g_trace_ordinal:0,g_trace_rows:o.startRows||0,g_trace_entry_deals:0,g_trace_bytes:o.startBytes||0,g_trace_first_time:T0*1000,
  g_trace_last_time:0,g_trace_last_frame:-1,g_trace_initial_balance:100000,g_trace_path:'GOATSequencePending\\x\\',g_trace_dirty:false,
  g_trace_history_count:0,g_trace_sequences:[],g_trace_orders:[],g_trace_order_sequences:[],g_trace_positions:[],g_trace_position_sequences:[],
  g_trace_deals:[],g_trace_files:[10,11,12,13,14,15],g_trace_pending_ends:[],g_trace_pending_end_times:[],g_trace_pending_end_reasons:[],
  g_trace_marks_seconds:60,g_trace_marks_changed_at:0,g_trace_account_rows_omitted:0,g_trace_marks_frames_skipped:0,
  GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS:define(src,'GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS'),GOAT_TRACE_MARKS_COARSE_SECONDS:define(src,'GOAT_TRACE_MARKS_COARSE_SECONDS'),
  Sequence_Export_Account_Rows:o.rows,Sequence_Export_Marks_Seconds:o.marks,_Symbol:SYM,MAGIC1:MAGIC,
  POSITION_SYMBOL:'symbol',POSITION_MAGIC:'magic',POSITION_IDENTIFIER:'identifier',POSITION_VOLUME:'volume',POSITION_PROFIT:'profit',POSITION_SWAP:'swap',
  DEAL_TYPE:'type',DEAL_SYMBOL:'symbol',DEAL_ORDER:'order',DEAL_POSITION_ID:'position',DEAL_ENTRY:'entry',DEAL_MAGIC:'magic',DEAL_TIME_MSC:'time',
  DEAL_PROFIT:'profit',DEAL_COMMISSION:'commission',DEAL_FEE:'fee',DEAL_SWAP:'swap',DEAL_VOLUME:'volume',DEAL_PRICE:'price',
  DEAL_TYPE_BUY:0,DEAL_TYPE_SELL:1,DEAL_ENTRY_IN:0,DEAL_ENTRY_OUT:1,DEAL_ENTRY_OUT_BY:3,
  ACCOUNT_BALANCE:1,ACCOUNT_EQUITY:2,ACCOUNT_MARGIN:3,FILE_WRITE:1,FILE_CSV:2,FILE_ANSI:4,FILE_COMMON:8,CP_UTF8:65001,INVALID_HANDLE:-1,
  Print:()=>{},MathAbs:Math.abs,GoatTraceClock:()=>s.clock*1000,TimeTradeServer:()=>s.clock,GoatTraceFlush:()=>{},
  SymbolInfoTick:(symbol,quote)=>{quote.time_msc=s.clock*1000-250;return true;},
  ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n;},ArrayInitialize:(a,v)=>{a.fill(v);return a.length;},
  PositionsTotal:()=>s.positions.length,PositionGetTicket:p=>{c.selected=s.positions[p];return c.selected?c.selected.ticket:0;},
  PositionGetString:k=>c.selected[k],PositionGetInteger:k=>c.selected[k],PositionGetDouble:k=>c.selected[k],OrdersTotal:()=>0,
  AccountInfoDouble:k=>k===c.ACCOUNT_BALANCE?balance():k===c.ACCOUNT_EQUITY?balance()+s.positions.reduce((t,p)=>t+p.profit+p.swap,0):s.positions.length*33.3,
  HistorySelect:()=>true,HistoryDealsTotal:()=>s.deals.length,HistoryDealGetTicket:i=>s.deals[i]?s.deals[i].ticket:0,
  HistoryDealGetInteger:(t,k)=>dealBy(t)[k],HistoryDealGetDouble:(t,k)=>dealBy(t)[k],HistoryDealGetString:(t,k)=>dealBy(t)[k],
  FileWrite:(h,...a)=>{const line=a.map(fmt).join(',');(h===99?footers:writes).push([h,line]);return Buffer.byteLength(line+'\r\n');},
  FileOpen:()=>99,ResetLastError:()=>{},FileFlush:()=>{},GetLastError:()=>0,FileClose:()=>{},FileMove:()=>true,ZERO:()=>({...ZERO})};
 if(o.events!==null){c.Sequence_Export_Event_Rows=o.events;c.g_trace_event_rows_skipped=0;}
 vm.createContext(c);
 const fn=(head,signature,pre=b=>b)=>vm.runInContext('function '+head+'{'+js(pre(unit(src,signature)))+'}',c);
 fn('GoatTraceFail(reason)','void GoatTraceFail(const string reason)');
 fn('GoatTraceWritten(bytes)','void GoatTraceWritten(const uint bytes)');
 fn('GoatTraceSequenceIndex(id)','int GoatTraceSequenceIndex(const ulong id)');
 fn('GoatTracePositionSequence(position)','ulong GoatTracePositionSequence(const ulong position)');
 fn('GoatTraceOrderSequence(order)','ulong GoatTraceOrderSequence(const ulong order)');
 fn('GoatTraceBindPosition(position,sequence)','void GoatTraceBindPosition(const ulong position,const ulong sequence)');
 // The sequence id is passed by reference: the model passes {v:id}.
 fn('GoatTraceEnsureSequence(ref,direction,virtual_sequence){let id=ref.v;','ulong GoatTraceEnsureSequence(ulong &id,const int direction,const bool virtual_sequence)',
  b=>b.replace('ZeroMemory(g_trace_sequences[count]);','g_trace_sequences[count]=ZERO();').replace(/return id;/g,'{ref.v=id;return id;}')+'}');
 fn('GoatTraceActivate(id)','void GoatTraceActivate(const ulong id)');
 fn('GoatTraceOrderResult(direction,request,result,sent)','void GoatTraceOrderResult(const int direction,const MqlTradeRequest &request,const MqlTradeResult &result,const bool sent)');
 fn('GoatTraceDeal(deal)','void GoatTraceDeal(const ulong deal)');
 fn('GoatTraceDrainDeals()','void GoatTraceDrainDeals()');
 fn('GoatTraceMarks(reason,skip=false)','void GoatTraceMarks(const string reason');
 fn('GoatTraceEnd(id,reason)','void GoatTraceEnd(const ulong id,const string reason)');
 fn('GoatTraceCommitEnd(id,reason,stamp)','void GoatTraceCommitEnd(const ulong id,const string reason,const long stamp)');
 fn('GoatTraceBoundary(force=false)','void GoatTraceBoundary(const bool force=false)');
 fn('GoatTraceTimer()','void GoatTraceTimer()');
 fn('GoatTraceTesterFinished()','void GoatTraceTesterFinished()');
 fn('GoatTraceCompletion(reason)','bool GoatTraceCompletion(const int reason)');
 return {c,s,writes,footers};
}
// The modelled EA: the calls GOAT V1.49.mq5 makes around a fill (Add_Level: EnsureSequence, OrderResult inside OpenPosition,
// Activate on a fill), a refused order (the direction guard: EnsureSequence only), a rejected order and an end; the fills
// and closes enter the deal history and the positions as MT5's would.
function ea({c,s}){
 const ticket=()=>++s.ticket;
 const fill=(r,dir,volume,{activate=true}={})=>{
  c.GoatTraceEnsureSequence(r,dir,false);c.g_trace_current_sequence=r.v;
  const order=ticket(),deal=ticket();
  s.deals.push({ticket:deal,type:dir,entry:0,order,position:order,magic:MAGIC,symbol:SYM,time:s.clock*1000+7,volume,price:24.5,
   profit:0,commission:-Math.round(volume*60)/10,fee:0,swap:0});
  s.positions.push({ticket:order,identifier:order,symbol:SYM,magic:MAGIC,volume,profit:0,swap:0,owner:r.v});
  c.GoatTraceOrderResult(dir,{volume},{order,deal,retcode:10009,volume,price:24.5},true);c.g_trace_current_sequence=0;
  if(activate) c.GoatTraceActivate(r.v);
 };
 const refuse=(r,dir)=>{c.GoatTraceEnsureSequence(r,dir,false);};
 const reject=(r,dir)=>{c.GoatTraceEnsureSequence(r,dir,false);c.g_trace_current_sequence=r.v;
  c.GoatTraceOrderResult(dir,{volume:0.1},{order:0,deal:0,retcode:10019,volume:0,price:0},true);c.g_trace_current_sequence=0;};
 const virt=(r,dir)=>{c.GoatTraceEnsureSequence(r,dir,true);c.GoatTraceActivate(r.v);};
 // Close the positions of sequence id (all, or part of the first one; a partial close uses the local helper's magic 0).
 const close=(id,dir,partial=0)=>{
  for(const p of s.positions.filter(q=>q.owner===id)){
   const volume=partial||p.volume,share=volume/p.volume,profit=Math.round(p.profit*share*100)/100,swap=Math.round(p.swap*share*100)/100;
   s.deals.push({ticket:ticket(),type:1-dir,entry:1,order:ticket(),position:p.identifier,magic:partial?0:MAGIC,symbol:SYM,time:s.clock*1000+9,
    volume,price:24.6,profit,commission:0,fee:0,swap});
   if(partial){p.volume=Math.round((p.volume-volume)*100)/100;p.profit-=profit;p.swap-=swap;break;}
   s.positions.splice(s.positions.indexOf(p),1);
  }
 };
 const end=(r,reason)=>{c.GoatTraceEnd(r.v,reason);r.v=0;};
 // The positions close now, but their closing deals enter the deal history only at release() (a later tick): the drain that
 // reads them comes after the sequence's end frame.
 const closeLate=(id,dir)=>{const n=s.deals.length;close(id,dir);s.held=(s.held||[]).concat(s.deals.splice(n));};
 const release=()=>{s.deals.push(...(s.held||[]));s.held=[];};
 return {fill,refuse,reject,virt,close,end,closeLate,release};
}
// The main run, 4 h 40 min: every way a sequence starts, holds, ends or stays idle around the event frames.
const MAIN=(e,q)=>({
 30:()=>e.fill(q.s1,0,0.1),                                        // s1 opens: allocated, active, first_real
 200:()=>e.refuse(q.s2,1),                                         // s2 allocated, its order refused unsent: nothing dirty
 250:()=>e.fill(q.s1,0,0.1),                                       // s1 adds a level: the first event frame since s2's allocation (a minute frame came between)
 400:()=>e.virt(q.s3,0),                                           // a virtual sequence: never written
 1000:()=>e.reject(q.s6,1),                                        // s6 allocated, its order rejected (dirty): never active
 [75*60+13]:()=>{e.close(q.s1.v,0);e.end(q.s1,'tp');e.fill(q.s4,1,0.2);},   // s1 closes and ends; s4 opens in the same tick
 5400:()=>e.end(q.s3,'virtual end'),
 7200:()=>e.fill(q.s4,1,0.1),                                      // on an hour end, after that second's timer frame
 8000:()=>{e.fill(q.s5,0,0.3);e.close(q.s5.v,0);e.end(q.s5,'sl');},   // s5 opens, closes and ends in one tick
 9000:()=>e.close(q.s4.v,1,0.1),                                   // s4 partial close
 8500:()=>e.refuse(q.s9,1),                                       // s9 allocated, its order refused unsent (the 9000 frame takes the allocation)
 9007:()=>{e.fill(q.s9,1,0.2,{activate:false});e.close(q.s9.v,1);}, // s9 fills though its open reported failure (never activated) and is closed in that tick: first_real alone
 10800:()=>e.fill(q.s2,1,0.1),                                     // s2 (allocated at 200) opens for real, its id kept
 12000:()=>e.close(q.s4.v,1),                                     // s4's last position closes (a broker take-profit): active, no lots
 12030:()=>e.end(q.s4,'tp'),                                       // the EA ends s4 on its next tick
 14400:()=>{e.close(q.s2.v,1);e.end(q.s2,'tp');},                   // on an hour end
 15000:()=>e.fill(q.s7,0,0.1),                                     // s7 is still open at the end
});
// A failing capture: s8's end is committed while its position stands (GoatTraceFail), and the position closes later.
const FAILING=(e,q)=>Object.assign(MAIN(e,q),{
 3000:()=>e.fill(q.s8,0,0.1),
 3300:()=>{q.s8id=q.s8.v;e.end(q.s8,'premature');},
 3350:()=>e.fill(q.s1,0,0.1),                                      // an event frame while ended s8 still holds lots
 3400:()=>e.close(q.s8id,0),
});
// 3b. Deals with no lifecycle row, in a complete capture: values change where the sequence is not active and holds no lots.
const LATE=(e,q)=>Object.assign(MAIN(e,q),{
 1800:()=>e.fill(q.s10,0,0.1),                                     // s10 opens
 7800:()=>{q.s10id=q.s10.v;e.closeLate(q.s10.v,0);e.end(q.s10,'tp');},   // s10's position closes and the EA ends it; the closing deal is not yet in the history
 11400:()=>{e.fill(q.s11,1,0.1,{activate:false});e.close(q.s11.v,1);},     // s11 fills though its open reported failure (never activated), closed in that tick: first_real
 12600:()=>e.release(),                                            // s10's closing deal enters the history: drained in an event frame after s10's end frame
 13200:()=>{e.fill(q.s11,1,0.2,{activate:false});e.close(q.s11.v,1);},     // s11 again: a fill and a close, its commission changes, no lifecycle row
});
function run(src,o,scenario=MAIN){
 const m=capture(src,o),{c,s}=m,e=ea(m);
 const q={};for(const k of ['s1','s2','s3','s4','s5','s6','s7','s8','s9','s10','s11'])q[k]={v:0};
 m.q=q;
 const events=scenario(e,q);
 c.GoatTraceMarks('initial');                                    // GoatTraceInit's last frame
 for(let k=1;k<=END;k++){
  s.clock=T0+k;
  if(k%60===0) for(const p of s.positions){p.profit=Math.round(Math.sin(k/60+p.ticket)*1000*p.volume)/100;p.swap=-Math.round(7*Math.floor(k/3600)*p.volume*10)/100;}
  c.GoatTraceTimer();                                            // OnTimer
  if(events[k]){const before=s.deals.length;events[k]();c.GoatTraceBoundary();   // OnTick, then its boundary
   for(let d=before;d<s.deals.length;d++) c.GoatTraceBoundary(true);}         // one OnTradeTransaction DEAL_ADD per new deal
 }
 s.clock=T0+END+1;
 c.GoatTraceTesterFinished();                                    // OnTester
 c.GoatTraceBoundary(true);c.GoatTraceMarks('deinit');           // GoatTraceClose's frame
 return m;
}
const state=m=>({ordinal:m.c.g_trace_ordinal,rows:m.c.g_trace_rows,bytes:m.c.g_trace_bytes,failed:m.c.g_trace_failed,error:m.c.g_trace_error,
 enabled:m.c.g_trace_enabled,changedAt:m.c.g_trace_marks_changed_at,interval:m.c.g_trace_marks_seconds,omitted:m.c.g_trace_account_rows_omitted,
 marksSkipped:m.c.g_trace_marks_frames_skipped});
const file=(m,h)=>m.writes.filter(w=>w[0]===h).map(w=>w[1]);
const ord=l=>Number(l.split(',')[0]);
const bytesOf=lines=>lines.reduce((t,l)=>t+Buffer.byteLength(l+'\r\n'),0);
const isEvent=r=>r==='event'||r==='initial';
// The non-live rows of event frames, read from an "all" run with account rows on (its account rows close each frame): a marks
// row of an "event"/"initial" frame with logical_active false and lots 0 whose sequence has no lifecycle row and no deal row
// since the previous event frame's account row. By ordinal; every other capture of the same run has the same ordinals.
// deals=false reads lifecycle rows alone (the rule before deals counted), to show which rows only a deal makes live.
function nonLive(all,deals=true){
 const out=new Set(),changed=new Set();
 for(const [h,line] of all.writes){
  const f=line.split(',');
  if(h===FILES.lifecycle||(deals&&h===FILES.deals)) changed.add(f[2]);
  else if(h===FILES.marks&&isEvent(f[15])&&f[5]!=='true'&&Number(f[7])===0&&!changed.has(f[3])) out.add(Number(f[0]));
  else if(h===FILES.account&&isEvent(f[3])) changed.clear();
 }
 return out;
}
// build_rows.read_paths (goatai docs/preregs/loser-model-20261114/build_rows.py), every sequence, no close cut, on the whole
// value tuple (direction ... equity_pnl, so the ended flag too): the last mark at or before every hour end.
function readPaths(lines){
 const HOUR=3600,marks=new Map();
 for(const l of lines){const f=l.split(',');if(!marks.has(f[3]))marks.set(f[3],[]);marks.get(f[3]).push([Math.floor(Number(f[1])/1000),f.slice(4,15).join(',')]);}
 const out={};
 for(const [sq,m] of marks){
  m.sort((a,b)=>a[0]-b[0]);
  const t0=(Math.floor(m[0][0]/HOUR)+1)*HOUR,t1=(Math.floor(m.at(-1)[0]/HOUR)+1)*HOUR,vals=[];let i=0,last=null;
  for(let h=t0;h<=t1;h+=HOUR){while(i<m.length&&m[i][0]<=h){last=m[i][1];i++;}vals.push(last);}
  out[sq]=[t0,vals];
 }
 return out;
}
const ordinals=m=>m.writes.map(w=>ord(w[1])).sort((x,y)=>x-y);
// 2. "live" against "all" on one setting; returns the rows not written.
function compare(all,live,skip,label){
 const ma=file(all,FILES.marks),ml=file(live,FILES.marks);
 assert.deepEqual(live.writes.filter(w=>w[0]!==FILES.marks),all.writes.filter(w=>w[0]!==FILES.marks),label+': lifecycle, orders, deals and account rows are the all run\'s');
 const skipped=ma.filter(l=>skip.has(ord(l)));
 assert.ok(skipped.length>0,label+': the run has non-live event rows');
 assert.deepEqual(ml,ma.filter(l=>!skip.has(ord(l))),label+': marks.csv is the all run\'s rows less exactly the non-live event rows, byte for byte');
 assert.ok(skipped.every(l=>l.endsWith(',event')),label+': only event frames lose rows');
 for(const r of ['minute','tester_finished','deinit','initial']) assert.deepEqual(ml.filter(l=>l.endsWith(','+r)),ma.filter(l=>l.endsWith(','+r)),label+': every '+r+' row is kept');
 assert.deepEqual(ordinals(all),[...ordinals(live),...skipped.map(ord)].sort((x,y)=>x-y),label+': the written and the skipped ordinals tile the all run\'s');
 const a=state(all),b=state(live);
 assert.deepEqual({...b,bytes:0},{...a,bytes:0},label+': the ordinal, the row count, the switch, B58\'s and B60\'s counts and the failure state are the all run\'s');
 assert.equal(a.bytes-b.bytes,bytesOf(skipped),label+': only the rows not written are not counted');
 assert.deepEqual([all.c.g_trace_event_rows_skipped,live.c.g_trace_event_rows_skipped],[0,skipped.length],label+': the counter is the number of rows not written');
 // The read-equality induction: a row not written carries exactly the values of the last row written for its sequence.
 {const out=new Set(skipped.map(ord)),last=new Map(),value=l=>l.split(',').slice(4,15).join(',');
  for(const l of ma){const id=l.split(',')[3];
   if(out.has(ord(l))) assert.equal(value(l),last.get(id),label+': row '+ord(l)+' not written equals sequence '+id+'\'s last written row');
   else last.set(id,value(l));}}
 return skipped;
}
const SETTINGS=[[60,true],[60,false],[3600,true],[3600,false]];

function verify(src){
 const results={};
 // 0. Shape.
 assert.equal(stripB61(src),B60,'GOAT_SequenceExport.mqh with its B61 lines taken out is B60\'s');
 for(const d of ['GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS','GOAT_TRACE_MARKS_COARSE_SECONDS']) assert.equal(define(src,d),define(B60,d),d+' is B60\'s');
 assert.ok(unit(src,'void GoatTraceClose(const int reason)').includes('if(g_trace_enabled) {GoatTraceBoundary(true);GoatTraceMarks("deinit");}'),'the deinit frame the model runs');
 assert.ok(unit(src,'bool GoatTraceInit()').trimEnd().endsWith('GoatTraceMarks("initial");GoatTraceFlush();\n   return !g_trace_failed;'),'the initial frame the model runs');
 // 1. "all" is B60.
 for(const [marks,rows] of SETTINGS){
  const b60=run(B60,{marks,rows,events:null}),all=run(src,{marks,rows,events:'all'});
  assert.deepEqual(all.writes,b60.writes,'all, '+marks+' s, account rows '+rows+': every row B60 writes, in order, byte for byte');
  assert.deepEqual(state(all),state(b60),'all: B60\'s ordinal, rows, bytes and status');
  assert.equal(all.c.g_trace_event_rows_skipped,0,'all: nothing skipped');
  assert.equal(all.c.g_trace_failed,false,'the main run is a complete capture');
 }
 // 2 and 3. "live" against "all".
 const skip=nonLive(run(src,{marks:60,rows:true,events:'all'}));
 const minuteAll=file(run(src,{marks:60,rows:true,events:'all'}),FILES.marks);
 for(const [marks,rows] of SETTINGS){
  const label='live, '+marks+' s, account rows '+rows;
  const all=run(src,{marks,rows,events:'all'}),live=run(src,{marks,rows,events:'live'});
  const skipped=compare(all,live,skip,label);
  if(marks===60&&rows) results.skippedRows=skipped.length,results.rows=file(all,FILES.marks).length;
  const ma=file(all,FILES.marks),ml=file(live,FILES.marks);
  // 3. The registered read.
  assert.deepEqual(readPaths(ml),readPaths(ma),label+': every sequence\'s hour-end path is the all run\'s');
  assert.deepEqual(readPaths(ml),readPaths(minuteAll),label+': and the minute all run\'s');
  const life=file(all,FILES.lifecycle).map(l=>l.split(','));
  const ends=life.filter(f=>f[5]==='end').map(f=>[f[2],Number(f[0])]);
  const written=[...new Set(ma.map(l=>l.split(',')[3]))];
  assert.ok(ends.filter(([id])=>written.includes(id)).length>=4,label+': several written sequences end in the run');
  for(const [id,at] of ends){
   const rowsOf=lines=>lines.filter(l=>l.split(',')[3]===id);
   const after=rowsOf(ma).filter(l=>ord(l)>at);
   if(!after.length) continue;          // a virtual sequence: never written
   const value=l=>l.split(',').slice(4,15).join(',');
   assert.ok(after[0].endsWith(',event'),label+': sequence '+id+' is written at its ending event');
   assert.ok(after.every(l=>value(l)===value(after[0])),label+': every later mark of ended sequence '+id+' carries its ending row\'s values');
   const lastLive=rowsOf(ml).filter(l=>ord(l)>at&&!l.endsWith(',tester_finished')&&!l.endsWith(',deinit'));
   assert.deepEqual(lastLive,[after[0]],label+': with live, the ending row is ended sequence '+id+'\'s only mark before tester_finished');
  }
  for(const r of ['tester_finished','deinit']) assert.deepEqual(ml.filter(l=>l.endsWith(','+r)).map(l=>l.split(',')[3]).sort(),[...written].sort(),label+': '+r+' lists every sequence');
 }
 // 3b. A deal with no lifecycle row (a closing deal drained after its sequence's end frame; a never-activated sequence's second
 // fill and close): live writes the row that carries the change.
 {const lateAll=run(src,{marks:60,rows:true,events:'all'},LATE);
  assert.equal(lateAll.c.g_trace_failed,false,'the late-deal run is a complete capture');
  const lateSkip=nonLive(lateAll),lifecycleOnly=nonLive(lateAll,false);
  const ma=file(lateAll,FILES.marks),deals=file(lateAll,FILES.deals).map(l=>l.split(','));
  const s10=String(lateAll.q.s10id),s11=String(lateAll.q.s11.v),value=l=>l.split(',').slice(4,15).join(',');
  const dealOnly=[];
  for(const [id,ended] of [[s10,'true'],[s11,'false']]){
   const lastDeal=Math.max(...deals.filter(f=>f[2]===id).map(f=>Number(f[0])));
   const rowsOf=ma.filter(l=>l.split(',')[3]===id),i=rowsOf.findIndex(l=>ord(l)>lastDeal),row=rowsOf[i],f=row.split(',');
   assert.deepEqual([f[15],f[5],f[6],Number(f[7])],['event','false',ended,0],'sequence '+id+': the row after its last deal is an event row, not active, no lots');
   assert.notEqual(value(row),value(rowsOf[i-1]),'sequence '+id+': the deal changed its values');
   assert.ok(lifecycleOnly.has(ord(row))&&!lateSkip.has(ord(row)),'sequence '+id+': only the deal makes that row live');
   dealOnly.push(row);
  }
  assert.ok(Number(deals.find(f=>f[2]===s10&&f[8]==='1')[0])>Number(file(lateAll,FILES.lifecycle).map(l=>l.split(',')).find(f=>f[2]===s10&&f[5]==='end')[0]),
   's10\'s closing deal is drained after its end row');
  // Without the deal, the registered read would change: those rows carry the value every later hour end reads.
  assert.notDeepEqual(readPaths(ma.filter(l=>!lifecycleOnly.has(ord(l)))),readPaths(ma),'a lifecycle-only rule would change the registered read');
  for(const [marks,rows] of SETTINGS){
   const label='late deals, live, '+marks+' s, account rows '+rows;
   const all=run(src,{marks,rows,events:'all'},LATE),live=run(src,{marks,rows,events:'live'},LATE);
   assert.deepEqual(all.writes,run(B60,{marks,rows,events:null},LATE).writes,label+': all is B60\'s, byte for byte');
   compare(all,live,lateSkip,label);
   const ml=file(live,FILES.marks);
   for(const row of dealOnly) assert.ok(ml.includes(row),label+': live writes the row the deal changed, '+row.split(',').slice(0,4).join(','));
   assert.deepEqual(readPaths(ml),readPaths(file(all,FILES.marks)),label+': every sequence\'s hour-end path is the all run\'s');
  }}
 // The failing capture: the row rule holds (an ended sequence holding lots is written), no read is claimed.
 {const failSkip=nonLive(run(src,{marks:60,rows:true,events:'all'},FAILING));
  for(const [marks,rows] of SETTINGS){
   const all=run(src,{marks,rows,events:'all'},FAILING),live=run(src,{marks,rows,events:'live'},FAILING);
   assert.deepEqual([all.c.g_trace_failed,all.c.g_trace_error],[true,'standing position without active logical sequence'],'the failing run fails');
   compare(all,live,failSkip,'failing capture, live, '+marks+' s, account rows '+rows);
   assert.ok(file(live,FILES.marks).some(l=>{const f=l.split(',');return f[15]==='event'&&f[5]==='false'&&f[6]==='true'&&Number(f[7])>0;}),
    'an ended sequence that holds lots is written with live');
  }}
 // 4. The 1M-row switch.
 {const startRows=define(src,'GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS')-150;
  const switchSkip=nonLive(run(src,{marks:60,rows:true,events:'all',startRows}));
  for(const [marks,rows] of SETTINGS){
   const all=run(src,{marks,rows,events:'all',startRows}),live=run(src,{marks,rows,events:'live',startRows});
   assert.ok(all.c.g_trace_marks_changed_at>T0*1000&&all.c.g_trace_marks_changed_at<(T0+END)*1000,'the switch lands inside the run');
   compare(all,live,switchSkip,'1M-row switch, live, '+marks+' s, account rows '+rows);
   assert.deepEqual(readPaths(file(live,FILES.marks)),readPaths(file(all,FILES.marks)),'the registered read is equal across the switch');
  }}
 // 5. The 512 MiB bound: room for the live capture exactly.
 {const liveBytes=state(run(src,{marks:60,rows:false,events:'live'})).bytes,startBytes=536870912-liveBytes;
  const b60=run(B60,{marks:60,rows:false,events:null,startBytes}),all=run(src,{marks:60,rows:false,events:'all',startBytes}),live=run(src,{marks:60,rows:false,events:'live',startBytes});
  assert.deepEqual([b60.c.g_trace_failed,b60.c.g_trace_enabled,b60.c.g_trace_error],[true,false,'512 MiB capture resource limit exceeded'],'B60 stops at the bound');
  assert.deepEqual(state(all),state(b60),'all: the same');
  assert.deepEqual([live.c.g_trace_failed,live.c.g_trace_enabled,live.c.g_trace_bytes],[false,true,536870912],'live: the capture goes on to the end');}
 // 6. completion.csv.
 {const lines=m=>{m.c.GoatTraceCompletion(1);return m.footers.map(f=>f[1]);};
  for(const [marks,rows] of SETTINGS) for(const startRows of [0,define(src,'GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS')-150]){
   const b60=lines(run(B60,{marks,rows,events:null,startRows})),all=lines(run(src,{marks,rows,events:'all',startRows}));
   const liveRun=run(src,{marks,rows,events:'live',startRows}),live=lines(liveRun);
   assert.deepEqual(all,b60,'all: B60\'s completion.csv');
   const anchor=marks!==60?'marks_frames_skipped,':!rows?'account_rows_omitted,':'marks_interval_changed_at,';
   const at=b60.findIndex(l=>l.startsWith(anchor))+1;assert.ok(at>0);
   assert.ok(liveRun.c.g_trace_event_rows_skipped>0);
   assert.deepEqual(live,[...b60.slice(0,at),'event_rows,live','event_rows_skipped,'+liveRun.c.g_trace_event_rows_skipped,...b60.slice(at)],
    'live: B60\'s lines plus the two footers after '+anchor.slice(0,-1));
   assert.equal(live.find(l=>l.startsWith('rows,')),b60.find(l=>l.startsWith('rows,')),'the rows footer counts the rows not written, as if written');
   assert.equal(live.at(-2),'capture_status,complete-awaiting-external-reconciliation');
  }}
 // 7. manifest.json: GoatTracePublish's body statement on one modelled package.
 {const statement=s=>{const a=s.indexOf('   string body="{\\"schemaVersion\\"');assert.ok(a>0);return s.slice(a+'   string body='.length,s.indexOf(';',a));};
  const expr=s=>statement(s).replace(/\/\/.*$/gm,'').replace(/\(long\)/g,'')
   .replace(/\(string\)([A-Za-z_]\w*\([^()]*\))/g,'S($1)').replace(/\(string\)\(/g,'S(').replace(/\(string\)([A-Za-z_]\w*)/g,'S($1)');
  const body=(s,marks,rowsOn,marksChangedAt,events)=>{
   const c={S:String,GoatSeqJson:v=>JSON.stringify(String(v)),DoubleToString:(v,d)=>v.toFixed(d),AccountInfoString:k=>k===1?'USD':'Darwinex-Demo',
    AccountInfoInteger:()=>100,ACCOUNT_CURRENCY:1,ACCOUNT_SERVER:2,ACCOUNT_LEVERAGE:3,g_trace_failed:false,g_trace_error:'',
    Sequence_Export_Id:'holdup-0123456789abcdef-00001',_Symbol:'XAGUSD',GOAT_BUILD_ID:'V1.49-BETA17-61',Sequence_Export_Model:4,
    g_trace_initial_balance:100000,Sequence_Export_Start:1767225600,Sequence_Export_End:1769904000,g_trace_first_time:1767225600000,
    g_trace_last_time:1769903940000,g_trace_marks_changed_at:marksChangedAt,GOAT_TRACE_MARKS_COARSE_SECONDS:300,
    csv:'{"path":"../a.csv","sha256":"00","bytes":1}',set:'{"path":"../a.set","sha256":"01","bytes":1}',source:'{"path":"source-inputs.set","sha256":"02","bytes":1}',
    effective:'{"path":"effective.set","sha256":"03","bytes":1}',actual:'{"path":"effective-inputs.set","sha256":"04","bytes":1}',
    raw:'{"path":"account.csv","sha256":"05","bytes":146}',receipt:'{"path":"report-reconciliation.json","sha256":"06","bytes":1}',
    Sequence_Export_Account_Rows:rowsOn,g_trace_account_rows_omitted:rowsOn?0:48,g_trace_rows:98765,Sequence_Export_Marks_Seconds:marks,g_trace_marks_frames_skipped:marks===60?0:177};
   if(events!==null){c.Sequence_Export_Event_Rows=events;c.g_trace_event_rows_skipped=events==='all'?0:4321;}
   vm.createContext(c);return vm.runInContext('('+expr(s)+')',c);};
  for(const marks of [60,3600]) for(const rowsOn of [true,false]) for(const marksChangedAt of [0,1767229200000]){
   const b60=body(B60,marks,rowsOn,marksChangedAt,null),all=body(src,marks,rowsOn,marksChangedAt,'all'),live=body(src,marks,rowsOn,marksChangedAt,'live');
   assert.equal(all,b60,'all: B60\'s manifest text');
   const pb=JSON.parse(b60),pl=JSON.parse(live);
   assert.deepEqual({...pl,sampling:null},{...pb,sampling:null},'live: nothing outside the sampling block changes');
   const inserted=',"eventRows":"live","eventRowsSkipped":4321';
   assert.equal(live.replace(inserted,''),b60,'live is B60\'s text with the two keys inserted');
   const keys=Object.keys(pl.sampling),bkeys=Object.keys(pb.sampling);
   assert.deepEqual([pl.sampling.eventRows,pl.sampling.eventRowsSkipped],['live',4321]);
   const tail=bkeys.filter(k=>k.startsWith('accountRows'));
   assert.deepEqual(keys,[...bkeys.filter(k=>!k.startsWith('accountRows')),'eventRows','eventRowsSkipped',...tail],
    'after B60\'s marks keys (when written) and before B58\'s accountRows keys (when written)');
  }}
 // 8. GoatTraceInit refuses every other value.
 {const init=unit(src,'bool GoatTraceInit()');
  const block=init.match(/\n[ \t]*\/\/ B61:begin event-rows\n([\s\S]*?)\n[ \t]*\/\/ B61:end event-rows/);assert.ok(block,'the init check');
  const accepts=v=>{const c={Sequence_Export_Event_Rows:v,Print:()=>{},StringFind:(s,f)=>s.indexOf(f)};vm.createContext(c);return vm.runInContext('(function(){'+js(block[1])+'\nreturn true;})()',c);};
  assert.deepEqual(['all','live'].map(accepts),[true,true],'all and live start a capture');
  for(const v of ['','All','ALL','Live','LIVE',' all','all ','live ','none','1','0','true','false','all,live'])
   assert.equal(accepts(v),false,'refused at init: '+JSON.stringify(v));}
 return results;
}

// The main proof.
const results=verify(TREE);
// 9. Mutants: each edit of a B61 line must fail the proof above.
const MUTANTS=[
 ['live never skips','if(live_frame && !g_trace_sequences[i].logical_active','if(false && !g_trace_sequences[i].logical_active'],
 ['a skipped row keeps no ordinal','{++g_trace_ordinal;g_trace_rows++;g_trace_event_rows_skipped++;continue;}','{g_trace_rows++;g_trace_event_rows_skipped++;continue;}'],
 ['a skipped row is not counted in the rows','{++g_trace_ordinal;g_trace_rows++;g_trace_event_rows_skipped++;continue;}','{++g_trace_ordinal;g_trace_event_rows_skipped++;continue;}'],
 ['a skipped row is not counted as skipped','{++g_trace_ordinal;g_trace_rows++;g_trace_event_rows_skipped++;continue;}','{++g_trace_ordinal;g_trace_rows++;continue;}'],
 ['live also thins tester_finished and deinit','(Sequence_Export_Event_Rows=="live" && (reason=="event" || reason=="initial"))','(Sequence_Export_Event_Rows=="live" && reason!="minute")'],
 ['live thins every frame','(Sequence_Export_Event_Rows=="live" && (reason=="event" || reason=="initial"))','(Sequence_Export_Event_Rows=="live")'],
 ['live also thins deinit','(Sequence_Export_Event_Rows=="live" && (reason=="event" || reason=="initial"))','(Sequence_Export_Event_Rows=="live" && (reason=="event" || reason=="initial" || reason=="deinit"))'],
 ['a sequence holding lots is skipped','!g_trace_sequences[i].logical_active && lots[i]==0.0 && !g_trace_sequences[i].state_changed','!g_trace_sequences[i].logical_active && !g_trace_sequences[i].state_changed'],
 ['an active sequence is skipped','!g_trace_sequences[i].logical_active && lots[i]==0.0 && !g_trace_sequences[i].state_changed','lots[i]==0.0 && !g_trace_sequences[i].state_changed'],
 ['a state change is ignored','!g_trace_sequences[i].logical_active && lots[i]==0.0 && !g_trace_sequences[i].state_changed','!g_trace_sequences[i].logical_active && lots[i]==0.0'],
 ['an allocation is not a state change','   g_trace_sequences[count].state_changed=true; // B61 event-rows: allocated\n',''],
 ['a deal is not a state change','   g_trace_sequences[index].state_changed=true; // B61 event-rows: deal\n',''],
 ['an end is not a state change','   g_trace_sequences[index].state_changed=true; // B61 event-rows: end\n',''],
 ['state changes are never consumed','if(reason=="event" || reason=="initial") for(int i=0;i<count;++i) g_trace_sequences[i].state_changed=false;',''],
 ['a minute frame consumes the state changes','if(reason=="event" || reason=="initial") for(int i=0;i<count;++i) g_trace_sequences[i].state_changed=false;','for(int i=0;i<count;++i) g_trace_sequences[i].state_changed=false;'],
 ['the footers written at all','   if(Sequence_Export_Event_Rows!="all")\n     {\n      GOAT_SEQ_FOOTER("event_rows"','   if(true)\n     {\n      GOAT_SEQ_FOOTER("event_rows"'],
 ['the footer counts B60\'s frames','GOAT_SEQ_FOOTER("event_rows_skipped",g_trace_event_rows_skipped)','GOAT_SEQ_FOOTER("event_rows_skipped",g_trace_marks_frames_skipped)'],
 ['the manifest keys written at all','(Sequence_Export_Event_Rows=="all" ? "" : ",\\"eventRows\\":"','(false ? "" : ",\\"eventRows\\":"'],
 ['the manifest count is not the counter','",\\"eventRowsSkipped\\":"+(string)g_trace_event_rows_skipped','",\\"eventRowsSkipped\\":"+(string)g_trace_rows'],
 ['init accepts any value','if(Sequence_Export_Event_Rows!="all" && Sequence_Export_Event_Rows!="live") {','if(false) {'],
 ['init accepts any spelling of live','if(Sequence_Export_Event_Rows!="all" && Sequence_Export_Event_Rows!="live") {','if(Sequence_Export_Event_Rows!="all" && StringFind(Sequence_Export_Event_Rows,"live")<0) {'],
];
// Equivalent edits: each must pass the proof, so it is shown to change nothing, not left out unseen.
const EQUIVALENT=[
 // GoatTraceDeal writes first_real only for an entry deal, and the deal flag below it, in the same call with no return
 // between, sets the flag for every deal: the first_real flag is kept so that every lifecycle row sets it on its own line.
 ['a first real entry is not a state change','         g_trace_sequences[index].state_changed=true; // B61 event-rows: first_real\n',''],
 // An activation leaves logical_active true at the next event frame, so the row is written unless the sequence ended in the
 // same boundary, and the end sets the flag.
 ['an activation is not a state change','   g_trace_sequences[index].state_changed=true; // B61 event-rows: active\n',''],
 // GoatTraceInit's initial frame runs before any sequence exists.
 ['the initial frame never leaves rows out','(Sequence_Export_Event_Rows=="live" && (reason=="event" || reason=="initial"))','(Sequence_Export_Event_Rows=="live" && reason=="event")'],
];
let killed=0,equivalent=0;const survivors=[],kills=[];
const apply=(label,from,to)=>{const n=TREE.split(from).length-1;assert.equal(n,1,'mutant "'+label+'": its anchor occurs exactly once (found '+n+')');return TREE.replace(from,()=>to);};
for(const [label,from,to] of MUTANTS){
 const mutated=apply(label,from,to);
 try{verify(mutated);survivors.push(label);}
 catch(error){killed++;kills.push([label,String(error.message).split('\n')[0].slice(0,140)]);}
}
for(const [label,from,to] of EQUIVALENT){verify(apply(label,from,to));equivalent++;}
if(process.env.GOAT_B61_SHOW_KILLS) for(const [label,why] of kills) console.log('killed: '+label+' <- '+why);
assert.deepEqual(survivors,[],'every mutant is caught');
console.log(JSON.stringify({test:'b61_event_rows',passed:11,baseline:B60_SOURCE,marksRows:results.rows,eventRowsSkipped:results.skippedRows,
 mutants:{killed,total:MUTANTS.length,equivalentShownEquivalent:equivalent},nativeTester:false}));
