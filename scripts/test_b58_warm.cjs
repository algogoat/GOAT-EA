// B58 warm (GOAT-EA#396 PR 3; Claude-Mac goatai#2943 7475662419, 7477928356; Codex 7475685622, 7476340361, 7477916053,
// 7480711956). The
// first CopyBuffer of a handle whose series is not built yet waits inside MT5, on the EA thread, until the indicator has data
// (probe pass 4b: 49.8 s in OnTimer on a cold MN1 series). On a live headless chart OnInit now copies every handle the roots
// read (GoatWarmHandles), so the wait lands in OnInit (probe pass 4c: every OnInit copy returned data, the next copy took
// 2-7 us), and keeps it only once it is ready (GoatWarmReady: BarsCalculated > 0, then BarsCalculated >= Bars, Bars >= the
// deepest bar the roots read, and every buffer the roots read copied in full to that bar). A handle not ready after the 30 s
// poll is cold: its slot (the global the roots read) holds INVALID_HANDLE, so a root's CopyBuffer fails at once without
// touching the series, until GoatWarmReady (asked once a second in the timer body, GoatWarmRecover, BarsCalculated first)
// holds and the handle goes back. A live re-init keeps EA globals: the cold list is released before OnInit makes any handle,
// and a slot whose indicator changed loses the cache its roots reuse after a failed copy (GoatWarmBind). This runs the
// production block after a syntax-only MQL-to-JS conversion, against a fake clock and fake handles, and reads the closure:
// 1. site coverage: every root CopyBuffer site of the compile closure (the class table's rows 3, 9, 31, 33 and 34) reads a
//    handle the warm-up copies; each slot's buffers are exactly the buffers the roots read from it, its depth exactly the
//    deepest bar they read (Shift_Sig = 1), its timeframe the one OnInit makes it on, and its slot the global the roots read;
//    GoatBrkATR's time-derived index comes from GoatBrkBarAt, below Bars (section 9 runs the step after it);
// 2. the warm-up copies a handle exactly when OnInit made it (ATR: every combination of the nine inputs; the source key too);
// 3. a handle that is ready at once is copied once and checked once; one that reads late is copied every 100 ms until it
//    reads; one that never reads is copied until the 30 s bound, logged by name, cold until it is ready; IsStopped;
// 4. the warm-up copies go into local arrays; the block names a root cache only to free it; it writes a slot only through
//    GoatWarmSlotSet, and only INVALID_HANDLE or the cold handle itself; it makes no handle;
// 5. the calls: OnInit clears the list first, before any handle and any return, and warms only on a live headless chart
//    (never in the tester, never with the switch off), after every handle is made; the timer body recovers;
// 6. readiness (Codex 7477916053 item 2): asked in order; a handle with one calculated bar is not ready (Codex's fixture);
//    not every bar calculated, a series shorter than the depth, one short buffer: not ready; cold until GoatWarmReady holds;
// 7. release before acquire (item 1): under MT5's identical-indicator dedupe, freeing on release or counting references (as
//    probe pass 6 measured), the new generation's handle stays live; in PR 3's old order the strict model loses it;
// 8. caches bound to the indicator (item 3): the source key covers every creation argument; a changed indicator frees its
//    slot's cache (Codex's changed-source fixture: NEUTRAL, ATR unavailable), an unchanged one keeps it (B49b's reuse); a
//    switch-off init in between drops the record; EMA_Count changes; a PERIOD_CURRENT timeframe keys as the chart's period,
//    so a chart period change frees those slots and keeps the fixed-timeframe ones (Codex 7480711956 item 1);
// 9. GoatBrkATR copies only an index the series holds: the last valid closed bar is copied; with no earlier closed bar it
//    returns 0.0 without a copy (Codex 7480711956 item 2).
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const ROOT=process.env.GOAT_EA_ROOT||path.join(__dirname,'..');
const read=f=>fs.readFileSync(path.join(ROOT,f),'utf8').replace(/^﻿/,'').replace(/\r\n/g,'\n');
const main=read('GOAT V1.49.mq5'),ls=main.split('\n');
const code=l=>l.replace(/\/\/.*$/,'');
let passed=0;const ok=()=>passed++;

// The block and its units.
const A=ls.indexOf('// B58:begin warm'),B=ls.indexOf('// B58:end warm');
assert.ok(A>0&&B>A&&ls.indexOf('// B58:begin warm',A+1)<0,'one warm block in the entrypoint');
const block=ls.slice(A,B+1);
function unitIn(lines,from,to,signature){
 const a=lines.indexOf(signature);assert.ok(a>=from&&a<=to,'in range: '+signature);assert.equal(lines.indexOf(signature,a+1),-1,'one '+signature);
 let depth=0,open=false,body=[];
 for(let j=a+1;j<=to;j++){for(const ch of code(lines[j])){if(ch==='{'){depth++;open=true;}else if(ch==='}')depth--;}body.push(lines[j]);if(open&&depth===0)break;}
 const text=body.join('\n');return text.slice(text.indexOf('{')+1,text.lastIndexOf('}'));
}
const unit=sig=>unitIn(ls,A,B,sig);
const params=sig=>sig.slice(sig.indexOf('(')+1,sig.lastIndexOf(')')).split(',').filter(p=>p.trim()).map(p=>p.match(/(\w+)\s*(?:\[\])?\s*$/)[1]);
const js=t=>t.split('\n').map(code).join('\n').replace(/(^|[\s;({])(?:int|uint|bool|string|double)\s+(?=[A-Za-z_])/gm,'$1let ').replace(/\b(\w+)\[\](?=\s*[,;])/g,'$1=[]')
 .replace(/\(string\)\(/g,'String(').replace(/\(string\)(\w+)/g,'String($1)');
const SIG={add:'void GoatWarmAdd(int &handles[],int &slots[],string &names[],const int handle,const int slot,const string name)',
 copy:'bool GoatWarmCopy(const int handle,const int buffer)',slot:'void GoatWarmSlotSet(const int slot,const int handle)',
 tf:'ENUM_TIMEFRAMES GoatWarmTf(const int slot)',buffer:'int GoatWarmBuffer(const int slot,const int k)',depth:'int GoatWarmDepth(const int slot)',
 ready:'int GoatWarmReady(const int handle,const int slot)',remove:'void GoatWarmColdRemove(const int i)',clear:'void GoatWarmColdClear()',
 tfkey:'string GoatWarmTfKey(const ENUM_TIMEFRAMES tf)',source:'string GoatWarmSource(const int slot)',free:'void GoatWarmCacheFree(const int slot)',bind:'void GoatWarmBind()',
 run:'int GoatWarmHandles()',recover:'void GoatWarmRecover()'};
const define=block.map(code).filter(l=>/^#define\b/.test(l)).map(l=>l.trim().split(/\s+/));
assert.deepEqual(define,[['#define','GOAT_WARM_POLL_MS','30000']],'one define: the 30 s bound');
assert.deepEqual(block.filter(l=>/^[A-Za-z_]+ Goat\w+\(.*\)$/.test(l)),Object.values(SIG),'fifteen functions, in order');
const GLOBALS=['g_GoatWarmColdHandle','g_GoatWarmColdSlot','g_GoatWarmColdName','g_GoatWarmSource'];
assert.deepEqual(block.map(code).filter(l=>/^(int|string)\s+g_/.test(l)).map(l=>l.trim().replace(/\s+/g,' ')),
 ['int g_GoatWarmColdHandle[];','int g_GoatWarmColdSlot[];','string g_GoatWarmColdName[];','string g_GoatWarmSource[];'],'four globals: the cold list and the source record');
const runBody=unit(SIG.run);
ok();

// The fake terminal: handles by number, a clock in ms, every CopyBuffer, Sleep, BarsCalculated, Bars and IndicatorRelease
// recorded. A handle reads (CopyBuffer and BarsCalculated) from behave[h].readyAt on; its first successful-or-not copy costs
// behave[h].cost ms once (pass 4c: the first copy pays, the next take microseconds); behave[h].short[buffer] = values a copy
// of that buffer returns; behave[h].calc = what BarsCalculated says once it reads; calc[h] overrides BarsCalculated.
const H={ATR_MA_handle:10,RSI_handle:11,EMA_handles:[12,13,14],ADX_handle:15,BB_handle:16,MACD_handle:17,RSI2_handle:18};
const SLOTVARS=['ATR_MA_handle','RSI_handle','ADX_handle','BB_handle','MACD_handle','RSI2_handle'];
const OFF={Grid_Size:20,LP_Size_:20,SL_Pips_:0,TP_Pips_:0,TSL_Size_:0,Grid_Min_:0,Grid_Max_:0,Engine_Mode:'Engine_Grid',BRK_Start_Seq:false,
 RSI_Mode:'RSI_Disabled',EMA_Mode:'Trade_Disabled',ADX_Mode:'Trade_Disabled',BB_Mode:'BB_Disabled',MACD_Mode:'Trade_Disabled',RSI2_Mode:'RSI_Disabled'};
const ALL={...OFF,Grid_Size:-1,RSI_Mode:'RSI_Cross',EMA_Mode:'Trade_Trend',ADX_Mode:'Trade_Trend',BB_Mode:'BB_Band',MACD_Mode:'Trade_Trend',RSI2_Mode:'RSI_Cross'};
const INPUTS={_Symbol:'EURUSD',_Period:'PERIOD_M1',ATR_TF:'TF_ATR',RSI_TF:'TF_RSI',ADX_TF:'TF_ADX',BB_TF:'TF_BB',MACD_TF:'TF_MACD',RSI2_TF:'TF_RSI2',EMA_TF:'TF_EMA',
 ATR_Period:100,ATR_Method:'SMA',RSI_Period:4,RSI_Price:'Price_Typical',ADX_Period:14,BB_Period:120,BB_Deviation:1.5,BB_Price:'PRICE_CLOSE',
 MACD_Path:'::Indicators\\MACD - GOAT 2.ex5',MACD_Fast:12,MACD_Slow:26,MACD_Signal:9,MACD_Price:'Price_Typical',MACD_Deviations:2,MACD_Mode_Trend:'MACD_CO',
 RSI2_Period:13,RSI2_Price:'Price_Close',EMA_Period:7,EMA_Exponent:1.5,EMA_Method:'MODE_EMA',EMA_Price:'Price_Typical'};
const CACHES=['ATR_Buf','RSI_Buf','ADX_Main_Buf','ADX_PLS_Buf','ADX_MNS_Buf','BB_Mi_Buf','BB_Hi_Buf','BB_Lo_Buf','MACD_Clr_Buf','RSI2_Buf'];
const T0=5000,BARS=500;
function terminal(inputs,behave={},stopAfterSleeps=null){
 const clock={t:T0},copies=[],sleeps=[],logs=[],bars=[],asked=[],released=[],calc={},series={},paid={};
 const c={...H,EMA_handles:[...H.EMA_handles],EMA_Count:H.EMA_handles.length,...INPUTS,...Object.fromEntries(CACHES.map(n=>[n,[]])),
  EMAs:H.EMA_handles.map(()=>({Buf:[]})),...inputs,Engine_Single:'Engine_Single',RSI_Disabled:'RSI_Disabled',Trade_Disabled:'Trade_Disabled',BB_Disabled:'BB_Disabled',
  MAIN_LINE:0,PLUSDI_LINE:1,MINUSDI_LINE:2,BASE_LINE:0,UPPER_BAND:1,LOWER_BAND:2,INVALID_HANDLE:-1,GOAT_WARM_POLL_MS:Number(define[0][2]),
  PERIOD_CURRENT:'PERIOD_CURRENT',Period:()=>c._Period,
  GetTickCount:()=>clock.t,Sleep:ms=>{sleeps.push(clock.t);clock.t+=ms;},IsStopped:()=>stopAfterSleeps!==null&&sleeps.length>=stopAfterSleeps,
  Print:(...a)=>logs.push(a.map(String).join('')),IntegerToString:x=>String(Math.trunc(x)),ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n;},
  BarsCalculated:h=>{bars.push(h);if(calc[h]!==undefined)return calc[h];const x=behave[h]||{};return h!==-1&&clock.t>=(x.readyAt??0)?(x.calc??BARS):-1;},
  Bars:(s,tf)=>{asked.push([s,tf]);return series[tf]??BARS;},
  IndicatorRelease:h=>{released.push(h);return true;},
  CopyBuffer:(h,b,start,count,arr)=>{
   const x=behave[h]||{};copies.push({h,b,start,count,t:clock.t,arr});if(!paid[h]){paid[h]=true;clock.t+=x.cost||0;}
   if(h!==-1&&clock.t>=(x.readyAt??0)){const got=Math.min(count,x.short?.[b]??count);arr.length=got;arr.fill(1.25);return got;}
   return -1;}};
 vm.createContext(c);
 vm.runInContext(GLOBALS.map(g=>'var '+g+'=[];').join(''),c);
 for(const s of Object.values(SIG)) vm.runInContext('function '+s.match(/(Goat\w+)\(/)[1]+'('+params(s).join(',')+'){'+js(unit(s))+'}',c);
 const cold=()=>Array.from(vm.runInContext('['+GLOBALS.slice(0,3).join(',')+']',c),a=>[...a]);   // main-realm arrays, for deepStrictEqual
 const slots=()=>[...SLOTVARS.map(v=>c[v]),...c.EMA_handles];
 return {c,clock,copies,sleeps,logs,bars,asked,released,calc,series,cold,slots};
}
function ea(inputs,behave={},stopAfterSleeps=null){
 const t=terminal(inputs,behave,stopAfterSleeps);
 const open=t.c.GoatWarmHandles();
 return {...t,open,end:t.clock.t};
}
const HANDLES=[10,11,12,13,14,15,16,17,18];
const SLOTS0=[10,11,15,16,17,18,12,13,14];   // slots() order: the six named slots, then EMA_handles
// Per handle: its slot, the buffers the roots read from it, its depth, its timeframe.
const WANT={10:[0,[0],2,'TF_ATR'],11:[1,[0],3,'TF_RSI'],12:[10,[0],2,'TF_EMA'],13:[11,[0],2,'TF_EMA'],14:[12,[0],2,'TF_EMA'],
 15:[2,[0,1,2],2,'TF_ADX'],16:[3,[0,1,2],3,'TF_BB'],17:[4,[1],2,'TF_MACD'],18:[5,[0],3,'TF_RSI2']};
const firstCopies=r=>r.copies.filter(x=>x.count===1&&x.start===0);
const readyCopies=r=>r.copies.filter(x=>!(x.count===1&&x.start===0));
const summary=(n,m,ms)=>'GOAT warm-up: '+n+' of '+m+' indicator handles read in OnInit, '+ms+' ms';
const unread=name=>'GOAT warm-up: '+name+' is not ready after 30 s; no root copies it until every bar it reads is calculated (until then its signal is NEUTRAL, or the ATR size is unavailable)';
const back=(name,n)=>'GOAT warm-up: '+name+' is ready now ('+n+' bars calculated, every one its series holds); the roots read it again';

// 1. Site coverage. Every CopyBuffer of the compile closure outside the warm block, and every GoatSignalBufferReady call
// (its one CopyBuffer copies the handle it is given), with the function it is in and its arguments.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(fs.existsSync(path.join(ROOT,inc)))todo.push(inc);}}
 return [...seen].sort();
}
const KW=/^(else|return|if|for|while|switch|case|delete|new|do)$/;
const fnAt=(lines,k)=>{for(let j=k;j>=0;j--){const c=code(lines[j]);const m=c.match(/^\s*([A-Za-z_][\w:<>]*)[\s*&]+([\w:~]+)\s*\(/);if(m&&!KW.test(m[1])&&!/;\s*$/.test(c)&&!/=/.test(c.split('(')[0]))return m[2];}return null;};
const fnStart=(lines,k)=>{for(let j=k;j>=0;j--){const c=code(lines[j]);const m=c.match(/^\s*([A-Za-z_][\w:<>]*)[\s*&]+([\w:~]+)\s*\(/);if(m&&!KW.test(m[1])&&!/;\s*$/.test(c)&&!/=/.test(c.split('(')[0]))return j;}return -1;};
const args=(s,at)=>{const out=[];let depth=0,cur='';for(let i=at;i<s.length;i++){const ch=s[i];if(ch==='('){if(depth++>0)cur+=ch;continue;}if(ch===')'){if(--depth===0){out.push(cur.trim());return out;}cur+=ch;continue;}if(ch===','&&depth===1){out.push(cur.trim());cur='';continue;}if(depth>0)cur+=ch;}throw new Error('unclosed call');};
const sites=[];
for(const f of closure()){
 const fl=read(f).replace(/\/\*[\s\S]*?\*\//g,m=>m.replace(/[^\n]/g,' ')).split('\n');
 fl.forEach((l,k)=>{const c=code(l);if(f==='GOAT V1.49.mq5'&&k>=A&&k<=B)return;
  for(const m of c.matchAll(/\b(CopyBuffer|GoatSignalBufferReady)\s*\(/g)){
   if(/^\s*bool GoatSignalBufferReady\(/.test(c))continue;   // the definition
   const a=args(c,m.index+m[0].length-1);sites.push({f,line:k,fn:fnAt(fl,k),call:m[1],h:a[0].replace(/\[i\]$/,''),b:a[1],a});}});
}
const copySites=sites.filter(s=>s.call==='CopyBuffer');
assert.deepEqual(copySites.map(s=>[s.fn,s.h]),[['GoatSignalBufferReady','handle'],['GoatBrkATR','ATR_MA_handle'],['GoatSingleOpen','ATR_MA_handle'],
 ['GetSize','ATR_MA_handle'],['GetSize','ATR_MA_handle']],'five root CopyBuffer sites (rows 3, 9, 31, 33, 34), all in the entrypoint: '+copySites.map(s=>s.fn+':'+(s.line+1)).join(', '));
assert.ok(copySites.every(s=>s.f==='GOAT V1.49.mq5'),'no include file copies a buffer');
const roots=sites.filter(s=>!(s.call==='CopyBuffer'&&s.h==='handle'));
const readBy={};for(const s of roots)(readBy[s.h]??=new Set()).add(s.b);
assert.deepEqual(Object.keys(readBy).sort(),['ADX_handle','ATR_MA_handle','BB_handle','EMA_handles','MACD_handle','RSI2_handle','RSI_handle'],'the handles the roots read: each site reads the global by name, so a slot set to INVALID_HANDLE reaches it');
// The warm list, from the source: GoatWarmAdd(handles,slots,names,<handle>,<slot>,<name>).
const adds=[...js(runBody).matchAll(/GoatWarmAdd\s*\(/g)].map(m=>args(js(runBody),m.index+m[0].length-1)).map(a=>({h:a[3].replace(/\[i\]$/,''),slot:a[4]}));
assert.deepEqual(adds.map(x=>x.h).sort(),Object.keys(readBy).sort(),'the warm-up copies exactly the handles the roots read');
const slotOf=h=>{const x=adds.find(a=>a.h===h);return vm.runInNewContext(x.slot,{i:0});};
{const t=terminal(ALL),BUF={0:0,1:1,MAIN_LINE:0,PLUSDI_LINE:1,MINUSDI_LINE:2,BASE_LINE:0,UPPER_BAND:1,LOWER_BAND:2};
 const bufsOf=s=>{const out=[];for(let k=0;t.c.GoatWarmBuffer(s,k)>=0;k++)out.push(t.c.GoatWarmBuffer(s,k));return out;};
 // Shift_Sig: set to 1 before every signal evaluation, and every signal root is called with it; a shift of 0 reads less deep.
 const shiftSets=[],shiftCalls=[];
 for(const f of closure())read(f).split('\n').forEach(l=>{const c=code(l);if(/\bShift_Sig\s*=(?!=)/.test(c))shiftSets.push(c.trim());
  for(const m of c.matchAll(/\b(UpdateRSI|UpdateCurrentSignals)\s*\(/g))if(!/^\s*void\s/.test(c))shiftCalls.push(args(c,m.index+m[0].length-1)[0]);});
 assert.deepEqual(shiftSets,['Shift_Sig = 1;'],'Shift_Sig is only ever set to 1 (its uint default, 0, reads less deep)');
 assert.ok(shiftCalls.length>=5&&shiftCalls.every(a=>a==='Shift_Sig'),'every signal evaluation reads at Shift_Sig: '+shiftCalls.join(','));
 const need={};
 for(const s of roots){
  const slot=slotOf(s.h);(need[slot]??={bufs:new Set(),depth:0});need[slot].bufs.add(BUF[s.b]);
  if(s.call==='GoatSignalBufferReady'){need[slot].depth=Math.max(need[slot].depth,vm.runInNewContext(s.a[2],{shift:1})+Number(s.a[3]));}
  else if(s.a[2]==='k'){assert.equal(s.fn,'GoatBrkATR','the one copy at a computed index');}
  else need[slot].depth=Math.max(need[slot].depth,Number(s.a[2])+Number(s.a[3]));}
 for(const [slot,n] of Object.entries(need)){
  assert.deepEqual(bufsOf(Number(slot)).sort(),[...n.bufs].sort(),'slot '+slot+': its buffers are exactly the ones the roots read');
  assert.equal(t.c.GoatWarmDepth(Number(slot)),n.depth,'slot '+slot+': its depth is the deepest bar the roots read');}
 assert.deepEqual(Object.keys(need).map(Number).sort((x,y)=>x-y),[0,1,2,3,4,5,10],'every slot');
 // GoatBrkATR: k comes from GoatBrkBarAt(ATR_TF,...), which returns an index below Bars(_Symbol,tf); ready means every bar of
 // ATR_TF is calculated, so k is. (k+1 = Bars when the oldest bar was still forming at t: GoatBrkATR then returns 0.0 with
 // no copy, section 9.)
 const brk=unitIn(ls,0,ls.length-1,'double GoatBrkATR(const datetime t)').split('\n').map(code).map(l=>l.trim()).filter(Boolean);
 assert.equal(brk[0],'int k=GoatBrkBarAt(ATR_TF,t-1);');
 const at=unitIn(ls,0,ls.length-1,'int GoatBrkBarAt(const ENUM_TIMEFRAMES tf,const datetime t)').split('\n').map(code).map(l=>l.trim()).filter(Boolean);
 assert.ok(at.includes('int bars=Bars(_Symbol,tf);')&&at[at.length-1]==='return (k<bars && iTime(_Symbol,tf,k)>0) ? k : -1;','GoatBrkBarAt: below Bars or -1');
 assert.equal(t.c.GoatWarmTf(0),'TF_ATR','ATR is checked against Bars(_Symbol,ATR_TF)');
 // Each slot's timeframe is the one OnInit makes its handle on.
 const tfMade={};
 for(const l of ls.slice(ls.findIndex(x=>/^int OnInit\(\)/.test(x)),A).map(code)){
  const m=l.match(/\b(ATR_MA_handle|RSI_handle|EMA_handles|ADX_handle|BB_handle|MACD_handle|RSI2_handle)(?:\[i\])?\s*=\s*i\w+\s*\(/);
  if(m){const tf=args(l,l.indexOf('(',m.index+m[0].length-1))[1];(tfMade[m[1]]??=new Set()).add(tf);}}
 for(const {h} of adds){assert.deepEqual([...tfMade[h]],[h==='ATR_MA_handle'?'ATR_TF':h.replace(/_handles?$/,'_TF')]);
  assert.equal(t.c.GoatWarmTf(slotOf(h)),INPUTS[[...tfMade[h]][0]],h+': GoatWarmTf is the timeframe OnInit makes it on');}}
// Each slot is the global its handle came from: GoatWarmSlotSet(slot,x) writes that global and nothing else.
for(const {h,slot} of adds) for(const i of (h==='EMA_handles'?[0,1,2]:[0])){
 const t=terminal(ALL),before=t.slots(),s=vm.runInContext(slot.replace(/\bi\b/g,String(i)),t.c);
 t.c.GoatWarmSlotSet(s,999);
 const want=[...before];want[h==='EMA_handles'?6+i:SLOTVARS.indexOf(h)]=999;
 assert.deepEqual(t.slots(),want,h+(h==='EMA_handles'?'['+i+']':'')+': slot '+s+' is its global');}
ok();

// 2. Gating. ATR_MA_handle: OnInit makes it under the grid's ATR condition or, failing that, for the single-trade engine or a
// breakout sequence; the warm-up's condition and the source key's must be true exactly then, over every combination of the
// nine inputs.
{const cond=s=>{const i=s.indexOf('if(');return args(s,i+2)[0];};
 const gi=ls.findIndex(l=>/^\s*ATR_handle\s+= iATR\(Symbol\(\),ATR_TF,1\);/.test(l)),grid=cond(ls[gi-1]);
 assert.equal(grid,'Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0','the grid\'s ATR condition');
 const si=ls.findIndex(l=>/^\s*ATR_MA_handle = iMA\(Symbol\(\),ATR_TF,ATR_Period,0,b50_mt,ATR_handle\);/.test(l));
 const b50=ls.slice(si-12,si).map(code).find(l=>/^\s*if\(\(Engine_Mode==Engine_Single/.test(l));assert.ok(b50,'the B50/B57 creation condition');
 const single=cond(b50),warm=cond(js(runBody).split('\n').find(l=>/^\s*if\(\(Grid_Size<0/.test(l)));
 const names=['Grid_Size','LP_Size_','SL_Pips_','TP_Pips_','TSL_Size_','Grid_Min_','Grid_Max_'];
 let combos=0;
 for(let bits=0;bits<512;bits++){
  const inputs={Engine_Mode:bits&128?'Engine_Single':'Engine_Grid',BRK_Start_Seq:!!(bits&256)};
  names.forEach((n,k)=>inputs[n]=bits&(1<<k)?-1:20);
  const c={Engine_Single:'Engine_Single',...inputs};vm.createContext(c);
  const made=vm.runInContext('('+grid+')',c)||vm.runInContext('('+single+')',c);
  assert.equal(vm.runInContext('('+warm+')',c),made,'ATR warmed exactly when made, inputs '+bits.toString(2));
  assert.equal(terminal({...OFF,...inputs}).c.GoatWarmSource(0)!=='',made,'ATR has a source exactly when made, inputs '+bits.toString(2));combos++;}
 assert.equal(combos,512);
 // Each signal handle: the warm-up's condition is OnInit's creation condition; the source is "" exactly when it is not made.
 const made={},warmed={};
 const seg=ls.slice(ls.indexOf('// B54:end brk-init'),ls.indexOf('// B49b:begin signal-handles')).map(code).join('\n').split(/\n(?=\s*if\()/);
 for(const s of seg){const m=s.match(/(\w+_handles?)(?:\[i\])?\s*=\s*i\w+\s*\(/);if(m&&/^\s*if\(/.test(s))made[m[1]]=cond(s).replace(/\s+/g,'');}
 for(const l of js(runBody).split('\n').filter(l=>/^\s*if\(\w+_Mode/.test(l))){const m=l.match(/GoatWarmAdd\(handles,slots,names,(\w+?)(?:\[i\])?,/);warmed[m[1]]=cond(l).replace(/\s+/g,'');}
 assert.deepEqual(warmed,made,'each signal handle is warmed under its creation condition');
 assert.equal(Object.keys(made).length,6,'six signal handles');
 for(const [h,mode] of [['RSI_handle','RSI_Mode'],['EMA_handles','EMA_Mode'],['ADX_handle','ADX_Mode'],['BB_handle','BB_Mode'],['MACD_handle','MACD_Mode'],['RSI2_handle','RSI2_Mode']]){
  const s=slotOf(h);assert.notEqual(terminal(ALL).c.GoatWarmSource(s),'',h+': a source when made');
  assert.equal(terminal({...ALL,[mode]:OFF[mode]}).c.GoatWarmSource(s),'',h+': "" when not made');}}
// The same in the vm: each input set copies exactly its handles: once from the current bar on its first buffer, then every
// buffer the roots read from it, from the current bar to its depth; one BarsCalculated and one Bars on its timeframe each.
for(const [label,inputs,want] of [
 ['nothing enabled',OFF,[]],
 ...['Grid_Size','LP_Size_','SL_Pips_','TP_Pips_','TSL_Size_','Grid_Min_','Grid_Max_'].map(n=>[n+' in ATR',{...OFF,[n]:-1},[10]]),
 ['single-trade engine',{...OFF,Engine_Mode:'Engine_Single'},[10]],
 ['breakout sequence',{...OFF,BRK_Start_Seq:true},[10]],
 ['RSI',{...OFF,RSI_Mode:'RSI_Cross'},[11]],
 ['EMA',{...OFF,EMA_Mode:'Trade_Trend'},[12,13,14]],
 ['ADX',{...OFF,ADX_Mode:'Trade_Trend'},[15]],
 ['BB',{...OFF,BB_Mode:'BB_Band'},[16]],
 ['MACD',{...OFF,MACD_Mode:'Trade_Trend'},[17]],
 ['RSI2',{...OFF,RSI2_Mode:'RSI_Cross'},[18]],
 ['all',ALL,HANDLES]]){
 const r=ea(inputs);
 assert.deepEqual(firstCopies(r).map(x=>[x.h,x.b]),want.map(h=>[h,WANT[h][1][0]]),label+': the first copies');
 assert.deepEqual(readyCopies(r).map(x=>[x.h,x.b,x.start,x.count]),want.flatMap(h=>WANT[h][1].map(b=>[h,b,0,WANT[h][2]])),label+': the readiness copies');
 assert.deepEqual([r.bars,r.asked],[want,want.map(h=>['EURUSD',WANT[h][3]])],label+': BarsCalculated, then Bars on its timeframe, once each');
 assert.deepEqual([r.open,r.sleeps.length,r.logs,r.cold(),r.slots()],[0,0,[summary(want.length,want.length,0)],[[],[],[]],SLOTS0],label+': all read, no poll, one summary line, nothing cold');}
ok();

// 3. Reads at once, late, never; recovery; IsStopped.
{// At once: pass 4c's OnInit copy times (ATR 3.85 s, RSI 0.16 s, MA 0.66 s, ADX 0.12 s, Bands 0.63 s, MACD 9 us).
 const cost={10:3850,11:160,12:660,13:660,14:660,15:120,16:630,17:0,18:160},behave={};for(const h of HANDLES)behave[h]={cost:cost[h]};
 const r=ea(ALL,behave),ms=HANDLES.reduce((s,h)=>s+cost[h],0);
 assert.deepEqual(firstCopies(r).map(x=>x.h),HANDLES,'each handle copied once from the current bar, in order');
 assert.deepEqual([r.open,r.sleeps.length,r.logs],[0,0,[summary(9,9,ms)]],'no poll; the summary counts the OnInit time');
 r.bars.length=0;r.asked.length=0;const n=r.copies.length;
 r.c.GoatWarmRecover();
 assert.deepEqual([r.bars,r.asked,r.copies.length-n,r.slots(),r.logs.length],[[],[],0,SLOTS0,1],'an empty list: OnTimer asks nothing and changes nothing');
 ok();}
{// Late: RSI has data 1.234 s after its first copy.
 const r=ea(ALL,{11:{cost:160,readyAt:T0+160+1234}});
 const rsi=firstCopies(r).filter(x=>x.h===11),others=firstCopies(r).filter(x=>x.h!==11);
 assert.deepEqual(others.map(x=>x.h),HANDLES.filter(h=>h!==11),'the handles that read at once are copied once');
 assert.equal(rsi.length,1+Math.ceil(1234/100),'RSI copied again after each 100 ms sleep until it reads');
 assert.ok(rsi.slice(1).every((x,k)=>x.t===r.sleeps[k]+100),'each poll copy follows its sleep');
 assert.equal(r.bars.filter(h=>h===11).length,1,'RSI\'s readiness asked once, after its first copy that read');
 assert.deepEqual([r.open,r.logs,r.cold(),r.slots()],[0,[summary(9,9,r.end-T0)],[[],[],[]],SLOTS0],'read late: no unread line, 9 of 9, nothing cold');
 ok();}
{// Never: MACD has no data; the poll ends at the 30 s bound and no copy starts after it; MACD is cold until it is ready.
 const r=ea(ALL,{17:{readyAt:Infinity}});
 const macd=r.copies.filter(x=>x.h===17);
 assert.equal(r.sleeps.length,300,'300 sleeps of 100 ms');
 assert.equal(macd.length,1+300,'MACD copied (one value) after each sleep');
 assert.ok(macd.every(x=>x.t-T0<=30000&&x.count===1),'no copy starts after the bound');
 assert.equal(r.bars.filter(h=>h===17).length,0,'a handle whose first copy fails is not asked anything else');
 assert.deepEqual([r.open,r.logs],[1,[unread('MACD'),summary(8,9,30000)]],'MACD named once, then 8 of 9');
 assert.deepEqual([r.cold(),r.c.MACD_handle,r.slots().filter(h=>h!==-1)],[[[17],[4],['MACD']],-1,SLOTS0.filter(h=>h!==17)],'MACD\'s slot holds INVALID_HANDLE; the others are as made');
 // The root: B49b's one copy now asks for INVALID_HANDLE, which fails at once without touching MACD's series.
 const gsbr='bool GoatSignalBufferReady(const int handle,const int buffer,const int shift,const int count,const int need,double &buf[]) // B49b (F7, Codex GOAT-EA#270 P2): copies into the buffer it judges';
 vm.runInContext('function GoatSignalBufferReady('+params(gsbr.replace(/\s*\/\/.*$/,'')).join(',')+'){'+js(unitIn(ls,0,ls.length-1,gsbr))+'}',r.c);
 const n=r.copies.length;
 assert.equal(vm.runInContext('GoatSignalBufferReady(MACD_handle,1,1,1,1,MACD_Clr_Buf)',r.c),false,'the root: not ready (NEUTRAL)');
 assert.deepEqual(r.copies.slice(n).map(x=>x.h),[-1],'the root copied INVALID_HANDLE, never handle 17');
 // OnTimer: not calculated (-1, then 0): cold, BarsCalculated asked once each time, nothing else.
 const c0=r.copies.length;r.bars.length=0;r.asked.length=0;
 r.c.GoatWarmRecover();r.calc[17]=0;r.c.GoatWarmRecover();
 assert.deepEqual([r.bars,r.asked,r.c.MACD_handle,r.cold()[0],r.copies.length-c0],[[17,17],[],-1,[17],0],'not calculated: cold, BarsCalculated only');
 // Ready: back into its slot, logged once; afterwards OnTimer asks nothing.
 r.calc[17]=BARS;r.c.GoatWarmRecover();   // calculated, but its buffer does not copy yet: still cold
 assert.deepEqual([r.c.MACD_handle,r.cold()[0],r.copies.slice(c0).map(x=>[x.h,x.b,x.start,x.count])],[-1,[17],[[17,1,0,2]]],'every bar calculated, the copy fails: cold');
 r.c.CopyBuffer=(h,b,start,count,arr)=>{r.copies.push({h,b,start,count,arr});arr.length=count;arr.fill(1.5);return count;};
 r.c.GoatWarmRecover();r.c.GoatWarmRecover();
 assert.deepEqual([r.c.MACD_handle,r.cold(),r.bars,r.logs.slice(2)],[17,[[],[],[]],[17,17,17,17],[back('MACD',BARS)]],'back in its slot, logged once');
 assert.deepEqual(r.slots(),SLOTS0,'every slot as made');
 ok();}
{// Two never, one late: both named, in order; the late one stops being copied once read; they recover one by one.
 const r=ea(ALL,{12:{readyAt:Infinity},16:{readyAt:T0+450},18:{readyAt:Infinity}});
 assert.equal(firstCopies(r).filter(x=>x.h===16).length,1+5,'BB copied until it reads at 0.45 s');
 assert.deepEqual([r.open,r.logs],[2,[unread('EMA 1'),unread('RSI2'),summary(7,9,30000)]],'EMA 1 and RSI2 named, 7 of 9');
 assert.deepEqual([r.cold(),r.c.EMA_handles,r.c.RSI2_handle],[[[12,18],[10,5],['EMA 1','RSI2']],[-1,13,14],-1],'two cold slots');
 r.clock.t=Infinity;r.c.GoatWarmRecover();   // both read now; the last entry is asked first and the list closes up
 assert.deepEqual([r.cold(),r.slots(),r.logs.slice(3)],[[[],[],[]],SLOTS0,[back('RSI2',BARS),back('EMA 1',BARS)]],'both back');
 ok();}
{// Three cold, the middle one ready: the list keeps the other two in order, each with its own slot and name.
 const r=ea(ALL,{12:{readyAt:Infinity},17:{readyAt:Infinity},18:{readyAt:Infinity}});
 assert.deepEqual(r.cold(),[[12,17,18],[10,4,5],['EMA 1','MACD','RSI2']]);
 r.c.CopyBuffer=(h,b,start,count,arr)=>{if(h!==17)return -1;arr.length=count;return count;};r.calc[17]=BARS;r.c.GoatWarmRecover();
 assert.deepEqual([r.cold(),r.c.MACD_handle,r.c.EMA_handles[0],r.c.RSI2_handle],[[[12,18],[10,5],['EMA 1','RSI2']],17,-1,-1],'MACD back; EMA 1 and RSI2 cold, in order');
 ok();}
{// IsStopped: the EA is being removed; the poll ends at once.
 const r=ea(ALL,{17:{readyAt:Infinity}},5);
 assert.deepEqual([r.sleeps.length,r.open,r.logs],[5,1,[unread('MACD'),summary(8,9,500)]],'stopped after 5 polls');
 ok();}

// 4. The warm-up copies into its own arrays; the block names a root cache only to free it, writes a slot only through
// GoatWarmSlotSet (with INVALID_HANDLE or the cold handle), and makes no handle.
{const copyBody=unit(SIG.copy).split('\n').map(code).map(l=>l.trim()).filter(Boolean);
 assert.deepEqual(copyBody,['double v[];','return CopyBuffer(handle,buffer,0,1,v)>0;'],'GoatWarmCopy: one value into a local array');
 const readyBody=unit(SIG.ready).split('\n').map(code).map(l=>l.trim()).filter(Boolean);
 assert.ok(readyBody.includes('double v[];')&&readyBody.includes('if(CopyBuffer(handle,GoatWarmBuffer(slot,k),0,depth,v)!=depth) return 0;'),'GoatWarmReady: into a local array');
 const freeBody=unit(SIG.free);
 const outsideFree=block.filter(l=>!freeBody.split('\n').includes(l)).map(code).join('\n');
 assert.ok(!/\b\w+_Buf\b|\bEMAs\b/.test(outsideFree),'outside GoatWarmCacheFree the block names no root cache');
 const rest=freeBody.split('\n').map(code).join('\n').replace(/ArrayResize\((\w+|EMAs\[slot-10\]\.Buf),0\);/g,'')
  .replace(/if\(slot==\d+\)|if\(slot>=10 && slot-10<ArraySize\(EMAs\)\)/g,'').replace(/[\s{}]/g,'');
 assert.equal(rest,'','GoatWarmCacheFree only empties caches, one slot at a time');
 const SLOTSET=['ATR_MA_handle','RSI_handle','ADX_handle','BB_handle','MACD_handle','RSI2_handle','EMA_handles'];
 const assigned=t=>[...js(t).matchAll(/(?:^|[;{(\s])(?:let\s+)?(\w+)(?:\[[^\]]*\])?\s*=(?!=)/g)].map(m=>m[1]);
 const slotBody=unit(SIG.slot);
 assert.deepEqual([...new Set(assigned(slotBody))].sort(),[...SLOTSET].sort(),'GoatWarmSlotSet writes the seven slot globals');
 const others=Object.values(SIG).filter(s=>s!==SIG.slot).flatMap(s=>assigned(unit(s)));
 const LOCAL=new Set(['k','handles','slots','names','n','open','t0','p0','read','i','j','v','calc','bars','depth','s','src',...GLOBALS]);
 assert.ok(others.length>0&&others.every(t=>LOCAL.has(t)),'elsewhere every assignment is to a local, a parameter, the cold list or the source record: '+others.filter(t=>!LOCAL.has(t)).join(','));
 const calls=block.filter(l=>!/^void GoatWarmSlotSet\(/.test(l)).map(code).join('\n');
 const setCalls=[...calls.matchAll(/GoatWarmSlotSet\s*\(/g)].map(m=>args(calls,m.index+m[0].length-1));
 assert.deepEqual(setCalls.map(a=>a[1]),['INVALID_HANDLE','g_GoatWarmColdHandle[i]'],'a slot gets INVALID_HANDLE (cold) or its own handle back (ready)');
 const body=block.map(code).join('\n');
 assert.ok(!/\bi(ATR|MA|RSI|ADX|Bands|MACD|Custom)\s*\(/.test(body),'the block makes no handle');
 assert.deepEqual([...body.matchAll(/\bIndicatorRelease\s*\(/g)].length,1,'one release: the previous init\'s cold handles');
 const r=ea(ALL,{});assert.ok(r.copies.every(x=>x.arr.length===x.count)&&new Set(r.copies.map(x=>x.arr)).size===r.copies.length,'each warm-up copy fills its own array');
 ok();}

// 5. The calls. OnInit: the clear first, before any handle is made and before any return; the warm-up once, after every
// handle is made, right after the B49b signal-handle checks, only on a live headless chart (elsewhere the source record is
// dropped). The timer body (OnTimer, once a second): the recovery.
let clearLine,hookLine;
{const calls={};for(const f of closure()){const fl=read(f).split('\n');fl.forEach((l,k)=>{const c=code(l);
  for(const m of c.matchAll(/\b(GoatWarm\w+)\s*\(/g))if(!/^(void|int|bool|string|ENUM_TIMEFRAMES) GoatWarm/.test(l))(calls[m[1]]??=[]).push([f,k,fnAt(fl,k)]);});}
 const outside=Object.fromEntries(Object.entries(calls).map(([n,cs])=>[n,cs.filter(([f,k])=>!(f==='GOAT V1.49.mq5'&&k>=A&&k<=B))]).filter(([,cs])=>cs.length));
 assert.deepEqual(Object.keys(outside).sort(),['GoatWarmColdClear','GoatWarmHandles','GoatWarmRecover'],'three entry points are called from outside the block');
 const [[f1,k,fn1]]=outside.GoatWarmHandles,[[f2,k2,fn2]]=outside.GoatWarmColdClear,[[f3,k3,fn3]]=outside.GoatWarmRecover;
 assert.deepEqual([outside.GoatWarmHandles.length,outside.GoatWarmColdClear.length,outside.GoatWarmRecover.length],[1,1,1],'each called once');
 assert.deepEqual([f1,f2,f3,fn1,fn2,fn3],['GOAT V1.49.mq5','GOAT V1.49.mq5','GOAT V1.49.mq5','OnInit','OnInit','GoatTimerBody'],'clear and warm-up in OnInit; recovery in the timer body');
 clearLine=k2;hookLine=k;
 assert.equal(code(ls[k2]).trim(),'GoatWarmColdClear();','the clear, alone');
 assert.equal(code(ls[k]).trim(),'if(GoatChartHeadless() && !MQLInfoInteger(MQL_TESTER)) GoatWarmHandles(); else ArrayResize(g_GoatWarmSource,0);','the warm-up line and its gate');
 assert.ok([k,k2,k3].every(j=>/ \/\/ B58 warm: /.test(ls[j])),'all three marked');
 assert.equal(ls[k-1],'// B49b:end signal-handles','the warm-up right after the B49b signal-handle checks');
 const init=ls.findIndex(l=>/^int OnInit\(\)/.test(l));
 assert.ok(code(ls[k2-1]).trim().startsWith('g_GoatFeedInitDone=false;')&&k2-init===5,'the clear: OnInit\'s fifth line, after the B49b re-init resets');
 const inInit=ls.map((l,j)=>[j,code(l)]).filter(([j])=>j>init&&j<A&&fnAt(ls,j)==='OnInit');
 const makes=inInit.filter(([,c])=>/\b(ATR_MA_handle|ATR_handle|RSI_handle|EMA_handles\[i\]|ADX_handle|BB_handle|MACD_handle|RSI2_handle)\s*=\s*i\w+\s*\(/.test(c)).map(([j])=>j);
 assert.equal(makes.length,10,'OnInit makes the handles on ten lines (ATR twice for each path, six signals)');
 assert.ok(makes.every(j=>k2<j&&j<k),'every handle is made after the clear and before the warm-up');
 const firstReturn=inInit.find(([,c])=>/\breturn\b/.test(c))[0];
 assert.ok(k2<firstReturn,'the clear comes before OnInit\'s first return (an early-returning init leaves no old cold handle for the timer)');
 // After the B49b timing line, before the Studio monitor's branch: test_restart_adopt pins the heartbeat right before the
 // restart-record flush and test_b49b_f1 the flush right before the state flush, so the line goes after the trading duties.
 assert.deepEqual([ls[k3-1].trim(),ls[k3+1].trim()],['GoatTimingFlush(); // B49b (LAG-T): one timing line a minute','if(g_GoatStudioReadOnlyMonitor)'],
  'the timer body: after the activation-only return and the trading duties, before the Studio monitor\'s branch');
 const timerStart=ls.indexOf('void GoatTimerBody(void)'),returns=[];
 for(let j=timerStart;j<k3;j++)if(/\breturn\b/.test(code(ls[j])))returns.push(code(ls[j]).trim());
 assert.ok(timerStart>0&&timerStart<k3,'the recovery line is in GoatTimerBody');
 assert.deepEqual(returns,['return;'],'one return before it, the activation-only one: every other timer pass reaches the recovery');
 assert.ok(code(ls[ls.slice(0,k3).lastIndexOf('    return;')-1]).trim()==='GOATDeviceActivationTimer();','and that return is the activation-only one');
 assert.equal(code(unitIn(ls,0,ls.length-1,'void OnTimer(void)')).replace(/\s+/g,'').includes('GoatTimerBody();'),true,'OnTimer runs the timer body (once a second, EventSetTimer(1))');
 assert.equal(code(ls[k3]).trim(),'GoatWarmRecover();','unconditional: an empty list returns at once (section 3)');
 for(const [headless,tester,want] of [[false,0,false],[false,1,false],[true,1,false],[true,0,true]]){
  const seen=[],src=['x'];const c={GoatChartHeadless:()=>headless,MQLInfoInteger:x=>x==='MQL_TESTER'?tester:0,MQL_TESTER:'MQL_TESTER',g_GoatWarmSource:src,
   ArrayResize:(a,n)=>{a.length=n;seen.push('forget');return n;},GoatWarmHandles:()=>{seen.push('warm');return 0;}};
  vm.createContext(c);vm.runInContext(code(ls[k]),c);
  assert.deepEqual([seen,src.length],want?[['warm'],1]:[['forget'],0],'headless '+headless+', tester '+tester+': '+(want?'warms':'drops the source record only: no slot, no cache, B57\'s OnInit'));}
 ok();}

// 6. Readiness (Codex 7477916053 item 2). GoatWarmReady asks BarsCalculated first and nothing else while it is not above 0;
// then Bars on the slot's timeframe; then each buffer from the current bar to the depth. Every condition is needed.
{const t=terminal(ALL),c=t.c;
 const ask=(h,slot)=>{t.bars.length=0;t.asked.length=0;const n=t.copies.length;const v=c.GoatWarmReady(h,slot);return [v,[...t.bars],t.asked.map(a=>a[1]),t.copies.slice(n).map(x=>[x.b,x.start,x.count])];};
 t.calc[11]=-1;assert.deepEqual(ask(11,1),[0,[11],[],[]],'no data (-1): BarsCalculated only');
 t.calc[11]=0;assert.deepEqual(ask(11,1),[0,[11],[],[]],'no data (0): BarsCalculated only');
 t.calc[11]=1;assert.deepEqual(ask(11,1),[0,[11],['TF_RSI'],[]],'one calculated bar of 500 (Codex\'s fixture): not ready, no copy');
 t.calc[11]=BARS-1;assert.deepEqual(ask(11,1),[0,[11],['TF_RSI'],[]],'not every bar calculated (a new bar not yet calculated): not ready, no copy');
 t.calc[11]=BARS;assert.deepEqual(ask(11,1),[BARS,[11],['TF_RSI'],[[0,0,3]]],'every bar calculated: RSI copied 0..2 (shift 1 count 2) and ready');
 t.series.TF_RSI=2;t.calc[11]=2;assert.deepEqual(ask(11,1),[0,[11],['TF_RSI'],[]],'a series of 2 bars, RSI reads 3: not ready');
 t.calc[16]=BARS;assert.deepEqual(ask(16,3),[BARS,[16],['TF_BB'],[[0,0,3],[1,0,3],[2,0,3]]],'BB: base, upper and lower, 0..2');
 const s=terminal(ALL,{16:{short:{1:2}}});s.calc[16]=BARS;
 assert.equal(s.c.GoatWarmReady(16,3),0,'BB\'s upper band copies 2 of 3: not ready');
 t.calc[15]=BARS;assert.deepEqual(ask(15,2),[BARS,[15],['TF_ADX'],[[0,0,2],[1,0,2],[2,0,2]]],'ADX: main, +DI and -DI, 0..1');
 t.calc[10]=BARS;assert.deepEqual(ask(10,0),[BARS,[10],['TF_ATR'],[[0,0,2]]],'ATR: 0..1 on ATR_TF, every bar calculated');
 t.calc[17]=BARS;assert.deepEqual(ask(17,4),[BARS,[17],['TF_MACD'],[[1,0,2]]],'MACD: buffer 1, 0..1');
 t.calc[13]=BARS;assert.deepEqual(ask(13,11),[BARS,[13],['TF_EMA'],[[0,0,2]]],'EMA 2: buffer 0, 0..1');}
{// The warm-up needs it too: a handle whose first copy reads but whose series is only partly calculated is polled, then cold.
 const r=terminal(ALL,{11:{calc:1}});const open=r.c.GoatWarmHandles();
 assert.deepEqual([open,r.cold(),r.c.RSI_handle,r.logs[0]],[1,[[11],[1],['RSI']],-1,unread('RSI')],'one calculated bar for 30 s: RSI cold');
 // and the recovery keeps it cold until every bar is calculated; the roots never copy it meanwhile.
 r.c.GoatWarmRecover();assert.equal(r.c.RSI_handle,-1,'still one bar: cold');
 r.calc[11]=BARS;r.c.GoatWarmRecover();assert.deepEqual([r.c.RSI_handle,r.cold()],[11,[[],[],[]]],'every bar: back');}
{// A series shorter than the depth in the warm-up: RSI2 (depth 3) on a 2-bar series stays cold.
 const r=terminal(ALL,{18:{calc:2}});r.series.TF_RSI2=2;r.c.GoatWarmHandles();
 assert.deepEqual(r.cold(),[[18],[5],['RSI2']],'RSI2 cold on a 2-bar series');}
ok();

// 7. Release before acquire (Codex 7477916053 item 1). MT5 hands back the handle it already has for an identical indicator.
// Two models of the terminal: one that frees a handle on its first release (the strictest), and one that counts references,
// as probe pass 6 measured on 6380 (after one release of a deduped handle, the other request's kept calculating and copying).
// The production order, from the source (the clear's line before every creation line), keeps the new generation's handle
// live in both. The order PR 3 had (create, then clear) loses it in the strict model, the regression the old order would
// fail, and keeps it in the counted one.
{const dedupe=counted=>{const live=new Map(),refs=new Map();let next=30;return {live,
  create:sig=>{if(!live.has(sig)){live.set(sig,next++);refs.set(sig,0);}refs.set(sig,refs.get(sig)+1);return live.get(sig);},
  release:h=>{for(const [s,x] of live)if(x===h){const n=counted?refs.get(s)-1:0;if(n>0)refs.set(s,n);else{live.delete(s);refs.delete(s);}}return true;},
  alive:h=>[...live.values()].includes(h)};};
 const MACD='iCustom MACD_TF 12 26 9';
 const generation=(t,d,clearFirst)=>{if(clearFirst)t.c.GoatWarmColdClear();t.c.MACD_handle=d.create(MACD);if(!clearFirst)t.c.GoatWarmColdClear();return t.c.MACD_handle;};
 const order=clearLine<Math.min(...ls.map((l,j)=>[j,code(l)]).filter(([j,c])=>j>clearLine&&j<hookLine&&/\bMACD_handle\s*=\s*iCustom\s*\(/.test(c)).map(([j])=>j));
 assert.equal(order,true,'the source clears before it makes MACD');
 for(const [counted,clearFirst,want] of [[false,true,true],[false,false,false],[true,true,true],[true,false,true]]){
  const d=dedupe(counted),t=terminal({...OFF,MACD_Mode:'Trade_Trend'},{30:{readyAt:Infinity}});t.c.IndicatorRelease=h=>{t.released.push(h);return d.release(h);};
  const h1=generation(t,d,clearFirst);t.c.GoatWarmHandles();
  assert.deepEqual([h1,t.cold()[0],t.c.MACD_handle],[30,[30],-1],'generation 1: MACD 30 cold');
  const h2=generation(t,d,clearFirst);
  assert.equal(d.alive(h2),want,(counted?'counted references: ':'freed on release: ')+(clearFirst?'clear first (the source\'s order): ':'create first (PR 3\'s order): ')+'generation 2\'s MACD '+h2+(want?' is live':' was released'));
  if(clearFirst){assert.deepEqual([t.released,h2],[[30],31],'the old cold handle released before the new one is made');
   t.c.CopyBuffer=(h,b,s,n,a)=>{a.length=n;return d.alive(h)?n:-1;};t.calc[31]=BARS;t.c.GoatWarmHandles();
   assert.deepEqual([t.c.MACD_handle,t.cold()],[31,[[],[],[]]],'generation 2 warms its own handle');}}
 ok();}

// 8. Caches bound to the indicator (Codex 7477916053 item 3).
// (a) The source key covers every argument OnInit makes the handle with: changing any one changes the key.
{const init=ls.findIndex(l=>/^int OnInit\(\)/.test(l)),made={};
 for(const l of ls.slice(init,A).map(code)){
  const m=l.match(/\b(ATR_MA_handle|ATR_handle|RSI_handle|EMA_handles|ADX_handle|BB_handle|MACD_handle|RSI2_handle)(?:\[i\])?\s*=\s*i\w+\s*\(/);
  if(!m)continue;const h=m[1]==='ATR_handle'?'ATR_MA_handle':m[1];
  for(const a of args(l,l.indexOf('(',m.index+m[0].length-1)))for(const w of a.match(/[A-Za-z_]\w*/g)||[])
   if(!['Symbol','int','double','MathPow','ATR_handle'].includes(w))(made[h]??=new Set()).add(w==='mt'||w==='b50_mt'?'ATR_Method':w);}
 const mtSwitch=ls.slice(init,A).map(code).filter(l=>/switch\(ATR_Method\)/.test(l)).length;
 assert.equal(mtSwitch,2,'mt and b50_mt both come from ATR_Method');
 assert.deepEqual(Object.keys(made).sort(),[...adds.map(a=>a.h)].sort(),'every warmed handle\'s creation arguments');
 for(const {h} of adds){
  const slot=slotOf(h),base=terminal(ALL).c.GoatWarmSource(slot);
  for(const w of made[h]){
   if(w==='i'){assert.notEqual(terminal(ALL).c.GoatWarmSource(11),base,'EMA: the index (its period) is in the key');continue;}
   const v=INPUTS[w];assert.ok(v!==undefined,'a fake value for '+w);
   const other=typeof v==='number'?v+1:v+'x';
   assert.notEqual(terminal({...ALL,[w]:other}).c.GoatWarmSource(slot),base,h+': '+w+' is in the source key');}
  assert.notEqual(terminal({...ALL,_Symbol:'GBPUSD'}).c.GoatWarmSource(slot),base,h+': the symbol is in the source key');}
 ok();}
// (b) Codex's changed-source fixture: the previous init filled RSI_Buf and ATR_Buf; the inputs change and both new handles
// are cold. Before item 3 the root read the old two values as ready; now the caches are empty: NEUTRAL, ATR unavailable.
const gsbr='bool GoatSignalBufferReady(const int handle,const int buffer,const int shift,const int count,const int need,double &buf[]) // B49b (F7, Codex GOAT-EA#270 P2): copies into the buffer it judges';
const withRoot=t=>{vm.runInContext('function GoatSignalBufferReady('+params(gsbr.replace(/\s*\/\/.*$/,'')).join(',')+'){'+js(unitIn(ls,0,ls.length-1,gsbr))+'}',t.c);return t;};
const fill=c=>{for(const n of CACHES)c[n]=Object.assign([71.5,68.25],{gen:1});for(const e of c.EMAs)e.Buf=[1.1,1.2];};
const reinit=(t,inputs,behave={})=>{Object.assign(t.c,inputs);for(const [h,x] of Object.entries(behave))t.c.CopyBuffer=((cb,hh,xx)=>(h2,b,s,n,a)=>h2===hh&&xx.readyAt===Infinity?(t.copies.push({h:h2,b,start:s,count:n,arr:a}),-1):cb(h2,b,s,n,a))(t.c.CopyBuffer,Number(h),x);
 t.c.GoatWarmColdClear();return t.c.GoatWarmHandles();};
{const t=withRoot(terminal(ALL));t.c.GoatWarmHandles();fill(t.c);
 const open=reinit(t,{RSI_Period:9,ATR_Period:50},{10:{readyAt:Infinity},11:{readyAt:Infinity}});
 assert.deepEqual([open,t.cold()[2]],[2,['ATR','RSI']],'both new handles cold');
 assert.deepEqual([t.c.RSI_Buf.length,t.c.ATR_Buf.length],[0,0],'both caches freed');
 assert.equal(vm.runInContext('GoatSignalBufferReady(RSI_handle,0,1,2,2,RSI_Buf)',t.c),false,'the RSI root: not ready (NEUTRAL), where the old values read as ready');
 const g=ls.find(l=>/^\s*if\(ArraySize\(ATR_Buf\)==0\) \{if\(GoatSizeNeedsAtr\(type\)\) return GoatAtrUnavailable\(type\);\}/.test(l));
 assert.ok(g,'GetSize: an empty ATR_Buf is GoatAtrUnavailable');
 assert.equal(t.c.CopyBuffer(t.c.ATR_MA_handle,0,1,1,t.c.ATR_Buf),-1,'GetSize\'s refresh copy fails on the cold slot');
 assert.equal(t.c.ATR_Buf.length,0,'and leaves ATR_Buf empty: the size is unavailable, not the old ATR');
 assert.deepEqual([t.c.ADX_Main_Buf,t.c.BB_Hi_Buf,t.c.EMAs[0].Buf].map(a=>a.length),[2,2,2],'the unchanged slots keep their caches');
 ok();}
// (c) Same source, cold: B49b's intentional reuse is kept (the values come from the same indicator).
{const t=withRoot(terminal(ALL));t.c.GoatWarmHandles();fill(t.c);
 reinit(t,{},{11:{readyAt:Infinity}});
 assert.deepEqual([t.c.RSI_handle,t.c.RSI_Buf.length],[-1,2],'RSI cold, its cache kept');
 assert.equal(vm.runInContext('GoatSignalBufferReady(RSI_handle,0,1,2,2,RSI_Buf)',t.c),true,'the root reuses the same indicator\'s values (B49b)');
 ok();}
// (d) Each slot alone: changing one slot's indicator frees exactly that slot's caches.
{const want={ATR_Period:['ATR_Buf'],RSI_Period:['RSI_Buf'],ADX_Period:['ADX_Main_Buf','ADX_PLS_Buf','ADX_MNS_Buf'],BB_Period:['BB_Mi_Buf','BB_Hi_Buf','BB_Lo_Buf'],
  MACD_Fast:['MACD_Clr_Buf'],RSI2_Period:['RSI2_Buf'],EMA_Period:['EMAs[0]','EMAs[1]','EMAs[2]'],RSI_Mode:['RSI_Buf']};
 for(const [input,freed] of Object.entries(want)){
  const t=terminal(ALL);t.c.GoatWarmHandles();fill(t.c);
  reinit(t,{[input]:input==='RSI_Mode'?'RSI_Disabled':INPUTS[input]+1});
  const empty=[...CACHES.filter(n=>t.c[n].length===0),...t.c.EMAs.map((e,i)=>e.Buf.length===0?'EMAs['+i+']':null).filter(Boolean)];
  assert.deepEqual(empty,freed,input+' changed: exactly '+freed.join(', ')+' freed');}
 // and the caches the roots reuse are exactly the ones GoatWarmCacheFree empties, slot by slot.
 const cacheOf={};for(const s of roots.filter(s=>s.call==='GoatSignalBufferReady'||s.fn==='GetSize'))(cacheOf[slotOf(s.h)]??=new Set()).add(s.call==='GoatSignalBufferReady'?s.a[5]:s.a[4]);
 for(const [slot,set] of Object.entries(cacheOf)){
  const t=terminal(ALL);fill(t.c);t.c.GoatWarmCacheFree(Number(slot));
  const empty=[...CACHES.filter(n=>t.c[n].length===0),...t.c.EMAs.map((e,i)=>e.Buf.length===0?'EMAs[i].Buf':null).filter(Boolean)];
  assert.deepEqual([...new Set(empty)].sort(),[...set].sort(),'slot '+slot+': GoatWarmCacheFree empties exactly the caches its roots copy into');}
 for(const [fn,arr] of [['GoatSingleOpen','b50_atr_buf'],['GoatBrkATR','b']]){
  const s=roots.find(x=>x.fn===fn);const st=fnStart(ls,s.line);
  assert.ok(ls.slice(st,s.line+1).map(code).some(l=>new RegExp('\\bdouble\\s+'+arr+'\\s*\\[').test(l)),fn+': its ATR copy goes into a local ('+arr+'), no cache');}
 ok();}
// (e) A switch-off init in between drops the record: the next live headless init frees every cache, even for the first
// init's indicators (the caches then hold the switch-off init's values).
{const t=terminal(ALL);t.c.GoatWarmHandles();
 vm.runInContext(code(ls[hookLine]),Object.assign(t.c,{GoatChartHeadless:()=>false,MQLInfoInteger:()=>0,MQL_TESTER:'MQL_TESTER'}));
 assert.equal(vm.runInContext('g_GoatWarmSource.length',t.c),0,'switch off: the record is dropped');
 fill(t.c);t.c.GoatWarmColdClear();t.c.GoatWarmHandles();
 assert.ok(CACHES.every(n=>t.c[n].length===0)&&t.c.EMAs.every(e=>e.Buf.length===0),'back to headless, same inputs as the first init: every cache freed');
 ok();}
// (f) EMA_Count: down to 2, then up to 3; the third EMA's record went with it, so its cache is freed.
{const t=terminal(ALL);t.c.GoatWarmHandles();
 t.c.EMA_handles.length=2;t.c.EMAs.length=2;t.c.EMA_Count=2;t.c.GoatWarmColdClear();t.c.GoatWarmHandles();
 assert.equal(vm.runInContext('g_GoatWarmSource.length',t.c),12,'two EMAs: the record ends at slot 11');
 t.c.EMA_handles.push(14);t.c.EMAs.push({Buf:[9.9]});t.c.EMA_Count=3;fill(t.c);t.c.EMAs[2].Buf=[9.9];t.c.GoatWarmColdClear();t.c.GoatWarmHandles();
 assert.deepEqual(t.c.EMAs.map(e=>e.Buf.length),[2,2,0],'EMAs 1 and 2 kept; EMA 3 freed');
 ok();}
// (g) The first init: every source recorded; the empty caches stay empty.
{const t=terminal(ALL);t.c.GoatWarmHandles();
 const rec=Array.from(vm.runInContext('g_GoatWarmSource',t.c));
 assert.deepEqual(rec.map((s,k)=>(k>5&&k<10)?null:s!==''&&s!==undefined),[true,true,true,true,true,true,null,null,null,null,true,true,true],'every made slot recorded');
 ok();}
// (h) Codex 7480711956 item 1: a PERIOD_CURRENT timeframe (TF2TF(TF_Cur)) is the chart's own period. RSI and ATR on
// PERIOD_CURRENT are warmed on an M1 chart and their caches filled; only the chart period changes (H1) and both new handles
// are cold. Both caches are freed and the RSI root is NEUTRAL, where the M1 values read as ready. ADX on a fixed timeframe is
// the same indicator after the change: its cache is kept (B49b's reuse). The same chart period again keeps every cache.
{const cur={...ALL,RSI_TF:'PERIOD_CURRENT',ATR_TF:'PERIOD_CURRENT',_Period:'PERIOD_M1'};
 const t=withRoot(terminal(cur));t.c.GoatWarmHandles();fill(t.c);
 const k1=[0,1,2].map(s=>t.c.GoatWarmSource(s));
 assert.deepEqual(k1.map(k=>k.split('|')[2]),['PERIOD_M1','PERIOD_M1','TF_ADX'],'PERIOD_CURRENT keys as the chart\'s period, a fixed timeframe as itself');
 const open=reinit(t,{_Period:'PERIOD_H1'},{10:{readyAt:Infinity},11:{readyAt:Infinity}});
 assert.deepEqual([open,t.cold()[2]],[2,['ATR','RSI']],'both new handles cold');
 assert.deepEqual([0,1,2].map(s=>t.c.GoatWarmSource(s)===k1[s]),[false,false,true],'the chart period changes the PERIOD_CURRENT keys only');
 assert.deepEqual([t.c.RSI_Buf.length,t.c.ATR_Buf.length,t.c.ADX_Main_Buf.length],[0,0,2],'RSI and ATR caches freed; ADX (fixed timeframe) kept');
 assert.equal(vm.runInContext('GoatSignalBufferReady(RSI_handle,0,1,2,2,RSI_Buf)',t.c),false,'the RSI root: not ready (NEUTRAL), where the M1 values read as ready');
 const t2=withRoot(terminal(cur));t2.c.GoatWarmHandles();fill(t2.c);
 reinit(t2,{},{10:{readyAt:Infinity},11:{readyAt:Infinity}});
 assert.deepEqual([t2.c.RSI_Buf.length,t2.c.ATR_Buf.length],[2,2],'same chart period, cold: the same indicator, caches kept');
 ok();}

// 9. GoatBrkATR's index (Codex 7480711956 item 2). The production GoatBrkBarAt and GoatBrkATR over a fake ATR_TF series of
// two H1 bars: a trigger inside the newest bar (still forming) copies the last valid closed bar, index 1 = Bars-1; a trigger
// inside the oldest bar has no earlier closed bar: 0.0 (unavailable, as the failed copy gave) and no copy at index 2.
{const P=3600,OPEN0=1000000*P,n=2,opens=[OPEN0,OPEN0-P],copies=[];
 const c={_Symbol:'EURUSD',ATR_TF:'PERIOD_H1',ATR_MA_handle:10,EMPTY_VALUE:Number.MAX_VALUE,
  iBarShift:(s,tf,t,exact)=>{for(let k=0;k<n;k++)if(opens[k]<=t)return k;return -1;},
  Bars:(s,tf)=>n,iTime:(s,tf,k)=>k>=0&&k<n?opens[k]:0,PeriodSeconds:tf=>P,
  CopyBuffer:(h,b,start,count,arr)=>{copies.push([h,b,start,count]);if(start<0||start+count>n)return -1;arr.length=count;arr.fill(0.0042);return count;}};
 vm.createContext(c);
 for(const sig of ['int GoatBrkBarAt(const ENUM_TIMEFRAMES tf,const datetime t)','double GoatBrkATR(const datetime t)'])
  vm.runInContext('function '+sig.match(/(Goat\w+)\(/)[1]+'('+params(sig).join(',')+'){'+js(unitIn(ls,0,ls.length-1,sig))+'}',c);
 assert.equal(c.GoatBrkATR(OPEN0+P/2),0.0042,'trigger inside the newest, still-forming bar: the last valid closed bar\'s ATR');
 assert.deepEqual(copies,[[10,0,1,1]],'copied at index 1 = Bars-1');
 copies.length=0;
 assert.equal(c.GoatBrkATR(OPEN0-P/2),0,'trigger inside the oldest bar: no earlier closed bar, 0.0');
 assert.deepEqual(copies,[],'no copy at index 2, one past the oldest bar');
 ok();}

console.log('b58_warm: '+passed+' checks passed (5 root CopyBuffer sites; each slot\'s buffers, depth and timeframe are the roots\'; ATR gating and source over 512 input combinations; at once / late / never / stopped; readiness: BarsCalculated first, every bar calculated, depth, every buffer in full; release before acquire under dedupe; caches freed exactly when the indicator changed, PERIOD_CURRENT keyed as the chart\'s period; GoatBrkATR copies only an index the series holds; OnInit clears first and warms live headless only, the timer recovers)');
