const fs = require('node:fs'), path = require('node:path'), vm = require('node:vm'), assert = require('node:assert/strict');
const root = path.join(__dirname, '..');
let mql = ['GOATStudioNative.mqh','GOATStudioSettingTypes.mqh','GOATStudioSettingValues.mqh','GOATStudioSettingCompare.mqh','GOATStudioExportDates.mqh']
 .map(n => fs.readFileSync(path.join(root,n),'utf8').replace(/^\uFEFF/,'')).join('\n');
const testerSource=fs.readFileSync(path.join(root,'Tester.mqh'),'utf8').replace(/\r\n/g,'\n');
const exportStart=testerSource.indexOf('bool CompareCanonicalIni(');
const exportEnd=testerSource.indexOf('void ExtractConfigSettings(',exportStart);
assert.ok(exportStart>=0 && exportEnd>exportStart);
mql+='\n'+testerSource.slice(exportStart,exportEnd);
// Production MQL control flow runs with string/array/UTC intrinsics shimmed.
// MetaEditor compilation and actual native MT5 readback remain separate checks.
let js = mql.replace(/^#.*$/gm,'').replace(/\berror\b/g,'failure.value')
 .replace(/\b(bool|string) (GoatStudio\w+|CompareCanonicalIni)\(([^)]*)\)/g,(_,type,name,args) =>
  'function '+name+'('+args.replace(/failure\.value/g,'failure').replace(/\b(const|bool|string|int|long|ulong|ushort|datetime|double)\b\s*/g,'').replace(/&|\[\]/g,'')+')')
 .replace(/\(string\)\(long\)(\w+)/g,'String($1)').replace(/\(string\)(\w+)/g,'String($1)').replace(/\(int\)/g,'')
 .replace(/\b(?:string|bool|int|long|ulong|ushort|datetime|double)\s+([^;]+);/g,(_,declaration) =>
  'let '+declaration.replace(/\b(\w+)\[\]/g,'$1=[]')+';');
// MQL StringReplace mutates its first argument.
js = js.replace(/StringReplace\((\w+),([^,]+),([^\)]+)\);/g,'$1=$1.split($2).join($3);');
const c = {
 StringLen:s=>s.length, StringSubstr:(s,i,n)=>n===undefined?s.substring(i):s.substr(i,n),
 StringFind:(s,x,i=0)=>s.indexOf(x,i), StringGetCharacter:(s,i)=>s.charCodeAt(i),
 StringSplit:(s,sep,out)=>{out.splice(0,out.length,...s.split(String.fromCharCode(sep)));return out.length;},
 ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;},
 StringToInteger:s=>Number(s), StringToTime:s=>Date.parse(s.replace(/\./g,'-').replace(' ','T')+(s.length===10?'T00:00:00Z':s.length===16?':00Z':'Z'))/1000,
 TimeToString:t=>Number.isFinite(t)?new Date(t*1000).toISOString().replace(/-/g,'.').replace('T',' ').slice(0,19):'', TIME_DATE:1,TIME_SECONDS:2,
};
js=js.replace(/GoatStudioINIEntries\(([^,]+),([^,]+),failure\.value\)/g,'GoatStudioINIEntries($1,$2,failure)');
// Native chars are integral. Strings are always double quoted in these modules.
js=js.replace(/'((?:\\.|[^'])*)'/g,(_,ch)=>String(JSON.parse('"'+ch+'"').charCodeAt(0)));
// Only existing parser trim calls mutate by reference.
js=js.replace(/StringTrimLeft\((\w+)\);/g,'$1=$1.trimStart();').replace(/StringTrimRight\((\w+)\);/g,'$1=$1.trimEnd();');
js=js.replace(/let date_error;/g,'let date_error={value:""};').replace(/LogOrPrint\(false,date_error,/g,'LogOrPrint(false,date_error.value,');
js=js.replace(/\bln\[0\]/g,'StringGetCharacter(ln,0)');
Object.assign(c,{StringTrim:s=>s.trim(),StringToDouble:s=>parseFloat(s)||0,MathAbs:Math.abs,
 StringCompare:(a,b)=>a===b?0:1,StringFormat:(...args)=>args.join(' '),LogOrPrint:()=>{},strT:{_K:'',_N:'',_S:''}});
vm.createContext(c);vm.runInContext(js,c);
const fixture=path.join(root,'controller/fixtures/tester-roundtrip');
const w=fs.readFileSync(path.join(fixture,'wanted.ini'),'utf8'),a=fs.readFileSync(path.join(fixture,'observed.ini'),'utf8');
let count=0;
function compare(wanted,observed,pass,key) {const e={value:''}; const result=c.GoatStudioSemanticINIEqual(wanted,observed,e); assert.equal(result,pass,e.value);if(key)assert.ok(e.value.includes(key),e.value);count++;}
compare(w,a,true);
for(const [old,value,key] of [
 ['Grid_Size=-4.0||-5||1||-3||Y','Grid_Size=-4.0||-5||2||-3||Y','Grid_Size'],
 ['Risk=500.0','Risk=501.0','Risk'], ['FromDate=2025.06.26','FromDate=2025.06.27','FromDate'],
 ['Download_StartDate=1735689600','Download_StartDate=1735776000','Download_StartDate'],
 ['Grid_Size=-4.0||-5||1||-3||Y','Grid_Size=-4.0||-5||1||-3||N','Grid_Size'],
 ['Reverse_Seq=false||false||0||true||N','Reverse_Seq=true||false||0||true||N','Reverse_Seq'],
 ['Sequence_Export_Enabled=false','Sequence_Export_Enabled=true','Sequence_Export_Enabled'],
 ['Studio_ReadOnlyMonitor=false','Studio_ReadOnlyMonitor=true','Studio_ReadOnlyMonitor'],
 ['Deposit=100000','Deposit=NaN','Deposit'], ['Risk=500.0','Risk=500.00000000000000001','Risk'],
]) {assert.ok(a.includes(old));compare(w,a.replace(old,value),false,key);}
compare(w,a+'\nUnlistedInput=0\n',false,'UnlistedInput');
// B49a (F2): Ledger_Mode, appended after B47, is absent from a SET written before it. MT5 then reports it at the
// build default, which is accepted; any other value (PositionJoin the SET never asked for) is refused.
assert.ok(!/Ledger_Mode/.test(w));
compare(w,a+'\nLedger_Mode=0\n',true);
compare(w,a+'\nLedger_Mode=1\n',false,'Ledger_Mode');
compare(w,a+'\nLedger_Mode=0||0||1||1||Y\n',false,'Ledger_Mode');
// B50 (A0): the twelve B50 inputs, appended after Ledger_Mode, are absent from a SET written before them. MT5 reports each
// at its build default (an optimizable one as a dormant N tuple), which is accepted; any other value or an active axis
// (a single-trade run, the New York clock the SET never asked for) is refused.
const b50Defaults='\nEngine_Mode=0\nSingle_SL_ATR=0.0||0.0||0.000000||0.0||N\nSingle_TP_ATR=0.0\nSingle_TP_R=0\nSingle_Exit_Opposite=false||false||0||true||N'
 +'\nSingle_Time_Stop_Bars=0||0||1||10||N\nSingle_Time_Stop_TF=0\nClock_Mode=0\nServer_Clock_Model=0\nServer_UTC_Offset=2\nNY_Session=09:30-16:00\nRollover_Block_Minutes=0\n';
assert.ok(!/Engine_Mode|NY_Session/.test(w));
compare(w,a+'\nLedger_Mode=0'+b50Defaults,true);
for(const [from,to,key] of [['Engine_Mode=0','Engine_Mode=1','Engine_Mode'],['Single_SL_ATR=0.0||0.0||0.000000||0.0||N','Single_SL_ATR=1.5','Single_SL_ATR'],
 ['Single_SL_ATR=0.0||0.0||0.000000||0.0||N','Single_SL_ATR=0.0||0.5||0.5||2.0||Y','Single_SL_ATR'],['Single_Exit_Opposite=false||false||0||true||N','Single_Exit_Opposite=true','Single_Exit_Opposite'],
 ['Single_Time_Stop_TF=0','Single_Time_Stop_TF=1440','Single_Time_Stop_TF'],['Clock_Mode=0','Clock_Mode=1','Clock_Mode'],['Server_Clock_Model=0','Server_Clock_Model=2','Server_Clock_Model'],
 ['Server_UTC_Offset=2','Server_UTC_Offset=3','Server_UTC_Offset'],['NY_Session=09:30-16:00','NY_Session=08:00-17:00','NY_Session'],['Rollover_Block_Minutes=0','Rollover_Block_Minutes=15','Rollover_Block_Minutes']])
 compare(w,a+'\nLedger_Mode=0'+b50Defaults.replace(from,to),false,key);
// B51 (B50-beta-1a): the B50-beta inputs, appended at the end, likewise: the defaults (the seed as a dormant N tuple) are
// accepted; a benchmark run or another seed the SET never asked for, or an active seed axis, is refused.
const b51Defaults='Random_Direction=false\nRandom_Seed=1||1||1||10||N\nSingle_Flat_Only=false\nSingle_BE_ATR=0.0||0.0||0.5||2.0||N\nSingle_Trail_Start_ATR=0\nSingle_Trail_ATR=0.0\nSingle_Partial_ATR=0.0||0.0||0.5||2.0||N\nSingle_Partial_Fraction=0\nSingle_Partial_BE=false\n';
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b51Defaults,true);
for(const [from,to,key] of [['Random_Direction=false','Random_Direction=true','Random_Direction'],['Random_Seed=1||1||1||10||N','Random_Seed=2','Random_Seed'],
 ['Random_Seed=1||1||1||10||N','Random_Seed=1||1||1||10||Y','Random_Seed'],['Single_Flat_Only=false','Single_Flat_Only=true','Single_Flat_Only'],['Single_BE_ATR=0.0||0.0||0.5||2.0||N','Single_BE_ATR=1.0','Single_BE_ATR'],
 ['Single_BE_ATR=0.0||0.0||0.5||2.0||N','Single_BE_ATR=0.0||0.5||0.5||2.0||Y','Single_BE_ATR'],['Single_Trail_Start_ATR=0','Single_Trail_Start_ATR=2','Single_Trail_Start_ATR'],
 ['Single_Trail_ATR=0.0','Single_Trail_ATR=0.5','Single_Trail_ATR'],['Single_Partial_ATR=0.0||0.0||0.5||2.0||N','Single_Partial_ATR=1.0','Single_Partial_ATR'],
 ['Single_Partial_ATR=0.0||0.0||0.5||2.0||N','Single_Partial_ATR=0.0||0.5||0.5||2.0||Y','Single_Partial_ATR'],['Single_Partial_Fraction=0','Single_Partial_Fraction=0.5','Single_Partial_Fraction'],
 ['Single_Partial_BE=false','Single_Partial_BE=true','Single_Partial_BE']])
 compare(w,a+'\nLedger_Mode=0'+b50Defaults+b51Defaults.replace(from,to),false,key);
// B49b (F7): Fix_MoneyVolume, appended after Ledger_Mode, under the same rule (an omitted flag runs Off, never On).
assert.ok(!/Fix_MoneyVolume/.test(w));
compare(w,a+'\nFix_MoneyVolume=0\n',true);
compare(w,a+'\nFix_MoneyVolume=1\n',false,'Fix_MoneyVolume');
compare(w,a+'\nFix_MoneyVolume=0||0||1||1||Y\n',false,'Fix_MoneyVolume');
// B49b (F5): Gate_Recheck, the same rule.
assert.ok(!/Gate_Recheck/.test(w));
compare(w,a+'\nGate_Recheck=0\n',true);
compare(w,a+'\nGate_Recheck=1\n',false,'Gate_Recheck');
// B49b (F3): Fix_ClosePath, the same rule.
compare(w,a+'\nFix_ClosePath=0\n',true);
compare(w,a+'\nFix_ClosePath=1\n',false,'Fix_ClosePath');
// B49b (F6): the pre-trade caps; an omitted cap is accepted only at 0 (off), however MT5 prints it.
compare(w,a+'\nMax_Spread_Points=0\n',true);
compare(w,a+'\nMax_Spread_Points=30\n',false,'Max_Spread_Points');
compare(w,a+'\nMin_Margin_Level_PC=0\n',true);
compare(w,a+'\nMin_Margin_Level_PC=0.00\n',true);
compare(w,a+'\nMin_Margin_Level_PC=150.0\n',false,'Min_Margin_Level_PC');
// B49b (LAG-A): Fix_FeedGuard, the fix-flag rule.
compare(w,a+'\nFix_FeedGuard=0\n',true);
compare(w,a+'\nFix_FeedGuard=1\n',false,'Fix_FeedGuard');
// B49b (LAG-T): Diag_TickTiming, the fix-flag rule.
compare(w,a+'\nDiag_TickTiming=0\n',true);
compare(w,a+'\nDiag_TickTiming=1\n',false,'Diag_TickTiming');
// B49b (LAG-B): Fix_TickLoad, the fix-flag rule.
compare(w,a+'\nFix_TickLoad=0\n',true);
compare(w,a+'\nFix_TickLoad=1\n',false,'Fix_TickLoad');
// B49b (F4/R2): Fix_Clock, the fix-flag rule.
compare(w,a+'\nFix_Clock=0\n',true);
compare(w,a+'\nFix_Clock=1\n',false,'Fix_Clock');
// The merged line (B50 + B51 with B49b): MT5 reports B50's, B49b's and B51's inputs in the header's order, each at its
// default for a SET written before them; that is accepted, and a fix flag on or a cap set the SET never asked for is refused.
const b49bDefaults='Fix_MoneyVolume=0\nGate_Recheck=0\nFix_ClosePath=0\nMax_Spread_Points=0\nMin_Margin_Level_PC=0.00\nFix_Clock=0\nFix_FeedGuard=0\nDiag_TickTiming=0\nFix_TickLoad=0\n';
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults,true);
for(const [from,to,key] of [['Fix_MoneyVolume=0','Fix_MoneyVolume=1','Fix_MoneyVolume'],['Max_Spread_Points=0','Max_Spread_Points=30','Max_Spread_Points'],
 ['Fix_FeedGuard=0','Fix_FeedGuard=1','Fix_FeedGuard'],['Fix_TickLoad=0','Fix_TickLoad=1','Fix_TickLoad']])
 compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults.replace(from,to)+b51Defaults,false,key);
// B54 (A0): the breakout inputs, appended after B51's, likewise: MT5 reports each at its default for a SET written before
// them (an optimizable one may read back as a dormant N tuple), which is accepted; another value or an active axis is refused.
const b54Defaults='BRK_Mode=0\nBRK_TF_=60||60||1||240||N\nBRK_Bars=20||20||1||200||N\nBRK_Buffer_ATR=0.0\nBRK_Once_Per_Level=true||false||0||true||N\n'
 +'ORB_Mode=0\nORB_Clock=0\nORB_TF_=5\nORB_Start_Minute=570\nORB_Range_Minutes=30||30||5||60||N\nORB_Entry_Minutes=0\nORB_Buffer_ATR=0.00\nORB_Min_Range_ATR=0\nORB_Max_Range_ATR=0.0\n';
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults+b54Defaults,true);
for(const [from,to,key] of [['BRK_Mode=0','BRK_Mode=1','BRK_Mode'],['BRK_TF_=60||60||1||240||N','BRK_TF_=15','BRK_TF_'],['BRK_Bars=20||20||1||200||N','BRK_Bars=20||20||1||200||Y','BRK_Bars'],
 ['BRK_Buffer_ATR=0.0','BRK_Buffer_ATR=0.5','BRK_Buffer_ATR'],['BRK_Once_Per_Level=true||false||0||true||N','BRK_Once_Per_Level=false','BRK_Once_Per_Level'],['ORB_Mode=0','ORB_Mode=1','ORB_Mode'],
 ['ORB_Clock=0','ORB_Clock=1','ORB_Clock'],['ORB_TF_=5','ORB_TF_=15','ORB_TF_'],['ORB_Start_Minute=570','ORB_Start_Minute=480','ORB_Start_Minute'],['ORB_Range_Minutes=30||30||5||60||N','ORB_Range_Minutes=60','ORB_Range_Minutes'],
 ['ORB_Entry_Minutes=0','ORB_Entry_Minutes=120','ORB_Entry_Minutes'],['ORB_Buffer_ATR=0.00','ORB_Buffer_ATR=0.1','ORB_Buffer_ATR'],['ORB_Min_Range_ATR=0','ORB_Min_Range_ATR=0.5','ORB_Min_Range_ATR'],
 ['ORB_Max_Range_ATR=0.0','ORB_Max_Range_ATR=3.5','ORB_Max_Range_ATR']])
 compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults+b54Defaults.replace(from,to),false,key);
// B55 (A0): the sequence switch, appended after B54's, likewise: MT5 reports it at its default (false) for a SET written
// before it, which is accepted; on, for a SET that never asked for it, is refused (an sinput has no tuple).
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults+b54Defaults+'BRK_Start_Seq=false\n',true);
compare(w,a+'\nBRK_Start_Seq=false\n',true);
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults+b54Defaults+'BRK_Start_Seq=true\n',false,'BRK_Start_Seq');
compare(w,a+'\nBRK_Start_Seq=true\n',false,'BRK_Start_Seq');
// B58 (account-rows): Sequence_Export_Account_Rows, declared beside the other Sequence_Export_* inputs, is never in a wanted
// INI. MT5 reports it at its default (true: every account row written, as B57) and that is accepted; false (account rows
// off, a hold-up capture's setting the managed launch never asked for), or an axis tuple, is refused.
assert.ok(!/Sequence_Export_Account_Rows/.test(w+a));
compare(w,a+'\nSequence_Export_Account_Rows=true\n',true);
compare(w,a+'\nSequence_Export_Account_Rows=1\n',true);
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults+b54Defaults+'BRK_Start_Seq=false\nSequence_Export_Account_Rows=true\n',true);
for(const value of ['false','0','','True','true||false||0||true||N'])
 compare(w,a+'\nSequence_Export_Account_Rows='+value+'\n',false,'Sequence_Export_Account_Rows');
assert.equal(c.GoatStudioFixedInternal('[TesterInputs]|Sequence_Export_Account_Rows','true'),true);count++;
assert.equal(c.GoatStudioFixedInternal('[Tester]|Sequence_Export_Account_Rows','true'),false);count++;
// B58 headless (Claude-Mac goatai#2943 7470056613): Chart_Headless, the live chart's display switch appended last, is never
// in a wanted INI. MT5 reports it at its default (false) and that is accepted; true (a comparison's setting the managed
// launch never asked for), or an axis tuple, is refused. Only the [TesterInputs] identity is fixed.
assert.ok(!/Chart_Headless/.test(w+a));
compare(w,a+'\nChart_Headless=false\n',true);
compare(w,a+'\nChart_Headless=0\n',true);
compare(w,a+'\nLedger_Mode=0'+b50Defaults+b49bDefaults+b51Defaults+b54Defaults+'BRK_Start_Seq=false\nSequence_Export_Account_Rows=true\nChart_Headless=false\n',true);
for(const value of ['true','1','','False','false||true||1||false||N'])
 compare(w,a+'\nChart_Headless='+value+'\n',false,'Chart_Headless');
assert.equal(c.GoatStudioFixedInternal('[TesterInputs]|Chart_Headless','false'),true);count++;
assert.equal(c.GoatStudioFixedInternal('[TesterInputs]|Chart_Headless','0'),true);count++;
assert.equal(c.GoatStudioFixedInternal('[TesterInputs]|Chart_Headless','true'),false);count++;
assert.equal(c.GoatStudioFixedInternal('[Tester]|Chart_Headless','false'),false);count++;
compare(w,a.replace(/Risk=500\.0\r?\n/,''),false,'Risk');
compare(w,a+'\nRisk=500\n',false,'Risk');
compare(w,a.replace('Risk=500.0','Risk=5e2'),true);
compare(w,a.replace('Download_StartDate=1735689600','Download_StartDate=2025.01.01'),true);
compare(w,a.replace('Download_StartDate=1735689600','Download_StartDate=2025.02.30'),false,'Download_StartDate');
compare(w,a.replace('Grid_Size=-4.0||-5||1||-3||Y','Grid_Size=-4||-5.000||1.0||-3e0||Y'),true);
compare(w,a.replace('Risk=500.0','Risk=500||0||1||10||Y'),false,'Risk');
assert.equal(c.GoatStudioSettingValueEqual('text||Y','text||Y','string'),true);count++;
assert.equal(c.GoatStudioSettingValueEqual('text||Y','text','string'),false);count++;
for(const value of ['NaN','Infinity','1x','1e309','--1','','1||2',' 1','1 ']){assert.equal(c.GoatStudioDecimal(value),'#INVALID#');count++;}
assert.equal(c.GoatStudioDecimal('1.000',true),'1e0');count++;
assert.equal(c.GoatStudioDecimal('1.00001',true),'#INVALID#');count++;
const schema=JSON.parse(fs.readFileSync(path.join(root,'controller/contracts/v149/inputs.json'),'utf8'));
for(const [key,entry] of Object.entries(schema.inputs)) {
 const expectedType=entry.type.startsWith('ENUM_') || entry.type==='uint'?'int':entry.type;
 assert.equal(c.GoatStudioSettingType(key),expectedType,key);count++;
 assert.equal(c.GoatStudioSettingOptimizable(key),entry.optimizable,key);count++;
}
assert.equal(c.GoatStudioSettingType('UnknownFutureInput'),'');count++;
for(const value of ['-6||1||-3','-5||1||-2']) {
 compare(w,a.replace('Grid_Size=-4.0||-5||1||-3||Y','Grid_Size=-4.0||'+value+'||Y'),false,'Grid_Size');
}
compare(w.replace('Optimization=2','Optimization=0'),a.replace('Optimization=2','Optimization=0'),false,'Visual');
compare(w.replace('Optimization=2','Optimization=0'),w.replace('Optimization=2','Optimization=0'),true);
compare(w.replace('Optimization=2','Optimization=3'),a.replace('Optimization=2','Optimization=3'),false,'Optimization');

// Actual fixed-export comparison path, not just the shared normalization helper.
const exportWanted='[Tester]\nOptimization=0\nModel=4\n[TesterInputs]\nRisk=500\nSequence_Export_Enabled=true\nSequence_Export_Start=2025.06.26\nSequence_Export_End=2026.06.26\n';
const exportObserved=exportWanted.replace('2025.06.26','1750896000').replace('2026.06.26','1782432000');
assert.equal(c.CompareCanonicalIni(exportObserved,exportWanted),true);count++;
for(const changed of [
 exportObserved.replace('1750896000','1750982400'),
 exportObserved.replace('1782432000','1782518400'),
 exportObserved.replace('1750896000','2025.02.30'),
 exportObserved.replace('Sequence_Export_Start=1750896000\n',''),
 exportObserved+'Sequence_Export_Start=1750896000\n',
 exportObserved.replace('Risk=500','Risk=501'),
 exportObserved.replace('Model=4','Model=1'),
]) {assert.equal(c.CompareCanonicalIni(changed,exportWanted),false);count++;}
assert.equal(c.CompareCanonicalIni(exportObserved,exportWanted.replace('Sequence_Export_End=2026.06.26\n','')),false);count++;
assert.equal(c.CompareCanonicalIni('[TesterInputs]\nRisk=500','[TesterInputs]\nRisk=500'),true);count++;

assert.equal(c.CompareCanonicalIni('[TesterInputs]\nSequence_Export_Enabled=true','[TesterInputs]\nSequence_Export_Enabled=true'),false);count++;

// Execute the real export-ID producer expression against the real native
// consumer predicate. MQL datetime-to-string emits calendar text unless the
// producer explicitly converts datetime to an integer first.
const main=fs.readFileSync(path.join(root,'GOAT V1.49.mq5'),'utf8');
const producer=main.match(/string captureId=([^;]+);/)[1];
const expression=producer.replace(/\(string\)\(long\)TimeLocal\(\)/g,'String(epochSeconds)')
 .replace(/\(string\)TimeLocal\(\)/g,'dateText')
 .replace(/\(string\)GetMicrosecondCount\(\)/g,'String(micros)').replace(/\(string\)rowInd/g,'String(row)');
const makeId=new Function('epochSeconds','dateText','micros','row','return '+expression);
const sequenceSource=fs.readFileSync(path.join(root,'GOAT_SequencePackage.mqh'),'utf8');
let safeId=sequenceSource.slice(sequenceSource.indexOf('bool GoatSeqSafeId('),sequenceSource.indexOf('string GoatSeqJson('));
safeId=safeId.replace('bool GoatSeqSafeId(const string id)','function GoatSeqSafeId(id)')
 .replace(/\bstring allowed=/,'let allowed=').replace(/for\(int i=/,'for(let i=');
vm.runInContext(safeId,c);
const ids=new Set();
for(const stamp of [0,1790656341,32535215999]) for(const micros of [1,116518271]) for(const row of [0,1,29]) {
 const id=makeId(stamp,'2026.09.28 21:32:21',micros,row);
 assert.equal(c.GoatSeqSafeId(id),true,id);assert.equal(ids.has(id),false);ids.add(id);count++;
}
for(const id of ['export-2026.09.28 21:32:21-116518271-0','../old','x\\y','', 'x'.repeat(97)]) {
 assert.equal(c.GoatSeqSafeId(id),false);count++;
}
const runSet=main.slice(main.indexOf('int RunAndStoreSet(int rowInd'),main.indexOf('const datetime t0 =',main.indexOf('int RunAndStoreSet(int rowInd')));
assert.ok(runSet.indexOf('if(!GoatSeqSafeId(captureId))')<runSet.indexOf('GoatSeqMakePath(pendingRoot)'));
assert.ok(runSet.indexOf('if(!GoatSeqSafeId(captureId))')<runSet.indexOf('StartTester(rowInd'));
console.log(JSON.stringify({passed:count,nativeQualification:false}));
