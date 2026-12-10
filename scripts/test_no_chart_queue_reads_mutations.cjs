// Proofs for scripts/test_no_chart_queue_reads.cjs (B58 source check v2). Run from the GOAT-EA worktree:
//   node scripts/test_no_chart_queue_reads_mutations.cjs [--root DIR] [--include DIR] [--keep]
//
// 1. The clean fixture (scripts/fixtures/no_chart_queue_reads/clean): PASS as written. Each injected gate call FAILS:
//    a forbidden call in OnTick, in a helper reached only from OnTimer, inside a #define used on the path and inside an
//    .mqh class method. A throttled chart write, a bounded series read and an unclassified builtin still PASS and are
//    reported (v2: report only, Claude-Mac goatai#2943 7469700707); a free GlobalVariable read is not reported.
//    Forbidden names in comments, in string literals and in a function no root reaches still PASS. Local receivers resolve by lexical scope: a name reused in
//    another block, a shadowing inner block, a call after an inner block ends, a for-loop declaration, an if or while
//    condition declaration (it ends with its statement, else branch included). A receiver returned by an overloaded
//    factory (free or member) takes the type of the overloads that fit the call; none fits = every type counts. A data
//    member named in an inherited method (or through this.) resolves in the declaring class. Objects of a template class
//    type (local, member) carry their constructor and destructor; a template class's out-of-class method belongs to it.
//    Every object declarator is constructed ("T *p, box;", "T box(1);", "T<int> box(1);", "T a(1), b(2);"), and so is
//    a temporary ("T(1).Run();", "return T(1);", "T<int>(1).Run();"), whose member calls bind to exactly T. An
//    overloaded operator applied to an object is a call to it (operator=, ==, [], prefix !, (), defined in or outside
//    the class); a scalar, a builtin's result, a builtin constant or a builtin struct's field reaches none, and an
//    operand of ambiguous type reaches every overload. ArrayResize/ArrayFree on an object array (global, member,
//    reference parameter) reach the element class's constructor or destructor; pointer and scalar arrays reach
//    nothing. A template's "T arr[]" member named through an object ("holder.arr") reaches any class's; "T *arr[]"
//    reaches nothing. "a=b" on a class without operator= runs each object member's assignment (nested, array members too); a
//    value of a template type parameter (a parameter or a member) may be any class. Returning an object by value
//    copy-constructs the caller's temporary (class and struct; a template T: every class's copy constructor);
//    returning a pointer does not. A namespace-qualified class type (local, new, parameter) is that class. An
//    early-return guard
//    cuts only when it
//    dominates the rest of the function (temp data file): first or later top-level statement PASS; nested in a block, an
//    else-if, or a loop body = guard problem and FAIL. A top-level ternary or comma in an early-return or branch guard
//    condition = guard problem and FAIL; a ternary inside parentheses PASSES.
// 2. The EA as committed (B58 on the B57 line), two ways:
//    - with the committed table (the Chart_Headless switch on): PASS, no gate site, no guard problem;
//    - with the same table less every guard whose text calls GoatChartHeadless() (the switch off; a temp data file):
//      FAIL, naming every site the freeze-cause analysis listed that B58 still has behind the switch (the REQUIRED
//      table), each in a gate class. The rows B58 fixed outright (`fixed`) are named nowhere.
// 3. A temp copy of the EA's compile closure, own files and external includes (scripts/fixtures/no_chart_queue_reads/
//    .tmp-*, removed afterwards; --keep keeps it). The unmutated copy reports the same sites as the worktree, switch on
//    and switch off. Each mutation adds exactly the injected site: GoatTickBody, a helper reached only from OnTimer, a
//    #define used on the path, an EA .mqh class method, and (switch off, since the headless guard cuts OnChartEvent's
//    dialog path when on) a ControlsPlus class method. Comment and string mutations change nothing. Guard
//    edits are reported as guard problems: text drift, a one-line shift, a weakened condition, the setup-poll early
//    return wrapped in another if on its own line, and a `new`, an escape or a template-argument use of an excluded
//    class.
// Every edit replaces text within one line or appends at the end of a file, so no other line moves (the line-shift
// case excepted, which is the point of that case).
// Exit code: 0 = every proof held, 1 = a proof failed, 2 = the runner itself broke.
'use strict';
const fs=require('node:fs'),path=require('node:path'),{spawnSync}=require('node:child_process');

const HERE=__dirname;
const CHECK=path.join(HERE,'test_no_chart_queue_reads.cjs');
const DATA_FILE=path.join(HERE,'no_chart_queue_reads.json');
const FIX=path.join(HERE,'fixtures','no_chart_queue_reads');
const MAIN='GOAT V1.49.mq5';
const GATE=['forbidden','unresolved']; // v2: the classes that fail the check (test_no_chart_queue_reads.cjs)

// The sites the B57 analysis (claude-pc-ops research/freeze-cause-1205/source-analysis.md) says the check must name.
// Matched by API and enclosing function; chainHas = some root chain passes through that function. A row the EA fixes
// outright keeps its place with `fixed` (where): it must then be named nowhere, switch on or off.
const REQUIRED=[
 {what:'CID walk ChartGetString (GOAT V1.49.mq5 ~:434)',api:'ChartGetString',fn:'GoatCidGuardLiveCharts',fixed:'B58 PR 1, GOAT-EA#395 (liveness stamp)'},
 {what:'direction guard ChartGetString (GOAT_DirectionGuard.mqh ~:107)',api:'ChartGetString',fn:'GuardOwnerAlive',file:'GOAT_DirectionGuard.mqh',fixed:'B58 PR 1, GOAT-EA#395 (liveness stamp)'},
 {what:'End_Sequence ObjectFind',api:'ObjectFind',fn:'SEQUENCE::End_Sequence'},
 {what:'End_Sequence ObjectsDeleteAll',api:'ObjectsDeleteAll',fn:'SEQUENCE::End_Sequence'},
 {what:'GoatTickBody minute-block ObjectGetInteger',api:'ObjectGetInteger',fn:'GoatTickBody'},
 {what:'ShowPrompt ChartGetInteger',api:'ChartGetInteger',fn:'ShowPrompt'},
 {what:'DashboardBusSendStatus EventChartCustom',api:'EventChartCustom',fn:'DashboardBusSendStatus'},
 {what:'ControlsPlus CHART_CHANGE read: CChart::HeightInPixels',api:'ChartGetInteger',fn:'CChart::HeightInPixels',chainHas:'CAppDialog::ChartEvent'},
 {what:'ControlsPlus CHART_CHANGE read: CChart::WidthInPixels',api:'ChartGetInteger',fn:'CChart::WidthInPixels',chainHas:'CAppDialog::ChartEvent'},
 {what:'ControlsPlus CHART_CHANGE read: CChart::SubwindowY',api:'ChartGetInteger',fn:'CChart::SubwindowY',chainHas:'CAppDialog::ChartEvent'},
 {what:'ControlsPlus CHART_CHANGE ChartWindowFind',api:'ChartWindowFind',fn:'CAppDialog::ChartEvent'},
];

function parseArgs(argv){
 const o={root:path.join(HERE,'..'),include:null,keep:false};
 for(let i=2;i<argv.length;i++){
  const a=argv[i];
  if(a==='--root')o.root=path.resolve(argv[++i]);
  else if(a==='--include')o.include=path.resolve(argv[++i]);
  else if(a==='--keep')o.keep=true;
  else throw new Error('unknown argument '+a);
 }
 return o;
}

let TMP=null,nRun=0;
const results=[];
const out=s=>console.log(s);

function runCheck(root,main,include,dataFile){
 const rep=path.join(TMP,'report-'+(++nRun)+'.json');
 const args=[CHECK,'--root',root,'--main',main,'--data',dataFile||DATA_FILE,'--report',rep];
 if(include)args.push('--include',include);
 const r=spawnSync(process.execPath,args,{encoding:'utf8',maxBuffer:512*1024*1024});
 let report=null;
 try{report=JSON.parse(fs.readFileSync(rep,'utf8'));}catch{report=null;}
 const last=(r.stdout||'').trim().split(/\r?\n/).pop()||'';
 return {code:r.status,stdout:r.stdout||'',stderr:r.stderr||'',report,last};
}
const key=v=>v.api+' @'+v.file+':'+v.line+((v.via&&v.via.length)?' via '+v.via.map(x=>x.name).join('>'):'');
const fnIs=(v,fn)=>v.function===fn||v.function.startsWith(fn+' [this=');
const bestRoot=v=>Object.keys(v.roots).sort((a,b)=>v.cost[a]-v.cost[b])[0];
const chainOf=v=>{const r=bestRoot(v);return r+': '+v.roots[r].map(x=>x.fn).join(' > ');};
const siteText=v=>(v.approxOnly?'~':'')+v.class+' '+key(v)+'  in '+v.function+'  [roots '+Object.keys(v.roots).join(',')+']';
function record(name,ok,lines){
 results.push({name,ok});
 out((ok?'[ok]   ':'[FAIL] ')+name);
 for(const l of lines||[])out('       '+l);
}
function matchSite(v,e){
 if(v.api!==e.api)return false;
 if(e.file&&v.file!==e.file)return false;
 if(e.line&&v.line!==e.line)return false;
 if(e.fn&&!fnIs(v,e.fn))return false;
 if(e.cls&&v.class!==e.cls)return false;
 const rs=Object.keys(v.roots).sort();
 if(e.roots&&rs.join(',')!==[...e.roots].sort().join(','))return false;
 if(e.rootsInclude&&!e.rootsInclude.every(r=>rs.includes(r)))return false;
 if(e.via&&!(v.via&&v.via.some(x=>x.name===e.via)))return false;
 return true;
}
// exp: {result, same?, added?:[site spec], problems?:[RegExp], anyChange?:true (no set comparison)}
function evaluate(name,run,exp,baseKeys,pre){
 if(run.code===2||!run.report){
  record(name,false,[...(pre||[]),'check broke (exit '+run.code+'): '+(run.stderr||run.stdout).trim().split(/\r?\n/).slice(0,4).join(' | ')]);
  return null;
 }
 const R=run.report,lines=[...(pre||[])];let ok=true;
 const fail=m=>{ok=false;lines.push('MISMATCH: '+m);};
 lines.push('check: exit '+run.code+', '+run.last);
 if(R.result!==exp.result)fail('expected '+exp.result+', got '+R.result);
 if((exp.result==='PASS'?0:1)!==run.code)fail('exit code '+run.code);
 const keys=new Map(R.violations.map(v=>[key(v),v]));
 const added=[...keys.keys()].filter(k=>!baseKeys.has(k)).map(k=>keys.get(k));
 const removed=[...baseKeys].filter(k=>!keys.has(k));
 if(!exp.anyChange){
  if(exp.same&&(added.length||removed.length))fail('the violation set changed: +'+added.length+' -'+removed.length);
  if(exp.added){
   if(added.length!==exp.added.length)fail('expected exactly '+exp.added.length+' new site(s), got '+added.length);
   for(const e of exp.added)if(!added.some(v=>matchSite(v,e)))fail('no new site matches '+JSON.stringify(e));
  }
  if(removed.length)fail(removed.length+' site(s) disappeared: '+removed.slice(0,3).join('; '));
  if(exp.same)lines.push('violation set unchanged: '+keys.size+' site(s), the same as the unmutated run');
 }else{
  lines.push('violation set vs the unmutated run: +'+added.length+' -'+removed.length+(exp.minAdded!=null?'':' (line keys move in this case)'));
  if(exp.minAdded!=null&&added.length<exp.minAdded)fail('expected at least '+exp.minAdded+' new site(s) (the cut lifted), got '+added.length);
 }
 if(exp.problems){for(const re of exp.problems)if(!R.problems.some(p=>re.test(p)))fail('no guard problem matches '+re);}
 else if(R.problems.length)fail('unexpected guard problems: '+R.problems.slice(0,3).join(' | '));
 if(exp.problemCount!=null&&R.problems.length!==exp.problemCount)fail('expected '+exp.problemCount+' guard problem(s), got '+R.problems.length);
 if(!exp.anyChange){
  const show=exp.showAdded||4;
  for(const v of added.slice(0,show)){lines.push('new: '+siteText(v));lines.push('     chain '+chainOf(v));}
  if(added.length>show)lines.push('... '+(added.length-show)+' more new site(s)');
 }
 const showP=exp.showProblems||3;
 for(const p of R.problems.slice(0,showP))lines.push('guard problem: '+p);
 if(R.problems.length>showP)lines.push('... '+(R.problems.length-showP)+' more guard problem(s)');
 record(name,ok,lines);
 return R;
}

// ------------------------------------------------------------------------------------------------ text files
function readText(abs){
 const b=fs.readFileSync(abs);
 if(b.length>=2&&b[0]===0xFF&&b[1]===0xFE)return {enc:'utf16le',bom:true,text:b.subarray(2).toString('utf16le')};
 const bom=b.length>=3&&b[0]===0xEF&&b[1]===0xBB&&b[2]===0xBF;
 return {enc:'utf8',bom,text:b.subarray(bom?3:0).toString('utf8')};
}
function writeText(abs,f,text){
 let body=Buffer.from(text,f.enc);
 if(f.bom)body=Buffer.concat([f.enc==='utf16le'?Buffer.from([0xFF,0xFE]):Buffer.from([0xEF,0xBB,0xBF]),body]);
 fs.writeFileSync(abs,body);
}
function lineOf(lines,re,from){
 for(let i=(from||1)-1;i<lines.length;i++)if(re.test(lines[i]))return i+1;
 throw new Error('pattern not found: '+re);
}
function braceLineAfter(lines,re){
 const i=lineOf(lines,re);
 for(let j=i-1;j<lines.length;j++)if(lines[j].includes('{'))return j+1;
 throw new Error('no { after '+re);
}

// ------------------------------------------------------------------------------------------------ 1. clean fixture
function cleanSection(){
 out('== 1. clean fixture (scripts/fixtures/no_chart_queue_reads/clean)');
 const src=path.join(FIX,'clean');
 const files=['Clean.mq5','CleanLib.mqh'];
 const pristine=files.map(f=>({f,text:fs.readFileSync(path.join(src,f),'utf8')}));
 const build=(name,subs)=>{
  const dir=path.join(TMP,'clean-'+name);fs.mkdirSync(dir,{recursive:true});
  const seen=new Set();
  for(const p of pristine){
   let t=p.text;
   for(const [m,code] of Object.entries(subs)){
    const marker='/*MUT:'+m+'*/';const parts=t.split(marker);
    if(parts.length>2)throw new Error('marker '+marker+' appears more than once in '+p.f);
    if(parts.length===2){t=parts.join(code);seen.add(m);}
   }
   fs.writeFileSync(path.join(dir,p.f),t);
  }
  for(const m of Object.keys(subs))if(!seen.has(m))throw new Error('marker /*MUT:'+m+'*/ not found');
  return dir;
 };
 const cases=[
  {name:'clean fixture as written: PASS',subs:{},exp:{result:'PASS',same:true}},
  {name:'clean + forbidden call in OnTick: FAIL',subs:{tick:'ObjectFind(0,"CLEAN");'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'OnTick',roots:['OnTick']}]}},
  {name:'clean + forbidden call in a helper reached only from OnTimer: FAIL',subs:{timer:'ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);'},
   exp:{result:'FAIL',added:[{api:'ChartGetInteger',cls:'forbidden',file:'Clean.mq5',fn:'CleanTimerOnly',roots:['OnTimer']}]}},
  {name:'clean + forbidden call inside a #define used on the path: FAIL',
   subs:{define:'#define CLEAN_PEEK(c) ObjectGetInteger(c,"CLEAN",OBJPROP_TYPE)',transaction:'CLEAN_PEEK(0);'},
   exp:{result:'FAIL',added:[{api:'ObjectGetInteger',cls:'forbidden',file:'Clean.mq5',fn:'OnTradeTransaction',roots:['OnTradeTransaction'],via:'CLEAN_PEEK'}]}},
  {name:'clean + forbidden call inside an .mqh class method: FAIL',subs:{method:'EventChartCustom(0,1,0,0.0,"");'},
   exp:{result:'FAIL',added:[{api:'EventChartCustom',cls:'forbidden',file:'CleanLib.mqh',fn:'CCleanBook::Step',roots:['OnTick']}]}},
  {name:'clean + throttled chart write in OnTick: PASS, reported',subs:{tick:'ObjectSetInteger(0,"CLEAN",OBJPROP_COLOR,0);'},
   exp:{result:'PASS',added:[{api:'ObjectSetInteger',cls:'throttled',file:'Clean.mq5',fn:'OnTick',roots:['OnTick']}]}},
  {name:'clean + bounded series read (iTime) in OnTick: PASS, reported',subs:{tick:'iTime(_Symbol,PERIOD_H4,0);'},
   exp:{result:'PASS',added:[{api:'iTime',cls:'bounded',file:'Clean.mq5',fn:'OnTick',roots:['OnTick']}]}},
  {name:'clean + builtin with no table row (Sleep) in the OnTimer helper: PASS, reported',subs:{timer:'Sleep(1);'},
   exp:{result:'PASS',added:[{api:'Sleep',cls:'unclassified',file:'Clean.mq5',fn:'CleanTimerOnly',roots:['OnTimer']}]}},
  {name:'clean + free GlobalVariable read in OnTick: PASS, not reported',subs:{tick:'GlobalVariableGet("CLEAN.GV");'},
   exp:{result:'PASS',same:true}},
  {name:'clean + forbidden names in comments (line, block, inside a #define body): PASS',
   subs:{tick:'// ObjectFind(0,"CLEAN"); ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);',method:'/* EventChartCustom(0,1,0,0.0,""); */',
    define:'#define CLEAN_QUIET(c) (c) /* ObjectFind(c,"CLEAN") */',transaction:'CLEAN_QUIET(0);'},
   exp:{result:'PASS',same:true}},
  {name:'clean + forbidden names in string literals (also a #define of a string): PASS',
   subs:{tick:'string s1="ObjectFind(0,\\"CLEAN\\")";',method:'string s2="EventChartCustom(0,1,0,0.0,\\"\\")";',
    define:'#define CLEAN_TEXT "ChartGetString(0,CHART_COMMENT)"',transaction:'string s3=CLEAN_TEXT;'},
   exp:{result:'PASS',same:true}},
  {name:'clean + forbidden calls in a function no root reaches: PASS',subs:{unreached:'ObjectsDeleteAll(0,"CLEAN"); ChartGetString(0,CHART_COMMENT);'},
   exp:{result:'PASS',same:true}},
  // Local receivers resolve by lexical scope (Codex P2 1 on GOAT-EA#391). CMutUnsafe::Step reads the chart queue;
  // CMutSafe::Step does not. The first, fifth and sixth PASSED before the fix (a later declaration overwrote the type).
  {name:'scope: { CMutUnsafe x; x.Step(); } { CMutSafe x; x.Step(); } in OnTick: FAIL (the reused name does not hide the read)',
   subs:{define:SCOPE_CLASSES,tick:'{ CMutUnsafe x; x.Step(); } { CMutSafe x; x.Step(); }'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'scope: the same two blocks in the other order: FAIL',
   subs:{define:SCOPE_CLASSES,tick:'{ CMutSafe x; x.Step(); } { CMutUnsafe x; x.Step(); }'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'scope: both blocks CMutSafe (CMutUnsafe defined, never used): PASS',
   subs:{define:SCOPE_CLASSES,tick:'{ CMutSafe x; x.Step(); } { CMutSafe x; x.Step(); }'},
   exp:{result:'PASS',same:true}},
  {name:'scope: an inner CMutSafe x shadows an outer CMutUnsafe x for a call inside the inner block: PASS',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; { CMutSafe x; x.Step(); }'},
   exp:{result:'PASS',same:true}},
  {name:'scope: the call after the inner block ends reaches the outer CMutUnsafe x: FAIL',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; { CMutSafe x; } x.Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'scope: a for(CMutSafe x;;) declaration ends with its loop; the call after it reaches the outer CMutUnsafe x: FAIL',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; for(CMutSafe x;false;){ x.Step(); } x.Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  // Condition declarations end with their controlled statement (Codex P2 3 on GOAT-EA#391). The if and while cases
  // PASSED on 56c663d9: the declaration took the enclosing block's scope and hid the outer receiver after the statement.
  {name:'scope: an if(CMutSafe *x=NULL) declaration ends with the if; the call after it reaches the outer CMutUnsafe x: FAIL',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; if(CMutSafe *x=NULL) { } x.Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'scope: a while(CMutSafe *x=NULL) declaration ends with the loop; the call after it reaches the outer CMutUnsafe x: FAIL',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; while(CMutSafe *x=NULL) { } x.Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'scope: inside the if\'s own statement the condition\'s CMutSafe x still shadows the outer CMutUnsafe x: PASS',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; if(CMutSafe *x=NULL) x.Step();'},
   exp:{result:'PASS',same:true}},
  {name:'scope: the condition\'s CMutSafe x is in scope in the else branch too: PASS',
   subs:{define:SCOPE_CLASSES,tick:'CMutUnsafe x; if(CMutSafe *x=NULL) { } else { x.Step(); }'},
   exp:{result:'PASS',same:true}},
  // A receiver returned by an overloaded factory takes the type of the overloads that fit the call (Codex P2 5 on
  // GOAT-EA#391). The CMutSafe overload is declared first; the first, third and fifth cases PASSED on 61fcffd8 (the first
  // definition's type stood in for every call).
  {name:'overload: MutGet() picks the zero-argument CMutUnsafe overload (CMutSafe *MutGet(int) declared first): FAIL',
   subs:{define:OVL_FREE,tick:'MutGet().Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'overload: MutGet(1) picks the CMutSafe overload: PASS',
   subs:{define:OVL_FREE,tick:'MutGet(1).Step();'},
   exp:{result:'PASS',same:true}},
  {name:'overload: g_mutf.Get() on a class with the same two overloads: FAIL',
   subs:{define:OVL_MEMBER,tick:'g_mutf.Get().Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'overload: g_mutf.Get(1) picks the CMutSafe overload: PASS',
   subs:{define:OVL_MEMBER,tick:'g_mutf.Get(1).Step();'},
   exp:{result:'PASS',same:true}},
  {name:'overload: MutGet(1,2) fits no overload, so both return types count (receiver unknown, resolved by name): FAIL',
   subs:{define:OVL_FREE,tick:'MutGet(1,2).Step();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  // Fourth read (Codex P2 6-8 on GOAT-EA#391). On 5e165f7c every FAIL case below PASSED except CMutBoxR (an unresolved
  // site, not the real call) and "CMutCtor1 box(1)" (the call scanner's "Type name(args)" rule; a regression case).
  // 6: a data member named in an inherited method resolves in the method's declaring class, not in a derived class
  //    that hides it.
  {name:'inherited: CMutBase::Run steps its CMutUnsafe item; CMutDerived hides item with a CMutSafe; d.Run(): FAIL',
   subs:{define:INH,tick:'CMutDerived d; d.Run();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'inherited: the same through this.item: FAIL',
   subs:{define:INH_THIS,tick:'CMutDerivedT d; d.Run();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutUnsafe::Step',roots:['OnTick']}]}},
  {name:'inherited: the base steps a CMutSafe item and the derived class hides it with a CMutUnsafe nobody steps: PASS',
   subs:{define:INH_NEG,tick:'CMutDerivedN d; d.Run();'},
   exp:{result:'PASS',same:true}},
  // 7: a local of a template class type carries its constructor and destructor (and so does a member of one; and a
  //    template class's method defined outside the class belongs to the class).
  {name:'template: CMutBox<int> box; with ObjectFind in CMutBox\'s constructor: FAIL',
   subs:{define:TPL,tick:'CMutBox<int> box;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutBox::CMutBox',roots:['OnTick']}]}},
  {name:'template: CMutBoxD<int> box; with ObjectFind in the destructor: FAIL',
   subs:{define:TPL_D,tick:'CMutBoxD<int> box;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutBoxD::~CMutBoxD',roots:['OnTick']}]}},
  {name:'template: a CMutHolder whose member is a CMutBox<int>: FAIL (the member\'s constructor)',
   subs:{define:TPL_M,tick:'CMutHolder h;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutBox::CMutBox',roots:['OnTick']}]}},
  {name:'template: CMutBoxR<T>::Run defined outside the class, called as r.Run(): FAIL in CMutBoxR::Run',
   subs:{define:TPL_OUT,tick:'CMutBoxR<int> r; r.Run();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutBoxR::Run',roots:['OnTick']}]}},
  {name:'template: CMutQuiet<int> q; with an empty constructor: PASS',
   subs:{define:TPL_NEG,tick:'CMutQuiet<int> q;'},
   exp:{result:'PASS',same:true}},
  // 8: every object declarator is constructed, not only the first; "Type name(args)" too.
  {name:'declarators: CMutCtor *p, box; (the object after a pointer): FAIL in CMutCtor\'s constructor',
   subs:{define:MULTI,tick:'CMutCtor *p, box;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutCtor::CMutCtor',roots:['OnTick']}]}},
  {name:'declarators: CMutCtor1 box(1); (constructor arguments; regression case): FAIL',
   subs:{define:CTORARG,tick:'CMutCtor1 box(1);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutCtor1::CMutCtor1',roots:['OnTick']}]}},
  {name:'declarators: CMutCtor *p, *q; (pointers only, nothing constructed): PASS',
   subs:{define:MULTI,tick:'CMutCtor *p, *q;'},
   exp:{result:'PASS',same:true}},
  // 9: temporaries "C(args)" and "C<T>(args)" are constructed and destroyed, and a member call on one binds to exactly
  //    C; "C<T> name(args)" and a later ", name(args)" declarator are declarations, not calls.
  {name:'temporary: CMutTmp(1).Run(); with ObjectFind in CMutTmp(int): FAIL in CMutTmp\'s constructor',
   subs:{define:TEMP,tick:'CMutTmp(1).Run();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTmp::CMutTmp',roots:['OnTick']}]}},
  {name:'temporary: return CMutTmp(1); in a function OnTick calls: FAIL in CMutTmp\'s constructor',
   subs:{define:TEMP_RET,tick:'MutMake();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTmp::CMutTmp',roots:['OnTick']}]}},
  {name:'temporary: CMutTBox<int>(1).Run(); (template): FAIL in CMutTBox\'s constructor',
   subs:{define:TEMP_TPL,tick:'CMutTBox<int>(1).Run();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTBox::CMutTBox',roots:['OnTick']}]}},
  {name:'declarators: CMutTBox<int> box(1); (template with constructor arguments): FAIL',
   subs:{define:TEMP_TPL,tick:'CMutTBox<int> box(1);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTBox::CMutTBox',roots:['OnTick']}]}},
  {name:'declarators: CMutCtor1 a(1), b(2); (a later declarator with arguments is not a call): FAIL in the constructor only',
   subs:{define:CTORARG,tick:'CMutCtor1 a(1), b(2);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutCtor1::CMutCtor1',roots:['OnTick']}]}},
  {name:'temporary: CMutSafe().Step(); binds to CMutSafe::Step, not every Step by name: PASS',
   subs:{define:SCOPE_CLASSES,tick:'CMutSafe().Step();'},
   exp:{result:'PASS',same:true}},
  {name:'temporary: CMutTSafe<int>().Step(); (template) binds to CMutTSafe::Step: PASS',
   subs:{define:TEMP_TSAFE,tick:'CMutTSafe<int>().Step();'},
   exp:{result:'PASS',same:true}},
  {name:'quiet class: CMutQ2 a, b(2); CMutQ2(3); leaves no stray call site for b or CMutQ2: PASS',
   subs:{define:TEMP_NEG,tick:'CMutQ2 a, b(2); CMutQ2(3);'},
   exp:{result:'PASS',same:true}},
  // 10: an overloaded operator applied to an object is a call to it (Codex P2 on #391: "a=b" with an operator= that
  //     reads the chart gave no site); an operand that is a scalar, a builtin's result or a builtin constant is not.
  {name:'operator: g_opa=g_opb; with ObjectFind in CMutOp::operator=: FAIL in operator=',
   subs:{define:OP_ASSIGN,tick:'g_opa=g_opb;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'operator: locals CMutOp a, b; a=b;: FAIL in operator=',
   subs:{define:OP_ASSIGN,tick:'CMutOp a, b; a=b;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'operator: CMutOpO::operator== defined outside the class, if(a==b): FAIL in operator==',
   subs:{define:OP_OUT,tick:'CMutOpO a, b; if(a==b) { }'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOpO::operator==',roots:['OnTick']}]}},
  {name:'operator: int v=g_idx[0]; with ObjectFind in CMutIdx::operator[]: FAIL in operator[]',
   subs:{define:OP_INDEX,tick:'int v=g_idx[0];'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutIdx::operator[]',roots:['OnTick']}]}},
  {name:'operator: if(!g_not) with ObjectFind in CMutNot::operator! (prefix): FAIL in operator!',
   subs:{define:OP_PREFIX,tick:'if(!g_not) { }'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNot::operator!',roots:['OnTick']}]}},
  {name:'operator: g_fn(1); with ObjectFind in CMutFn::operator(): FAIL in operator()',
   subs:{define:OP_CALL,tick:'g_fn(1);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutFn::operator()',roots:['OnTick']}]}},
  {name:'operator: an operand of ambiguous type (MutPick(1) has two one-argument overloads) reaches every overload: FAIL',
   subs:{define:OP_AMBIG,tick:'if(!MutPick(1)) { }'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNot::operator!',roots:['OnTick']}]}},
  {name:'operator: scalars, a builtin\'s result, a builtin constant and an object array index reach no overload: PASS',
   subs:{define:OP_NEG,tick:'int n=5; n=n>>1; uint u=(uint)(ChartID()>>8); n=(clrWhite)>>8; CMutIdx ia[2]; CMutIdx e=ia[1];'},
   exp:{result:'PASS',same:true}},
  // 11: ArrayResize/ArrayFree/... on an array of objects construct and destroy its elements (Codex P2 on #391); an
  //     array of pointers or of scalars holds no objects.
  {name:'array: ArrayResize(g_els,3); with ObjectFind in CMutEl\'s constructor: FAIL in the constructor',
   subs:{define:ARR_CTOR,tick:'ArrayResize(g_els,3);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutEl::CMutEl',roots:['OnTick']}]}},
  {name:'array: ArrayFree(g_eld); with ObjectFind in CMutElD\'s destructor: FAIL in the destructor',
   subs:{define:ARR_DTOR,tick:'ArrayFree(g_eld);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutElD::~CMutElD',roots:['OnTick']}]}},
  {name:'array: a member array grown in a method, g_ha.Grow(): FAIL in CMutEl\'s constructor',
   subs:{define:ARR_MEMBER,tick:'g_ha.Grow();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutEl::CMutEl',roots:['OnTick']}]}},
  {name:'array: a reference array parameter, MutGrow(g_els) does ArrayResize(a,2): FAIL in CMutEl\'s constructor',
   subs:{define:ARR_PARAM,tick:'MutGrow(g_els);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutEl::CMutEl',roots:['OnTick']}]}},
  {name:'array: arrays of pointers and of scalars hold no objects: PASS',
   subs:{define:ARR_NEG,tick:'ArrayResize(g_ptrs,3); ArrayResize(g_ints,3); string s[]; ArrayResize(s,2); ArrayFree(g_ptrs);'},
   exp:{result:'PASS',same:true}},
  // 12: "a=b" on a class without operator= runs the implicit member-wise assignment (each object member's operator=);
  //     a value of a template type parameter T may be any class (operators and member calls on it resolve by name).
  {name:'implicit assignment: CMutHold (no operator=) with a CMutOp member, a=b: FAIL in CMutOp::operator=',
   subs:{define:IMPL_ASSIGN,tick:'CMutHold a, b; a=b;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'implicit assignment: members without an operator= (int, CMutSafe) beside a CMutOp elsewhere: PASS',
   subs:{define:IMPL_NEG,tick:'CMutQuietA a, b; a=b;'},
   exp:{result:'PASS',same:true}},
  {name:'implicit assignment, nested: CMutHold2 holds a CMutHold that holds a CMutOp, a=b: FAIL in CMutOp::operator=',
   subs:{define:IMPL_NESTED,tick:'CMutHold2 a, b; a=b;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'implicit assignment, array member: CMutHoldArr holds CMutOp items[2], a=b: FAIL in CMutOp::operator=',
   subs:{define:IMPL_ARR,tick:'CMutHoldArr a, b; a=b;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'template member: CMutWrap<CMutOp>::Copy does item=o.item on a T item: FAIL in CMutOp::operator=',
   subs:{define:TPL_MEMBER_OP,tick:'CMutWrap<CMutOp> a, b; a.Copy(b);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'template parameter: MutAssign<T>(a,b) does a=b, called with CMutOp objects: FAIL in CMutOp::operator=',
   subs:{define:TPL_OP,tick:'CMutOp x, y; MutAssign(x, y);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'template parameter: MutRunT<T>(a) does a.Run(), called with a CMutRun: FAIL in CMutRun::Run (was unresolved)',
   subs:{define:TPL_MEMBER,tick:'CMutRun r; MutRunT(r);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutRun::Run',roots:['OnTick']}]}},
  // 13: returning an object by value copy-constructs the caller's temporary (Codex P2 on #391), whether or not the
  //     caller keeps it; returning a pointer copies nothing.
  {name:'return by value: CMutCopy MutMakeCopy() { return g_cp; } with ObjectFind in the copy constructor: FAIL',
   subs:{define:RET_COPY,tick:'MutMakeCopy();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutCopy::CMutCopy',roots:['OnTick']}]}},
  {name:'return by value: the struct form, SMutCopy MutMakeS() { return g_scp; }: FAIL in the copy constructor',
   subs:{define:RET_STRUCT,tick:'MutMakeS();'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'SMutCopy::SMutCopy',roots:['OnTick']}]}},
  {name:'return a pointer: CMutCopy *MutGetPtr() { return GetPointer(g_cp); }: PASS',
   subs:{define:RET_PTR,tick:'MutGetPtr();'},
   exp:{result:'PASS',same:true}},
  {name:'return by value of a template T: MutCopyT(g_cp) returns a T: FAIL in CMutCopy\'s copy constructor (every class\'s)',
   subs:{define:TPL_RET,tick:'MutCopyT(g_cp);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutCopy::CMutCopy',roots:['OnTick']}]}},
  {name:'return a template T pointer: MutPtrT(g_cp) returns a T*: PASS',
   subs:{define:TPL_RET,tick:'MutPtrT(g_cp);'},
   exp:{result:'PASS',same:true}},
  // 14: a namespace-qualified class type: a local "NMut::C b;", "new NMut::C()" and a parameter "NMut::C &x" are typed
  //     as C (its constructor, its methods), not skipped or typed as the namespace.
  {name:'namespace: NMut::CMutNs b; with ObjectFind in the constructor: FAIL in CMutNs::CMutNs',
   subs:{define:NS_CTOR,tick:'NMut::CMutNs b;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNs::CMutNs',roots:['OnTick']}]}},
  {name:'namespace: new NMut::CMutNs5() with ObjectFind in the constructor: FAIL in CMutNs5::CMutNs5',
   subs:{define:NS_NEW,tick:'NMut::CMutNs5 *p=new NMut::CMutNs5(); delete p;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNs5::CMutNs5',roots:['OnTick']}]}},
  {name:'namespace: a parameter NMut::CMutNs6 &x, x.Run(): FAIL in CMutNs6::Run',
   subs:{define:NS_PARAM,tick:'MutUse6(g_ns6);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNs6::Run',roots:['OnTick']}]}},
  {name:'namespace: NMut::CMutNsQ q; q.Step(); binds to CMutNsQ::Step, not every Step by name: PASS',
   subs:{define:NS_NEG,tick:'NMut::CMutNsQ q; q.Step();'},
   exp:{result:'PASS',same:true}},
  // 15: an object whose type is a template parameter ("T x;" in a template function, "T item;" in a template class) may be
  //     an object of any class: its constructor, destructor and assignment reach every class's (Codex P2s on #391, seventh
  //     read); a parenthesized compound operand ("(a+1)==0") is judged by what it yields, never by its last token.
  {name:'template local: MutAssignL<T>(a) { T x; x=a; } called with a CMutOp: FAIL in CMutOp::operator= (Codex\'s case)',
   subs:{define:TPLL_ASSIGN,tick:'MutAssignL(g_opa);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'template local: MutLocalT<T>(a) { T x; } with ObjectFind in CMutTc\'s constructor: FAIL in CMutTc::CMutTc',
   subs:{define:TPLL_CTOR,tick:'MutLocalT(g_tc);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTc::CMutTc',roots:['OnTick']}]}},
  {name:'template member: CMutHolderT<CMutTm> h; with a T item and ObjectFind in CMutTm\'s constructor: FAIL (Codex\'s case)',
   subs:{define:TPLM_CTOR,tick:'CMutHolderT<CMutTm> h;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTm::CMutTm',roots:['OnTick']}]}},
  {name:'template member: CMutHolderD<CMutTd> h; with a T item and ObjectFind in CMutTd\'s destructor: FAIL',
   subs:{define:TPLM_DTOR,tick:'CMutHolderD<CMutTd> h;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTd::~CMutTd',roots:['OnTick']}]}},
  {name:'template member: CMutWrapI<CMutOp> a, b; a=b; (implicit assignment of a T item): FAIL in CMutOp::operator=',
   subs:{define:TPLM_ASSIGN,tick:'CMutWrapI<CMutOp> a, b; a=b;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutOp::operator=',roots:['OnTick']}]}},
  {name:'template pointers: a T* member and a T* local construct nothing: PASS',
   subs:{define:TPL_PTR_NEG,tick:'CMutPtrHolder<int> h; MutPtrLocal(g_tc);'},
   exp:{result:'PASS',same:true}},
  {name:'compound operand: if((g_pl+1)==0) with CMutPlus::operator+ returning a CMutRes: FAIL in CMutRes::operator== (Codex\'s case)',
   subs:{define:CMP_OBJ,tick:'if((g_pl+1)==0) { }'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutRes::operator==',roots:['OnTick']}]}},
  {name:'compound operand with a scalar, a cast or a literal on the left: (n+1)==0, ((double)n+1)==0, (1+n)==0: PASS',
   subs:{define:CMP_OBJ,tick:'int n=1; if((n+1)==0) { } if(((double)n+1)==0) { } if((1+n)==0) { }'},
   exp:{result:'PASS',same:true}},
  // 16: dynamic allocation through a template type constructs a T, any class (Codex's eighth read on #391): the concrete
  //     "new CMutNw()" and the generic "new T()" (T = CMutNw) inside a reachable template helper both reach the constructor.
  {name:'template allocation, concrete: MutNewC(g_nw) { return new CMutNw(); }: FAIL in CMutNw::CMutNw',
   subs:{define:TPL_NEW,tick:'CMutNw *p=MutNewC(g_nw); delete p;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNw::CMutNw',roots:['OnTick']}]}},
  {name:'template allocation, generic: MutNewT(g_nw) { return new T(); }: FAIL in CMutNw::CMutNw (Codex\'s case)',
   subs:{define:TPL_NEW,tick:'CMutNw *q=MutNewT(g_nw); delete q;'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutNw::CMutNw',roots:['OnTick']}]}},
  {name:'template-typed array member: ArrayResize(g_tah.arr,3) on a global CMutArrHolder<CMutTa> ("T arr[]"): FAIL in CMutTa::CMutTa (Codex\'s case)',
   subs:{define:TPL_ARR,tick:'ArrayResize(g_tah.arr,3);'},
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',fn:'CMutTa::CMutTa',roots:['OnTick']}]}},
  {name:'template-typed pointer array member: ArrayResize(g_tph.arr,3) ("T *arr[]") constructs nothing: PASS',
   subs:{define:TPL_PARR,tick:'ArrayResize(g_tph.arr,3);'},
   exp:{result:'PASS',same:true}},
 ];
 let base=new Set();
 cases.forEach((c,i)=>{
  const dir=build('c'+i,c.subs);
  const run=runCheck(dir,'Clean.mq5',null);
  const R=evaluate(c.name,run,c.exp,base,Object.entries(c.subs).map(([m,code])=>'inject at /*MUT:'+m+'*/: '+code));
  if(i===0&&R)base=new Set(R.violations.map(key));
 });

 // An early-return guard cuts the rest of the function only when it dominates it (Codex P2 2 on GOAT-EA#391). A temp
 // data file adds one guard for the fixture: early-return "if(InpLots!=1 ||" on the OnTick marker line. Every case puts
 // ObjectFind after it. Nested, else-if and loop-body guards PASSED before the fix; now each is a guard problem and the
 // call counts.
 const tickLine=pristine[0].text.split('\n').findIndex(l=>l.includes('/*MUT:tick*/'))+1;
 if(tickLine<1)throw new Error('no /*MUT:tick*/ line in Clean.mq5');
 const DATA=JSON.parse(fs.readFileSync(DATA_FILE,'utf8'));
 DATA.guards={...(DATA.guards||{}),'Clean.mq5':[{id:'mut-early',kind:'early-return',mode:'fixture',function:'OnTick',cuts:'*',
  guard:{file:'Clean.mq5',line:tickLine,text:'if(InpLots!=1 ||'},reason:'fixture'}]};
 const earlyData=path.join(TMP,'data-early-return.json');fs.writeFileSync(earlyData,JSON.stringify(DATA));
 const read={api:'ObjectFind',cls:'forbidden',file:'Clean.mq5',line:tickLine,fn:'OnTick',roots:['OnTick']};
 const notDom=/^guard mut-early: an early-return guard must be a top-level statement of OnTick /;
 const early=[
  {name:'early-return guard as the first statement of OnTick, then ObjectFind: PASS (the cut holds)',
   tick:'if(InpLots!=1 || false) return; ObjectFind(0,"MUT");',exp:{result:'PASS',same:true}},
  {name:'early-return guard as a later top-level statement (after a declaration): PASS',
   tick:'int mut_n=0; if(InpLots!=1 || false) return; ObjectFind(0,"MUT");',exp:{result:'PASS',same:true}},
  {name:'early-return guard nested in if(false){...} (Codex\'s case): guard problem, FAIL on the ObjectFind',
   tick:'if(false) { if(InpLots!=1 || false) return; } ObjectFind(0,"MUT");',exp:{result:'FAIL',added:[read],problems:[notDom],problemCount:1}},
  {name:'early-return guard as an else-if: guard problem, FAIL on the ObjectFind',
   tick:'if(false) { } else if(InpLots!=1 || false) return; ObjectFind(0,"MUT");',exp:{result:'FAIL',added:[read],problems:[notDom],problemCount:1}},
  {name:'early-return guard as the body of a loop: guard problem, FAIL on the ObjectFind',
   tick:'while(false) if(InpLots!=1 || false) return; ObjectFind(0,"MUT");',exp:{result:'FAIL',added:[read],problems:[notDom],problemCount:1}},
  // Only && or || may join a guard condition's top-level terms (Codex P2 4 on GOAT-EA#391). The ternary and comma cases
  // PASSED on 56c663d9; for InpLots!=1 each condition is false, so the ObjectFind runs.
  {name:'early-return guard "if(InpLots!=1 || false ? false : true)" (Codex\'s case): guard problem, FAIL on the ObjectFind',
   tick:'if(InpLots!=1 || false ? false : true) return; ObjectFind(0,"MUT");',exp:{result:'FAIL',added:[read],problems:[/^guard mut-early: the guard condition has a top-level "\?" /],problemCount:1}},
  {name:'early-return guard "if(InpLots!=1 || true, false)" (top-level comma): guard problem, FAIL on the ObjectFind',
   tick:'if(InpLots!=1 || true, false) return; ObjectFind(0,"MUT");',exp:{result:'FAIL',added:[read],problems:[/^guard mut-early: the guard condition has a top-level "," /],problemCount:1}},
  {name:'early-return guard with the ternary inside parentheses, one || term: PASS (the cut holds)',
   tick:'if(InpLots!=1 || (false ? false : true)) return; ObjectFind(0,"MUT");',exp:{result:'PASS',same:true}},
 ];
 early.forEach((c,i)=>{
  const dir=build('e'+i,{tick:c.tick});
  const run=runCheck(dir,'Clean.mq5',null,earlyData);
  evaluate(c.name,run,c.exp,base,['guard: early-return "if(InpLots!=1 ||" at Clean.mq5:'+tickLine+' (temp data file)','inject at /*MUT:tick*/: '+c.tick]);
 });

 // The same rule for a branch guard: a second temp data file pins branch "if(InpLots==7 &&" on the OnTick marker line,
 // with ObjectFind inside its block.
 const DATA_B=JSON.parse(fs.readFileSync(DATA_FILE,'utf8'));
 DATA_B.guards={...(DATA_B.guards||{}),'Clean.mq5':[{id:'mut-branch',kind:'branch',mode:'fixture',function:'OnTick',cuts:'*',
  guard:{file:'Clean.mq5',line:tickLine,text:'if(InpLots==7 &&'},reason:'fixture'}]};
 const branchData=path.join(TMP,'data-branch.json');fs.writeFileSync(branchData,JSON.stringify(DATA_B));
 const branch=[
  {name:'branch guard "if(InpLots==7 && true) { ObjectFind }": PASS (the cut holds)',
   tick:'if(InpLots==7 && true) { ObjectFind(0,"MUT"); }',exp:{result:'PASS',same:true}},
  {name:'branch guard "if(InpLots==7 && false ? false : true) { ObjectFind }": guard problem, FAIL on the ObjectFind',
   tick:'if(InpLots==7 && false ? false : true) { ObjectFind(0,"MUT"); }',exp:{result:'FAIL',added:[read],problems:[/^guard mut-branch: the guard condition has a top-level "\?" /],problemCount:1}},
 ];
 branch.forEach((c,i)=>{
  const dir=build('b'+i,{tick:c.tick});
  const run=runCheck(dir,'Clean.mq5',null,branchData);
  evaluate(c.name,run,c.exp,base,['guard: branch "if(InpLots==7 &&" at Clean.mq5:'+tickLine+' (temp data file)','inject at /*MUT:tick*/: '+c.tick]);
 });
}
const SCOPE_CLASSES='class CMutUnsafe { public: void Step() { ObjectFind(0,"MUT"); } }; class CMutSafe { public: void Step() { } };';
const OVL_FREE=SCOPE_CLASSES+' CMutSafe *MutGet(int n) { return NULL; } CMutUnsafe *MutGet() { return NULL; }';
const OVL_MEMBER=SCOPE_CLASSES+' class CMutFactory { public: CMutSafe *Get(int n) { return NULL; } CMutUnsafe *Get() { return NULL; } }; CMutFactory g_mutf;';
const INH=SCOPE_CLASSES+' class CMutBase { public: CMutUnsafe item; void Run() { item.Step(); } }; class CMutDerived : public CMutBase { public: CMutSafe item; };';
const INH_THIS=SCOPE_CLASSES+' class CMutBaseT { public: CMutUnsafe item; void Run() { this.item.Step(); } }; class CMutDerivedT : public CMutBaseT { public: CMutSafe item; };';
const INH_NEG=SCOPE_CLASSES+' class CMutBaseN { public: CMutSafe item; void Run() { item.Step(); } }; class CMutDerivedN : public CMutBaseN { public: CMutUnsafe item; };';
const TPL='template<typename T> class CMutBox { public: CMutBox() { ObjectFind(0,"MUT"); } };';
const TPL_D='template<typename T> class CMutBoxD { public: ~CMutBoxD() { ObjectFind(0,"MUT"); } };';
const TPL_M=TPL+' class CMutHolder { public: CMutBox<int> m; };';
const TPL_OUT='template<typename T> class CMutBoxR { public: void Run(); }; template<typename T> void CMutBoxR<T>::Run() { ObjectFind(0,"MUT"); }';
const TPL_NEG='template<typename T> class CMutQuiet { public: CMutQuiet() { } };';
const MULTI='class CMutCtor { public: CMutCtor() { ObjectFind(0,"MUT"); } };';
const CTORARG='class CMutCtor1 { public: CMutCtor1(int n) { ObjectFind(0,"MUT"); } };';
const TEMP='class CMutTmp { public: CMutTmp() { } CMutTmp(int n) { ObjectFind(0,"MUT"); } void Run() { } };';
const TEMP_RET=TEMP+' CMutTmp MutMake() { return CMutTmp(1); }';
const TEMP_TPL='template<typename T> class CMutTBox { public: CMutTBox(T v) { ObjectFind(0,"MUT"); } void Run() { } };';
const TEMP_TSAFE=SCOPE_CLASSES+' template<typename T> class CMutTSafe { public: void Step() { } };';
const TEMP_NEG='class CMutQ2 { public: CMutQ2() { } CMutQ2(int n) { } };';
const OP_ASSIGN='class CMutOp { public: void operator=(const CMutOp &o) { ObjectFind(0,"MUT"); } }; CMutOp g_opa, g_opb;';
const OP_OUT='class CMutOpO { public: bool operator==(const CMutOpO &o); }; bool CMutOpO::operator==(const CMutOpO &o) { ObjectFind(0,"MUT"); return true; }';
const OP_INDEX='class CMutIdx { public: int operator[](int i) { ObjectFind(0,"MUT"); return 0; } }; CMutIdx g_idx;';
const OP_PREFIX='class CMutNot { public: bool operator!() { ObjectFind(0,"MUT"); return false; } }; CMutNot g_not;';
const OP_AMBIG=OP_PREFIX+' class CMutOther { }; CMutNot *MutPick(int n) { return NULL; } CMutOther *MutPick(string s) { return NULL; }';
const OP_CALL='class CMutFn { public: int operator()(int n) { ObjectFind(0,"MUT"); return n; } }; CMutFn g_fn;';
const OP_NEG='class CMutOpN { public: void operator=(const CMutOpN &o) { ObjectFind(0,"MUT"); } int operator>>(int n) { ObjectFind(0,"MUT"); return 0; } };'+
 ' class CMutIdx { public: int operator[](int i) { ObjectFind(0,"MUT"); return 0; } };';
const IMPL_ASSIGN=OP_ASSIGN+' class CMutHold { public: CMutOp m; };';
const IMPL_NEG=OP_ASSIGN+' '+SCOPE_CLASSES+' class CMutQuietA { public: int n; CMutSafe s; };';
const IMPL_NESTED=IMPL_ASSIGN+' class CMutHold2 { public: CMutHold h; };';
const IMPL_ARR=OP_ASSIGN+' class CMutHoldArr { public: CMutOp items[2]; };';
const TPL_MEMBER_OP=OP_ASSIGN+' template<typename T> class CMutWrap { public: T item; void Copy(CMutWrap &o) { item=o.item; } };';
const RET_COPY='class CMutCopy { public: CMutCopy() { } CMutCopy(const CMutCopy &o) { ObjectFind(0,"MUT"); } }; CMutCopy g_cp; CMutCopy MutMakeCopy() { return g_cp; }';
const RET_STRUCT='struct SMutCopy { int n; SMutCopy() { } SMutCopy(const SMutCopy &o) { ObjectFind(0,"MUT"); } }; SMutCopy g_scp; SMutCopy MutMakeS() { return g_scp; }';
const RET_PTR='class CMutCopy { public: CMutCopy() { } CMutCopy(const CMutCopy &o) { ObjectFind(0,"MUT"); } }; CMutCopy g_cp; CMutCopy *MutGetPtr() { return GetPointer(g_cp); }';
const TPL_RET='class CMutCopy { public: CMutCopy() { } CMutCopy(const CMutCopy &o) { ObjectFind(0,"MUT"); } }; CMutCopy g_cp;'+
 ' template<typename T> T MutCopyT(T &a) { return a; } template<typename T> T *MutPtrT(T &a) { return GetPointer(a); }';
const NS_CTOR='namespace NMut { class CMutNs { public: CMutNs() { ObjectFind(0,"MUT"); } }; }';
const NS_NEW='namespace NMut { class CMutNs5 { public: CMutNs5() { ObjectFind(0,"MUT"); } }; }';
const NS_PARAM='namespace NMut { class CMutNs6 { public: void Run() { ObjectFind(0,"MUT"); } }; } NMut::CMutNs6 g_ns6; void MutUse6(NMut::CMutNs6 &x) { x.Run(); }';
const NS_NEG=SCOPE_CLASSES+' namespace NMut { class CMutNsQ { public: void Step() { } }; }';
const TPLL_ASSIGN=OP_ASSIGN+' template<typename T> void MutAssignL(T &a) { T x; x=a; }';
const TPLL_CTOR='class CMutTc { public: CMutTc() { ObjectFind(0,"MUT"); } }; CMutTc g_tc; template<typename T> void MutLocalT(T &a) { T x; }';
const TPLM_CTOR='class CMutTm { public: CMutTm() { ObjectFind(0,"MUT"); } }; template<typename T> class CMutHolderT { public: T item; };';
const TPLM_DTOR='class CMutTd { public: ~CMutTd() { ObjectFind(0,"MUT"); } }; template<typename T> class CMutHolderD { public: T item; };';
const TPLM_ASSIGN=OP_ASSIGN+' template<typename T> class CMutWrapI { public: T item; };';
const TPL_PTR_NEG='class CMutTc { public: CMutTc() { ObjectFind(0,"MUT"); } }; CMutTc g_tc;'+
 ' template<typename T> class CMutPtrHolder { public: T *item; }; template<typename T> void MutPtrLocal(T &a) { T *p=GetPointer(a); }';
const TPL_NEW='class CMutNw { public: CMutNw() { ObjectFind(0,"MUT"); } }; CMutNw g_nw;'+
 ' template<typename T> T *MutNewT(T &a) { return new T(); } template<typename T> CMutNw *MutNewC(T &a) { return new CMutNw(); }';
const TPL_ARR='class CMutTa { public: CMutTa() { ObjectFind(0,"MUT"); } }; template<typename T> class CMutArrHolder { public: T arr[]; }; CMutArrHolder<CMutTa> g_tah;';
const TPL_PARR='class CMutTa { public: CMutTa() { ObjectFind(0,"MUT"); } }; template<typename T> class CMutPArrHolder { public: T *arr[]; }; CMutPArrHolder<CMutTa> g_tph;';
const CMP_OBJ='class CMutRes { public: bool operator==(int n) { ObjectFind(0,"MUT"); return false; } };'+
 ' class CMutPlus { public: CMutRes operator+(int n) { CMutRes r; return r; } }; CMutPlus g_pl;';
const TPL_OP=OP_ASSIGN+' template<typename T> void MutAssign(T &a, T &b) { a=b; }';
const TPL_MEMBER='class CMutRun { public: void Run() { ObjectFind(0,"MUT"); } }; template<typename T> void MutRunT(T &a) { a.Run(); }';
const ARR_CTOR='class CMutEl { public: CMutEl() { ObjectFind(0,"MUT"); } }; CMutEl g_els[];';
const ARR_DTOR='class CMutElD { public: ~CMutElD() { ObjectFind(0,"MUT"); } }; CMutElD g_eld[];';
const ARR_MEMBER='class CMutEl { public: CMutEl() { ObjectFind(0,"MUT"); } }; class CMutHolderA { public: CMutEl items[]; void Grow() { ArrayResize(items,2); } }; CMutHolderA g_ha;';
const ARR_PARAM=ARR_CTOR+' void MutGrow(CMutEl &a[]) { ArrayResize(a,2); }';
const ARR_NEG=ARR_CTOR+' CMutEl *g_ptrs[]; int g_ints[];';

// ------------------------------------------------------------------------------------------------ 2. + 3. the EA
function eaSection(OPT,includeRoot){
 out('');
 out('== 2. the EA as committed ('+MAIN+' in '+OPT.root+')');
 // the switch-off table: the committed one less every guard whose text calls GoatChartHeadless()
 const OFF_FILE=path.join(TMP,'table-switch-off.json');
 const offData=JSON.parse(fs.readFileSync(DATA_FILE,'utf8'));let nOff=0;
 for(const f of Object.keys(offData.guards||{})){const keep=offData.guards[f].filter(g=>!/\bGoatChartHeadless\s*\(\s*\)/.test(g.guard.text));nOff+=offData.guards[f].length-keep.length;offData.guards[f]=keep;}
 fs.writeFileSync(OFF_FILE,JSON.stringify(offData,null,1));
 const hitsOf=(R,q)=>R.violations.filter(v=>v.api===q.api&&fnIs(v,q.fn)&&(!q.file||v.file===q.file)&&
  (!q.chainHas||Object.values(v.roots).some(ch=>ch.some(x=>x.fn.startsWith(q.chainHas)))));
 const base=runCheck(OPT.root,MAIN,includeRoot);
 if(base.code===2||!base.report){record('B58 worktree run (switch on)',false,['check broke (exit '+base.code+'): '+base.stderr.trim().split(/\r?\n/).slice(0,4).join(' | ')]);return;}
 {
  const R=base.report,lines=['check: exit '+base.code+', '+base.last];let ok=R.result==='PASS'&&base.code===0&&R.problems.length===0&&R.gateSites===0;
  if(!ok)lines.push('MISMATCH: expected PASS with exit 0, no gate site and no guard problems');
  for(const q of REQUIRED){const h=hitsOf(R,q).filter(v=>GATE.includes(v.class));if(h.length){ok=false;lines.push('STILL GATED: '+q.what+' -> '+h.map(v=>v.file+':'+v.line).join(', '));}}
  record('B58 worktree, switch on (committed table): PASS, no gate site, no guard problem',ok,lines);
 }
 const baseOff=runCheck(OPT.root,MAIN,includeRoot,OFF_FILE);
 if(baseOff.code===2||!baseOff.report){record('B58 worktree run (switch off)',false,['check broke (exit '+baseOff.code+'): '+baseOff.stderr.trim().split(/\r?\n/).slice(0,4).join(' | ')]);return;}
 {
  const R=baseOff.report,lines=['switch-off table: '+nOff+' GoatChartHeadless() guard(s) removed','check: exit '+baseOff.code+', '+baseOff.last];
  let ok=nOff>0&&R.result==='FAIL'&&baseOff.code===1&&R.problems.length===0&&R.gateSites>0;
  if(!ok)lines.push('MISMATCH: expected headless guards removed, then FAIL with exit 1, gate sites and no guard problems');
  for(const q of REQUIRED){
   const hits=hitsOf(R,q);
   if(q.fixed){if(hits.length){ok=false;lines.push('NOT FIXED: '+q.what+' -> '+hits.map(v=>v.file+':'+v.line).join(', '));}else lines.push('fixed ('+q.fixed+'): '+q.what+' is named nowhere');continue;}
   if(!hits.length){ok=false;lines.push('MISSING: '+q.what);continue;}
   if(!hits.every(v=>GATE.includes(v.class))){ok=false;lines.push('NOT GATED: '+q.what+' is '+[...new Set(hits.map(v=>v.class))].join(',')+' (v2 gates only '+GATE.join(', ')+')');}
   const resolved=hits.filter(v=>!v.approxOnly);
   lines.push('named: '+q.what+' -> '+hits.map(v=>(v.approxOnly?'~':'')+v.file+':'+v.line).join(', ')+'  [roots '+[...new Set(hits.flatMap(v=>Object.keys(v.roots)))].join(',')+']'+(resolved.length?'':'  (only through over-approximate edges)'));
   lines.push('       chain '+chainOf(resolved[0]||hits[0]));
  }
  record('B58 worktree, switch off (headless guards removed): FAIL naming every required site B58 keeps behind the switch; fixed rows nowhere',ok,lines);
 }

 out('');
 out('== 3. temp copy of the compile closure');
 const eaDir=path.join(TMP,'ea'),incDir=path.join(TMP,'include');
 const pristine=new Map(); // display name -> {abs, enc, bom, text}
 for(const f of base.report.files){
  const ext=f.startsWith('Include/');
  if(ext&&!includeRoot)throw new Error('external file '+f+' but no include root');
  const src=ext?path.join(includeRoot,f.slice(8)):path.join(OPT.root,f);
  const dst=ext?path.join(incDir,f.slice(8)):path.join(eaDir,f);
  fs.mkdirSync(path.dirname(dst),{recursive:true});
  fs.copyFileSync(src,dst);
  pristine.set(f,{abs:dst,...readText(dst)});
 }
 out('copied '+pristine.size+' closure files ('+[...pristine.keys()].filter(f=>f.startsWith('Include/')).length+' external) to '+path.relative(OPT.root,TMP));
 const control=runCheck(eaDir,MAIN,incDir);
 const baseKeys=new Set(base.report.violations.map(key));
 const C=evaluate('unmutated copy, switch on: the same sites as the worktree (PASS)',control,{result:'PASS',same:true},baseKeys);
 if(!C)return;
 const ctlKeys=new Set(C.violations.map(key));
 const controlOff=runCheck(eaDir,MAIN,incDir,OFF_FILE);
 const COff=evaluate('unmutated copy, switch off: the same sites as the worktree (FAIL)',controlOff,{result:'FAIL',same:true},new Set(baseOff.report.violations.map(key)));
 if(!COff)return;
 const ctlOffKeys=new Set(COff.violations.map(key));

 const L=f=>pristine.get(f).text.split('\n');
 const guards=(JSON.parse(fs.readFileSync(DATA_FILE,'utf8')).guards||{})[MAIN]||[];
 const guardLine=id=>{const g=guards.find(x=>x.id===id);if(!g)throw new Error('guard '+id+' not in the data file');return g.guard;};
 const tick=braceLineAfter(L(MAIN),/^void GoatTickBody\(\)/);
 const timerOnly=braceLineAfter(L(MAIN),/^void GoatDashPolicyHourlyTouch\(/);
 const tx=braceLineAfter(L(MAIN),/^void GoatTradeTransactionBody\(/);
 const timerBody=braceLineAfter(L(MAIN),/^void GoatTimerBody\(/);
 const wire=braceLineAfter(L('GOATAIWireV2.mqh'),/^\s*bool GetState\(string asset,SGOATAIWireV2State &state\)/);
 const dlg=braceLineAfter(L('Include/ControlsPlus/Dialog.mqh'),/^void CAppDialog::ChartEvent\(/);
 const INPUTS='GOAT_Inputs_Definitions.mqh';
 const brace=code=>({from:'{',to:'{ '+code});

 // A case: edits [{file, line, from, to} | {file, append} | {file, insertBefore, text}], then the expectation.
 const apply=(edits)=>{
  const touched=new Set();
  const work=new Map();
  for(const e of edits){
   const p=pristine.get(e.file);if(!p)throw new Error('not in the closure: '+e.file);
   if(!work.has(e.file))work.set(e.file,p.text);
   let t=work.get(e.file);
   const eol=t.includes('\r\n')?'\r\n':'\n';
   if(e.append!=null){if(!t.endsWith('\n'))t+=eol;t+=e.append+eol;}
   else{
    const lines=t.split('\n');
    if(e.insertBefore!=null){lines.splice(e.insertBefore-1,0,e.text+(eol==='\r\n'?'\r':''));}
    else{
     const l=lines[e.line-1];
     if(l==null||!l.includes(e.from))throw new Error(e.file+':'+e.line+' does not contain '+JSON.stringify(e.from));
     lines[e.line-1]=l.replace(e.from,e.to);
    }
    const nt=lines.join('\n');
    if(e.insertBefore==null&&nt.split('\n').length!==t.split('\n').length)throw new Error('edit moved lines in '+e.file);
    t=nt;
   }
   work.set(e.file,t);touched.add(e.file);
  }
  for(const [f,t] of work)writeText(pristine.get(f).abs,pristine.get(f),t);
  return touched;
 };
 const restore=touched=>{for(const f of touched){const p=pristine.get(f);writeText(p.abs,p,p.text);}};
 const editText=edits=>edits.map(e=>e.append!=null?e.file+' +EOF: '+e.append:e.insertBefore!=null?e.file+':'+e.insertBefore+' insert line '+JSON.stringify(e.text):e.file+':'+e.line+' '+JSON.stringify(e.from)+' -> '+JSON.stringify(e.to));

 const shiftGuardCount=guards.reduce((n,g)=>n+[g.guard,...(g.supports||[])].filter(x=>x.file===MAIN&&x.line>=timerBody+1).length,0);
 const dashG=guardLine('timer-dashboard'),refreshG=guardLine('timer-batch-refresh'),pollG=guardLine('setup-poll-dashboard');
 const cases=[
  {name:'forbidden call added in GoatTickBody: FAIL, exactly that site',
   edits:[{file:MAIN,line:tick,...brace('ObjectsTotal(0,0,-1);')}],
   exp:{result:'FAIL',added:[{api:'ObjectsTotal',cls:'forbidden',file:MAIN,line:tick,fn:'GoatTickBody',rootsInclude:['OnTick']}]}},
  {name:'forbidden call added in GoatDashPolicyHourlyTouch (reached only from OnTimer): FAIL, roots = OnTimer only',
   edits:[{file:MAIN,line:timerOnly,...brace('ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);')}],
   exp:{result:'FAIL',added:[{api:'ChartGetInteger',cls:'forbidden',file:MAIN,line:timerOnly,fn:'GoatDashPolicyHourlyTouch',roots:['OnTimer']}]}},
  {name:'forbidden call inside a #define (defined at the end of '+INPUTS+') used in GoatTradeTransactionBody: FAIL, via the macro',
   edits:[{file:INPUTS,append:'#define B58_MUT_PEEK(c) ObjectGetInteger(c,"b58",OBJPROP_TYPE)'},{file:MAIN,line:tx,...brace('B58_MUT_PEEK(0);')}],
   exp:{result:'FAIL',added:[{api:'ObjectGetInteger',cls:'forbidden',file:MAIN,line:tx,fn:'GoatTradeTransactionBody',rootsInclude:['OnTradeTransaction'],via:'B58_MUT_PEEK'}]}},
  {name:'forbidden call inside an EA .mqh class method (CGOATAIWireV2::GetState, GOATAIWireV2.mqh): FAIL',
   edits:[{file:'GOATAIWireV2.mqh',line:wire,...brace('ChartGetString(0,CHART_COMMENT);')}],
   exp:{result:'FAIL',added:[{api:'ChartGetString',cls:'forbidden',file:'GOATAIWireV2.mqh',line:wire,fn:'CGOATAIWireV2::GetState',rootsInclude:['OnTick']}]}},
  {name:'switch off: forbidden call inside a ControlsPlus class method (CAppDialog::ChartEvent, Dialog.mqh): FAIL, exactly that site',
   data:OFF_FILE,edits:[{file:'Include/ControlsPlus/Dialog.mqh',line:dlg,...brace('ObjectFind(0,"b58");')}],
   exp:{result:'FAIL',added:[{api:'ObjectFind',cls:'forbidden',file:'Include/ControlsPlus/Dialog.mqh',line:dlg,fn:'CAppDialog::ChartEvent',rootsInclude:['OnChartEvent']}]}},
  {name:'switch on: the same ControlsPlus call is cut by headless-chart-event (OnChartEvent returns first): PASS, set unchanged',
   edits:[{file:'Include/ControlsPlus/Dialog.mqh',line:dlg,...brace('ObjectFind(0,"b58");')}],
   exp:{result:'PASS',same:true}},
  {name:'forbidden names in comments (line comment, block comment, comment inside a #define body): set unchanged',
   edits:[{file:MAIN,line:tick,...brace('// ObjectsTotal(0,0,-1); ChartGetInteger(0,CHART_WIDTH_IN_PIXELS,0);')},
    {file:MAIN,line:timerOnly,...brace('/* ObjectFind(0,"b58"); EventChartCustom(0,0,0,0.0,""); */')},
    {file:INPUTS,append:'#define B58_MUT_QUIET(c) (c) /* ObjectFind(c,"b58") */'},{file:MAIN,line:tx,...brace('B58_MUT_QUIET(0);')}],
   exp:{result:'PASS',same:true}},
  {name:'forbidden names in string literals (also a #define of a string): set unchanged',
   edits:[{file:MAIN,line:tick,...brace('string b58_s1="ObjectsTotal(0,0,-1); ChartGetString(0,CHART_COMMENT)";')},
    {file:'GOATAIWireV2.mqh',line:wire,...brace('string b58_s2="EventChartCustom(0,0,0,0.0,\\"\\")";')},
    {file:INPUTS,append:'#define B58_MUT_TEXT "ObjectFind(0,\\"b58\\")"'},{file:MAIN,line:tx,...brace('string b58_s3=B58_MUT_TEXT;')}],
   exp:{result:'PASS',same:true}},
  {name:'guard text drift: the timer-dashboard condition widened in place: guard problem, cut lifted',
   edits:[{file:MAIN,line:dashG.line,from:'if(Mode_Operation==Operation_Dash)',to:'if(Mode_Operation==Operation_Dash || Mode_Operation==Operation_Standard)'}],
   exp:{result:'FAIL',problems:[/^guard timer-dashboard: DRIFT: /],problemCount:1}},
  {name:'guard weakened behind an unchanged prefix (timer-batch-refresh gains a top-level ||): guard problem, cut lifted',
   edits:[{file:MAIN,line:refreshG.line,from:'GlobalVariableGet("RefreshQueue")!=0)',to:'GlobalVariableGet("RefreshQueue")!=0 || GlobalVariableGet("B58_MUT")!=0)'}],
   exp:{result:'FAIL',problems:[/^guard timer-batch-refresh: a branch guard condition may not contain a top-level \|\|/],problemCount:1}},
  {name:'setup-poll-dashboard early return wrapped in another if on its own line (text and line unchanged): guard problem, cut lifted',
   edits:[{file:pollG.file,line:pollG.line,from:'if(Mode_Operation!=Operation_Dash || MQLInfoInteger(MQL_TESTER)) return;',
    to:'if(GlobalVariableCheck("B58_MUT")) { if(Mode_Operation!=Operation_Dash || MQLInfoInteger(MQL_TESTER)) return; }'}],
   exp:{result:'FAIL',anyChange:true,minAdded:1,problems:[/^guard setup-poll-dashboard: an early-return guard must be a top-level statement of GoatSetupControlPoll /],problemCount:1}},
  {name:'excluded class created with new on the trading path (CStrategyTesterDialog in GoatTickBody): guard problem',
   edits:[{file:MAIN,line:tick,...brace('CStrategyTesterDialog *b58_p=new CStrategyTesterDialog;')}],
   exp:{result:'FAIL',problems:[/^guard class-tester-dialog: CStrategyTesterDialog is created with new at /]}},
  {name:'excluded-class instance escapes as a pointer (GetPointer(TesterDialog) in GoatTickBody): guard problem',
   edits:[{file:MAIN,line:tick,...brace('CheckPointer(GetPointer(TesterDialog));')}],
   exp:{result:'FAIL',problems:[/^guard class-tester-dialog: instance TesterDialog escapes /]}},
  {name:'excluded class as a template argument (a CB58MutHolder<CStrategyTesterDialog> local in GoatTickBody, "T item"): guard problem (Codex\'s case)',
   edits:[{file:MAIN,line:tick,...brace('CB58MutHolder<CStrategyTesterDialog> b58_h;')},{file:MAIN,append:'template<typename T> class CB58MutHolder { public: T item; };'}],
   exp:{result:'FAIL',anyChange:true,problems:[/^guard class-tester-dialog: CStrategyTesterDialog is a template argument at GOAT V1\.49\.mq5:\d+; instances made through the template cannot be listed$/]}},
  {name:'one line inserted at the top of GoatTimerBody: every guard line below it drifts',
   edits:[{file:MAIN,insertBefore:timerBody+1,text:'   // b58 mutation: one inserted line'}],
   exp:{result:'FAIL',anyChange:true,problems:[/DRIFT: .*\(found at line [\d, ]+\)/],problemCount:shiftGuardCount}},
 ];
 for(const c of cases){
  let touched=new Set();
  try{
   touched=apply(c.edits);
   const run=runCheck(eaDir,MAIN,incDir,c.data);
   evaluate(c.name,run,c.exp,c.data===OFF_FILE?ctlOffKeys:ctlKeys,editText(c.edits).map(t=>(c.data===OFF_FILE?'switch off; ':'')+'edit: '+t));
  }finally{restore(touched);}
 }
}

function main(){
 const OPT=parseArgs(process.argv);
 const DATA=JSON.parse(fs.readFileSync(DATA_FILE,'utf8'));
 const includeRoot=OPT.include||process.env.GOAT_MQL5_INCLUDE||DATA.include_root||null;
 TMP=path.join(FIX,'.tmp-'+process.pid+'-'+Date.now());
 fs.mkdirSync(TMP,{recursive:true});
 try{
  cleanSection();
  eaSection(OPT,includeRoot&&fs.existsSync(includeRoot)?includeRoot:null);
 }finally{
  if(OPT.keep)out('kept '+TMP);
  else fs.rmSync(TMP,{recursive:true,force:true});
 }
 const bad=results.filter(r=>!r.ok);
 out('');
 out((bad.length?'PROOFS FAILED: ':'PROOFS HELD: ')+(results.length-bad.length)+'/'+results.length+(bad.length?' (failed: '+bad.map(r=>r.name).join('; ')+')':''));
 return bad.length?1:0;
}

if(require.main===module){
 try{process.exitCode=main();}
 catch(e){console.error('RUNNER BROKEN: '+(e&&e.stack||e));process.exitCode=2;}
}
