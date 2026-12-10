// B60 no-drift guard. B60 = B58 (V1.49-BETA17-58, compiled from claude-pc/b57-line d237c16c, the compile receipt's
// source_head; its source hashes are committed in candidate-builds/beta17-B58/identity.json) plus one reviewed, marked item,
// marks-interval: an internal build for the loss backcast only (goatai docs/preregs/loser-backcast-20261203.md section 15
// entry 7; Claude-Mac goatai#3136 7579454537, (A)-(C)). The sinput Sequence_Export_Marks_Seconds (default 60, B58's
// behaviour; 3600 the only other value) writes the periodic "minute" marks frame only on hour ends; a skipped frame advances
// the ordinal and the row count as if written. B59 stays promised to GOAT-EA#297. Against B58:
// - every file of B58's compile closure outside CHANGED is byte-identical to B58; the closure gains no file;
// - in the CHANGED files every line added or replaced since B58 carries the marker "B60" or sits inside a
//   "// B60:begin <item>" ... "// B60:end <item>" block; pure deletions are refused; every B58 line removed is in REMOVED;
// - B60's two identity defines replace B58's (the build ID line is the one unmarked change);
// - the controller's v149 input contract is B58's: the sinput sits beside the other Sequence_Export_* inputs in
//   GOAT_SequencePackage.mqh, outside the contract header, so inputs.json and the header pin are B58's; RunAndStoreSet names
//   the input, so main_sha256 is re-pinned;
// - marks-interval: its own shape (section 5).
// VISIBILITY, NOT NEUTRALITY: this guard proves every change is marked, listed and reviewable. Behaviour is
// scripts/test_b60_marks_interval.cjs (at 60 every capture byte is B58's; at 3600 only the skipped frames' rows, two
// completion.csv footers and two manifest sampling keys differ). The native proof is gate 4 on T3.
'use strict';
const path=require('node:path'),crypto=require('node:crypto'),fs=require('node:fs'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=path.join(__dirname,'..'),B58_SOURCE='d237c16c519af973a723c3211ea0cf27cbc25def';
// candidate-builds/beta17-B58 was committed after the compile (a2c3c40, the candidate folder and pinned row).
const B58_IDENTITY_COMMIT='a2c3c401c3dfe0c139844e3626dffedf9ab4e505';
// marks-interval: the sinput (package), the capture (export), the managed-launch readback (setting compare), the child
// audit, and RunAndStoreSet naming it with the identity (entrypoint).
const CHANGED=['GOAT V1.49.mq5','GOATPortfolioChildAudit.mqh','GOATStudioSettingCompare.mqh','GOAT_SequenceExport.mqh','GOAT_SequencePackage.mqh'];
const ADDED=[];
const REMOVED={
 // marks-interval: GoatTraceMarks gains its skip parameter (the marked signature line), and the timer's one marks call is
 // now in the timer's marked block.
 'GOAT_SequenceExport.mqh':['void GoatTraceMarks(const string reason)','GoatTraceMarks("minute");GoatTraceFlush();'],
 'GOAT V1.49.mq5':['#define   GOAT_BUILD_ID "V1.49-BETA17-58"','#define   GOAT_BUILD_MARKER "B58"'],
};
const IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-60"','#define   GOAT_BUILD_MARKER "B60"'];
const B58_IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-58"','#define   GOAT_BUILD_MARKER "B58"'];
// B61 line (Claude-Mac goatai#3136 7601056465: event-rows): this guard now proves B60's own tree, read from its compiled
// commit (claude-pc/b60-hourly-marks c6cad38c, the compile receipt's source_head, whose sources hash to
// candidate-builds/beta17-B60/identity.json), and that the working tree descends from it, as test_b58_no_drift.cjs proves
// B58's. scripts/test_b61_no_drift.cjs proves the working tree against B60, so the chain ... -> B58 -> B60 -> tree is checked.
const B60_TREE='c6cad38c82e74cc8ae7c49ac501746d5b0b33803';
const read=f=>checkedOut(f,git(['show',B60_TREE+':'+f]));
const sha=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const git=args=>execFileSync('git',args,{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']});
// .mq5/.mqh check out as CRLF (.gitattributes), so a blob hashes as the tree would.
const checkedOut=(name,data)=>/\.mq[5h]$/.test(name)?Buffer.from(data.toString('utf8').replace(/\r\n/g,'\n').replace(/\n/g,'\r\n'),'utf8'):data;
const bom=text=>text.replace(/^﻿/,'');
git(['merge-base','--is-ancestor',B58_SOURCE,'HEAD']);   // throws unless the working tree descends from B58
git(['merge-base','--is-ancestor',B58_IDENTITY_COMMIT,'HEAD']);
git(['merge-base','--is-ancestor',B60_TREE,'HEAD']);   // B61 line: throws unless the working tree descends from B60's compiled commit
const b58=JSON.parse(bom(git(['show',B58_IDENTITY_COMMIT+':candidate-builds/beta17-B58/identity.json']).toString('utf8')));
let checks=0;

// 1. The baseline really is B58.
for(const [f,h] of Object.entries(b58.sources)) assert.equal(sha(checkedOut(f,git(['show',B58_SOURCE+':'+f]))),h,'B58 source '+B58_SOURCE.slice(0,8)+' is the identity of '+f);
assert.equal(b58.build_id+' '+b58.build_marker,'V1.49-BETA17-58 B58');
assert.equal(JSON.parse(bom(read('candidate-builds/beta17-B58/compile-receipt.json').toString('utf8'))).source_head,B58_SOURCE,'B58 was compiled from '+B58_SOURCE.slice(0,8));
assert.deepEqual(JSON.parse(bom(read('candidate-builds/beta17-B58/identity.json').toString('utf8'))),b58,'B58\'s identity file is unchanged');
checks++;

// 2. The compile closure: B58's files plus ADDED, nothing else.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){
  const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).toString('utf8').replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(fs.existsSync(path.join(ROOT,inc)))todo.push(inc);}
 }
 return [...seen].sort();
}
const b58Mql=Object.keys(b58.sources).filter(f=>/\.mq[5h]$/.test(f)).sort();
assert.deepEqual(closure(),[...b58Mql,...ADDED].sort(),'the compile closure is B58\'s plus ADDED');
checks++;

// 3. Outside CHANGED every B58 source is byte-identical; every CHANGED file did change and keeps BOM + CRLF.
for(const [f,h] of Object.entries(b58.sources)) if(!CHANGED.includes(f)) assert.equal(sha(read(f)),h,'unchanged since B58: '+f);
for(const f of CHANGED){
 assert.ok(f in b58.sources,'CHANGED lists only B58 sources: '+f);
 assert.notEqual(sha(read(f)),b58.sources[f],'CHANGED lists only files that changed: '+f);
 const buf=read(f);assert.deepEqual([...buf.subarray(0,3)],[0xef,0xbb,0xbf],f+': UTF-8 with BOM');
 assert.ok(!/(^|[^\r])\n/.test(buf.toString('utf8')),f+': CRLF only');
}
checks++;

// 4. Every changed line is marked; the identity lines are B60's.
function markedBlocks(lines){
 const inBlock=new Array(lines.length).fill(false);let open=null;
 lines.forEach((line,i)=>{
  const begin=line.match(/\/\/ B60:begin (\S+)/),end=line.match(/\/\/ B60:end (\S+)/);
  if(begin){assert.equal(open,null,'nested B60 block at line '+(i+1));open=begin[1];}
  if(open!==null)inBlock[i]=true;
  if(end){assert.equal(end[1],open,'B60:end '+end[1]+' closes '+open+' at line '+(i+1));open=null;}
 });
 assert.equal(open,null,'unclosed B60 block '+open);
 return inBlock;
}
const addedLines={},addedAt={};
for(const f of CHANGED){
 const lines=bom(read(f).toString('utf8')).split(/\r\n/);
 const inBlock=markedBlocks(lines);
 const diff=git(['diff','--no-color','--no-ext-diff','-U0',B58_SOURCE,B60_TREE,'--',f]).toString('utf8').split('\n');
 let newLine=0,hunk=null;const hunks=[],removedLines=[];
 for(const line of diff){
  const h=line.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@/);
  if(h){hunk={added:[],removed:0};hunks.push(hunk);newLine=Number(h[1]);continue;}
  if(!hunk||line.startsWith('+++')||line.startsWith('---'))continue;
  if(line.startsWith('+')){hunk.added.push(newLine);newLine++;}
  else if(line.startsWith('-')){hunk.removed++;removedLines.push(line.slice(1).replace(/\r$/,'').trim());}
 }
 assert.ok(hunks.length>0,f+' differs from B58');
 addedLines[f]=[];addedAt[f]=[];
 for(const {added,removed} of hunks){
  assert.ok(added.length>0,f+': a pure deletion of '+removed+' B58 line(s) is unmarked');
  for(const n of added){const text=lines[n-1];addedLines[f].push(text);addedAt[f].push(n-1);assert.ok(/B60/.test(text)||inBlock[n-1]||(f==='GOAT V1.49.mq5'&&IDENTITY_LINES.includes(text)),f+':'+n+' changed since B58 without a B60 marker: '+text.trim());}
 }
 assert.deepEqual([...removedLines].sort(),[...(REMOVED[f]||[])].sort(),f+': the B58 lines removed are exactly REMOVED');
}
for(const f of Object.keys(REMOVED)) assert.ok(CHANGED.includes(f),'REMOVED names only CHANGED files: '+f);
{const main=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 for(const l of IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,1,'B60\'s identity line, once: '+l);
 for(const l of B58_IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,0,'B58\'s identity line is gone: '+l);
 assert.equal(main.filter(l=>/^#define\s+GOAT_BUILD_(ID|MARKER)\b/.test(l)).length,2,'one build ID and one marker define');}
checks++;

// 5. marks-interval.
{const lines=f=>bom(read(f).toString('utf8')).split('\r\n');
 const code=l=>l.replace(/\/\/.*$/,'');
 const blocks=(ls,item)=>{const out=[];ls.forEach((l,i)=>{if(l.trim()==='// B60:begin '+item)out.push([i]);if(l.trim()==='// B60:end '+item)out.at(-1).push(i);});return out;};
 const body=(ls,[a,b])=>ls.slice(a,b+1).filter(l=>!/^\s*\/\//.test(l));
 const inBlocks=(bs,i)=>bs.some(([a,b])=>i>=a&&i<=b);
 const uses=(ls,name)=>ls.map((l,i)=>[i,code(l)]).filter(([,c])=>new RegExp('\\b'+name+'\\b').test(c));
 // 5a. The sinput: one declaration, int, default 60, right after B58's account-rows block; nothing else in the package.
 {const ls=lines('GOAT_SequencePackage.mqh'),bs=blocks(ls,'marks-interval');
  assert.equal(bs.length,1,'one marks-interval block in GOAT_SequencePackage.mqh');
  assert.equal(ls[bs[0][0]-1],'// B58:end account-rows','the block follows B58\'s account-rows input, the last Sequence_Export_* input');
  assert.deepEqual(body(ls,bs[0]),['sinput int Sequence_Export_Marks_Seconds=60;'],'the block declares only the sinput, default 60, with no trailing comment');
  assert.equal(ls.filter(l=>/^\s*(sinput|input)\b/.test(l)&&/Sequence_Export_Marks_Seconds/.test(l)).length,1,'declared once');
  assert.deepEqual(addedLines['GOAT_SequencePackage.mqh'],ls.slice(bs[0][0],bs[0][1]+1),'the block is the only change');}
 // 5b. The capture.
 {const ls=lines('GOAT_SequenceExport.mqh'),bs=blocks(ls,'marks-interval');
  assert.equal(bs.length,6,'six marks-interval blocks: the counter, the marks skip, the account skip, the timer, the init check, the completion footers');
  const fn=sig=>{const a=ls.findIndex(l=>l.startsWith(sig));const b=ls.findIndex((l,i)=>i>a&&l==='  }');assert.ok(a>0&&b>a,'missing '+sig);return [a,b];};
  const within=([a,b],[x,y])=>x>a&&y<b;
  // the counter
  assert.deepEqual(body(ls,bs[0]),['ulong g_trace_marks_frames_skipped=0;'],'the counter block');
  assert.equal(ls[bs[0][0]-1],'// B58:end account-rows','after B58\'s counter');
  // GoatTraceMarks: the signature gains skip (default false: every other caller is B58's call); the marks skip sits right
  // before the marks write, after the inactive-sequence skip; the account skip right before the account write, after B58's.
  const marks=fn('void GoatTraceMarks(');
  assert.equal(ls[marks[0]],'void GoatTraceMarks(const string reason,const bool skip=false) // B60 marks-interval: skip = advance as if written');
  assert.ok(within(marks,bs[1])&&within(marks,bs[2]),'both skips are in GoatTraceMarks');
  assert.deepEqual(body(ls,bs[1]),['      if(skip) {++g_trace_ordinal;g_trace_rows++;continue;}'],'the marks skip: one ordinal, one row, as GoatTraceWritten and the ++g_trace_ordinal of the write');
  assert.equal(ls[bs[1][0]-1],'      if(!g_trace_sequences[i].logical_active && lots[i]==0.0 && reason=="minute") continue;','after the inactive-sequence skip: only rows B58 would write are counted');
  assert.ok(ls[bs[1][1]+1].startsWith('      GoatTraceWritten(FileWrite(g_trace_files[4],++g_trace_ordinal,stamp,'),'right before the marks write');
  assert.deepEqual(body(ls,bs[2]),['   if(skip) {++g_trace_ordinal;g_trace_rows++;return;}'],'the account skip');
  assert.equal(ls[bs[2][0]-1],'   // B58:end account-rows','after B58\'s account-rows skip (which already advanced, and counted, an omitted row)');
  assert.ok(ls[bs[2][1]+1].startsWith('   GoatTraceWritten(FileWrite(g_trace_files[5],++g_trace_ordinal,stamp,'),'right before the account write');
  assert.ok(ls.slice(marks[0],bs[2][0]).some(l=>l.includes('GoatTraceFail("final native account cash/mark reconciliation residual");')),'the reconciliation check still runs before the skips');
  // The timer: the skip is decided only for the periodic frame, after B58's cadence checks, on the input's multiple.
  const timer=fn('void GoatTraceTimer()');
  assert.ok(within(timer,bs[3]),'the timer block is in GoatTraceTimer');
  assert.deepEqual(body(ls,bs[3]).map(l=>l.trim()),['bool skip=(Sequence_Export_Marks_Seconds!=60 && now%Sequence_Export_Marks_Seconds!=0);','if(skip) g_trace_marks_frames_skipped++;','GoatTraceMarks("minute",skip);GoatTraceFlush();'],'the timer block');
  assert.equal(ls[bs[3][0]-1].trim(),'if(now%g_trace_marks_seconds!=0) {GoatTraceFlush();return;}','after B58\'s 60/300 s cadence check');
  assert.equal(bs[3][1]+1,timer[1],'the block ends the timer');
  assert.equal(ls.filter(l=>/GoatTraceMarks\("minute"/.test(code(l))).length,1,'the periodic frame is the only caller with skip');
  // GoatTraceInit refuses any other value.
  const init=fn('bool GoatTraceInit()');
  assert.ok(within(init,bs[4]),'the init check is in GoatTraceInit');
  assert.deepEqual(body(ls,bs[4]).map(l=>l.trim()),['if(Sequence_Export_Marks_Seconds!=60 && Sequence_Export_Marks_Seconds!=3600) {Print("Invalid Sequence_Export_Marks_Seconds (60 or 3600)");return false;}'],'60 or 3600 only');
  // completion.csv: the two footers only off the default, after B58's account-rows footers.
  assert.deepEqual(body(ls,bs[5]).map(l=>l.trim()),['if(Sequence_Export_Marks_Seconds!=60)','{','GOAT_SEQ_FOOTER("marks_seconds",Sequence_Export_Marks_Seconds)','GOAT_SEQ_FOOTER("marks_frames_skipped",g_trace_marks_frames_skipped)','}'],'the footers only off the default');
  assert.equal(ls[bs[5][0]-1].trim(),'// B58:end account-rows','after B58\'s account-rows footers');
  assert.equal(ls[bs[5][1]+1].trim(),'GOAT_SEQ_FOOTER("native_final_balance",AccountInfoDouble(ACCOUNT_BALANCE))');
  // manifest.json: one marked line, right before B58's account-rows line, which still closes the sampling block.
  const m=ls.findIndex(l=>l.includes('(Sequence_Export_Marks_Seconds==60 ? "" : '));
  assert.equal(ls[m].trim(),'(Sequence_Export_Marks_Seconds==60 ? "" : ",\\"marksSeconds\\":"+(string)Sequence_Export_Marks_Seconds+",\\"marksFramesSkipped\\":"+(string)g_trace_marks_frames_skipped)+ // B60 marks-interval');
  assert.ok(ls[m+1].trim().startsWith('(Sequence_Export_Account_Rows ? "" : ')&&ls[m+1].trim().endsWith('+"},"+ // B58 account-rows'),'before B58\'s account-rows line, which closes the block');
  // Outside its blocks the item changes the signature and the manifest line only; it adds its blocks whole.
  assert.deepEqual(addedAt['GOAT_SequenceExport.mqh'].filter(i=>!inBlocks(bs,i)),[marks[0],m].sort((x,y)=>x-y),'outside its blocks: the signature and the manifest line');
  assert.deepEqual(addedAt['GOAT_SequenceExport.mqh'].filter(i=>inBlocks(bs,i)),bs.flatMap(([a,b])=>Array.from({length:b-a+1},(_,k)=>a+k)),'and its six blocks whole');
  assert.equal(uses(ls,'Sequence_Export_Marks_Seconds').length,5,'the input is read on five lines: the timer, the init check, the footers\' condition and value, the manifest');
  assert.equal(ls.filter(l=>/g_trace_marks_frames_skipped\+\+/.test(code(l))).length,1,'the timer is the only increment');
  assert.equal(ls.filter(l=>l==='   if(g_trace_bytes>536870912) {GoatTraceFail("512 MiB capture resource limit exceeded");g_trace_enabled=false;}').length,1,'the 512 MiB bound is B58\'s');
  assert.ok(ls.includes('#define GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS 1000000')&&ls.includes('#define GOAT_TRACE_MARKS_COARSE_SECONDS  300'),'the downsample constants are B58\'s');}
 // 5c. The managed-launch readback: an observed Sequence_Export_Marks_Seconds the wanted INI does not carry is accepted
 // only at its default.
 {const ls=lines('GOATStudioSettingCompare.mqh');
  const hit=ls.filter(l=>/Sequence_Export_Marks_Seconds/.test(l));
  assert.deepEqual(hit.map(l=>code(l).trim()),['if(identity=="[TesterInputs]|Sequence_Export_Marks_Seconds") return value=="60";'],'accepted at 60 only');
  const fixed=ls.findIndex(l=>l==='bool GoatStudioFixedInternal(const string identity,const string value)'),config=ls.findIndex(l=>l==='bool GoatStudioConfigOnly(const string identity,const string value)');
  assert.ok(ls.indexOf(hit[0])>fixed&&ls.indexOf(hit[0])<config,'in GoatStudioFixedInternal');
  assert.ok(ls[ls.indexOf(hit[0])-1].includes('Sequence_Export_Account_Rows'),'after B58\'s account-rows line');
  assert.deepEqual(addedLines['GOATStudioSettingCompare.mqh'],hit,'the one line is the only change');}
 // 5d. The child audit: a child that carries the input while the SET does not must hold 60.
 {const ls=lines('GOATPortfolioChildAudit.mqh'),bs=blocks(ls,'marks-interval');
  assert.equal(bs.length,1,'one marks-interval block in the child audit');
  const b=ls.slice(bs[0][0],bs[0][1]+1).map(l=>code(l).trim()).filter(Boolean);
  assert.ok(b.includes('{if(!GoatChildAuditAdd(names,values,"Sequence_Export_Marks_Seconds","60")) return false;b60_found=true;}'),'the default it must hold is 60');
  assert.equal(ls[bs[0][0]-1].trim(),'// B58:end account-rows','after B58\'s account-rows rule');
  assert.equal(ls[bs[0][1]+1].trim(),'// B58:begin headless','before B58\'s headless block');
  assert.deepEqual(addedLines['GOATPortfolioChildAudit.mqh'],ls.slice(bs[0][0],bs[0][1]+1),'the block is the only change');}
 // 5e. RunAndStoreSet names the input at 60 for every export, so an export never runs at a 3600 the terminal kept from a
 // hold-up capture (MT5 runs an omitted input at its last value, GOAT-EA#250).
 {const ls=lines('GOAT V1.49.mq5');
  const hit=ls.map((l,i)=>[i,l]).filter(([,l])=>/Sequence_Export_Marks_Seconds/.test(l));
  assert.equal(hit.length,1,'the entrypoint names the input once');
  const [i,l]=hit[0];
  assert.equal(code(l).trim(),'mode="Sequence_Export_Marks_Seconds=60\\n"+mode;','at 60');
  assert.ok(ls[i-1].trim().startsWith('mode="Sequence_Export_Account_Rows=true\\n"+mode;'),'after B58\'s account-rows line');
  const run=ls.findIndex(x=>/^int RunAndStoreSet\(/.test(x));
  assert.ok(run>0&&i>run&&i<ls.findIndex((x,j)=>j>run&&/^\s*if\(!StartTester\(rowInd,mode,reportMode,startAttempts\)\)/.test(x)),'in RunAndStoreSet, before StartTester');
  assert.deepEqual(addedAt['GOAT V1.49.mq5'].map(j=>ls[j]).filter(x=>!IDENTITY_LINES.includes(x)),[l],'the one line and the identity are the only changes to the entrypoint');}
 checks++;}

// 6. The input contract is B58's but for the entrypoint pin.
const deps=JSON.parse(bom(read('controller/contracts/v149/dependencies.json').toString('utf8')));
assert.equal(deps.header_sha256,sha(read('GOAT_Inputs_Definitions.mqh')),'dependencies.json pins this header');
assert.equal(deps.main_sha256,sha(read('GOAT V1.49.mq5')),'dependencies.json pins this entrypoint');
assert.deepEqual({...deps,main_sha256:null},{...JSON.parse(bom(git(['show',B58_SOURCE+':controller/contracts/v149/dependencies.json']).toString('utf8'))),main_sha256:null},
 'dependencies.json is B58\'s but for the entrypoint pin');
assert.deepEqual(JSON.parse(bom(read('controller/contracts/v149/inputs.json').toString('utf8'))),
 JSON.parse(bom(git(['show',B58_SOURCE+':controller/contracts/v149/inputs.json']).toString('utf8'))),'inputs.json is B58\'s');
checks++;

console.log('b60_no_drift: '+checks+' checks passed (B58 '+B58_SOURCE.slice(0,8)+', changed: '+CHANGED.join(', ')+'; marks-interval: sinput default 60, 60 or 3600, skip keeps ordinal and rows, footers and sampling keys only off the default; identity V1.49-BETA17-60 B60)');
