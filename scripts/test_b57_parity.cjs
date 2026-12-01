// B57 switch-off parity (brk-start-seq, PR A of docs/b55/BREAKOUT_SEQUENCE_SPEC.md 6.3; GOAT-EA#311 ruling 6789761527): with
// BRK_Start_Seq off (its default) this tree must trade exactly as B56 (V1.49-BETA17-56, claude-pc/b56-line 5a07056, EX5
// e467c3b8), with the grid engine and the single-trade engine, the breakout term on and off. scripts/b50_tick_harness.cjs
// converts B56's real source and this tree's and runs both:
// - test_b51_parity.cjs's fixtures (the grid's: ATR and pip sizes, Delay_Trade virtual entries, CumPartial, PeakSmart,
//   SmartRescue, the day-end and Friday closes, News_Close, an adopted basket; the single's: stop, TP in R, opposite exit and
//   time stop, hedged pairs, Reverse_Seq, an adopted single), each with FastSpeed_Flag true and false, and again with every
//   breakout-A input moved off its default (the mode and the switch off);
// - B54's breakout singles (test_b54_breakout.cjs's prior-day day: an up-cross, its latch, the down-cross; Reverse_Seq; an
//   N-bar break), FastSpeed both ways: the switch reads nothing on the single engine;
// - per run: every OrderSend, PositionModify, close and broker fill in order, the positions, the balance, the position count,
//   and the indicator handles OnInit created (so line 5070's widening creates nothing with the switch off);
// - OnInit: B54's refusal of a breakout on the grid engine with the switch off gives the same code and alert on both; a
//   default SET and a breakout single SET are written by WriteSet line for line as B56 writes them.
// Load-bearing: the start chain skipped with the switch off, the ATR handles created whatever the switch, and B54's grid
// refusal dropped must each be caught.
// What it does not prove: the native tester (Banker parity on the final EX5 against B56's e467c3b8, spec 6.4 check 2, owed).
'use strict';
const assert=require('node:assert/strict');
const H=require('./b50_tick_harness.cjs');
const {ALL}=require('./test_b51_parity.cjs');
const B56='5a07056fce93b00656d5a45d7fe36d543660032d';
const K=H.API_CONSTANTS,HR=3600;
let passed=0;const ok=()=>passed++;
// Every breakout-A input off its default, the mode and the switch off (B54 spec 3.1, B55 spec 3.1).
const MOVED={BRK_TF_:'TF_M5',BRK_Bars:7,BRK_Buffer_ATR:1.5,BRK_Once_Per_Level:false,BRK_Start_Seq:false};
const handles=W=>JSON.stringify(W.w.handleNames);
function same(label,before,after){
 assert.deepEqual(after.w.trace,before.w.trace,label+': the switch off trades exactly as B56 (OrderSend, PositionModify, closes, broker fills)');
 assert.deepEqual(after.w.positions,before.w.positions,label+': the same positions at the end');
 assert.equal(after.w.balance,before.w.balance,label+': the same balance');
 assert.equal(after.ctx.Positions,before.ctx.Positions,label+': the same position count');
 assert.equal(handles(after),handles(before),label+': OnInit created the same indicator handles');
}
const files56=H.loadSources(B56),tree=H.loadSources();
const world=(files,fx,fastSpeed,extra={})=>H.build({files},{...fx,inputs:{...fx.inputs,...extra},fastSpeed,tester:fx.tester??true});
const runs={};
for(const [name,fx] of ALL){
 for(const fastSpeed of [true,false]){
  const label=name+(fastSpeed?' (FastSpeed)':' (visual)');
  const before=world(files56,fx,fastSpeed),after=world(tree,fx,fastSpeed),moved=world(tree,fx,fastSpeed,MOVED);
  before.run(fx.path);after.run(fx.path);moved.run(fx.path);
  assert.ok(fx.expect(before.w.trace,before.w,before.ctx),label+': the fixture exercises what it names (B56)');
  same(label,before,after);same(label+', every breakout-A input moved',before,moved);
  runs[label]=before.w.trace.length;ok();
 }
}
assert.equal(Object.keys(runs).length,ALL.length*2);

// B54's breakout singles (test_b54_breakout.cjs's prior-day day, plus an N-bar break): the switch off on the single engine.
const T=(y,m,d,h=0,mi=0,s=0)=>Date.UTC(y,m-1,d,h,mi,s)/1000;
const SEC={[K.PERIOD_M1]:60,[K.PERIOD_H1]:3600,[K.PERIOD_D1]:86400};
const bar=(open,high,low,close)=>({open,high,low,close});
const FLAT=bar(1.1,1.1,1.1,1.1);
const seriesOf=bars=>(tf,shift,barTime)=>((bars[SEC[tf]]||{})[barTime])||FLAT;
const tue=h=>T(2026,10,6,h),at=(h,m=0)=>T(2026,10,6,h,m);
const DAY_BARS={[86400]:{[T(2026,10,5)]:bar(1.095,1.1000,1.0900,1.095)},[HR]:{[tue(8)]:bar(1.099,1.099,1.099,1.0990),
 [tue(9)]:bar(1.099,1.101,1.099,1.1010),[tue(10)]:bar(1.1,1.1,1.099,1.0995),[tue(11)]:bar(1.0995,1.1012,1.0995,1.1012),
 [tue(12)]:bar(1.1012,1.1012,1.0895,1.0895)}};
const CH=bar(1.0995,1.1000,1.0990,1.0995);
const NB={[HR]:{[tue(6)]:CH,[tue(7)]:CH,[tue(8)]:CH,[tue(9)]:bar(1.0995,1.1012,1.0995,1.1010)}};
function path(points){const ticks=[];for(let k=1;k<points.length;k++){const [t0,p0]=points[k-1],[t1,p1]=points[k];for(let t=t0;t<t1;t+=20) ticks.push([t+7,p0+(p1-p0)*(t-t0)/(t1-t0)]);}return ticks;}
const SINGLE={EMA_Mode:'Trade_Disabled',ADX_Mode:'Trade_Disabled',RSI_Mode:'RSI_Disabled',Mode_Bias:'Bias_Disabled',Engine_Mode:'Engine_Single',Single_SL_ATR:1.5,BRK_TF_:'TF_H1'};
const DOWN=[[at(10),1.1000],[at(10,30),1.1000],[at(10,40),1.0970],[at(14),1.0990]],UP=[[at(10),1.1000],[at(10,30),1.1000],[at(10,40),1.1030],[at(14),1.1010]];
const BRK_SINGLES=[
 ['prior day, the latch',{inputs:{...SINGLE,BRK_Mode:'BRK_PriorDay'},bars:DAY_BARS,path:DOWN,sends:2}],
 ['prior day, latch off',{inputs:{...SINGLE,BRK_Mode:'BRK_PriorDay',BRK_Once_Per_Level:false},bars:DAY_BARS,path:DOWN,sends:3}],
 ['prior day, Reverse_Seq',{inputs:{...SINGLE,BRK_Mode:'BRK_PriorDay',Reverse_Seq:true},bars:DAY_BARS,path:UP,sends:2}],
 ['N-bar',{inputs:{...SINGLE,BRK_Mode:'BRK_NBar',BRK_Bars:3},bars:NB,path:DOWN,sends:1}],
];
for(const [name,f] of BRK_SINGLES){
 const fx={inputs:f.inputs,start:at(9,59),series:seriesOf(f.bars),indicator:(n)=>n==='ATR_MA'?0.0010:undefined,path:path(f.path)};
 for(const fastSpeed of [true,false]){
  const label='B54 single, '+name+(fastSpeed?' (FastSpeed)':' (visual)');
  const before=world(files56,fx,fastSpeed),after=world(tree,fx,fastSpeed);
  before.run(fx.path);after.run(fx.path);
  assert.ok(before.w.trace.filter(x=>x.op==='OrderSend').length>=f.sends,label+': the fixture opens singles (B56)');
  same(label,before,after);
  assert.ok(!after.w.logs.some(l=>/BRK sequence start/.test(l)),label+': no sequence-start evidence on the single engine');
  runs[label]=before.w.trace.length;ok();
 }
}

// OnInit: B54's refusal of a breakout on the grid engine with the switch off, on both.
function init(files,inputs){
 const alerts=[];
 try{H.build({files},{tester:true,inputs,indicator:()=>undefined,world:{alerts}});return 'ok';}
 catch(e){if(e.initCode===undefined)throw e;return e.initCode+' '+alerts.at(-1);}
}
const GRID_BRK={EMA_Mode:'Trade_Disabled',ADX_Mode:'Trade_Disabled',RSI_Mode:'RSI_Disabled',Mode_Bias:'Bias_Disabled',BRK_Mode:'BRK_NBar',Delay_Trade:0,Delay_Trade_Live:0};
{const want=K.INIT_PARAMETERS_INCORRECT+' Initialization Failed: BRK_Mode needs the single-trade engine (Engine_Mode=Engine_Single).';
 assert.equal(init(files56,GRID_BRK),want,'B56 refuses a breakout on the grid engine');
 assert.equal(init(tree,GRID_BRK),want,'so does this tree with the switch off');
 assert.equal(init(tree,{...GRID_BRK,BRK_Mode:'BRK_PriorDay'}),want);ok();}

// WriteSet golden: a default SET and a breakout single SET, line for line as B56 writes them.
const quiet={RSI_Mode:'RSI_Disabled',EMA_Mode:'Trade_Disabled',ADX_Mode:'Trade_Disabled',Mode_Bias:'Bias_Disabled'};
function writeSet(files,inputs={}){
 const W=H.build({files},{inputs:quiet});for(const [k,v] of Object.entries(inputs))W.setInput(k,v);const lines=[];
 W.ctx.FileWrite=(h,...a)=>{lines.push(a.map(String).join(''));return 1;};W.ctx.FileClose=()=>{};
 W.ctx.FileSET_handle=7;W.ctx.WriteSet('; GOAT harness');return lines;
}
{const base=writeSet(files56);
 assert.ok(base.length>120,'WriteSet wrote the SET ('+base.length+' lines)');
 assert.deepEqual(writeSet(tree),base,'a default SET is B56\'s');
 const single={Engine_Mode:'Engine_Single',Single_SL_ATR:1.5,BRK_Mode:'BRK_PriorDay',BRK_Buffer_ATR:0.5};
 assert.deepEqual(writeSet(tree,single),writeSet(files56,single),'a breakout single SET is B56\'s');ok();}

// Load-bearing.
const killed=[];
{const main=tree[H.MAIN];
 const swap=(text,from,to)=>{assert.equal(text.split(from).length,2,'the mutant site is unique: '+from);return text.replace(from,to);};
 const byName=Object.fromEntries(ALL);
 const mutants=[
  ['the start chain skipped with the switch off',swap(main,'if(BRK_Start_Seq && GoatBrkSeqSkip(OP_BUY)) {} else','if(true) {} else'),['delay_virtual','cum_partial']],
  ['the ATR handles created whatever the switch',swap(main,'if((Engine_Mode==Engine_Single || BRK_Start_Seq) && !(Grid_Size<0','if((Engine_Mode==Engine_Single || true) && !(Grid_Size<0'),['delay_virtual','cum_partial']],
 ];
 for(const [what,text,names] of mutants){
  const files={...tree,[H.MAIN]:text};
  for(const name of names){
   const fx=byName[name],base=world(files56,fx,true),m=world(files,fx,true);
   base.run(fx.path);m.run(fx.path);
   assert.ok(JSON.stringify(m.w.trace)!==JSON.stringify(base.w.trace)||handles(m)!==handles(base),'mutant caught: '+what+' ('+name+')');
  }
  killed.push(what);
 }
 {const files={...tree,[H.MAIN]:swap(main,'if(BRK_Mode!=BRK_Disabled && Engine_Mode!=Engine_Single && !BRK_Start_Seq) {Alert(','if(false && BRK_Mode!=BRK_Disabled && Engine_Mode!=Engine_Single && !BRK_Start_Seq) {Alert(')};
  assert.equal(init(files,GRID_BRK),'ok','mutant caught: B54\'s grid refusal dropped');killed.push('B54\'s grid refusal dropped');}
 ok();}

console.log(JSON.stringify({passed,test:'b57_parity',baseline:B56,fixtures:runs,mutantsKilled:killed}));
