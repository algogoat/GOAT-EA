'use strict';
// Offline source parity. The actual filter methods run against a synthetic broker-clock
// list in each converted EA. This deliberately skips file loading, UTC conversion and
// native fills. The independent decision-window guard is out of scope on EURUSD.
const assert = require('node:assert/strict');
const path = require('node:path');
const vm = require('node:vm');
const root = process.env.GOAT_EA_TEST_ROOT || path.resolve(__dirname, '..');
const H = require(path.join(root, 'scripts', 'b50_tick_harness.cjs'));
const BASE = '952ac4c927eede99582f6ddb9eedf87561d486d7';
const FILE = 'NewsBiasFilter.mqh';
const DAY = 86400, MON = Date.UTC(2026, 9, 5) / 1000;
const modes = ['News_Disabled', 'News_Display', 'News_Avoid', 'News_Pause', 'News_Close', 'News_Only'];

// Extract entire balanced method definitions, preserving the original body tokens.
// H's class converter binds the methods to their own fields and persists MQL static
// variables inside one VM per fixture, including FillTodaysNewsArray's NextDayIndex.
function filterScript(ref) {
  const source = H.readSource(ref, FILE);
  assert.ok(source, 'missing ' + FILE + ' at ' + (ref || 'working tree'));
  const tokens = H.tokenize(source);
  function definition(prefix) {
    const hits = tokens.flatMap((t, i) => prefix.every((v, j) => tokens[i+j]?.v === v) ? [i] : []);
    assert.equal(hits.length, 1, prefix.join(' '));
    const start = hits[0], open = tokens.findIndex((t, i) => i >= start && H.isOp(t, '{'));
    assert.ok(open > start);
    return tokens.slice(start, H.matchClose(tokens, open) + 1);
  }
  const cls = 'GOATNewsFilter';
  const methods = ['FillTodaysNewsArray', 'IsNewsTime'];
  const unit = H.parseUnit([
    ...definition(['class', cls]),
    ...methods.flatMap(name => definition(['bool', cls, '::', name, '(']))
  ]);
  const filter = unit.classes.get(cls);
  for (const name of methods) {
    const defs = unit.functions.get(name);
    assert.equal(defs.length, 1);
    filter.methods.set(name, {...defs[0], cls});
  }
  const converter = new H.Converter(unit, () => []);
  const body = methods.map(name => converter.convert(filter.methods.get(name), {asMethod:true}));
  const statics = [...new Set(converter.statics)].map(name => 'let '+name+','+name+'__i=0;');
  return new vm.Script(['(() => {', ...statics, 'return new (class {', ...body, '})(); })()'].join('\n'),
    {filename: 'converted_' + FILE});
}

function arm(ref) {
  return {source: {files:H.loadSources(ref)}, filter:filterScript(ref)};
}
const base = arm(BASE), current = arm(undefined);
function world(arm, mode, start, rows, before, after, fastSpeed = true) {
  const model = H.build(arm.source, {tester:true, start, fastSpeed,
    inputs:{RSI_Mode:'RSI_Disabled', EMA_Mode:'Trade_Disabled', ADX_Mode:'Trade_Disabled',
      Mode_Bias:'Bias_Disabled', Delay_Trade:0, Delay_Trade_Live:0,
      Mode_News:mode, News_threshold:85, News_beforeMinutes:before, News_afterMinutes:after},
    indicator:name => name === 'ATR_MA' ? 0.001 : undefined});
  const {ctx,w} = model;
  assert.equal(w.symbol, 'EURUSD');
  const guardCalls = [];
  ctx.GoatWindowVeto = request => {
    guardCalls.push([w.time,request.type]);
    return false;
  };
  const news = arm.filter.runInContext(ctx);
  Object.assign(news, {NewsList:rows.map(r => ({...r})), TodaysNewsList:[], SymbolCurrenciesString:'EUR,USD'});
  const calls = [];
  const real = news.IsNewsTime.bind(news);
  news.IsNewsTime = (sym, threshold, ids) => {
    const hit = real(sym, threshold, ids);
    const matches = Array.from(ids, i => news.TodaysNewsList[i]);
    calls.push({time:w.time, hit, ids:Array.from(ids), matches});
    return hit;
  };
  ctx.News = news;
  return {...model, news, calls, guardCalls};
}
const event = (time, currency, impact_score) => ({time,currency,impact_score});
const T = MON + 6*3600;
const rows = [event(T-180,'EUR',84), event(T-60,'JPY',99),
              event(T,'EUR',85), event(T,'USD',96), event(T+20*60,'USD',89)];

const settings = [[2,3],[0,0]];
function expected(mode, t, before, after) {
  return rows.flatMap((r,i) => mode !== 'News_Disabled' && r.impact_score >= 85 &&
    ['EUR','USD'].includes(r.currency) && t >= r.time - 60*before && t <= r.time + 60*after ? [i] : []);
}

function trace(arm, mode, before, after, fastSpeed) {
  const m = world(arm,mode,T-300,rows,before,after,fastSpeed);
  const {ctx,w,calls} = m;
  const states = [];
  for (let sec = -300; sec <= 25*60; sec++) {
    const now = T+sec, tickMinute = now - now%60;
    m.tick(now,1.1);
    const ids = expected(mode,tickMinute,before,after);
    const hit = ids.length > 0;
    const permitted = mode === 'News_Only' ? hit : (!hit || mode === 'News_Display');
    const paused = hit && ['News_Pause','News_Close'].includes(mode);
    const state = [ctx.DashboardBusNewsScore, Boolean(ctx.Sequence_New_News), Boolean(ctx.Sequence_Pause_News)];
    const score = Math.max(0,...ids.map(i => rows[i].impact_score));
    assert.deepEqual(state,[score,permitted,paused],mode+' gate at '+sec);
    states.push(state);
  }
  assert.equal(calls.length,31);
  calls.forEach(({time,hit,ids,matches},i) => {
    assert.equal(time,T-300+60*i);
    assert.deepEqual(ids,expected(mode,time,before,after));
    assert.equal(hit,ids.length>0);
    assert.deepEqual(matches,ids.map(id => rows[id]));
  });
  const sends = w.trace.filter(x => x.op === 'OrderSend');
  assert.ok(sends.length,mode+' must trade in this synthetic fixture');
  // No hidden control-vs-control pass. Both versions send in every scenario,
  // and only the candidate reaches the new guard for those requests.
  assert.deepEqual(m.guardCalls,arm === current ? sends.map(x => [x.time,x.type]) : []);
  if (mode === 'News_Only') assert.equal(sends[0].time,T-before*60);
  if (mode === 'News_Close') {
    const closes = w.trace.filter(x => x.op === 'PositionClose');
    assert.ok(closes.length >= 2);
    assert.equal(closes[0].time,T-before*60);
  }
  return {calls,states,trace:w.trace};
}
// The EA samples on the first tick of the minute. Exercise the filter itself
// between samples as well, without contaminating either tick run's static state.
function boundaries(arm) {
  const checks = [];
  for (const [before,after] of settings) {
    const m = world(arm,'News_Pause',T-300,rows,before,after);
    for (const edge of [T-before*60,T+after*60]) {
      for (const delta of [-1,0,1]) {
        m.w.time = edge + delta;
        const ids = [-1];
        const hit = m.news.IsNewsTime(m.w.symbol,85,ids);
        assert.deepEqual(ids,expected('News_Pause',m.w.time,before,after));
        assert.equal(hit,ids.length > 0);
        checks.push(m.calls.at(-1));
      }
    }
  }
  // Differential only across midnight. Preserve the historical tester's date
  // slicing and static cursor semantics, without declaring them an ideal policy.
  const midnight = MON + DAY;
  const calendar = [event(midnight-60,'EUR',90),event(midnight,'USD',91),
                    event(midnight+120,'USD',92),event(midnight+2*DAY+60,'EUR',93)];
  const m = world(arm,'News_Avoid',midnight-60,calendar,0,0);
  for (const d of [-60,-1,0,1,120,DAY,2*DAY+60]) {
    m.w.time = midnight+d;
    m.news.IsNewsTime(m.w.symbol,85,[]);
    checks.push({...m.calls.at(-1),list:m.news.TodaysNewsList.map(row => row.time)});
  }
  assert.equal(m.calls[0].hit,true);
  assert.equal(m.calls[5].hit,false);
  assert.equal(m.calls.at(-1).hit,true);
  return checks;
}
assert.deepEqual(boundaries(current),boundaries(base));
let scenarios = 0, calls = 0, ticks = 0, operations = 0;
for (const mode of modes) {
  for (const [before,after] of settings) {
    for (const fastSpeed of [true,false]) {
      const args = [mode,before,after,fastSpeed];
      const control = trace(base,...args);
      const test = trace(current,...args);
      assert.deepEqual(test,control,args.join('/'));
      scenarios++;
      calls += test.calls.length;
      ticks += test.states.length;
      operations += test.trace.length;
    }
  }
}
console.log('Exact news parity vs '+BASE.slice(0,8)+': '+scenarios+' paired scenarios, '+ticks+
  ' ticks, '+calls+' minute calls, '+operations+' broker operations per arm and 19 direct filter checks passed.');
