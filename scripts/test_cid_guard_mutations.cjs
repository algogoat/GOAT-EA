// Mutation check for the CID guard (B46, B47; goatai#2350): every guard that keeps an orphan from being masked is
// load-bearing. Each mutant edits GOAT V1.49.mq5 in memory; test_cid_guard.cjs, run against a scratch tree holding the
// mutated entrypoint (GOAT_EA_ROOT), must then fail. Anchors sit on guard lines, never on the build ID or marker lines,
// so a build bump never breaks this check. A mutant with a fourth element edits that copied file instead (B58 chart-reads).
'use strict';
const fs=require('node:fs'),os=require('node:os'),path=require('node:path'),assert=require('node:assert/strict'),{spawnSync}=require('node:child_process');
const ROOT=path.join(__dirname,'..'),TEST=path.join(__dirname,'test_cid_guard.cjs');
const MAIN=fs.readFileSync(path.join(ROOT,'GOAT V1.49.mq5'),'utf8').replace(/\r\n/g,'\n');
const COPIED=['GOAT_Inputs_Definitions.mqh','GOAT_DirectionGuard.mqh','GOAT_DirectionGuardCore.mqh','controller/contracts/v149/dependencies.json']; // B58 chart-reads: sections 14e-14f run the direction guard
const MUTANTS=[
 // B47 item 1: stale CID records.
 ['stale CID record maps again (stale-record masking re-opened)','if(GoatCidGuardHas(cidg_live,cidg_value)) GoatCidGuardAdd(cidg_mapped,cidg_magic);','GoatCidGuardAdd(cidg_mapped,cidg_magic);'],
 // B58 chart-reads: liveness is the chart's own stamp (GOAT-EA#394).
 ['an open chart without a live stamp counts as live','      if(!GoatLiveStampFresh(cidg_c)) continue; // B58 chart-reads: a fresh liveness stamp, not ChartGetString (GOAT-EA#394)\n',''],
 ['a stamp older than the bound counts as live','return(live_age>=-GOAT_CID_CLAIM_FUTURE_SEC && live_age<=GOAT_CID_CLAIM_STALE_SEC);','return(live_age>=-GOAT_CID_CLAIM_FUTURE_SEC);'],
 ['a stamp exactly at the bound is stale','live_age<=GOAT_CID_CLAIM_STALE_SEC);','live_age<GOAT_CID_CLAIM_STALE_SEC);'],
 ['a stamp in the future counts as live','return(live_age>=-GOAT_CID_CLAIM_FUTURE_SEC && live_age<=GOAT_CID_CLAIM_STALE_SEC);','return(live_age<=GOAT_CID_CLAIM_STALE_SEC);'],
 ['the evaluation does not stamp this chart','   GoatLiveStampTouch(); // B58 chart-reads: this chart is stamped before it reads the others\n',''],
 ['the heartbeat does not stamp','   GoatLiveStampTouch(); // B58 chart-reads: the liveness stamp (at most once a second)\n',''],
 ['the stamp is not throttled','   if(g_GoatLiveStamped && live_now-g_GoatLiveStampedMs<GOAT_LIVE_STAMP_MS) return;\n',''],
 ['the stamp is not TimeGMT()','GlobalVariableSet(live_name,(double)TimeGMT())','GlobalVariableSet(live_name,(double)(TimeGMT()-1))'],
 ['the stamp is not temporary','   if(!GlobalVariableCheck(live_name) && !GlobalVariableTemp(live_name)) return; // no temporary GV, no write: Set would create a persistent one\n',''],
 ['a failed temporary creation still writes the stamp (PR 1 head 593621a)','   if(!GlobalVariableCheck(live_name) && !GlobalVariableTemp(live_name)) return; // no temporary GV, no write: Set would create a persistent one\n','   if(!GlobalVariableCheck(live_name)) GlobalVariableTemp(live_name);\n'],
 // B58 chart-reads, the direction guard (Codex goatai#2943 7470465936): a stale or missing stamp never frees an open owner's lock.
 ['the direction guard reclaims on a stale or missing stamp (PR 1 head 593621a)','      if(chart==chart_id) return true; // B58 chart-reads: never reclaimed on a stamp (Claude-Mac goatai#2943 7470482212)\n','      if(chart==chart_id) return GoatLiveStampFresh(chart);\n','GOAT_DirectionGuard.mqh'],
 // B58 chart-reads, the owner mapping (Codex goatai#2943 7470950562): an unreadable record never frees an open owner; a released one does.
 ["an unreadable owner mapping frees an open owner chart (PR 1 head 14165e1)","   if(GlobalVariableGet(\"GOAT.DG2.C.\"+IntegerToString(chart_id),current) && current!=token) return false; // B58 chart-reads: released (0) or displaced by a newer token\n","   if(!GlobalVariableGet(\"GOAT.DG2.C.\"+IntegerToString(chart_id),current) || current!=token) return false;\n","GOAT_DirectionGuard.mqh"],
 ["a released owner generation never frees the lock","   if(GlobalVariableGet(\"GOAT.DG2.C.\"+IntegerToString(chart_id),current) && current!=token) return false; // B58 chart-reads: released (0) or displaced by a newer token\n","   if(GlobalVariableGet(\"GOAT.DG2.C.\"+IntegerToString(chart_id),current) && current!=token && current!=0.0) return false;\n","GOAT_DirectionGuard.mqh"],
 // B58 chart-reads, the stale-owner line (Claude-Mac goatai#2943 7470966124): printed past 600 s or with no stamp, once an hour.
 ["the stale-owner line prints on every call","   if(g_direction_guard_stale_printed[direction]>0 && now-g_direction_guard_stale_printed[direction]<3600) return;\n","   ;\n","GOAT_DirectionGuard.mqh"],
 ["the stale-owner bound reads one second late","   if(stamped && age<=GOAT_DG_STALE_OWNER_SEC) return;\n","   if(stamped && age<=GOAT_DG_STALE_OWNER_SEC+1) return;\n","GOAT_DirectionGuard.mqh"],
 ["an owner with no stamp is never printed","   if(stamped && age<=GOAT_DG_STALE_OWNER_SEC) return;\n","   if(!stamped || age<=GOAT_DG_STALE_OWNER_SEC) return;\n","GOAT_DirectionGuard.mqh"],
 ["the publisher never checks a held lock","      GoatDirectionGuardStaleHeld(direction); // B58 chart-reads\n","      // removed\n","GOAT_DirectionGuard.mqh"],
 // Codex goatai#2943 7471323147: the check must not depend on the state shown, nor print a lock that is not stuck.
 ["the publisher checks a held lock only when it shows blocked (the first cut)","      GoatDirectionGuardStaleHeld(direction); // B58 chart-reads\n","      if(state==2) GoatDirectionGuardStaleHeld(direction); // B58 chart-reads\n","GOAT_DirectionGuard.mqh"],
 ["a lock this chart holds is checked","   if(owner<=0.0 || owner==g_direction_guard_token) return;\n","   if(owner<=0.0) return;\n","GOAT_DirectionGuard.mqh"],
 ["a lock whose owner chart closed with nothing pending is printed","   if(!alive && !GuardOwnerPending(owner,direction)) return;\n","   ;\n","GOAT_DirectionGuard.mqh"],
 ["a lock held only by a pending request of a closed owner is not printed","   if(!alive && !GuardOwnerPending(owner,direction)) return;\n","   if(!alive) return;\n","GOAT_DirectionGuard.mqh"],
 // Codex goatai#2943 7471862256: the line says what was seen; an open owner and an owner on no open chart are told apart.
 ["an owner token on no open chart is described as an open chart","   GoatDirectionGuardStaleOwner(direction,owner,alive); // the line says which (Codex goatai#2943 7471862256)\n","   GoatDirectionGuardStaleOwner(direction,owner,true);\n","GOAT_DirectionGuard.mqh"],
 ["an open owner chart is described as on no open chart","   GoatDirectionGuardStaleOwner(direction,owner,alive); // the line says which (Codex goatai#2943 7471862256)\n","   GoatDirectionGuardStaleOwner(direction,owner,false);\n","GOAT_DirectionGuard.mqh"],
 ["the stale-owner line advises a restart again (PR 1 head 1d39720)","         (owner_open ? \"; the owner chart is open, so the lock stays held\"\n","         (owner_open ? \"; blocked until that chart closes or the terminal restarts\"\n","GOAT_DirectionGuard.mqh"],
 ['the direction guard frees a lock whose owner chart is open but has no stamp','      if(chart==chart_id) return true; // B58 chart-reads: never reclaimed on a stamp (Claude-Mac goatai#2943 7470482212)\n','      if(chart==chart_id) return GlobalVariableCheck("GOAT.LIVE."+IntegerToString(chart));\n','GOAT_DirectionGuard.mqh'],
 ['a refused stamp write counts as stamped','   if(GlobalVariableSet(live_name,(double)TimeGMT())==0) return;\n','   GlobalVariableSet(live_name,(double)TimeGMT());\n'],
 ['OnDeinit keeps the stamp when the EA leaves','   GlobalVariableDel(GoatLiveStampName(ChartID()));\n',''],
 ['a re-init deletes the stamp','   if(live_reason==REASON_PARAMETERS || live_reason==REASON_CHARTCHANGE || live_reason==REASON_RECOMPILE || live_reason==REASON_ACCOUNT) return;\n',''],
 ['a cleared stamp still throttles the next','   g_GoatLiveStamped=false;\n  }\n// B58:end chart-reads','  }\n// B58:end chart-reads'],
 ['the open-chart walk is unbounded','cidg_c>=0 && cidg_walked<GOAT_CID_CHART_WALK_MAX;','cidg_c>=0;'],
 // B47 item 2: claim heartbeat expiry.
 ['claims never expire','return(cidg_age>GOAT_CID_CLAIM_STALE_SEC ? GOAT_CID_CLAIM_STALE : GOAT_CID_CLAIM_FRESH);','return GOAT_CID_CLAIM_FRESH;'],
 ['a claim exactly at the bar is stale','return(cidg_age>GOAT_CID_CLAIM_STALE_SEC ?','return(cidg_age>=GOAT_CID_CLAIM_STALE_SEC ?'],
 ['a stamp in the future is accepted','   if(cidg_age<-GOAT_CID_CLAIM_FUTURE_SEC) return GOAT_CID_CLAIM_UNREADABLE;\n',''],
 ['a stale claim of another terminal still exempts','if(cidg_claim==GOAT_CID_CLAIM_FRESH && cidg_owner!=cidg_terminal) return false;','if(cidg_owner!="" && cidg_owner!=cidg_terminal) return false;'],
 ['the heartbeat is not throttled','   if(!cidg_force && g_GoatCidGuardClaimed && cidg_now-g_GoatCidGuardClaimedMs<GOAT_CID_CLAIM_HEARTBEAT_MS) return;\n',''],
 ['another terminal\'s fresh claim is overwritten','if(GoatCidGuardClaimRead(MAGIC1,Symbol(),cidg_owner)==GOAT_CID_CLAIM_FRESH && cidg_owner!=cidg_terminal) return;','GoatCidGuardClaimRead(MAGIC1,Symbol(),cidg_owner);'],
 ['the heartbeat is not on the timer','   GoatCidGuardHeartbeat(); // B47:','   // GoatCidGuardHeartbeat(); // B47:'],
 ['the stamp is broker time','FileWrite(cidg_h,IntegerToString((long)TimeGMT()));','FileWrite(cidg_h,IntegerToString((long)TimeCurrent()));'],
 // B47 item 4: an unreadable claim refuses.
 ['an unopenable claim counts as no claim','if(cidg_h==INVALID_HANDLE) return GOAT_CID_CLAIM_UNREADABLE;','if(cidg_h==INVALID_HANDLE) return GOAT_CID_CLAIM_NONE;'],
 ['an unparsable claim counts as no claim','IntegerToString(cidg_stamp)!=cidg_when) return GOAT_CID_CLAIM_UNREADABLE;','IntegerToString(cidg_stamp)!=cidg_when) return GOAT_CID_CLAIM_NONE;'],
 ['an unowned claim is not GOAT evidence','if(cidg_claim!=GOAT_CID_CLAIM_NONE) return true;','if(false) return true;'],
 // B47 item 5: no claim under login 0.
 ['a claim is written under login 0','if(AccountInfoInteger(ACCOUNT_LOGIN)<=0 || MAGIC1<=0) return;','if(MAGIC1<=0) return;'],
 // B47 item 3: cid_duplicate freezes adds.
 ['cid_duplicate does not freeze adds','if(g_GoatCidGuardReason!="cid_duplicate")','if(true)'],
 ['orphan_suspected freezes adds too','if(g_GoatCidGuardReason!="cid_duplicate")','if(g_GoatCidGuardReason=="")'],
 ['Add_Level does not consult the freeze','    if(!Virtual && GoatCidGuardAddFrozen(dir,Level_Count+1)) return false;','    if(false) return false;'],
 ['the freeze logs every add','if(!g_GoatCidGuardFreezeLogged[cidg_side])','if(true)'],
 ['the freeze never re-evaluates','GoatCidGuardRefuses(!g_GoatCidGuardChecked || GetTickCount()-g_GoatCidGuardCheckedMs>=GOAT_CID_ADD_RECHECK_MS);','GoatCidGuardRefuses(false);'],
 // B49a (B48): the daily CID touch.
 ['the touch is not on the heartbeat','   GoatCidDailyTouch(); // B49a (B48)','   // GoatCidDailyTouch(); // B49a (B48)'],
 ['the touch runs every heartbeat','if(cidt_day<=0 || cidt_day==g_GoatCidTouchedDay) return;','if(cidt_day<=0) return;'],
 ['a failed write retries every heartbeat','if(g_GoatCidTouchFailed && cidt_now-g_GoatCidTouchFailedMs<GOAT_CID_TOUCH_RETRY_MS) return;','if(false) return;'],
 ['a failed write marks the day done','      g_GoatCidTouchFailedMs=cidt_now;\n      return;','      g_GoatCidTouchFailedMs=cidt_now;\n      g_GoatCidTouchedDay=cidt_day;\n      return;'],
 ['the touch overwrites the record\'s value','   if(cidt_had && (!GlobalVariableGet(cidt_own,cidt_value) || cidt_value<=0.0)) return;','   cidt_value=(double)cidt_chart+1;'],
 ['a record wiped between check and read is re-set to 0','   if(cidt_had && (!GlobalVariableGet(cidt_own,cidt_value) || cidt_value<=0.0)) return;','   if(cidt_had) GlobalVariableGet(cidt_own,cidt_value);'],
 ['a 0 record is renewed','   if(cidt_had && (!GlobalVariableGet(cidt_own,cidt_value) || cidt_value<=0.0)) return;','   if(cidt_had && !GlobalVariableGet(cidt_own,cidt_value)) return;'],
 ['the renewal is not flushed to disk','   GlobalVariablesFlush();   // to gvariables.dat now','   ;   // to gvariables.dat now'],
 ['the touch does not restore a missing record','   if(GlobalVariableSet(cidt_own,cidt_value)==0)','   if(!cidt_had || GlobalVariableSet(cidt_own,cidt_value)==0)'],
 // B46: the refusal itself.
 ['the entry gate is dropped','   if(GoatCidGuardRefuses(true)) return false; // B46: a missing or duplicate CID record refuses new sequences (GoatCidGuardEvaluate)\n',''],
 ['a duplicate CID record is not refused','if(ArraySize(cidg_mine)>1 || (ArraySize(cidg_mine)==1 && cidg_mine[0]!=MAGIC1))','if(false)'],
];
const FILES={'GOAT_DirectionGuard.mqh':fs.readFileSync(path.join(ROOT,'GOAT_DirectionGuard.mqh'),'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')};
function runOn(mainText,other){
 const dir=fs.mkdtempSync(path.join(os.tmpdir(),'goat-cidg-'));
 try{
  for(const rel of COPIED){fs.mkdirSync(path.dirname(path.join(dir,rel)),{recursive:true});fs.copyFileSync(path.join(ROOT,rel),path.join(dir,rel));}
  fs.writeFileSync(path.join(dir,'GOAT V1.49.mq5'),'﻿'+mainText.replace(/\n/g,'\r\n'),'utf8');
  if(other)fs.writeFileSync(path.join(dir,other.file),'\uFEFF'+other.text.replace(/\n/g,'\r\n'),'utf8');
  return spawnSync(process.execPath,[TEST],{env:{...process.env,GOAT_EA_ROOT:dir},encoding:'utf8',timeout:120000});
 }finally{fs.rmSync(dir,{recursive:true,force:true});}
}
const clean=runOn(MAIN);
assert.equal(clean.status,0,'the unmutated test passes on the scratch tree: '+clean.stderr);
let killed=0;
for(const [label,from,to,file] of MUTANTS){
 const text=file?FILES[file]:MAIN;
 const n=text.split(from).length-1;
 assert.equal(n,1,`mutant "${label}": its anchor must occur exactly once in ${file||'GOAT V1.49.mq5'} (found ${n})`);
 const r=file?runOn(MAIN,{file,text:text.replace(from,()=>to)}):runOn(MAIN.replace(from,()=>to));
 assert.notEqual(r.status,0,`mutant survived: ${label}`);
 killed++;
}
console.log(JSON.stringify({mutants:MUTANTS.length,killed}));
