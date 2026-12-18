"""Hold-up test (goatai#1885, Claude-Mac APPROVE 5989126739): one frozen SET, one MT5 pass, MT5's own report.

The real HoldupRunner, SeedRunner driver, report parser and held-out guard run here; only the MT5
process is a fixture. Each "MT5 run" writes the recorded MT5 report (fixtures/holdup, see
test_studio_tester_report) with the member's own EA_Desc, exactly as MT5 would print its inputs.
"""
import copy
from datetime import date, datetime, timezone
import hashlib
import json
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

import studio_catchup
import studio_evidence_end
import studio_fast_fail
from studio_heldout import HeldOutRefused
from studio_holdup import HoldupRunner, evidence_hint, relation_of
from studio_installation import read_json
from studio_research_queue import research_queue
from studio_seed_slot import guard_active_seed
from studio_trial_journal import journal
import studio_tester_report as tr
from test_studio_catchup_verdict import daily, hourly_marks, live_event_rows, make_unit, omit_account_rows, trading
from test_studio_heldout import NOW_AT, declaration, write_registry
from test_studio_tester_report import fixture_text, schema_for, with_ea_init_enums

NOW = datetime(2026, 10, 3, 18, 0, tzinfo=timezone.utc)          # AUTO evidence end: Friday 2026-10-02
REAL_UTC = studio_evidence_end._utc


def report_inputs():
    parser = tr._Rows(); parser.feed(fixture_text()); parser.close()
    return tr._inputs(parser.rows)


class HoldupTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(); self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.now = 1_000_000.0
        self.process_state = dict(pid=10, executable='terminal64.exe', created_utc='monitor')
        self.starts, self.closes, self.auto, self.quality, self.drift = [], [], False, None, {}
        self.native_run = None   # B57 (C4): what the "MT5 run" does instead of writing the recorded report (an init refusal)
        data = self.root / 'terminal'
        binary = data / 'MQL5/Experts/GOAT-EA/GOAT V1.47.ex5'; binary.parent.mkdir(parents=True); binary.write_bytes(b'ex5')
        self.c = SimpleNamespace(root=self.root / 'controller', local=self.root / 'local')
        self.c.root.mkdir(); (self.c.local / 'native-gate').mkdir(parents=True)
        self.c.install = dict(terminal_data_root=str(data), common_files_root=str(self.root / 'common'),
                              terminal_executable=str(data / 'terminal64.exe'), ea_relative_path='GOAT-EA\\GOAT V1.47.ex5',
                              ea_version='1.47', ea_sha256=hashlib.sha256(b'ex5').hexdigest(), evidence_root=str(self.root / 'evidence'),
                              controller_state_root=str(self.c.root))
        self.c.session = dict(account={'login': '123', 'server': 'Test-Demo'})
        self.inputs = report_inputs()
        self.values = dict(self.inputs, Mode_Operation='9')
        schema = schema_for(self.values)
        schema['inputs']['Mode_Bias'] = dict(type='int', optimizable=True, enum_choices=dict(Bias_Disabled=1, Bias_Opens=0, Bias_Display=2))
        schema['inputs']['Mode_Lots'] = dict(type='int', optimizable=True, enum_choices=dict(Fixed=0, Balance=1, RiskperSeq=2))
        self.c.schema = with_ea_init_enums(schema)
        self.c.policy = dict(header_sha256='a' * 64, main_sha256='b' * 64, coverage='indicator_mode_gates_only', rules=[])
        self.owner = dict(owner='agent', generation=1, queue=[])
        self.c.state = lambda: copy.deepcopy(self.owner)
        self.c.bridge = SimpleNamespace(pump=lambda: None)
        self.c.runtime = lambda **kw: ({'loaded': True, 'owner': self.owner['owner'], 'generation': self.owner['generation']}, {})
        self.process = SimpleNamespace(inspect=lambda: copy.deepcopy(self.process_state), close=self.close, start=self.start)
        clock = patch('studio_evidence_end._utc', side_effect=lambda now: NOW if now is None else REAL_UTC(now))
        clock.start(); self.addCleanup(clock.stop)
        self.runner = HoldupRunner(self.c, process=self.process, clock=lambda: self.now, sleep=self.sleep, now=NOW)
        self.source = self.write_set('GOAT V1.47 SP500,M1_Trds=128_Prf=-880_DD=1960_PF=0.85_SR=-2.80_ARF=-0.1.set',
                                     header=['; BOOS:   2025.01.06-2025.03.28 Days=60 Trades=40 PL=100',
                                             '; SAMPLE: 2025.03.31-2025.09.26 Days=125 Trades=80 PL=900',
                                             '; FWD:    2025.09.29-2025.12.26 Days=64 Trades=30 PL=200',
                                             '; FOOS:   2025.12.29-2026.01.16 Days=15 Trades=6 PL=40'])

    def tearDown(self):
        self.tmp.cleanup()

    # ---- the native world ---------------------------------------------------------------------------
    def close(self, identity):
        self.assertEqual(identity, self.process_state); self.closes.append(identity); self.process_state = None

    def start(self, config):
        self.assertIsNone(self.process_state); self.starts.append(config)
        self.process_state = dict(pid=10 + len(self.starts), executable='terminal64.exe', created_utc='run' + str(len(self.starts)))
        return copy.deepcopy(self.process_state)

    def sleep(self, seconds):
        self.now += seconds
        if self.auto and self.starts and self.process_state:
            (self.native_run or self.mt5_writes_report)(len(self.starts) - 1)
            self.process_state = None

    def mt5_writes_report(self, index):
        """MT5 prints the inputs it ran: the member's frozen values (plus any drift a test injects)."""
        member = read_json(self.runner.path('h1') / 'manifest.json')['members'][index]
        text = fixture_text()
        original = [line for line in text.splitlines() if '<b>EA_Desc=' in line][0]
        text = text.replace(original, original.split('<b>EA_Desc=')[0] + '<b>EA_Desc=' + member['alias'] + '</b></td>')
        text = text.replace('<b>Mode_Operation=0</b>', '<b>Mode_Operation=9</b>')
        for name, (before, after) in self.drift.items():
            text = text.replace('<b>%s=%s</b>' % (name, before), '<b>%s=%s</b>' % (name, after))
        if self.quality is not None:
            text = text.replace('<b>100% real ticks</b>', '<b>%s</b>' % self.quality)
        path = Path(self.c.install['terminal_data_root']) / 'MQL5/Files/GOATStudio/HoldupReports' / (member['alias'] + '.htm')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b'\xff\xfe' + text.encode('utf-16-le'))
        for png in ('', '-hst', '-mfemae', '-holding'):
            path.with_name(member['alias'] + png + '.png').write_bytes(b'png')

    # ---- plans --------------------------------------------------------------------------------------
    def write_set(self, name, *, values=None, header=(), folder=None):
        values = dict(self.values if values is None else values)
        lines = list(header) + ['; ===========GENERAL SETTINGS============'] + ['%s=%s' % kv for kv in values.items()]
        path = (folder or self.root / 'sets') / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b'\xff\xfe' + ('\r\n'.join(lines) + '\r\n').encode('utf-16-le'))
        return path

    def spec_for(self, path=None, **change):
        path = path or self.source
        spec = dict(set_path=str(path), set_sha256=hashlib.sha256(Path(path).read_bytes()).hexdigest(),
                    window=dict(start='2026-01-19', end='2026-09-11'),
                    tester=dict(Model=4, ExecutionMode=0, Deposit=100000, Currency='USD', Leverage='1:100'))
        spec.update(change)
        return spec

    def plan(self, *tests):
        return dict(schema_version=1, job_timeout_seconds=900, tests=list(tests) or [self.spec_for()])

    def run_plan(self, plan=None):
        self.runner.prepare('h1', plan or self.plan())
        self.auto = True
        return self.runner.start('h1', 60)

    # ---- prepare: frozen bytes and refusals ---------------------------------------------------------
    def test_prepare_freezes_exact_bytes_and_one_single_pass_config(self):
        original = self.source.read_bytes()
        result = self.runner.prepare('h1', self.plan())
        self.assertEqual((result['status'], self.source.read_bytes()), ('prepared', original))
        member = read_json(self.runner.path('h1') / 'manifest.json')['members'][0]
        frozen = Path(member['set_path']).read_bytes().decode('utf-16')
        self.assertEqual(frozen.replace('EA_Desc=' + member['alias'], 'EA_Desc=' + self.values['EA_Desc']), original.decode('utf-16'))
        self.assertNotIn('@{', frozen.split('EA_Desc=')[1].splitlines()[0])      # a plain test: no export or seed mode
        ini = Path(member['config_path']).read_bytes().decode('utf-16')
        for line in ('Optimization=0', 'ForwardMode=0', 'ShutdownTerminal=1', 'Model=4', 'FromDate=2026.01.19', 'ToDate=2026.09.11',
                     'Report=MQL5\\Files\\GOATStudio\\HoldupReports\\' + member['alias'] + '.htm', 'AllowLiveTrading=0', 'Enabled=0',
                     'Symbol=SP500', 'Period=M1', 'Login=123', 'Server=Test-Demo'):
            self.assertIn(line + '\r\n', ini)
        self.assertNotIn('Password', ini)
        # GOAT-EA#250: inputs the SET omits are pinned to the build's defaults in [TesterInputs], so MT5 never inherits the
        # terminal's last-used values (the 2026-10-18 repro ran Sequence_Export_Enabled=true under another run's id).
        inputs = ini.split('[TesterInputs]\r\n')[1]
        for line in ('Sequence_Export_Enabled=false', 'Sequence_Export_Id=', 'Sequence_Export_Start=0', 'Sequence_Export_End=0',
                     'Sequence_Export_Model=4', 'GOAT_FitnessRunNonce=0', 'Studio_MonitorRunPath=', 'Dashboard_Resume_Saved=false'):
            self.assertIn('\r\n' + line + '\r\n', '\r\n' + inputs)
        for name, value in member['values'].items():                       # the frozen values still win, unchanged
            self.assertIn('\r\n%s=%s\r\n' % (name, value), '\r\n' + inputs)
        self.assertEqual(member['set_sha256'], hashlib.sha256(Path(member['set_path']).read_bytes()).hexdigest())
        self.assertEqual((member['named_by'], member['relation']['relation']), (['export file name'], 'after_selection'))
        self.assertEqual(member['relation']['exposure'], dict(start='2025-01-06', end='2026-01-17'))
        self.assertFalse(self.starts or self.closes)

    def test_validate_writes_nothing(self):
        result = self.runner.validate(self.plan())
        self.assertEqual((result['valid'], result['writes'], result['test_count']), (True, False, 1))
        self.assertEqual(result['tests'][0]['relation'], 'after_selection')
        self.assertFalse(self.runner.path('h1').exists())
        self.assertFalse((Path(self.c.install['terminal_data_root']) / 'config/GOATStudio/Holdups').exists())

    def refused(self, plan, pattern, code=None):
        with self.assertRaisesRegex(ValueError, pattern) as caught:
            self.runner.prepare('bad', plan)
        if code:
            self.assertEqual(caught.exception.code, code)
        self.assertFalse(self.runner.path('bad').exists())

    def test_refusals_happen_before_any_file(self):
        self.refused(self.plan(self.spec_for(set_sha256='0' * 64)), 'is not the frozen SET: its sha256 is')
        searching = self.write_set('search.set', values=dict(self.values, Grid_Size='-4||-5||1||-3||Y'))
        self.refused(self.plan(self.spec_for(searching, symbol='SP500', period='M1')), 'still searches Grid_Size')
        bias = self.write_set('bias.set', values=dict(self.values, Mode_Bias='0'))
        self.refused(self.plan(self.spec_for(bias, symbol='SP500', period='M1')), 'HOLDUP_AI_BIAS_ON: Test 1 runs with AI bias on')
        batch_mode = self.write_set('batch.set', values=dict(self.values, Mode_Operation='0'))
        self.refused(self.plan(self.spec_for(batch_mode, symbol='SP500', period='M1')), 'standard operation mode')
        starter = self.write_set('starter.set', values=dict(self.values, EA_Desc='Starter Single Trade'))
        self.refused(self.plan(self.spec_for(starter, symbol='SP500', period='M1')), 'starter SET is a blank')
        risky = self.write_set('risky.set', values=dict(self.values, Max_Seq_Trades='1'))
        self.refused(self.plan(self.spec_for(risky, symbol='SP500', period='M1')), 'RISK_PER_SEQUENCE_NEEDS_TWO_TRADES')
        self.refused(self.plan(self.spec_for(window=dict(start='2026-09-01', end='2026-10-05'))), 'reaches into the unfinished week')
        self.refused(self.plan(self.spec_for(symbol='NDX')), 'symbol/period disagree')
        plain = self.write_set('plain.set')
        self.refused(self.plan(self.spec_for(plain)), 'does not name its symbol and period')
        self.refused(self.plan(self.spec_for(tester=dict(Model=4, ExecutionMode=-1, Deposit=100000, Currency='USD', Leverage='1:100'))),
                     'random delay cannot reproduce')
        self.refused(self.plan(self.spec_for(), self.spec_for()), 'repeats another test')
        self.refused(dict(self.plan(), heldout_reveal=dict(lock_id='a' * 64)), 'does not run through hold-up test v1', 'HELDOUT_REVEAL_NOT_IN_V1')
        self.assertFalse(self.starts or self.closes)

    def test_risk_not_chosen_starter_lineage_is_refused(self):
        lines = ['; GOAT Risk not chosen: Risk=500 is a placeholder']
        lineage = self.write_set('lineage.set', header=lines)
        self.refused(self.plan(self.spec_for(lineage, symbol='SP500', period='M1')), 'RISK_NOT_CHOSEN')

    def test_held_out_lock_refuses_prepare_and_a_later_lock_refuses_the_launch(self):
        write_registry(self.root / 'evidence', [('declare', declaration('alpha', '2026-06-01', '2026-08-31', '2026-08-28'), NOW_AT)])
        with self.assertRaises(HeldOutRefused) as refused:
            self.runner.prepare('h1', self.plan())
        self.assertEqual(refused.exception.code, 'HELDOUT_UNATTRIBUTED_MEMBER')
        self.assertFalse(self.runner.path('h1').exists())
        (self.root / 'evidence/heldout/locks.jsonl').unlink()
        self.runner.prepare('h1', self.plan())
        write_registry(self.root / 'evidence', [('declare', declaration('alpha', '2026-06-01', '2026-08-31', '2026-08-28'), NOW_AT)])
        with self.assertRaises(HeldOutRefused):
            self.runner.start('h1', 5)
        self.assertFalse(self.starts or self.closes)

    def test_a_lock_declared_later_redacts_every_reported_value(self):
        self.run_plan()
        from studio_heldout_guard import guard_output
        # A lock on other days leaves the hold-up readable: its own window is known, not guessed.
        write_registry(self.root / 'evidence', [('declare', declaration('alpha', '2026-09-14', '2026-12-14', '2026-12-11'), NOW_AT)])
        readable = json.dumps(guard_output(self.c.install, self.runner.report('h1'), root=self.c.root, now=NOW))
        self.assertIn('-880.37', readable); self.assertNotIn('locked_windows', readable)
        write_registry(self.root / 'evidence', [('declare', declaration('alpha', '2026-06-01', '2026-08-31', '2026-08-28'), NOW_AT)])
        for reply in (self.runner.report('h1'), self.runner.status('h1')):
            guarded = json.dumps(guard_output(self.c.install, reply, root=self.c.root, now=NOW))
            self.assertNotIn('880.37', guarded); self.assertNotIn('1960.36', guarded)
            self.assertIn('locked_windows', guarded)

    # ---- the run ------------------------------------------------------------------------------------
    def test_one_pass_is_read_from_mt5s_report_with_every_check(self):
        state = self.run_plan(self.plan(self.spec_for(window=dict(start='2026-01-19', end='2026-09-11', split='2026-06-01'))))
        self.assertEqual((state['status'], len(self.starts), len(self.closes)), ('completed', 1, 1))
        guard_active_seed(self.c.root)
        item = state['members'][0]
        result = read_json(item['result']['path'])
        self.assertEqual((result['schema'], result['status']), ('goat-holdup-result-v1', 'verified_holdup_test'))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values))
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual((result['metrics']['net'], result['metrics']['trades'], result['metrics']['equity_dd_max_money']), (-880.37, 128, 1960.36))
        self.assertEqual(round(sum(w['net'] for w in result['per_week']), 2), -880.37)
        self.assertEqual(result['segments']['split'], '2026-06-01')
        self.assertEqual(result['identity']['set_sha256'], hashlib.sha256(self.source.read_bytes()).hexdigest())
        self.assertEqual((result['identity']['mt5_build'], result['conditions']['history_quality_pct']), (6182, 100.0))
        self.assertEqual(result['conditions']['model_tag']['model_rung'], 3)
        self.assertEqual(result['writes'], dict(export=False, promotion=False, library=False, ledger=False, catalog=False))
        self.assertEqual(result['evidence']['role'], 'catch-up')
        self.assertEqual((result['evidence']['level'], result['evidence']['contamination']['status']), ('L3', 'clean'))
        self.assertEqual((result['evidence']['journal_ref_kind'], result['evidence']['metrics_source']), ('holdup-result', 'tester-report'))
        # The retained report copy is the checked bytes, and the deal list is kept beside it.
        self.assertEqual(hashlib.sha256(Path(result['path']).read_bytes()).hexdigest(), result['sha256'])
        deals = read_json(result['deals_path'])
        self.assertEqual((len(deals['deals']), deals['report_sha256']), (241, result['sha256']))
        report = self.runner.report('h1')
        row = report['members'][0]
        self.assertEqual((row['status'], row['summary']['net'], row['relation']), ('completed', -880.37, 'after_selection'))
        self.assertIn('Offered as catch-up evidence (L3)', row['summary']['plain'])
        self.assertEqual(self.runner.resume('h1', 5)['status'], 'completed'); self.assertEqual(len(self.starts), 1)

    def test_mt5_running_other_inputs_fails_that_test_only(self):
        second = self.spec_for(window=dict(start='2026-02-02', end='2026-09-11'))
        self.drift = {'Grid_Size': ('-4', '-6')}
        state = self.run_plan(self.plan(self.spec_for(), second))
        self.assertEqual([m['status'] for m in state['members']], ['failed', 'failed'])
        self.assertIn('MT5 ran different inputs than the frozen SET: Grid_Size frozen -4, ran -6', state['members'][0]['error'])
        self.assertEqual(len(self.starts), 2)          # the first failure did not end the run (goatai#1885)
        self.assertIsNone(state['members'][0]['result'])
        self.assertEqual(state['stopped_reason']['rules'], ['every_member_failed'])

    def test_the_retained_deal_list_is_checked_on_every_read_and_never_replaced(self):
        # Codex P2 on GOAT-EA#161: a stale or edited deals.json must never stand beside a checked report.
        state = self.run_plan()
        deals = Path(read_json(state['members'][0]['result']['path'])['deals_path'])
        deals.write_text(deals.read_text(encoding='utf-8').replace('"-0.24"', '"-0.25"', 1), encoding='utf-8')
        with self.assertRaisesRegex(ValueError, 'Retained hold-up deal list changed'):
            self.runner.status('h1')
        # An interrupted earlier collection left different bytes: the test fails, nothing is overwritten.
        self.runner.prepare('h2', self.plan(self.spec_for(window=dict(start='2026-01-19', end='2026-09-11', split='2026-05-04'))))
        self.runner.slot.write_text(json.dumps(dict(read_json(self.runner.slot), status='released')))
        self.process_state = dict(pid=10, executable='terminal64.exe', created_utc='monitor')
        self.auto = False
        self.runner.start('h2', 1)
        member = read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        stale = self.runner.path('h2') / (member['alias'] + '.deals.json')
        stale.write_text('{"deals":[]}', encoding='utf-8')
        path = Path(self.c.install['terminal_data_root']) / 'MQL5/Files/GOATStudio/HoldupReports' / (member['alias'] + '.htm')
        text = fixture_text()
        original = [line for line in text.splitlines() if '<b>EA_Desc=' in line][0]
        text = text.replace(original, original.split('<b>EA_Desc=')[0] + '<b>EA_Desc=' + member['alias'] + '</b></td>')
        path.write_bytes(b'\xff\xfe' + text.replace('<b>Mode_Operation=0</b>', '<b>Mode_Operation=9</b>').encode('utf-16-le'))
        self.process_state = None
        state = self.runner.status('h2')
        self.assertEqual(state['members'][0]['status'], 'failed')
        self.assertIn('A different retained copy already exists', state['members'][0]['error'])
        self.assertEqual(stale.read_text(encoding='utf-8'), '{"deals":[]}')

    def test_low_history_quality_keeps_the_result_without_evidence(self):
        self.quality = '87% real ticks'
        state = self.run_plan()
        result = read_json(state['members'][0]['result']['path'])
        self.assertEqual((state['status'], result['metrics']['net']), ('completed', -880.37))
        self.assertIsNone(result['evidence'])
        self.assertIn('87%, below the 90% floor', result['evidence_reason'])
        self.assertFalse(result['summary']['evidence_offered'])

    # Not a fast-fail case (studio_fast_fail): the fixture's MT5 exits seconds after its launch, inside the 30 s fast-fail
    # window, so the window is 0 here and the missing report stays final. Re-runs: test_studio_fast_fail.py.
    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_a_missing_report_fails_the_test_with_a_plain_reason(self):
        self.runner.prepare('h1', self.plan())
        self.runner.start('h1', 1)
        self.process_state = None                                   # MT5 exited without a report
        state = self.runner.status('h1')
        self.assertEqual(state['members'][0]['status'], 'missing_output')
        self.assertIn("without writing this test's Strategy Tester report", state['members'][0]['error'])

    # ---- B57 (C4, goatai#2943 7298324950): a test that expects the EA to refuse at init ---------------------------
    # SESSION_FORMAT is a refusal the controller's init mirror names and the EA makes at OnInit with a fixed alert. The
    # "native run" writes MT5's agent log (UTF-16LE, tab-separated, as studio_fast_fail reads it) and no report.
    REFUSING = dict(Active_Time_EU='10:00 to 19:00')
    ALERT = 'Session format must be HH:MM-HH:MM'
    EA_LINE = 'GOAT V1.47 (SP500,M1)'

    def refusing_set(self, name='refuses.set', **values):
        return self.write_set(name, values=dict(self.values, **self.REFUSING, **values))

    def expect_spec(self, path=None, **change):
        return self.spec_for(path or self.refusing_set(), **dict(dict(symbol='SP500', period='M1', expect_init_refusal=True), **change))

    def agent_log(self, *lines, at=None, stamp=None):
        """MT5 appends (source, message) lines to its agent log at the runner clock's local time (or ``at``), stamped to the
        millisecond (or with ``stamp`` verbatim). Returns the lines as a kept init-refusal record names them."""
        when = datetime.fromtimestamp(self.now if at is None else at)
        time = stamp or '%s.%03d' % (when.strftime('%H:%M:%S'), when.microsecond // 1000)
        path = self.root / 'agents' / 'Agent-127.0.0.1-3000' / 'logs' / (when.strftime('%Y%m%d') + '.log')
        path.parent.mkdir(parents=True, exist_ok=True)
        old = path.read_bytes()[2:].decode('utf-16-le') if path.exists() else ''
        text = old + ''.join('CS\t0\t%s\t%s\t%s\r\n' % (time, source, message) for source, message in lines)
        path.write_bytes(b'\xff\xfe' + text.encode('utf-16-le'))
        return [dict(agent='Agent-127.0.0.1-3000', day=when.strftime('%Y%m%d'), time=time, level='0', source=source, message=message)
                for source, message in lines]

    def refuses(self, *extra, alert=None, at=None, stamp=None):
        """A native run whose OnInit refuses: the EA's alert and the tester's stop line, written during the run (half a
        second before MT5 closes, unless ``at``), then MT5 closes."""
        return lambda index: self.agent_log((self.EA_LINE, '2026.01.19 00:00:00   Alert: ' + (alert or self.ALERT)),
                                            ('Tester', 'tester stopped because OnInit returns non-zero code 32767'), *extra,
                                            at=self.now - 0.5 if at is None else at, stamp=stamp)

    def test_b57_an_expected_refusal_that_refuses_passes(self):
        self.runner.agents_root = self.root / 'agents'
        preview = self.runner.validate(self.plan(self.expect_spec()))['tests'][0]
        self.assertEqual(preview['expect_init_refusal'], dict(rule='SESSION_FORMAT', alert=self.ALERT))
        self.native_run = self.refuses()
        state = self.run_plan(self.plan(self.expect_spec()))
        item = state['members'][0]
        self.assertEqual((state['status'], item['status'], len(self.starts)), ('completed', 'completed', 1))
        self.assertNotIn('fast_fail', item)
        result = read_json(item['result']['path'])
        self.assertEqual((result['schema'], result['status'], result['expected_init_refusal']['rule']),
                         ('goat-holdup-result-v1', 'verified_init_refusal', 'SESSION_FORMAT'))
        self.assertEqual((result['evidence'], result['metrics'], result['deals_path'], result['summary']['evidence_offered']), (None, None, None, False))
        evidence = read_json(result['path'])
        self.assertEqual((evidence['schema'], evidence['matched_count'], evidence['report']), ('goat-holdup-init-refusal-v1', 1, None))
        self.assertTrue(evidence['matched'][0]['message'].endswith(self.ALERT))
        self.assertIn('the EA refused at init as expected, rule SESSION_FORMAT', result['summary']['plain'])
        row = self.runner.report('h1')['members'][0]
        self.assertEqual((row['status'], row['expect_init_refusal']), ('completed', dict(rule='SESSION_FORMAT', proven=True)))
        self.assertEqual(self.runner.resume('h1', 5)['status'], 'completed'); self.assertEqual(len(self.starts), 1)
        # The kept evidence is checked on every read, as any completed member's.
        Path(result['path']).write_bytes(b'{}')
        with self.assertRaisesRegex(ValueError, 'Retained completed seed evidence changed'):
            self.runner.status('h1')

    def test_b57_an_expected_refusal_with_an_empty_report_passes_and_keeps_it(self):
        from test_studio_fast_fail import EMPTY_REPORT
        import gzip
        self.runner.agents_root = self.root / 'agents'

        def refuses_with_empty_report(index):
            self.refuses()(index)
            member = read_json(self.runner.path('h1') / 'manifest.json')['members'][index]
            path = Path(self.c.install['terminal_data_root']) / 'MQL5/Files/GOATStudio/HoldupReports' / (member['alias'] + '.htm')
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(gzip.decompress(EMPTY_REPORT.read_bytes()))
        self.native_run = refuses_with_empty_report
        state = self.run_plan(self.plan(self.expect_spec()))
        item = state['members'][0]
        self.assertEqual(item['status'], 'completed')
        kept = read_json(read_json(item['result']['path'])['path'])['report']
        self.assertTrue(kept['names_nothing'])
        self.assertEqual(hashlib.sha256(Path(kept['copy_path']).read_bytes()).hexdigest(), kept['sha256'])
        Path(kept['copy_path']).write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'Retained hold-up init-refusal report changed'):
            self.runner.status('h1')

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_expected_refusal_that_runs_fails(self):
        self.runner.agents_root = self.root / 'agents'; self.runner.agents_root.mkdir()
        state = self.run_plan(self.plan(self.expect_spec()))        # MT5 writes its recorded report: the test ran
        item = state['members'][0]
        self.assertEqual((item['status'], item['result']), ('failed', None))
        self.assertIn('HOLDUP_EXPECT_INIT_REFUSAL: expected the EA to refuse at init (rule SESSION_FORMAT', item['error'])
        self.assertIn('but MT5 ran the test: its report names', item['error'])
        self.assertEqual(item['init_refusal']['proven'], False)
        self.assertEqual(self.runner.report('h1')['members'][0]['expect_init_refusal'], dict(rule='SESSION_FORMAT', proven=False))

    def unproven(self, native, status, reason, *, agents=True):
        """An expected refusal whose native run gives no proof of its own: no result, the reason named (fail closed)."""
        self.runner.agents_root = self.root / 'agents'
        if agents:
            self.runner.agents_root.mkdir(exist_ok=True)
        self.native_run = native
        item = self.run_plan(self.plan(self.expect_spec()))['members'][0]
        self.assertEqual((item['status'], item['result']), (status, None), item.get('error'))
        self.assertIn('HOLDUP_EXPECT_INIT_REFUSAL: expected the EA to refuse at init (rule SESSION_FORMAT', item['error'])
        self.assertIn(reason, item['error'])
        self.assertFalse(item['init_refusal']['proven'])

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_expected_refusal_whose_report_traded_fails(self):
        def alert_and_report(index):
            self.refuses()(index); self.mt5_writes_report(index)     # the alert, and a report with 128 trades
        self.unproven(alert_and_report, 'failed', 'but MT5 ran the test')

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_expected_refusal_by_another_rule_fails(self):
        self.unproven(self.refuses(alert='Initialization Failed: BRK_Start_Seq needs a breakout mode (BRK_Mode=BRK_NBar or BRK_PriorDay).'),
                      'missing_output', 'hold no line ending with its alert')

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_expected_refusal_beside_another_refusal_fails(self):
        self.unproven(self.refuses((self.EA_LINE, '2026.01.19 00:00:00   Alert: Initialization Failed: something else')),
                      'missing_output', 'show another init refusal')

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_expected_refusal_beside_a_trade_fails(self):
        self.unproven(self.refuses(('Trade', '2026.01.19 00:00:01   instant buy 0.10 SP500 at 5000.0')), 'missing_output', 'show a trade')

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_expected_refusal_without_agent_logs_fails(self):
        self.unproven(lambda index: None, 'missing_output', 'MT5 agent logs of the attempt could not be read', agents=False)

    # Codex P2 on GOAT-EA#367: the agent-log window is padded 5 s before each launch, so it can hold the previous test's
    # alert. Proof is per attempt: (1) only lines timestamped at or after this attempt's launch start; (2) never a line any
    # hold-up test already keeps as evidence, rebuilt from the kept files at every settle (Claude-Mac goatai#2943 7300691738).
    def two_expected(self):
        return self.plan(self.expect_spec(), self.expect_spec(window=dict(start='2026-02-02', end='2026-09-11')))

    def started(self, index, batch='h1'):
        return read_json(self.runner.path(batch) / 'state.json')['members'][index]['started_unix']

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_p2a_the_previous_tests_alert_never_proves_the_next(self):
        # Codex's scenario: two consecutive expected refusals; only the first writes its alert, the second writes no log and
        # no report. The second's padded window holds the first's alert; it must stay unproven.
        self.runner.agents_root = self.root / 'agents'
        self.native_run = lambda index: self.refuses()(index) if index == 0 else None
        first, second = self.run_plan(self.two_expected())['members']
        self.assertEqual(first['status'], 'completed')
        self.assertEqual((second['status'], second['result']), ('missing_output', None), second.get('error'))
        self.assertFalse(second['init_refusal']['proven'])
        self.assertIn('never proof', second['error'])
        kept = read_json(read_json(first['result']['path'])['path'])['matched']
        self.assertLess(second['started_unix'] - studio_fast_fail.WINDOW_PAD_SECONDS, kept[0]['unix'])   # it was in the window
        self.assertLess(kept[0]['unix'], second['started_unix'])                                          # before the launch

    def test_b57_p2b_each_test_proven_by_its_own_alert(self):
        self.runner.agents_root = self.root / 'agents'
        self.native_run = self.refuses()
        first, second = self.run_plan(self.two_expected())['members']
        self.assertEqual((first['status'], second['status']), ('completed', 'completed'))
        evidence = [read_json(read_json(m['result']['path'])['path']) for m in (first, second)]
        self.assertTrue(all(e['matched_count'] == 1 for e in evidence))
        self.assertNotEqual(evidence[0]['matched'][0]['time'], evidence[1]['matched'][0]['time'])
        for member, record in zip((first, second), evidence):
            self.assertGreaterEqual(record['matched'][0]['unix'], member['started_unix'])

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_p2c_an_alert_before_the_launch_is_not_proof(self):
        # The second test's alert is stamped after the first's, but before its own launch start: not this attempt's.
        self.runner.agents_root = self.root / 'agents'
        stamped = []

        def native(index):
            if index == 0:
                stamped.extend(self.refuses()(index))
                return
            first_alert = datetime.strptime(stamped[0]['day'] + ' ' + stamped[0]['time'], '%Y%m%d %H:%M:%S.%f').timestamp()
            at = (first_alert + self.started(1)) / 2
            self.assertTrue(first_alert < at < self.started(1))
            self.refuses(at=at)(index)
        self.native_run = native
        first, second = self.run_plan(self.two_expected())['members']
        self.assertEqual(first['status'], 'completed')
        self.assertEqual((second['status'], second['result']), ('missing_output', None), second.get('error'))
        self.assertIn('never proof', second['error'])

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_p2d_an_unparseable_timestamp_is_not_proof(self):
        self.runner.agents_root = self.root / 'agents'
        self.native_run = self.refuses(stamp='xx:yy:zz.000')
        item = self.run_plan(self.plan(self.expect_spec()))['members'][0]
        self.assertEqual((item['status'], item['result']), ('missing_output', None), item.get('error'))
        self.assertIn('hold no line ending with its alert', item['error'])

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_p2e_after_a_restart_a_kept_alert_never_proves_again(self):
        # Claude-Mac 7300691738: the first expected refusal settles and keeps its line; the controller restarts (a fresh
        # runner, nothing in memory) and the clock is stepped back, so the second launch is recorded BEFORE the kept line's
        # own timestamp (the time boundary cannot exclude it). The second run writes nothing: its window holds only the
        # first test's alert, which the kept record (read from disk, not memory) refuses as proof.
        self.runner.agents_root = self.root / 'agents'
        self.native_run = self.refuses()
        first = self.run_plan(self.plan(self.expect_spec()))['members'][0]
        self.assertEqual(first['status'], 'completed')
        line = read_json(read_json(first['result']['path'])['path'])['matched'][0]
        self.runner.slot.write_text(json.dumps(dict(read_json(self.runner.slot), status='released')))
        self.runner = HoldupRunner(self.c, process=self.process, clock=lambda: self.now, sleep=self.sleep, now=NOW)
        self.runner.agents_root = self.root / 'agents'
        self.process_state = dict(pid=10, executable='terminal64.exe', created_utc='monitor')
        self.now, self.auto, self.native_run = line['unix'] - 2, False, (lambda index: None)
        self.runner.prepare('h2', self.plan(self.expect_spec(window=dict(start='2026-02-02', end='2026-09-11'))))
        self.auto = True
        second = self.runner.start('h2', 60)['members'][0]
        self.assertLessEqual(second['started_unix'], line['unix'])
        self.assertEqual((second['status'], second['result']), ('missing_output', None), second.get('error'))
        self.assertIn('1 reused line(s)', second['error'])
        self.assertFalse(second['init_refusal']['proven'])

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_p2f_an_unreadable_kept_record_proves_nothing(self):
        self.runner.agents_root = self.root / 'agents'
        other = self.runner.base / 'earlier' / 'Hearlier_00001.init-refusal.json'
        other.parent.mkdir(parents=True); other.write_text('{"matched": "not a list"}', encoding='utf-8')
        self.native_run = self.refuses()
        item = self.run_plan(self.plan(self.expect_spec()))['members'][0]
        self.assertEqual((item['status'], item['result']), ('missing_output', None), item.get('error'))
        self.assertIn('the reuse of its alert cannot be ruled out', item['error'])

    @patch.object(studio_fast_fail, 'FAST_FAIL_SECONDS', 0)
    def test_b57_an_ordinary_test_that_refuses_still_fails(self):
        # The mirror refuses it at prepare, with or without expect_init_refusal=false, as today.
        for spec in (self.spec_for(self.refusing_set(), symbol='SP500', period='M1'),
                     self.spec_for(self.refusing_set(), symbol='SP500', period='M1', expect_init_refusal=False)):
            self.refused(self.plan(spec), r'EA_INIT_REFUSED: .*Rule SESSION_FORMAT')
        # A refusal the mirror cannot see (MT5 refuses natively and writes no report): an ordinary test is never settled by
        # the logs, so it ends missing_output, exactly as a test that wrote no report.
        self.runner.agents_root = self.root / 'agents'
        self.native_run = self.refuses()
        state = self.run_plan()
        item = state['members'][0]
        self.assertEqual((item['status'], item['result']), ('missing_output', None))
        self.assertIn("without writing this test's Strategy Tester report", item['error'])
        self.assertNotIn('init_refusal', item)
        self.assertNotIn('expect_init_refusal', self.runner.report('h1')['members'][0])

    def test_b57_expect_init_refusal_is_a_boolean_on_a_refusal_the_mirror_names(self):
        for bad in ('true', 'yes', 1, 0, None, [], {}, 'SESSION_FORMAT'):
            with self.subTest(value=bad):
                self.refused(self.plan(self.expect_spec(expect_init_refusal=bad)),
                             'HOLDUP_EXPECT_INIT_REFUSAL: Test 1: expect_init_refusal must be true or false')
        # true on a SET the mirror accepts: nothing can be expected of it.
        self.refused(self.plan(self.spec_for(expect_init_refusal=True)), 'HOLDUP_EXPECT_INIT_REFUSAL: Test 1: expect_init_refusal is true, '
                     "but the controller's init mirror")
        # Every other check still applies to an expected refusal: only the init mirror is asked separately.
        self.refused(self.plan(self.expect_spec(self.refusing_set('batch.set', Mode_Operation='0'))), 'standard operation mode')
        self.refused(self.plan(self.expect_spec(self.refusing_set('risky.set', Max_Seq_Trades='1'))), 'RISK_PER_SEQUENCE_NEEDS_TWO_TRADES')
        self.refused(self.plan(self.expect_spec(self.refusing_set('bias.set', Mode_Bias='0'))), 'HOLDUP_AI_BIAS_ON')
        # false is an ordinary test, true an expected one; the plan names both kinds.
        result = self.runner.validate(self.plan(self.spec_for(expect_init_refusal=False), self.expect_spec()))
        self.assertNotIn('expect_init_refusal', result['tests'][0])
        self.assertEqual(result['tests'][1]['expect_init_refusal']['rule'], 'SESSION_FORMAT')
        self.assertFalse(self.starts or self.closes)

    # ---- relation and the ledger mapping ------------------------------------------------------------
    def test_relation_and_evidence_mapping(self):
        from datetime import date
        exposure = dict(start=date(2025, 1, 6), end=date(2026, 1, 17))
        self.assertEqual(relation_of(date(2026, 1, 19), date(2026, 9, 11), exposure), 'after_selection')
        self.assertEqual(relation_of(date(2024, 1, 1), date(2025, 1, 6), exposure), 'before_selection')
        self.assertEqual(relation_of(date(2025, 12, 1), date(2026, 3, 1), exposure), 'overlaps_selection')
        self.assertEqual(relation_of(date(2026, 1, 19), date(2026, 9, 11), None), 'unknown')
        roles = {r: evidence_hint(r, quality=100.0, model=1)[0] for r in ('after_selection', 'before_selection', 'overlaps_selection', 'unknown')}
        self.assertEqual({r: (h['role'], h['level'], h['contamination']['status']) for r, h in roles.items()},
                         dict(after_selection=('catch-up', 'L3', 'clean'), before_selection=('back-oos', 'L2', 'clean'),
                              overlaps_selection=('in-sample', 'L0', 'contaminated'), unknown=('back-oos', 'L2', 'unknown')))
        self.assertEqual(roles['unknown']['drawdown_sampling'], '1m-events')
        self.assertIn('treated exactly like contaminated', roles['unknown']['scorer_rule'])
        self.assertEqual(evidence_hint('after_selection', quality=None, model=4)[0], None)

    def test_a_seed_promotion_names_symbol_period_and_selection_window(self):
        folder = self.root / 'seeds/s1/promoted/S1/abc'
        fixed = self.write_set('fixed.set', folder=folder)
        receipt = dict(fixed_set=dict(path=str(fixed), sha256=hashlib.sha256(fixed.read_bytes()).hexdigest()),
                       seed_window=dict(symbol='SP500', period='M1', from_date='2025.01.01', to_date='2026.03.01'))
        (folder / 'promotion.json').write_text(json.dumps(receipt), encoding='utf-8')
        result = self.runner.validate(self.plan(self.spec_for(fixed)))
        self.assertEqual((result['tests'][0]['named_by'], result['tests'][0]['relation']), (['seed promotion'], 'overlaps_selection'))
        receipt['fixed_set']['sha256'] = '0' * 64                  # a receipt for other bytes is ignored
        (folder / 'promotion.json').write_text(json.dumps(receipt), encoding='utf-8')
        with self.assertRaisesRegex(ValueError, 'does not name its symbol and period'):
            self.runner.validate(self.plan(self.spec_for(fixed)))
        unknown = self.runner.validate(self.plan(self.spec_for(fixed, symbol='SP500', period='M1')))
        self.assertEqual(unknown['tests'][0]['relation'], 'unknown')

    # ---- trial journal and research queue ------------------------------------------------------------
    def test_every_dispatched_test_is_a_peek_and_the_queue_shows_prove(self):
        overlap = self.spec_for(window=dict(start='2025-12-01', end='2026-09-11'))
        self.run_plan(self.plan(self.spec_for(), overlap))
        install = dict(self.c.install, controller_state_root=str(self.c.root))
        entries = journal(self.c.root, install)['entries']
        holdups = [e for e in entries if e['kind'] == 'single-pass']
        self.assertEqual(len(holdups), 2)
        self.assertTrue(all(e['dispatched'] and e['counts_as_peek'] for e in holdups))
        self.assertEqual([e['windows'][0]['role'] for e in holdups], ['catch-up', 'back-oos'])
        self.assertEqual([e['windows'][0]['relation'] for e in holdups], ['after_selection', 'overlaps_selection'])
        queue = research_queue(root=self.c.root, install=install, session=dict(self.c.session), now=self.now, jobs=[])
        row = next(r for r in queue['rows'] if r['batch_id'] == 'h1')
        self.assertEqual((row['kind'], row['stage'], row['state'], row['profitable']), ('holdup', 'prove', 'finished', 0))

    def test_a_never_dispatched_test_is_not_a_peek(self):
        self.runner.prepare('h1', self.plan())
        install = dict(self.c.install, controller_state_root=str(self.c.root))
        entry = [e for e in journal(self.c.root, install)['entries'] if e['kind'] == 'single-pass'][0]
        self.assertEqual((entry['dispatched'], entry['counts_as_peek'], entry['outcome']), (False, False, 'not-dispatched'))

    # ---- GOAT-EA#340: the EA's sequence capture in a hold-up test ------------------------------------------------
    # A capture test runs the EA's own capture over the hold-up window, with a catch-up capture's inputs. Its native run:
    # MT5's report lists the inputs the config set (a datetime printed as epoch seconds); the EA writes its native capture
    # (GOATSequencePending\<id>\run.csv) and its unit (SET, CSV, .goatseq with deals.csv) into Common Files\TEMP\SQ\<token>,
    # laid out as test_studio_catchup_verdict.make_unit lays out a catch-up unit.
    AFTER_ALL = dict(BOOS='after', SAMPLE='after', FWD='after', FOOS='after')
    UNIT_DEALS = len(trading(date(2026, 1, 19), date(2026, 9, 10), 1, 2.0))

    def capture_spec(self, path=None, **change):
        return self.spec_for(path, **dict(dict(capture=True), **change))

    def member(self, index=0):
        return read_json(self.runner.path('h1') / 'manifest.json')['members'][index]

    def common(self, *parts):
        return Path(self.c.install['common_files_root']).joinpath(*parts)

    def report_path(self, member):
        return Path(self.c.install['terminal_data_root']) / 'MQL5/Files/GOATStudio/HoldupReports' / (member['alias'] + '.htm')

    def capture_report(self, member, printed=None, desc=None):
        """MT5's report of a capture test: EA_Desc as the config set it (or ``desc(member)``) and the capture inputs after
        it, as MT5 prints them; ``printed`` overrides a printed value, and None leaves its row out."""
        inputs = member['capture']['inputs']
        epoch = lambda day: str(int(datetime.strptime(day, '%Y.%m.%d').replace(tzinfo=timezone.utc).timestamp()))
        rows = dict(Sequence_Export_Enabled='true', Sequence_Export_Id=inputs['Sequence_Export_Id'],
                    Sequence_Export_Start=epoch(inputs['Sequence_Export_Start']), Sequence_Export_End=epoch(inputs['Sequence_Export_End']),
                    Sequence_Export_Model='4')
        if 'Sequence_Export_Account_Rows' in inputs:     # B58: a capture without account rows ran its false
            rows['Sequence_Export_Account_Rows'] = inputs['Sequence_Export_Account_Rows']
        if 'Sequence_Export_Marks_Seconds' in inputs:    # B60: a capture with hourly marks ran its 3600
            rows['Sequence_Export_Marks_Seconds'] = inputs['Sequence_Export_Marks_Seconds']
        if 'Sequence_Export_Event_Rows' in inputs:       # B61: a capture with live event rows ran its live
            rows['Sequence_Export_Event_Rows'] = inputs['Sequence_Export_Event_Rows']
        rows.update(printed or {})
        text = fixture_text()
        original = [line for line in text.splitlines() if '<b>EA_Desc=' in line][0]
        cell = original.split('<b>EA_Desc=')[0] + '<b>EA_Desc=' + (desc(member) if desc else inputs['EA_Desc']) + '</b></td>'
        row = ('\r\n   </tr>\r\n   <tr align="right">\r\n      <td nowrap colspan="3"></td>\r\n'
               '      <td nowrap colspan="10" align="left"><b>%s=%s</b></td>')
        text = text.replace(original, cell + ''.join(row % (name, value) for name, value in rows.items() if value is not None))
        if self.quality is not None:
            text = text.replace('<b>100% real ticks</b>', '<b>%s</b>' % self.quality)
        path = self.report_path(member)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b'\xff\xfe' + text.replace('<b>Mode_Operation=0</b>', '<b>Mode_Operation=9</b>').encode('utf-16-le'))

    def ea_unit(self, member, **change):
        """The EA's unit of this capture test in its attempt folder: the frozen values, the test window, its capture id."""
        capture = member['capture']
        unit = dict(rows=daily(date(2026, 1, 19), date(2026, 9, 10), 100000, 5), deals=trading(date(2026, 1, 19), date(2026, 9, 10), 1, 2.0),
                    alias=member['alias'], symbol='SP500', period='M1', start=date(2026, 1, 19), requested_to=date(2026, 9, 11),
                    values={name: value for name, value in member['values'].items() if name != 'EA_Desc'},
                    run_id=capture['capture_id'], initial=100000)
        unit.update(change)
        return make_unit(self.common('TEMP', 'SQ', capture['attempt_token']), **unit)

    def captures(self, *, printed=None, desc=None, run_csv=True, unit=True, after=None, **change):
        """A native run of a capture test: MT5's report, the native capture's run.csv, the EA's unit (``unit=False``: none),
        then ``after(member, unit)``."""
        def native(index):
            member = self.member(index)
            self.capture_report(member, printed, desc)
            if run_csv:
                pending = self.common('GOATSequencePending', member['capture']['capture_id'])
                pending.mkdir(parents=True, exist_ok=True)
                (pending / 'run.csv').write_text('key,value\nrun_id,%s\n' % member['capture']['capture_id'], encoding='utf-8')
            path = self.ea_unit(member, **change) if unit else None
            if after:
                after(member, path)
        return native

    def test_340_prepare_sets_the_capture_inputs_in_the_startup_config_only(self):
        original = self.source.read_bytes()
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        member = self.member()
        capture = member['capture']
        self.assertRegex(capture['capture_id'], r'^holdup-[0-9a-f]{16}-00001$')
        self.assertEqual(capture['attempt_token'], studio_catchup.attempt_token(capture['capture_id']))
        self.assertEqual(capture['window_labels'], self.AFTER_ALL)
        # The frozen .set is a plain test's (EA_Desc=<alias>, no export metadata), and so are the member's values.
        frozen = Path(member['set_path']).read_bytes().decode('utf-16')
        self.assertEqual(frozen.replace('EA_Desc=' + member['alias'], 'EA_Desc=' + self.values['EA_Desc']), original.decode('utf-16'))
        self.assertEqual(member['values']['EA_Desc'], member['alias'])
        config = Path(member['config_path']).read_bytes().decode('utf-16')
        inputs = config.split('[TesterInputs]\r\n')[1]
        for line in ('EA_Desc=%s@{mode=EXPORT}' % member['alias'], 'Sequence_Export_Enabled=true', 'Sequence_Export_Id=' + capture['capture_id'],
                     'Sequence_Export_Start=2026.01.19', 'Sequence_Export_End=2026.09.11', 'Sequence_Export_Model=4'):
            self.assertIn('\r\n' + line + '\r\n', '\r\n' + inputs)
        self.assertNotIn('Sequence_Export_Enabled=false', inputs)
        self.assertIn('\r\nModel=4\r\n', config)
        # The snapshot is kept create-only beside the frozen SET; Common Files is untouched until the launch.
        staged = Path(capture['source_inputs_path'])
        self.assertEqual((staged.parent, staged.read_bytes()), (self.runner.path('h1'), original))
        self.assertEqual((capture['source_inputs_origin'], capture['source_inputs_sha256']), ('original_set', hashlib.sha256(original).hexdigest()))
        self.assertFalse(self.common('GOATSequencePending').exists() or self.common('TEMP').exists())
        self.assertFalse(self.starts or self.closes)
        # A plain test of the same SET and window is another test; only the capture member carries the key.
        preview = self.runner.validate(self.plan(self.spec_for(), self.capture_spec()))['tests']
        self.assertNotIn('capture', preview[0])
        self.assertEqual((preview[1]['capture']['window_labels'], preview[1]['capture']['source_inputs_origin']), (self.AFTER_ALL, 'original_set'))

    def test_340_capture_false_is_a_plain_test_with_a_plain_identity(self):
        self.runner.prepare('h1', self.plan(self.spec_for()))
        self.runner.prepare('h2', self.plan(self.spec_for(capture=False)))
        plain, same = self.member(), read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertEqual(plain['member_id'], same['member_id'])
        self.assertNotIn('capture', plain); self.assertNotIn('capture', same)
        self.assertNotIn('Sequence_Export_Enabled=true', Path(same['config_path']).read_bytes().decode('utf-16'))
        self.refused(self.plan(self.spec_for(), self.spec_for(capture=False)), 'repeats another test')

    def test_340_refusals_happen_before_any_file(self):
        for bad in ('true', 'yes', 1, 0, None, [], {}):
            with self.subTest(value=bad):
                self.refused(self.plan(self.capture_spec(capture=bad)), 'HOLDUP_CAPTURE: Test 1: capture must be true or false')
        self.refused(self.plan(self.capture_spec(expect_init_refusal=True)), 'a test expected to refuse at init never trades')
        self.refused(self.plan(self.capture_spec(tester=dict(Model=1, ExecutionMode=0, Deposit=100000, Currency='USD', Leverage='1:100'))),
                     r'runs only on real ticks \(Model 4\).*asks Model 1')
        plain = self.write_set('plain.set')
        self.refused(self.plan(self.capture_spec(plain, symbol='SP500', period='M1')), "needs the SET's own SAMPLE and FWD windows.*names none")
        sample_only = self.write_set('GOAT V1.47 SP500,M1_Trds=12_Prf=10_DD=5_PF=1.10_SR=1.00_ARF=0.1.set',
                                     header=['; SAMPLE: 2025.03.31-2025.09.26 Days=125 Trades=80 PL=900'])
        self.refused(self.plan(self.capture_spec(sample_only)), 'this SET names SAMPLE$')
        self.refused(self.plan(self.capture_spec(window=dict(start='2025-06-02', end='2025-07-01'))),
                     r"the window \[2025-06-02, 2025-07-01\) overlaps the SET's SAMPLE 2025-03-31\.\.2025-09-26, the weeks it was fitted on")
        self.refused(self.plan(self.capture_spec(window=dict(start='2025-10-06', end='2025-11-03'))), "overlaps the SET's FWD 2025-09-29")
        self.refused(self.plan(self.capture_spec(window=dict(start='2025-09-01', end='2025-11-03'))), r'SAMPLE \S+ and FWD \S+, the weeks')
        with patch.object(studio_catchup, 'MAX_PATH', 40):
            self.refused(self.plan(self.capture_spec()), 'would pass the 40-character limit')
        self.assertFalse(self.common('GOATSequencePending').exists() or self.starts or self.closes)

    def test_340_boos_and_foos_may_be_overlapped_and_every_window_is_labelled(self):
        tests = [self.capture_spec(window=dict(start='2025-01-13', end='2025-02-10')),
                 self.capture_spec(window=dict(start='2026-01-05', end='2026-02-02')),
                 self.capture_spec(window=dict(start='2024-07-01', end='2024-12-02'))]       # the backcast's side: before BOOS
        previews = self.runner.validate(self.plan(*tests))['tests']
        self.assertEqual([p['capture']['window_labels'] for p in previews], [
            dict(BOOS='overlaps', SAMPLE='before', FWD='before', FOOS='before'),
            dict(BOOS='after', SAMPLE='after', FWD='after', FOOS='overlaps'),
            dict(BOOS='before', SAMPLE='before', FWD='before', FOOS='before')])
        self.assertEqual([p['relation'] for p in previews], ['overlaps_selection', 'overlaps_selection', 'before_selection'])

    def test_340_the_snapshot_is_the_exports_own_when_it_has_one(self):
        package = self.source.with_name(self.source.name[:-4] + '.goatseq')
        package.mkdir()
        (package / 'source-inputs.set').write_bytes(b'Grid_Size=-4\n')
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        capture = self.member()['capture']
        self.assertEqual((capture['source_inputs_origin'], Path(capture['source_inputs_path']).read_bytes()), ('capture', b'Grid_Size=-4\n'))
        with patch('studio_holdup.MAX_SNAPSHOT', 4):          # not a snapshot the catch-up would read: the SET's bytes instead
            preview = self.runner.validate(self.plan(self.capture_spec()))['tests'][0]
        self.assertEqual(preview['capture']['source_inputs_origin'], 'original_set')

    def test_340_a_capture_test_keeps_the_eas_unit_with_its_sequence_ids(self):
        self.native_run = self.captures()
        state = self.run_plan(self.plan(self.capture_spec()))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        member, item = self.member(), state['members'][0]
        capture, root = member['capture'], self.runner.path('h1')
        # Staged before the launch, create-only: the inputs snapshot GoatTraceInit refuses to run without.
        self.assertEqual(self.common('GOATSequencePending', capture['capture_id'], 'source-inputs.set').read_bytes(), self.source.read_bytes())
        result = read_json(item['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 5)     # the frozen values and the five capture inputs
        kept = result['capture']
        self.assertEqual((kept['capture_id'], Path(kept['folder'])), (capture['capture_id'], root / member['alias']))
        self.assertEqual((kept['deal_rows'], kept['sequence_count'], kept['status']),
                         (self.UNIT_DEALS, 1, 'complete-awaiting-import-verification'))
        self.assertEqual((kept['window_labels'], kept['requested']), (self.AFTER_ALL, dict(start='2026-01-19', end='2026-09-11')))
        self.assertEqual((kept['source_inputs_origin'], kept['history_quality_pct'], kept['history_quality_full']), ('original_set', 100.0, True))
        self.assertGreater(kept['inputs_compared'], len(self.values))
        for field in ('set', 'manifest', 'deals'):
            path = Path(kept[field + '_path'])
            self.assertTrue(str(path).startswith(str(root / member['alias']) + '\\') or str(path).startswith(str(root / member['alias']) + '/'))
            self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), kept[field + '_sha256'])
        self.assertEqual(list(self.common('TEMP', 'SQ', capture['attempt_token']).glob('*.set')), [])     # moved, not copied
        self.assertEqual(result['summary']['capture']['capture_id'], capture['capture_id'])
        self.assertIn('Sequence capture %s: %d deal row(s) in 1 sequence(s).' % (capture['capture_id'], self.UNIT_DEALS),
                      result['summary']['plain'])
        self.assertNotIn('account_rows', kept); self.assertNotIn('account_rows', result['summary']['capture'])   # B58: unchanged
        self.assertEqual((result['metrics']['net'], result['relation']['relation']), (-880.37, 'after_selection'))   # the test is unchanged
        self.assertEqual(self.runner.report('h1')['members'][0]['status'], 'completed')
        # Checked on every read, like the deal list: a changed capture file is refused.
        deals = Path(kept['deals_path'])
        deals.write_bytes(deals.read_bytes() + b'\n')
        with self.assertRaisesRegex(ValueError, r'Retained hold-up capture changed: %s \(deals\)' % member['alias']):
            self.runner.status('h1')

    def test_340_below_full_history_quality_is_stated(self):
        self.quality = '97% real ticks'
        self.native_run = self.captures()
        result = read_json(self.run_plan(self.plan(self.capture_spec()))['members'][0]['result']['path'])
        self.assertEqual((result['capture']['history_quality_pct'], result['capture']['history_quality_full']), (97.0, False))
        self.assertIn('MT5 history quality was 97% real ticks, below 100% real ticks', result['summary']['plain'])

    def failed_capture(self, native, pattern, *, moved=False, spec=None):
        """The test fails closed with ``pattern``: no result, no report copy or deal list, the unit moved only if ``moved``."""
        self.native_run = native
        state = self.run_plan(self.plan(spec or self.capture_spec()))
        item, member = state['members'][0], self.member()
        self.assertEqual((item['status'], item['result'], len(self.starts)), ('failed', None, 1))
        self.assertRegex(item['error'], pattern)
        root = self.runner.path('h1')
        for suffix in ('.result.json', '.report.htm', '.deals.json'):
            self.assertFalse((root / (member['alias'] + suffix)).exists(), suffix)
        self.assertEqual((root / member['alias']).exists(), moved)
        return member

    def test_340_no_unit_fails_closed(self):
        self.failed_capture(self.captures(unit=False), r'HOLDUP_CAPTURE: expected exactly one sequence unit from the capture pass .*found 0')

    def test_340_two_units_fail_closed(self):
        second = lambda member, path: self.ea_unit(member, name_metrics='Trds=7_Prf=1_DD=1_PF=1.1_SR=1_ARF=0.1')
        self.failed_capture(self.captures(after=second), 'found 2')

    def test_340_a_unit_of_another_attempt_fails_closed(self):
        self.failed_capture(self.captures(run_id='holdup-0000000000000000-00001'), 'the sequence capture is missing or belongs to another attempt')

    def test_340_a_unit_of_another_test_fails_closed(self):
        self.failed_capture(self.captures(alias='Hffffffffffffffff_00001'), 'the sequence unit names SP500 M1 Hffffffffffffffff_00001, not this test')

    def test_340_a_capture_of_another_window_fails_closed(self):
        self.failed_capture(self.captures(requested_to=date(2026, 9, 4)), 'the capture window differs from the frozen test window')

    def test_340_an_incomplete_capture_fails_closed(self):
        self.failed_capture(self.captures(complete=False), r'the capture is not complete \(incomplete: 2000000 row resource limit exceeded\)')

    def test_340_a_capture_that_ran_other_inputs_fails_closed(self):
        values = {name: value for name, value in self.values.items() if name != 'EA_Desc'}
        self.failed_capture(self.captures(values=dict(values, Grid_Size='-6')), 'the capture did not run the inputs its config set: '
                            'the EA ran other values than the config set: Grid_Size set -4, EA ran -6')

    def test_340_deal_rows_without_sequence_ids_fail_closed_before_the_move(self):
        def strip(member, unit):
            deals = unit.with_name(unit.name[:-4] + '.goatseq') / 'deals.csv'
            deals.write_text(deals.read_text(encoding='utf-8').replace('sequence_id', 'seq').replace('sequence_direction', 'side'), encoding='utf-8')
        self.failed_capture(self.captures(after=strip), 'the capture deals.csv has no sequence_id or sequence_direction column')

    def test_340_a_report_off_the_capture_inputs_fails_closed(self):
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Enabled='false')),
                            'MT5 ran different inputs than the frozen SET: Sequence_Export_Enabled frozen true, ran false')

    def test_340_a_report_one_day_off_the_window_fails_closed(self):
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Start='1768867200')),
                            'Sequence_Export_Start frozen 2026.01.19, ran 1768867200')

    def test_340_a_report_without_the_capture_inputs_fails_closed(self):
        names = ('Sequence_Export_Enabled', 'Sequence_Export_End', 'Sequence_Export_Id', 'Sequence_Export_Model', 'Sequence_Export_Start')
        self.failed_capture(self.captures(printed=dict.fromkeys(names)), 'the report does not list frozen input\\(s\\) ' + ', '.join(names))

    def test_340_a_report_of_a_plain_run_fails_closed(self):
        self.failed_capture(self.captures(desc=lambda member: member['alias']),
                            r'EA_Desc frozen H[0-9a-f]{16}_00001@\{mode=EXPORT\}, ran H[0-9a-f]{16}_00001')

    def test_340_an_interrupted_collection_reads_the_moved_unit_where_it_lies(self):
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        spec = self.member()
        self.capture_report(spec)
        self.ea_unit(spec)
        report = tr.read_report(self.report_path(spec))
        first = self.runner._collect_capture(spec, report, self.runner.path('h1'))
        self.assertEqual(self.runner._collect_capture(spec, report, self.runner.path('h1')), first)
        self.ea_unit(spec)                            # a unit in TEMP beside a moved one: refused, never merged
        with self.assertRaisesRegex(ValueError, 'evidence folder already exists'):
            self.runner._collect_capture(spec, report, self.runner.path('h1'))

    def test_340_staging_is_create_only_and_a_capture_id_never_runs_twice(self):
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        spec, root = self.member(), self.runner.path('h1')
        capture = spec['capture']
        pending = self.common('GOATSequencePending', capture['capture_id'])
        self.runner._stage_capture(spec)
        self.assertEqual((pending / 'source-inputs.set').read_bytes(), self.source.read_bytes())
        self.runner._stage_capture(spec)                                  # the same bytes again (a re-run's start): accepted
        self.assertEqual((self.runner._retry_blocked(spec), self.runner._stray_output(root, spec)), (None, []))
        (pending / 'source-inputs.set').write_bytes(b'other')
        with self.assertRaisesRegex(ValueError, 'already holds different inputs'):
            self.runner._stage_capture(spec)
        (pending / 'source-inputs.set').write_bytes(self.source.read_bytes())
        (pending / 'run.csv').write_text('capture', encoding='utf-8')
        with self.assertRaisesRegex(ValueError, 'already holds a native capture; a capture id is never re-run'):
            self.runner._stage_capture(spec)
        self.assertIn('a re-run under the same capture id is refused', self.runner._retry_blocked(spec))
        unit = self.ea_unit(spec)
        self.assertEqual(sorted(self.runner._stray_output(root, spec)), sorted([str(pending / 'run.csv'), str(unit)]))
        Path(capture['source_inputs_path']).write_bytes(b'edited')
        with self.assertRaisesRegex(ValueError, 'the frozen capture inputs changed since prepare'):
            self.runner._stage_capture(spec)

    def test_340_a_fast_fail_after_the_ea_wrote_its_capture_is_not_re_run(self):
        # As a catch-up capture (Codex P2 on GOAT-EA#363), at the real 30 s window: GoatTraceInit wrote run.csv, then MT5
        # closed with no report. A re-run under the same capture id is refused, so the test ends missing_output.
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        self.runner.start('h1', 1)
        run = self.common('GOATSequencePending', self.member()['capture']['capture_id'], 'run.csv')
        self.assertTrue(run.with_name('source-inputs.set').is_file())          # staged before the launch
        run.write_text('capture', encoding='utf-8')
        self.process_state = None
        item = self.runner.status('h1')['members'][0]
        self.assertEqual((item['status'], item['attempts'], len(self.starts)), ('missing_output', 1, 1))
        self.assertNotIn('fast_fail', item)
        self.assertIn('a re-run under the same capture id is refused, so it is not re-run', item['error'])

    def test_340_a_fast_fail_before_the_ea_started_is_re_run_once(self):
        # No native capture: MT5 closed before the EA's init, so the capture id is unused and the one re-run may take it.
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        self.runner.start('h1', 1)
        self.process_state = None
        item = self.runner.status('h1')['members'][0]
        self.assertEqual((item['status'], item['attempts']), ('pending', 1))
        self.assertIn('fast_fail', item)

    # ---- B58: a capture without account rows (goatai loser-backcast prereg section 8, storage item 6) ---------------------
    # capture_account_rows false sets Sequence_Export_Account_Rows=false for that test only. The EA (B58 on) then writes
    # account.csv's header alone and says so in completion.csv and manifest.json, as test_studio_catchup_verdict's
    # omit_account_rows lays it out; deals.csv and marks.csv are the default capture's.
    B58 = 'V1.49-BETA17-58'
    UNIT_ROWS = len(daily(date(2026, 1, 19), date(2026, 9, 10), 100000, 5))     # the account rows of ea_unit's capture
    OFF_GATE = (r'capture_account_rows false needs an EA that declares Sequence_Export_Account_Rows \(build B58 or later\); '
                'the installed EA is ')

    def pin_build(self, build):
        """The installed EA binary is pinned as ``build`` for this test (studio_installed_build.PINNED_BUILDS, patched)."""
        import studio_installed_build
        pinned = patch.dict(studio_installed_build.PINNED_BUILDS, {self.c.install['ea_sha256']: build})
        pinned.start(); self.addCleanup(pinned.stop)

    def config_inputs(self, member):
        return '\r\n' + Path(member['config_path']).read_bytes().decode('utf-16').split('[TesterInputs]\r\n')[1]

    def test_b58_prepare_sets_the_input_false_for_that_test_only(self):
        self.pin_build(self.B58)
        original = self.source.read_bytes()
        both = self.plan(self.capture_spec(), self.capture_spec(capture_account_rows=False))
        self.runner.prepare('h1', both)
        self.runner.prepare('h2', self.plan(self.spec_for()))
        default, off = self.member(0), self.member(1)
        plain = read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertNotEqual(default['member_id'], off['member_id'])          # its own test beside the default capture
        self.assertEqual((off['capture']['inputs']['Sequence_Export_Account_Rows'], off['capture']['account_rows']), ('false', 'omitted'))
        self.assertNotIn('Sequence_Export_Account_Rows', default['capture']['inputs'])
        self.assertNotIn('account_rows', default['capture'])
        # The startup config is the only place it is set: false for that test, the default's pin (true) for every other run.
        for member, value in ((default, 'true'), (off, 'false'), (plain, 'true')):
            with self.subTest(alias=member['alias']):
                inputs = self.config_inputs(member)
                self.assertEqual(inputs.count('\r\nSequence_Export_Account_Rows='), 1)
                self.assertIn('\r\nSequence_Export_Account_Rows=%s\r\n' % value, inputs)
                frozen = Path(member['set_path']).read_bytes().decode('utf-16')
                self.assertEqual(frozen.replace('EA_Desc=' + member['alias'], 'EA_Desc=' + self.values['EA_Desc']), original.decode('utf-16'))
        preview = self.runner.validate(both)['tests']
        self.assertNotIn('account_rows', preview[0]['capture'])
        self.assertEqual(preview[1]['capture']['account_rows'], 'omitted')
        self.assertFalse(self.starts or self.closes or self.common('GOATSequencePending').exists())

    def test_b58_capture_account_rows_true_is_the_default_capture(self):
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        self.runner.prepare('h2', self.plan(self.capture_spec(capture_account_rows=True)))     # needs no build: any EA
        default, same = self.member(), read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertEqual(default['member_id'], same['member_id'])
        self.assertEqual((sorted(default['capture']), sorted(default['capture']['inputs'])),
                         (sorted(same['capture']), sorted(same['capture']['inputs'])))
        self.assertNotIn('account_rows', same['capture'])
        self.refused(self.plan(self.capture_spec(), self.capture_spec(capture_account_rows=True)), 'repeats another test')

    def test_b58_refusals_happen_before_any_file(self):
        self.pin_build(self.B58)
        for bad in ('false', 'true', 0, 1, None, [], {}):
            with self.subTest(value=bad):
                self.refused(self.plan(self.capture_spec(capture_account_rows=bad)),
                             'HOLDUP_CAPTURE: Test 1: capture_account_rows must be true or false, not ')
        for spec in (self.spec_for(capture_account_rows=False), self.spec_for(capture=False, capture_account_rows=False),
                     self.spec_for(capture_account_rows=True), self.spec_for(capture=False, capture_account_rows=True)):
            with self.subTest(spec={key: spec[key] for key in spec if key.startswith('capture')}):
                self.refused(self.plan(spec), r'HOLDUP_CAPTURE: Test 1: capture_account_rows applies only to a capture test \(capture: true\)')
        self.refused(self.plan(self.capture_spec(capture_account_row=False)),
                     r'^Test 1 requires .*capture, capture_account_rows, chart_headless, capture_marks_seconds, capture_event_rows\)$')   # B60: its key last
        self.assertFalse(self.common('GOATSequencePending').exists() or self.starts or self.closes)

    def test_b58_an_ea_that_does_not_declare_the_input_is_refused_at_prepare(self):
        off = self.plan(self.capture_spec(capture_account_rows=False))
        self.assertTrue(self.runner.validate(self.plan(self.capture_spec()))['valid'])      # a default capture never asks
        self.refused(off, 'HOLDUP_CAPTURE: Test 1: ' + self.OFF_GATE + 'not a pinned GOAT build, so its inputs are not known$')
        for build, accepted in (('V1.49-BETA17-57', False), (self.B58, True), ('V1.49-BETA17-59', True), ('V1.49-BETA17-5', False)):
            with self.subTest(build=build):
                self.pin_build(build)
                if accepted:
                    self.assertEqual(self.runner.validate(off)['tests'][0]['capture']['account_rows'], 'omitted')
                else:
                    self.refused(off, self.OFF_GATE + build + '$')

    def test_b58_a_prepared_test_never_starts_after_the_ea_stops_declaring_the_input(self):
        import studio_installed_build
        self.pin_build(self.B58)
        self.runner.prepare('h1', self.plan(self.capture_spec(capture_account_rows=False)))
        studio_installed_build.PINNED_BUILDS[self.c.install['ea_sha256']] = 'V1.49-BETA17-57'      # rolled back since prepare
        with self.assertRaisesRegex(ValueError, r'^HOLDUP_CAPTURE: H[0-9a-f]{16}_00001: ' + self.OFF_GATE
                                    + 'V1.49-BETA17-57; nothing was started$'):
            self.runner.start('h1', 60)
        self.assertFalse(self.starts or self.common('GOATSequencePending').exists())

    # Second reader P1-1 on GOAT-EA#387: the Sequence_Export_Account_Rows pin is the first one added since the pins shipped,
    # so every package prepared before this controller lacks it. Where the installed EA does not declare the input (a
    # pinned build before B58) nothing can be inherited and the package keeps running; from B58 on, and wherever the
    # installed build cannot be stated, it is refused as before (fail closed). B58 headless: Chart_Headless is pinned from the
    # same build under the same rule, so a package from 27cc1f0 lacks both and is refused naming both.
    B58_PINS = ['Chart_Headless', 'Sequence_Export_Account_Rows']     # sorted, as unpinned_inputs lists them
    BASE_BUILDS = ((None, False), ('V1.49-BETA17-54', True), ('V1.49-BETA17-56', True), ('V1.49-BETA17-57', True),
                   (B58, False), ('V1.49-BETA17-59', False))      # (installed build, a package prepared by 27cc1f0 runs)

    def base_and_head_configs(self, dropped=None):
        """A member startup config as 27cc1f0 (the controller before this one) and as this head write it. 27cc1f0's
        RUNTIME_INPUT_DEFAULTS is this table less its two B58 entries (B58_PINS), so its pinned_tester_inputs is
        this one's under that table (checked against the 27cc1f0 blob itself, b69b6266, in the PR's fix notes).
        B60: ``dropped`` (default B58_PINS) names the entries the base lacks. The B58 tests keep B60's pin in their base,
        so they read the B58 rule alone; the B60 tests drop only B60's pin (6b49b6a) or every later pin (27cc1f0 itself)."""
        dropped = self.B58_PINS if dropped is None else dropped
        with patch.dict(tr.RUNTIME_INPUT_DEFAULTS):
            for name in dropped:
                del tr.RUNTIME_INPUT_DEFAULTS[name]
            base = tr.pinned_tester_inputs(self.values, self.c.schema)
        head = tr.pinned_tester_inputs(self.values, self.c.schema)
        self.assertEqual([item for item in head.items() if item[0] not in dropped], list(base.items()))
        configs = {}
        for name, inputs in (('base', base), ('head', head)):
            configs[name] = self.root / (name + '.ini')
            configs[name].write_bytes(('[Tester]\r\nOptimization=0\r\nModel=4\r\n[TesterInputs]\r\n'
                                       + ''.join('%s=%s\r\n' % item for item in inputs.items())).encode('utf-16'))
        return configs

    def test_b58_a_package_prepared_before_the_pin_is_refused_only_where_the_ea_declares_the_input(self):
        """Each runner's own check, run before a start, a resume and every member launch (_verify_prepared): a config the
        head writes passes on every build; one 27cc1f0 wrote passes on B54, B56 and B57 and is refused, naming only the
        B58 pins, on B58, B59 and an EA whose build is not known."""
        from studio_refusal import Refusal
        from studio_seed import SeedRunner
        configs = self.base_and_head_configs()
        for build, base_runs in self.BASE_BUILDS:
            if build:
                self.pin_build(build)
            for cls, prefix in ((SeedRunner, 'seed'), (studio_catchup.CatchupRunner, 'catchup'), (HoldupRunner, 'holdup')):
                def check(config):
                    manifest = dict(members=[dict(config_path=str(config), values={}, axes={})])
                    return cls._verify_prepared(SimpleNamespace(c=self.c, COMMAND_PREFIX=prefix), 'old1', manifest)
                with self.subTest(build=build, runner=prefix):
                    self.assertIsNone(check(configs['head']))
                    if base_runs:
                        self.assertIsNone(check(configs['base']))
                        continue
                    with self.assertRaises(Refusal) as caught:
                        check(configs['base'])
                    self.assertEqual((caught.exception.code, caught.exception.fields['kind'], caught.exception.fields['unpinned_inputs']),
                                     (tr.PACKAGE_PREDATES_INPUT_PINNING, prefix, self.B58_PINS))

    LATER_PINS = ('Sequence_Export_Account_Rows=true\r\nChart_Headless=false\r\nSequence_Export_Marks_Seconds=60\r\n'
                  'Sequence_Export_Event_Rows=all\r\n')   # Last pin before DW1R2

    def as_prepared_by_the_base(self, batch_id, pins=LATER_PINS):
        """The batch as 27cc1f0 prepared it: each member config without its two B58 pins, B60's, B61's and DW1R2's (the last five
        [TesterInputs] lines this head adds), the hashes re-bound in the manifest and the state. B60: ``pins`` (the
        config's last lines) strips fewer, e.g. B60's and B61's, as 6b49b6a prepared it, or B61's, as ad315b9 did."""
        from studio_bridge import write_json
        # None of these historical packages contained the later DW1R2 pin.
        pins += 'Decision_Windows=true\r\n'
        root = self.runner.path(batch_id)
        manifest = read_json(root / 'manifest.json')
        for member in manifest['members']:
            config = Path(member['config_path'])
            text = config.read_bytes().decode('utf-16')
            self.assertTrue(text.endswith('\r\n' + pins))
            config.write_bytes(text[:-len(pins)].encode('utf-16'))
            member['config_sha256'] = hashlib.sha256(config.read_bytes()).hexdigest()
        write_json(root / 'manifest.json', manifest)
        write_json(root / 'state.json', dict(read_json(root / 'state.json'),
                                             manifest_sha256=hashlib.sha256((root / 'manifest.json').read_bytes()).hexdigest()))
        return manifest

    def test_b58_a_batch_prepared_before_the_deploy_runs_on_b57_and_is_refused_on_b58(self):
        """The P1-1 scenario through the real drive: a batch prepared on B57 by 27cc1f0 starts and its member launches
        under this controller; the same batch with B58 installed is refused before anything starts, still 'prepared'."""
        from studio_refusal import Refusal
        self.pin_build('V1.49-BETA17-57')
        self.runner.prepare('h1', self.plan())
        member = self.as_prepared_by_the_base('h1')['members'][0]
        self.pin_build(self.B58)
        with self.assertRaises(Refusal) as caught:
            self.runner.start('h1', 60)
        self.assertEqual((caught.exception.code, caught.exception.fields['unpinned_inputs']),
                         (tr.PACKAGE_PREDATES_INPUT_PINNING, self.B58_PINS))
        self.assertEqual((self.starts, self.closes, self.runner.status('h1')['status']), ([], [], 'prepared'))
        self.pin_build('V1.49-BETA17-57')
        self.auto = True
        state = self.runner.start('h1', 60)
        self.assertEqual((state['status'], self.starts), ('completed', [member['config_path']]))
        for name in self.B58_PINS:
            self.assertNotIn(name, Path(member['config_path']).read_bytes().decode('utf-16'))
        result = read_json(state['members'][0]['result']['path'])
        self.assertEqual((result['status'], result['identity']['installed_build_id']), ('verified_holdup_test', 'V1.49-BETA17-57'))
        self.assertTrue(all(result['checks'].values()))

    def test_b58_a_capture_without_account_rows_is_kept_and_says_so(self):
        self.pin_build(self.B58)
        omitted = []
        self.native_run = self.captures(after=lambda member, unit: omitted.append(omit_account_rows(unit)[1]))
        state = self.run_plan(self.plan(self.capture_spec(capture_account_rows=False)))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        member, result = self.member(), read_json(state['members'][0]['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 6)    # the five capture inputs and this one
        kept = result['capture']
        self.assertEqual(omitted, [self.UNIT_ROWS])
        self.assertEqual((kept['account_rows'], kept['account_rows_omitted'], kept['deal_rows']), ('omitted', self.UNIT_ROWS, self.UNIT_DEALS))
        self.assertEqual((result['summary']['capture']['account_rows'], result['identity']['installed_build_id']), ('omitted', self.B58))
        self.assertIn('Sequence capture %s: %d deal row(s) in 1 sequence(s); account rows not written, as the test asked (%d omitted).'
                      % (member['capture']['capture_id'], self.UNIT_DEALS, self.UNIT_ROWS), result['summary']['plain'])
        account = Path(kept['manifest_path']).with_name('account.csv').read_bytes()   # kept with the package: its header alone
        self.assertEqual(account.count(b'\n'), 1)
        self.assertTrue(account.startswith(b'ordinal,server_time_msc,quote_server_time_msc,reason,balance,equity,'))
        self.assertEqual(self.runner.report('h1')['members'][0]['status'], 'completed')

    def omit_in_one_place(self, member, unit):
        """The package says the rows were omitted in its manifest only: completion.csv lost its two footers."""
        package, _ = omit_account_rows(unit)
        completion = package / 'completion.csv'
        completion.write_text(''.join(line + '\n' for line in completion.read_text(encoding='utf-8').splitlines()
                                      if not line.startswith('account_rows')), encoding='utf-8')

    @staticmethod
    def header_only(member, unit):
        """account.csv cut to its header, with nothing in the package saying so."""
        account = Path(str(unit)[:-4] + '.goatseq') / 'account.csv'
        account.write_bytes(account.read_bytes().splitlines()[0] + b'\r\n')

    def test_b58_a_test_asking_without_account_rows_whose_capture_wrote_them_fails_closed(self):
        self.pin_build(self.B58)
        self.failed_capture(self.captures(), r'HOLDUP_CAPTURE: the test asked for a capture without account rows \(capture_account_rows '
                            r'false\), but the capture does not say it omitted them', spec=self.capture_spec(capture_account_rows=False))

    def test_b58_an_omission_said_in_one_place_only_fails_closed(self):
        self.pin_build(self.B58)
        self.failed_capture(self.captures(after=self.omit_in_one_place),
                            r'the sequence capture is missing or belongs to another attempt \(Sequence package unreadable: Sequence '
                            r'package account rows: the manifest says', spec=self.capture_spec(capture_account_rows=False))

    def test_b58_a_default_capture_that_omitted_its_account_rows_fails_closed(self):
        self.failed_capture(self.captures(after=lambda member, unit: omit_account_rows(unit)),
                            'HOLDUP_CAPTURE: the capture says it omitted its account rows, but the test did not ask for that')

    def test_b58_a_default_capture_with_a_header_only_account_csv_fails_closed(self):
        self.failed_capture(self.captures(after=self.header_only),
                            'HOLDUP_CAPTURE: the capture account.csv holds no account rows, and the capture does not say it omitted them')

    def test_b58_a_default_capture_without_account_csv_fails_closed(self):
        drop = lambda member, unit: (Path(str(unit)[:-4] + '.goatseq') / 'account.csv').unlink()
        self.failed_capture(self.captures(after=drop), r'HOLDUP_CAPTURE: the capture account.csv cannot be read \(account.csv is missing\)')

    def test_b58_a_report_without_the_input_fails_closed(self):
        self.pin_build(self.B58)
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Account_Rows=None), after=lambda member, unit: omit_account_rows(unit)),
                            r'the report does not list frozen input\(s\) Sequence_Export_Account_Rows',
                            spec=self.capture_spec(capture_account_rows=False))

    def test_b58_a_report_that_ran_the_rows_on_fails_closed(self):
        self.pin_build(self.B58)
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Account_Rows='true'), after=lambda member, unit: omit_account_rows(unit)),
                            'MT5 ran different inputs than the frozen SET: Sequence_Export_Account_Rows frozen false, ran true',
                            spec=self.capture_spec(capture_account_rows=False))

    def test_b58_a_default_capture_whose_report_ran_the_rows_off_fails_closed(self):
        # The pin (true) is what every other run gets; a report showing false (an inherited value) is refused.
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Account_Rows='false')),
                            r'MT5 ran input\(s\) the frozen SET does not set, not at their default: Sequence_Export_Account_Rows ran false, '
                            'default true')

    # ---- B58 headless: a test with the headless live switch on (Claude-Mac goatai#2943 7470056613) -----------------------
    # chart_headless true sets Chart_Headless=true for that plain test only, so a comparison runs the EA as the live charts
    # do; MT5's report then lists Chart_Headless=true. Every other run pins false.
    HEADLESS_GATE = (r'chart_headless true needs an EA that declares Chart_Headless \(build B58 or later\); '
                     'the installed EA is ')

    def headless_report(self, printed='true'):
        """A native run of a plain test whose report lists Chart_Headless=``printed`` after EA_Desc (None: no row)."""
        def native(index):
            self.mt5_writes_report(index)
            if printed is None:
                return
            path = self.report_path(self.member(index))
            text = path.read_bytes()[2:].decode('utf-16-le')
            original = [line for line in text.splitlines() if '<b>EA_Desc=' in line][0]
            row = ('\r\n   </tr>\r\n   <tr align="right">\r\n      <td nowrap colspan="3"></td>\r\n'
                   '      <td nowrap colspan="10" align="left"><b>Chart_Headless=%s</b></td>') % printed
            path.write_bytes(b'\xff\xfe' + text.replace(original, original + row).encode('utf-16-le'))
        return native

    def test_b58_headless_prepare_sets_the_switch_for_that_test_only(self):
        self.pin_build(self.B58)
        original = self.source.read_bytes()
        both = self.plan(self.spec_for(), self.spec_for(chart_headless=True))
        self.runner.prepare('h1', both)
        plain, headless = self.member(0), self.member(1)
        self.assertNotEqual(plain['member_id'], headless['member_id'])          # its own test beside the plain one
        self.assertEqual((plain.get('chart_headless'), headless['chart_headless']), (None, True))
        same = lambda member: {name: value for name, value in member['values'].items() if name != 'EA_Desc'}
        self.assertEqual(same(plain), same(headless))                             # no trading value differs
        # The startup config is the only place it is set: true for that test, the pin (false) for every other run.
        for member, value in ((plain, 'false'), (headless, 'true')):
            with self.subTest(alias=member['alias']):
                inputs = self.config_inputs(member)
                self.assertEqual(inputs.count('\r\nChart_Headless='), 1)
                self.assertIn('\r\nChart_Headless=%s\r\n' % value, inputs)
                frozen = Path(member['set_path']).read_bytes().decode('utf-16')
                self.assertEqual(frozen.replace('EA_Desc=' + member['alias'], 'EA_Desc=' + self.values['EA_Desc']), original.decode('utf-16'))
        preview = self.runner.validate(both)['tests']
        self.assertEqual((preview[0].get('chart_headless'), preview[1]['chart_headless']), (None, True))
        self.assertFalse(self.starts or self.closes)

    def test_b58_headless_false_is_the_plain_test(self):
        self.runner.prepare('h1', self.plan(self.spec_for()))
        self.runner.prepare('h2', self.plan(self.spec_for(chart_headless=False)))     # needs no build: any EA
        plain, same = self.member(), read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertEqual(plain['member_id'], same['member_id'])
        self.assertNotIn('chart_headless', same)
        self.assertIn('\r\nChart_Headless=false\r\n', self.config_inputs(same))
        self.refused(self.plan(self.spec_for(), self.spec_for(chart_headless=False)), 'repeats another test')

    def test_b58_headless_refusals_happen_before_any_file(self):
        self.pin_build(self.B58)
        for bad in ('false', 'true', 0, 1, None, [], {}):
            with self.subTest(value=bad):
                self.refused(self.plan(self.spec_for(chart_headless=bad)),
                             'HOLDUP_CHART_HEADLESS: Test 1: chart_headless must be true or false, not ')
        for spec in (self.capture_spec(chart_headless=True), self.spec_for(expect_init_refusal=True, chart_headless=True)):
            with self.subTest(spec=sorted(spec)):
                self.refused(self.plan(spec), r'HOLDUP_CHART_HEADLESS: Test 1: chart_headless applies only to a plain test')
        self.refused(self.plan(self.spec_for(chart_headles=True)),
                     r'^Test 1 requires .*capture_account_rows, chart_headless, capture_marks_seconds, capture_event_rows\)$')   # B60: its key last
        self.assertFalse(self.starts or self.closes)

    def test_b58_headless_an_ea_that_does_not_declare_the_input_is_refused_at_prepare(self):
        on = self.plan(self.spec_for(chart_headless=True))
        self.assertTrue(self.runner.validate(self.plan(self.spec_for()))['valid'])      # a plain test never asks
        self.refused(on, 'HOLDUP_CHART_HEADLESS: Test 1: ' + self.HEADLESS_GATE + 'not a pinned GOAT build, so its inputs are not known$')
        for build, accepted in (('V1.49-BETA17-57', False), (self.B58, True), ('V1.49-BETA17-59', True), ('V1.49-BETA17-5', False)):
            with self.subTest(build=build):
                self.pin_build(build)
                if accepted:
                    self.assertTrue(self.runner.validate(on)['tests'][0]['chart_headless'])
                else:
                    self.refused(on, self.HEADLESS_GATE + build + '$')

    def test_b58_headless_a_prepared_test_never_starts_after_the_ea_stops_declaring_the_input(self):
        import studio_installed_build
        self.pin_build(self.B58)
        self.runner.prepare('h1', self.plan(self.spec_for(chart_headless=True)))
        studio_installed_build.PINNED_BUILDS[self.c.install['ea_sha256']] = 'V1.49-BETA17-57'      # rolled back since prepare
        with self.assertRaisesRegex(ValueError, r'^HOLDUP_CHART_HEADLESS: H[0-9a-f]{16}_00001: ' + self.HEADLESS_GATE
                                    + 'V1.49-BETA17-57; nothing was started$'):
            self.runner.start('h1', 60)
        self.assertFalse(self.starts)

    def test_b58_headless_a_test_with_the_switch_on_is_kept_and_says_so(self):
        self.pin_build(self.B58)
        self.native_run = self.headless_report('true')
        state = self.run_plan(self.plan(self.spec_for(chart_headless=True)))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        result = read_json(state['members'][0]['result']['path'])
        self.assertEqual((result['status'], result['chart_headless'], result['summary']['chart_headless']), ('verified_holdup_test', True, True))
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 1)    # the frozen values and the switch
        self.assertIn('Ran with the headless live switch on (Chart_Headless=true), as the test asked.', result['summary']['plain'])

    def test_b58_a_plain_result_never_names_the_switch(self):
        state = self.run_plan(self.plan(self.spec_for()))
        result = read_json(state['members'][0]['result']['path'])
        self.assertNotIn('chart_headless', result); self.assertNotIn('chart_headless', result['summary'])
        self.assertNotIn('headless', result['summary']['plain'])

    def plain_failed(self, native, pattern, spec):
        self.native_run = native
        state = self.run_plan(self.plan(spec))
        item = state['members'][0]
        self.assertEqual((item['status'], item['result'], len(self.starts)), ('failed', None, 1))
        self.assertRegex(item['error'], pattern)

    def test_b58_headless_a_report_that_ran_the_switch_off_fails_closed(self):
        self.pin_build(self.B58)
        self.plain_failed(self.headless_report('false'), 'MT5 ran different inputs than the frozen SET: Chart_Headless frozen true, ran false',
                          self.spec_for(chart_headless=True))

    def test_b58_headless_a_report_without_the_switch_fails_closed(self):
        self.pin_build(self.B58)
        self.plain_failed(self.headless_report(None), r'the report does not list frozen input\(s\) Chart_Headless',
                          self.spec_for(chart_headless=True))

    def test_b58_a_plain_test_whose_report_ran_the_switch_on_fails_closed(self):
        # The pin (false) is what every other run gets; a report showing true (an inherited value) is refused.
        self.plain_failed(self.headless_report('true'), r'MT5 ran input\(s\) the frozen SET does not set, not at their default: '
                          'Chart_Headless ran true, default false', self.spec_for())

    # ---- B60: a capture with hourly marks (goatai loser-backcast prereg section 15, entry 7) ------------------------------
    # capture_marks_seconds 3600 sets Sequence_Export_Marks_Seconds=3600 for that capture test only. The EA (B60 on) then
    # writes its minute frame (marks and account rows) on hour ends only and says so in completion.csv and manifest.json,
    # as test_studio_catchup_verdict's hourly_marks lays it out; deals.csv and orders.csv are the default capture's.
    B60 = 'V1.49-BETA17-60'
    MARKS_GATE = (r'capture_marks_seconds 3600 needs an EA that declares Sequence_Export_Marks_Seconds \(build B60 or later\); '
                  'the installed EA is ')
    SKIPPED = 59 * UNIT_ROWS          # hourly_marks' count for ea_unit's capture

    def test_b60_prepare_sets_the_input_3600_for_that_test_only(self):
        self.pin_build(self.B60)
        original = self.source.read_bytes()
        both = self.plan(self.capture_spec(), self.capture_spec(capture_marks_seconds=3600))
        self.runner.prepare('h1', both)
        self.runner.prepare('h2', self.plan(self.spec_for()))
        default, hourly = self.member(0), self.member(1)
        plain = read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertNotEqual(default['member_id'], hourly['member_id'])          # its own test beside the default capture
        self.assertEqual((hourly['capture']['inputs']['Sequence_Export_Marks_Seconds'], hourly['capture']['marks_seconds']), ('3600', 3600))
        self.assertNotIn('Sequence_Export_Marks_Seconds', default['capture']['inputs'])
        self.assertNotIn('marks_seconds', default['capture'])
        # The startup config is the only place it is set: 3600 for that test, the default's pin (60) for every other run.
        for member, value in ((default, '60'), (hourly, '3600'), (plain, '60')):
            with self.subTest(alias=member['alias']):
                inputs = self.config_inputs(member)
                self.assertEqual(inputs.count('\r\nSequence_Export_Marks_Seconds='), 1)
                self.assertIn('\r\nSequence_Export_Marks_Seconds=%s\r\n' % value, inputs)
                self.assertIn('\r\nSequence_Export_Account_Rows=true\r\n', inputs)
                frozen = Path(member['set_path']).read_bytes().decode('utf-16')
                self.assertEqual(frozen.replace('EA_Desc=' + member['alias'], 'EA_Desc=' + self.values['EA_Desc']), original.decode('utf-16'))
        preview = self.runner.validate(both)['tests']
        self.assertNotIn('marks_seconds', preview[0]['capture'])
        self.assertEqual(preview[1]['capture']['marks_seconds'], 3600)
        self.assertFalse(self.starts or self.closes or self.common('GOATSequencePending').exists())

    def test_b60_capture_marks_seconds_60_is_the_default_capture(self):
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        self.runner.prepare('h2', self.plan(self.capture_spec(capture_marks_seconds=60)))     # needs no build: any EA
        default, same = self.member(), read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertEqual(default['member_id'], same['member_id'])
        self.assertEqual((sorted(default['capture']), sorted(default['capture']['inputs'])),
                         (sorted(same['capture']), sorted(same['capture']['inputs'])))
        self.assertNotIn('marks_seconds', same['capture'])
        self.assertIn('\r\nSequence_Export_Marks_Seconds=60\r\n', self.config_inputs(same))
        self.refused(self.plan(self.capture_spec(), self.capture_spec(capture_marks_seconds=60)), 'repeats another test')

    def test_b60_refusals_happen_before_any_file(self):
        self.pin_build(self.B60)
        for bad in (True, False, '3600', '60', 3600.0, 60.0, 0, 1, 30, 120, 7200, -3600, None, [], {}):
            with self.subTest(value=bad):
                self.refused(self.plan(self.capture_spec(capture_marks_seconds=bad)),
                             'HOLDUP_CAPTURE: Test 1: capture_marks_seconds must be 60 or 3600, not ')
        for spec in (self.spec_for(capture_marks_seconds=3600), self.spec_for(capture=False, capture_marks_seconds=3600),
                     self.spec_for(capture_marks_seconds=60), self.spec_for(capture=False, capture_marks_seconds=60)):
            with self.subTest(spec={key: spec[key] for key in spec if key.startswith('capture')}):
                self.refused(self.plan(spec), r'HOLDUP_CAPTURE: Test 1: capture_marks_seconds applies only to a capture test \(capture: true\)')
        self.refused(self.plan(self.capture_spec(capture_mark_seconds=3600)),
                     r'^Test 1 requires .*capture, capture_account_rows, chart_headless, capture_marks_seconds, capture_event_rows\)$')
        self.assertFalse(self.common('GOATSequencePending').exists() or self.starts or self.closes)

    def test_b60_an_ea_that_does_not_declare_the_input_is_refused_at_prepare(self):
        hourly = self.plan(self.capture_spec(capture_marks_seconds=3600))
        self.assertTrue(self.runner.validate(self.plan(self.capture_spec()))['valid'])      # a default capture never asks
        self.refused(hourly, 'HOLDUP_CAPTURE: Test 1: ' + self.MARKS_GATE + 'not a pinned GOAT build, so its inputs are not known$')
        for build, accepted in (('V1.49-BETA17-57', False), (self.B58, False), ('V1.49-BETA17-59', False), (self.B60, True),
                                ('V1.49-BETA17-61', True), ('V1.49-BETA17-6', False)):
            with self.subTest(build=build):
                self.pin_build(build)
                if accepted:
                    self.assertEqual(self.runner.validate(hourly)['tests'][0]['capture']['marks_seconds'], 3600)
                else:
                    self.refused(hourly, self.MARKS_GATE + build + '$')

    def test_b60_a_prepared_test_never_starts_after_the_ea_stops_declaring_the_input(self):
        import studio_installed_build
        self.pin_build(self.B60)
        self.runner.prepare('h1', self.plan(self.capture_spec(capture_marks_seconds=3600)))
        studio_installed_build.PINNED_BUILDS[self.c.install['ea_sha256']] = self.B58      # rolled back since prepare
        with self.assertRaisesRegex(ValueError, r'^HOLDUP_CAPTURE: H[0-9a-f]{16}_00001: ' + self.MARKS_GATE
                                    + 'V1.49-BETA17-58; nothing was started$'):
            self.runner.start('h1', 60)
        self.assertFalse(self.starts or self.common('GOATSequencePending').exists())

    def test_b60_with_account_rows_off_each_build_gate_holds_and_each_test_is_its_own(self):
        both = self.capture_spec(capture_account_rows=False, capture_marks_seconds=3600)
        self.pin_build(self.B58)              # declares the account-rows switch, not the marks interval
        self.refused(self.plan(both), 'HOLDUP_CAPTURE: Test 1: ' + self.MARKS_GATE + self.B58 + '$')
        self.pin_build('V1.49-BETA17-57')     # declares neither: the account-rows gate speaks first
        self.refused(self.plan(both), 'HOLDUP_CAPTURE: Test 1: ' + self.OFF_GATE + 'V1.49-BETA17-57$')
        self.pin_build(self.B60)
        self.runner.prepare('h1', self.plan(self.capture_spec(), self.capture_spec(capture_account_rows=False),
                                            self.capture_spec(capture_marks_seconds=3600), both))
        members = [self.member(index) for index in range(4)]
        self.assertEqual(len({member['member_id'] for member in members}), 4)       # four tests, none sharing an identity
        capture = members[3]['capture']
        self.assertEqual((capture['account_rows'], capture['marks_seconds']), ('omitted', 3600))
        self.assertEqual((capture['inputs']['Sequence_Export_Account_Rows'], capture['inputs']['Sequence_Export_Marks_Seconds']), ('false', '3600'))
        inputs = self.config_inputs(members[3])
        for line in ('Sequence_Export_Account_Rows=false', 'Sequence_Export_Marks_Seconds=3600'):
            self.assertEqual(inputs.count('\r\n' + line.split('=')[0] + '='), 1)
            self.assertIn('\r\n' + line + '\r\n', inputs)

    # B60 under the P1-1 rule (second reader P1-1 on GOAT-EA#387): Sequence_Export_Marks_Seconds is the next pin added since
    # the pins shipped, so every package prepared before this controller (6b49b6a) lacks it. Where the installed EA does not
    # declare it (a pinned build before B60) nothing can be inherited and the package keeps running; from B60 on, and
    # wherever the installed build cannot be stated, it is refused naming that pin alone. A package from before both deploys
    # (27cc1f0) is refused naming exactly the pins the installed EA declares.
    B60_PINS = ['Sequence_Export_Marks_Seconds']
    B60_BASE_BUILDS = ((None, False), ('V1.49-BETA17-54', True), ('V1.49-BETA17-57', True), (B58, True), ('V1.49-BETA17-59', True),
                       (B60, False), ('V1.49-BETA17-61', False))      # (installed build, a package prepared by 6b49b6a runs)

    def verify_prepared(self, cls, prefix, config):
        manifest = dict(members=[dict(config_path=str(config), values={}, axes={})])
        return cls._verify_prepared(SimpleNamespace(c=self.c, COMMAND_PREFIX=prefix), 'old1', manifest)

    def test_b60_a_package_prepared_before_the_pin_is_refused_only_where_the_ea_declares_the_input(self):
        from studio_refusal import Refusal
        from studio_seed import SeedRunner
        configs = self.base_and_head_configs(self.B60_PINS)
        for build, base_runs in self.B60_BASE_BUILDS:
            if build:
                self.pin_build(build)
            for cls, prefix in ((SeedRunner, 'seed'), (studio_catchup.CatchupRunner, 'catchup'), (HoldupRunner, 'holdup')):
                with self.subTest(build=build, runner=prefix):
                    self.assertIsNone(self.verify_prepared(cls, prefix, configs['head']))
                    if base_runs:
                        self.assertIsNone(self.verify_prepared(cls, prefix, configs['base']))
                        continue
                    with self.assertRaises(Refusal) as caught:
                        self.verify_prepared(cls, prefix, configs['base'])
                    self.assertEqual((caught.exception.code, caught.exception.fields['kind'], caught.exception.fields['unpinned_inputs']),
                                     (tr.PACKAGE_PREDATES_INPUT_PINNING, prefix, self.B60_PINS))

    def test_b60_a_package_from_before_both_deploys_names_the_pins_the_installed_ea_declares(self):
        from studio_refusal import Refusal
        configs = self.base_and_head_configs(self.B58_PINS + self.B60_PINS)
        every = sorted(self.B58_PINS + self.B60_PINS)
        for build, names in ((None, every), ('V1.49-BETA17-57', None), (self.B58, self.B58_PINS), ('V1.49-BETA17-59', self.B58_PINS),
                             (self.B60, every)):
            if build:
                self.pin_build(build)
            with self.subTest(build=build):
                self.assertIsNone(self.verify_prepared(HoldupRunner, 'holdup', configs['head']))
                if names is None:
                    self.assertIsNone(self.verify_prepared(HoldupRunner, 'holdup', configs['base']))
                    continue
                with self.assertRaises(Refusal) as caught:
                    self.verify_prepared(HoldupRunner, 'holdup', configs['base'])
                self.assertEqual(caught.exception.fields['unpinned_inputs'], names)

    def test_b60_a_batch_prepared_before_the_deploy_runs_on_b59_and_is_refused_on_b60(self):
        """A batch prepared on B59 by 6b49b6a (every pin but B60's and B61's) starts and its member launches under this
        controller; the same batch with B60 installed is refused before anything starts, naming B60's pin alone (B60 does not
        declare B61's), still 'prepared'."""
        from studio_refusal import Refusal
        self.pin_build('V1.49-BETA17-59')
        self.runner.prepare('h1', self.plan())
        member = self.as_prepared_by_the_base('h1', 'Sequence_Export_Marks_Seconds=60\r\nSequence_Export_Event_Rows=all\r\n')['members'][0]
        self.pin_build(self.B60)
        with self.assertRaises(Refusal) as caught:
            self.runner.start('h1', 60)
        self.assertEqual((caught.exception.code, caught.exception.fields['unpinned_inputs']),
                         (tr.PACKAGE_PREDATES_INPUT_PINNING, self.B60_PINS))
        self.assertEqual((self.starts, self.closes, self.runner.status('h1')['status']), ([], [], 'prepared'))
        self.pin_build('V1.49-BETA17-59')
        self.auto = True
        state = self.runner.start('h1', 60)
        self.assertEqual((state['status'], self.starts), ('completed', [member['config_path']]))
        config = Path(member['config_path']).read_bytes().decode('utf-16')
        self.assertNotIn('Sequence_Export_Marks_Seconds', config)
        self.assertIn('\r\nChart_Headless=false\r\n', config)
        result = read_json(state['members'][0]['result']['path'])
        self.assertEqual((result['status'], result['identity']['installed_build_id']), ('verified_holdup_test', 'V1.49-BETA17-59'))
        self.assertTrue(all(result['checks'].values()))

    def test_b60_a_capture_with_hourly_marks_is_kept_and_says_so(self):
        self.pin_build(self.B60)
        skipped = []
        self.native_run = self.captures(after=lambda member, unit: skipped.append(hourly_marks(unit)[1]))
        state = self.run_plan(self.plan(self.capture_spec(capture_marks_seconds=3600)))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        member, result = self.member(), read_json(state['members'][0]['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 6)    # the five capture inputs and this one
        kept = result['capture']
        self.assertEqual(skipped, [self.SKIPPED])
        self.assertEqual((kept['marks_seconds'], kept['marks_frames_skipped'], kept['deal_rows']), (3600, self.SKIPPED, self.UNIT_DEALS))
        self.assertNotIn('account_rows', kept)
        self.assertEqual((result['summary']['capture']['marks_seconds'], result['identity']['installed_build_id']), (3600, self.B60))
        self.assertNotIn('account_rows', result['summary']['capture'])
        self.assertIn('Sequence capture %s: %d deal row(s) in 1 sequence(s); marks written hourly, as the test asked (%d minute frame(s) '
                      'skipped).' % (member['capture']['capture_id'], self.UNIT_DEALS, self.SKIPPED), result['summary']['plain'])
        self.assertEqual(self.runner.report('h1')['members'][0]['status'], 'completed')

    def test_b60_a_capture_with_hourly_marks_and_without_account_rows_is_kept_and_says_both(self):
        self.pin_build(self.B60)
        said = []

        def both(member, unit):
            omitted = omit_account_rows(unit)[1]
            said.append((omitted, hourly_marks(unit)[1]))
        self.native_run = self.captures(after=both)
        state = self.run_plan(self.plan(self.capture_spec(capture_account_rows=False, capture_marks_seconds=3600)))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        member, result = self.member(), read_json(state['members'][0]['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 7)    # the five capture inputs and these two
        kept = result['capture']
        self.assertEqual(said, [(self.UNIT_ROWS, self.SKIPPED)])
        self.assertEqual((kept['account_rows'], kept['account_rows_omitted'], kept['marks_seconds'], kept['marks_frames_skipped']),
                         ('omitted', self.UNIT_ROWS, 3600, self.SKIPPED))
        self.assertEqual((result['summary']['capture']['account_rows'], result['summary']['capture']['marks_seconds']), ('omitted', 3600))
        self.assertIn('Sequence capture %s: %d deal row(s) in 1 sequence(s); account rows not written, as the test asked (%d omitted); '
                      'marks written hourly, as the test asked (%d minute frame(s) skipped).'
                      % (member['capture']['capture_id'], self.UNIT_DEALS, self.UNIT_ROWS, self.SKIPPED), result['summary']['plain'])
        manifest = read_json(Path(kept['manifest_path']))       # laid out as the EA writes it: the marks keys first
        self.assertEqual(list(manifest['sampling'])[-4:], ['marksSeconds', 'marksFramesSkipped', 'accountRows', 'accountRowsOmitted'])

    def hourly_in_one_place(self, member, unit):
        """The package says its marks are hourly in its manifest only: completion.csv lost its two footers."""
        package, _ = hourly_marks(unit)
        completion = package / 'completion.csv'
        completion.write_text(''.join(line + '\n' for line in completion.read_text(encoding='utf-8').splitlines()
                                      if not line.startswith('marks_')), encoding='utf-8')

    @staticmethod
    def hourly_counts_disagree(member, unit):
        """The two places say 3600 with different counts of skipped frames."""
        package, skipped = hourly_marks(unit)
        completion = package / 'completion.csv'
        completion.write_text(completion.read_text(encoding='utf-8').replace('marks_frames_skipped,%d\n' % skipped,
                                                                             'marks_frames_skipped,%d\n' % (skipped + 1)), encoding='utf-8')

    def test_b60_a_test_asking_for_hourly_marks_whose_capture_wrote_minute_marks_fails_closed(self):
        self.pin_build(self.B60)
        self.failed_capture(self.captures(), r'HOLDUP_CAPTURE: the test asked for a capture with hourly marks \(capture_marks_seconds '
                            r'3600\), but the capture does not say it wrote them hourly', spec=self.capture_spec(capture_marks_seconds=3600))

    UNREADABLE_MARKS = (r'the sequence capture is missing or belongs to another attempt \(Sequence package unreadable: Sequence '
                        r'package marks interval: the manifest says')

    def test_b60_hourly_marks_said_in_one_place_only_fail_closed(self):
        self.pin_build(self.B60)
        self.failed_capture(self.captures(after=self.hourly_in_one_place), self.UNREADABLE_MARKS,
                            spec=self.capture_spec(capture_marks_seconds=3600))

    def test_b60_hourly_marks_whose_counts_disagree_fail_closed(self):
        self.pin_build(self.B60)
        self.failed_capture(self.captures(after=self.hourly_counts_disagree), self.UNREADABLE_MARKS,
                            spec=self.capture_spec(capture_marks_seconds=3600))

    def test_b60_a_default_capture_that_wrote_hourly_marks_fails_closed(self):
        self.failed_capture(self.captures(after=lambda member, unit: hourly_marks(unit)),
                            r'HOLDUP_CAPTURE: the capture says it wrote its marks hourly \(marks_seconds 3600\), but the test did not '
                            'ask for that')

    def test_b60_a_report_without_the_input_fails_closed(self):
        self.pin_build(self.B60)
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Marks_Seconds=None), after=lambda member, unit: hourly_marks(unit)),
                            r'the report does not list frozen input\(s\) Sequence_Export_Marks_Seconds',
                            spec=self.capture_spec(capture_marks_seconds=3600))

    def test_b60_a_report_that_ran_minute_marks_fails_closed(self):
        self.pin_build(self.B60)
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Marks_Seconds='60'), after=lambda member, unit: hourly_marks(unit)),
                            'MT5 ran different inputs than the frozen SET: Sequence_Export_Marks_Seconds frozen 3600, ran 60',
                            spec=self.capture_spec(capture_marks_seconds=3600))

    def test_b60_a_default_capture_whose_report_ran_hourly_marks_fails_closed(self):
        # The pin (60) is what every other run gets; a report showing 3600 (an inherited value) is refused.
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Marks_Seconds='3600')),
                            r'MT5 ran input\(s\) the frozen SET does not set, not at their default: Sequence_Export_Marks_Seconds ran 3600, '
                            'default 60')

    def test_b60_a_plain_test_whose_report_ran_hourly_marks_fails_closed(self):
        def native(index):
            self.mt5_writes_report(index)
            path = self.report_path(self.member(index))
            text = path.read_bytes()[2:].decode('utf-16-le')
            original = [line for line in text.splitlines() if '<b>EA_Desc=' in line][0]
            row = ('\r\n   </tr>\r\n   <tr align="right">\r\n      <td nowrap colspan="3"></td>\r\n'
                   '      <td nowrap colspan="10" align="left"><b>Sequence_Export_Marks_Seconds=3600</b></td>')
            path.write_bytes(b'\xff\xfe' + text.replace(original, original + row).encode('utf-16-le'))
        self.plain_failed(native, r'MT5 ran input\(s\) the frozen SET does not set, not at their default: '
                          'Sequence_Export_Marks_Seconds ran 3600, default 60', self.spec_for())

    # ---- B61: a capture with live event rows (Claude-Mac goatai#3136 7601056465) ------------------------------------------
    # capture_event_rows "live" sets Sequence_Export_Event_Rows=live for that capture test only. The EA (B61 on) then writes an
    # event frame's marks row only for a sequence live in it (logically active, holding lots, or with a lifecycle row or a
    # deal since the previous event frame) and says so in completion.csv and manifest.json, as test_studio_catchup_verdict's live_event_rows lays it out;
    # every other file and every minute, tester_finished and deinit row are the default capture's.
    B61 = 'V1.49-BETA17-61'
    EVENTS_GATE = (r'capture_event_rows live needs an EA that declares Sequence_Export_Event_Rows \(build B61 or later\); '
                   'the installed EA is ')
    NOT_WRITTEN = 3 * UNIT_ROWS       # live_event_rows' count for ea_unit's capture

    def test_b61_prepare_sets_the_input_live_for_that_test_only(self):
        self.pin_build(self.B61)
        original = self.source.read_bytes()
        both = self.plan(self.capture_spec(), self.capture_spec(capture_event_rows='live'))
        self.runner.prepare('h1', both)
        self.runner.prepare('h2', self.plan(self.spec_for()))
        default, live = self.member(0), self.member(1)
        plain = read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertNotEqual(default['member_id'], live['member_id'])          # its own test beside the default capture
        self.assertEqual((live['capture']['inputs']['Sequence_Export_Event_Rows'], live['capture']['event_rows']), ('live', 'live'))
        self.assertNotIn('Sequence_Export_Event_Rows', default['capture']['inputs'])
        self.assertNotIn('event_rows', default['capture'])
        # The startup config is the only place it is set: live for that test, the default's pin (all) for every other run.
        for member, value in ((default, 'all'), (live, 'live'), (plain, 'all')):
            with self.subTest(alias=member['alias']):
                inputs = self.config_inputs(member)
                self.assertEqual(inputs.count('\r\nSequence_Export_Event_Rows='), 1)
                self.assertIn('\r\nSequence_Export_Event_Rows=%s\r\n' % value, inputs)
                self.assertIn('\r\nSequence_Export_Marks_Seconds=60\r\n', inputs)
                self.assertIn('\r\nSequence_Export_Account_Rows=true\r\n', inputs)
                frozen = Path(member['set_path']).read_bytes().decode('utf-16')
                self.assertEqual(frozen.replace('EA_Desc=' + member['alias'], 'EA_Desc=' + self.values['EA_Desc']), original.decode('utf-16'))
        preview = self.runner.validate(both)['tests']
        self.assertNotIn('event_rows', preview[0]['capture'])
        self.assertEqual(preview[1]['capture']['event_rows'], 'live')
        self.assertFalse(self.starts or self.closes or self.common('GOATSequencePending').exists())

    def test_b61_capture_event_rows_all_is_the_default_capture(self):
        self.runner.prepare('h1', self.plan(self.capture_spec()))
        self.runner.prepare('h2', self.plan(self.capture_spec(capture_event_rows='all')))     # needs no build: any EA
        default, same = self.member(), read_json(self.runner.path('h2') / 'manifest.json')['members'][0]
        self.assertEqual(default['member_id'], same['member_id'])
        self.assertEqual((sorted(default['capture']), sorted(default['capture']['inputs'])),
                         (sorted(same['capture']), sorted(same['capture']['inputs'])))
        self.assertNotIn('event_rows', same['capture'])
        self.assertIn('\r\nSequence_Export_Event_Rows=all\r\n', self.config_inputs(same))
        self.refused(self.plan(self.capture_spec(), self.capture_spec(capture_event_rows='all')), 'repeats another test')

    def test_b61_refusals_happen_before_any_file(self):
        self.pin_build(self.B61)
        # The EA compares the text exactly, so only the two spellings are accepted: no case or space folding.
        for bad in ('Live', 'LIVE', 'live ', ' live', 'All', 'ALL', '', 'none', 'event', 'sparse', True, False, 0, 1, None, [], {}, ['live']):
            with self.subTest(value=bad):
                self.refused(self.plan(self.capture_spec(capture_event_rows=bad)),
                             'HOLDUP_CAPTURE: Test 1: capture_event_rows must be "all" or "live", not ')
        for spec in (self.spec_for(capture_event_rows='live'), self.spec_for(capture=False, capture_event_rows='live'),
                     self.spec_for(capture_event_rows='all'), self.spec_for(capture=False, capture_event_rows='all')):
            with self.subTest(spec={key: spec[key] for key in spec if key.startswith('capture')}):
                self.refused(self.plan(spec), r'HOLDUP_CAPTURE: Test 1: capture_event_rows applies only to a capture test \(capture: true\)')
        self.refused(self.plan(self.capture_spec(capture_events_rows='live')),
                     r'^Test 1 requires .*capture, capture_account_rows, chart_headless, capture_marks_seconds, capture_event_rows\)$')
        self.assertFalse(self.common('GOATSequencePending').exists() or self.starts or self.closes)

    def test_b61_an_ea_that_does_not_declare_the_input_is_refused_at_prepare(self):
        live = self.plan(self.capture_spec(capture_event_rows='live'))
        self.assertTrue(self.runner.validate(self.plan(self.capture_spec()))['valid'])      # a default capture never asks
        self.refused(live, 'HOLDUP_CAPTURE: Test 1: ' + self.EVENTS_GATE + 'not a pinned GOAT build, so its inputs are not known$')
        for build, accepted in (('V1.49-BETA17-57', False), (self.B58, False), (self.B60, False), (self.B61, True),
                                ('V1.49-BETA17-62', True), ('V1.49-BETA17-6', False)):
            with self.subTest(build=build):
                self.pin_build(build)
                if accepted:
                    self.assertEqual(self.runner.validate(live)['tests'][0]['capture']['event_rows'], 'live')
                else:
                    self.refused(live, self.EVENTS_GATE + build + '$')

    def test_b61_a_prepared_test_never_starts_after_the_ea_stops_declaring_the_input(self):
        import studio_installed_build
        self.pin_build(self.B61)
        self.runner.prepare('h1', self.plan(self.capture_spec(capture_event_rows='live')))
        studio_installed_build.PINNED_BUILDS[self.c.install['ea_sha256']] = self.B60      # rolled back since prepare
        with self.assertRaisesRegex(ValueError, r'^HOLDUP_CAPTURE: H[0-9a-f]{16}_00001: ' + self.EVENTS_GATE
                                    + 'V1.49-BETA17-60; nothing was started$'):
            self.runner.start('h1', 60)
        self.assertFalse(self.starts or self.common('GOATSequencePending').exists())

    def test_b61_with_hourly_marks_and_account_rows_off_each_build_gate_holds_and_each_test_is_its_own(self):
        every = self.capture_spec(capture_account_rows=False, capture_marks_seconds=3600, capture_event_rows='live')
        self.pin_build(self.B60)              # declares the account-rows switch and the marks interval, not the event rows
        self.refused(self.plan(every), 'HOLDUP_CAPTURE: Test 1: ' + self.EVENTS_GATE + self.B60 + '$')
        self.pin_build(self.B58)              # declares the account-rows switch alone: the marks gate speaks first
        self.refused(self.plan(every), 'HOLDUP_CAPTURE: Test 1: ' + self.MARKS_GATE + self.B58 + '$')
        self.pin_build(self.B61)
        self.runner.prepare('h1', self.plan(self.capture_spec(), self.capture_spec(capture_event_rows='live'),
                                            self.capture_spec(capture_marks_seconds=3600),
                                            self.capture_spec(capture_marks_seconds=3600, capture_event_rows='live'), every))
        members = [self.member(index) for index in range(5)]
        self.assertEqual(len({member['member_id'] for member in members}), 5)       # five tests, none sharing an identity
        capture = members[4]['capture']
        self.assertEqual((capture['account_rows'], capture['marks_seconds'], capture['event_rows']), ('omitted', 3600, 'live'))
        names = ('Sequence_Export_Account_Rows', 'Sequence_Export_Marks_Seconds', 'Sequence_Export_Event_Rows')
        self.assertEqual(tuple(capture['inputs'][name] for name in names), ('false', '3600', 'live'))
        inputs = self.config_inputs(members[4])
        for name, value in zip(names, ('false', '3600', 'live')):
            self.assertEqual(inputs.count('\r\n' + name + '='), 1)
            self.assertIn('\r\n%s=%s\r\n' % (name, value), inputs)

    # B61 under the P1-1 rule: Sequence_Export_Event_Rows is the next pin added since the pins shipped, so every package
    # prepared before this controller (ad315b9) lacks it. Where the installed EA does not declare it (a pinned build before
    # B61) nothing can be inherited and the package keeps running; from B61 on, and wherever the installed build cannot be
    # stated, it is refused naming that pin alone. A package from before the B60 deploy (6b49b6a), or before every later pin
    # (27cc1f0), is refused naming exactly the pins the installed EA declares.
    B61_PINS = ['Sequence_Export_Event_Rows']
    B61_BASE_BUILDS = ((None, False), ('V1.49-BETA17-57', True), (B58, True), ('V1.49-BETA17-59', True), (B60, True),
                       (B61, False), ('V1.49-BETA17-62', False))      # (installed build, a package prepared by ad315b9 runs)

    def test_b61_a_package_prepared_before_the_pin_is_refused_only_where_the_ea_declares_the_input(self):
        from studio_refusal import Refusal
        from studio_seed import SeedRunner
        configs = self.base_and_head_configs(self.B61_PINS)
        for build, base_runs in self.B61_BASE_BUILDS:
            if build:
                self.pin_build(build)
            for cls, prefix in ((SeedRunner, 'seed'), (studio_catchup.CatchupRunner, 'catchup'), (HoldupRunner, 'holdup')):
                with self.subTest(build=build, runner=prefix):
                    self.assertIsNone(self.verify_prepared(cls, prefix, configs['head']))
                    if base_runs:
                        self.assertIsNone(self.verify_prepared(cls, prefix, configs['base']))
                        continue
                    with self.assertRaises(Refusal) as caught:
                        self.verify_prepared(cls, prefix, configs['base'])
                    self.assertEqual((caught.exception.code, caught.exception.fields['kind'], caught.exception.fields['unpinned_inputs']),
                                     (tr.PACKAGE_PREDATES_INPUT_PINNING, prefix, self.B61_PINS))

    def b61_older_package_names(self, dropped, expected):
        from studio_refusal import Refusal
        configs = self.base_and_head_configs(dropped)
        for build, names in expected:
            if build:
                self.pin_build(build)
            with self.subTest(build=build):
                self.assertIsNone(self.verify_prepared(HoldupRunner, 'holdup', configs['head']))
                if names is None:
                    self.assertIsNone(self.verify_prepared(HoldupRunner, 'holdup', configs['base']))
                    continue
                with self.assertRaises(Refusal) as caught:
                    self.verify_prepared(HoldupRunner, 'holdup', configs['base'])
                self.assertEqual(caught.exception.fields['unpinned_inputs'], names)

    def test_b61_a_package_from_before_the_b60_deploy_names_the_pins_the_installed_ea_declares(self):
        both = sorted(self.B60_PINS + self.B61_PINS)
        self.b61_older_package_names(self.B60_PINS + self.B61_PINS, ((None, both), (self.B58, None), ('V1.49-BETA17-59', None),
                                                                     (self.B60, self.B60_PINS), (self.B61, both)))

    def test_b61_a_package_from_before_every_later_pin_names_the_pins_the_installed_ea_declares(self):
        every = sorted(self.B58_PINS + self.B60_PINS + self.B61_PINS)
        self.b61_older_package_names(self.B58_PINS + self.B60_PINS + self.B61_PINS,
                                     ((None, every), ('V1.49-BETA17-57', None), (self.B58, self.B58_PINS),
                                      (self.B60, sorted(self.B58_PINS + self.B60_PINS)), (self.B61, every)))

    def test_b61_a_batch_prepared_before_the_deploy_runs_on_b60_and_is_refused_on_b61(self):
        """A batch prepared on B60 by ad315b9 (every pin but B61's) starts and its member launches under this controller;
        the same batch with B61 installed is refused before anything starts, naming B61's pin alone, still 'prepared'."""
        from studio_refusal import Refusal
        self.pin_build(self.B60)
        self.runner.prepare('h1', self.plan())
        member = self.as_prepared_by_the_base('h1', 'Sequence_Export_Event_Rows=all\r\n')['members'][0]
        self.pin_build(self.B61)
        with self.assertRaises(Refusal) as caught:
            self.runner.start('h1', 60)
        self.assertEqual((caught.exception.code, caught.exception.fields['unpinned_inputs']),
                         (tr.PACKAGE_PREDATES_INPUT_PINNING, self.B61_PINS))
        self.assertEqual((self.starts, self.closes, self.runner.status('h1')['status']), ([], [], 'prepared'))
        self.pin_build(self.B60)
        self.auto = True
        state = self.runner.start('h1', 60)
        self.assertEqual((state['status'], self.starts), ('completed', [member['config_path']]))
        config = Path(member['config_path']).read_bytes().decode('utf-16')
        self.assertNotIn('Sequence_Export_Event_Rows', config)
        self.assertIn('\r\nSequence_Export_Marks_Seconds=60\r\n', config)
        result = read_json(state['members'][0]['result']['path'])
        self.assertEqual((result['status'], result['identity']['installed_build_id']), ('verified_holdup_test', self.B60))
        self.assertTrue(all(result['checks'].values()))

    def test_b61_a_capture_with_live_event_rows_is_kept_and_says_so(self):
        self.pin_build(self.B61)
        skipped = []
        self.native_run = self.captures(after=lambda member, unit: skipped.append(live_event_rows(unit)[1]))
        state = self.run_plan(self.plan(self.capture_spec(capture_event_rows='live')))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        member, result = self.member(), read_json(state['members'][0]['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 6)    # the five capture inputs and this one
        kept = result['capture']
        self.assertEqual(skipped, [self.NOT_WRITTEN])
        self.assertEqual((kept['event_rows'], kept['event_rows_skipped'], kept['deal_rows']), ('live', self.NOT_WRITTEN, self.UNIT_DEALS))
        for key in ('account_rows', 'marks_seconds', 'marks_frames_skipped'):
            self.assertNotIn(key, kept)
        self.assertEqual((result['summary']['capture']['event_rows'], result['identity']['installed_build_id']), ('live', self.B61))
        self.assertNotIn('marks_seconds', result['summary']['capture'])
        self.assertIn('Sequence capture %s: %d deal row(s) in 1 sequence(s); event rows written for live sequences only, as the test '
                      'asked (%d row(s) not written).' % (member['capture']['capture_id'], self.UNIT_DEALS, self.NOT_WRITTEN),
                      result['summary']['plain'])
        self.assertEqual(self.runner.report('h1')['members'][0]['status'], 'completed')

    def test_b61_a_default_capture_keeps_its_result_unchanged(self):
        self.pin_build(self.B61)
        self.native_run = self.captures()
        result = read_json(self.run_plan(self.plan(self.capture_spec()))['members'][0]['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 5)    # the five capture inputs alone
        for key in ('event_rows', 'event_rows_skipped'):
            self.assertNotIn(key, result['capture'])
            self.assertNotIn(key, result['summary']['capture'])
        self.assertNotIn('event rows', result['summary']['plain'])

    def test_b61_a_capture_with_every_switch_is_kept_and_says_all_three(self):
        self.pin_build(self.B61)
        said = []

        def every(member, unit):
            omitted = omit_account_rows(unit)[1]
            hourly = hourly_marks(unit)[1]
            said.append((omitted, hourly, live_event_rows(unit)[1]))
        self.native_run = self.captures(after=every)
        state = self.run_plan(self.plan(self.capture_spec(capture_account_rows=False, capture_marks_seconds=3600,
                                                          capture_event_rows='live')))
        self.assertEqual((state['status'], len(self.starts)), ('completed', 1))
        member, result = self.member(), read_json(state['members'][0]['result']['path'])
        self.assertEqual(result['status'], 'verified_holdup_test')
        self.assertTrue(all(result['checks'].values()))
        self.assertEqual(result['checks']['inputs_checked'], len(self.values) + 8)    # the five capture inputs and these three
        kept = result['capture']
        self.assertEqual(said, [(self.UNIT_ROWS, self.SKIPPED, self.NOT_WRITTEN)])
        self.assertEqual((kept['account_rows'], kept['account_rows_omitted'], kept['marks_seconds'], kept['marks_frames_skipped'],
                          kept['event_rows'], kept['event_rows_skipped']),
                         ('omitted', self.UNIT_ROWS, 3600, self.SKIPPED, 'live', self.NOT_WRITTEN))
        self.assertEqual(tuple(result['summary']['capture'][key] for key in ('account_rows', 'marks_seconds', 'event_rows')),
                         ('omitted', 3600, 'live'))
        self.assertIn('Sequence capture %s: %d deal row(s) in 1 sequence(s); account rows not written, as the test asked (%d omitted); '
                      'marks written hourly, as the test asked (%d minute frame(s) skipped); event rows written for live sequences '
                      'only, as the test asked (%d row(s) not written).'
                      % (member['capture']['capture_id'], self.UNIT_DEALS, self.UNIT_ROWS, self.SKIPPED, self.NOT_WRITTEN),
                      result['summary']['plain'])
        manifest = read_json(Path(kept['manifest_path']))       # laid out as the EA writes it: marks, then event rows, then account rows
        self.assertEqual(list(manifest['sampling'])[-6:], ['marksSeconds', 'marksFramesSkipped', 'eventRows', 'eventRowsSkipped',
                                                           'accountRows', 'accountRowsOmitted'])

    def live_in_one_place(self, member, unit):
        """The package says its event rows are live in its manifest only: completion.csv lost its two footers."""
        package, _ = live_event_rows(unit)
        completion = package / 'completion.csv'
        completion.write_text(''.join(line + '\n' for line in completion.read_text(encoding='utf-8').splitlines()
                                      if not line.startswith('event_rows')), encoding='utf-8')

    @staticmethod
    def live_counts_disagree(member, unit):
        """The two places say live with different counts of rows not written."""
        package, skipped = live_event_rows(unit)
        completion = package / 'completion.csv'
        completion.write_text(completion.read_text(encoding='utf-8').replace('event_rows_skipped,%d\n' % skipped,
                                                                             'event_rows_skipped,%d\n' % (skipped + 1)), encoding='utf-8')

    def test_b61_a_test_asking_for_live_event_rows_whose_capture_wrote_every_row_fails_closed(self):
        self.pin_build(self.B61)
        self.failed_capture(self.captures(), r'HOLDUP_CAPTURE: the test asked for a capture with live event rows \(capture_event_rows '
                            r'live\), but the capture does not say it wrote them live', spec=self.capture_spec(capture_event_rows='live'))

    UNREADABLE_EVENTS = (r'the sequence capture is missing or belongs to another attempt \(Sequence package unreadable: Sequence '
                         r'package event rows: the manifest says')

    def test_b61_live_event_rows_said_in_one_place_only_fail_closed(self):
        self.pin_build(self.B61)
        self.failed_capture(self.captures(after=self.live_in_one_place), self.UNREADABLE_EVENTS,
                            spec=self.capture_spec(capture_event_rows='live'))

    def test_b61_live_event_rows_whose_counts_disagree_fail_closed(self):
        self.pin_build(self.B61)
        self.failed_capture(self.captures(after=self.live_counts_disagree), self.UNREADABLE_EVENTS,
                            spec=self.capture_spec(capture_event_rows='live'))

    @staticmethod
    def live_keys_repeated(member, unit):
        """Codex goatai#3136 7605447059: completion.csv says all then live, and 99 then the true count, beside a manifest
        that says live with the true count (each key's last value would agree with the manifest)."""
        package, skipped = live_event_rows(unit)
        completion = package / 'completion.csv'
        completion.write_text(completion.read_text(encoding='utf-8').replace(
            'event_rows,live\nevent_rows_skipped,%d\n' % skipped,
            'event_rows,all\nevent_rows_skipped,99\nevent_rows,live\nevent_rows_skipped,%d\n' % skipped), encoding='utf-8')

    def test_b61_repeated_contradictory_event_rows_keys_fail_closed_end_to_end(self):
        self.pin_build(self.B61)
        self.failed_capture(self.captures(after=self.live_keys_repeated),
                            r'the sequence capture is missing or belongs to another attempt \(Sequence package unreadable: Sequence '
                            r'package event rows: completion.csv states event_rows, event_rows_skipped more than once',
                            spec=self.capture_spec(capture_event_rows='live'))

    def test_b61_a_default_capture_that_wrote_live_event_rows_fails_closed(self):
        self.failed_capture(self.captures(after=lambda member, unit: live_event_rows(unit)),
                            r'HOLDUP_CAPTURE: the capture says it wrote only its live event rows \(event_rows live\), but the test '
                            'did not ask for that')

    def test_b61_a_capture_with_hourly_marks_whose_package_also_says_live_fails_closed(self):
        # The claim is per switch: a package saying more than the test asked for fails, even beside a switch it did ask for.
        self.pin_build(self.B61)
        self.failed_capture(self.captures(after=lambda member, unit: (hourly_marks(unit), live_event_rows(unit))),
                            r'HOLDUP_CAPTURE: the capture says it wrote only its live event rows \(event_rows live\), but the test '
                            'did not ask for that', spec=self.capture_spec(capture_marks_seconds=3600))

    def test_b61_a_report_without_the_input_fails_closed(self):
        self.pin_build(self.B61)
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Event_Rows=None), after=lambda member, unit: live_event_rows(unit)),
                            r'the report does not list frozen input\(s\) Sequence_Export_Event_Rows',
                            spec=self.capture_spec(capture_event_rows='live'))

    def test_b61_a_report_that_ran_every_event_row_fails_closed(self):
        self.pin_build(self.B61)
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Event_Rows='all'), after=lambda member, unit: live_event_rows(unit)),
                            'MT5 ran different inputs than the frozen SET: Sequence_Export_Event_Rows frozen live, ran all',
                            spec=self.capture_spec(capture_event_rows='live'))

    def test_b61_a_default_capture_whose_report_ran_live_event_rows_fails_closed(self):
        # The pin (all) is what every other run gets; a report showing live (an inherited value) is refused.
        self.failed_capture(self.captures(printed=dict(Sequence_Export_Event_Rows='live')),
                            r'MT5 ran input\(s\) the frozen SET does not set, not at their default: Sequence_Export_Event_Rows ran live, '
                            'default all')

    def test_b61_a_plain_test_whose_report_ran_live_event_rows_fails_closed(self):
        def native(index):
            self.mt5_writes_report(index)
            path = self.report_path(self.member(index))
            text = path.read_bytes()[2:].decode('utf-16-le')
            original = [line for line in text.splitlines() if '<b>EA_Desc=' in line][0]
            row = ('\r\n   </tr>\r\n   <tr align="right">\r\n      <td nowrap colspan="3"></td>\r\n'
                   '      <td nowrap colspan="10" align="left"><b>Sequence_Export_Event_Rows=live</b></td>')
            path.write_bytes(b'\xff\xfe' + text.replace(original, original + row).encode('utf-16-le'))
        self.plain_failed(native, r'MT5 ran input\(s\) the frozen SET does not set, not at their default: '
                          'Sequence_Export_Event_Rows ran live, default all', self.spec_for())


if __name__ == '__main__':
    unittest.main()
