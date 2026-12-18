'use strict';
// Reconstructed test calendar. Dates are the last Tokyo day of each BoJ meeting.
// https://www.boj.or.jp/en/mopo/mpmsche_minu/past.htm
// https://www.boj.or.jp/en/mopo/mpmsche_minu/index.htm
// 2020 uses the revised March/April/July dates and additional May meeting.
// Score 99 and the 11:00-13:30 JST desk window are fixed replay policy.
// No actual release instants, historical feed availability or live data implied.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const days = `2020-01-21 2020-03-16 2020-04-27 2020-05-22 2020-06-16 2020-07-15 2020-09-17 2020-10-29 2020-12-18
2021-01-21 2021-03-19 2021-04-27 2021-06-18 2021-07-16 2021-09-22 2021-10-28 2021-12-17
2022-01-18 2022-03-18 2022-04-28 2022-06-17 2022-07-21 2022-09-22 2022-10-28 2022-12-20
2023-01-18 2023-03-10 2023-04-28 2023-06-16 2023-07-28 2023-09-22 2023-10-31 2023-12-19
2024-01-23 2024-03-19 2024-04-26 2024-06-14 2024-07-31 2024-09-20 2024-10-31 2024-12-19
2025-01-24 2025-03-19 2025-05-01 2025-06-17 2025-07-31 2025-09-19 2025-10-30 2025-12-19
2026-01-23 2026-03-19 2026-04-28 2026-06-16 2026-07-31 2026-09-18 2026-10-30 2026-12-18
2027-01-22 2027-03-18 2027-04-28 2027-06-11 2027-07-22 2027-09-22 2027-10-29 2027-12-17`.split(/\s+/);
const day = 86400;
const jst = date => Date.parse(date+'T00:00:00+09:00')/1000;
const from = jst('2020-01-01'), until = jst('2028-01-01'), span = 15*day;
const fixture = path.join(__dirname,'decision-windows','GOAT_DecisionWindows_v1.jsonl');
function generate() {
  assert.equal(days.length,65);
  assert.deepEqual([...new Set(days)].sort(),days);
  const rows=days.map(date=>{
    const midnight=jst(date);
    assert(midnight>=from && midnight<until);
    return {key:'JP_BOJ_DECISION_'+date,currency:'JPY',start:midnight+39600,end:midnight+48600,score:99,denyDay:false};
  });
  const lines=[];
  for(let first=from;; first=Math.min(first+span,until-span)){
    const windows=rows.filter(r=>r.start>=first && r.start<first+span);
    lines.push(JSON.stringify({version:1,readAt:first,coverageStart:first,coverageEnd:first+span-1,
      revision:first,complete:true,expectedCount:windows.length,windows}));
    if(first+span===until) break;
  }
  return lines.join('\r\n')+'\r\n';
}
if(require.main===module){
  const generated=generate();
  if(process.argv[2]==='--create'){
    fs.mkdirSync(path.dirname(fixture),{recursive:true});
    fs.writeFileSync(fixture,generated,{flag:'wx'});
  }
  assert.equal(fs.readFileSync(fixture,'utf8'),generated);
  console.log(days.length+' decisions, '+(generated.split('\n').length-1)+' snapshots verified.');
}
module.exports={days,fixture,generate};
