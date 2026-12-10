// B58 no-drift guard. B58 = B57 (the forward candidate V1.49-BETA17-57, compiled from claude-pc/b57-line 63b7876c, the compile
// receipt's source_head; its source hashes are committed in candidate-builds/beta17-B57/identity.json) plus reviewed, marked
// items, each in its own PR. The first item is account-rows (goatai docs/preregs/loser-backcast-20261203.md section 8, storage
// item 6: "A capture option that skips account.csv is an item for the next EA build, with byte-identity tests on deals.csv and
// marks.csv and the shared ordinal kept"): the sinput Sequence_Export_Account_Rows (default true, B57's behaviour) set false
// writes account.csv's header only, so a long hold-up capture is not stopped by the 512 MiB bound (GoatTraceWritten) on its
// account rows. Against B57:
// - every file of B57's compile closure outside CHANGED is byte-identical to B57;
// - in the CHANGED files, every line added or replaced since B57 carries the marker "B58" or sits inside a
//   "// B58:begin <item>" ... "// B58:end <item>" block, so nothing changes unmarked; pure deletions are refused, and every
//   B57 line removed inside a changed hunk is listed verbatim in REMOVED;
// - the compile closure gains no file (ADDED is empty);
// - the B58 assembly (Claude-Mac goatai#2943 7482523868, B57's pattern) replaces B57's two identity defines with B58's:
//   the build ID line is the one unmarked change (it names no marker), each B58 line appears once, B57's are in REMOVED;
// - the controller's v149 input contract is B57's: the new sinput is declared beside the other Sequence_Export_* inputs in
//   GOAT_SequencePackage.mqh, outside the contract header, so inputs.json and the header pin are B57's; the item moves the
//   entrypoint's hash (RunAndStoreSet names the input), so main_sha256 is re-pinned;
// - account-rows: its own shape (section 5 below).
// The second item is chart-reads (GOAT-EA#394; Claude-Mac goatai#2943 7469552948 item 1, 7469700707): the CID guard's
// chart walk (GoatCidGuardLiveCharts) and the direction guard's owner check (GuardOwnerAlive) asked another chart for
// CHART_EXPERT_NAME with ChartGetString, which waits on the terminal's main thread (the 09 stop of 2026-12-06 on MT5 6380;
// T2 probe 12-07, the exact chain). A chart now shows that it is live through its own temporary GV GOAT.LIVE.<chart id>,
// stamped with TimeGMT() at most once a second; a GV get or set does not wait (T2 probe passes 2 and 3). Its behaviour is
// scripts/test_cid_guard.cjs section 14 (with scripts/test_cid_guard_mutations.cjs); its shape is section 7 below.
// The third item is headless (Claude-Mac goatai#2943 7470056613, (B) the headless live switch): the sinput Chart_Headless
// (default false, B57's behaviour), appended last, turns off everything a trading chart draws or asks (panel, news list,
// lines, arrows, prompts, dashboard status events), so no main-thread-waiting chart call is reachable from a trading root
// (scripts/test_no_chart_queue_reads.cjs with the headless guards). Trading is unchanged; its shape is section 8 below.
// The fourth item is warm (GOAT-EA#396 PR 3; Claude-Mac goatai#2943 7475662419): on a live headless chart OnInit copies every
// indicator handle the roots read once, so the first copy's wait for an unbuilt series lands in OnInit, not in OnTick or
// OnTimer; a handle still without data after 30 s is cold (its slot holds INVALID_HANDLE, Codex 7476340361) until
// BarsCalculated, asked once a second in the timer body, shows data. Never in the tester, never with the switch off. Its behaviour is
// scripts/test_b58_warm.cjs; its shape is section 9.
// VISIBILITY, NOT NEUTRALITY: this guard proves that every B58 change is marked, listed and reviewable. With the switch at its
// default every output byte is B57's (scripts/test_b58_account_rows.cjs runs the changed functions both ways against B57's;
// headless at its default false runs every B57 statement: each guard adds a false first term or an early return);
// with it off only account.csv's rows, two completion.csv footers and two manifest sampling keys differ. The native parity
// (deals.csv and marks.csv byte-identical, switch on vs off, on one T3 window) is owed on the first B58 EX5
// (docs/b58/ACCOUNT_ROWS_PARITY.md).
'use strict';
const path=require('node:path'),crypto=require('node:crypto'),fs=require('node:fs'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=path.join(__dirname,'..'),B57_SOURCE='63b7876c2f28c2ee0543aaa730b0088c94ed802f';
// candidate-builds/beta17-B57 was committed after the compile (748d2bd, the candidate folder and pinned row).
const B57_IDENTITY_COMMIT='748d2bd807392008a71204d7aea0d7fcb75ab213';
// Each item PR adds the files it changes, so the review sees the list grow. account-rows: the sinput (package), the capture
// (export), the managed-launch readback (setting compare), the child audit, and RunAndStoreSet naming it (entrypoint).
// chart-reads: the entrypoint (the stamps, the CID walk) and the direction guard (the owner check). headless: the entrypoint,
// the managed-launch readback and the child audit (already listed). warm: the entrypoint only.
const CHANGED=['GOAT V1.49.mq5','GOATPortfolioChildAudit.mqh','GOATStudioSettingCompare.mqh','GOAT_SequenceExport.mqh','GOAT_SequencePackage.mqh','GOAT_DirectionGuard.mqh'];
const ADDED=[];
// headless: the B57 statements that now draw through GoatHLineCreate/GoatVLineCreate or run only with the switch off.
const HEADLESS_REMOVED=[
 "HLineCreate(0,Desc_lvl,0,Level_New,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0);",
 "HLineCreate(0,Desc_lvl,0,Level_New,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0);",
 "HLineCreate(0,Desc_lvl,0,Level_New,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0);",
 "HLineCreate(0,Desc+\" CumulativePrice\",0,Level_Entry,clrAqua,STYLE_DASHDOT,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" LockLine\",0,Level_Lock,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_SOLID,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" LockLine\",0,Level_Lock,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_SOLID,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" LockLine\",0,Level_Lock,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_SOLID,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" TPLine\",0,Level_TP,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASH,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" TPLine\",0,Level_TP,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASH,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" SLLine\",0,Level_SL,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASHDOT,1,false,false,false,0);",
 "HLineCreate(0,Desc+\" SLLine\",0,Level_SL,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASHDOT,1,false,false,false,0);",
 "else {if(ObjectFind(0,Desc+\" TPLine\")>=0) HLineDelete(0,Desc+\" TPLine\");}",
 "else {if(ObjectFind(0,Desc+\" SLLine\")>=0) HLineDelete(0,Desc+\" SLLine\");}",
 "HLineCreate(0,b50_desc,0,price,(s.dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DOT,1,true,false,false,0);",
 "if(!FastSpeed_Flag && DrawVLines)// && MQLInfoInteger(MQL_VISUAL_MODE))",
 "if(!FastSpeed_Flag && DrawVLines)// && MQLInfoInteger(MQL_VISUAL_MODE))",
 "if(!FastSpeed_Flag && DrawVLines && InActive && !(stm_cur.hour==0&&stm_cur.min<=15) && !(stm_cur.hour==23&&stm_cur.min>=45)) // MQLInfoInteger(MQL_VISUAL_MODE)",
 "if(ArrowDraw){",
 "if(ArrowDraw){",
 "if((!Traded||Mode_Operation==Operation_Standard) && Level_TSL!=0) HLineCreate(0,Desc+\" TSL_Level\",0,Level_TSL,(dir==OP_BUY)?clrBlue:C'225,68,29',STYLE_DASHDOT,1,false,false,false,0);",
 "VLineCreate(0,Key+\"_STOPOUT_BIAS_\"+side+\"_\"+TimeToString(TimeCurrent(),TIME_DATE)+\" \"+TimeToString(TimeCurrent(),TIME_MINUTES),0,iTime(NULL,Period(),0),clrOrangeRed,STYLE_DASH,2,false,false,false,0);",
 "if(!FastSpeed_Flag) VLineCreate(0,Key+\"_STOPOUT_\"+TimeToString(TimeCurrent(),TIME_DATE)+\" \"+TimeToString(TimeCurrent(),TIME_MINUTES),0,iTime(NULL,Period(),0),clrDarkOrange,STYLE_SOLID,3,false,false,false,0);",
 // Status only (Claude-Mac goatai#2943 7473989594): the state file's log lines name it by path (GOAT\State\<login>\...),
 // so on a headless chart they name it by magic and symbol instead (HEADLESS_STATE_NAME); with the switch off, B57's path.
 'if(g_GoatStateFailed) Print("GOAT state: ",GoatStatePath()," written again; adds resume unless the chart is manage-only");',
 'if(!g_GoatStateFailed) Alert("GOAT state file not written ("+GoatStatePath()+", error "+IntegerToString(g_GoatStateWriteError)+"). Adds are frozen until a write succeeds; closes, stops and MLPS continue.");',
 'if(!GoatSetupRead(GoatStatePath(),body)) {Print("GOAT state: ",GoatStatePath()," unreadable; ignored (B49a behaviour)"); return false;}',
 'Print("GOAT state: ",GoatStatePath()," is another version, login, magic or symbol\'s; ignored (B49a behaviour)");',
 // No account property in a log line on a headless chart (Codex 7475127227): the single-trade engine's account-state line
 // keeps its state, its connection and its reason but leaves out the trade mode, login, balance and trade permission, and the
 // price-value fallback warning leaves out the deposit currency (HEADLESS_SEGMENTS).
 'Print("Single-trade engine: account state ",IntegerToString(b51_state)," (1 demo, 0 unknown, -1 not demo): mode=",IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE)),',
 '" login=",IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))," balance=",DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)," allowed=",IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_ALLOWED)),',
 '" account=",AccountInfoString(ACCOUNT_CURRENCY),',
];
// The state file's log name on a headless chart: no account number (the path holds the login).
const HEADLESS_STATE_NAME='(GoatChartHeadless() ? "magic "+IntegerToString(MAGIC1)+" "+_Symbol : GoatStatePath())';
// Each account property's log segment on a headless chart: [B58's form, B57's Print arguments]. Headless prints none of it;
// with the switch off, Print joins B58's one argument into exactly B57's text.
const HEADLESS_SEGMENTS=[
 ['" (1 demo, 0 unknown, -1 not demo)",(GoatChartHeadless() ? "" : ": mode="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE)))',
  '" (1 demo, 0 unknown, -1 not demo): mode=",IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_MODE))'],
 ['(GoatChartHeadless() ? "" : " login="+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+" balance="+DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)+" allowed="+IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_ALLOWED)))',
  '" login=",IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))," balance=",DoubleToString(AccountInfoDouble(ACCOUNT_BALANCE),2)," allowed=",IntegerToString(AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))'],
 ['(GoatChartHeadless() ? "" : " account="+AccountInfoString(ACCOUNT_CURRENCY))',
  '" account=",AccountInfoString(ACCOUNT_CURRENCY)'],
];
// Every B57 line a changed hunk removes, verbatim (trimmed), per file.
const REMOVED={
 // account-rows: the manifest's sampling block closed on this line; it now closes on the next (marked) line.
 'GOAT_SequenceExport.mqh':[
  '",\\"intervalMillisecondsAfterChange\\":"+(string)(GOAT_TRACE_MARKS_COARSE_SECONDS*1000) : "")+"},"+',
 ],
 // chart-reads: the CID walk's read of another chart (now its liveness stamp, on the marked line).
 'GOAT V1.49.mq5':[
  'if(ChartGetString(cidg_c,CHART_EXPERT_NAME)=="") continue;',
  // the B58 assembly: B57's two identity defines (B58's replace them; IDENTITY_LINES below).
  '#define   GOAT_BUILD_ID "V1.49-BETA17-57"','#define   GOAT_BUILD_MARKER "B57"',
  // headless: each B57 line now drawing through a wrapper or behind the switch (section 8 maps each to its marked line).
  ...HEADLESS_REMOVED,
 ],
};
// The B58 assembly: B58's build ID and marker replace B57's; the build ID line is the one unmarked change, each B58 line once.
const IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-58"','#define   GOAT_BUILD_MARKER "B58"'];
const B57_IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-57"','#define   GOAT_BUILD_MARKER "B57"'];
// B60 line (goatai docs/preregs/loser-backcast-20261203.md section 15 entry 7: marks-interval): this guard now proves B58's own
// tree, read from its compiled commit (claude-pc/b57-line d237c16c, the compile receipt's source_head, whose sources hash to
// candidate-builds/beta17-B58/identity.json), and that the working tree descends from it, as test_b57_no_drift.cjs proves
// B57's. scripts/test_b60_no_drift.cjs proves the working tree against B58, so the chain ... -> B57 -> B58 -> tree is checked.
const B58_TREE='d237c16c519af973a723c3211ea0cf27cbc25def';
const read=f=>checkedOut(f,git(['show',B58_TREE+':'+f]));
const sha=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const git=args=>execFileSync('git',args,{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']});
// .mq5/.mqh check out as CRLF (.gitattributes), so a blob hashes as the tree would.
const checkedOut=(name,data)=>/\.mq[5h]$/.test(name)?Buffer.from(data.toString('utf8').replace(/\r\n/g,'\n').replace(/\n/g,'\r\n'),'utf8'):data;
const bom=text=>text.replace(/^﻿/,'');
git(['merge-base','--is-ancestor',B57_SOURCE,'HEAD']);   // throws unless the working tree descends from B57
git(['merge-base','--is-ancestor',B57_IDENTITY_COMMIT,'HEAD']);
git(['merge-base','--is-ancestor',B58_TREE,'HEAD']);   // B60 line: throws unless the working tree descends from B58's compiled commit
const b57=JSON.parse(bom(git(['show',B57_IDENTITY_COMMIT+':candidate-builds/beta17-B57/identity.json']).toString('utf8')));
let checks=0;

// 1. The baseline really is B57: the compiled commit's blobs (checked out as the tree would be) hash to B57's identity, the
// compile receipt names that commit, and the tree keeps the identity file unchanged.
for(const [f,h] of Object.entries(b57.sources)) assert.equal(sha(checkedOut(f,git(['show',B57_SOURCE+':'+f]))),h,'B57 source '+B57_SOURCE.slice(0,8)+' is the identity of '+f);
assert.equal(b57.build_id+' '+b57.build_marker,'V1.49-BETA17-57 B57');
assert.equal(JSON.parse(bom(read('candidate-builds/beta17-B57/compile-receipt.json').toString('utf8'))).source_head,B57_SOURCE,'B57 was compiled from '+B57_SOURCE.slice(0,8));
assert.deepEqual(JSON.parse(bom(read('candidate-builds/beta17-B57/identity.json').toString('utf8'))),b57,'B57\'s identity file is unchanged');
checks++;

// 2. The compile closure: B57's files plus ADDED, nothing else.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){
  const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).toString('utf8').replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(fs.existsSync(path.join(ROOT,inc)))todo.push(inc);}
 }
 return [...seen].sort();
}
const b57Mql=Object.keys(b57.sources).filter(f=>/\.mq[5h]$/.test(f)).sort();
assert.deepEqual(closure(),[...b57Mql,...ADDED].sort(),'the compile closure is B57\'s plus ADDED');
checks++;

// 3. Outside CHANGED, every B57 source is byte-identical; every CHANGED file did change and keeps BOM + CRLF.
for(const [f,h] of Object.entries(b57.sources)) if(!CHANGED.includes(f)) assert.equal(sha(read(f)),h,'unchanged since B57: '+f);
for(const f of CHANGED){
 assert.ok(f in b57.sources,'CHANGED lists only B57 sources: '+f);
 assert.notEqual(sha(read(f)),b57.sources[f],'CHANGED lists only files that changed: '+f);
 const buf=read(f);assert.deepEqual([...buf.subarray(0,3)],[0xef,0xbb,0xbf],f+': UTF-8 with BOM');
 assert.ok(!/(^|[^\r])\n/.test(buf.toString('utf8')),f+': CRLF only');
}
checks++;

// 4. Every changed line is marked; the identity lines are B57's.
function markedBlocks(lines){
 const inBlock=new Array(lines.length).fill(false);let open=null;
 lines.forEach((line,i)=>{
  const begin=line.match(/\/\/ B58:begin (\S+)/),end=line.match(/\/\/ B58:end (\S+)/);
  if(begin){assert.equal(open,null,'nested B58 block at line '+(i+1));open=begin[1];}
  if(open!==null)inBlock[i]=true;
  if(end){assert.equal(end[1],open,'B58:end '+end[1]+' closes '+open+' at line '+(i+1));open=null;}
 });
 assert.equal(open,null,'unclosed B58 block '+open);
 return inBlock;
}
const addedLines={},addedAt={};   // per CHANGED file: the added lines' text, and their 0-based indexes in the tree
for(const f of CHANGED){
 const lines=bom(read(f).toString('utf8')).split(/\r\n/);
 const inBlock=markedBlocks(lines);
 const diff=git(['diff','--no-color','--no-ext-diff','-U0',B57_SOURCE,B58_TREE,'--',f]).toString('utf8').split('\n');
 let newLine=0,hunk=null;const hunks=[],removedLines=[];
 for(const line of diff){
  const h=line.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@/);
  if(h){hunk={added:[],removed:0};hunks.push(hunk);newLine=Number(h[1]);continue;}
  if(!hunk||line.startsWith('+++')||line.startsWith('---'))continue;
  if(line.startsWith('+')){hunk.added.push(newLine);newLine++;}
  else if(line.startsWith('-')){hunk.removed++;removedLines.push(line.slice(1).replace(/\r$/,'').trim());}
 }
 assert.ok(hunks.length>0,f+' differs from B57');
 addedLines[f]=[];addedAt[f]=[];
 for(const {added,removed} of hunks){
  assert.ok(added.length>0,f+': a pure deletion of '+removed+' B57 line(s) is unmarked');
  for(const n of added){const text=lines[n-1];addedLines[f].push(text);addedAt[f].push(n-1);assert.ok(/B58/.test(text)||inBlock[n-1]||(f==='GOAT V1.49.mq5'&&IDENTITY_LINES.includes(text)),f+':'+n+' changed since B57 without a B58 marker: '+text.trim());}
 }
 assert.deepEqual([...removedLines].sort(),[...(REMOVED[f]||[])].sort(),f+': the B57 lines removed are exactly REMOVED');
}
for(const f of Object.keys(REMOVED)) assert.ok(CHANGED.includes(f),'REMOVED names only CHANGED files: '+f);
{const main=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 for(const l of IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,1,'B58\'s identity line, once: '+l);
 for(const l of B57_IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,0,'B57\'s identity line is gone: '+l);
 assert.equal(main.filter(l=>/^#define\s+GOAT_BUILD_(ID|MARKER)\b/.test(l)).length,2,'one build ID and one marker define');}
checks++;

// 5. account-rows.
{const lines=f=>bom(read(f).toString('utf8')).split('\r\n');
 const code=l=>l.replace(/\/\/.*$/,'');
 const blocks=(ls,item)=>{const out=[];ls.forEach((l,i)=>{if(l.trim()==='// B58:begin '+item)out.push([i]);if(l.trim()==='// B58:end '+item)out.at(-1).push(i);});return out;};
 const uses=(ls,name)=>ls.map((l,i)=>[i,code(l)]).filter(([,c])=>new RegExp('\\b'+name+'\\b').test(c));
 // 5a. The sinput: one declaration, default true (B57's behaviour), in its block right after Sequence_Export_Model, the last
 // of the other Sequence_Export_* inputs; nothing else in the package file changes.
 {const ls=lines('GOAT_SequencePackage.mqh'),bs=blocks(ls,'account-rows');
  assert.equal(bs.length,1,'one account-rows block in GOAT_SequencePackage.mqh');
  const [a,b]=bs[0];
  assert.equal(ls[a-1],'sinput int Sequence_Export_Model=4;','the block follows Sequence_Export_Model, the last Sequence_Export_* input');
  assert.deepEqual(ls.slice(a,b+1).filter(l=>!/^\s*\/\//.test(l)),['sinput bool Sequence_Export_Account_Rows=true;'],'the block declares only the sinput, default true, with no trailing comment (MT5 shows that as its label)');
  assert.equal(ls.filter(l=>/^\s*(sinput|input)\b/.test(l)&&/Sequence_Export_Account_Rows/.test(l)).length,1,'declared once');
  assert.deepEqual(addedLines['GOAT_SequencePackage.mqh'],ls.slice(a,b+1),'the block is the only change');}
 // 5b. The capture: the counter is declared in a block; GoatTraceMarks skips the account row only through the marked line
 // just before the account write, advancing the ordinal and the row count as that write does (one ++g_trace_ordinal, one
 // g_trace_rows++ in GoatTraceWritten) and returning; the header, the byte bound and the downsample constants are B57's.
 {const ls=lines('GOAT_SequenceExport.mqh'),bs=blocks(ls,'account-rows');
  assert.equal(bs.length,3,'three account-rows blocks in GOAT_SequenceExport.mqh: the counter, the skip, the completion footers');
  assert.deepEqual(ls.slice(bs[0][0],bs[0][1]+1).filter(l=>!/^\s*\/\//.test(l)),['ulong g_trace_account_rows_omitted=0;'],'the counter block');
  const skip='   if(!Sequence_Export_Account_Rows) {++g_trace_ordinal;g_trace_rows++;g_trace_account_rows_omitted++;return;}';
  assert.deepEqual(ls.slice(bs[1][0],bs[1][1]+1).filter(l=>!/^\s*\/\//.test(l)),[skip],'the skip block holds only the skip');
  assert.ok(ls[bs[1][1]+1].startsWith('   GoatTraceWritten(FileWrite(g_trace_files[5],++g_trace_ordinal,stamp,'),'the skip sits right before the account write');
  assert.ok(ls[bs[1][0]-1].includes('GoatTraceFail("final native account cash/mark reconciliation residual");'),'the reconciliation check still runs before the skip');
  const marks=ls.findIndex(l=>l==='void GoatTraceMarks(const string reason)'),next=ls.findIndex((l,i)=>i>marks&&/^void /.test(l));
  assert.ok(marks>0&&bs[1][0]>marks&&bs[1][1]<next,'the skip is in GoatTraceMarks');
  assert.equal(ls[bs[1][1]+4],'  }','the account write is GoatTraceMarks\' last statement: nothing after it is skipped');
  assert.equal(ls.filter(l=>/\bFileWrite\(g_trace_files\[5\]/.test(code(l))).length,2,'account.csv: the header and the row writes, both B57\'s');
  assert.ok(ls.some(l=>l==='   GoatTraceWritten(FileWrite(g_trace_files[5],"ordinal","server_time_msc","quote_server_time_msc","reason","balance","equity","margin","positions","orders","ledger_realized","ledger_floating","balance_residual","equity_residual"));'),
   'the account header is written in both modes');
  assert.deepEqual(uses(ls,'g_trace_account_rows_omitted').map(([i])=>i).filter(i=>!bs.some(([a,b])=>i>=a&&i<=b)).map(i=>ls[i].trim()),
   ['(Sequence_Export_Account_Rows ? "" : ",\\"accountRows\\":\\"omitted\\",\\"accountRowsOmitted\\":"+(string)g_trace_account_rows_omitted)+"},"+ // B58 account-rows'],
   'outside the blocks the counter is only read, by the manifest line');
  assert.equal(ls.filter(l=>/g_trace_account_rows_omitted\+\+/.test(code(l))).length,1,'the skip is the only increment');
  assert.equal(uses(ls,'Sequence_Export_Account_Rows').length,3,'the switch is read three times: the skip, the completion footers, the manifest');
  assert.equal(ls.filter(l=>l==='   if(g_trace_bytes>536870912) {GoatTraceFail("512 MiB capture resource limit exceeded");g_trace_enabled=false;}').length,1,'the 512 MiB bound is B57\'s');
  assert.ok(ls.includes('#define GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS 1000000')&&ls.includes('#define GOAT_TRACE_MARKS_COARSE_SECONDS  300'),'the downsample constants are B57\'s');
  // 5c. completion.csv: the two footers only with the switch off, after marks_interval_changed_at.
  assert.deepEqual(ls.slice(bs[2][0],bs[2][1]+1).filter(l=>!/^\s*\/\//.test(l)).map(l=>l.trim()),
   ['if(!Sequence_Export_Account_Rows)','{','GOAT_SEQ_FOOTER("account_rows","omitted")','GOAT_SEQ_FOOTER("account_rows_omitted",g_trace_account_rows_omitted)','}'],'the footers are written only with the switch off');
  assert.equal(ls[bs[2][0]-1].trim(),'GOAT_SEQ_FOOTER("marks_interval_changed_at",g_trace_marks_changed_at)','after marks_interval_changed_at');
  // 5d. manifest.json: the sampling block gains its two keys only with the switch off, and closes as before.
  const m=ls.findIndex(l=>l.includes('(Sequence_Export_Account_Rows ? "" : '));
  assert.equal(ls[m-1].trim(),'",\\"intervalMillisecondsAfterChange\\":"+(string)(GOAT_TRACE_MARKS_COARSE_SECONDS*1000) : "")+ // B58 account-rows: the sampling block closes on the next line');
  assert.equal(ls[m+1].trim(),'"\\"exports\\":{\\"csv\\":"+(csv==""?"null":csv)+",\\"set\\":"+(set==""?"null":set)+"},\\"sourceInputs\\":"+(source==""?"null":source)+');
  assert.deepEqual(addedAt['GOAT_SequenceExport.mqh'].filter(i=>!bs.some(([a,b])=>i>=a&&i<=b)),[m-1,m],'outside its blocks the item changes the two manifest lines only');
  assert.deepEqual(addedAt['GOAT_SequenceExport.mqh'].filter(i=>bs.some(([a,b])=>i>=a&&i<=b)),bs.flatMap(([a,b])=>Array.from({length:b-a+1},(_,k)=>a+k)),'and adds its three blocks whole');}
 // 5e. The managed-launch readback (GoatStudioFixedInternal): an observed Sequence_Export_Account_Rows the wanted INI does
 // not carry is accepted only at its default, never false.
 {const ls=lines('GOATStudioSettingCompare.mqh');
  const hit=ls.filter(l=>/Sequence_Export_Account_Rows/.test(l));
  assert.deepEqual(hit.map(l=>code(l).trim()),['if(identity=="[TesterInputs]|Sequence_Export_Account_Rows") return value=="true" || value=="1";'],'accepted at true (or 1) only');
  const fixed=ls.findIndex(l=>l==='bool GoatStudioFixedInternal(const string identity,const string value)'),config=ls.findIndex(l=>l==='bool GoatStudioConfigOnly(const string identity,const string value)');
  assert.ok(ls.indexOf(hit[0])>fixed&&ls.indexOf(hit[0])<config,'in GoatStudioFixedInternal');
  assert.deepEqual(addedLines['GOATStudioSettingCompare.mqh'].filter(l=>!/B58 headless/.test(l)),hit,'the one line is account-rows\' only change (headless: section 8)');}
 // 5f. The child audit: a child that carries the input while the SET does not must hold true, as for the other
 // Sequence_Export_* (B44's declared list, unchanged).
 {const ls=lines('GOATPortfolioChildAudit.mqh'),bs=blocks(ls,'account-rows');
  assert.equal(bs.length,1,'one account-rows block in the child audit');
  const body=ls.slice(bs[0][0],bs[0][1]+1).map(l=>code(l).trim()).filter(Boolean);
  assert.ok(body.includes('{if(!GoatChildAuditAdd(names,values,"Sequence_Export_Account_Rows","true")) return false;b58_found=true;}'),'the default it must hold is true');
  assert.equal(ls[bs[0][0]-1].trim(),'// B55:end b55-audit','after B55\'s rule');
  assert.equal(ls[bs[0][1]+1].trim(),'// B58:begin headless','before the headless block, which ends before the comparison (section 8)');
  assert.ok(ls.includes('   string declared_names[7]={"Sequence_Export_Enabled","Sequence_Export_Id","Sequence_Export_Start","Sequence_Export_End","Sequence_Export_Model","GOAT_FitnessRunNonce","BlindExport"};'),'B44\'s declared list is unchanged');
  const hb=blocks(ls,'headless');
  assert.deepEqual(addedLines['GOATPortfolioChildAudit.mqh'].filter((l,k)=>!hb.some(([a,b])=>addedAt['GOATPortfolioChildAudit.mqh'][k]>=a&&addedAt['GOATPortfolioChildAudit.mqh'][k]<=b)),
   ls.slice(bs[0][0],bs[0][1]+1),'the block is account-rows\' only change (headless: section 8)');}
 // 5g. RunAndStoreSet names the input at true for every export, after the capture's Sequence_Export_* lines, so an export
 // never runs at a false the terminal kept from a hold-up capture (MT5 runs an omitted input at its last value, GOAT-EA#250).
 {const ls=lines('GOAT V1.49.mq5');
  const hit=ls.map((l,i)=>[i,l]).filter(([,l])=>/Sequence_Export_Account_Rows/.test(l));
  assert.equal(hit.length,1,'the entrypoint names the input once');
  const [i,l]=hit[0];
  assert.equal(code(l).trim(),'mode="Sequence_Export_Account_Rows=true\\n"+mode;','at true');
  assert.equal(ls[i-1].trim(),'"\\nSequence_Export_Model="+strT.Model+"\\n"+mode;','after the capture\'s Sequence_Export_* lines');
  assert.equal(ls[i+1].trim(),'string exports[];','before the tester start');
  const run=ls.findIndex(x=>/^int RunAndStoreSet\(/.test(x));
  assert.ok(run>0&&i>run&&i<ls.findIndex((x,j)=>j>run&&/^\s*if\(!StartTester\(rowInd,mode,reportMode,startAttempts\)\)/.test(x)),'in RunAndStoreSet, before StartTester');
  const crA=ls.indexOf('// B58:begin chart-reads'),crB=ls.indexOf('// B58:end chart-reads');   // B58 chart-reads: section 7
  const hlA=ls.indexOf('// B58:begin headless'),hlB=ls.indexOf('// B58:end headless');   // B58 headless: section 8
  const wmA=ls.indexOf('// B58:begin warm'),wmB=ls.indexOf('// B58:end warm');   // B58 warm: section 9
  assert.deepEqual(addedAt['GOAT V1.49.mq5'].filter(j=>!(j>=crA&&j<=crB)&&!(j>=hlA&&j<=hlB)&&!(j>=wmA&&j<=wmB)&&!/B58 (chart-reads|headless|warm)/.test(ls[j])&&!IDENTITY_LINES.includes(ls[j])).map(j=>ls[j]),[l],'the one line is account-rows\' only change to the entrypoint');}
 checks++;}

// 6. The input contract is B57's: no contract input added or changed, and the pins match the header and entrypoint. The
// item moves the entrypoint's hash, so main_sha256 is re-pinned; every other field of dependencies.json is B57's.
const deps=JSON.parse(bom(read('controller/contracts/v149/dependencies.json').toString('utf8')));
assert.equal(deps.header_sha256,sha(read('GOAT_Inputs_Definitions.mqh')),'dependencies.json pins this header');
assert.equal(deps.main_sha256,sha(read('GOAT V1.49.mq5')),'dependencies.json pins this entrypoint');
assert.deepEqual({...deps,main_sha256:null},{...JSON.parse(bom(git(['show',B57_SOURCE+':controller/contracts/v149/dependencies.json']).toString('utf8'))),main_sha256:null},
 'dependencies.json is B57\'s but for the entrypoint pin');
assert.deepEqual(JSON.parse(bom(read('controller/contracts/v149/inputs.json').toString('utf8'))),
 JSON.parse(bom(git(['show',B57_SOURCE+':controller/contracts/v149/inputs.json']).toString('utf8'))),'inputs.json is B57\'s');
checks++;

// 7. chart-reads. Every changed line is marked (section 4); here, what changed. The entrypoint gains one block (two defines,
// four functions) right before the CID guard's live-chart walk and before the direction guard's include, plus four marked
// lines: the walk reads the stamp, the evaluation and the timer heartbeat stamp this chart, OnDeinit clears it. The direction
// guard's owner check reads no chart under GOAT_LIVE_STAMPS (an open owner chart whose token matches is alive, never reclaimed
// on a stamp: Claude-Mac goatai#2943 7470482212) and keeps the B57 read for GOAT V1.47/V1.48, which include it without the
// stamps.
{const lines=f=>bom(read(f).toString('utf8')).split('\r\n');
 const ls=lines('GOAT V1.49.mq5'),a=ls.indexOf('// B58:begin chart-reads'),b=ls.indexOf('// B58:end chart-reads');
 assert.ok(a>0&&b>a&&ls.indexOf('// B58:begin chart-reads',a+1)<0,'one chart-reads block in the entrypoint');
 assert.equal(ls[b+1],"// The truncated ids (as CID records store them) of this terminal's open charts that run an EA.",'right before the live-chart walk');
 assert.ok(ls.findIndex(l=>/^#include "GOAT_DirectionGuard\.mqh"/.test(l))>b,'GOAT_LIVE_STAMPS is defined before the direction guard is included');
 const body=ls.slice(a,b+1).filter(l=>!/^\s*\/\//.test(l));
 assert.deepEqual(body.filter(l=>/^#/.test(l)).map(l=>l.replace(/\s*\/\/.*$/,'').replace(/\s+/g,' ')),['#define GOAT_LIVE_STAMPS','#define GOAT_LIVE_STAMP_MS 1000'],'two defines');
 assert.deepEqual(body.filter(l=>/^[a-z]+ Goat\w+\(.*\)$/.test(l)),['string GoatLiveStampName(const long live_chart)','void GoatLiveStampTouch(void)',
  'bool GoatLiveStampFresh(const long live_chart)','void GoatLiveStampClear(const int live_reason)'],'four functions');
 const outside=addedAt['GOAT V1.49.mq5'].filter(i=>(i<a||i>b)&&/B58 chart-reads/.test(ls[i]));
 assert.deepEqual(outside.map(i=>ls[i]),[
  '      if(!GoatLiveStampFresh(cidg_c)) continue; // B58 chart-reads: a fresh liveness stamp, not ChartGetString (GOAT-EA#394)',
  '   GoatLiveStampTouch(); // B58 chart-reads: this chart is stamped before it reads the others',
  '   GoatLiveStampTouch(); // B58 chart-reads: the liveness stamp (at most once a second)',
  '   GoatLiveStampClear(reason); // B58 chart-reads: the stamp goes when the EA leaves the chart'],'outside the block: the walk read, two stamps, the clear');
 const hlA=ls.indexOf('// B58:begin headless'),hlB=ls.indexOf('// B58:end headless');   // B58 headless: section 8
 const wmA=ls.indexOf('// B58:begin warm'),wmB=ls.indexOf('// B58:end warm');   // B58 warm: section 9
 assert.equal(addedAt['GOAT V1.49.mq5'].filter(k=>!(k>=hlA&&k<=hlB)&&!(k>=wmA&&k<=wmB)&&!/B58 (headless|warm)/.test(ls[k])&&!IDENTITY_LINES.includes(ls[k])).length,1+(b-a+1)+outside.length,'the entrypoint\'s changes outside headless and warm are account-rows\' line, this block and these four lines');
 const dg=lines('GOAT_DirectionGuard.mqh'),i=dg.indexOf('#ifdef GOAT_LIVE_STAMPS // B58 chart-reads (GOAT-EA#394): no ChartGetString; an open owner chart whose token matches is alive');
 assert.deepEqual(dg.slice(i,i+5),['#ifdef GOAT_LIVE_STAMPS // B58 chart-reads (GOAT-EA#394): no ChartGetString; an open owner chart whose token matches is alive',
  '      if(chart==chart_id) return true; // B58 chart-reads: never reclaimed on a stamp (Claude-Mac goatai#2943 7470482212)',
  '#else // B58 chart-reads: GOAT V1.47/V1.48 (no stamps) keep the B57 read',
  '      if(chart==chart_id) return ChartGetString(chart,CHART_EXPERT_NAME)!="";',
  '#endif // B58 chart-reads'],'the owner check: an open chart under GOAT_LIVE_STAMPS, else B57\'s line, unchanged');
 const j=dg.indexOf("#ifdef GOAT_LIVE_STAMPS // B58 chart-reads: an unreadable owner mapping is no proof the owner left; the open-chart check below decides (Codex goatai#2943 7470950562)");
 assert.deepEqual(dg.slice(j,j+6),["#ifdef GOAT_LIVE_STAMPS // B58 chart-reads: an unreadable owner mapping is no proof the owner left; the open-chart check below decides (Codex goatai#2943 7470950562)",
  "   if(GlobalVariableGet(\"GOAT.DG2.C.\"+IntegerToString(chart_id),current) && current!=token) return false; // B58 chart-reads: released (0) or displaced by a newer token",
  "#else // B58 chart-reads: GOAT V1.47/V1.48 keep the B57 reads",
  "   if(!GlobalVariableGet(\"GOAT.DG2.C.\"+IntegerToString(chart_id),current)) return false;",
  "   if(current!=token) return false;",
  "#endif // B58 chart-reads"],
  'the owner mapping: an unreadable record falls through to the open-chart check under GOAT_LIVE_STAMPS, else B57\'s two lines, unchanged');
 assert.ok(j>=0&&j<i,'the mapping block comes before the chart loop');
 const ba=dg.indexOf('// B58:begin chart-reads'),bb=dg.indexOf('// B58:end chart-reads'),p=dg.indexOf("#ifdef GOAT_LIVE_STAMPS // B58 chart-reads: a lock another chart holds is checked for a stopped owner, whatever state this chart shows (Codex goatai#2943 7471323147)");
 assert.ok(ba>i&&bb>ba&&dg.indexOf('// B58:begin chart-reads',ba+1)<0,'one chart-reads block in the direction guard, after the owner check');
 assert.deepEqual([dg[ba+1],dg[bb-1]],['#ifdef GOAT_LIVE_STAMPS','#endif'],'the block is GOAT_LIVE_STAMPS only: V1.47/V1.48 compile none of it');
 assert.deepEqual(dg.slice(ba,bb+1).filter(l=>/^\S.*\(.*\)$/.test(l)&&!/^[#/]/.test(l)),['void GoatDirectionGuardStaleOwner(const int direction,const double owner,const bool owner_open)','void GoatDirectionGuardStaleHeld(const int direction)'],'the block defines two functions');
 assert.deepEqual(dg.slice(p-2,p+4),["         if(owner>0.0 && (GuardOwnerAlive(owner) || GuardOwnerPending(owner,direction))) state=2;","        }","#ifdef GOAT_LIVE_STAMPS // B58 chart-reads: a lock another chart holds is checked for a stopped owner, whatever state this chart shows (Codex goatai#2943 7471323147)","      GoatDirectionGuardStaleHeld(direction); // B58 chart-reads","#endif // B58 chart-reads","      GlobalVariableSet(GoatChildGVName(MAGIC1,_Symbol,direction==OP_BUY ? \"DGB\" : \"DGS\"),(double)state);"],'the publisher: B57\'s branch, then the held-lock check under GOAT_LIVE_STAMPS for every direction, before B57\'s state line');
 const blockAt=[];for(let k=ba;k<=bb;k++)blockAt.push(k);
 assert.deepEqual(addedLines['GOAT_DirectionGuard.mqh'],[j,j+1,j+2,j+5,i,i+1,i+2,i+4,...blockAt,p,p+1,p+2].map(k=>dg[k]),'the mapping, the owner check, the stale-owner block and the publisher\'s three lines are the direction guard\'s only change');
 const owner=dg.findIndex(l=>l==='bool GuardOwnerAlive(const double token)'),next=dg.findIndex((l,k)=>k>owner&&/^[^\s#].*\(.*\)$/.test(l));   // B58 chart-reads: the next function header (a #-line is not one)
 assert.ok(owner>0&&j>owner&&i>owner&&i<next,'both blocks in GuardOwnerAlive');
 for(const f of ['GOAT V1.47.mq5','GOAT V1.48.mq5']){const x=bom(read(f).toString('utf8'));
  assert.ok(x.includes('#include "GOAT_DirectionGuard.mqh"')&&!x.includes('GOAT_LIVE_STAMPS'),f+' includes the direction guard without the stamps: it keeps B57\'s read');}
 checks++;}

// 8. headless. Every changed line is marked (section 4); here, what changed. The entrypoint gains one block right after
// BlindExport's (the sinput, appended last; the accessor; the prompt log; the two line wrappers). Outside it, each B57 line
// in HEADLESS_REMOVED comes back from exactly one marked line by undoing the change (the wrapper renamed back, the
// !GoatChartHeadless() first term or else-if dropped, the state file's headless log name back to GoatStatePath()), and the
// rest are the twelve inserted lines, each at its place (scripts/test_headless_status_only.cjs: what the log may hold). Every
// bare call of a line, arrow or text helper left outside the block runs only inside a statement whose first term is
// !GoatChartHeadless(). The readback and the child audit accept the switch as section 8b says.
{const lines=f=>bom(read(f).toString('utf8')).split('\r\n');
 const code=l=>l.replace(/\/\/.*$/,'');
 const ls=lines('GOAT V1.49.mq5'),a=ls.indexOf('// B58:begin headless'),b=ls.indexOf('// B58:end headless');
 assert.ok(a>0&&b>a&&ls.indexOf('// B58:begin headless',a+1)<0,'one headless block in the entrypoint');
 assert.equal(ls[a-1],'// drawdowns are differences, so the shift leaves them unchanged. Measurement only: no trading decision reads it.','right after BlindExport\'s comment block');
 assert.equal(ls[b+1],'bool   g_GoatBlindExport=false;','before BlindExport\'s globals');
 assert.deepEqual(ls.slice(a,b+1).filter(l=>!/^\s*\/\//.test(l)),[
  'sinput bool Chart_Headless=false; // Headless live chart: no panel, lines, prompts or dashboard status (trading unchanged)',
  'bool GoatChartHeadless(void)','  {','   return Chart_Headless && Mode_Operation!=Operation_Dash && Mode_Operation!=Operation_Batch;','  }',
  'string g_GoatHeadlessPromptLast=""; // status only (Claude-Mac goatai#2943 7473989594): never a code, link or account in a log',
  'void GoatHeadlessPrompt(const string heading)','  {',
  '   string status=(StringFind(heading,"Connection code")>=0 ? "activation required: see the panel or the activation flow" : heading);',
  '   if(status==g_GoatHeadlessPromptLast) return;','   g_GoatHeadlessPromptLast=status;','   Print("GOAT prompt (headless): "+status);','  }',
  'bool GoatHLineCreate(const long chart_ID,const string name,const int sub_window,double price,const color clr,',
  '                     const ENUM_LINE_STYLE style,const int width,const bool back,const bool selection,const bool hidden,',
  '                     const long z_order)','  {','   if(GoatChartHeadless()) return false;',
  '   return HLineCreate(chart_ID,name,sub_window,price,clr,style,width,back,selection,hidden,z_order);','  }',
  'bool GoatVLineCreate(const long chart_ID,const string name,const int sub_window,datetime time,const color clr,',
  '                     const ENUM_LINE_STYLE style,const int width,const bool back,const bool selection,const bool hidden,',
  '                     const long z_order)','  {','   if(GoatChartHeadless()) return false;',
  '   return VLineCreate(chart_ID,name,sub_window,time,clr,style,width,back,selection,hidden,z_order);','  }'],'the block: the sinput, the accessor, the prompt log, the two wrappers');
 // The input is the last one the EA declares: none after it in the entrypoint, none in a file it includes after it.
 const inputs=ls.map((l,i)=>[i,code(l)]).filter(([,c])=>/^\s*(sinput|input)\b/.test(c));
 assert.equal(inputs.at(-1)[0],a+ls.slice(a).findIndex(l=>/^sinput bool Chart_Headless=false;/.test(l)),'Chart_Headless is the entrypoint\'s last input');
 for(const l of ls.slice(b))for(const m of code(l).matchAll(/^\s*#include\s+"([^"]+)"/g))
  assert.ok(!lines(m[1]).some(x=>/^\s*(sinput|input)\b/.test(code(x))),m[1]+' (included after the switch) declares no input');
 assert.equal(ls.filter(l=>/^\s*(sinput|input)\b/.test(code(l))&&/\bChart_Headless\b/.test(l)).length,1,'declared once');
 assert.deepEqual(ls.map(code).filter(c=>/\bChart_Headless\b/.test(c)).map(c=>c.trim()),['sinput bool Chart_Headless=false;',
  'return Chart_Headless && Mode_Operation!=Operation_Dash && Mode_Operation!=Operation_Batch;',
  'if(GoatChartHeadless()) Print("GOAT headless: on (Chart_Headless): no panel, lines, prompts or dashboard status on this chart; trading unchanged");',
  'mode="Chart_Headless=false\\n"+mode;'],
  'read only by the accessor; named in the OnInit line\'s text; RunAndStoreSet names it at false');
 // Outside the block: each replaced B57 line, and the twelve inserted lines.
 const outside=ls.map((l,i)=>[i,l]).filter(([i,l])=>(i<a||i>b)&&/B58 headless/.test(l));
 const undo=l=>HEADLESS_SEGMENTS.reduce((s,[h,b])=>s.replace(h,b),l).replace(/ \/\/ B58 headless$/,'').replace(/\bGoat([HV]LineCreate)\(/,'$1(').replace('!GoatChartHeadless() && ','').replace('else if(!GoatChartHeadless()) {','else {').replace(HEADLESS_STATE_NAME,'GoatStatePath()').trim();
 const replaced=outside.filter(([,l])=>undo(l)!==l.trim()&&!/^\s*(if\(GoatChartHeadless\(\)\)|if\(!GoatChartHeadless\(\)\) \{|\} \/\/|mode="Chart_Headless)/.test(l));
 assert.deepEqual(replaced.map(([,l])=>undo(l)).sort(),[...HEADLESS_REMOVED].sort(),'each replaced B57 line comes back from one marked line');
 assert.ok(replaced.every(([,l])=>/ \/\/ B58 headless$/.test(l)),'each replaced line ends with its marker');
 const inserted=outside.filter(x=>!replaced.includes(x));
 const after=(k,n=1)=>ls[k-n].trim();
 const KW=/^(else|return|if|for|while|switch|case|delete|new|do)$/;
 const fn=k=>{for(let j=k-1;j>=0;j--){const c=code(ls[j]);const m=c.match(/^\s*([A-Za-z_][\w:<>]*)[\s*&]+([\w:~]+)\s*\(/);if(m&&!KW.test(m[1])&&!/;\s*$/.test(c)&&!/=/.test(c.split('(')[0]))return m[2];}return null;};
 assert.deepEqual(inserted.map(([k,l])=>[fn(k),l.trim(),after(k)]),[
  ['End_Sequence','if(!GoatChartHeadless()) { // B58 headless: a headless chart drew no sequence lines, so it cleans none up','//FirstTradeEquity=0.0;'],
  ['End_Sequence','} // B58 headless','if(ObjectFind(0,Desc+" SLLine")>=0)     HLineDelete(0,Desc+" SLLine");'],
  ['ShowPrompt','if(GoatChartHeadless()) GoatHeadlessPrompt(heading); // B58 headless: status only, the heading goes to the Experts log, once per change','if(FastSpeed_Flag) return;'],
  ['ShowPrompt','if(GoatChartHeadless()) return; // B58 headless: no prompt objects and no chart reads on a headless chart','if(GoatChartHeadless()) GoatHeadlessPrompt(heading); // B58 headless: status only, the heading goes to the Experts log, once per change'],
  ['HidePrompt','if(GoatChartHeadless()) return; // B58 headless: it showed no prompt','{'],
  ['DashboardBusSendStatus','if(GoatChartHeadless()) return; // B58 headless: no status event to the dashboard chart; heartbeat, P&L, trades and command acks still travel by GlobalVariables','if(MQLInfoInteger(MQL_OPTIMIZATION) || MQLInfoInteger(MQL_FORWARD))   return;'],
  ['GoatPanelCreate','if(GoatChartHeadless()) return false; // B58 headless: no panel; the chart runs as panel_unavailable (B44 item 9), without the retries, prints or phase','{'],
  ['OnInit','if(GoatChartHeadless()) Print("GOAT headless: on (Chart_Headless): no panel, lines, prompts or dashboard status on this chart; trading unchanged"); // B58 headless','Print("GOAT_BUILD_ID="+GOAT_BUILD_ID+" PATH="+MQLInfoString(MQL_PROGRAM_PATH));'],
  ['RunAndStoreSet','mode="Chart_Headless=false\\n"+mode; // B58 headless: named, so an export run never inherits a comparison\'s true from the terminal\'s tester inputs (GOAT-EA#250)','string exports[];'],
  ['OnChartEvent','if(GoatChartHeadless()) return; // B58 headless: no panel and no chart objects, so no panel or object events (dashboard commands above still run)','}'],
  ['SetEdit','if(GoatChartHeadless()) return false; // B58 headless: no panel','{'],
  ['NewsDisplayFunction','if(GoatChartHeadless()) return; // B58 headless: no panel list','{']],'the twelve inserted lines, each in its function after its B57 neighbour');
 {const k=inserted.find(([,l])=>/headless: no panel and no chart objects/.test(l))[0];
  assert.deepEqual(ls.slice(k-5,k).map(x=>x.trim()),['if(id==GOAT_EVENT_DASHBOARD_COMMAND)','{','DashboardBusProcessCommands();','return;','}'],'OnChartEvent: after the dashboard command');}
 {const k=inserted.find(([,l])=>/a headless chart drew no sequence lines/.test(l))[0];
  assert.equal(ls[k+1].trim(),'ObjectsDeleteAll(0,Desc);','End_Sequence: the wrap opens on the clean-up');
  assert.equal(ls[k+6].trim(),'} // B58 headless','and closes after its four line deletes');}
 // Every bare line, arrow or text helper call outside the block is inside a statement whose first term is !GoatChartHeadless().
 const guards=ls.map((l,i)=>[i,code(l)]).filter(([,c])=>/^\s*if\(!GoatChartHeadless\(\) && /.test(c)).map(([i])=>{
  let depth=0,open=false;for(let j=i;j<ls.length;j++){for(const ch of code(ls[j])){if(ch==='{'){depth++;open=true;}else if(ch==='}')depth--;}if(open&&depth===0)return [i,j];}
  throw new Error('unclosed guard at '+(i+1));});
 assert.equal(guards.length,5,'five guarded statements: three line blocks in GoatTickBody, two entry arrows');
 const bare=ls.map((l,i)=>[i,code(l)]).filter(([i,c])=>(i<a||i>b)&&/(^|[^\w])(HLineCreate|VLineCreate|ArrowCreate|TextCreate)\(/.test(c));
 assert.ok(bare.length>0&&bare.every(([i])=>guards.some(([g,e])=>i>g&&i<e)),'every bare helper call outside the block is guarded: '+bare.filter(([i])=>!guards.some(([g,e])=>i>g&&i<e)).map(([i])=>i+1).join(','));
 // 8b. The readback and the child audit.
 {const cs=lines('GOATStudioSettingCompare.mqh');
  assert.deepEqual(addedLines['GOATStudioSettingCompare.mqh'].filter(l=>/B58 headless/.test(l)).map(l=>code(l).trim()),
   ['if(identity=="[TesterInputs]|Chart_Headless") return value=="false" || value=="0";'],'a research run accepts the switch only at its default');
  const fixed=cs.findIndex(l=>l==='bool GoatStudioFixedInternal(const string identity,const string value)'),config=cs.findIndex(l=>l==='bool GoatStudioConfigOnly(const string identity,const string value)');
  const at=cs.findIndex(l=>/Chart_Headless/.test(l));assert.ok(at>fixed&&at<config,'in GoatStudioFixedInternal');}
 {const cs=lines('GOATPortfolioChildAudit.mqh'),x=cs.indexOf('   // B58:begin headless'),y=cs.indexOf('   // B58:end headless');
  assert.ok(x>0&&y>x,'one headless block in the child audit');
  assert.equal(cs[x-1],'   // B58:end account-rows','after account-rows');
  assert.equal(cs[y+1],'   if(ArraySize(names)!=ArraySize(actual_names)) return false;','before the comparison');
  assert.deepEqual(cs.slice(x,y+1).filter(l=>!/^\s*\/\//.test(l)).map(l=>l.trim()),['for(int j=0;j<ArraySize(actual_names);j++) if(actual_names[j]=="Chart_Headless")','{',
   'string headless=actual_values[j];','if(headless!="true" && headless!="false" && headless!="1" && headless!="0") return false;','bool named=false;',
   'for(int i=0;i<ArraySize(names);i++) if(names[i]=="Chart_Headless") {named=true;values[i]=headless;}',
   'if(!named && !GoatChildAuditAdd(names,values,"Chart_Headless",headless)) return false;','break;','}'],
   'a child carrying the switch is taken at the value it holds (true/false/1/0); any other text is refused');}
 checks++;}

// 9. warm. Every changed line is marked (section 4); here, what changed. The entrypoint gains one block right after B49b's
// signal-ready block (one define, the cold list's three globals and the per-slot cache record, fifteen functions), two
// marked lines in OnInit (the cold list's release right after B49b's LAG-A reset, before any handle is made; the warm-up
// call right after B49b's signal-handle checks), one in GoatTimerBody right after B49b's timing line and one in B54's
// GoatBrkATR right after its still-forming step (Codex goatai#2943 7480711956 item 2); no other file changes for it. Its behaviour (the handles, the gating, the poll and its bound, the readiness check, the logs, the cold
// slots and their recovery, the release order, the cache binding, the calls' gates) is scripts/test_b58_warm.cjs.
{const lines=f=>bom(read(f).toString('utf8')).split('\r\n');
 const ls=lines('GOAT V1.49.mq5'),a=ls.indexOf('// B58:begin warm'),b=ls.indexOf('// B58:end warm');
 assert.ok(a>0&&b>a&&ls.indexOf('// B58:begin warm',a+1)<0,'one warm block in the entrypoint');
 assert.equal(ls[a-1],'// B49b:end signal-ready','right after B49b\'s signal-ready block');
 assert.equal(ls[b+1],'// B54:begin brk-signal','before B54\'s breakout signal');
 const body=ls.slice(a,b+1).filter(l=>!/^\s*\/\//.test(l));
 assert.deepEqual(body.filter(l=>/^#/.test(l)),['#define GOAT_WARM_POLL_MS 30000'],'one define: the poll\'s 30 s bound');
 assert.deepEqual(body.filter(l=>/^[A-Za-z_]+ Goat\w+\(.*\)$/.test(l)),['void GoatWarmAdd(int &handles[],int &slots[],string &names[],const int handle,const int slot,const string name)',
  'bool GoatWarmCopy(const int handle,const int buffer)','void GoatWarmSlotSet(const int slot,const int handle)','ENUM_TIMEFRAMES GoatWarmTf(const int slot)',
  'int GoatWarmBuffer(const int slot,const int k)','int GoatWarmDepth(const int slot)','int GoatWarmReady(const int handle,const int slot)',
  'void GoatWarmColdRemove(const int i)','void GoatWarmColdClear()','string GoatWarmTfKey(const ENUM_TIMEFRAMES tf)','string GoatWarmSource(const int slot)',
  'void GoatWarmCacheFree(const int slot)','void GoatWarmBind()','int GoatWarmHandles()','void GoatWarmRecover()'],'fifteen functions');
 assert.deepEqual(body.filter(l=>/^(int|string)\s+g_/.test(l)).map(l=>l.replace(/\s*\/\/.*$/,'').replace(/\s+/g,' ')),
  ['int g_GoatWarmColdHandle[];','int g_GoatWarmColdSlot[];','string g_GoatWarmColdName[];','string g_GoatWarmSource[];'],'four globals: the cold list and the per-slot cache record');
 const outside=addedAt['GOAT V1.49.mq5'].filter(k=>(k<a||k>b)&&/B58 warm/.test(ls[k]));
 assert.deepEqual(outside.map(k=>[ls[k-1],ls[k]]),[['   g_GoatFeedInitDone=false; // B49b (LAG-A): its own OnTick() call below is not a real tick',
  '   GoatWarmColdClear(); // B58 warm: the previous init\'s cold handles are released before this init makes any handle (MT5 hands back the same handle for an identical indicator: Codex goatai#2943 7477916053 item 1)'],
  ['// B49b:end signal-handles',
  '   if(GoatChartHeadless() && !MQLInfoInteger(MQL_TESTER)) GoatWarmHandles(); else ArrayResize(g_GoatWarmSource,0); // B58 warm: on a live headless chart the first copy of every handle the roots read is paid here, not in OnTick/OnTimer (GOAT-EA#396 PR 3); elsewhere no cache is bound, so the next live headless init frees every one (GoatWarmBind)'],
  ['   GoatTimingFlush(); // B49b (LAG-T): one timing line a minute',
  '   GoatWarmRecover(); // B58 warm: once a second, a cold handle goes back into its slot when GoatWarmReady shows every bar its roots read calculated (an empty list: nothing)'],
  ['   if(iTime(_Symbol,ATR_TF,k)+PeriodSeconds(ATR_TF)>t) k++;   // that bar was still forming at t',
  '   if(k>=Bars(_Symbol,ATR_TF)) return 0.0; // B58 warm: no earlier closed ATR_TF bar in the series, so no copy past its oldest bar (Codex goatai#2943 7480711956 item 2)']],
  'outside the block: OnInit\'s release right after the B49b LAG-A reset, its warm-up line right after the B49b signal-handle checks, the timer body\'s line right after the B49b timing line, GoatBrkATR\'s range guard right after its still-forming step');
 const blockAt=[];for(let k=a;k<=b;k++)blockAt.push(k);
 assert.deepEqual(addedAt['GOAT V1.49.mq5'].filter(k=>(k>=a&&k<=b)||/B58 warm/.test(ls[k])),[...outside,...blockAt].sort((x,y)=>x-y),'every block line is added: the block and the call are warm\'s change');
 for(const f of CHANGED.filter(f=>f!=='GOAT V1.49.mq5')) assert.ok(!addedLines[f].some(l=>/B58( |:begin |:end )warm/.test(l)),f+': no warm change');
 checks++;}

console.log('b58_no_drift: '+checks+' checks passed (B57 '+B57_SOURCE.slice(0,8)+', changed: '+CHANGED.join(', ')+(ADDED.length?'; added: '+ADDED.join(', '):'')+'; account-rows: sinput default true, skip keeps ordinal and rows, footers and sampling keys only when off; chart-reads: the CID walk reads the liveness stamp, the owner check of the direction guard reads no chart; headless: sinput default false appended last, '+HEADLESS_REMOVED.length+' B57 lines behind wrappers or the switch, twelve inserted lines; warm: one block, two OnInit lines (releases the cold list first; warms live headless only, else drops the cache record) one timer line (recovers cold handles) and one GoatBrkATR guard (no copy past the oldest bar); identity V1.49-BETA17-58 B58)');
