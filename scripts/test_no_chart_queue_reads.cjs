// B58 source check v2: no call that waits on the terminal's main thread is reachable from the trading path (goatai#2943,
// Claude-Mac 7469552948 item 1; scope ruled 7469700707 (b) and 7470056613; design: claude-pc-ops
// research/freeze-cause-1205/source-analysis.md section 3).
//
// From the trading entry points (OnTick, OnTimer, OnChartEvent, OnTradeTransaction) every builtin reached is classed by
// the table (scripts/no_chart_queue_reads.json):
// - GATE: a reachable site FAILS.
//   - "forbidden": waits on the terminal's main thread. Claude-Mac's item 1 list (ChartGetString, ChartGetInteger,
//     ObjectsTotal, ObjectGet*, ObjectName, ChartSymbol, ChartPeriod, ChartIndicatorsTotal) and every call a probe saw
//     in the main-thread wait (MT5 6380, T2 passes 2 and 3: ObjectFind, ObjectsDeleteAll, EventChartCustom; the 12-05
//     probe: ChartWindowFind, ChartXYToTimePrice).
//   - "unresolved": a member call the parser cannot resolve (it could be anything).
// - REPORT ONLY: listed with its chains, never FAILS.
//   - "throttled": a queued chart write that polls with a timed sleep while the main thread is held (pass 3: ObjectSet*,
//     ChartRedraw, ObjectCreate, ObjectDelete; ruling 7470056613, pass 4 with B59).
//   - "bounded": a series read (item 2): free on a built series, a stall that returns on an unbuilt one (pass 2).
//   - "unclassified": a builtin or DLL import with no row, or a row outside items 1 and 2 not measured on 6380.
// - ALLOWED (silent): "free" (measured not to wait), "trade" (MQL5 Trade Functions), "pure" (language, math, string,
//   array, conversion and time builtins).
// A call is not followed only when a guard-allowlist entry cuts it: each entry names its guard by file:line and exact text,
// and the check fails when that text is no longer at that line (drift) or no longer controls the cut call.
//
// HOW (deliberately over-approximate):
// - The compile closure from the main file: every #include, the EA's own files and the pinned external include root
//   (ControlsPlus, Charts, ChartObjects, Canvas, Trade, ...). #ifdef/#ifndef/#else/#endif are evaluated in compile order
//   with the #defines seen so far; #define bodies (object-like and function-like, # and ##) are expanded where they are
//   used, so a macro-generated function (ControlsPlus EVENT_MAP_BEGIN) or a call inside a macro body is seen at its use.
// - Comments, string and character literals are dropped by the lexer: a name in them is never a call.
// - Function bodies by brace matching: free functions, Class::Method definitions, inline class methods (nested classes
//   too), constructors with initializer lists, destructors.
// - Call graph by name, with one level of object context: a node is (function, exact class of `this`). A member call on a
//   receiver whose declared type is known goes to that class's method (and, for a pointer or reference, to every
//   override in its descendants); an unknown receiver goes to every method of that name in every class. Local objects,
//   `new` and `delete` reach constructors and destructors (CChartObject's destructor deletes its object).
// - The shortest chain from each root is printed with every call site.
//
// Usage: node scripts/test_no_chart_queue_reads.cjs [--root DIR] [--main FILE] [--data FILE] [--include DIR]
//        [--report FILE.json] [--verbose]
// Exit code: 0 = PASS, 1 = FAIL (a gate site, guard drift or an unresolved call), 2 = the check itself broke.
'use strict';
const fs=require('node:fs'),path=require('node:path');

// ------------------------------------------------------------------------------------------------------------ options
function parseArgs(argv){
 const o={root:path.join(__dirname,'..'),main:'GOAT V1.49.mq5',data:path.join(__dirname,'no_chart_queue_reads.json'),include:null,report:null,verbose:false};
 for(let i=2;i<argv.length;i++){
  const a=argv[i];
  if(a==='--root')o.root=path.resolve(argv[++i]);
  else if(a==='--main')o.main=argv[++i];
  else if(a==='--data')o.data=path.resolve(argv[++i]);
  else if(a==='--include')o.include=path.resolve(argv[++i]);
  else if(a==='--report')o.report=path.resolve(argv[++i]);
  else if(a==='--verbose')o.verbose=true;
  else throw new Error('unknown argument '+a);
 }
 return o;
}

// ------------------------------------------------------------------------------------------------------------ files
function readSource(abs){
 const b=fs.readFileSync(abs);
 if(b.length>=2&&b[0]===0xFF&&b[1]===0xFE)return b.subarray(2).toString('utf16le');
 if(b.length>=2&&b[0]===0xFE&&b[1]===0xFF)throw new Error('UTF-16 BE is not supported: '+abs);
 let s=b.toString('utf8');if(s.charCodeAt(0)===0xFEFF)s=s.slice(1);return s;
}
// Case-insensitive resolution (MetaEditor runs on Windows; the include names do not always match the file's case).
function ciResolve(dir,rel){
 let cur=dir;
 for(const part of rel.split(/[\\/]+/).filter(Boolean)){
  if(part==='.')continue;
  if(part==='..'){cur=path.dirname(cur);continue;}
  const exact=path.join(cur,part);
  if(fs.existsSync(exact)){cur=exact;continue;}
  let hit=null;
  try{hit=fs.readdirSync(cur).find(n=>n.toLowerCase()===part.toLowerCase());}catch{return null;}
  if(!hit)return null;
  cur=path.join(cur,hit);
 }
 return fs.existsSync(cur)&&fs.statSync(cur).isFile()?cur:null;
}

// ------------------------------------------------------------------------------------------------------------ lexer
// Tokens: {t:'id'|'num'|'str'|'chr'|'op'|'dir', v, file, line}. Comments vanish; string/char/colour/datetime literals
// become one token whose text is not kept, so nothing inside a literal can be read as code.
const OPS=['<<=','>>=','::','->','++','--','<<','>>','<=','>=','==','!=','&&','||','+=','-=','*=','/=','%=','&=','|=','^=','##'];
function lex(text,file){
 const toks=[];let i=0,line=1,atStart=true;const n=text.length;
 const skipBlock=()=>{i+=2;while(i<n&&!(text[i]==='*'&&text[i+1]==='/')){if(text[i]==='\n')line++;i++;}i+=2;};
 const quoted=(q)=>{let j=i+1;while(j<n&&text[j]!==q&&text[j]!=='\n'){if(text[j]==='\\')j++;j++;}return j;};
 while(i<n){
  const c=text[i];
  if(c==='\n'){line++;i++;atStart=true;continue;}
  if(c===' '||c==='\t'||c==='\r'||c==='\f'||c==='\v'||c==='\uFEFF'){i++;continue;}
  if(c==='/'&&text[i+1]==='/'){while(i<n&&text[i]!=='\n')i++;continue;}
  if(c==='/'&&text[i+1]==='*'){skipBlock();continue;}
  if(c==='#'&&atStart){
   const startLine=line;let s='';i++;
   while(i<n){
    const d=text[i];
    if(d==='\\'&&(text[i+1]==='\n'||(text[i+1]==='\r'&&text[i+2]==='\n'))){i+=text[i+1]==='\r'?3:2;line++;s+=' ';continue;}
    if(d==='\n')break;
    if(d==='"'||d==='\''){const j=quoted(d);s+=text.slice(i,j+1);i=j+1;continue;}
    if(d==='/'&&text[i+1]==='/'){while(i<n&&text[i]!=='\n')i++;break;}
    if(d==='/'&&text[i+1]==='*'){skipBlock();s+=' ';continue;}
    s+=d;i++;
   }
   toks.push({t:'dir',v:s.replace(/\r/g,'').trim(),file,line:startLine});
   continue;
  }
  atStart=false;
  if(/[A-Za-z_]/.test(c)){
   let j=i+1;while(j<n&&/[A-Za-z0-9_]/.test(text[j]))j++;
   const v=text.slice(i,j);
   if((v==='C'||v==='D')&&text[j]==='\''){i=j;const k=quoted('\'');toks.push({t:'chr',v:'\'\'',file,line});i=k+1;continue;}
   toks.push({t:'id',v,file,line});i=j;continue;
  }
  if(/[0-9]/.test(c)||(c==='.'&&/[0-9]/.test(text[i+1]||''))){
   const m=/^(0[xX][0-9a-fA-F]+|(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?)[A-Za-z]*/.exec(text.slice(i,i+64));
   toks.push({t:'num',v:m[0],file,line});i+=m[0].length;continue;
  }
  if(c==='"'){const j=quoted('"');toks.push({t:'str',v:'""',file,line});i=j+1;continue;}
  if(c==='\''){const j=quoted('\'');toks.push({t:'chr',v:'\'\'',file,line});i=j+1;continue;}
  let op=null;for(const o of OPS)if(text.startsWith(o,i)){op=o;break;}
  if(!op)op=c;
  toks.push({t:'op',v:op,file,line});i+=op.length;
 }
 return toks;
}

// ------------------------------------------------------------------------------------------------------------ preprocessor
function preprocess(mainAbs,root,includeRoot){
 const macros=new Map();
 for(const p of ['__MQL5__','__MQL__'])macros.set(p,{name:p,params:null,body:[],file:'<predefined>',line:0});
 const out=[],included=new Set(),files=[],imports=new Map(),rawLines=new Map(),notes=[];
 const display=abs=>{
  const rr=path.relative(root,abs);
  if(!rr.startsWith('..')&&!path.isAbsolute(rr))return rr.split(path.sep).join('/');
  if(includeRoot){const ri=path.relative(includeRoot,abs);if(!ri.startsWith('..')&&!path.isAbsolute(ri))return 'Include/'+ri.split(path.sep).join('/');}
  return abs.split(path.sep).join('/');
 };
 const resolveInclude=(rest,curAbs,tk)=>{
  let m=/^"([^"]+)"/.exec(rest.trim());
  if(m){
   const hit=ciResolve(path.dirname(curAbs),m[1])||(includeRoot&&ciResolve(includeRoot,m[1]));
   if(hit)return hit;
   throw new Error(tk.file+':'+tk.line+': #include "'+m[1]+'" not found');
  }
  m=/^<([^>]+)>/.exec(rest.trim());
  if(m){
   if(!includeRoot)throw new Error(tk.file+':'+tk.line+': #include <'+m[1]+'> needs the external include root (--include)');
   const hit=ciResolve(includeRoot,m[1]);
   if(hit)return hit;
   throw new Error(tk.file+':'+tk.line+': #include <'+m[1]+'> not found under '+includeRoot);
  }
  throw new Error(tk.file+':'+tk.line+': unreadable #include '+rest);
 };
 const instantiate=(m,args,use)=>{
  const hide=new Set(use.hide||[]);hide.add(m.name);
  const via=[...(use.via||[]),{name:m.name,file:m.file,line:m.line}];
  const res=[];
  for(let k=0;k<m.body.length;k++){
   const b=m.body[k];
   const pi=(args&&b.t==='id')?m.params.indexOf(b.v):-1;
   if(args&&b.t==='op'&&b.v==='#'&&m.body[k+1]&&m.params.indexOf(m.body[k+1].v)>=0){res.push({t:'str',v:'""',file:use.file,line:use.line,hide,via});k++;continue;}
   if(pi>=0){
    const a=args[pi]||[];
    const pasted=(m.body[k+1]&&m.body[k+1].v==='##')||(m.body[k-1]&&m.body[k-1].v==='##');
    for(const t of (pasted?a:expand(a)))res.push({...t,hide:new Set([...(t.hide||[]),...hide])});
    continue;
   }
   res.push({t:b.t,v:b.v,file:use.file,line:use.line,hide,via,paste:b.v==='##'});
  }
  // ## token pasting
  for(let k=0;k<res.length;k++){
   if(res[k].paste&&k>0&&k+1<res.length){
    const v=res[k-1].v+res[k+1].v;
    res.splice(k-1,3,{...res[k-1],v,t:/^[A-Za-z_]\w*$/.test(v)?'id':(/^[0-9]/.test(v)?'num':'op')});
    k--;
   }
  }
  return res.map(t=>{if(t.paste)delete t.paste;return t;});
 };
 function expand(toks){
  const res=[];let i=0;
  while(i<toks.length){
   const tk=toks[i];
   if(tk.t==='id'&&macros.has(tk.v)&&!(tk.hide&&tk.hide.has(tk.v))){
    const m=macros.get(tk.v);
    if(m.params===null){res.push(...expand(instantiate(m,null,tk)));i++;continue;}
    if(toks[i+1]&&toks[i+1].v==='('){
     let j=i+2,depth=0,cur=[];const args=[];
     for(;j<toks.length;j++){
      const t=toks[j],v=t.v;
      if(t.t==='op'&&(v==='('||v==='['||v==='{'))depth++;
      else if(t.t==='op'&&(v===')'||v===']'||v==='}')){if(depth===0&&v===')')break;depth--;}
      else if(t.t==='op'&&v===','&&depth===0){args.push(cur);cur=[];continue;}
      cur.push(t);
     }
     if(j<toks.length){
      args.push(cur);
      if(m.params.length===0&&args.length===1&&args[0].length===0)args.length=0;
      res.push(...expand(instantiate(m,args,tk)));i=j+1;continue;
     }
     notes.push(tk.file+':'+tk.line+': function-like macro '+tk.v+' with an unterminated argument list (not expanded)');
    }
   }
   res.push(tk);i++;
  }
  return res;
 }
 function evalIf(expr,tk){
  let e=expr.replace(/defined\s*\(\s*(\w+)\s*\)|defined\s+(\w+)/g,(_,a,b)=>macros.has(a||b)?'1':'0');
  e=e.replace(/[A-Za-z_]\w*/g,id=>{const m=macros.get(id);if(m&&!m.params&&m.body.length===1&&m.body[0].t==='num')return m.body[0].v;return '0';});
  if(/^[\d\s()!<>=&|+\-*/%]+$/.test(e)){try{return !!Function('return ('+e+')')();}catch{}}
  notes.push(tk.file+':'+tk.line+': #if '+expr+' not evaluated, taken as true');
  return true;
 }
 function processFile(abs){
  const key=abs.toLowerCase();if(included.has(key))return;included.add(key);
  const disp=display(abs);files.push(disp);
  const text=readSource(abs);rawLines.set(disp,text.split(/\r?\n/));
  const toks=lex(text,disp);
  const cond=[];let active=true,importLib=null,importBuf=[],seg=[];
  const flush=()=>{if(seg.length){out.push(...expand(seg));seg=[];}};
  for(const tk of toks){
   if(tk.t==='dir'){
    const m=/^(\w*)\s*([\s\S]*)$/.exec(tk.v);const d=m[1],rest=m[2];
    if(d==='ifdef'||d==='ifndef'){const name=(rest.trim().split(/\s+/)[0])||'';const c=active&&(d==='ifdef'?macros.has(name):!macros.has(name));cond.push({parent:active,taken:c});active=c;continue;}
    if(d==='if'){const c=active&&evalIf(rest,tk);cond.push({parent:active,taken:c});active=c;continue;}
    if(d==='elif'){const top=cond[cond.length-1];if(!top)throw new Error(tk.file+':'+tk.line+': #elif without #if');const c=top.parent&&!top.taken&&evalIf(rest,tk);top.taken=top.taken||c;active=c;continue;}
    if(d==='else'){const top=cond[cond.length-1];if(!top)throw new Error(tk.file+':'+tk.line+': #else without #if');active=top.parent&&!top.taken;top.taken=true;continue;}
    if(d==='endif'){const top=cond.pop();if(!top)throw new Error(tk.file+':'+tk.line+': #endif without #if');active=top.parent;continue;}
    if(!active)continue;
    flush();
    if(d==='include'){processFile(resolveInclude(rest,abs,tk));continue;}
    if(d==='define'){
     const dm=/^([A-Za-z_]\w*)(\(([^)]*)\))?([\s\S]*)$/.exec(rest);
     if(!dm)throw new Error(tk.file+':'+tk.line+': unreadable #define '+rest);
     const params=dm[2]!==undefined?dm[3].split(',').map(s=>s.trim()).filter(Boolean):null;
     const body=lex(dm[4],tk.file).map(b=>({...b,line:tk.line}));
     macros.set(dm[1],{name:dm[1],params,body,file:tk.file,line:tk.line});
     continue;
    }
    if(d==='undef'){macros.delete(rest.trim().split(/\s+/)[0]);continue;}
    if(d==='import'){
     const lib=/"([^"]*)"/.exec(rest);
     if(lib){importLib=lib[1];importBuf=[];}
     else{registerImports(importBuf,importLib);importLib=null;importBuf=[];}
     continue;
    }
    continue; // #property, #resource, #pragma: nothing callable
   }
   if(!active)continue;
   if(importLib!==null){importBuf.push(tk);continue;}
   seg.push(tk);
  }
  flush();
  if(cond.length)throw new Error(disp+': unterminated #ifdef/#ifndef');
  if(importLib!==null)throw new Error(disp+': unterminated #import "'+importLib+'"');
 }
 function registerImports(buf,lib){
  let depth=0,stmt=[];
  for(const t of buf){
   if(t.v==='(')depth++;else if(t.v===')')depth--;
   if(t.v===';'&&depth===0){
    const p=stmt.findIndex(x=>x.v==='(');
    if(p>0&&stmt[p-1].t==='id')imports.set(stmt[p-1].v,{lib,file:stmt[p-1].file,line:stmt[p-1].line});
    stmt=[];continue;
   }
   stmt.push(t);
  }
 }
 processFile(mainAbs);
 return {tokens:out,files,imports,rawLines,notes,macros};
}

// ------------------------------------------------------------------------------------------------------------ parser
const KEYWORDS=new Set(['if','for','while','switch','return','sizeof','else','do','case','default','break','continue','new','delete','typename','operator','this','true','false','NULL','goto','throw','catch','try','template','class','struct','enum','union','public','private','protected','virtual','static','const','input','sinput','extern','override','final','namespace','typedef','using','export']);
const TYPEWORDS=new Set(['void','bool','char','uchar','short','ushort','int','uint','long','ulong','float','double','string','color','datetime','unsigned','signed','vector','matrix','vectorf','matrixf','complex']);
const MODIFIERS=new Set(['static','virtual','const','input','sinput','extern','override','final','inline','export']);
// scalar types: a local of one is recorded (never a class), so an operator or array op on it reaches nothing
const SCALARS=new Set(['bool','char','uchar','short','ushort','int','uint','long','ulong','float','double','string','color','datetime']);
// tokens that are never an overloaded operator use
const NOT_OPS=new Set(['.','->','::','?',':',';',',','{','}','(',')',']','#','##']);
// array builtins that construct or destroy the elements of an object array
const ARRAY_LIFE=new Set(['ArrayResize','ArrayFree','ArrayRemove','ArrayInsert','ArrayCopy']);

function parse(T){
 // bracket matching over the whole translation unit
 const match=new Int32Array(T.length).fill(-1);
 {
  const st=[];const pair={')':'(',']':'[','}':'{'};
  for(let i=0;i<T.length;i++){
   const t=T[i];if(t.t!=='op')continue;
   if(t.v==='('||t.v==='['||t.v==='{')st.push(i);
   else if(t.v===')'||t.v===']'||t.v==='}'){
    const o=st.pop();
    if(o===undefined||T[o].v!==pair[t.v])throw new Error(t.file+':'+t.line+': unbalanced "'+t.v+'"'+(o!==undefined?' (opened by "'+T[o].v+'" at '+T[o].file+':'+T[o].line+')':''));
    match[o]=i;match[i]=o;
   }
  }
  if(st.length){const o=T[st[st.length-1]];throw new Error(o.file+':'+o.line+': unclosed "'+o.v+'"');}
 }
 const classes=new Map();   // name -> {name,base,kind,file,line,members:Map,methods:Map(name->[func]),outer}
 const funcs=[];            // {id,name,owner,kind,file,line,start,end,initStart,initEnd,ret,params}
 const globals=new Map();   // name -> {type,ptr,file,line}
 const freeFuncs=new Map(); // name -> [func]
 const protoRet=new Map();  // "Owner::name" -> [{type,ptr,arity}], one per prototype (overloads keep their own)
 const protoArity=new Map(); // "Owner::name" -> [{total,required}], from prototypes (defaults live on the declaration)
 const arrayElem=new Set();  // element types of object (not pointer) arrays declared anywhere: what an array op may build
 const tplParams=new Set();  // template type parameter names ("T"): a value of one may be any class
 const arityOf=(p,pe)=>{
  if(pe===p+1||(pe===p+2&&T[p+1].v==='void'))return {total:0,required:0};
  let total=0,required=0;
  for(const [ps,qe] of splitTop(p+1,pe,',')){total++;let opt=false;for(let k=ps;k<qe;k++){if(T[k].v==='=')opt=true;if(T[k].v==='...'||(T[k].v==='.'&&T[k+1]&&T[k+1].v==='.'))return {total:Infinity,required};}if(!opt)required++;}
  return {total,required};
 };
 const declTypeOf=(seg)=>{  // [type, ptr] from declaration tokens (modifiers dropped)
  let k=0;while(k<seg.length&&seg[k].t==='id'&&MODIFIERS.has(seg[k].v))k++;
  if(k>=seg.length||seg[k].t!=='id')return null;
  let type=seg[k].v;
  while(seg[k+1]&&seg[k+1].v==='::'&&seg[k+2]&&seg[k+2].t==='id'){type=seg[k+2].v;k+=2;}
  // "CBox<int> m;": the template argument list belongs to the type (Codex P2 on GOAT-EA#391; a member of a template
  // class type must still carry its constructor and destructor into the containing class's lifecycle)
  if(seg[k+1]&&seg[k+1].v==='<'){let d=0,j=k+1;for(;j<seg.length;j++){const v=seg[j].v;if(v==='<')d++;else if(v==='>')d--;else if(v==='>>')d-=2;if(d<=0)break;}if(d===0)k=j;}
  return {type,k};
 };
 function splitTop(s,e,sep){const parts=[];let cur=s;for(let k=s;k<e;k++){const v=T[k].v;if(T[k].t==='op'&&(v==='('||v==='['||v==='{')){k=match[k];continue;}if(T[k].t==='op'&&v===sep){parts.push([cur,k]);cur=k+1;}}parts.push([cur,e]);return parts;}
 function recordDeclaration(s,e,cls){
  const seg=T.slice(s,e);
  if(!seg.length)return;
  const dt=declTypeOf(seg);if(!dt)return;
  // a prototype: name '(' right after the type part
  const first=s+dt.k+1;
  let k=first;while(k<e&&(T[k].v==='*'||T[k].v==='&'))k++;
  if(k<e&&T[k].t==='id'&&T[k+1]&&T[k+1].v==='('&&k+1<e){
   const key=(cls||'')+'::'+T[k].v,ar=arityOf(k+1,match[k+1]);
   if(!protoRet.has(key))protoRet.set(key,[]);protoRet.get(key).push({type:dt.type,ptr:T.slice(first,k).some(x=>x.v==='*'||x.v==='&'),arity:ar});
   if(!protoArity.has(key))protoArity.set(key,[]);protoArity.get(key).push(ar);
   return;
  }
  if(k<e&&T[k].t==='op'&&T[k].v==='~')return;
  for(const [ps,pe] of splitTop(first,e,',')){
   let q=ps,ptr=false,star=false;while(q<pe&&(T[q].v==='*'||T[q].v==='&')){ptr=true;if(T[q].v==='*')star=true;q++;}
   if(q<pe&&T[q].t==='id'&&!KEYWORDS.has(T[q].v)){
    const arr=!!(T[q+1]&&T[q+1].v==='['&&q+1<pe);
    if(arr&&!star)arrayElem.add(dt.type);
    const d={type:dt.type,ptr,star,arr,file:T[q].file,line:T[q].line};
    if(cls)classes.get(cls).members.set(T[q].v,d);else globals.set(T[q].v,d);
   }
  }
 }
 function recordFunction(s,b,close,cls){
  // "operator<sym>(": an overloaded operator is a method named "operator<sym>" ("operator=", "operator[]", "operator()")
  // (Codex P2 on GOAT-EA#391: the body was dropped because the token before "(" is "=", so its calls were never seen)
  let opAt=-1;for(let k=s;k<b;k++){if(T[k].t==='op'&&(T[k].v==='('||T[k].v==='['))break;if(T[k].t==='id'&&T[k].v==='operator'){opAt=k;break;}}
  let p=-1,ni,name,kind='func';
  if(opAt>=0){
   const a=T[opAt+1],c=T[opAt+2];let sym=null;
   if(a&&a.v==='('&&c&&c.v===')'){sym='()';p=opAt+3;}
   else if(a&&a.v==='['&&c&&c.v===']'){sym='[]';p=opAt+3;}
   else if(a&&a.t==='op'&&a.v!=='('){sym=a.v;p=opAt+2;}
   if(!sym||p>=b||!T[p]||T[p].v!=='(')return false;   // a conversion operator or another form: not recorded
   ni=opAt;name='operator'+sym;kind='operator';
  }else{
   // first '(' at depth 0 in [s,b)
   for(let k=s;k<b;k++){if(T[k].v==='('&&T[k].t==='op'){p=k;break;}if(T[k].v==='['){k=match[k];}}
   if(p<0||p===s)return false;
   ni=p-1;name=T[ni].v;
   if(T[ni].t!=='id')return false;
  }
  let owner=cls,qualStart=ni;
  if(T[ni-1]&&T[ni-1].v==='~'){kind='dtor';qualStart=ni-1;}
  if(T[qualStart-1]&&T[qualStart-1].v==='::'&&T[qualStart-2]&&T[qualStart-2].t==='id'){owner=T[qualStart-2].v;qualStart-=2;while(T[qualStart-1]&&T[qualStart-1].v==='::'&&T[qualStart-2]&&T[qualStart-2].t==='id')qualStart-=2;}
  // "CBox<T>::Run(...)": a template class's method defined outside the class belongs to CBox, not to a free Run
  else if(T[qualStart-1]&&T[qualStart-1].v==='::'&&T[qualStart-2]&&(T[qualStart-2].v==='>'||T[qualStart-2].v==='>>')){
   let d=0,j=qualStart-2;for(;j>s;j--){const v=T[j].v;if(v==='>')d++;else if(v==='>>')d+=2;else if(v==='<')d--;if(d<=0)break;}
   if(d===0&&T[j-1]&&T[j-1].t==='id'){owner=T[j-1].v;qualStart=j-1;}
  }
  if(kind==='func'&&owner&&name===owner)kind='ctor';
  if(kind==='dtor')name='~'+name;
  const pe=match[p];
  let initStart=-1;
  for(let k=pe+1;k<b;k++)if(T[k].v===':'){initStart=k+1;break;}
  const retSeg=T.slice(s,qualStart).filter(x=>!(x.t==='id'&&MODIFIERS.has(x.v)));
  const ret=retSeg.length&&retSeg[0].t==='id'?{type:retSeg[0].v,ptr:retSeg.some(x=>x.v==='*'||x.v==='&')}:null;
  const params=new Map();
  if(pe>p+1)for(const [ps,qe] of splitTop(p+1,pe,',')){
   let eq=qe;for(let k=ps;k<qe;k++)if(T[k].v==='='){eq=k;break;}
   const seg=T.slice(ps,eq).filter(x=>!(x.t==='id'&&MODIFIERS.has(x.v)));
   const ids=seg.filter(x=>x.t==='id');
   if(ids.length>=2){
    let pname=ids[ids.length-1].v;
    // a reference or pointer parameter may be any descendant; star: a pointer; arr: an array ("CBox &a[]")
    const star=seg.some(x=>x.v==='*'),arr=seg.some(x=>x.v==='[');
    // the type: the first name, or the last name of a qualified chain ("NMut::CBox &b")
    let ti=seg.indexOf(ids[0]);while(seg[ti+1]&&seg[ti+1].v==='::'&&seg[ti+2]&&seg[ti+2].t==='id'&&seg[ti+2]!==ids[ids.length-1])ti+=2;
    const ptype=seg[ti].v;
    params.set(pname,{type:ptype,ptr:true,star,arr});
    if(arr&&!star)arrayElem.add(ptype);
   }
  }
  const f={id:funcs.length,name,owner:owner||null,kind,file:T[ni].file,line:T[ni].line,start:b,end:close,initStart,initEnd:initStart>=0?b:-1,ret,params,locals:null,arity:arityOf(p,pe)};
  funcs.push(f);
  if(owner){
   if(!classes.has(owner))classes.set(owner,{name:owner,base:null,kind:'class',file:f.file,line:f.line,members:new Map(),methods:new Map(),outer:null,implicit:true});
   const c=classes.get(owner);if(!c.methods.has(name))c.methods.set(name,[]);c.methods.get(name).push(f);
  }else{if(!freeFuncs.has(name))freeFuncs.set(name,[]);freeFuncs.get(name).push(f);}
  return true;
 }
 function parseClass(i,outer){
  const kind=T[i].v;i++;
  if(T[i].t!=='id')return i;
  const name=T[i].v,ctok=T[i];i++;
  if(T[i].v===';')return i+1;
  let base=null;
  if(T[i].v===':'){i++;while(i<T.length&&T[i].v!=='{'&&T[i].v!==';'){if(T[i].t==='id'&&!['public','private','protected','virtual'].includes(T[i].v))base=T[i].v;if(T[i].v==='<'){while(T[i].v!=='>')i++;}i++;}}
  while(i<T.length&&T[i].v!=='{'&&T[i].v!==';'){if(T[i].v==='(')i=match[i];i++;}
  if(T[i].v===';')return i+1;
  const close=match[i];
  const prev=classes.get(name);
  const c={name,base,kind,file:ctok.file,line:ctok.line,members:prev&&prev.implicit?prev.members:new Map(),methods:prev&&prev.implicit?prev.methods:new Map(),outer};
  classes.set(name,c);
  parseScope(i+1,close,name);
  i=close+1;
  // declarators after the closing brace: "} name;"
  let j=i;while(j<T.length&&T[j].v!==';'){if(T[j].t==='id'){const d={type:name,ptr:false,file:T[j].file,line:T[j].line};if(outer)classes.get(outer).members.set(T[j].v,d);else globals.set(T[j].v,d);}j++;}
  return j+1;
 }
 function parseScope(i,end,cls){
  while(i<end){
   const tk=T[i];
   if(tk.v===';'){i++;continue;}
   if(tk.t==='id'&&(tk.v==='public'||tk.v==='private'||tk.v==='protected')&&T[i+1]&&T[i+1].v===':'){i+=2;continue;}
   if(tk.t==='id'&&(tk.v==='class'||tk.v==='struct'||tk.v==='interface'||tk.v==='union')){i=parseClass(i,cls);continue;}
   if(tk.t==='id'&&tk.v==='enum'){while(i<end&&T[i].v!=='{'&&T[i].v!==';')i++;if(T[i].v==='{')i=match[i]+1;while(i<end&&T[i].v!==';')i++;i++;continue;}
   // "template<typename T, class U>": T and U are template type parameters, of unknown type wherever they are used
   if(tk.t==='id'&&tk.v==='template'){i++;if(T[i]&&T[i].v==='<'){let d=0;for(;i<end;i++){if((T[i].v==='typename'||T[i].v==='class')&&T[i+1]&&T[i+1].t==='id')tplParams.add(T[i+1].v);if(T[i].v==='<')d++;else if(T[i].v==='>'){d--;if(d===0){i++;break;}}else if(T[i].v==='>>'){d-=2;if(d<=0){i++;break;}}}}continue;}
   if(tk.t==='id'&&tk.v==='typedef'){while(i<end&&T[i].v!==';'){if(T[i].v==='('||T[i].v==='{')i=match[i];i++;}i++;continue;}
   if(tk.t==='id'&&tk.v==='namespace'){i++;while(i<end&&T[i].v!=='{')i++;const close=match[i];parseScope(i+1,close,cls);i=close+1;continue;}
   let j=i;
   while(j<end){const v=T[j].v;if(T[j].t==='op'&&(v==='('||v==='[')){j=match[j]+1;continue;}if(T[j].t==='op'&&(v===';'||v==='{'||v==='}'))break;j++;}
   if(j>=end){i=end;break;}
   if(T[j].v==='{'){
    let isInit=false;
    for(let k=i;k<j;k++){if(T[k].t==='op'&&(T[k].v==='('||T[k].v==='[')){k=match[k];continue;}if(T[k].v==='='&&!(T[k-1]&&T[k-1].v==='operator')){isInit=true;break;}}
    const close=match[j];
    if(isInit){i=close+1;while(i<end&&T[i].v!==';'){if(T[i].v==='('||T[i].v==='{'||T[i].v==='[')i=match[i];i++;}i++;continue;}
    if(!recordFunction(i,j,close,cls)){/* an anonymous block: skip */}
    i=close+1;continue;
   }
   if(T[j].v==='}'){i=j+1;continue;}
   recordDeclaration(i,j,cls);
   i=j+1;
  }
  return i;
 }
 parseScope(0,T.length,null);
 return {match,classes,funcs,globals,freeFuncs,protoRet,protoArity,arrayElem,tplParams};
}

// ------------------------------------------------------------------------------------------------------------ call sites
// Per function, the raw call sites (context-free); resolved per object context during the walk.
function buildSites(T,M){
 const {match,classes}=M;
 const opSyms=new Set();   // operator symbols some class overloads ("=", "[]", "==", ...)
 for(const c of classes.values())for(const n of c.methods.keys())if(n.startsWith('operator')&&n.length>8)opSyms.add(n.slice(8));
 for(const f of M.funcs){
  // locals: name -> every declaration of it in the function, each with its lexical scope [at, end). A use resolves to
  // the innermost declaration in scope at that token (localAt), so reusing a name in another block for another class
  // can never hide a reachable call (Codex P2 on GOAT-EA#391). Parameters are in scope for the whole function.
  const sites=[],locals=new Map();
  const declAt=new Set();   // "Type name(args)" names seen by the declaration scanner: not calls
  const addLocal=(n,d)=>{if(!locals.has(n))locals.set(n,[]);locals.get(n).push(d);};
  for(const [n,d] of f.params)addLocal(n,{...d,at:-1,end:Infinity});
  const encl=new Map(); // body token -> innermost enclosing '{' or '(' (the function's own '{' at the top)
  {const st=[f.start];for(let k=f.start+1;k<f.end;k++){const v=T[k].v;encl.set(k,st[st.length-1]);if(T[k].t!=='op')continue;if(v==='{'||v==='(')st.push(k);else if((v==='}'||v===')')&&st.length>1)st.pop();}}
  const scopeEnd=q=>{
   if(q<=f.start||q>=f.end)return f.end;              // the constructor initializer list: the whole body
   let o=encl.get(q);
   while(o!==f.start&&T[o].v==='('){
    // for/if/while/switch(Type x...): x ends with the controlled statement, an if's else chain included (Codex P2 on
    // GOAT-EA#391: a condition declaration must not hide an outer receiver after the statement)
    const kw=T[o-1];
    if(kw&&kw.t==='id'&&COND_KW.has(kw.v))return statementEnd(T,match,o-1)+1;
    o=encl.get(o);
   }
   return o===f.start?f.end:match[o];
  };
  const ranges=[[f.start+1,f.end]];
  if(f.initStart>=0)ranges.unshift([f.initStart,f.initEnd]);
  // locals: "Type [*|&] name" where Type is a known class/struct, and the declarators that follow it. Scalar locals
  // ("int n", "string s[]") are recorded too, with no sites: an operator or array op on them reaches no class.
  const declNames=new Set();   // token index of every local's declared name
  for(const [s,e] of ranges)for(let k=s;k<e;k++){
   const t=T[k];
   if(t.t!=='id')continue;
   const scalar=SCALARS.has(t.v);
   // "T x;" in a template: T may be instantiated with any class, so x is a possible object (Codex P2 on GOAT-EA#391: an
   // unrecorded T local hid its constructor, destructor and operators)
   const tpl=!scalar&&!classes.has(t.v)&&M.tplParams.has(t.v);
   if(!scalar&&!classes.has(t.v)&&!tpl)continue;
   const prev=T[k-1];
   // "NMut::CBox b;" is a declaration too (Ops probe on GOAT-EA#391: a namespace-qualified local had no constructor
   // site); a static member use "CBox::Count(...)" never matches the declarator shape checked below
   if(prev&&(prev.v==='.'||prev.v==='->'||prev.v==='new'))continue;
   if(prev&&prev.v==='::'&&(scalar||!(T[k-2]&&T[k-2].t==='id')))continue;
   let q=k+1,ptr=false,star=false;
   // "CBox<int> box": skip the template argument list; a class name is never a value, so "<" after it opens one
   // (Codex P2 on GOAT-EA#391: the declaration was skipped with its constructor and destructor)
   if(!scalar&&!tpl&&T[q]&&T[q].v==='<'){const z=skipTemplateArgs(T,q);if(z<0)continue;q=z;}
   while(T[q]&&(T[q].v==='*'||T[q].v==='&')){ptr=true;if(T[q].v==='*')star=true;q++;}
   if(!(T[q]&&T[q].t==='id'&&!KEYWORDS.has(T[q].v)))continue;
   const nx=T[q+1]&&T[q+1].v;
   if(![';',',','=','[',')','('].includes(nx))continue;
   addLocal(T[q].v,{type:t.v,ptr,star,arr:nx==='[',at:q,end:scopeEnd(q)});declNames.add(q);
   if(scalar){
    let r=q+1;
    for(;r<e;r++){const v=T[r].v;if(v==='('||v==='['||v==='{'){r=match[r];continue;}if(v===';'||v===')')break;if(v===','&&T[r+1]&&T[r+1].t==='id'&&!KEYWORDS.has(T[r+1].v)){const z=r+1;addLocal(T[z].v,{type:t.v,ptr:false,star:false,arr:!!(T[z+1]&&T[z+1].v==='['),at:z,end:scopeEnd(z)});declNames.add(z);}}
    continue;
   }
   if(nx==='['&&!star&&!tpl)M.arrayElem.add(t.v);
   // an object (not a pointer or reference) is constructed and destroyed here, "CBox box(1);" and "CBox<int> box(1);"
   // included: this scanner owns "Type name(args)", and the call scanner skips the name (Ops self-probe on GOAT-EA#391:
   // after "CBox<int>" the name read as a call to an unknown function "box", and no constructor was recorded). A T object
   // is a 'tplobj' site: any class's constructors and destructor.
   const okind=tpl?'tplobj':'object';
   if(!ptr&&nx!==')'){sites.push({kind:okind,cls:t.v,k,via:t.via});if(nx==='(')declAt.add(q);}
   // further declarators: ", [*] name" and ", name(args)"; every object among them is constructed too (Codex P2 on
   // GOAT-EA#391: "CBox *p, box;" recorded no lifecycle for box)
   let r=q+1;
   for(;r<e;r++){const v=T[r].v;if(v==='('||v==='['||v==='{'){r=match[r];continue;}if(v===';'||v===')')break;if(v===','){let z=r+1,zp=false,zs=false;while(T[z]&&(T[z].v==='*'||T[z].v==='&')){zp=true;if(T[z].v==='*')zs=true;z++;}if(T[z]&&T[z].t==='id'){const za=!!(T[z+1]&&T[z+1].v==='[');addLocal(T[z].v,{type:t.v,ptr:zp,star:zs,arr:za,at:z,end:scopeEnd(z)});declNames.add(z);if(za&&!zs&&!tpl)M.arrayElem.add(t.v);if(!zp){sites.push({kind:okind,cls:t.v,k:z,via:t.via});if(T[z+1]&&T[z+1].v==='(')declAt.add(z);}}}}
  }
  // An overloaded operator applied here is a call to "operator<sym>" of its (left, or for a prefix operator its only)
  // operand's class (Codex P2 on GOAT-EA#391: "a=b" with a CBox::operator= that reads the chart gave no site). Only the
  // symbols some class overloads are looked at, so a program without overloads gets no op sites at all.
  const fwdEnd=(q)=>{   // the last token of the primary expression that starts at q ("a", "a.b[i].c()", "(x)"), or -1
   let z=q;const t0=T[z];if(!t0)return -1;
   if(t0.v==='(')z=match[z];else if(!((t0.t==='id'&&!KEYWORDS.has(t0.v))||t0.v==='this'))return -1;
   for(;;){const n=T[z+1];if(!n)break;if(n.v==='('||n.v==='['){z=match[z+1];continue;}if((n.v==='.'||n.v==='->')&&T[z+2]&&T[z+2].t==='id'){z+=2;continue;}break;}
   return z;
  };
  const isLit=x=>x&&(x.t==='num'||x.t==='str'||x.t==='chr');
  const opSite=(k)=>{
   const t=T[k],prev=T[k-1];
   if(NOT_OPS.has(t.v))return null;
   const sym=t.v==='['?'[]':t.v;
   if(!opSyms.has(sym))return null;
   // a type context, not an operator: "CBox *p", "int &r", "CBox<int>", "dynamic_cast<CBox*>"
   if(prev&&prev.t==='id'&&(classes.has(prev.v)||TYPEWORDS.has(prev.v)||prev.v==='dynamic_cast'))return null;
   if(sym==='>'||sym==='>>'){const z=templateOpen(T,k);if(z>0&&T[z-1]&&T[z-1].t==='id'&&(classes.has(T[z-1].v)||T[z-1].v==='dynamic_cast'))return null;}
   // a left operand ends here; never for "!" or "~" (prefix only), nor after an if/while/for/switch condition's ")"
   const condClose=prev&&prev.v===')'&&T[match[k-1]-1]&&T[match[k-1]-1].t==='id'&&COND_KW.has(T[match[k-1]-1].v);
   const left=sym!=='!'&&sym!=='~'&&!condClose&&prev&&((prev.t==='id'&&!KEYWORDS.has(prev.v))||prev.v==='this'||prev.v===')'||prev.v===']');
   if(sym==='[]'){if(!left||declNames.has(k-1))return null;return {kind:'op',sym,opnd:k-1,index:true};}   // "CBox a[3]" declares
   if(left)return {kind:'op',sym,opnd:k-1};          // binary or postfix: the member operator of the left operand
   if(isLit(prev))return null;                         // "1 + x": a member operator never has a literal on its left
   if(isLit(T[k+1]))return null;                      // "-1", "!0"
   return {kind:'op',sym,opnd:fwdEnd(k+1)};           // prefix: the operand on the right (-1: unknown)
  };
  for(const [s,e,isInit] of ranges.map((r,ix)=>[r[0],r[1],f.initStart>=0&&ix===0]))for(let k=s;k<e;k++){
   const t=T[k];
   if(t.t==='id'&&t.v==='delete'){
    let r=k+1;while(r<e&&T[r].v!==';'&&T[r].v!==')')r++;
    sites.push({kind:'delete',recvEnd:r-1,k,via:t.via});continue;
   }
   if(t.t==='op'){if(opSyms.size){const o=opSite(k);if(o)sites.push({...o,k,via:t.via});}continue;}
   if(t.t!=='id'||declAt.has(k))continue;
   const prev=T[k-1],next=T[k+1];
   // "new NMut::CBox(...)": the class is the last name of the qualified chain
   if(prev&&prev.v==='new'){let z=k;while(T[z+1]&&T[z+1].v==='::'&&T[z+2]&&T[z+2].t==='id')z+=2;sites.push({kind:'new',cls:T[z].v,k,via:t.via});k=z;continue;}
   // a temporary "CBox(args)" or "CBox<int>(args)" ("return CBox(1);", "CBox(1).Run();") is constructed and destroyed
   // here; a class name is never a function (Ops self-probe on GOAT-EA#391: the template form recorded no site at all,
   // so its constructor was never reached). A base class named in an initializer list is not a temporary: the
   // constructor's own lifecycle walk covers it.
   if(classes.has(t.v)&&next&&(next.v==='('||next.v==='<')&&!(prev&&(prev.v==='.'||prev.v==='->'||prev.v==='::'||prev.v==='~'))
      &&!(isInit&&(!prev||prev.v===':'||prev.v===','))){
    const z=next.v==='<'?skipTemplateArgs(T,k+1):k+1;
    if(z>0&&T[z]&&T[z].v==='('){sites.push({kind:'object',cls:t.v,k,via:t.via,temp:true});continue;}
   }
   if(!next||next.v!=='(')continue;
   if(KEYWORDS.has(t.v)||TYPEWORDS.has(t.v))continue;
   if(isInit&&(!prev||prev.v===':'||prev.v===','))continue;    // "m_member(" in an initializer list
   if(prev&&(prev.v==='.'||prev.v==='->')){sites.push({kind:'member',name:t.v,recvEnd:k-2,k,via:t.via});continue;}
   if(prev&&prev.v==='::'){
    const q=T[k-2];
    if(q&&q.t==='id'&&!KEYWORDS.has(q.v))sites.push({kind:'qual',qual:q.v,name:t.v,k,via:t.via});
    else sites.push({kind:'global',name:t.v,k,via:t.via});   // "::Name(" (also after else/return)
    continue;
   }
   if(prev&&prev.v==='~')continue;
   if(prev&&prev.t==='id'&&!KEYWORDS.has(prev.v)){
    // "Type name(args)": a declaration that constructs an object
    if(classes.has(prev.v))sites.push({kind:'object',cls:prev.v,k,via:t.via});
    else if(!TYPEWORDS.has(prev.v))sites.push({kind:'free',name:t.v,k,via:t.via,odd:'after identifier '+prev.v});
    continue;
   }
   sites.push({kind:'free',name:t.v,k,via:t.via});
   // ArrayResize/ArrayFree/... on an array of objects construct or destroy its elements (Codex P2 on GOAT-EA#391):
   // a second site carries the first argument, whose element class is resolved per context
   if(ARRAY_LIFE.has(t.v)){const o=k+1,c=match[o];let a=c;for(let r=o+1;r<c;r++){const v=T[r].v;if(v==='('||v==='['||v==='{'){r=match[r];continue;}if(v===','){a=r;break;}}if(a>o+1)sites.push({kind:'arrayop',name:t.v,argEnd:a-1,k,via:t.via});}
  }
  // "return x;" in a function returning a class or struct object by value copies x into the caller's temporary (a
  // constructor, the copy constructor among them) that is destroyed later; the site is in the callee, so every caller
  // that reaches it counts whether or not it keeps the result (Codex P2 on GOAT-EA#391: "CBox Make(){ return g; }"
  // with ObjectFind in the copy constructor read PASS)
  if(f.ret&&!f.ret.ptr&&classes.has(f.ret.type))
   for(let k=f.start+1;k<f.end;k++)if(T[k].t==='id'&&T[k].v==='return'&&T[k+1]&&T[k+1].v!==';')sites.push({kind:'object',cls:f.ret.type,k,via:T[k].via,ret:true});
  // a template function returning a T by value: T may be any class, so every class's copy constructor and destructor
  // (over-approximate)
  if(f.ret&&!f.ret.ptr&&!classes.has(f.ret.type)&&M.tplParams.has(f.ret.type))
   for(let k=f.start+1;k<f.end;k++)if(T[k].t==='id'&&T[k].v==='return'&&T[k+1]&&T[k+1].v!==';')sites.push({kind:'tplret',k,via:T[k].via});
  for(const s of sites){if(s.kind==='member'||s.kind==='free'||s.kind==='qual'||s.kind==='global'){const o=s.k+1,c=match[o];let argc=0;if(c>o+1){argc=1;for(let r=o+1;r<c;r++){const v=T[r].v;if(v==='('||v==='['||v==='{'){r=match[r];continue;}if(v===',')argc++;}}s.argc=argc;}}
  f.sites=sites;f.locals=locals;
 }
}

// The declaration of local or parameter `name` in scope at token e: the innermost (latest-declared) one whose scope
// holds e; null when none does (then members and globals are looked up, as the compiler would).
function localAt(f,name,e){
 const ds=f.locals&&f.locals.get(name);if(!ds)return null;
 let best=null;for(const d of ds)if(d.at<=e&&e<d.end&&(!best||d.at>best.at))best=d;   // at the name itself: that one
 return best;
}

// ------------------------------------------------------------------------------------------------------------ resolution
const AMBIG=Object.freeze({ambiguous:true}); // retOf: the overloads that fit return different types
function makeResolver(T,M,imports,excludedClasses,builtinNames){
 const {match,classes,freeFuncs,globals,protoRet,protoArity,arrayElem,tplParams}=M;
 // Overloads by argument count (defaults may sit on the prototype only). No overload fits: keep every one (over-approximate).
 const fits=(fn,argc)=>{const a=fn.arity;if(argc>a.total)return false;if(argc>=a.required)return true;return (protoArity.get((fn.owner||'')+'::'+fn.name)||[]).some(p=>p.total===a.total&&argc>=p.required);};
 const byArity=(list,argc)=>{if(argc===undefined)return list;const ok=list.filter(t=>!t.fn||fits(t.fn,argc));if(ok.some(t=>t.fn))return ok;const other=list.filter(t=>!t.fn);return other.length?other:list;};
 const children=new Map();
 for(const c of classes.values())if(c.base){if(!children.has(c.base))children.set(c.base,[]);children.get(c.base).push(c.name);}
 const descCache=new Map();
 const descendants=(name)=>{
  if(descCache.has(name))return descCache.get(name);
  const out=[];const st=[...(children.get(name)||[])];
  while(st.length){const n=st.pop();if(out.includes(n))continue;out.push(n);st.push(...(children.get(n)||[]));}
  descCache.set(name,out);return out;
 };
 const isA=(c,anc)=>{let x=c,guard=0;while(x&&guard++<64){if(x===anc)return true;x=classes.get(x)&&classes.get(x).base;}return false;};
 const lookup=(name,cls)=>{let x=cls,guard=0;while(x&&guard++<64){const c=classes.get(x);if(!c)return [];const m=c.methods.get(name);if(m&&m.length)return m;x=c.base;}return [];};
 const findMember=(cls,name)=>{let x=cls,guard=0;while(x&&guard++<64){const c=classes.get(x);if(!c)return null;if(c.members.has(name))return c.members.get(name);x=c.base;}return null;};
 const concrete=(cls,exact)=>exact?[cls]:[cls,...descendants(cls)].filter(c=>!excludedClasses.has(c));
 // Return type of a call to name (a method of cls, or a free function) with argc arguments: every overload that can take
 // argc arguments counts (none can: every overload, over-approximate). One class among them: that type. Several:
 // AMBIG, and the receiver is unknown, so a member call on it resolves by name (Codex P2 on GOAT-EA#391: the first
 // definition's type stood in even when that overload could not match the call).
 const argcOf=(s,e)=>{if(e===s+1)return 0;let n=1;for(let k=s+1;k<e;k++){const v=T[k].v;if(T[k].t==='op'&&(v==='('||v==='['||v==='{')){k=match[k];continue;}if(T[k].t==='op'&&v===',')n++;}return n;};
 const retOf=(name,cls,argc)=>{
  const defs=cls?lookup(name,cls):(freeFuncs.get(name)||[]);
  let protos=[];
  {let x=cls,guard=0;while(guard++<64){const r=protoRet.get((x||'')+'::'+name);if(r&&r.length){protos=r;break;}if(!x)break;x=classes.get(x)&&classes.get(x).base;if(!x)break;}}
  const cands=[...defs.filter(d=>d.ret).map(d=>({ret:d.ret,ok:argc===undefined||fits(d,argc)})),
               ...protos.map(p=>({ret:p,ok:argc===undefined||(argc<=p.arity.total&&argc>=p.arity.required)}))];
  if(!cands.length)return null;
  const use=cands.some(c=>c.ok)?cands.filter(c=>c.ok):cands;
  const types=new Map();
  for(const c of use){const p=types.get(c.ret.type);types.set(c.ret.type,{type:c.ret.type,ptr:!!(c.ret.ptr||(p&&p.ptr))});}
  return types.size===1?[...types.values()][0]:AMBIG;
 };
 // The last token of the primary expression that starts at q ("a", "a.b[i].c()", "(x)"), or -1
 function primaryEnd(q){
  let z=q;const t0=T[z];if(!t0)return -1;
  if(t0.v==='(')z=match[z];else if(!((t0.t==='id'&&!KEYWORDS.has(t0.v))||t0.v==='this'))return -1;
  for(;;){const n=T[z+1];if(!n)break;if(n.v==='('||n.v==='['){z=match[z+1];continue;}if((n.v==='.'||n.v==='->')&&T[z+2]&&T[z+2].t==='id'){z+=2;continue;}break;}
  return z;
 }
 // The operator tokens at the top level of s..e (bracket groups skipped; member access and scope are part of a primary)
 function topOps(s,e){const out=[];for(let k=s;k<=e;k++){const v=T[k].v;if(T[k].t==='op'&&(v==='('||v==='['||v==='{')){k=match[k];continue;}if(T[k].t==='op'&&v!=='.'&&v!=='->'&&v!=='::')out.push(k);}return out;}
 const PREFIX=new Set(['-','+','!','~','++','--','*','&']);
 const ASSIGN=new Set(['=','+=','-=','*=','/=','%=','&=','|=','^=','<<=','>>=']);
 // A compound expression s..e (one with a top-level operator) is plainly not an object when the value it yields cannot be
 // one: MQL5 overloads operators as members only, so a binary or postfix operator's result is an object only if its left
 // operand may be one, and a prefix operator's only if its operand may be; whatever the precedence, that goes back to the
 // leftmost primary. "a, b" yields b; "c ? a : b" yields a or b; "a = b" yields what a's assignment returns.
 function exprNotObject(s,e,f,ctx){
  if(s>e)return false;
  const ops=topOps(s,e);
  if(!ops.length){const pe=primaryEnd(s);if(pe!==e)return false;const r=recvType(e,f,ctx);if(r)return !!r.nonclass;return notAnObject(e,f,ctx);}
  const comma=ops.filter(k=>T[k].v===',');
  if(comma.length)return exprNotObject(comma[comma.length-1]+1,e,f,ctx);
  const q=ops.find(k=>T[k].v==='?');
  if(q!==undefined){let d=0,r=-1;for(const k of ops){if(k<=q)continue;if(T[k].v==='?')d++;else if(T[k].v===':'){if(d===0){r=k;break;}d--;}}
   if(r<0)return false;return exprNotObject(q+1,r-1,f,ctx)&&exprNotObject(r+1,e,f,ctx);}
  const a=ops.find(k=>ASSIGN.has(T[k].v));
  if(a!==undefined)return exprNotObject(s,a-1,f,ctx);
  let z=s;while(z<=e&&T[z].t==='op'&&PREFIX.has(T[z].v))z++;
  if(T[z]&&(T[z].t==='num'||T[z].t==='str'||T[z].t==='chr'))return true;   // "255-a": a literal on the left
  // a scalar cast "(int)x" yields a scalar
  if(T[z]&&T[z].v==='('&&T[z+1]&&(SCALARS.has(T[z+1].v)||TYPEWORDS.has(T[z+1].v))&&T[z+2]&&T[z+2].v===')')return true;
  const pe=primaryEnd(z);if(pe<0||pe>e)return false;
  const r=recvType(pe,f,ctx);if(r)return !!r.nonclass;
  return notAnObject(pe,f,ctx);
 }
 // Receiver type of the expression that ends at token e: {cls, exact} | {nonclass:true} | null (unknown)
 function recvType(e,f,ctx){
  const t=T[e];if(!t)return null;
  // star: declared as a pointer; arr: declared as an array (an index into it is an element, not the array)
  // a template type parameter ("T a") is unknown, not a non-class: it may be instantiated with any class
  const asType=(d)=>{if(!d||d===AMBIG)return null;if(classes.has(d.type))return {cls:d.type,exact:!d.ptr,star:!!d.star,arr:!!d.arr};if(tplParams.has(d.type))return null;return {nonclass:true,type:d.type};};
  if(t.v===']'){
   const r=recvType(match[e]-1,f,ctx);if(!r||r.nonclass)return r;
   if(r.arr)return {...r,arr:false};                                               // an element of an array
   if(lookup('operator[]',r.cls).length)return asType(retOf('operator[]',r.cls)); // an overloaded index: its result
   return r;
  }
  if(t.v===')'){
   const s=match[e];const fn=T[s-1];
   // a temporary "CBox(args)" / "CBox<int>(args)" is exactly a CBox (a class name is never a function)
   if(fn&&fn.t==='id'&&classes.has(fn.v)&&!(T[s-2]&&(T[s-2].v==='.'||T[s-2].v==='->'||T[s-2].v==='::')))return {cls:fn.v,exact:true};
   if(fn&&(fn.v==='>'||fn.v==='>>')){const z=templateOpen(T,s-1);if(z>0&&T[z-1].t==='id'&&classes.has(T[z-1].v))return {cls:T[z-1].v,exact:true};}
   if(fn&&fn.t==='id'&&!KEYWORDS.has(fn.v)&&!TYPEWORDS.has(fn.v)){
    const argc=argcOf(s,e);
    if(T[s-2]&&(T[s-2].v==='.'||T[s-2].v==='->')){const b=recvType(s-3,f,ctx);if(!b||b.nonclass)return null;return asType(retOf(fn.v,b.cls,argc));}
    if(fn.v==='GetPointer'){return recvType(e-1,f,ctx);}
    const own=ctx||f.owner;
    if(own&&lookup(fn.v,own).length)return asType(retOf(fn.v,own,argc));
    return asType(retOf(fn.v,null,argc));
   }
   // a cast "(Type*)x" inside parentheses, or "(expr)"
   if(T[s+1]&&T[s+1].t==='id'&&classes.has(T[s+1].v)&&T[s+2]&&(T[s+2].v==='*'||T[s+2].v===')'))return {cls:T[s+1].v,exact:false};
   // a compound "(a+1)", "(c?a:b)": it may be an overloaded operator's result, so its type is unknown, never its last
   // token's (Codex P2 on GOAT-EA#391: "(a+1)==0" was typed from the literal 1 and CResult::operator== was missed)
   if(topOps(s+1,e-1).length)return null;
   return recvType(e-1,f,ctx);
  }
  if(t.t!=='id')return null;
  // "this": the dynamic class (ctx) for method dispatch, and the declaring class (stat) for data members: a data member
  // named in a method resolves in the method's own class, never in a derived class that hides it (Codex P2 on #391)
  if(t.v==='this'){const c=ctx||f.owner;return c?{cls:c,exact:!!ctx,stat:f.owner||c}:null;}
  if(T[e-1]&&(T[e-1].v==='.'||T[e-1].v==='->')){const b=recvType(e-2,f,ctx);if(!b||b.nonclass)return null;return asType(findMember(b.stat||b.cls,t.v));}
  if(T[e-1]&&T[e-1].v==='::')return null;
  {const d=localAt(f,t.v,e);if(d)return asType(d);}
  if(f.owner||ctx){const m=(f.owner&&findMember(f.owner,t.v))||(ctx&&findMember(ctx,t.v));if(m)return asType(m);}
  if(globals.has(t.v))return asType(globals.get(t.v));
  return null;
 }
 // An operator operand recvType cannot type: is it plainly not an object? A literal, or a name declared nowhere (a
 // builtin constant or enum value such as clrWhite, e.g. "(clr)>>8" in the Canvas COLOR2RGB macro). Every object is a
 // local, member, global or parameter, and the checker records each of those of a class type; a name the function
 // declares with a known class type it could not scope still counts as an object.
 const notAnObject=(e,f,ctx)=>{
  let z=e,guard=0;
  while(T[z]&&(T[z].v===')'||T[z].v===']')&&guard++<16){
   if(T[z].v===']'){z=match[z]-1;continue;}   // "a[i]": an element of a, an object only if a holds objects
   const s=match[z],p=T[s-1];
   if(p&&p.t==='id'&&!KEYWORDS.has(p.v)){
    // a call: a builtin or DLL import (or a scalar cast "uchar(x)") never returns an object of the program's classes;
    // a method, or a function or constructor of the program's own, may
    if(T[s-2]&&(T[s-2].v==='.'||T[s-2].v==='->'||T[s-2].v==='::'))return false;
    if(freeFuncs.has(p.v)||classes.has(p.v)||(f.owner&&lookup(p.v,f.owner).length)||(ctx&&lookup(p.v,ctx).length))return false;
    return true;
   }
   if(topOps(s+1,z-1).length)return exprNotObject(s+1,z-1,f,ctx);   // "(a+1)": judged by what it yields
   z--;   // "(x)": the expression inside
  }
  const t=T[z];if(!t)return false;
  if(t.t==='num'||t.t==='str'||t.t==='chr')return true;
  if(t.t!=='id'||KEYWORDS.has(t.v))return false;
  const pv=T[z-1];
  // "req.action": a field of something that is not an object of the program's classes (a builtin struct such as
  // MqlTradeRequest, a scalar) is not one either; a field of a program class that recvType could not type may be
  if(pv&&(pv.v==='.'||pv.v==='->')){const b=recvType(z-2,f,ctx);if(b)return !!b.nonclass;return notAnObject(z-2,f,ctx);}
  if(pv&&pv.v==='::')return false;
  if(localAt(f,t.v,z)||(f.owner&&findMember(f.owner,t.v))||(ctx&&findMember(ctx,t.v)))return false;
  if(globals.has(t.v)||classes.has(t.v)||freeFuncs.has(t.v))return false;
  for(let k=f.start;k<z;k++){if(T[k].v!==t.v)continue;let q=k-1;while(T[q]&&(T[q].v==='*'||T[q].v==='&'))q--;if(T[q]&&T[q].t==='id'&&classes.has(T[q].v))return false;}
  return true;
 };
 // What "a=b" runs on a cls: the class's own operator=; without one, the implicit member-wise assignment, which runs
 // the base's assignment and each object member's (an array member element by element), recursively (Ops probe on
 // GOAT-EA#391: a CHolder without operator= whose member's class has one read PASS on "a=b")
 function assignOf(cls,seen){
  if(seen.has(cls))return [];seen.add(cls);
  const c=classes.get(cls);if(!c)return [];
  const own=c.methods.get('operator=');if(own&&own.length)return own.map(fn=>({fn,ctx:cls}));
  const out=[];
  if(c.base&&classes.has(c.base))out.push(...assignOf(c.base,seen).map(t=>t.ctx===c.base?{...t,ctx:cls}:t));
  for(const m of c.members.values())if(!m.ptr&&classes.has(m.type)&&m.type!==cls)out.push(...assignOf(m.type,seen));
  // a member of a template type ("T item;"): its assignment may be any class's (over-approximate)
  if([...c.members.values()].some(m=>!m.ptr&&!classes.has(m.type)&&tplParams.has(m.type)))
   out.push(...allDefining('operator=').map(t=>({...t,approx:'assignment of a template-typed member'})));
  return out;
 }
 // Every class's constructors (ctor) or destructor (dtor), members and bases included: the lifecycle of an object whose
 // type is a template parameter, which may be instantiated with any class (over-approximate)
 const anyLifecycle=(which,why)=>{const out=[];for(const c of classes.values()){if(excludedClasses.has(c.name))continue;out.push(...lifecycle(c.name,which,true).map(t=>({...t,approx:why})));}return out;};
 // The declared type of the plain name that ends at e (a local, parameter, member or global), or null: lets an operand
 // that recvType leaves unknown be told apart as template-typed
 // A member expression ("holder.arr", "p.box.arr", "this.arr") resolves in its receiver's class, as recvType does (Codex
 // P2 on GOAT-EA#391: ArrayResize(holder.arr,3) on a global CHolder<CBox> with "T arr[]" reached no constructor)
 const declOf=(e,f,ctx)=>{const t=T[e];if(!t||t.t!=='id')return null;if(T[e-1]&&T[e-1].v==='::')return null;
  if(T[e-1]&&(T[e-1].v==='.'||T[e-1].v==='->')){const b=recvType(e-2,f,ctx);return b&&!b.nonclass?findMember(b.stat||b.cls,t.v):null;}
  return localAt(f,t.v,e)||(f.owner&&findMember(f.owner,t.v))||(ctx&&findMember(ctx,t.v))||(globals.has(t.v)?globals.get(t.v):null);};
 const isTpl=d=>!!(d&&!classes.has(d.type)&&tplParams.has(d.type));
 const allDefining=(name)=>{const out=[];for(const c of classes.values()){if(excludedClasses.has(c.name))continue;const d=lookup(name,c.name);if(d.length)out.push(...d.map(fn=>({fn,ctx:c.name})));}return out;};
 const lifecycleCache=new Map();
 // noTpl: leave template-typed members out. The "any class" expansion below uses it: the union of every class's lifecycle
 // already holds each class's own constructors and destructor, so expanding again adds nothing, and two classes holding
 // T members would otherwise expand each other through the cycle guard and cache an incomplete result.
 function lifecycle(cls,which,noTpl){
  const key=cls+'|'+which+(noTpl?'|n':'');if(lifecycleCache.has(key))return lifecycleCache.get(key);
  lifecycleCache.set(key,[]);
  const out=[];let x=cls,guard=0;
  while(x&&guard++<64){
   const c=classes.get(x);if(!c)break;
   const nm=which==='ctor'?x:'~'+x;
   for(const fn of (c.methods.get(nm)||[]))out.push({fn,ctx:cls});
   for(const m of c.members.values())if(!m.ptr&&classes.has(m.type)&&m.type!==x)out.push(...lifecycle(m.type,which,noTpl));
   // "template<typename T> class CHolder { T item; }": the member may be an object of any class (Codex P2 on GOAT-EA#391:
   // CHolder<CBox> recorded no CBox constructor)
   if(!noTpl&&[...c.members.values()].some(m=>!m.ptr&&!classes.has(m.type)&&tplParams.has(m.type)))
    for(const o of classes.values()){if(excludedClasses.has(o.name))continue;out.push(...lifecycle(o.name,which,true).map(t=>({...t,approx:'template-typed member of '+x})));}
   x=c.base;
  }
  lifecycleCache.set(key,out);return out;
 }
 // targets: {fn,ctx} | {builtin:name} | {dll:name,lib} | {unresolved:name,why}
 function resolve(site,f,ctx){
  const out=resolveRaw(site,f,ctx);
  return (site.kind==='new'||site.kind==='object'||site.kind==='tplobj'||site.kind==='delete')?out:byArity(out,site.argc);
 }
 function resolveRaw(site,f,ctx){
  const own=ctx||f.owner;
  switch(site.kind){
   case 'free':{
    if(own){
     const out=[];
     for(const fn of lookup(site.name,own))out.push({fn,ctx:own});
     if(ctx&&f.owner&&ctx!==f.owner)for(const fn of lookup(site.name,f.owner))if(!out.some(o=>o.fn===fn))out.push({fn,ctx});
     if(out.length)return out;
    }
    const ff=freeFuncs.get(site.name);
    if(ff&&ff.length){const out=ff.map(fn=>({fn,ctx:null}));if(builtinNames.has(site.name))out.push({builtin:site.name});return out;}
    if(imports.has(site.name))return [{dll:site.name,lib:imports.get(site.name).lib}];
    // "obj(args)" on an object whose class overloads "()": a call to its operator()
    {const rt=recvType(site.k,f,ctx);if(rt&&!rt.nonclass){const out=[];for(const c of concrete(rt.cls,rt.exact))for(const fn of lookup('operator()',c))out.push(c===rt.cls?{fn,ctx:c}:{fn,ctx:c,approx:'override in '+c});if(out.length)return out;}}
    return [{builtin:site.name}];
   }
   case 'op':{
    // an overloaded operator: the operand's class (and, through a pointer or reference, its descendants); a scalar
    // operand reaches nothing; an operand of unknown type reaches every class's overload (over-approximate)
    const nm='operator'+site.sym;
    const rt=site.opnd>=0?recvType(site.opnd,f,ctx):null;
    if(rt&&rt.nonclass)return [];
    if(!rt&&site.opnd>=0&&notAnObject(site.opnd,f,ctx))return [];
    if(rt){
     if(site.index&&rt.arr)return [];   // indexing an array of objects is the builtin index, not CBox::operator[]
     const out=[];
     for(const c of concrete(rt.cls,rt.exact)){
      const ts=site.sym==='='?assignOf(c,new Set()):lookup(nm,c).map(fn=>({fn,ctx:c}));
      for(const t of ts)out.push(c===rt.cls?t:{...t,approx:'override in '+c});
     }
     return out;
    }
    return allDefining(nm).map(t=>({...t,approx:'operator'+site.sym+' on an operand of unknown type'}));
   }
   case 'tplret':{
    // copy constructors (one parameter of the class's own type) and destructors of every class not excluded
    const out=[];
    for(const c of classes.values()){
     if(excludedClasses.has(c.name))continue;
     for(const fn of (c.methods.get(c.name)||[]))if(fn.arity&&fn.arity.total===1&&fn.params&&[...fn.params.values()].some(p=>p.type===c.name))out.push({fn,ctx:c.name,approx:'return of a template T by value'});
     for(const fn of (c.methods.get('~'+c.name)||[]))out.push({fn,ctx:c.name,approx:'return of a template T by value'});
    }
    return out;
   }
   case 'arrayop':{
    // the elements of an object array are constructed (growth, insert, copy) and destroyed (shrink, remove, free); an
    // array of pointers holds no objects; an array of unknown type may be any object array declared in the program
    if(freeFuncs.has(site.name))return [];    // a function of the program's own with that name: its call site covers it
    const rt=recvType(site.argEnd,f,ctx);
    if(rt&&(rt.nonclass||rt.star))return [];
    const life=c=>[...lifecycle(c,'ctor'),...lifecycle(c,'dtor')];
    if(rt)return life(rt.cls);
    // "T arr[]" in a template (a local, parameter or member, also named through a member expression): its elements may
    // be objects of any class; "T *arr[]" holds pointers and constructs nothing
    {const d=declOf(site.argEnd,f,ctx);if(isTpl(d))return d.star?[]:[...anyLifecycle('ctor',site.name+' on a template-typed array'),...anyLifecycle('dtor',site.name+' on a template-typed array')];}
    const out=[];for(const c of arrayElem){if(!classes.has(c)||excludedClasses.has(c))continue;out.push(...life(c).map(t=>({...t,approx:site.name+' on an array of unknown type'})));}
    // an array of unknown type may also be a template's "T arr[]": any class's elements
    if([...arrayElem].some(c=>!classes.has(c)&&tplParams.has(c)))out.push(...anyLifecycle('ctor',site.name+' on an array of unknown type (a template-typed array is declared)'),...anyLifecycle('dtor',site.name+' on an array of unknown type (a template-typed array is declared)'));
    return out;
   }
   case 'global':{
    const ff=freeFuncs.get(site.name);
    if(ff&&ff.length)return ff.map(fn=>({fn,ctx:null}));
    if(imports.has(site.name))return [{dll:site.name,lib:imports.get(site.name).lib}];
    return [{builtin:site.name}];
   }
   case 'qual':{
    if(classes.has(site.qual)){
     const defs=lookup(site.name,site.qual);
     const c2=(ctx&&isA(ctx,site.qual))?ctx:site.qual;
     if(defs.length)return defs.map(fn=>({fn,ctx:c2}));
     return [{unresolved:site.qual+'::'+site.name,why:'no method '+site.name+' in '+site.qual+' or its bases'}];
    }
    const imp=imports.get(site.name);
    if(imp&&imp.lib.toLowerCase().replace(/\.(dll|ex5)$/,'')===site.qual.toLowerCase())return [{dll:site.name,lib:imp.lib}];
    return [{unresolved:site.qual+'::'+site.name,why:'unknown qualifier '+site.qual}];
   }
   case 'member':{
    const rt=recvType(site.recvEnd,f,ctx);
    if(rt&&rt.nonclass)return [{unresolved:site.name,why:'member call on a non-class receiver of type '+rt.type}];
    if(!rt){const all=allDefining(site.name).map(t=>({...t,approx:'by-name'}));if(all.length)return all;return [{unresolved:site.name,why:'no method named '+site.name+' in any class'}];}
    const out=[];
    for(const c of concrete(rt.cls,rt.exact))for(const fn of lookup(site.name,c))out.push(c===rt.cls?{fn,ctx:c}:{fn,ctx:c,approx:'override in '+c});
    // "this.M()" in an inherited method: a non-virtual M binds to the declaring class's M even when the dynamic class
    // hides it, so both count (the checker does not know which methods are virtual)
    if(rt.stat&&rt.stat!==rt.cls)for(const fn of lookup(site.name,rt.stat))if(!out.some(o=>o.fn===fn))out.push({fn,ctx:rt.cls,approx:'static binding in '+rt.stat});
    if(out.length)return out;
    // every class that could answer is excluded (guard kind "class"): it is never this receiver on a trading chart
    if(!rt.exact&&[rt.cls,...descendants(rt.cls)].some(c=>excludedClasses.has(c)&&lookup(site.name,c).length))return [];
    return [{unresolved:site.name,why:'no method '+site.name+' in '+rt.cls+' or its bases'}];
   }
   case 'tplobj':   // "T x;": constructed and destroyed as any class
    return [...anyLifecycle('ctor','template-typed object'),...anyLifecycle('dtor','template-typed object')];
   case 'new':case 'object':{
    // "new T()" in a template (T a type parameter) constructs a T: any class's constructor, over-approximate (Codex's
    // eighth read on #391: the name is in no class table, so the site was dropped and a forbidden constructor read PASS)
    if(!classes.has(site.cls))return site.kind==='new'&&tplParams.has(site.cls)?anyLifecycle('ctor','template-typed new'):[];
    return [...lifecycle(site.cls,'ctor'),...(site.kind==='object'?lifecycle(site.cls,'dtor'):[])];
   }
   case 'delete':{
    const rt=recvType(site.recvEnd,f,ctx);
    if(rt&&!rt.nonclass){const out=[];for(const c of concrete(rt.cls,false))out.push(...lifecycle(c,'dtor').map(t=>c===rt.cls?t:{...t,approx:'delete of a '+rt.cls+' pointer'}));return out;}
    if(rt&&rt.nonclass)return [];
    const out=[];for(const c of classes.values()){if(excludedClasses.has(c.name))continue;if(c.methods.has('~'+c.name))out.push(...lifecycle(c.name,'dtor').map(t=>({...t,approx:'delete of an unknown pointer'})));}
    return out;
   }
  }
  return [];
 }
 return {resolve,lookup,isA,descendants};
}

// ------------------------------------------------------------------------------------------------------------ guards
const norm=s=>s.replace(/\s+/g,'');
const COND_KW=new Set(['for','if','while','switch']);
// Operators that bind looser than && and ||: at the top level of a guard condition they regroup it ("a || b ? c : d" is
// "(a || b) ? c : d"), so the pinned first term no longer decides the condition.
const LOOSE_OPS=new Set(['?',':',',','=','+=','-=','*=','/=','%=','&=','|=','^=','<<=','>>=']);
function qualName(f){return (f.owner?f.owner+'::':'')+f.name;}
function skipTemplateArgs(T,q){
 // T[q] is "<": the index after its matching ">" (">>" closes two), or -1 if a ; { } comes first
 let d=0;
 for(let k=q;k<T.length;k++){const v=T[k].v;if(v==='<')d++;else if(v==='>')d--;else if(v==='>>')d-=2;else if(v===';'||v==='{'||v==='}')return -1;if(d<=0)return d===0?k+1:-1;}
 return -1;
}
function templateOpen(T,e){
 // T[e] is ">" or ">>" closing a template argument list: the index of its opening "<", or -1 if a ; { } comes first
 let d=0;
 for(let k=e;k>=0;k--){const v=T[k].v;if(v==='>')d++;else if(v==='>>')d+=2;else if(v==='<')d--;else if(v===';'||v==='{'||v==='}')return -1;if(d===0)return k;if(d<0)return -1;}
 return -1;
}
function statementEnd(T,match,k){
 // index of the last token of the statement that starts at k
 const v=T[k].v;
 if(v==='{')return match[k];
 if(T[k].t==='id'&&(v==='if'||v==='for'||v==='while'||v==='switch')){
  const pc=match[k+1];let end=statementEnd(T,match,pc+1);
  if(v==='if'&&T[end+1]&&T[end+1].v==='else')end=statementEnd(T,match,end+2);
  return end;
 }
 if(T[k].t==='id'&&v==='do'){const end=statementEnd(T,match,k+1);let r=end+1;while(T[r].v!==';'){if(T[r].v==='(')r=match[r];r++;}return r;}
 let r=k;while(r<T.length&&T[r].v!==';'){const x=T[r].v;if(x==='('||x==='['||x==='{')r=match[r];r++;}
 return r;
}
// A guard is the text of an if-statement at file:line inside a named function. It is SOUND only as written:
// - the text starts the statement ("if(" or "else if(") and either is the whole condition or stops right after a
//   top-level operator, and the condition's top-level operators are all "&&" (branch: the block runs only when the
//   first term holds) or all "||" (early-return: the rest of the function runs only when the first term is false);
//   a top-level ternary, comma or assignment is refused, since it regroups the condition;
// - a "branch" cuts the calls inside the controlled statement; an "early-return" (the statement is a return) cuts every
//   call after it in the function.
function locateGuard(T,M,g,label,problems){
 const fns=M.funcs.filter(f=>qualName(f)===g.function);
 if(!fns.length){problems.push(label+': function '+g.function+' not found');return null;}
 const want=lex(g.text,'').map(t=>t.v);
 let hit=null;
 for(const f of fns){
  for(let k=f.start+1;k<f.end&&!hit;k++){
   if(T[k].file!==g.file||T[k].line!==g.line||T[k].via)continue;
   let ok=true;for(let w=0;w<want.length;w++)if(!T[k+w]||T[k+w].v!==want[w]){ok=false;break;}
   if(ok)hit={f,k,last:k+want.length-1};
  }
  if(hit)break;
 }
 if(!hit){problems.push(label+': DRIFT: "'+g.text+'" is no longer a statement of '+g.function+' at '+g.file+':'+g.line);return null;}
 let k=hit.k;if(T[k].v==='else')k++;
 if(T[k].v!=='if'||!T[k+1]||T[k+1].v!=='('){problems.push(label+': the guard text must start with if( or else if(');return null;}
 const condOpen=k+1,condEnd=M.match[condOpen];
 const tops=new Set();
 for(let r=condOpen+1;r<condEnd;r++){
  const v=T[r].v;if(v==='('||v==='['){r=M.match[r];continue;}
  if(v==='&&'||v==='||')tops.add(v);
  // only && or || may join the condition's top-level terms (Codex P2 on GOAT-EA#391: "mode!=1 || false ? false : true"
  // is false for mode!=1, so the call after the return runs); inside parentheses a ternary is one term and stays legal
  if(T[r].t==='op'&&LOOSE_OPS.has(v)){problems.push(label+': the guard condition has a top-level "'+v+'" at '+T[r].file+':'+T[r].line+'; only && or || may join its terms, or the pinned first term does not decide it');return null;}
 }
 const lastV=T[hit.last].v;
 const wholeCond=hit.last>=condEnd;
 if(!wholeCond&&!((lastV==='&&'||lastV==='||')&&(()=>{let d=0;for(let r=condOpen+1;r<hit.last;r++){if(T[r].v==='('||T[r].v==='[')d++;else if(T[r].v===')'||T[r].v===']')d--;}return d===0;})())){
  problems.push(label+': the guard text must be the whole condition or end at a top-level && / ||');return null;
 }
 return {f:hit.f,condOpen,condEnd,tops,lastV,wholeCond};
}
// Is the name at k inside a template argument list ("X<A,B*>", "X<Y<int>,B>")? Walk back over the list's own tokens
// (names, ",", "*", "&", "::", nested <...>) to an unmatched "<" that follows a name.
function templateArgAt(T,k){
 let depth=0;
 for(let j=k-1;j>=0&&j>k-128;j--){
  const v=T[j].v;
  if(v==='>'){depth++;continue;}
  if(v==='>>'){depth+=2;continue;}
  if(v==='<'){if(depth>0){depth--;continue;}return !!(T[j-1]&&T[j-1].t==='id');}
  if(v===','||v==='*'||v==='&'||v==='::'||T[j].t==='id'||T[j].t==='num')continue;
  return false;
 }
 return false;
}
function applyGuards(T,M,guards,rawLines,classesExcluded,problems){
 const cuts=[]; // {fid, from, to, names:Set|null, entry}
 const textAt=(g,label)=>{
  const lines=rawLines.get(g.file);
  if(!lines){problems.push(label+': file '+g.file+' is not in the closure');return false;}
  const raw=lines[g.line-1]||'';
  if(norm(raw).includes(norm(g.text)))return true;
  const found=[];lines.forEach((l,ix)=>{if(norm(l).includes(norm(g.text)))found.push(ix+1);});
  problems.push(label+': DRIFT: "'+g.text+'" is not at '+g.file+':'+g.line+(found.length?' (found at line '+found.join(', ')+')':' (not found in the file)'));
  return false;
 };
 const ordered=[...guards.filter(g=>g.kind==='class'&&!g.member_of),...guards.filter(g=>g.kind==='class'&&g.member_of),...guards.filter(g=>g.kind!=='class')];
 for(const g of ordered){
  const label='guard '+g.id;
  let ok=textAt(g.guard,label);
  for(const s of g.supports||[])ok=textAt(s,label+' (support)')&&ok;
  if(!ok)continue;
  if(g.kind==='class'){
   // The class is never the dynamic type behind a pointer on a trading chart: its only instances are the listed ones,
   // none is created with new, a global instance is only ever used as "instance.member" (it never escapes as a pointer
   // or reference), and its Create runs only inside the guarded block (or it is a member of an excluded class).
   const cls=g.class;
   if(!M.classes.has(cls)){problems.push(label+': class '+cls+' is not defined');continue;}
   const decls=[];
   for(const [n,d] of M.globals)if(d.type===cls)decls.push({n,where:d.file+':'+d.line,scope:'global',d});
   for(const c of M.classes.values())for(const [n,d] of c.members)if(d.type===cls)decls.push({n,where:d.file+':'+d.line,scope:'member of '+c.name,d});
   for(const f of M.funcs)for(const [n,ds] of f.locals||[])for(const d of ds)if(d.type===cls)decls.push({n,where:f.file+':'+f.line,scope:'local of '+qualName(f),d});
   let bad=false;
   for(const d of decls)if(!g.instances.some(x=>x.name===d.n&&(x.scope||'global')===d.scope)){problems.push(label+': '+cls+' has an instance outside the allowlist: '+d.n+' ('+d.scope+', '+d.where+')');bad=true;}
   for(const x of g.instances)if(!decls.some(d=>d.n===x.name&&d.scope===(x.scope||'global'))){problems.push(label+': listed instance '+x.name+' ('+(x.scope||'global')+') of '+cls+' no longer exists');bad=true;}
   for(let k=0;k<T.length;k++)if(T[k].t==='id'&&T[k].v==='new'&&T[k+1]&&T[k+1].v===cls){problems.push(label+': '+cls+' is created with new at '+T[k].file+':'+T[k].line);bad=true;}
   // A template argument ("CHolder<CBox> local", "MutMake<CBox>()"): the template's "T item" members and "T x" locals
   // are instances the census above cannot list, so the class is not excluded (Codex P2 on GOAT-EA#391)
   for(let k=0;k<T.length;k++)if(T[k].t==='id'&&T[k].v===cls&&!(T[k+1]&&T[k+1].v==='::')&&templateArgAt(T,k)){problems.push(label+': '+cls+' is a template argument at '+T[k].file+':'+T[k].line+'; instances made through the template cannot be listed');bad=true;}
   if(g.member_of){
    if(!classesExcluded.has(g.member_of)){problems.push(label+': '+g.member_of+' is not an excluded class');bad=true;}
    for(const x of g.instances)if(!(x.scope||'').startsWith('member of ')||!classesExcluded.has(x.scope.slice(10))){problems.push(label+': instance '+x.name+' is not a member of an excluded class');bad=true;}
   }else{
    const loc=locateGuard(T,M,g.guard,label,problems);
    if(!loc){continue;}
    if(loc.tops.has('||')){problems.push(label+': a block guard condition may not contain a top-level ||');continue;}
    const from=loc.condEnd+1,to=statementEnd(T,M.match,from);
    for(const x of g.instances.filter(i=>(i.scope||'global')==='global')){
     const decl=decls.find(d=>d.n===x.name&&d.scope==='global');
     let creates=0;
     for(let k=0;k<T.length;k++){
      if(T[k].t!=='id'||T[k].v!==x.name)continue;
      const prev=T[k-1];
      if(prev&&(prev.v==='.'||prev.v==='->'||prev.v==='::'))continue;
      if(decl&&T[k].file===decl.d.file&&T[k].line===decl.d.line&&prev&&prev.v===cls)continue;
      if(!T[k+1]||T[k+1].v!=='.'){problems.push(label+': instance '+x.name+' escapes (used as a value) at '+T[k].file+':'+T[k].line);bad=true;continue;}
      if(T[k+2]&&T[k+2].v==='Create'&&T[k+3]&&T[k+3].v==='('){
       creates++;
       if(!(k>from&&k<to)){problems.push(label+': '+x.name+'.Create at '+T[k].file+':'+T[k].line+' is outside the guarded block');bad=true;}
      }
     }
     if(!creates){problems.push(label+': no '+x.name+'.Create inside the guarded block');bad=true;}
    }
   }
   if(!bad)classesExcluded.add(cls);
   continue;
  }
  const loc=locateGuard(T,M,{...g.guard,function:g.function},label,problems);
  if(!loc)continue;
  const stmtStart=loc.condEnd+1,stmtEnd=statementEnd(T,M.match,stmtStart);
  let from,to;
  if(g.kind==='early-return'){
   if(!(T[stmtStart].v==='return'||(T[stmtStart].v==='{'&&T[stmtStart+1].v==='return'))){problems.push(label+': early-return guard does not return at '+g.guard.file+':'+g.guard.line);continue;}
   if(loc.tops.has('&&')){problems.push(label+': an early-return guard condition may not contain a top-level &&');continue;}
   // It must dominate the rest of the function: a statement of the function body itself, at brace depth 0, starting a
   // statement (after ; { or }), so not inside another block, not an else-if, not the body of a loop or of another if
   // (Codex P2 on GOAT-EA#391). Otherwise the return is conditional on something else and the rest may still run.
   {const ifTok=loc.condOpen-1,prev=T[ifTok-1];let depth=0;
    for(let r=loc.f.start+1;r<ifTok;r++)if(T[r].t==='op'){if(T[r].v==='{')depth++;else if(T[r].v==='}')depth--;}
    if(depth!==0||!prev||!(prev.t==='op'&&(prev.v===';'||prev.v==='{'||prev.v==='}'))){
     problems.push(label+': an early-return guard must be a top-level statement of '+g.function+' (it is '+(depth!==0?'nested '+depth+' block(s) deep':'after "'+(prev?prev.v:'')+'"')+' at '+g.guard.file+':'+g.guard.line+'), or it does not dominate the calls it cuts');continue;}}
   from=stmtEnd+1;to=loc.f.end;
  }else if(g.kind==='branch'){
   if(loc.tops.has('||')){problems.push(label+': a branch guard condition may not contain a top-level ||');continue;}
   from=stmtStart;to=stmtEnd+1;
  }
  else{problems.push(label+': unknown kind '+g.kind);continue;}
  const names=g.cuts==='*'?null:new Set(g.cuts);
  // every named cut must still be a call inside the guarded region
  if(names)for(const n of names){
   const present=loc.f.sites.some(s=>s.k>=from&&s.k<to&&(s.name===n||s.cls===n));
   if(!present)problems.push(label+': DRIFT: '+n+' is no longer called inside the guarded region of '+g.function);
  }
  cuts.push({fid:loc.f.id,from,to,names,entry:g,used:0});
 }
 return cuts;
}

// ------------------------------------------------------------------------------------------------------------ walk
// v2 classes (rulings 7469700707 (b) and 7470056613): the gate FAILS, report-only classes are listed, allowed ones are silent.
const GATE=['forbidden','unresolved'],REPORT=['throttled','bounded','unclassified'];
const CLASS_ORDER={forbidden:0,unresolved:1,throttled:2,bounded:3,unclassified:4};
const ALLOWED=new Set(['free','trade','pure']);
function main(){
 const OPT=parseArgs(process.argv);
 const DATA=JSON.parse(fs.readFileSync(OPT.data,'utf8'));
 const includeRoot=OPT.include||process.env.GOAT_MQL5_INCLUDE||DATA.include_root||null;
 const mainAbs=path.join(OPT.root,OPT.main);
 if(!fs.existsSync(mainAbs))throw new Error('main file not found: '+mainAbs);
 const PP=preprocess(mainAbs,OPT.root,includeRoot&&fs.existsSync(includeRoot)?includeRoot:null);
 const T=PP.tokens;
 const M=parse(T);
 buildSites(T,M);
 const table=DATA.classification||{};
 const builtinNames=new Set(Object.keys(table));
 // v2: a row with a class the check does not know breaks the check (a typo must never read as allowed or as report only)
 for(const [name,row] of Object.entries(table))if(!CLASS_ORDER.hasOwnProperty(row.class)&&!ALLOWED.has(row.class))throw new Error('table row '+name+': unknown class '+row.class);
 const problems=[];
 const guardList=(DATA.guards&&DATA.guards[OPT.main])||[];
 const excluded=new Set();
 const cuts=applyGuards(T,M,guardList,PP.rawLines,excluded,problems);
 const R=makeResolver(T,M,PP.imports,excluded,builtinNames);
 const cutsByFn=new Map();for(const c of cuts){if(!cutsByFn.has(c.fid))cutsByFn.set(c.fid,[]);cutsByFn.get(c.fid).push(c);}
 const siteCut=(f,s)=>{const cs=cutsByFn.get(f.id);if(!cs)return null;for(const c of cs){if(s.k<c.from||s.k>=c.to)continue;if(!c.names||c.names.has(s.name)||c.names.has(s.cls)||c.names.has(s.qual?s.qual+'::'+s.name:''))return c;}return null;};
 const roots=DATA.roots||['OnTick','OnTimer','OnChartEvent','OnTradeTransaction'];
 const mainFile=PP.files[0];
 const loc=(t)=>t.file+':'+t.line;
 const viaText=(v)=>v&&v.length?' (via #define '+v.map(x=>x.name+' '+x.file+':'+x.line).join(' > ')+')':'';
 const label=(fn,ctx)=>qualName(fn)+(ctx&&ctx!==fn.owner?' [this='+ctx+']':'');
 const violations=new Map(); // key -> record
 const reachedBuiltins=new Map(); // name -> count of site visits over roots and object contexts (any class)
 const reachedDll=new Map(); // "lib::name (class)" -> count of site visits (a DLL import that shares a builtin's name is classified by that row)
 const missingRoots=[];
 const callers=new Map(); // fn id -> Set of reachable call sites (any root, after the guard cuts)
 for(const rootName of roots){
  const rf=(M.freeFuncs.get(rootName)||[]).filter(f=>f.file===mainFile);
  if(!rf.length){missingRoots.push(rootName);continue;}
  // 0-1 BFS: an over-approximate edge (an unknown receiver, an override in a descendant, a delete through a base
  // pointer) costs 1, every other edge 0, so each node keeps the chain with the fewest guessed edges.
  const seen=new Map(); // nodeKey -> {parent, fn, ctx, at, cost, approx}
  const dq=[];let head=0;const front=[];
  for(const f of rf){const key=f.id+'@';seen.set(key,{parent:null,fn:f,ctx:null,at:null,cost:0,approx:null});dq.push(key);}
  const chainOf=(key)=>{const out=[];let k=key;while(k){const n=seen.get(k);out.unshift({fn:label(n.fn,n.ctx),at:n.at,approx:n.approx||undefined});k=n.parent;}return out;};
  const done=new Set();
  while(front.length||head<dq.length){
   const key=front.length?front.pop():dq[head++];
   if(done.has(key))continue;done.add(key);
   const node=seen.get(key);const f=node.fn;
   for(const s of f.sites){
    const tk=T[s.k];
    const c=siteCut(f,s);if(c){c.used++;continue;}
    for(const tg of R.resolve(s,f,node.ctx)){
     if(tg.fn){
      const nk=tg.fn.id+'@'+(tg.ctx||'');
      if(!callers.has(tg.fn.id))callers.set(tg.fn.id,new Set());callers.get(tg.fn.id).add(loc(tk)+viaText(s.via)+(tg.approx?' (~)':''));
      const cost=node.cost+(tg.approx?1:0);
      const old=seen.get(nk);
      if(!old||cost<old.cost){
       seen.set(nk,{parent:key,fn:tg.fn,ctx:tg.ctx,at:loc(tk)+viaText(s.via),cost,approx:tg.approx||null});
       if(done.has(nk))done.delete(nk);
       if(tg.approx)dq.push(nk);else front.push(nk);
      }
      continue;
     }
     let api,cls,src;
     if(tg.builtin){api=tg.builtin;const row=table[api];cls=row?row.class:'unclassified';src=row?row.source:null;}
     else if(tg.dll){api=tg.lib+'::'+tg.dll;const row=table[api]||table[tg.dll];cls=row?row.class:'unclassified';src=row?row.source:'DLL import ('+tg.lib+'), no row';}
     else{api=tg.unresolved;cls='unresolved';src=tg.why;}
     if(tg.builtin){reachedBuiltins.set(api,(reachedBuiltins.get(api)||0)+1);}
     if(tg.dll){reachedDll.set(api+' ('+cls+')',(reachedDll.get(api+' ('+cls+')')||0)+1);}
     if(ALLOWED.has(cls))continue;
     const vk=api+'|'+loc(tk)+'|'+viaText(s.via);
     let v=violations.get(vk);
     if(!v){v={api,class:cls,source:src,inferred:!!(table[api]&&table[api].inferred),file:tk.file,line:tk.line,via:s.via?s.via.map(x=>({name:x.name,file:x.file,line:x.line})):[],function:label(f,node.ctx),fnId:f.id,roots:{},cost:{},dll:!!tg.dll};violations.set(vk,v);}
     if(!v.roots[rootName]||node.cost<v.cost[rootName]){v.roots[rootName]=[...chainOf(key),{fn:api,at:loc(tk)+viaText(s.via)}];v.cost[rootName]=node.cost;}
    }
   }
  }
 }
 // ---------------------------------------------------------------- report
 const V=[...violations.values()].sort((a,b)=>(CLASS_ORDER[a.class]-CLASS_ORDER[b.class])||a.api.localeCompare(b.api)||a.file.localeCompare(b.file)||a.line-b.line);
 const lines=[];const say=s=>lines.push(s);
 say('B58 source check v2: no main-thread wait reachable from '+roots.join(', ')+' ('+OPT.main+')');
 say('closure: '+PP.files.length+' files ('+PP.files.filter(f=>f.startsWith('Include/')).length+' external), '+M.funcs.length+' function bodies, '+M.classes.size+' classes/structs, '+T.length+' tokens after expansion');
 say('guards: '+guardList.length+' allowlist entries ('+cuts.length+' call-site cuts, '+excluded.size+' excluded classes: '+[...excluded].join(', ')+')');
 for(const r of missingRoots)say('note: root '+r+' is not defined in '+mainFile);
 for(const n of PP.notes)say('note: '+n);
 if(problems.length){say('');say('GUARD ALLOWLIST PROBLEMS ('+problems.length+'):');for(const p of problems)say('  '+p);}
 const byClass={};for(const v of V){v.approxOnly=Math.min(...Object.values(v.cost))>0;(byClass[v.class]=byClass[v.class]||[]).push(v);}
 const chainText=(ch)=>ch.map((x,i)=>(i?(x.approx?' ~> ':' -> '):'')+x.fn+(x.at?' @'+x.at:'')).join('');
 say('');say('Legend: "->" a resolved call; "~>" an over-approximate edge (unknown receiver, override in a descendant, delete through a base pointer); "~" before a site: reached only through such edges.');
 for(const cls of [...GATE,...REPORT]){
  const list=byClass[cls]||[];if(!list.length)continue;
  say('');say(cls.toUpperCase()+(GATE.includes(cls)?' (gate)':' (report only)')+' calls reachable from the roots: '+list.length+' site(s) ('+list.filter(v=>!v.approxOnly).length+' on a fully resolved chain)');
  const byApi=new Map();for(const v of list){if(!byApi.has(v.api))byApi.set(v.api,[]);byApi.get(v.api).push(v);}
  for(const [api,vs] of byApi){
   const rootCount={};for(const v of vs)for(const r of Object.keys(v.roots))rootCount[r]=(rootCount[r]||0)+1;
   say('  '+api+': '+vs.length+' site(s) ['+Object.entries(rootCount).map(([r,c])=>r+' '+c).join(', ')+']'+(vs[0].source?'  -- '+vs[0].source:''));
   const detail=OPT.verbose||GATE.includes(cls);
   const shown=detail?vs:vs.slice(0,3);
   for(const v of shown){
    say('    '+(v.approxOnly?'~ ':'')+v.file+':'+v.line+viaText(v.via)+'  in '+v.function+'  roots: '+Object.keys(v.roots).join(',')+(v.inferred?'  [class inferred]':''));
    if(detail){const r0=Object.keys(v.roots).sort((a,b)=>v.cost[a]-v.cost[b])[0];say('      chain('+r0+'): '+chainText(v.roots[r0]));
     const cs=[...(callers.get(v.fnId)||[])];if(cs.length>1)say('      all reachable callers of '+qualName(M.funcs[v.fnId])+' ('+cs.length+'): '+cs.slice(0,16).join(', ')+(cs.length>16?', ...':''));}
   }
   if(shown.length<vs.length)say('    ... '+(vs.length-shown.length)+' more (--verbose)');
  }
 }
 const gate=V.filter(v=>GATE.includes(v.class));
 const fail=gate.length>0||problems.length>0||missingRoots.length===roots.length;
 say('');
 say((fail?'FAIL':'PASS')+': '+gate.length+' gate site(s) ('+GATE.map(c=>c+' '+((byClass[c]||[]).length)).join(', ')+'); report only: '+
  REPORT.map(c=>c+' '+((byClass[c]||[]).length)).join(', ')+'; '+problems.length+' guard problem(s)');
 console.log(lines.join('\n'));
 if(OPT.report){
  const calledAnywhere=new Map();
  for(const f of M.funcs)for(const s of f.sites)if(s.kind==='free'||s.kind==='global'){if(!M.freeFuncs.has(s.name)&&!PP.imports.has(s.name)&&!(f.owner&&R.lookup(s.name,f.owner).length))calledAnywhere.set(s.name,(calledAnywhere.get(s.name)||0)+1);}
  const dllCalled=new Map();
  for(const f of M.funcs)for(const s of f.sites)if((s.kind==='free'||s.kind==='global'||s.kind==='qual')&&PP.imports.has(s.name)&&!M.freeFuncs.has(s.name))dllCalled.set(PP.imports.get(s.name).lib+'::'+s.name,(dllCalled.get(PP.imports.get(s.name).lib+'::'+s.name)||0)+1);
  fs.writeFileSync(OPT.report,JSON.stringify({result:fail?'FAIL':'PASS',main:OPT.main,roots,files:PP.files,problems,notes:PP.notes,
   gateSites:gate.length,sitesByClass:Object.fromEntries([...GATE,...REPORT].map(c=>[c,(byClass[c]||[]).length])),
   guards:cuts.map(c=>({id:c.entry.id,used:c.used})),excludedClasses:[...excluded],
   violations:V.map(v=>({...v,callers:[...(callers.get(v.fnId)||[])]})),reachedBuiltins:Object.fromEntries([...reachedBuiltins].sort()),
   reachedDll:Object.fromEntries([...reachedDll].sort()),builtinsCalledInClosure:Object.fromEntries([...calledAnywhere].sort()),dllCalledInClosure:Object.fromEntries([...dllCalled].sort())},null,1));
 }
 return fail?1:0;
}

if(require.main===module){
 try{process.exitCode=main();}
 catch(e){console.error('CHECK BROKEN: '+(e&&e.stack||e));process.exitCode=2;}
}
module.exports={lex,preprocess,parse};
