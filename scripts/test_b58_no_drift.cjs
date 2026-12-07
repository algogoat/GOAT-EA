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
// - the build ID and marker stay B57's (no B58 assembly yet): the item names no identity line;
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
// VISIBILITY, NOT NEUTRALITY: this guard proves that every B58 change is marked, listed and reviewable. With the switch at its
// default every output byte is B57's (scripts/test_b58_account_rows.cjs runs the changed functions both ways against B57's);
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
// chart-reads: the entrypoint (the stamps, the CID walk) and the direction guard (the owner check).
const CHANGED=['GOAT V1.49.mq5','GOATPortfolioChildAudit.mqh','GOATStudioSettingCompare.mqh','GOAT_SequenceExport.mqh','GOAT_SequencePackage.mqh','GOAT_DirectionGuard.mqh'];
const ADDED=[];
// Every B57 line a changed hunk removes, verbatim (trimmed), per file.
const REMOVED={
 // account-rows: the manifest's sampling block closed on this line; it now closes on the next (marked) line.
 'GOAT_SequenceExport.mqh':[
  '",\\"intervalMillisecondsAfterChange\\":"+(string)(GOAT_TRACE_MARKS_COARSE_SECONDS*1000) : "")+"},"+',
 ],
 // chart-reads: the CID walk's read of another chart (now its liveness stamp, on the marked line).
 'GOAT V1.49.mq5':[
  'if(ChartGetString(cidg_c,CHART_EXPERT_NAME)=="") continue;',
 ],
};
// No B58 assembly yet: the tree keeps B57's build ID and marker, each exactly once.
const B57_IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-57"','#define   GOAT_BUILD_MARKER "B57"'];
const read=f=>fs.readFileSync(path.join(ROOT,f));
const sha=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const git=args=>execFileSync('git',args,{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']});
// .mq5/.mqh check out as CRLF (.gitattributes), so a blob hashes as the tree would.
const checkedOut=(name,data)=>/\.mq[5h]$/.test(name)?Buffer.from(data.toString('utf8').replace(/\r\n/g,'\n').replace(/\n/g,'\r\n'),'utf8'):data;
const bom=text=>text.replace(/^﻿/,'');
git(['merge-base','--is-ancestor',B57_SOURCE,'HEAD']);   // throws unless the working tree descends from B57
git(['merge-base','--is-ancestor',B57_IDENTITY_COMMIT,'HEAD']);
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
 const diff=git(['diff','--no-color','--no-ext-diff','-U0',B57_SOURCE,'--',f]).toString('utf8').split('\n');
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
  for(const n of added){const text=lines[n-1];addedLines[f].push(text);addedAt[f].push(n-1);assert.ok(/B58/.test(text)||inBlock[n-1],f+':'+n+' changed since B57 without a B58 marker: '+text.trim());}
 }
 assert.deepEqual([...removedLines].sort(),[...(REMOVED[f]||[])].sort(),f+': the B57 lines removed are exactly REMOVED');
}
for(const f of Object.keys(REMOVED)) assert.ok(CHANGED.includes(f),'REMOVED names only CHANGED files: '+f);
{const main=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 for(const l of B57_IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,1,'B57\'s identity line stays, once (no B58 assembly yet): '+l);
 assert.ok(!main.some(l=>/GOAT_BUILD_(ID|MARKER)/.test(l)&&/B58|BETA17-58/.test(l)),'no B58 identity line before a B58 assembly');}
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
  assert.deepEqual(addedLines['GOATStudioSettingCompare.mqh'],hit,'the one line is the only change');}
 // 5f. The child audit: a child that carries the input while the SET does not must hold true, as for the other
 // Sequence_Export_* (B44's declared list, unchanged).
 {const ls=lines('GOATPortfolioChildAudit.mqh'),bs=blocks(ls,'account-rows');
  assert.equal(bs.length,1,'one account-rows block in the child audit');
  const body=ls.slice(bs[0][0],bs[0][1]+1).map(l=>code(l).trim()).filter(Boolean);
  assert.ok(body.includes('{if(!GoatChildAuditAdd(names,values,"Sequence_Export_Account_Rows","true")) return false;b58_found=true;}'),'the default it must hold is true');
  assert.equal(ls[bs[0][0]-1].trim(),'// B55:end b55-audit','after B55\'s rule');
  assert.equal(ls[bs[0][1]+1].trim(),'if(ArraySize(names)!=ArraySize(actual_names)) return false;','before the comparison');
  assert.ok(ls.includes('   string declared_names[7]={"Sequence_Export_Enabled","Sequence_Export_Id","Sequence_Export_Start","Sequence_Export_End","Sequence_Export_Model","GOAT_FitnessRunNonce","BlindExport"};'),'B44\'s declared list is unchanged');
  assert.deepEqual(addedLines['GOATPortfolioChildAudit.mqh'],ls.slice(bs[0][0],bs[0][1]+1),'the block is the only change');}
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
  assert.deepEqual(addedAt['GOAT V1.49.mq5'].filter(j=>!(j>=crA&&j<=crB)&&!/B58 chart-reads/.test(ls[j])).map(j=>ls[j]),[l],'the one line is account-rows\' only change to the entrypoint');}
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
 assert.equal(addedAt['GOAT V1.49.mq5'].length,1+(b-a+1)+outside.length,'the entrypoint\'s changes are account-rows\' line, this block and these four lines');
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

console.log('b58_no_drift: '+checks+' checks passed (B57 '+B57_SOURCE.slice(0,8)+', changed: '+CHANGED.join(', ')+(ADDED.length?'; added: '+ADDED.join(', '):'')+'; account-rows: sinput default true, skip keeps ordinal and rows, footers and sampling keys only when off; chart-reads: the CID walk reads the liveness stamp, the owner check of the direction guard reads no chart; identity V1.49-BETA17-57 B57)');
