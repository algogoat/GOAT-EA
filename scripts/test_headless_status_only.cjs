// B58 headless, status only (Claude-Mac goatai#2943 7473989594, item 1): headless mode never writes the activation code,
// the URL fragment or any account detail to the Experts log or any other log; for the activation card it writes only
// "activation required: see the panel or the activation flow". This runs the production ShowPrompt head (up to its
// headless return), GoatHeadlessPrompt, HidePrompt and GOATDeviceActivationShowCode after a syntax-only MQL-to-JS
// conversion, with a synthetic code, link and account, and reads every log call of the compile closure:
// 1. a headless chart's activation card logs exactly the status line, once, and none of the code, the link, the fragment
//    or the account; with the switch off the card is drawn as in B57 and nothing is logged;
// 2. any other headless prompt logs its heading only (never a sub-heading or the link text), once per change;
// 3. every ShowPrompt heading in the compile closure is a string literal but the activation card's, which (1) diverts;
// 4. no Print/PrintFormat/Alert in the compile closure that a headless chart can reach names the account (login, licence
//    account, device account id, account name, balance or equity, the code or the link): the state file's four log lines
//    name the file by magic and symbol on a headless chart, the single-trade engine's account-state line leaves out login
//    and balance, both B57's text with the switch off; the one other (the read-only Studio monitor's diagnostic) runs only
//    in Optimization Studio, where headless is off.
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const ROOT=process.env.GOAT_EA_ROOT||path.join(__dirname,'..');
const read=f=>fs.readFileSync(path.join(ROOT,f),'utf8').replace(/^﻿/,'').replace(/\r\n/g,'\n');
const main=read('GOAT V1.49.mq5'),activation=read('GOATEADeviceActivation.mqh');
let passed=0;const ok=()=>passed++;
function unit(text,signature){
 // The definition (a prototype ends in ';', a definition in a new line).
 const a=text.indexOf(signature+'\n');assert.ok(a>=0,'missing '+signature);assert.equal(text.indexOf(signature+'\n',a+1),-1,'one '+signature);
 let i=text.indexOf('{',a),depth=1,j=i+1;for(;depth&&j<text.length;j++){if(text[j]==='{')depth++;if(text[j]==='}')depth--;}
 return text.slice(i+1,j-1);
}
const js=t=>t.replace(/\/\/.*$/gm,'').replace(/\b(?:bool|int|long|string|datetime)\s+(?=\w+\s*=)/g,'let ').replace(/\((?:int|long)\)/g,'');
// Synthetic values only: no real code, link or account.
const CODE='QX7P-4KWM',CODE2='ZR3D-8NVB',LINK='https://portal.example.invalid/ea/connect',ACCOUNT='987654321',LOGIN=987650123;
const STATUS='GOAT prompt (headless): activation required: see the panel or the activation flow';

// ShowPrompt's head: FastSpeed's return (B57), the headless log, the headless return; nothing else runs before it.
const showBody=unit(main,'void ShowPrompt(string heading,string sub_heading,string sub_heading2,string text="")');
const cut=showBody.indexOf('if(GoatChartHeadless()) return;');assert.ok(cut>0,'ShowPrompt returns on a headless chart');
const showHead=showBody.slice(0,showBody.indexOf('\n',cut));
assert.deepEqual(js(showHead).split('\n').map(l=>l.trim()).filter(Boolean),
 ['if(FastSpeed_Flag) return;','if(GoatChartHeadless()) GoatHeadlessPrompt(heading);','if(GoatChartHeadless()) return;'],
 'ShowPrompt hands the heading alone to the log, then returns before any chart object');
ok();

function ea(headless){
 const logs=[],drawn=[],chart=[];
 const c={FastSpeed_Flag:false,GoatChartHeadless:()=>headless,g_GoatHeadlessPromptLast:'',
  Print:(...a)=>logs.push(a.map(String).join('')),Alert:(...a)=>logs.push('ALERT '+a.map(String).join('')),
  StringFind:(s,t,from=0)=>s.indexOf(t,from),Sleep:()=>{},ChartID:()=>7,
  ObjectDelete:(...a)=>chart.push(['ObjectDelete',...a]),ChartRedraw:()=>chart.push(['ChartRedraw']),
  TimeLocal:()=>1765000000,TimeGMT:()=>1765000000,TimeToString:()=>'12:34',TIME_MINUTES:2,
  g_GOATDeviceActivationExpiresAtMs:(1765000000+900)*1000,g_GOATDeviceActivationAccountId:ACCOUNT,__drawn:drawn};
 vm.createContext(c);
 vm.runInContext('function GoatHeadlessPrompt(heading){'+js(unit(main,'void GoatHeadlessPrompt(const string heading)'))+'}',c);
 vm.runInContext('function HidePrompt(){'+js(unit(main,'void HidePrompt()'))+'}',c);
 // Past the head ShowPrompt draws the card (B57's code, unchanged): recorded here as drawn.
 vm.runInContext('function ShowPrompt(heading,sub_heading,sub_heading2,text=""){'+js(showHead)+'\n__drawn.push([heading,sub_heading,sub_heading2,text]);}',c);
 vm.runInContext('function GOATDeviceActivationShowCode(user_code,verification_url){'+
  js(unit(activation,'void GOATDeviceActivationShowCode(const string user_code,const string verification_url)'))+'}',c);
 return {c,logs,drawn,chart};
}

// 1. The activation card.
{const e=ea(true);
 e.c.GOATDeviceActivationShowCode(CODE,LINK);
 e.c.g_GOATDeviceActivationExpiresAtMs+=600000;e.c.GOATDeviceActivationShowCode(CODE2,LINK);   // a renewed code: the same status, not logged again
 assert.deepEqual(e.logs,[STATUS],'headless: exactly the status line, once');
 const all=e.logs.join('\n');
 for(const secret of [CODE,CODE2,LINK,'portal.example.invalid','#ea-connect=','ea-connect',ACCOUNT,'Connection code','Approve MT5 account'])
  assert.ok(!all.includes(secret),'the log holds no '+secret);
 assert.deepEqual([e.drawn,e.chart],[[],[]],'headless: no card drawn and no chart object touched');
 ok();}
{const e=ea(false);
 e.c.GOATDeviceActivationShowCode(CODE,LINK);
 assert.deepEqual(e.logs,[],'switch off: nothing logged (B57)');
 assert.equal(e.drawn.length,1,'switch off: the card is drawn');
 const [heading,sub,sub2,text]=e.drawn[0];
 assert.equal(heading,'Connection code: '+CODE);assert.ok(sub.includes(ACCOUNT));assert.ok(sub2.includes('12:34'));
 assert.equal(text,LINK+'#ea-connect='+CODE,'switch off: the card carries the code and the filled link (B57)');
 assert.ok(e.chart.some(x=>x[0]==='ObjectDelete'),'switch off: HidePrompt clears the previous card first');
 ok();}

// 2. Any other headless prompt: its heading only, once per change; FastSpeed still returns first.
{const e=ea(true);
 e.c.ShowPrompt('GOAT is connected','MT5 account '+ACCOUNT+' is approved.','Trading starts on the next tick.','https://goatedge.ai/ea');
 e.c.ShowPrompt('GOAT is connected','MT5 account '+ACCOUNT+' is approved.','again','');
 e.c.ShowPrompt("This MT5 account isn't licensed for GOAT",'Add account '+ACCOUNT+' in your GOAT portal (EA tab).','Then approve the connection code GOAT shows next.','https://goatedge.ai');
 e.c.ShowPrompt('GOAT is connected','x','y','');
 assert.deepEqual(e.logs,['GOAT prompt (headless): GOAT is connected',"GOAT prompt (headless): This MT5 account isn't licensed for GOAT",
  'GOAT prompt (headless): GOAT is connected'],'the heading, once per change');
 const all=e.logs.join('\n');
 for(const secret of [ACCOUNT,'goatedge.ai','approve the connection code','Add account']) assert.ok(!all.includes(secret),'the log holds no '+secret);
 assert.deepEqual(e.drawn,[],'nothing drawn');
 e.c.FastSpeed_Flag=true;e.c.ShowPrompt('Optimization running...','','','');
 assert.equal(e.logs.length,3,'FastSpeed returns first (B57)');
 ok();}

// The compile closure (as scripts/test_b58_no_drift.cjs walks it) and a string-aware comment strip.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){
  const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(fs.existsSync(path.join(ROOT,inc)))todo.push(inc);}
 }
 return [...seen].sort();
}
function strip(t){
 let o='',i=0;const n=t.length;
 while(i<n){const ch=t[i];
  if(ch==='"'||ch==="'"){let j=i+1;while(j<n&&t[j]!==ch&&t[j]!=='\n'){if(t[j]==='\\')j++;j++;}o+=t.slice(i,j+1);i=j+1;continue;}
  if(ch==='/'&&t[i+1]==='/'){while(i<n&&t[i]!=='\n')i++;continue;}
  if(ch==='/'&&t[i+1]==='*'){const e=t.indexOf('*/',i+2),end=e<0?n:e+2;o+=t.slice(i,end).replace(/[^\n]/g,' ');i=end;continue;}
  o+=ch;i++;}
 return o;
}
// The same text with every string and char literal's contents blanked (same length): calls are found here, never inside a
// literal (MTTester.mqh writes source text that holds Print( in strings).
function codeOnly(t){
 let o='',i=0;const n=t.length;
 while(i<n){const ch=t[i];
  if(ch==='"'||ch==="'"){let j=i+1;while(j<n&&t[j]!==ch&&t[j]!=='\n'){if(t[j]==='\\')j++;j++;}o+=ch+'x'.repeat(Math.max(0,Math.min(j,n)-i-1))+(j<n?t[j]:'');i=j+1;continue;}
  o+=ch;i++;}
 return o;
}
function args(t,open){   // t[open]==='('
 let depth=0;
 for(let i=open;i<t.length;i++){const ch=t[i];
  if(ch==='"'||ch==="'"){i++;while(i<t.length&&t[i]!==ch){if(t[i]==='\\')i++;i++;}continue;}
  if(ch==='(')depth++;else if(ch===')'&&--depth===0)return t.slice(open+1,i);}
 throw new Error('unclosed call at '+open);
}
const lineOf=(t,k)=>t.slice(0,k).split('\n').length;
const files=closure();
assert.ok(files.includes('GOATEADeviceActivation.mqh')&&files.length>10,'the compile closure includes the activation file');

// 3. Every ShowPrompt heading is a literal but the activation card's.
{const odd=[];let calls=0;
 for(const f of files){const t=strip(read(f));
  for(const m of codeOnly(t).matchAll(/(^|[^\w.])ShowPrompt\s*\(/g)){
   const open=m.index+m[0].length-1;if(/void\s+$/.test(t.slice(Math.max(0,m.index-8),m.index+m[1].length)))continue;   // the definition
   calls++;const a=args(t,open);
   if(!/^\s*"(?:[^"\\\n]|\\.)*"\s*,/.test(a))odd.push([f,lineOf(t,open),a.split(',')[0].trim()]);}}
 assert.ok(calls>=40,'the closure\'s ShowPrompt calls are read ('+calls+')');
 assert.deepEqual(odd.map(([f,,h])=>[f,h]),[['GOATEADeviceActivation.mqh','"Connection code: "+user_code']],'one heading is not a literal: the activation card\'s');
 assert.ok(unit(activation,'void GOATDeviceActivationShowCode(const string user_code,const string verification_url)').includes('ShowPrompt("Connection code: "+user_code,'),
  'it is GOATDeviceActivationShowCode\'s, which section 1 runs');
 ok();}

// 4. No log call names the account; the state file's log lines take the headless name.
const HEADLESS_STATE_NAME='(GoatChartHeadless() ? "magic "+IntegerToString(MAGIC1)+" "+_Symbol : GoatStatePath())';
// Each account property's log segment, as B58 writes it: nothing on a headless chart (Codex 7475127227: no trade mode or
// trade permission either), B57's text with the switch off. The same list as scripts/test_b58_no_drift.cjs HEADLESS_SEGMENTS.
const HEADLESS_SEGMENTS=[
 '" (1 demo, 0 unknown, -1 not demo)",(GoatChartHeadless() ? "" : ": mode="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE)))',
 '(GoatChartHeadless() ? "" : " login="+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+" balance="+DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)+" allowed="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_ALLOWED)))',
 '(GoatChartHeadless() ? "" : " account="+AccountInfoString(ACCOUNT_CURRENCY))',
];
const blankSegments=a=>HEADLESS_SEGMENTS.reduce((s,h)=>s.split(h).join(h.startsWith('"')?'" (1 demo, 0 unknown, -1 not demo)",""':'""'),a);
// Any account property at all (AccountInfo*, ACCOUNT_*), and the named account values.
const FORBIDDEN=/\b(ACCOUNT_[A-Z_]+|AccountInfo(?:Integer|Double|String)|ACCOUNT_LOGIN|ACCOUNT_NAME|ACCOUNT_BALANCE|ACCOUNT_EQUITY|AccNum|login|g_GOATDeviceActivationAccountId|user_code|verification_url|GoatStatePath|GoatCidGuardClaimPath|GoatChildMagicSalt|GoatStateText|GoatStatusText)\b/;
// One log call names the login and is out of a headless chart's reach: the read-only Studio monitor's idle-worker diagnostic
// (GoatTimerBody, inside if(g_GoatStudioReadOnlyMonitor)). OnInit refuses Studio_ReadOnlyMonitor unless the chart runs as
// Optimization Studio (Operation_Batch), and GoatChartHeadless() is false there (scripts/test_b58_no_drift.cjs section 8).
const MONITOR_ONLY='"GOAT_STUDIO_IDLE_WORKER_DIAGNOSTIC build_id="+GOAT_BUILD_ID';
let MONITOR_BLOCK=null;
{const t=strip(main),timer=t.indexOf('void GoatTimerBody(void)\n'),g=t.indexOf('if(g_GoatStudioReadOnlyMonitor)',timer);
 assert.ok(timer>0&&g>timer,'GoatTimerBody gates the monitor block');
 const open=t.indexOf('{',g);let depth=0,close=open;for(;close<t.length;close++){if(t[close]==='{')depth++;else if(t[close]==='}'&&--depth===0)break;}
 MONITOR_BLOCK=[open,close];
 assert.ok(main.includes('   if(Studio_ReadOnlyMonitor && (Mode_Operation!=Operation_Batch || MQLInfoInteger(MQL_TESTER)))\n   {Print("Read-only Studio requires chart operation mode Optimization Studio");return INIT_PARAMETERS_INCORRECT;}'),
  'OnInit refuses the read-only monitor outside Optimization Studio');
 assert.ok(main.includes('   g_GoatStudioReadOnlyMonitor=Studio_ReadOnlyMonitor;\n'),'the flag is the input, set in OnInit');
 assert.ok(main.includes('   return Chart_Headless && Mode_Operation!=Operation_Dash && Mode_Operation!=Operation_Batch;\n'),'headless is off in Optimization Studio');
 ok();}
{const state=[],fields=[],hits=[],exempt=[];let calls=0;
 for(const f of files){const t=strip(read(f));
  for(const m of codeOnly(t).matchAll(/(^|[^\w.])(Print|PrintFormat|Alert)\s*\(/g)){
   const open=m.index+m[0].length-1;calls++;
   const a=args(t,open),bare=blankSegments(a.split(HEADLESS_STATE_NAME).join('"state"')),code=bare.replace(/"(?:[^"\\\n]|\\.)*"/g,'""');
   if(a.includes(HEADLESS_STATE_NAME))state.push(f+':'+lineOf(t,open));
   const segs=HEADLESS_SEGMENTS.filter(h=>a.includes(h)).length;if(segs)fields.push(f+':'+lineOf(t,open)+' x'+segs);
   if(!FORBIDDEN.test(code)&&!/ea-connect/.test(bare))continue;
   const where=f+':'+lineOf(t,open)+' ('+((code.match(FORBIDDEN)||['ea-connect'])[0])+')';
   if(f==='GOAT V1.49.mq5'&&a.trim().startsWith(MONITOR_ONLY)&&open>MONITOR_BLOCK[0]&&open<MONITOR_BLOCK[1])exempt.push(where);else hits.push(where);}}
 assert.deepEqual(hits,[],'no log call a headless chart can reach names an account detail or the link fragment');
 assert.equal(exempt.length,1,'the one monitor-only diagnostic: '+exempt.join(', '));
 assert.ok(calls>=200,'the closure\'s log calls are read ('+calls+')');
 assert.equal(state.length,4,'the state file\'s four log lines (flush ok, flush failed, unreadable, another version\'s) take the headless name: '+state.join(', '));
 assert.ok(state.every(s=>s.startsWith('GOAT V1.49.mq5:')),'all in the entrypoint');
 assert.deepEqual(fields.map(s=>s.replace(/:\d+ /,' ')),['GOAT V1.49.mq5 x1','GOAT V1.49.mq5 x2'],
  'two log calls carry account segments: the price-value fallback warning (currency) and the account-state line (mode, login, balance, permission): '+fields.join(', '));
 assert.ok(HEADLESS_SEGMENTS.slice(0,2).every(h=>unit(main,'bool GoatSingleAccountWatch()').includes(h)),'the account-state line is GoatSingleAccountWatch\'s');
 assert.ok(main.includes('Print("PriceValuePerPointPerLot WARNING: using final fallback 1.0 for sym=",_Symbol,\n               '+HEADLESS_SEGMENTS[2]+','),'the currency segment is the fallback warning\'s');
 ok();}
// The two full log records, run with synthetic account properties: headless, exactly the generic status; switch off, exactly
// what B57's own Print arguments give (the B57 form of each segment is put back and run in the same context).
{const B57=[['" (1 demo, 0 unknown, -1 not demo)",(GoatChartHeadless() ? "" : ": mode="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE)))',
             '" (1 demo, 0 unknown, -1 not demo): mode=",IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE))'],
            [HEADLESS_SEGMENTS[1],'" login=",IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))," balance=",DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)," allowed=",IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))'],
            [HEADLESS_SEGMENTS[2],'" account=",AccountInfoString(ACCOUNT_CURRENCY)']];
 const K={ACCOUNT_LOGIN:0,ACCOUNT_TRADE_MODE:32,ACCOUNT_TRADE_ALLOWED:33,ACCOUNT_BALANCE:37,ACCOUNT_CURRENCY:36,TERMINAL_CONNECTED:6};
 const PROPS={0:LOGIN,32:0,33:1};
 const c={...K,GoatChartHeadless:()=>true,IntegerToString:v=>String(Math.trunc(Number(v))),DoubleToString:(v,d)=>Number(v).toFixed(d),
  AccountInfoInteger:k=>PROPS[k],AccountInfoDouble:k=>(k===37?100250.5:0),AccountInfoString:k=>(k===36?'USD':''),TerminalInfoInteger:k=>(k===6?1:0),
  b51_state:1,b51_why:'',_Symbol:'EURGBP',tv:1,ts:0.00001};
 vm.createContext(c);
 const t=strip(main),rec=head=>{const k=t.indexOf(head);assert.ok(k>=0&&t.indexOf(head,k+1)<0,'one '+head);return args(t,k+'Print'.length);};
 const run=a=>vm.runInContext('['+a+"].join('')",c),b57=a=>run(B57.reduce((s,[h,b])=>s.split(h).join(b),a));
 const state=rec('Print("Single-trade engine: account state "'),fallback=rec('Print("PriceValuePerPointPerLot WARNING');
 assert.equal(run(state),'Single-trade engine: account state 1 (1 demo, 0 unknown, -1 not demo) connected=1 ','headless: the state, its meaning, the connection and the reason; no account property');
 assert.equal(run(fallback),'PriceValuePerPointPerLot WARNING: using final fallback 1.0 for sym=EURGBP tickValue=1.000000 tickSize=0.000010','headless: the fallback warning without the deposit currency');
 for(const s of [run(state),run(fallback)])assert.ok(!new RegExp('mode=|allowed=|login|balance|account=|USD|'+LOGIN+'|100250').test(s),'no account property in a headless record: '+s);
 c.GoatChartHeadless=()=>false;
 assert.equal(run(state),'Single-trade engine: account state 1 (1 demo, 0 unknown, -1 not demo): mode=0 login='+LOGIN+' balance=100250.50 allowed=1 connected=1 ','switch off: B57\'s record');
 assert.equal(run(state),b57(state),'switch off: byte for byte what B57\'s Print arguments give');
 assert.equal(run(fallback),'PriceValuePerPointPerLot WARNING: using final fallback 1.0 for sym=EURGBP account=USD tickValue=1.000000 tickSize=0.000010','switch off: B57\'s warning');
 assert.equal(run(fallback),b57(fallback),'switch off: byte for byte what B57\'s Print arguments give');
 ok();}
{const c={GoatChartHeadless:()=>true,IntegerToString:v=>String(Math.trunc(Number(v))),AccountInfoInteger:()=>LOGIN,ACCOUNT_LOGIN:0,MAGIC1:4242,_Symbol:'EURUSD'};
 vm.createContext(c);
 vm.runInContext('function GoatStatePath(){'+js(unit(main,'string GoatStatePath()'))+'}',c);
 const name=()=>vm.runInContext(HEADLESS_STATE_NAME,c);
 assert.equal(name(),'magic 4242 EURUSD','headless: the file by magic and symbol, no login');
 c.GoatChartHeadless=()=>false;
 assert.equal(name(),'GOAT\\State\\'+LOGIN+'\\4242_EURUSD.txt','switch off: B57\'s path');
 ok();}

console.log('headless_status_only: '+passed+' checks passed (activation card: the status line only; other prompts: the heading; '+
 'one non-literal heading, diverted; no reachable log call names an account; four state log lines name magic and symbol and '+
 'the account-state line and the price-value fallback warning carry no account property when headless, run as full records)');
