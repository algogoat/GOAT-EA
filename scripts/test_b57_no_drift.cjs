// B57 no-drift guard. B57 = B56 (the forward candidate V1.49-BETA17-56, claude-pc/b56-line 5a07056; its source hashes are
// committed in candidate-builds/beta17-B56/identity.json) plus reviewed, marked items, each in its own PR (Claude-Mac
// goatai#2943 7222542209: the line opens with GOAT-EA#361; the breakout start path, BRK_Start_Seq, follows on the same line).
// The first item is handle-reset (GOAT-EA#361): a closed global file handle is always reset, so OnTesterDeinit can no longer
// close the seed-farming XML through a stale FileTester_handle. Against B56:
// - every file of B56's compile closure outside CHANGED is byte-identical to B56;
// - in the CHANGED files, every line added or replaced since B56 carries the marker "B57" or sits inside a
//   "// B57:begin <item>" ... "// B57:end <item>" block, so nothing changes unmarked; pure deletions are refused, and every
//   B56 line removed inside a changed hunk is listed verbatim in REMOVED;
// - the compile closure gains no file (ADDED is empty);
// - the controller's v149 input contract is B56's: no input is added or changed, and dependencies.json pins the header and
//   the entrypoint the tree has (handle-reset moves the entrypoint's hash, so main_sha256 is re-pinned);
// - handle-reset: GoatFileCloseReset closes only a valid handle and always resets it, inside its block; every close of the
//   three globals that kept their number (FileTester_handle, FileCSV_handle, FileSET_handle) goes through it, or resets on
//   the same line (B49b's FileCSV_handle final row); controller/test_ea_file_handle_reset.py checks every global.
// The second item is brk-start-seq (PR A of docs/b55/BREAKOUT_SEQUENCE_SPEC.md, GOAT-EA#311; ruling 6789761527): with the
// sinput BRK_Start_Seq on (declared, refused as not built, by B55's A0), breakout A starts an Engine_Grid sequence. Against B56:
// - b55-init's not-built refusal (its line and its two comment lines) is replaced by a marked block that resets the re-entry
//   key, so the OnInit lines after it keep their numbers (controller/studio_ea_init_rules.py's tables);
// - line 5070 (B50's ATR handles for the single engine) is widened to BRK_Start_Seq (ruling Q6: create, do not refuse);
// - GoatBrkSignal records the bar it read and the levels in marked lines; SignalEntryTrigger's two signal blocks each gain
//   a guarded skip before the start chain and a guarded record after it, every one behind `BRK_Start_Seq`; the helpers and
//   the globals sit in brk-start-seq blocks, and every helper returns at once with the switch off.
// The B57 assembly (goatai#2943 7237988754: identity V1.49-BETA17-57, marker B57, B56's pattern) replaces B56's two identity
// defines with B57's: the one unmarked change (the build ID names no marker), each once, B56's listed in REMOVED and gone.
// test_b56_no_drift.cjs now proves B56's own tree (as test_b55_no_drift.cjs proves B55's), so the chain
// B49a -> B50 -> B53 -> B54 -> B55 -> B56 -> tree is checked end to end.
// VISIBILITY, NOT NEUTRALITY: this guard proves that every B57 change is marked, listed and reviewable. handle-reset touches
// no trading path: it changes how four functions close the tester fitness file, the equity CSV and the SET file.
// brk-start-seq is a trading path with the switch on (scripts/test_b57_brk_start_seq.cjs); with it off, scripts/test_b57_parity.cjs
// proves the parity with B56 on the harness fixtures (and the native Banker parity on the final EX5 is owed, as for every build).
// B58 line (goatai docs/preregs/loser-backcast-20261203.md section 8, storage item 6: account-rows): this guard now proves
// B57's own tree, read from its compiled commit (claude-pc/b57-line 63b7876c, the compile receipt's source_head, whose 42 sources
// hash to candidate-builds/beta17-B57/identity.json), and that the working tree descends from it, as test_b56_no_drift.cjs proves
// B56's. scripts/test_b58_no_drift.cjs proves the working tree against B57, so the chain B49a -> B50 -> B53 -> B54 -> B55 -> B56
// -> B57 -> tree is checked end to end.
'use strict';
const path=require('node:path'),crypto=require('node:crypto'),fs=require('node:fs'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=path.join(__dirname,'..'),B56_SOURCE='5a07056fce93b00656d5a45d7fe36d543660032d';
// Each item PR adds the files it changes, so the review sees the list grow. handle-reset and brk-start-seq change the
// entrypoint; so does the B57 assembly (its own build ID and marker).
const CHANGED=['GOAT V1.49.mq5'];
const ADDED=[];
// Every B56 line a changed hunk removes, verbatim (trimmed), per file.
const REMOVED={
 // handle-reset: the seven closes that kept the handle's number (and OnTesterInit's unchecked write).
 'GOAT V1.49.mq5':[
  'if(FileCSV_handle!=INVALID_HANDLE) FileClose(FileCSV_handle);',
  'if(FileSET_handle!=INVALID_HANDLE) FileClose(FileSET_handle);',
  'FileWrite(FileTester_handle,0.02);',
  'FileClose(FileTester_handle);',
  'string stored=FileReadString(FileTester_handle); FileClose(FileTester_handle);',
  'if(FileTester_handle!=INVALID_HANDLE) {FileWrite(FileTester_handle,fitness); FileClose(FileTester_handle);}',
  'if(FileCSV_handle    != INVALID_HANDLE) {FileClose(FileCSV_handle);     Sleep(100);}',
  'if(FileTester_handle != INVALID_HANDLE) {FileClose(FileTester_handle);  Sleep(100);}',
  // brk-start-seq: B55's not-built refusal and its comment (spec 3.7: PR A's commit removes it), and line 5070 widened (Q6).
  '// B55 (A0, spec 3.7): this tree has no sequence start path yet, so the switch is refused outright, in the tester and on a',
  '// live chart. PR A\'s commit that adds the path removes this line (as b54-init\'s not-built lines went; scripts/test_b55_init.cjs).',
  'if(BRK_Start_Seq)                                        {Alert("Initialization Failed: BRK_Start_Seq=true is not built in this build yet (it has no sequence start path)."); return INIT_FAILED;}',
  'if(Engine_Mode==Engine_Single && !(Grid_Size<0||LP_Size_<0||SL_Pips_<0||TP_Pips_<0||TSL_Size_<0||Grid_Min_<0||Grid_Max_<0)) // the grid\'s ATR gate above did not create the handles',
  // The B57 assembly: its own build ID and marker replace B56's.
  '#define   GOAT_BUILD_ID "V1.49-BETA17-56"','#define   GOAT_BUILD_MARKER "B56"',
 ],
};
// The B57 assembly (as test_b56_no_drift.cjs's IDENTITY_LINES for B56): B57's own build ID and marker replace B56's. They
// are the one unmarked change (the build ID names no marker); each appears exactly once, and B56's are in REMOVED and gone.
const IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-57"','#define   GOAT_BUILD_MARKER "B57"'];
const B56_IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-56"','#define   GOAT_BUILD_MARKER "B56"'];
const HANDLES=['FileTester_handle','FileCSV_handle','FileSET_handle'];
const sha=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const git=args=>execFileSync('git',args,{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']});
// .mq5/.mqh check out as CRLF (.gitattributes), so a blob hashes as the tree would.
const checkedOut=(name,data)=>/\.mq[5h]$/.test(name)?Buffer.from(data.toString('utf8').replace(/\r\n/g,'\n').replace(/\n/g,'\r\n'),'utf8'):data;
const bom=text=>text.replace(/^﻿/,'');
// B58 line: B57's files as its compiled commit checks them out (the working tree is a B58 descendant; test_b58_no_drift.cjs reads it).
const B57_TREE='63b7876c2f28c2ee0543aaa730b0088c94ed802f';
const read=f=>checkedOut(f,git(['show',B57_TREE+':'+f]));
const existsAtB57=f=>{try{git(['cat-file','-e',B57_TREE+':'+f]);return true;}catch{return false;}};
git(['merge-base','--is-ancestor',B57_TREE,'HEAD']);   // throws unless the working tree descends from B57
git(['merge-base','--is-ancestor',B56_SOURCE,'HEAD']);   // throws unless the working tree descends from B56
const b56=JSON.parse(bom(git(['show',B56_SOURCE+':candidate-builds/beta17-B56/identity.json']).toString('utf8')));
let checks=0;

// 1. The baseline really is B56: its commit's blobs (checked out as the tree would be) hash to B56's identity, which the
// tree keeps unchanged.
for(const [f,h] of Object.entries(b56.sources)) assert.equal(sha(checkedOut(f,git(['show',B56_SOURCE+':'+f]))),h,'B56 source '+B56_SOURCE.slice(0,8)+' is the identity of '+f);
assert.equal(b56.build_id+' '+b56.build_marker,'V1.49-BETA17-56 B56');
assert.deepEqual(JSON.parse(bom(read('candidate-builds/beta17-B56/identity.json').toString('utf8'))),b56,'B56\'s identity file is unchanged');
checks++;

// 2. The compile closure: B56's files plus ADDED, nothing else.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){
  const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).toString('utf8').replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(existsAtB57(inc))todo.push(inc);}
 }
 return [...seen].sort();
}
const b56Mql=Object.keys(b56.sources).filter(f=>/\.mq[5h]$/.test(f)).sort();
assert.deepEqual(closure(),[...b56Mql,...ADDED].sort(),'the compile closure is B56\'s plus ADDED');
checks++;

// 3. Outside CHANGED, every B56 source is byte-identical; every CHANGED file did change and keeps BOM + CRLF.
for(const [f,h] of Object.entries(b56.sources)) if(!CHANGED.includes(f)) assert.equal(sha(read(f)),h,'unchanged since B56: '+f);
for(const f of CHANGED){
 assert.notEqual(sha(read(f)),b56.sources[f],'CHANGED lists only files that changed: '+f);
 const buf=read(f);assert.deepEqual([...buf.subarray(0,3)],[0xef,0xbb,0xbf],f+': UTF-8 with BOM');
 assert.ok(!/(^|[^\r])\n/.test(buf.toString('utf8')),f+': CRLF only');
}
checks++;

// 4. Every changed line is marked.
function markedBlocks(lines){
 const inBlock=new Array(lines.length).fill(false);let open=null;
 lines.forEach((line,i)=>{
  const begin=line.match(/\/\/ B57:begin (\S+)/),end=line.match(/\/\/ B57:end (\S+)/);
  if(begin){assert.equal(open,null,'nested B57 block at line '+(i+1));open=begin[1];}
  if(open!==null)inBlock[i]=true;
  if(end){assert.equal(end[1],open,'B57:end '+end[1]+' closes '+open+' at line '+(i+1));open=null;}
 });
 assert.equal(open,null,'unclosed B57 block '+open);
 return inBlock;
}
for(const f of CHANGED){
 const lines=bom(read(f).toString('utf8')).split(/\r\n/);
 const inBlock=markedBlocks(lines);
 const diff=git(['diff','--no-color','--no-ext-diff','-U0',B56_SOURCE,B57_TREE,'--',f]).toString('utf8').split('\n');
 let newLine=0,hunk=null;const hunks=[],removedLines=[];
 for(const line of diff){
  const h=line.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@/);
  if(h){hunk={added:[],removed:0};hunks.push(hunk);newLine=Number(h[1]);continue;}
  if(!hunk||line.startsWith('+++')||line.startsWith('---'))continue;
  if(line.startsWith('+')){hunk.added.push(newLine);newLine++;}
  else if(line.startsWith('-')){hunk.removed++;removedLines.push(line.slice(1).replace(/\r$/,'').trim());}
 }
 assert.ok(hunks.length>0,f+' differs from B56');
 for(const {added,removed} of hunks){
  assert.ok(added.length>0,f+': a pure deletion of '+removed+' B56 line(s) is unmarked');
  for(const n of added){const text=lines[n-1];assert.ok(/B57/.test(text)||inBlock[n-1]||(f==='GOAT V1.49.mq5'&&IDENTITY_LINES.includes(text)),f+':'+n+' changed since B56 without a B57 marker: '+text.trim());}
 }
 assert.deepEqual([...removedLines].sort(),[...(REMOVED[f]||[])].sort(),f+': the B56 lines removed are exactly REMOVED');
}
for(const f of Object.keys(REMOVED)) assert.ok(CHANGED.includes(f),'REMOVED names only CHANGED files: '+f);
{const main=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 for(const l of IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,1,'B57\'s identity line, once: '+l);
 for(const l of B56_IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,0,'B56\'s identity line is gone: '+l);}
checks++;

// 5. handle-reset: the helper, inside its block, closes only a valid handle and always resets it; every close of the three
// globals goes through it or resets on the same line.
{const lines=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 const begin=lines.indexOf('// B57:begin handle-reset'),end=lines.indexOf('// B57:end handle-reset');
 assert.ok(begin>0&&end>begin,'the handle-reset block exists');
 const block=lines.slice(begin,end+1);
 const def=block.indexOf('void GoatFileCloseReset(int &handle)');
 assert.ok(def>0,'GoatFileCloseReset(int &handle) is defined inside the block');
 assert.deepEqual(block.slice(def+1,def+5),['  {','   if(handle!=INVALID_HANDLE) FileClose(handle);','   handle=INVALID_HANDLE;','  }'],'the helper closes only a valid handle and always resets it');
 assert.equal(lines.filter(l=>/^\s*void\s+GoatFileCloseReset\s*\(/.test(l)).length,1,'the helper is defined once');
 for(const [i,l] of lines.entries()){
  const code=l.replace(/\/\/.*$/,'');
  for(const h of HANDLES) for(const m of code.matchAll(new RegExp('(?<![\\w:])FileClose\\(\\s*'+h+'\\s*\\)','g')))
   assert.ok(new RegExp('\\b'+h+'\\s*=\\s*INVALID_HANDLE').test(code.slice(m.index)),'GOAT V1.49.mq5:'+(i+1)+' closes '+h+' without resetting it: '+l.trim());
 }
 const calls=lines.filter(l=>/GoatFileCloseReset\(\s*(FileTester_handle|FileCSV_handle|FileSET_handle)\s*\)/.test(l.replace(/\/\/.*$/,''))).length;
 assert.equal(calls,7,'handle-reset replaces the seven closes (OnDeinit 2, OnTesterInit 1, OnTester 2, OnTesterDeinit 2)');
 checks++;}

// 6. brk-start-seq: the not-built refusal is gone (its alert nowhere in the entrypoint); B55's other b55-init lines stay; the
// OnInit block resets the key and sits where the refusal was, before the latch rebuild; line 5070 creates the ATR handles for
// the switch; the start path is guarded by the switch at each of its four call sites in SignalEntryTrigger; each helper
// returns at once while GoatBrkSeqOn() is false, and GoatBrkSeqOn() needs the switch; the new globals are written outside the
// blocks only by GoatBrkSignal's three marked lines, and read only inside the blocks.
{const lines=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 const text=lines.join('\n'),code=l=>l.replace(/\/\/.*$/,'');
 assert.ok(!text.includes('BRK_Start_Seq=true is not built in this build yet'),'the not-built refusal is gone');
 const blocks=[];lines.forEach((l,i)=>{if(l==='// B57:begin brk-start-seq')blocks.push([i]);if(l==='// B57:end brk-start-seq')blocks.at(-1).push(i);});
 assert.equal(blocks.length,3,'three brk-start-seq blocks: the globals, the helpers, the OnInit reset');
 const inBlock=i=>blocks.some(([a,b])=>i>=a&&i<=b);
 const init=lines.indexOf('// B55:begin b55-init'),initEnd=lines.indexOf('// B55:end b55-init');
 assert.deepEqual(lines.slice(initEnd-3,initEnd).map(l=>l.trim().replace(/;\s*\/\/.*$/,';')),['// B57:begin brk-start-seq','GoatBrkSeqReset();','// B57:end brk-start-seq'],
  'the OnInit block is b55-init\'s last, where the not-built line was');
 assert.equal(lines.slice(init,initEnd).filter(l=>/return INIT_(FAILED|PARAMETERS_INCORRECT);/.test(code(l))).length,4,'b55-init keeps its other four rules');
 assert.ok(initEnd<lines.findIndex(l=>/^\s*GoatBrkLatchRebuild\(\);/.test(l)),'the reset comes before the latch rebuild');
 assert.equal(lines.filter(l=>/^\s*if\(\(Engine_Mode==Engine_Single \|\| BRK_Start_Seq\) && !\(Grid_Size<0\|\|LP_Size_<0\|\|SL_Pips_<0\|\|TP_Pips_<0\|\|TSL_Size_<0\|\|Grid_Min_<0\|\|Grid_Max_<0\)\)/.test(l)).length,1,
  'line 5070 creates the handles for the single engine or the switch, when the grid\'s ATR gate did not');
 const calls=lines.map((l,i)=>[i,code(l)]).filter(([i,c])=>/GoatBrkSeq(Skip|Started)\(/.test(c)&&!inBlock(i));
 assert.deepEqual(calls.map(([,c])=>c.trim().replace(/^if\((BRK_Start_Seq)( && GoatBrkSeqSkip\(OP_(BUY|SELL)\)\) \{\} else| ?\) GoatBrkSeqStarted\(OP_(BUY|SELL),.*)$/,'$1 guarded')),
  ['BRK_Start_Seq guarded','BRK_Start_Seq guarded','BRK_Start_Seq guarded','BRK_Start_Seq guarded'],'four call sites, each behind the switch: '+calls.map(([i])=>i+1).join(','));
 const body=name=>{const s=lines.findIndex(l=>new RegExp('^\\w+\\s+'+name+'\\(').test(l));assert.ok(s>0&&inBlock(s),name+' is defined in a brk-start-seq block');return lines.slice(s+1,s+4).map(l=>l.trim());};
 assert.equal(body('GoatBrkSeqOn')[1],'return(BRK_Start_Seq && Engine_Mode!=Engine_Single && BRK_Mode!=BRK_Disabled);','GoatBrkSeqOn needs the switch');
 assert.equal(body('GoatBrkSeqSkip')[1],'if(!GoatBrkSeqOn()) return false;','GoatBrkSeqSkip returns at once with the switch off');
 assert.equal(body('GoatBrkSeqStarted')[1],'if(!GoatBrkSeqOn() || (started&3)==0) return;','GoatBrkSeqStarted returns at once with the switch off');
 const outside=lines.map((l,i)=>[i,code(l)]).filter(([i,c])=>/\bg_GoatBrk(Sig(Bar|Close|Level)|SeqBar)\b/.test(c)&&!inBlock(i));
 assert.equal(outside.length,3,'GoatBrkSignal\'s three marked lines are the only uses outside the blocks: '+outside.map(([i])=>i+1).join(','));
 for(const [i,c] of outside) assert.ok(/^\s*(g_GoatBrkSig(Bar|Close|Level\[OP_(BUY|SELL)\])=[^;=]+;\s*)+$/.test(c.replace(/=g_GoatBrkSigLevel\[OP_SELL\]=/,'=')),'GOAT V1.49.mq5:'+(i+1)+' only writes them: '+c.trim());
 checks++;}

// 7. The input contract is B56's: no input added or changed, and the pins match the header and entrypoint. handle-reset,
// brk-start-seq and the assembly's identity lines move the entrypoint's hash, so main_sha256 is re-pinned; every other field
// of dependencies.json is B56's.
const deps=JSON.parse(bom(read('controller/contracts/v149/dependencies.json').toString('utf8')));
assert.equal(deps.header_sha256,sha(read('GOAT_Inputs_Definitions.mqh')),'dependencies.json pins this header');
assert.equal(deps.main_sha256,sha(read('GOAT V1.49.mq5')),'dependencies.json pins this entrypoint');
assert.deepEqual({...deps,main_sha256:null},{...JSON.parse(bom(git(['show',B56_SOURCE+':controller/contracts/v149/dependencies.json']).toString('utf8'))),main_sha256:null},
 'dependencies.json is B56\'s but for the entrypoint pin');
assert.deepEqual(JSON.parse(bom(read('controller/contracts/v149/inputs.json').toString('utf8'))),
 JSON.parse(bom(git(['show',B56_SOURCE+':controller/contracts/v149/inputs.json']).toString('utf8'))),'inputs.json is B56\'s');
checks++;

console.log('b57_no_drift: '+checks+' checks passed (B57 tree '+B57_TREE.slice(0,8)+' vs B56 '+B56_SOURCE.slice(0,8)+', changed: '+CHANGED.join(', ')+(ADDED.length?'; added: '+ADDED.join(', '):'')+'; handle-reset: 7 closes; brk-start-seq: 3 blocks, 4 guarded call sites; identity V1.49-BETA17-57 B57)');
