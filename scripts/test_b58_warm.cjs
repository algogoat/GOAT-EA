// B58 warm (GOAT-EA#396 PR 3; Claude-Mac goatai#2943 7475662419; Codex 7475685622, 7476340361). The first CopyBuffer of a
// handle whose series is not built yet waits inside MT5, on the EA thread, until the indicator has data (probe pass 4b:
// 49.8 s in OnTimer on a cold MN1 series). On a live headless chart OnInit now copies every handle the roots read once
// (GoatWarmHandles), so the wait lands in OnInit (probe pass 4c: every OnInit copy returned data, the next copy took
// 2-7 us). A handle still without data after the 30 s poll is cold: its slot (the global the roots read) holds
// INVALID_HANDLE, so a root's CopyBuffer fails at once without touching the series, until BarsCalculated (read once a second
// in the timer body, GoatWarmRecover) shows data and the handle goes back. This runs the production block after a syntax-only
// MQL-to-JS conversion, against a fake clock and fake handles, and reads the compile closure:
// 1. site coverage: every root CopyBuffer site of the compile closure (the class table's rows 3, 9, 31, 33 and 34: the
//    signal evaluation's one copy, the breakout ATR, the single-trade entry's ATR, GetSize's two ATR copies) reads a handle
//    the warm-up copies, the warm-up copies each on a buffer the roots read from it, and each handle's slot is the global
//    the roots read;
// 2. the warm-up copies a handle exactly when OnInit made it: ATR_MA_handle under the union of OnInit's two creation
//    conditions (every combination of the nine inputs), each signal handle under its creation condition;
// 3. a handle that reads at once is copied once; one that reads late is copied again every 100 ms until it reads; one that
//    never reads is copied every 100 ms until the 30 s bound, no copy starts after it, it is logged by name, and its slot
//    holds INVALID_HANDLE until BarsCalculated is above 0; IsStopped ends the poll; one summary line always; a re-init
//    releases the previous cold handles;
// 4. the warm-up copies go into a local array; the block names no buffer the roots read; it writes a slot only through
//    GoatWarmSlotSet, and only INVALID_HANDLE or the cold handle itself; it makes no handle;
// 5. the calls: OnInit clears the list on every chart and warms only on a live headless chart (never in the tester, never
//    with the switch off), after every handle is made, right after the B49b signal-handle checks; the timer body recovers.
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
const js=t=>t.split('\n').map(code).join('\n').replace(/(^|[\s;({])(?:int|uint|bool|string|double)\s+(?=[A-Za-z_])/gm,'$1let ').replace(/\b(\w+)\[\](?=\s*[,;])/g,'$1=[]');
const SIG={add:'void GoatWarmAdd(int &handles[],int &buffers[],int &slots[],string &names[],const int handle,const int buffer,const int slot,const string name)',
 copy:'bool GoatWarmCopy(const int handle,const int buffer)',slot:'void GoatWarmSlotSet(const int slot,const int handle)',
 remove:'void GoatWarmColdRemove(const int i)',clear:'void GoatWarmColdClear()',run:'int GoatWarmHandles()',recover:'void GoatWarmRecover()'};
const define=block.map(code).filter(l=>/^#define\b/.test(l)).map(l=>l.trim().split(/\s+/));
assert.deepEqual(define,[['#define','GOAT_WARM_POLL_MS','30000']],'one define: the 30 s bound');
assert.deepEqual(block.filter(l=>/^[a-z]+ Goat\w+\(.*\)$/.test(l)),[SIG.add,SIG.copy,SIG.slot,SIG.remove,SIG.clear,SIG.run,SIG.recover],'seven functions');
const GLOBALS=['g_GoatWarmColdHandle','g_GoatWarmColdSlot','g_GoatWarmColdName'];
assert.deepEqual(block.map(code).filter(l=>/^(int|string)\s+g_/.test(l)).map(l=>l.trim().replace(/\s+/g,' ')),
 ['int g_GoatWarmColdHandle[];','int g_GoatWarmColdSlot[];','string g_GoatWarmColdName[];'],'three globals: the cold list');
const runBody=unit(SIG.run);
ok();

// The fake terminal: handles by number, a clock in ms, every CopyBuffer, Sleep, BarsCalculated and IndicatorRelease recorded.
const H={ATR_MA_handle:10,RSI_handle:11,EMA_handles:[12,13,14],ADX_handle:15,BB_handle:16,MACD_handle:17,RSI2_handle:18};
const SLOTVARS=['ATR_MA_handle','RSI_handle','ADX_handle','BB_handle','MACD_handle','RSI2_handle'];
const OFF={Grid_Size:20,LP_Size_:20,SL_Pips_:0,TP_Pips_:0,TSL_Size_:0,Grid_Min_:0,Grid_Max_:0,Engine_Mode:'Engine_Grid',BRK_Start_Seq:false,
 RSI_Mode:'RSI_Disabled',EMA_Mode:'Trade_Disabled',ADX_Mode:'Trade_Disabled',BB_Mode:'BB_Disabled',MACD_Mode:'Trade_Disabled',RSI2_Mode:'RSI_Disabled'};
const ALL={...OFF,Grid_Size:-1,RSI_Mode:'RSI_Cross',EMA_Mode:'Trade_Trend',ADX_Mode:'Trade_Trend',BB_Mode:'BB_Band',MACD_Mode:'Trade_Trend',RSI2_Mode:'RSI_Cross'};
const T0=5000;
function terminal(inputs,behave={},stopAfterSleeps=null){
 const clock={t:T0},copies=[],sleeps=[],logs=[],bars=[],released=[],calc={};
 const c={...H,EMA_handles:[...H.EMA_handles],EMA_Count:H.EMA_handles.length,...inputs,Engine_Single:'Engine_Single',RSI_Disabled:'RSI_Disabled',
  Trade_Disabled:'Trade_Disabled',BB_Disabled:'BB_Disabled',MAIN_LINE:'MAIN_LINE',BASE_LINE:'BASE_LINE',INVALID_HANDLE:-1,
  GOAT_WARM_POLL_MS:Number(define[0][2]),
  GetTickCount:()=>clock.t,Sleep:ms=>{sleeps.push(clock.t);clock.t+=ms;},IsStopped:()=>stopAfterSleeps!==null&&sleeps.length>=stopAfterSleeps,
  Print:(...a)=>logs.push(a.map(String).join('')),IntegerToString:x=>String(Math.trunc(x)),ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n;},
  BarsCalculated:h=>{bars.push(h);return calc[h]??-1;},IndicatorRelease:h=>{released.push(h);return true;},
  CopyBuffer:(h,b,start,count,arr)=>{
   const x=behave[h]||{};copies.push({h,b,start,count,t:clock.t,arr});clock.t+=x.cost||0;
   if(h!==-1&&clock.t>=(x.readyAt??0)){arr.length=count;arr.fill(1.25);return count;}
   return -1;}};
 vm.createContext(c);
 vm.runInContext(GLOBALS.map(g=>'var '+g+'=[];').join(''),c);
 for(const s of Object.values(SIG)) vm.runInContext('function '+s.match(/(Goat\w+)\(/)[1]+'('+params(s).join(',')+'){'+js(unit(s))+'}',c);
 const cold=()=>Array.from(vm.runInContext('['+GLOBALS.join(',')+']',c),a=>[...a]);   // main-realm arrays, for deepStrictEqual
 const slots=()=>[...SLOTVARS.map(v=>c[v]),...c.EMA_handles];
 return {c,clock,copies,sleeps,logs,bars,released,calc,cold,slots};
}
function ea(inputs,behave={},stopAfterSleeps=null){
 const t=terminal(inputs,behave,stopAfterSleeps);
 const open=t.c.GoatWarmHandles();
 return {...t,open,end:t.clock.t};
}
const HANDLES=[10,11,12,13,14,15,16,17,18],BUFFERS=[0,0,0,0,0,'MAIN_LINE','BASE_LINE',1,0];
const SLOTS0=[10,11,15,16,17,18,12,13,14];   // slots() order: the six named slots, then EMA_handles
const summary=(n,m,ms)=>'GOAT warm-up: '+n+' of '+m+' indicator handles read in OnInit, '+ms+' ms';
const unread=name=>'GOAT warm-up: '+name+' has no data after 30 s; no root copies it until BarsCalculated shows data (until then its signal is NEUTRAL, or the ATR size is unavailable)';
const back=(name,n)=>'GOAT warm-up: '+name+' has data now ('+n+' bars calculated); the roots read it again';

// 1. Site coverage. Every CopyBuffer of the compile closure outside the warm block, and every GoatSignalBufferReady call
// (its one CopyBuffer copies the handle it is given), with the function it is in.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(fs.existsSync(path.join(ROOT,inc)))todo.push(inc);}}
 return [...seen].sort();
}
const KW=/^(else|return|if|for|while|switch|case|delete|new|do)$/;
const fnAt=(lines,k)=>{for(let j=k;j>=0;j--){const c=code(lines[j]);const m=c.match(/^\s*([A-Za-z_][\w:<>]*)[\s*&]+([\w:~]+)\s*\(/);if(m&&!KW.test(m[1])&&!/;\s*$/.test(c)&&!/=/.test(c.split('(')[0]))return m[2];}return null;};
const args=(s,at)=>{const out=[];let depth=0,cur='';for(let i=at;i<s.length;i++){const ch=s[i];if(ch==='('){if(depth++>0)cur+=ch;continue;}if(ch===')'){if(--depth===0){out.push(cur.trim());return out;}cur+=ch;continue;}if(ch===','&&depth===1){out.push(cur.trim());cur='';continue;}if(depth>0)cur+=ch;}throw new Error('unclosed call');};
const sites=[];
for(const f of closure()){
 const fl=read(f).replace(/\/\*[\s\S]*?\*\//g,m=>m.replace(/[^\n]/g,' ')).split('\n');
 fl.forEach((l,k)=>{const c=code(l);if(f==='GOAT V1.49.mq5'&&k>=A&&k<=B)return;
  for(const m of c.matchAll(/\b(CopyBuffer|GoatSignalBufferReady)\s*\(/g)){
   if(/^\s*bool GoatSignalBufferReady\(/.test(c))continue;   // the definition
   const [h,b]=args(c,m.index+m[0].length-1);sites.push({f,line:k+1,fn:fnAt(fl,k),call:m[1],h:h.replace(/\[i\]$/,''),b});}});
}
const copySites=sites.filter(s=>s.call==='CopyBuffer');
assert.deepEqual(copySites.map(s=>[s.fn,s.h]),[['GoatSignalBufferReady','handle'],['GoatBrkATR','ATR_MA_handle'],['GoatSingleOpen','ATR_MA_handle'],
 ['GetSize','ATR_MA_handle'],['GetSize','ATR_MA_handle']],'five root CopyBuffer sites (rows 3, 9, 31, 33, 34), all in the entrypoint: '+copySites.map(s=>s.fn+':'+s.line).join(', '));
assert.ok(copySites.every(s=>s.f==='GOAT V1.49.mq5'),'no include file copies a buffer');
const roots=sites.filter(s=>!(s.call==='CopyBuffer'&&s.h==='handle'));
const readBy={};for(const s of roots)(readBy[s.h]??=new Set()).add(s.b);
assert.deepEqual(Object.keys(readBy).sort(),['ADX_handle','ATR_MA_handle','BB_handle','EMA_handles','MACD_handle','RSI2_handle','RSI_handle'],'the handles the roots read: each site reads the global by name, so a slot set to INVALID_HANDLE reaches it');
// The warm list, from the source: GoatWarmAdd(handles,buffers,slots,names,<handle>,<buffer>,<slot>,<name>).
const adds=[...js(runBody).matchAll(/GoatWarmAdd\s*\(/g)].map(m=>args(js(runBody),m.index+m[0].length-1)).map(a=>({h:a[4].replace(/\[i\]$/,''),b:a[5],slot:a[6]}));
assert.deepEqual(adds.map(x=>x.h).sort(),Object.keys(readBy).sort(),'the warm-up copies exactly the handles the roots read');
for(const {h,b} of adds) assert.ok(readBy[h].has(b),h+': warmed on buffer '+b+', which the roots read ('+[...readBy[h]].join(', ')+')');
// Each slot is the global its handle came from: GoatWarmSlotSet(slot,x) writes that global and nothing else.
for(const {h,slot} of adds) for(const i of (h==='EMA_handles'?[0,1,2]:[0])){
 const t=terminal(ALL),before=t.slots(),s=vm.runInContext(slot.replace(/\bi\b/g,String(i)),t.c);
 t.c.GoatWarmSlotSet(s,999);
 const want=[...before];want[h==='EMA_handles'?6+i:SLOTVARS.indexOf(h)]=999;
 assert.deepEqual(t.slots(),want,h+(h==='EMA_handles'?'['+i+']':'')+': slot '+s+' is its global');}
ok();

// 2. Gating. ATR_MA_handle: OnInit makes it under the grid's ATR condition or, failing that, for the single-trade engine or a
// breakout sequence; the warm-up's condition must be true exactly then, over every combination of the nine inputs.
{const cond=s=>{const i=s.indexOf('if(');return args(s,i+2)[0];};
 const gi=ls.findIndex(l=>/^\s*ATR_handle\s+= iATR\(Symbol\(\),ATR_TF,1\);/.test(l)),grid=cond(ls[gi-1]);
 assert.equal(grid,'Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0','the grid\'s ATR condition');
 const si=ls.findIndex(l=>/^\s*ATR_MA_handle = iMA\(Symbol\(\),ATR_TF,ATR_Period,0,b50_mt,ATR_handle\);/.test(l));
 const b50=ls.slice(si-12,si).map(code).find(l=>/^\s*if\(\(Engine_Mode==Engine_Single/.test(l));assert.ok(b50,'the B50/B57 creation condition');
 const single=cond(b50),warm=cond(js(runBody).split('\n').find(l=>/^\s*if\(\(Grid_Size<0/.test(l)));
 const names=['Grid_Size','LP_Size_','SL_Pips_','TP_Pips_','TSL_Size_','Grid_Min_','Grid_Max_'];
 let combos=0;
 for(let bits=0;bits<512;bits++){
  const c={Engine_Single:'Engine_Single',Engine_Mode:bits&128?'Engine_Single':'Engine_Grid',BRK_Start_Seq:!!(bits&256)};
  names.forEach((n,k)=>c[n]=bits&(1<<k)?-1:20);
  vm.createContext(c);
  const made=vm.runInContext('('+grid+')',c)||vm.runInContext('('+single+')',c);
  assert.equal(vm.runInContext('('+warm+')',c),made,'ATR warmed exactly when made, inputs '+bits.toString(2));combos++;}
 assert.equal(combos,512);
 // Each signal handle: the warm-up's condition is OnInit's creation condition.
 const made={},warmed={};
 const seg=ls.slice(ls.indexOf('// B54:end brk-init'),ls.indexOf('// B49b:begin signal-handles')).map(code).join('\n').split(/\n(?=\s*if\()/);
 for(const s of seg){const m=s.match(/(\w+_handles?)(?:\[i\])?\s*=\s*i\w+\s*\(/);if(m&&/^\s*if\(/.test(s))made[m[1]]=cond(s).replace(/\s+/g,'');}
 for(const l of js(runBody).split('\n').filter(l=>/^\s*if\(\w+_Mode/.test(l))){const m=l.match(/GoatWarmAdd\(handles,buffers,slots,names,(\w+?)(?:\[i\])?,/);warmed[m[1]]=cond(l).replace(/\s+/g,'');}
 assert.deepEqual(warmed,made,'each signal handle is warmed under its creation condition');
 assert.equal(Object.keys(made).length,6,'six signal handles');}
// The same in the vm: each input set copies exactly its handles, on the roots' buffers.
for(const [label,inputs,want] of [
 ['nothing enabled',OFF,[]],
 ...['Grid_Size','LP_Size_','SL_Pips_','TP_Pips_','TSL_Size_','Grid_Min_','Grid_Max_'].map(n=>[n+' in ATR',{...OFF,[n]:-1},[[10,0]]]),
 ['single-trade engine',{...OFF,Engine_Mode:'Engine_Single'},[[10,0]]],
 ['breakout sequence',{...OFF,BRK_Start_Seq:true},[[10,0]]],
 ['RSI',{...OFF,RSI_Mode:'RSI_Cross'},[[11,0]]],
 ['EMA',{...OFF,EMA_Mode:'Trade_Trend'},[[12,0],[13,0],[14,0]]],
 ['ADX',{...OFF,ADX_Mode:'Trade_Trend'},[[15,'MAIN_LINE']]],
 ['BB',{...OFF,BB_Mode:'BB_Band'},[[16,'BASE_LINE']]],
 ['MACD',{...OFF,MACD_Mode:'Trade_Trend'},[[17,1]]],
 ['RSI2',{...OFF,RSI2_Mode:'RSI_Cross'},[[18,0]]],
 ['all',ALL,HANDLES.map((h,k)=>[h,BUFFERS[k]])]]){
 const r=ea(inputs);
 assert.deepEqual(r.copies.map(x=>[x.h,x.b]),want,label+': the handles copied');
 assert.ok(r.copies.every(x=>x.start===0&&x.count===1),label+': one value from the current bar');
 assert.deepEqual([r.open,r.sleeps.length,r.logs,r.cold(),r.slots()],[0,0,[summary(want.length,want.length,0)],[[],[],[]],SLOTS0],label+': all read, no poll, one summary line, nothing cold');}
ok();

// 3. Reads at once, late, never; recovery; IsStopped; re-init.
{// At once: pass 4c's OnInit copy times (ATR 3.85 s, RSI 0.16 s, MA 0.66 s, ADX 0.12 s, Bands 0.63 s, MACD 9 us).
 const cost={10:3850,11:160,12:660,13:660,14:660,15:120,16:630,17:0,18:160},behave={};for(const h of HANDLES)behave[h]={cost:cost[h]};
 const r=ea(ALL,behave),ms=HANDLES.reduce((s,h)=>s+cost[h],0);
 assert.deepEqual(r.copies.map(x=>x.h),HANDLES,'each handle copied once, in order');
 assert.deepEqual([r.open,r.sleeps.length,r.logs],[0,0,[summary(9,9,ms)]],'no poll; the summary counts the OnInit time');
 r.c.GoatWarmRecover();
 assert.deepEqual([r.bars,r.slots(),r.logs.length],[[],SLOTS0,1],'an empty list: OnTimer asks nothing and changes nothing');
 ok();}
{// Late: RSI has data 1.234 s after its first copy.
 const behave={11:{cost:160,readyAt:T0+160+1234}};
 const r=ea(ALL,behave);
 const rsi=r.copies.filter(x=>x.h===11),others=r.copies.filter(x=>x.h!==11);
 assert.deepEqual(others.map(x=>x.h),HANDLES.filter(h=>h!==11),'the handles that read at once are copied once');
 const p0=T0+160;   // the end of the first pass
 assert.equal(rsi.length,1+Math.ceil((T0+160+1234-p0)/(100+160)),'RSI copied again after each 100 ms sleep until it reads');
 assert.ok(rsi.slice(1).every((x,k)=>x.t===r.sleeps[k]+100),'each poll copy follows its sleep');
 assert.deepEqual([r.open,r.logs,r.cold(),r.slots()],[0,[summary(9,9,r.end-T0)],[[],[],[]],SLOTS0],'read late: no unread line, 9 of 9, nothing cold');
 ok();}
{// Never: MACD has no data; the poll ends at the 30 s bound and no copy starts after it; MACD is cold until it calculates.
 const r=ea(ALL,{17:{readyAt:Infinity}});
 const macd=r.copies.filter(x=>x.h===17),p0=T0;   // every first copy is instant here
 assert.equal(r.sleeps.length,300,'300 sleeps of 100 ms');
 assert.equal(macd.length,1+300,'MACD copied after each sleep');
 assert.ok(macd.every(x=>x.t-p0<=30000),'no copy starts after the bound');
 assert.equal(r.copies.filter(x=>x.h!==17).length,8,'the others once each');
 assert.deepEqual([r.open,r.logs],[1,[unread('MACD'),summary(8,9,30000)]],'MACD named once, then 8 of 9');
 assert.deepEqual([r.cold(),r.c.MACD_handle,r.slots().filter(h=>h!==-1)],[[[17],[4],['MACD']],-1,SLOTS0.filter(h=>h!==17)],'MACD\'s slot holds INVALID_HANDLE; the others are as made');
 // The root: B49b's one copy now asks for INVALID_HANDLE, which fails at once without touching MACD's series.
 const gsbr='bool GoatSignalBufferReady(const int handle,const int buffer,const int shift,const int count,const int need,double &buf[]) // B49b (F7, Codex GOAT-EA#270 P2): copies into the buffer it judges';
 vm.runInContext('function GoatSignalBufferReady('+params(gsbr.replace(/\s*\/\/.*$/,'')).join(',')+'){'+js(unitIn(ls,0,ls.length-1,gsbr))+'}',r.c);
 const n=r.copies.length,buf=[];
 assert.equal(vm.runInContext('GoatSignalBufferReady(MACD_handle,1,0,1,1,__buf)',Object.assign(r.c,{__buf:buf})),false,'the root: not ready (NEUTRAL)');
 assert.deepEqual(r.copies.slice(n).map(x=>x.h),[-1],'the root copied INVALID_HANDLE, never handle 17');
 // OnTimer: not calculated yet (-1, then 0): it stays cold, BarsCalculated asked once each time, no CopyBuffer.
 const c0=r.copies.length;
 r.c.GoatWarmRecover();r.calc[17]=0;r.c.GoatWarmRecover();
 assert.deepEqual([r.bars,r.c.MACD_handle,r.cold()[0],r.copies.length-c0],[[17,17],-1,[17],0],'not calculated: cold, BarsCalculated only');
 // Calculated: it goes back into its slot, logged once; afterwards OnTimer asks nothing.
 r.calc[17]=250;r.c.GoatWarmRecover();r.c.GoatWarmRecover();
 assert.deepEqual([r.c.MACD_handle,r.cold(),r.bars,r.logs.slice(2)],[17,[[],[],[]],[17,17,17],[back('MACD',250)]],'back in its slot, logged once');
 assert.deepEqual([r.slots(),r.copies.length-c0],[SLOTS0,0],'every slot as made; OnTimer itself copied nothing');
 ok();}
{// Two never, one late: both named, in order; the late one stops being copied once read; they recover one by one.
 const r=ea(ALL,{12:{readyAt:Infinity},16:{readyAt:T0+450},18:{readyAt:Infinity}});
 const bb=r.copies.filter(x=>x.h===16);
 assert.equal(bb.length,1+5,'BB copied until it reads at 0.45 s');
 assert.deepEqual([r.open,r.logs],[2,[unread('EMA 1'),unread('RSI2'),summary(7,9,30000)]],'EMA 1 and RSI2 named, 7 of 9');
 assert.deepEqual([r.cold(),r.c.EMA_handles,r.c.RSI2_handle],[[[12,18],[10,5],['EMA 1','RSI2']],[-1,13,14],-1],'two cold slots');
 r.calc[12]=40;r.c.GoatWarmRecover();   // the first entry leaves first: the list closes up behind it
 assert.deepEqual([r.cold(),r.c.EMA_handles,r.c.RSI2_handle],[[[18],[5],['RSI2']],[12,13,14],-1],'EMA 1 back, RSI2 still cold');
 r.calc[18]=41;r.c.GoatWarmRecover();
 assert.deepEqual([r.cold(),r.slots(),r.logs.slice(3)],[[[],[],[]],SLOTS0,[back('EMA 1',40),back('RSI2',41)]],'both back');
 ok();}
{// Three cold, the middle one recovers: the list keeps the other two in order, each with its own slot and name.
 const r=ea(ALL,{12:{readyAt:Infinity},17:{readyAt:Infinity},18:{readyAt:Infinity}});
 assert.deepEqual(r.cold(),[[12,17,18],[10,4,5],['EMA 1','MACD','RSI2']]);
 r.calc[17]=7;r.c.GoatWarmRecover();
 assert.deepEqual([r.cold(),r.c.MACD_handle,r.c.EMA_handles[0],r.c.RSI2_handle],[[[12,18],[10,5],['EMA 1','RSI2']],17,-1,-1],'MACD back; EMA 1 and RSI2 cold, in order');
 ok();}
{// IsStopped: the EA is being removed; the poll ends at once.
 const r=ea(ALL,{17:{readyAt:Infinity}},5);
 assert.deepEqual([r.sleeps.length,r.open,r.logs],[5,1,[unread('MACD'),summary(8,9,500)]],'stopped after 5 polls');
 ok();}
{// A re-init keeps EA globals: the next OnInit makes new handles, then releases the old cold ones and empties the list.
 const r=ea(ALL,{17:{readyAt:Infinity}});
 assert.deepEqual(r.cold()[0],[17]);
 r.c.MACD_handle=27;   // OnInit made MACD again
 r.c.GoatWarmColdClear();
 assert.deepEqual([r.released,r.cold(),r.c.MACD_handle],[[17],[[],[],[]],27],'the old cold handle released, the list empty, the new handle in its slot');
 const n=r.copies.length;r.c.GoatWarmHandles();
 assert.deepEqual([r.copies.slice(n).map(x=>x.h).includes(27),r.cold(),r.c.MACD_handle],[true,[[],[],[]],27],'the new handle warms');
 ok();}

// 4. The warm-up copies into its own array; the block names no root buffer, writes a slot only through GoatWarmSlotSet
// (with INVALID_HANDLE or the cold handle), and makes no handle.
{const copyBody=unit(SIG.copy).split('\n').map(code).map(l=>l.trim()).filter(Boolean);
 assert.deepEqual(copyBody,['double v[];','return CopyBuffer(handle,buffer,0,1,v)>0;'],'GoatWarmCopy: one value into a local array');
 const body=block.map(code).join('\n');
 assert.ok(!/\b\w+_Buf\b|\bEMAs\b/.test(body),'the block names no buffer the roots read');
 const SLOTSET=['ATR_MA_handle','RSI_handle','ADX_handle','BB_handle','MACD_handle','RSI2_handle','EMA_handles'];
 const assigned=t=>[...js(t).matchAll(/(?:^|[;{(\s])(?:let\s+)?(\w+)(?:\[[^\]]*\])?\s*=(?!=)/g)].map(m=>m[1]);
 const slotBody=unit(SIG.slot);
 assert.deepEqual([...new Set(assigned(slotBody))].sort(),[...SLOTSET].sort(),'GoatWarmSlotSet writes the seven slot globals');
 const others=Object.values(SIG).filter(s=>s!==SIG.slot).flatMap(s=>assigned(unit(s)));
 const LOCAL=new Set(['k','handles','buffers','slots','names','n','open','t0','p0','read','i','j','v','bars',...GLOBALS]);
 assert.ok(others.length>0&&others.every(t=>LOCAL.has(t)),'elsewhere every assignment is to a local, a parameter or the cold list: '+others.filter(t=>!LOCAL.has(t)).join(','));
 const calls=block.filter(l=>!/^void GoatWarmSlotSet\(/.test(l)).map(code).join('\n');
 const setCalls=[...calls.matchAll(/GoatWarmSlotSet\s*\(/g)].map(m=>args(calls,m.index+m[0].length-1));
 assert.deepEqual(setCalls.map(a=>a[1]),['INVALID_HANDLE','g_GoatWarmColdHandle[i]'],'a slot gets INVALID_HANDLE (cold) or its own handle back (recovered)');
 assert.ok(!/\bi(ATR|MA|RSI|ADX|Bands|MACD|Custom)\s*\(/.test(body),'the block makes no handle');
 assert.deepEqual([...body.matchAll(/\bIndicatorRelease\s*\(/g)].length,1,'one release: the previous init\'s cold handles');
 const r=ea(ALL,{});assert.ok(r.copies.every(x=>x.arr.length===1),'each warm-up copy fills its own one-value array');
 ok();}

// 5. The calls. OnInit: once, after every handle is made, right after the B49b signal-handle checks; the list is cleared on
// every chart, the warm-up runs only on a live headless chart. The timer body (OnTimer, once a second): the recovery.
{const calls={};for(const f of closure()){const fl=read(f).split('\n');fl.forEach((l,k)=>{const c=code(l);
  for(const m of c.matchAll(/\b(GoatWarm\w+)\s*\(/g))if(!/^(void|int|bool) GoatWarm/.test(l))(calls[m[1]]??=[]).push([f,k,fnAt(fl,k)]);});}
 const outside=Object.fromEntries(Object.entries(calls).map(([n,cs])=>[n,cs.filter(([f,k])=>!(f==='GOAT V1.49.mq5'&&k>=A&&k<=B))]).filter(([,cs])=>cs.length));
 assert.deepEqual(Object.keys(outside).sort(),['GoatWarmColdClear','GoatWarmHandles','GoatWarmRecover'],'three entry points are called from outside the block');
 const [[f1,k,fn1]]=outside.GoatWarmHandles,[[f2,k2,fn2]]=outside.GoatWarmColdClear,[[f3,k3,fn3]]=outside.GoatWarmRecover;
 assert.deepEqual([outside.GoatWarmHandles.length,outside.GoatWarmColdClear.length,outside.GoatWarmRecover.length],[1,1,1],'each called once');
 assert.deepEqual([f1,f2,f3,k2,fn1,fn3],['GOAT V1.49.mq5','GOAT V1.49.mq5','GOAT V1.49.mq5',k,'OnInit','GoatTimerBody'],'clear and warm-up on one OnInit line; recovery in the timer body');
 assert.equal(code(ls[k]).trim(),'GoatWarmColdClear(); if(GoatChartHeadless() && !MQLInfoInteger(MQL_TESTER)) GoatWarmHandles();','the OnInit line and its gate');
 assert.ok(/ \/\/ B58 warm: /.test(ls[k])&&/ \/\/ B58 warm: /.test(ls[k3]),'both marked');
 assert.equal(ls[k-1],'// B49b:end signal-handles','right after the B49b signal-handle checks');
 const init=ls.findIndex(l=>/^int OnInit\(\)/.test(l));
 const makes=ls.map((l,j)=>[j,code(l)]).filter(([j,c])=>j>init&&j<A&&/\b(ATR_MA_handle|ATR_handle|RSI_handle|EMA_handles\[i\]|ADX_handle|BB_handle|MACD_handle|RSI2_handle)\s*=\s*i\w+\s*\(/.test(c)&&fnAt(ls,j)==='OnInit').map(([j])=>j);
 assert.equal(makes.length,10,'OnInit makes the handles on ten lines (ATR twice for each path, six signals)');
 assert.ok(makes.every(j=>j<k),'every handle is made before the warm-up');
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
  const seen=[];const c={GoatChartHeadless:()=>headless,MQLInfoInteger:x=>x==='MQL_TESTER'?tester:0,MQL_TESTER:'MQL_TESTER',
   GoatWarmColdClear:()=>seen.push('clear'),GoatWarmHandles:()=>{seen.push('warm');return 0;}};
  vm.createContext(c);vm.runInContext(code(ls[k]),c);
  assert.deepEqual(seen,want?['clear','warm']:['clear'],'headless '+headless+', tester '+tester+': '+(want?'clears and warms':'clears an empty list only: B57\'s OnInit'));}
 ok();}

console.log('b58_warm: '+passed+' checks passed (5 root CopyBuffer sites, 7 handle kinds warmed on their roots\' buffers, each slot its global; ATR gating equal over 512 input combinations; at once / late / never / stopped / re-init; a cold slot holds INVALID_HANDLE until BarsCalculated > 0; local copies; OnInit clears and warms live headless only, the timer recovers)');
