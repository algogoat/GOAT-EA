// B57 brk-start-seq (PR A of docs/b55/BREAKOUT_SEQUENCE_SPEC.md, GOAT-EA#311; Claude-Mac's ruling 6789761527): with the
// sinput BRK_Start_Seq on, breakout A (BRK_Mode N-bar or prior day, B54's signal unchanged) opens the FIRST position of an
// Engine_Grid sequence; the grid's own code adds, locks, trails and closes it. Through scripts/b50_tick_harness.cjs (the
// real UpdateCurrentSignals, SignalEntryTrigger, the SEQUENCE methods, GoatTickBody and OnInit's slices), spec 6.3:
// 1. The start: a break opens level 1 at the ask (bid) on the first signal check after the trigger bar closes; the start
//    evidence line (Q11) follows the sequence's own "Sequence Started @" and "Lvl 01 ... Filled" lines, one per start.
// 2. Re-entry (3.5 item 1, Q2 option (b)): a sequence that closes inside its break bar never restarts on that break; the next
//    break bar starts one; a refused first order records nothing, so the next check on the same bar starts it.
// 3. The prior-day latch (3.5 item 2, Q3): an up-cross starts a sequence, it closes, a second up-cross the same D is latched
//    (BRK_Once_Per_Level=false trades it, item 1 still holding inside the bar); the down-cross starts the sell.
// 4. Reverse_Seq (3.4): the up break starts a sell, the second faded sell is latched, the down break starts a buy.
//    Allow_Opposite_Seq both ways (false: the sell waits for the buy to close, nothing recorded meanwhile, so it starts in the
//    same trigger bar once free); Mode_Trade long-only and short-only.
// 5. Adds by grid distance with no break (BRK_Sig neutral), and the lock, trail and flat end exactly as a non-breakout grid
//    sequence with the same sizes that starts on the same tick; that control restarts at once, the breakout one does not.
// 6. Pip-only sizes (Q6): OnInit creates the ATR handles, so BRK_Buffer_ATR reads its ATR (a close inside the buffer starts
//    nothing, past it starts); with the switch off a pip-only grid creates none (B56's handles); ATR sizes create one pair.
// 7. FastSpeed_Flag true and false trade alike, on every scenario above.
// 8. OnInit: the switch's neighbours (the delay rule, ORB on the grid, a breakout on the grid with the switch off, the live
//    chart); scripts/test_b55_init.cjs proves every b55-init rule on the axis SETs and the spec's table.
// 9. Load-bearing: the spec's mutants (6.3: the bar skip removed, the skip keyed by position side, the latch not called under
//    the grid, a start recorded on a refused order, the term read by the add block, ORB let through 5129, 5128 dropped, the
//    ATR handles not created for pip sizes, the delay rule dropped) plus the latch not recorded, must each be caught.
// Switch-off parity with B56 is scripts/test_b57_parity.cjs. What this does not prove: compile cleanliness, MT5's fills and
// tick order (the first-EX5 checks of spec 6.4, owed with the go-ahead).
'use strict';
const assert=require('node:assert/strict');
const H=require('./b50_tick_harness.cjs');
const K=H.API_CONSTANTS,HR=3600;
const T=(y,m,d,h=0,mi=0,s=0)=>Date.UTC(y,m-1,d,h,mi,s)/1000;
const SEC={[K.PERIOD_M1]:60,[K.PERIOD_M5]:300,[K.PERIOD_M15]:900,[K.PERIOD_M30]:1800,[K.PERIOD_H1]:3600,[K.PERIOD_H4]:14400,[K.PERIOD_D1]:86400};
const bar=(open,high,low,close)=>({open,high,low,close});
const FLAT=bar(1.1,1.1,1.1,1.1);
const seriesOf=bars=>(tf,shift,barTime)=>((bars[SEC[tf]]||{})[barTime])||FLAT;   // every other bar is flat at 1.1000
const tree=H.loadSources();
const OP=(()=>{const m=H.compile(tree).macros;return {BUY:Number(m.get('OP_BUY').body),SELL:Number(m.get('OP_SELL').body),NULL:Number(m.get('OP_NULL').body)};})();
// A breakout sequence as spec section 7 lists it for the templates: the grid engine, the switch, both delays 0, no delayed
// lots, RSI off (it would gate every add); every other entry term off, no bias. The sizes are the grid's defaults, all in
// pips (Grid_Size 10, Lock_Profit_Size 30, TP 2 x LP, TSL 5): the pip-only case of question 6.
const SEQ={EMA_Mode:'Trade_Disabled',ADX_Mode:'Trade_Disabled',RSI_Mode:'RSI_Disabled',Mode_Bias:'Bias_Disabled',
 Engine_Mode:'Engine_Grid',BRK_Start_Seq:true,Delay_Trade:0,Delay_Trade_Live:0,Delay_Lots_Add:false,BRK_TF_:'TF_H1'};
const ATR=0.0010;
// OnInit's Sell_EN line (GOAT V1.49.mq5:4525). The harness's 'buyen' slice runs the Buy_EN line before it only, so Sell_EN
// would keep its declared false: then UpdateCurrentSignals' FastSpeed return (both sides done) would freeze every signal while
// the buy side alone is traded, which the EA never does under Long_and_Short. The world sets it as that line does.
const SELL_EN_LINE='if(Mode_Trade==Long_and_Short || Mode_Trade==Short) Sell_EN=true;    else Sell_EN=false;';
assert.equal(tree[H.MAIN].split('\n').filter(l=>l.trim()===SELL_EN_LINE).length,1,'OnInit derives Sell_EN as the world below does');
function world(files,{inputs={},at,bars={},atr=()=>ATR,fastSpeed=true,tester=true}={}){
 const W=H.build({files},{tester,fastSpeed,start:at,inputs:{...SEQ,...inputs},series:seriesOf(bars),
  indicator:(name,buffer,shift,w)=>name==='ATR_MA'?atr(shift,w):undefined});
 W.ctx.Sell_EN=(W.ctx.Mode_Trade===W.ctx.Long_and_Short||W.ctx.Mode_Trade===W.ctx.Short);
 return W;
}
function path(points){   // a tick every 20 s (7 s past), linear between [time, bid] points
 const ticks=[];
 for(let k=1;k<points.length;k++){const [t0,p0]=points[k-1],[t1,p1]=points[k];for(let t=t0;t<t1;t+=20) ticks.push([t+7,p0+(p1-p0)*(t-t0)/(t1-t0)]);}
 return ticks;
}
const at=(h,m=0,s=0)=>T(2026,10,6,h,m,s);   // Tuesday 2026-10-06
const hm=t=>new Date(t*1000).toISOString().slice(11,16);
const sends=W=>W.w.trace.filter(x=>x.op==='OrderSend');
const kinds=W=>sends(W).map(x=>(x.type===0?'buy':'sell')+'@'+hm(x.time)).join(',');
const bare=W=>JSON.stringify(W.w.trace.map(({comment,...x})=>x));   // FastSpeed sends no comment, as B53 does
const EVIDENCE=/^GOAT signals: BRK sequence start signal=(BUY|SELL) side=(BUY|SELL) mode=(NBar|PriorDay) bar=(\S+ \S+) close=(\S+) level=(\S+) symbol=(\S+)$/;
const evidence=W=>W.w.logs.filter(l=>EVIDENCE.test(l)).map(l=>{const m=l.match(EVIDENCE);return [m[1],m[2],m[3],m[4],m[5],m[6]].join(' ');});

// N-bar, N=3, H1 trigger bars: 06:00-08:00 high 1.1000 (low 1.0990); 09:00 closes 1.1010 (a break: evaluated at 10:00); 10:00
// closes 1.1070 above 07:00-09:00's high 1.1012 (a second break bar, evaluated at 11:00); 11:00 on is flat inside the channel.
const tue=h=>T(2026,10,6,h);
const CH=bar(1.0995,1.1000,1.0990,1.0995);
const nbarBars=(close9=1.1010,bar10=bar(1.1010,1.1075,1.1005,1.1070))=>({[HR]:{[tue(6)]:CH,[tue(7)]:CH,[tue(8)]:CH,[tue(9)]:bar(1.0995,1.1012,1.0995,close9),[tue(10)]:bar10}});
const NBAR={BRK_Mode:'BRK_NBar',BRK_Bars:3};
// The buy from the 09:00 break takes its TP (entry + 2 x 30 pips) by 10:19, inside the 10:00 bar, and the price stays there.
const RISE=[[at(10),1.1000],[at(10,20),1.1070],[at(11),1.1070],[at(11,30),1.1070]];

// 1-2. The start, the evidence line, re-entry, a refused first order.
function startAndReentry(files){
 const P=[];
 const W=world(files,{inputs:NBAR,at:at(9,59),bars:nbarBars()});W.run(path(RISE));
 // The harness's signal check runs on each new minute from 10:01 (Signal_Sample_Period M1).
 if(kinds(W)!=='buy@10:01,buy@11:00') P.push('nbar: orders '+kinds(W)+', wanted buy@10:01,buy@11:00 (no restart on the 09:00 break after its TP; the 10:00 break bar starts one)');
 const take=W.w.trace.find(x=>x.op==='BrokerTake');
 if(!take||take.time>=at(11)) P.push('nbar: the first sequence takes its TP inside its break bar ('+(take?hm(take.time):'none')+')');
 // Level 1 at the ask of the first check after the bar (10:01:07: bid 1.10035, ask 1.10045), its TP the grid's (+60 pips).
 const first=sends(W)[0];
 if(!first||first.type!==0||first.time!==at(10,1,7)||first.price!==1.10045||first.tp!==1.10645)
  P.push('nbar: the first order is level 1 of a buy sequence at the ask of the 10:01 check, TP +60 pips ('+JSON.stringify(first)+')');
 const ev=evidence(W);
 const wantEv=['BUY BUY NBar 2026.10.06 09:00 1.10100 1.10000','BUY BUY NBar 2026.10.06 10:00 1.10700 1.10120'];
 if(JSON.stringify(ev)!==JSON.stringify(wantEv)) P.push('nbar: evidence '+JSON.stringify(ev)+', wanted '+JSON.stringify(wantEv));
 // Each evidence line follows its own start's lines (spec 6.4 check 3): "Sequence Started @" and "Lvl 01 ... Filled" on the
 // side it names, after the previous evidence line; every "Lvl 01" has one.
 {let since=0;const logs=W.w.logs;
  for(let i=0;i<logs.length;i++){const m=logs[i].match(EVIDENCE);if(!m)continue;
   const side=m[2]==='BUY'?'Buy':'Sell',between=logs.slice(since,i);
   if(!between.some(l=>new RegExp(' '+side+' Sequence Started @ ').test(l))||!new RegExp(' '+side+' Lvl 01: Price=\\S+ Lots=\\S+ Filled$').test(logs[i-1]))
    P.push('nbar: evidence line '+i+' does not follow its start\'s "Sequence Started @" and "Lvl 01 ... Filled" ('+side+')');
   since=i+1;}
  const lvl1=logs.filter(l=>/ Lvl 01: .* Filled$/.test(l)).length;
  if(lvl1!==ev.length) P.push('nbar: '+lvl1+' "Lvl 01" lines, '+ev.length+' evidence lines');}
 // A refused first order: the 10:01 check's order fails (the broker refuses it), nothing is recorded, and the 10:02 check
 // starts the sequence on the same break bar.
 const R=world(files,{inputs:NBAR,at:at(9,59),bars:nbarBars()});
 for(const [t,bid] of path(RISE)){R.w.rejectOrders=t<at(10,1,20);R.tick(t,bid);}
 const opened=R.w.deals.filter(d=>d.entry===0).map(d=>hm(d.time)).join(',');
 if(kinds(R)!=='buy@10:01,buy@10:02,buy@11:00'||opened!=='10:02,11:00') P.push('refused first order: sent '+kinds(R)+', opened '+opened+', wanted sent buy@10:01,buy@10:02,buy@11:00 and opened 10:02,11:00');
 if(evidence(R).length!==2||!/09:00/.test(evidence(R)[0])) P.push('refused first order: evidence '+JSON.stringify(evidence(R))+', wanted the 10:02 start (bar 09:00) and the 11:00 one');
 return {P,W};
}

// 3-4. Prior day. Monday 2026-10-05's D1 bar: high 1.1000, low 1.0900. Tuesday's H1 closes: 08:00 1.0990, 09:00 1.1010 (an
// up-cross), 10:00 1.0995, 11:00 1.1012 (a second up-cross, the same D), 12:00 1.0895 (a down-cross); the rest flat at 1.1000.
const DAY_BARS={[86400]:{[T(2026,10,5)]:bar(1.095,1.1000,1.0900,1.095)},[HR]:{[tue(8)]:bar(1.099,1.099,1.099,1.0990),
 [tue(9)]:bar(1.099,1.101,1.099,1.1010),[tue(10)]:bar(1.1,1.1,1.099,1.0995),[tue(11)]:bar(1.0995,1.1012,1.0995,1.1012),
 [tue(12)]:bar(1.1012,1.1012,1.0895,1.0895)}};
const PDAY={BRK_Mode:'BRK_PriorDay'};
const UP=[[at(10),1.1000],[at(10,20),1.1070],[at(14),1.1070]];     // the buy takes its TP by 10:19
const DOWN=[[at(10),1.1000],[at(10,20),1.0930],[at(14),1.0930]];   // the faded sell takes its TP by 10:19
const LATE=[[at(10),1.1000],[at(13,20),1.1000],[at(13,30),1.1070],[at(14),1.1070]];   // the buy holds to 13:2x, then its TP
const pdRun=(files,inputs,points,fastSpeed=true)=>{const W=world(files,{inputs:{...PDAY,...inputs},at:at(9,59),bars:DAY_BARS,fastSpeed});W.run(path(points));return W;};
const PRIOR_DAY=[
 // [label, inputs, path, orders wanted, evidence wanted (signal side bar level)]
 ['latch on',{},UP,'buy@10:01,sell@13:00',['BUY BUY 09:00 1.10000','SELL SELL 12:00 1.09000']],
 ['latch off (BRK_Once_Per_Level=false)',{BRK_Once_Per_Level:false},UP,'buy@10:01,buy@12:00,sell@13:00',['BUY BUY 09:00 1.10000','BUY BUY 11:00 1.10000','SELL SELL 12:00 1.09000']],
 ['Reverse_Seq, latch on',{Reverse_Seq:true},DOWN,'sell@10:01,buy@13:00',['BUY SELL 09:00 1.10000','SELL BUY 12:00 1.09000']],
 ['Reverse_Seq, latch off',{Reverse_Seq:true,BRK_Once_Per_Level:false},DOWN,'sell@10:01,sell@12:00,buy@13:00',['BUY SELL 09:00 1.10000','BUY SELL 11:00 1.10000','SELL BUY 12:00 1.09000']],
 // The sell starts at 13:00 beside the open buy; the price then rises against it, so the grid adds sell levels (adds: the
 // orders after the starts are the grid's, so only the starts are compared, with the evidence).
 ['Allow_Opposite_Seq=true',{},LATE,'buy@10:01,sell@13:00',['BUY BUY 09:00 1.10000','SELL SELL 12:00 1.09000'],'adds'],
 ['Mode_Trade long-only',{Mode_Trade:'Long'},UP,'buy@10:01',['BUY BUY 09:00 1.10000']],
 ['Mode_Trade short-only',{Mode_Trade:'Short'},UP,'sell@13:00',['SELL SELL 12:00 1.09000']],
];
function priorDay(files){
 const P=[];
 for(const [label,inputs,points,want,wantEv,adds] of PRIOR_DAY){
  const W=pdRun(files,inputs,points);
  if(adds?!(kinds(W)+',').startsWith(want+',sell@'):kinds(W)!==want) P.push('prior day, '+label+': orders '+kinds(W)+', wanted '+want+(adds?' then sell adds':''));
  const ev=evidence(W).map(e=>{const f=e.split(' ');return [f[0],f[1],f[4],f[6]].join(' ');});
  if(wantEv&&JSON.stringify(ev)!==JSON.stringify(wantEv)) P.push('prior day, '+label+': evidence '+JSON.stringify(ev)+', wanted '+JSON.stringify(wantEv));
  if(evidence(W).some(e=>!/ PriorDay /.test(e))) P.push('prior day, '+label+': the evidence names mode=PriorDay');
 }
 // Allow_Opposite_Seq=false: the 12:00 down-cross (read from 13:00) starts nothing while the buy is traded and records
 // nothing, so once the buy takes its TP (13:2x) the next check, still in the 13:00 bar, starts the sell.
 const W=pdRun(files,{Allow_Opposite_Seq:false},LATE);
 const take=W.w.trace.findIndex(x=>x.op==='BrokerTake'),sell=W.w.trace.findIndex(x=>x.op==='OrderSend'&&x.type===1);
 const tt=take>=0?W.w.trace[take].time:0,st=sell>=0?W.w.trace[sell].time:0;
 if(take<0||sell<take||!(tt>at(13)&&st<at(14))||sends(W).length!==2||sends(W)[0].type!==0)
  P.push('prior day, Allow_Opposite_Seq=false: orders '+kinds(W)+', TP at '+(take>=0?hm(tt):'none')+'; wanted the buy, then the sell after its TP in the 13:00 bar');
 return P;
}

// 5. Adds and the grid's own exits, against a non-breakout sequence with the same sizes. N-bar bars with the 10:00 bar inside
// the channel, so BRK_Sig is neutral from 11:00; long-only, so the control (every entry term off) starts only the buy too.
const ADD_BARS=nbarBars(1.1010,bar(1.1,1.1005,1.0995,1.1000));
const ADD_PATH=[[at(10),1.1000],[at(11),1.1000],[at(11,40),1.0950],[at(12,30),1.1030],[at(13,30),1.0990],[at(14),1.0990]];
// Run with FastSpeed both ways: long-only, FastSpeed freezes UpdateCurrentSignals while the buy is traded (main's "every
// enabled side traded" return), so only the visual run reads BRK_Sig neutral during the adds; both must add.
function addsAndExits(files){
 const P=[];
 for(const fastSpeed of [true,false]){
  const mode=fastSpeed?'FastSpeed':'visual',seen=[];
  const A=world(files,{inputs:{...NBAR,Mode_Trade:'Long'},at:at(9,59),bars:ADD_BARS,fastSpeed});
  const C=world(files,{inputs:{BRK_Mode:'BRK_Disabled',BRK_Start_Seq:false,Mode_Trade:'Long'},at:at(9,59),bars:ADD_BARS,fastSpeed});
  let flatAt=null,wasOpen=false;
  for(const [t,bid] of path(ADD_PATH)){
   const before=sends(A).length;
   A.tick(t,bid);C.tick(t,bid);
   if(sends(A).length>before) seen.push(A.ctx.BRK_Sig);
   if(flatAt===null){
    if(C.w.positions.length>0) wasOpen=true;
    else if(wasOpen){flatAt=t;
     if(bare(A)!==bare(C)) P.push('adds and exits ('+mode+'): the breakout sequence trades as the non-breakout one with the same sizes, to its flat end at '+hm(t));
     if(A.w.positions.length!==0) P.push('adds and exits ('+mode+'): the breakout sequence is flat when the control is ('+hm(t)+')');}
   }
  }
  if(flatAt===null) P.push('adds and exits ('+mode+'): the control sequence never ended (fixture)');
  const adds=sends(A).filter(x=>x.time>=at(11));
  if(sends(A)[0]?.time!==at(10,1,7)||adds.length<2) P.push('adds and exits ('+mode+'): start at 10:01 and at least 2 adds after 11:00 (orders '+kinds(A)+')');
  if(!fastSpeed&&seen.slice(1).some(s=>s!==OP.NULL)) P.push('adds and exits (visual): every add with BRK_Sig neutral ('+seen.map(s=>s===OP.BUY?'BUY':s===OP.NULL?'NULL':s).join(',')+')');
  if(!A.w.trace.some(x=>x.op==='PositionModify')) P.push('adds and exits ('+mode+'): the lock and trail modify the stops (fixture)');
  if(flatAt!==null){
   if(sends(A).some(x=>x.time>flatAt)) P.push('adds and exits ('+mode+'): no new start without a new break ('+kinds(A)+')');
   if(!sends(C).some(x=>x.time>flatAt)) P.push('adds and exits ('+mode+'): the control restarts at once (level-triggered), the breakout one does not (fixture)');
  }
  if(evidence(A).length!==1) P.push('adds and exits ('+mode+'): one evidence line, for the start only ('+evidence(A).length+')');
 }
 return P;
}

// 6. Pip-only sizes and the ATR handles; the buffer reads its ATR.
function atrHandles(files){
 const P=[];
 const handles=W=>Object.values(W.w.handleNames).filter(n=>/^ATR/.test(n)).sort().join(',');
 const on=world(files,{inputs:NBAR,at:at(9,59),bars:nbarBars()});
 if(handles(on)!=='ATR,ATR_MA'||on.w.handleNames[on.ctx.ATR_MA_handle]!=='ATR_MA') P.push('atr: the switch with pip-only sizes creates the ATR handles ('+handles(on)+', ATR_MA_handle '+on.ctx.ATR_MA_handle+')');
 const off=world(files,{inputs:{BRK_Mode:'BRK_Disabled',BRK_Start_Seq:false},at:at(9,59),bars:nbarBars()});
 if(handles(off)!==''||off.ctx.ATR_MA_handle!==0) P.push('atr: switch off, a pip-only grid creates no ATR handle, as B56 ('+handles(off)+')');
 const atrSizes=world(files,{inputs:{...NBAR,Grid_Size:-1.5,Lock_Profit_Size:-1.0,TSL_Size:-0.4},at:at(9,59),bars:nbarBars()});
 if(handles(atrSizes)!=='ATR,ATR_MA') P.push('atr: ATR sizes create one pair, the grid\'s ('+handles(atrSizes)+')');
 // BRK_Buffer_ATR 1.0 x 0.0010: the 09:00 close 1.1010 is at the level plus the buffer (no break); 1.1011 is past it.
 const at10=world(files,{inputs:{...NBAR,BRK_Buffer_ATR:1.0},at:at(9,59),bars:nbarBars()});at10.run(path(RISE));
 if(kinds(at10)!=='buy@11:00') P.push('atr: a close inside the buffer starts nothing; the 10:00 break past it starts at 11:00 (orders '+kinds(at10)+')');
 const past=world(files,{inputs:{...NBAR,BRK_Buffer_ATR:1.0},at:at(9,59),bars:nbarBars(1.1011)});past.run(path(RISE));
 if(kinds(past)!=='buy@10:01,buy@11:00') P.push('atr: a close past the buffer starts at 10:01 (orders '+kinds(past)+')');
 if(evidence(past)[0]!=='BUY BUY NBar 2026.10.06 09:00 1.10110 1.10100') P.push('atr: the evidence level includes the buffer ('+evidence(past)[0]+')');
 for(const W of [at10,past]) if(W.w.logs.some(l=>/GOAT signals: BRK ATR unreadable/.test(l))) P.push('atr: no "ATR unreadable" line with pip-only sizes');
 return P;
}

// 7. FastSpeed both ways.
function fastSpeed(files){
 const P=[];
 for(const [label,run] of [
  ['nbar',fs=>{const W=world(files,{inputs:NBAR,at:at(9,59),bars:nbarBars(),fastSpeed:fs});W.run(path(RISE));return W;}],
  ['adds',fs=>{const W=world(files,{inputs:{...NBAR,Mode_Trade:'Long'},at:at(9,59),bars:ADD_BARS,fastSpeed:fs});W.run(path(ADD_PATH));return W;}],
  ...PRIOR_DAY.map(([label,inputs,points])=>['prior day, '+label,fs=>pdRun(files,inputs,points,fs)]),
  ['prior day, Allow_Opposite_Seq=false',fs=>pdRun(files,{Allow_Opposite_Seq:false},LATE,fs)],
 ]){
  const fast=run(true),visual=run(false);
  if(bare(fast)!==bare(visual)) P.push('FastSpeed true and false trade alike ('+label+')');
  if(JSON.stringify(evidence(fast))!==JSON.stringify(evidence(visual))) P.push('FastSpeed true and false give the same evidence ('+label+')');
 }
 return P;
}

// 8. OnInit: the switch's neighbours.
function init(files,inputs,tester=true){
 const alerts=[];
 try{H.build({files},{tester,inputs:{...SEQ,...inputs},indicator:()=>undefined,world:{alerts}});return 'ok';}
 catch(e){if(e.initCode===undefined)throw e;return e.initCode+' '+alerts.at(-1);}
}
const C_PI=K.INIT_PARAMETERS_INCORRECT,C_IF=K.INIT_FAILED;
function initRules(files){
 const P=[],expect=(what,got,want)=>{if(got!==want)P.push('init, '+what+': '+got+', wanted '+want);};
 expect('a breakout sequence (N-bar)',init(files,NBAR),'ok');
 expect('a breakout sequence (prior day)',init(files,PDAY),'ok');
 expect('the switch with Delay_Trade=1',init(files,{...NBAR,Delay_Trade:1}),C_PI+' Initialization Failed: BRK_Start_Seq needs Delay_Trade=0 and Delay_Trade_Live=0 (the break opens the sequence\'s first position).');
 expect('a breakout on the grid with the switch off',init(files,{...NBAR,BRK_Start_Seq:false}),C_PI+' Initialization Failed: BRK_Mode needs the single-trade engine (Engine_Mode=Engine_Single).');
 expect('ORB on the grid, the switch off',init(files,{BRK_Start_Seq:false,ORB_Mode:'ORB_Breakout'}),C_PI+' Initialization Failed: ORB_Mode needs the single-trade engine (Engine_Mode=Engine_Single).');
 expect('ORB with a breakout sequence',init(files,{...NBAR,ORB_Mode:'ORB_Breakout'}),C_PI+' Initialization Failed: ORB_Mode needs the single-trade engine (Engine_Mode=Engine_Single).');
 expect('the switch on a live chart',init(files,NBAR,false),C_IF+' Initialization Failed: BRK_Start_Seq is tester-only in B55; use BRK_Start_Seq=false on a live chart.');
 return P;
}

const all=files=>{const s=startAndReentry(files);return [...s.P,...priorDay(files),...addsAndExits(files),...atrHandles(files),...fastSpeed(files),...initRules(files)];};
const problems=all(tree);
assert.deepEqual(problems,[],'brk-start-seq on the tree');

// 9. Mutants. Each is [label, [[from, to], ...], must]: one mutant at one or more sites; must (a pattern) names a problem it
// has to raise, beyond being caught at all.
const mutate=pairs=>{let text=tree[H.MAIN];
 for(const [a,b] of pairs){assert.equal(text.split(a).length-1,1,'mutant anchor '+JSON.stringify(a));text=text.replace(a,()=>b);}
 return {...tree,[H.MAIN]:text};};
const MUTANTS=[
 ['the bar skip removed',[['if(g_GoatBrkSigBar>0 && g_GoatBrkSeqBar[signal]==g_GoatBrkSigBar) return true;','if(false) return true;']],/^nbar: orders buy@10:01,buy@10:19/],
 ['the skip keyed by position side',[['   g_GoatBrkSeqBar[signal]=g_GoatBrkSigBar;\n   GoatBrkLatch(signal);','   g_GoatBrkSeqBar[side]=g_GoatBrkSigBar;\n   GoatBrkLatch(side);']],/^prior day, Reverse_Seq, latch on: orders/],
 ['the latch not called under the grid',[['return GoatBrkLatched(signal);','return false;']],/^prior day, latch on: orders buy@10:01,buy@12:00/],
 ['the latch not recorded under the grid',[['   GoatBrkLatch(signal);\n   Print("GOAT signals: BRK sequence start','   Print("GOAT signals: BRK sequence start']],/^prior day, latch on: orders buy@10:01,buy@12:00/],
 ['a start recorded on a refused order',[['if(!GoatBrkSeqOn() || (started&3)==0) return;','if(!GoatBrkSeqOn()) return;']],/^refused first order: sent buy@10:01,buy@11:00/],
 ['the term read by the add block',[['if(ask < (Seq_Buy.Level_Last-GetSize(GRID_VALID,Seq_Buy.Level_Count,Seq_Buy.Size_Grid)) && ((RSI_Mode==RSI_Disabled) || RSI_Sig==OP_BUY) )',
   'if(ask < (Seq_Buy.Level_Last-GetSize(GRID_VALID,Seq_Buy.Level_Count,Seq_Buy.Size_Grid)) && ((RSI_Mode==RSI_Disabled) || RSI_Sig==OP_BUY) && (BRK_Mode==BRK_Disabled || BRK_Sig==OP_BUY) )']],/^adds and exits \(visual\): start at 10:01 and at least 2 adds/],
 ['ORB_Mode let through 5129',[['if(ORB_Mode!=ORB_Disabled && Engine_Mode!=Engine_Single) {Alert(','if(false && ORB_Mode!=ORB_Disabled && Engine_Mode!=Engine_Single) {Alert(']],/^init, ORB on the grid, the switch off: ok/],
 ['5128 dropped, not just narrowed',[['if(BRK_Mode!=BRK_Disabled && Engine_Mode!=Engine_Single && !BRK_Start_Seq) {Alert(','if(false && BRK_Mode!=BRK_Disabled && Engine_Mode!=Engine_Single && !BRK_Start_Seq) {Alert(']],/^init, a breakout on the grid with the switch off: ok/],
 ['the ATR handles not created for pip sizes',[['   if((Engine_Mode==Engine_Single || BRK_Start_Seq) && !(Grid_Size<0','   if(Engine_Mode==Engine_Single && !(Grid_Size<0']],/^atr: the switch with pip-only sizes creates the ATR handles/],
 ['the delay rule dropped',[['if(BRK_Start_Seq && (Delay_Trade!=0 || Delay_Trade_Live!=0))','if(false && BRK_Start_Seq && (Delay_Trade!=0 || Delay_Trade_Live!=0))']],/^init, the switch with Delay_Trade=1: ok/],
];
const caught=[];
for(const [label,pairs,must] of MUTANTS){
 const found=all(mutate(pairs));
 assert.ok(found.length>0,'mutant "'+label+'" is caught');
 assert.ok(found.some(m=>must.test(m)),'mutant "'+label+'" raises '+must+' ('+found.slice(0,4).join(' | ')+')');
 caught.push(label+': '+found.find(m=>must.test(m)));
}
console.log(JSON.stringify({test:'b57_brk_start_seq',passed:true,scenarios:{priorDay:PRIOR_DAY.length+1,fastSpeed:PRIOR_DAY.length+3},mutants:caught}));
