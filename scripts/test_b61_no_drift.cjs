// B61 no-drift guard. B61 = B60 (V1.49-BETA17-60, compiled from claude-pc/b60-hourly-marks c6cad38c, the compile receipt's
// source_head; its source hashes are committed in candidate-builds/beta17-B60/identity.json, 405c5922) plus one reviewed,
// marked item, event-rows: a research build for the loss backcast only (Claude-Mac goatai#3136 7601056465). The sinput
// Sequence_Export_Event_Rows ("all", the default, B60's output; "live" the only other value) lets an event frame write a
// marks row only for a sequence live in it (logically active, holding lots, or with a lifecycle row or a deal since the
// previous event frame); a row not written advances the ordinal and the row count as if written. Against B60:
// - every file of B60's compile closure outside CHANGED is byte-identical to B60; the closure gains no file;
// - in the CHANGED files every line added or replaced since B60 carries the marker "B61" or sits inside a
//   "// B61:begin <item>" ... "// B61:end <item>" block; pure deletions are refused; every B60 line removed is in REMOVED;
// - B61's two identity defines replace B60's (the build ID line is the one unmarked change);
// - the controller's v149 input contract is B60's: the sinput sits beside the other Sequence_Export_* inputs in
//   GOAT_SequencePackage.mqh, outside the contract header, so inputs.json and the header pin are B60's; RunAndStoreSet names
//   the input, so main_sha256 is re-pinned;
// - event-rows: its own shape (section 5).
// VISIBILITY, NOT NEUTRALITY: this guard proves every change is marked, listed and reviewable. Behaviour is
// scripts/test_b61_event_rows.cjs (at "all" every capture byte is B60's; at "live" only the non-live event rows, two
// completion.csv footers and two manifest sampling keys differ). The native proof is gate 5 on T3.
'use strict';
const path=require('node:path'),crypto=require('node:crypto'),fs=require('node:fs'),assert=require('node:assert/strict'),{execFileSync}=require('node:child_process');
const ROOT=path.join(__dirname,'..'),B60_SOURCE='c6cad38c82e74cc8ae7c49ac501746d5b0b33803';
// candidate-builds/beta17-B60 was committed after the compile (405c592, the candidate folder and pinned row).
const B60_IDENTITY_COMMIT='405c59226097492aa46ca09f558f037f6b8a13a2';
// event-rows: the sinput (package), the capture (export), the managed-launch readback (setting compare), the child audit,
// and RunAndStoreSet naming it with the identity (entrypoint).
const CHANGED=['GOAT V1.49.mq5','GOATPortfolioChildAudit.mqh','GOATStudioSettingCompare.mqh','GOAT_SequenceExport.mqh','GOAT_SequencePackage.mqh'];
const ADDED=[];
const REMOVED={
 'GOAT V1.49.mq5':['#define   GOAT_BUILD_ID "V1.49-BETA17-60"','#define   GOAT_BUILD_MARKER "B60"'],
};
const IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-61"','#define   GOAT_BUILD_MARKER "B61"'];
const B60_IDENTITY_LINES=['#define   GOAT_BUILD_ID "V1.49-BETA17-60"','#define   GOAT_BUILD_MARKER "B60"'];
// Preserve B61's own closure at its compiled tree. The DW1 guard below
// compares every current input with the development base independently.
const B61_TREE='9ece4a5003535e09c4e1748a751afb0aa3ededce';
const read=f=>checkedOut(f,git(['show',B61_TREE+':'+f]));
const sha=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const git=args=>execFileSync('git',args,{cwd:ROOT,maxBuffer:64<<20,stdio:['ignore','pipe','ignore']});
// .mq5/.mqh check out as CRLF (.gitattributes), so a blob hashes as the tree would.
const checkedOut=(name,data)=>/\.mq[5h]$/.test(name)?Buffer.from(data.toString('utf8').replace(/\r\n/g,'\n').replace(/\n/g,'\r\n'),'utf8'):data;
const bom=text=>text.replace(/^﻿/,'');
git(['merge-base','--is-ancestor',B60_SOURCE,'HEAD']);   // throws unless the working tree descends from B60
git(['merge-base','--is-ancestor',B60_IDENTITY_COMMIT,'HEAD']);
const b60=JSON.parse(bom(git(['show',B60_IDENTITY_COMMIT+':candidate-builds/beta17-B60/identity.json']).toString('utf8')));
let checks=0;

// 1. The baseline really is B60.
for(const [f,h] of Object.entries(b60.sources)) assert.equal(sha(checkedOut(f,git(['show',B60_SOURCE+':'+f]))),h,'B60 source '+B60_SOURCE.slice(0,8)+' is the identity of '+f);
assert.equal(b60.build_id+' '+b60.build_marker,'V1.49-BETA17-60 B60');
assert.equal(JSON.parse(bom(read('candidate-builds/beta17-B60/compile-receipt.json').toString('utf8'))).source_head,B60_SOURCE,'B60 was compiled from '+B60_SOURCE.slice(0,8));
assert.deepEqual(JSON.parse(bom(read('candidate-builds/beta17-B60/identity.json').toString('utf8'))),b60,'B60\'s identity file is unchanged');
// The B61 candidate folder, added after the one compile as B60's was (ed63479): B61 built on B60's compiled commit.
git(['merge-base','--is-ancestor',B61_TREE,'HEAD']);
if(fs.existsSync(path.join(ROOT,'candidate-builds','beta17-B61'))){
 const b61=JSON.parse(bom(fs.readFileSync(path.join(ROOT,'candidate-builds/beta17-B61/identity.json')).toString('utf8')));
 assert.equal(b61.build_id+' '+b61.build_marker,'V1.49-BETA17-61 B61');
 assert.equal(b61.source_base,B60_SOURCE,'B61 is built on B60\'s compiled commit');
}
checks++;

// 2. The compile closure: B60's files plus ADDED, nothing else.
function closure(){
 const seen=new Set(),todo=['GOAT V1.49.mq5'];
 while(todo.length){
  const f=todo.pop();if(seen.has(f))continue;seen.add(f);
  const text=read(f).toString('utf8').replace(/\/\*[\s\S]*?\*\//g,'').replace(/\/\/[^\n]*/g,'');
  for(const m of text.matchAll(/^\s*#include\s+"([^"]+)"/gm)){const inc=m[1].replace(/\\/g,'/');if(fs.existsSync(path.join(ROOT,inc)))todo.push(inc);}
 }
 return [...seen].sort();
}
const b60Mql=Object.keys(b60.sources).filter(f=>/\.mq[5h]$/.test(f)).sort();
assert.deepEqual(closure(),[...b60Mql,...ADDED].sort(),'the compile closure is B60\'s plus ADDED');
checks++;

// 3. Outside CHANGED every B60 source is byte-identical; every CHANGED file did change and keeps BOM + CRLF.
for(const [f,h] of Object.entries(b60.sources)) if(!CHANGED.includes(f)) assert.equal(sha(read(f)),h,'unchanged since B60: '+f);
for(const f of CHANGED){
 assert.ok(f in b60.sources,'CHANGED lists only B60 sources: '+f);
 assert.notEqual(sha(read(f)),b60.sources[f],'CHANGED lists only files that changed: '+f);
 const buf=read(f);assert.deepEqual([...buf.subarray(0,3)],[0xef,0xbb,0xbf],f+': UTF-8 with BOM');
 assert.ok(!/(^|[^\r])\n/.test(buf.toString('utf8')),f+': CRLF only');
}
checks++;

// 4. Every changed line is marked; the identity lines are B61's.
function markedBlocks(lines){
 const inBlock=new Array(lines.length).fill(false);let open=null;
 lines.forEach((line,i)=>{
  const begin=line.match(/\/\/ B61:begin (\S+)/),end=line.match(/\/\/ B61:end (\S+)/);
  if(begin){assert.equal(open,null,'nested B61 block at line '+(i+1));open=begin[1];}
  if(open!==null)inBlock[i]=true;
  if(end){assert.equal(end[1],open,'B61:end '+end[1]+' closes '+open+' at line '+(i+1));open=null;}
 });
 assert.equal(open,null,'unclosed B61 block '+open);
 return inBlock;
}
const addedLines={},addedAt={};
for(const f of CHANGED){
 const lines=bom(read(f).toString('utf8')).split(/\r\n/);
 const inBlock=markedBlocks(lines);
 const diff=git(['diff','--no-color','--no-ext-diff','-U0',B60_SOURCE,B61_TREE,'--',f]).toString('utf8').split('\n');
 let newLine=0,hunk=null;const hunks=[],removedLines=[];
 for(const line of diff){
  const h=line.match(/^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@/);
  if(h){hunk={added:[],removed:0};hunks.push(hunk);newLine=Number(h[1]);continue;}
  if(!hunk||line.startsWith('+++')||line.startsWith('---'))continue;
  if(line.startsWith('+')){hunk.added.push(newLine);newLine++;}
  else if(line.startsWith('-')){hunk.removed++;removedLines.push(line.slice(1).replace(/\r$/,'').trim());}
 }
 assert.ok(hunks.length>0,f+' differs from B60');
 addedLines[f]=[];addedAt[f]=[];
 for(const {added,removed} of hunks){
  assert.ok(added.length>0,f+': a pure deletion of '+removed+' B60 line(s) is unmarked');
  for(const n of added){const text=lines[n-1];addedLines[f].push(text);addedAt[f].push(n-1);assert.ok(/B61/.test(text)||inBlock[n-1]||(f==='GOAT V1.49.mq5'&&IDENTITY_LINES.includes(text)),f+':'+n+' changed since B60 without a B61 marker: '+text.trim());}
 }
 assert.deepEqual([...removedLines].sort(),[...(REMOVED[f]||[])].sort(),f+': the B60 lines removed are exactly REMOVED');
}
for(const f of Object.keys(REMOVED)) assert.ok(CHANGED.includes(f),'REMOVED names only CHANGED files: '+f);
{const main=bom(read('GOAT V1.49.mq5').toString('utf8')).split('\r\n');
 for(const l of IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,1,'B61\'s identity line, once: '+l);
 for(const l of B60_IDENTITY_LINES) assert.equal(main.filter(x=>x===l).length,0,'B60\'s identity line is gone: '+l);
 assert.equal(main.filter(l=>/^#define\s+GOAT_BUILD_(ID|MARKER)\b/.test(l)).length,2,'one build ID and one marker define');}
checks++;

// 5. event-rows.
{const lines=f=>bom(read(f).toString('utf8')).split('\r\n');
 const code=l=>l.replace(/\/\/.*$/,'');
 const blocks=(ls,item)=>{const out=[];ls.forEach((l,i)=>{if(l.trim()==='// B61:begin '+item)out.push([i]);if(l.trim()==='// B61:end '+item)out.at(-1).push(i);});return out;};
 const body=(ls,[a,b])=>ls.slice(a,b+1).filter(l=>!/^\s*\/\//.test(l));
 const inBlocks=(bs,i)=>bs.some(([a,b])=>i>=a&&i<=b);
 const uses=(ls,name)=>ls.map((l,i)=>[i,code(l)]).filter(([,c])=>new RegExp('\\b'+name+'\\b').test(c));
 // 5a. The sinput: one declaration, string, default "all", right after B60's marks-interval block; nothing else in the package.
 {const ls=lines('GOAT_SequencePackage.mqh'),bs=blocks(ls,'event-rows');
  assert.equal(bs.length,1,'one event-rows block in GOAT_SequencePackage.mqh');
  assert.equal(ls[bs[0][0]-1],'// B60:end marks-interval','the block follows B60\'s marks-interval input, the last Sequence_Export_* input');
  assert.deepEqual(body(ls,bs[0]),['sinput string Sequence_Export_Event_Rows="all";'],'the block declares only the sinput, default "all", with no trailing comment');
  assert.equal(ls.filter(l=>/^\s*(sinput|input)\b/.test(l)&&/Sequence_Export_Event_Rows/.test(l)).length,1,'declared once');
  assert.deepEqual(addedLines['GOAT_SequencePackage.mqh'],ls.slice(bs[0][0],bs[0][1]+1),'the block is the only change');}
 // 5b. The capture.
 {const ls=lines('GOAT_SequenceExport.mqh'),bs=blocks(ls,'event-rows');
  assert.equal(bs.length,6,'six event-rows blocks: the counter, the live-frame flag, the row skip, the clear, the init check, the completion footers');
  const fn=sig=>{const a=ls.findIndex(l=>l.startsWith(sig));const b=ls.findIndex((l,i)=>i>a&&l==='  }');assert.ok(a>0&&b>a,'missing '+sig);return [a,b];};
  const within=([a,b],[x,y])=>x>a&&y<b;
  // the struct field: last in GOAT_TRACE_SEQUENCE, so every B60 field keeps its place
  const struct=ls.indexOf('struct GOAT_TRACE_SEQUENCE');
  const field=ls.findIndex(l=>/\bstate_changed;/.test(code(l)));
  assert.ok(struct>=0&&field>struct&&ls[field+1]==='  };','the flag is the struct\'s last field');
  assert.equal(code(ls[field]).trim(),'bool state_changed;');
  assert.ok(ls[field].includes('// B61 event-rows:'),'the field line is marked');
  // the counter
  assert.deepEqual(body(ls,bs[0]),['ulong g_trace_event_rows_skipped=0;'],'the counter block');
  assert.equal(ls[bs[0][0]-1],'// B60:end marks-interval','after B60\'s counter');
  // Every lifecycle row sets the flag, on the line after its write: allocated, active, first_real, end. So does every deal,
  // unconditionally, on the line after GoatTraceDeal accumulates its profit, commission, fee and swap (before its deals.csv
  // row): a row's values change only through a deal, a lifecycle row or a position.
  const lifecycle=ls.map((l,i)=>[i,code(l)]).filter(([,c])=>/FileWrite\(g_trace_files\[1\],\+\+g_trace_ordinal,/.test(c));
  assert.equal(lifecycle.length,4,'four lifecycle row writes');
  const sets=ls.map((l,i)=>[i,code(l)]).filter(([,c])=>/state_changed=true;/.test(c));
  const kinds=['allocated','active','first_real','end'];
  assert.equal(sets.length,5,'five places set the flag: four lifecycle rows and every deal');
  const accumulated=ls.findIndex(l=>code(l).trimEnd()==='   g_trace_sequences[index].fee+=fee;g_trace_sequences[index].swap+=swap;');
  assert.ok(accumulated>0&&within(fn('void GoatTraceDeal('),[accumulated,accumulated+1]),'the accumulation is in GoatTraceDeal');
  assert.equal(code(ls[accumulated-1]).trimEnd(),'   g_trace_sequences[index].profit+=profit;g_trace_sequences[index].commission+=commission;','after the profit and commission');
  const deal=accumulated+1;
  assert.equal(code(ls[deal]).trimEnd(),'   g_trace_sequences[index].state_changed=true;','the deal flag: right after the accumulation, at the top level of GoatTraceDeal (every deal)');
  assert.ok(ls[deal].trimEnd().endsWith('// B61 event-rows: deal'),'marked deal');
  assert.ok(ls[deal+1].startsWith('   GoatTraceWritten(FileWrite(g_trace_files[3],++g_trace_ordinal,'),'before the deals.csv row');
  assert.ok(sets.some(([i])=>i===deal),'one of the five');
  sets.filter(([i])=>i!==deal).forEach(([i],k)=>{
   const write=lifecycle[k][0];let last=write;while(!code(ls[last]).trimEnd().endsWith(';'))last++;
   assert.equal(i,last+1,'the flag is set on the line right after lifecycle write '+(k+1));
   assert.ok(ls.slice(write,last+1).join(' ').includes('"'+kinds[k]+'"'),'lifecycle write '+(k+1)+' is "'+kinds[k]+'"');
   assert.ok(ls[i].trimEnd().endsWith('// B61 event-rows: '+kinds[k]),'marked '+kinds[k]);
  });
  // GoatTraceMarks: the live-frame flag before the sequence loop; the skip right before the marks write, after B60's skip;
  // the clear right after the loop.
  const marks=fn('void GoatTraceMarks(');
  assert.ok(within(marks,bs[1])&&within(marks,bs[2])&&within(marks,bs[3]),'the three blocks are in GoatTraceMarks');
  assert.deepEqual(body(ls,bs[1]).map(l=>l.trim()),['bool live_frame=(Sequence_Export_Event_Rows=="live" && (reason=="event" || reason=="initial"));'],'only an event frame leaves rows out');
  assert.equal(ls[bs[1][1]+1],'   for(int i=0;i<count;++i)','right before the sequence loop');
  assert.deepEqual(body(ls,bs[2]).map(l=>l.trim()),['if(live_frame && !g_trace_sequences[i].logical_active && lots[i]==0.0 && !g_trace_sequences[i].state_changed)',
   '{++g_trace_ordinal;g_trace_rows++;g_trace_event_rows_skipped++;continue;}'],'the skip: not active, no lots, no state change; one ordinal, one row, as GoatTraceWritten and the ++g_trace_ordinal of the write');
  assert.equal(ls[bs[2][0]-1],'      // B60:end marks-interval','after B60\'s skip: a skipped minute frame is never counted twice');
  assert.equal(ls[bs[2][0]-4],'      if(!g_trace_sequences[i].logical_active && lots[i]==0.0 && reason=="minute") continue;','after the inactive-sequence and virtual skips');
  assert.ok(ls[bs[2][1]+1].startsWith('      GoatTraceWritten(FileWrite(g_trace_files[4],++g_trace_ordinal,stamp,'),'right before the marks write');
  assert.deepEqual(body(ls,bs[3]).map(l=>l.trim()),['if(reason=="event" || reason=="initial") for(int i=0;i<count;++i) g_trace_sequences[i].state_changed=false;'],'the clear: every event frame');
  assert.equal(ls[bs[3][0]-1],'     }','right after the sequence loop');
  assert.ok(ls[bs[3][1]+1].startsWith('   double balance=AccountInfoDouble(ACCOUNT_BALANCE)'),'before the account row');
  // GoatTraceInit refuses any other value.
  const init=fn('bool GoatTraceInit()');
  assert.ok(within(init,bs[4]),'the init check is in GoatTraceInit');
  assert.deepEqual(body(ls,bs[4]).map(l=>l.trim()),['if(Sequence_Export_Event_Rows!="all" && Sequence_Export_Event_Rows!="live") {Print("Invalid Sequence_Export_Event_Rows (all or live)");return false;}'],'all or live only');
  assert.equal(ls[bs[4][0]-1].trim(),'// B60:end marks-interval','after B60\'s init check');
  // completion.csv: the two footers only off the default, after B60's footers.
  assert.deepEqual(body(ls,bs[5]).map(l=>l.trim()),['if(Sequence_Export_Event_Rows!="all")','{','GOAT_SEQ_FOOTER("event_rows",Sequence_Export_Event_Rows)','GOAT_SEQ_FOOTER("event_rows_skipped",g_trace_event_rows_skipped)','}'],'the footers only off the default');
  assert.equal(ls[bs[5][0]-1].trim(),'// B60:end marks-interval','after B60\'s footers');
  assert.equal(ls[bs[5][1]+1].trim(),'GOAT_SEQ_FOOTER("native_final_balance",AccountInfoDouble(ACCOUNT_BALANCE))');
  // manifest.json: one marked line, between B60's line and B58's account-rows line, which still closes the sampling block.
  const m=ls.findIndex(l=>l.includes('(Sequence_Export_Event_Rows=="all" ? "" : '));
  assert.equal(ls[m].trim(),'(Sequence_Export_Event_Rows=="all" ? "" : ",\\"eventRows\\":"+GoatSeqJson(Sequence_Export_Event_Rows)+",\\"eventRowsSkipped\\":"+(string)g_trace_event_rows_skipped)+ // B61 event-rows');
  assert.ok(ls[m-1].trim().startsWith('(Sequence_Export_Marks_Seconds==60 ? "" : ')&&ls[m-1].trim().endsWith('// B60 marks-interval'),'after B60\'s marks-interval line');
  assert.ok(ls[m+1].trim().startsWith('(Sequence_Export_Account_Rows ? "" : ')&&ls[m+1].trim().endsWith('+"},"+ // B58 account-rows'),'before B58\'s account-rows line, which closes the block');
  // Outside its blocks the item adds the field, the five flag lines and the manifest line; it adds its blocks whole.
  assert.deepEqual(addedAt['GOAT_SequenceExport.mqh'].filter(i=>!inBlocks(bs,i)),[field,...sets.map(([i])=>i),m].sort((x,y)=>x-y),'outside its blocks: the field, the five flags and the manifest line');
  assert.deepEqual(addedAt['GOAT_SequenceExport.mqh'].filter(i=>inBlocks(bs,i)),bs.flatMap(([a,b])=>Array.from({length:b-a+1},(_,k)=>a+k)),'and its six blocks whole');
  assert.equal(uses(ls,'Sequence_Export_Event_Rows').length,5,'the input is read on five lines: the live-frame flag, the init check, the footers\' condition and value, the manifest');
  assert.equal(uses(ls,'state_changed').length,8,'the flag: declared, set five times, read once, cleared once');
  assert.equal(uses(ls,'live_frame').length,2,'the live-frame flag: set once, read once');
  assert.equal(ls.filter(l=>/g_trace_event_rows_skipped\+\+/.test(code(l))).length,1,'the skip is the only increment');
  assert.equal(ls.filter(l=>l==='   if(g_trace_bytes>536870912) {GoatTraceFail("512 MiB capture resource limit exceeded");g_trace_enabled=false;}').length,1,'the 512 MiB bound is B60\'s');
  assert.ok(ls.includes('#define GOAT_TRACE_MARKS_DOWNSAMPLE_ROWS 1000000')&&ls.includes('#define GOAT_TRACE_MARKS_COARSE_SECONDS  300'),'the downsample constants are B60\'s');}
 // 5c. The managed-launch readback: an observed Sequence_Export_Event_Rows the wanted INI does not carry is accepted only at
 // its default.
 {const ls=lines('GOATStudioSettingCompare.mqh');
  const hit=ls.filter(l=>/Sequence_Export_Event_Rows/.test(l));
  assert.deepEqual(hit.map(l=>code(l).trim()),['if(identity=="[TesterInputs]|Sequence_Export_Event_Rows") return value=="all";'],'accepted at all only');
  const fixed=ls.findIndex(l=>l==='bool GoatStudioFixedInternal(const string identity,const string value)'),config=ls.findIndex(l=>l==='bool GoatStudioConfigOnly(const string identity,const string value)');
  assert.ok(ls.indexOf(hit[0])>fixed&&ls.indexOf(hit[0])<config,'in GoatStudioFixedInternal');
  assert.ok(ls[ls.indexOf(hit[0])-1].includes('Sequence_Export_Marks_Seconds'),'after B60\'s marks-interval line');
  assert.deepEqual(addedLines['GOATStudioSettingCompare.mqh'],hit,'the one line is the only change');}
 // 5d. The child audit: a child that carries the input while the SET does not must hold "all".
 {const ls=lines('GOATPortfolioChildAudit.mqh'),bs=blocks(ls,'event-rows');
  assert.equal(bs.length,1,'one event-rows block in the child audit');
  const b=ls.slice(bs[0][0],bs[0][1]+1).map(l=>code(l).trim()).filter(Boolean);
  assert.ok(b.includes('{if(!GoatChildAuditAdd(names,values,"Sequence_Export_Event_Rows","all")) return false;b61_found=true;}'),'the default it must hold is all');
  assert.equal(ls[bs[0][0]-1].trim(),'// B60:end marks-interval','after B60\'s marks-interval rule');
  assert.equal(ls[bs[0][1]+1].trim(),'// B58:begin headless','before B58\'s headless block');
  assert.deepEqual(addedLines['GOATPortfolioChildAudit.mqh'],ls.slice(bs[0][0],bs[0][1]+1),'the block is the only change');}
 // 5e. RunAndStoreSet names the input at "all" for every export, so an export never runs at a "live" the terminal kept from a
 // hold-up capture (MT5 runs an omitted input at its last value, GOAT-EA#250).
 {const ls=lines('GOAT V1.49.mq5');
  const hit=ls.map((l,i)=>[i,l]).filter(([,l])=>/Sequence_Export_Event_Rows/.test(l));
  assert.equal(hit.length,1,'the entrypoint names the input once');
  const [i,l]=hit[0];
  assert.equal(code(l).trim(),'mode="Sequence_Export_Event_Rows=all\\n"+mode;','at all');
  assert.ok(ls[i-1].trim().startsWith('mode="Sequence_Export_Marks_Seconds=60\\n"+mode;'),'after B60\'s marks-interval line');
  const run=ls.findIndex(x=>/^int RunAndStoreSet\(/.test(x));
  assert.ok(run>0&&i>run&&i<ls.findIndex((x,j)=>j>run&&/^\s*if\(!StartTester\(rowInd,mode,reportMode,startAttempts\)\)/.test(x)),'in RunAndStoreSet, before StartTester');
  assert.deepEqual(addedAt['GOAT V1.49.mq5'].map(j=>ls[j]).filter(x=>!IDENTITY_LINES.includes(x)),[l],'the one line and the identity are the only changes to the entrypoint');}
 checks++;}

// 6. The input contract is B60's but for the entrypoint pin.
const deps=JSON.parse(bom(read('controller/contracts/v149/dependencies.json').toString('utf8')));
assert.equal(deps.header_sha256,sha(read('GOAT_Inputs_Definitions.mqh')),'dependencies.json pins this header');
assert.equal(deps.main_sha256,sha(read('GOAT V1.49.mq5')),'dependencies.json pins this entrypoint');
assert.deepEqual({...deps,main_sha256:null},{...JSON.parse(bom(git(['show',B60_SOURCE+':controller/contracts/v149/dependencies.json']).toString('utf8'))),main_sha256:null},
 'dependencies.json is B60\'s but for the entrypoint pin');
assert.deepEqual(JSON.parse(bom(read('controller/contracts/v149/inputs.json').toString('utf8'))),
 JSON.parse(bom(git(['show',B60_SOURCE+':controller/contracts/v149/inputs.json']).toString('utf8'))),'inputs.json is B60\'s');
checks++;

console.log('b61_no_drift: '+checks+' checks passed (B60 '+B60_SOURCE.slice(0,8)+', changed: '+CHANGED.join(', ')+'; event-rows: sinput default all, all or live, a skipped row keeps ordinal and rows, footers and sampling keys only off the default; identity V1.49-BETA17-61 B61)');

// Continue from the preserved B61 tree to the DW1 source and decision trace.
require('./test_decision_windows.cjs');
require('./test_decision_windows_exact.cjs');
