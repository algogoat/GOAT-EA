"""Hold-up test, the Prove step (goatai#1885, Claude-Mac APPROVE 5989126739): one frozen SET, one MT5 pass.

"Does round 3's exact winning SET hold on weeks it never saw?" A hold-up test runs each frozen SET as one
MT5 tester pass (Optimization=0, ForwardMode=0) over a chosen window ``[start, end)`` and reads the
result from MT5's own single-test report (studio_tester_report), never from EA output:

* **Frozen and hash-bound.** The plan names each SET by path and ``set_sha256``; prepare refuses other
  bytes. The frozen copy differs only in ``EA_Desc=<alias>`` (no ``@{mode=...}``, so the EA runs a plain
  test and writes no export, SeedFarming XML or batch state). The report's inputs must equal the frozen
  values one by one, so the result proves MT5 ran the bound bytes.
* **Refused before any effect:** a SET with an active search axis, ``RISK_NOT_CHOSEN`` and the
  risk-per-sequence rule (``validate_raw``), not standard operation (``Mode_Operation=9``), a GOAT starter,
  AI bias on (``Mode_Bias`` not ``Bias_Disabled``; rule 5), ``heldout_reveal`` (v1: the reveal waits for
  the native T3 proof), a window into the unfinished week, and any member that overlaps an active
  held-out lock of its strategy (GOAT-EA#145, again before every launch).
* **Demo lane only (v1).** It runs through ``goat.exe demo holdup-*`` on the broker-verified demo lane
  (demo account, Algo off, no positions or orders, owner STOP/TAKE, disk), with the seed lane's close,
  ``/config`` launch, one terminal slot and member-failure rules (studio_seed).
* **Writes nothing else.** No export, promotion, library, ledger or catalog write. Each member keeps
  ``<alias>.result.json`` (``goat-holdup-result-v1``), a copy of MT5's report and ``<alias>.deals.json``.
* **Evidence hint, never a ledger write.** ``relation`` says where the window sits against the SET's own
  selection exposure (the export header's BOOS/SAMPLE/FWD/FOOS, or a seed promotion's seed window):
  after -> catch-up L3 clean, before -> back-oos L2 clean, overlaps -> in-sample L0 contaminated,
  unknown -> back-oos L2 with contamination ``unknown`` (the phase-2 scorer treats unknown exactly like
  contaminated). Below 90 % MT5 history quality the result is kept with ``evidence: null`` and a reason.
* **An expected init refusal** (B57, C4: Claude-Mac goatai#2943 7298324950; spec docs/b55/BREAKOUT_SEQUENCE_SPEC.md 6.4
  check 1). A test with ``expect_init_refusal: true`` (a JSON boolean; anything else is refused) proves that the EA
  refuses the SET at OnInit natively. Prepare runs every check but the EA init mirror, then asks the mirror itself, which
  must refuse the SET with a rule GOAT can name and whose alert is a fixed text (else the plan is refused: a refusal the
  mirror does not name, such as a live-chart one, cannot be proven in the tester). After MT5 closes, the test is
  ``completed`` with a ``verified_init_refusal`` result only when the attempt's MT5 agent logs, read from the attempt's
  own launch start on (never a line before it, never a line another test already keeps: Codex P2 on GOAT-EA#367), hold
  that rule's alert, no other init refusal and no trade line, and MT5 wrote no report or one with no trade. Its evidence (the matched lines,
  any report's sha256) is kept create-only as ``<alias>.init-refusal.json``. Anything else fails closed: a test expected
  to refuse that runs is ``failed``, one with no proof and no report is ``missing_output`` (with the fast-fail rules).
  An ordinary test is unchanged: a SET the mirror refuses is refused at prepare, and a run without a result fails.
* **The EA's sequence capture** (GOAT-EA#340, the loser-prediction backcast: Claude-Mac goatai#2750 6869716658 path (i)).
  A test with ``capture: true`` (a JSON boolean; anything else is refused) runs the EA's own sequence capture over the
  hold-up window, exactly as a catch-up capture does (studio_catchup ``_member``): ``EA_Desc=<alias>@{mode=EXPORT}`` and
  ``Sequence_Export_*`` (id ``holdup-<nonce>-<n>``, the window, Model 4) in the startup config only, the frozen .set
  unchanged, and a source-inputs snapshot staged create-only in ``GOATSequencePending\\<id>`` (the export's own
  ``.goatseq\\source-inputs.set`` when it has one, else the frozen SET's bytes, as a build migration does). Refused at
  prepare: a Model other than 4, an expected init refusal, a SET without its own SAMPLE and FWD header windows, and a
  window that overlaps SAMPLE or FWD (the weeks the SET was fitted on); BOOS and FOOS may be overlapped and are labelled.
  After MT5 closes, the report is checked against the inputs the capture ran, the EA's unit (SET, CSV and ``.goatseq``
  with ``deals.csv``: ``sequence_id``, ``sequence_direction``) must be complete, its run id and requested window the
  test's, and its exported inputs the config's (``check_retest_inputs``); then it is moved create-only into
  ``<hold-up>\\<alias>\\`` and the result names it with its hashes, the window labels and MT5's history quality (below
  100 % real ticks is stated, never hidden). Anything else fails the test closed; a capture is never re-run under the
  same id (its namespace already holds ``run.csv``).
* **A capture without account rows** (B58; goatai loser-backcast prereg docs/preregs/loser-backcast-20261203.md section 8,
  storage item 6). A capture test may add ``capture_account_rows: false`` (a JSON boolean, only beside ``capture: true``;
  true or absent is the default capture): its startup config then also sets ``Sequence_Export_Account_Rows=false``, so the
  EA writes account.csv's header only and its rows no longer count toward the EA's 512 MiB capture bound; deals.csv and
  marks.csv are the default capture's. Refused at prepare, and again before its launch, unless the installed EA is a
  pinned build that declares the input (B58 on). At collection the package must say the rows were omitted, in its
  manifest and completion.csv with one count, beside an account.csv that is its header alone
  (studio_evidence.account_rows), and a default capture's must not, with account.csv holding rows; anything else fails
  the test closed. The result names ``account_rows: omitted`` and the count; a default capture's result is unchanged.
* **A headless test** (B58; Claude-Mac goatai#2943 7470056613). A plain test may add ``chart_headless: true`` (a JSON
  boolean; false or absent is the default): its startup config then also sets ``Chart_Headless=true``, the headless live
  switch, so a comparison runs the EA as the live charts do. Not beside ``capture`` or ``expect_init_refusal``. Refused
  at prepare, and again before its launch, unless the installed EA is a pinned build that declares the input (B58 on).
  The report must show ``Chart_Headless=true``; the result names ``chart_headless: true`` and its summary says so. A
  headless test is its own test beside a plain one of the same SET and window.
* **A capture with hourly marks** (B60; goatai loser-backcast prereg docs/preregs/loser-backcast-20261203.md section 15,
  entry 7). A capture test may add ``capture_marks_seconds: 3600`` (a JSON integer, 60 or 3600, never a boolean; only
  beside ``capture: true``; 60 or absent is the default capture): its startup config then also sets
  ``Sequence_Export_Marks_Seconds=3600``, so the EA writes its periodic "minute" frame (marks and account rows) only on
  hour ends, every skipped frame keeping its ordinal and row count; deals.csv, orders.csv and every event frame are the
  default capture's. Every other run pins 60. Refused at prepare, and again before its launch, unless the installed EA is
  a pinned build that declares the input (B60 on). At collection the package must say 3600 in its manifest and
  completion.csv with one count of skipped frames (studio_evidence.marks_interval), and a default capture's must say
  nothing; anything else fails the test closed. The result names ``marks_seconds: 3600`` and the count; a default
  capture's result is unchanged. It combines with ``capture_account_rows: false``. A capture with hourly marks is its own
  test beside a default capture; the catch-up re-base never measures one (studio_catchup_rebase MARKS_HOURLY).
* **A capture with live event rows** (B61; Claude-Mac goatai#3136 7601056465). A capture test may add
  ``capture_event_rows: "live"`` (a JSON string, "all" or "live"; only beside ``capture: true``; "all" or absent is the
  default capture): its startup config then also sets ``Sequence_Export_Event_Rows=live``, so an event frame writes a
  marks row only for a sequence live in it (logically active, holding lots, or with a lifecycle row or a deal since the
  previous event frame), every row not written keeping its ordinal and row count; deals.csv, orders.csv, lifecycle.csv, account.csv and every minute,
  tester_finished and deinit row are the default capture's. Every other run pins all. Refused at prepare, and again
  before its launch, unless the installed EA is a pinned build that declares the input (B61 on). At collection the
  package must say live in its manifest and completion.csv with one count of rows not written (studio_evidence
  .event_rows), and a default capture's must say nothing; anything else fails the test closed. The result names
  ``event_rows: live`` and the count; a default capture's result is unchanged. It combines with
  ``capture_account_rows: false`` and ``capture_marks_seconds: 3600``. A capture with live event rows is its own test
  beside a default capture; the catch-up re-base never measures one (studio_catchup_rebase EVENT_ROWS_LIVE).

``native_launch_qualified: false`` until the owner-lane T3 proof.
"""
import csv
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import time
import uuid

from campaign_ledger import sha
from studio_bridge import write_json
from studio_evidence import (ACCOUNT_ROWS_OMITTED, ACCOUNT_ROWS_WRITTEN, EVENT_ROWS_ALL, EVENT_ROWS_LIVE, MARKS_SECONDS_DEFAULT,
                             MARKS_SECONDS_HOURLY, account_csv_rows, parse_header, parse_stem, read_export, read_json_bounded,
                             server_msc)
import studio_fast_fail as fast_fail
from studio_heldout import HeldOutRefused
from studio_seed import SeedRunner, digest
from studio_seed_results import MAX_MANIFEST_BYTES, MAX_RESULT_BYTES, read_seed_json
from studio_strategy_attribution import variant_id
from studio_strategy_settings import read_values
from studio_template_tools import is_starter, source_bytes, validate_raw
import studio_tester_report as tester_report

MODE = 'HoldupTest'
RESULT_SCHEMA = 'goat-holdup-result-v1'
PLAN_KEYS = frozenset(('schema_version', 'job_timeout_seconds', 'tests'))
TEST_KEYS = frozenset(('set_path', 'set_sha256', 'window', 'tester'))
TEST_OPTIONAL = frozenset(('symbol', 'period', 'strategy_ref', 'expect_init_refusal', 'capture',
                           'capture_account_rows', 'chart_headless',
                           'capture_marks_seconds', 'capture_event_rows'))   # B57 (C4); GOAT-EA#340; B58; B58 headless; B60; B61
EXPECT_KEY = 'expect_init_refusal'                 # B57 (C4): the plan's boolean, and the member's expected rule
EXPECT_CODE = 'HOLDUP_EXPECT_INIT_REFUSAL'
CAPTURE_KEY = 'capture'                            # GOAT-EA#340: the plan's boolean, and the member's capture record
CAPTURE_CODE = 'HOLDUP_CAPTURE'
CAPTURE_MODEL = 4                                  # the EA's sequence capture runs only on real ticks (GoatTraceInit)
ACCOUNT_ROWS_KEY = 'capture_account_rows'          # B58: the plan's boolean; false omits the capture's account rows
ACCOUNT_ROWS_INPUT = 'Sequence_Export_Account_Rows'
ACCOUNT_ROWS_FIRST_BUILD = tester_report.RUNTIME_INPUT_FIRST_BUILD[ACCOUNT_ROWS_INPUT]   # B58: the first build that declares it
HEADLESS_KEY = 'chart_headless'                    # B58 headless: the plan's boolean; true runs the test with the switch on
HEADLESS_INPUT = 'Chart_Headless'
HEADLESS_CODE = 'HOLDUP_CHART_HEADLESS'
MARKS_KEY = 'capture_marks_seconds'                # B60: the plan's integer (60 or 3600); 3600 writes the capture's minute marks hourly
MARKS_INPUT = 'Sequence_Export_Marks_Seconds'
MARKS_FIRST_BUILD = tester_report.RUNTIME_INPUT_FIRST_BUILD[MARKS_INPUT]   # B60: the first build that declares it
EVENT_ROWS_KEY = 'capture_event_rows'              # B61: the plan's string (all or live); live writes only the live event rows
EVENT_ROWS_INPUT = 'Sequence_Export_Event_Rows'
EVENT_ROWS_FIRST_BUILD = tester_report.RUNTIME_INPUT_FIRST_BUILD[EVENT_ROWS_INPUT]   # B61: the first build that declares it
FITTED = ('SAMPLE', 'FWD')                         # the weeks an export was fitted on: never captured by a hold-up
MAX_SNAPSHOT = 1024 * 1024                         # the export's source-inputs.set, as studio_catchup reads it
SEQUENCE_COLUMNS = ('sequence_id', 'sequence_direction')
REFUSAL_STATUS = 'verified_init_refusal'
REFUSAL_SCHEMA = 'goat-holdup-init-refusal-v1'
TESTER_KEYS = frozenset(('Model', 'ExecutionMode', 'Deposit', 'Currency', 'Leverage'))
MAX_TESTS = 50
MAX_PUBLIC = 100
QUALITY_FLOOR = 90.0       # no evidence hint below this MT5 history quality (Claude-Mac; catch-up has no threshold)
OP_STANDARD = '9'
DAY = re.compile(r'\d{4}-\d{2}-\d{2}')
REVEAL_CODE = 'HELDOUT_REVEAL_NOT_IN_V1'
BIAS_CODE = 'HOLDUP_AI_BIAS_ON'
ROLES = dict(after_selection=('catch-up', 'L3', 'clean', []), before_selection=('back-oos', 'L2', 'clean', []),
             overlaps_selection=('in-sample', 'L0', 'contaminated', ['in-sample']), unknown=('back-oos', 'L2', 'unknown', []))
SAMPLING = {0: 'tick', 4: 'tick', 1: '1m-events'}
SCOPE = ('Hold-up test: one frozen SET, one MT5 pass on the chosen window. Not an export, never imported into the '
         'library by this command; record it with evidence.record. A few weeks is a small sample.')


def _day(value, label):
    if not isinstance(value, str) or not DAY.fullmatch(value):
        raise ValueError(label + ' must be a broker day YYYY-MM-DD')
    try:
        return date.fromisoformat(value)
    except ValueError:
        raise ValueError(label + ' is not a real day: ' + value) from None


def _mt5(day):
    return day.strftime('%Y.%m.%d')


def relation_of(window_start, window_end, exposure):
    """Where ``[window_start, window_end)`` sits against the SET's selection exposure ``[start, end)``."""
    if exposure is None:
        return 'unknown'
    if window_end <= exposure['start']:
        return 'before_selection'
    if window_start >= exposure['end']:
        return 'after_selection'
    return 'overlaps_selection'


def window_labels(window_start, window_end, windows):
    """GOAT-EA#340: where ``[window_start, window_end)`` sits against each of the SET's own header windows
    (``{kind: {start, end}}``, both days inclusive, as the EA writes them): ``before``, ``after`` or ``overlaps``."""
    labels = {}
    for kind, window in sorted(windows.items()):
        first, last = date.fromisoformat(window['start']), date.fromisoformat(window['end']) + timedelta(days=1)
        labels[kind] = 'before' if window_end <= first else 'after' if window_start >= last else 'overlaps'
    return labels


def expected_init_refusal(values, schema, label):
    """B57 (C4): the refusal a test with expect_init_refusal=true expects, from the controller's own init mirror
    (EA_INIT_RULES over every reachable value, as validate_strategy runs it): rule, EA lines and alert. Refuses the plan
    when the mirror accepts the SET, names no rule, or names one whose alert is not one fixed text (fail closed)."""
    from studio_ea_init_rules import EA_INIT_CODE, EA_INIT_RULES, check_ea_init
    from studio_strategy_settings import complete_appended_inputs
    try:
        check_ea_init(complete_appended_inputs(values, schema), schema)
    except ValueError as refusal:
        text = str(refusal)
        found = re.match(re.escape(EA_INIT_CODE) + r': .*? Rule (\w+) \(', text)
        rule = next((r for r in EA_INIT_RULES if found and r['id'] == found[1]), None)
        if rule is None:
            raise ValueError(EXPECT_CODE + ': ' + label + ': the init mirror refuses this SET, but not with a rule GOAT can name ('
                             + text[:300] + '); nothing is expected of an unnamed refusal') from None
        if '<date>' in rule['alert'] or ' / ' in rule['alert']:
            raise ValueError(EXPECT_CODE + ': ' + label + ': the expected rule ' + rule['id'] + "'s alert is not one fixed text, so its "
                             'refusal cannot be matched in MT5\'s logs; hold-up v1 proves fixed-alert rules only') from None
        return dict(rule=rule['id'], lines=list(rule['lines']), alert=rule['alert'], mirror=text[:1000])
    raise ValueError(EXPECT_CODE + ': ' + label + ': expect_init_refusal is true, but the controller\'s init mirror (EA_INIT_RULES) '
                     'accepts this SET at every reachable value, so no refusal can be expected of it. A hold-up proves only a '
                     'refusal the mirror names; a live-chart or chart-timeframe refusal (NOT_PORTED) cannot run in the tester.')


def _line_key(line):
    """One agent-log line's identity (Codex P2 on GOAT-EA#367): its agent, log day, timestamp, source and message, the
    fields every kept init-refusal record carries. Two identical lines in one log are one identity (never proof twice)."""
    return '\t'.join((line['agent'], line['day'], line['time'], line['source'], line['message']))


def evidence_hint(relation, *, quality, model, held_out_lock_id=None):
    """The ledger mapping the desktop's evidence.record applies (Claude-Mac answer 6), or (None, reason)."""
    if quality is None:
        return None, 'MT5 did not report its history quality, so this result is not offered as evidence.'
    if quality < QUALITY_FLOOR:
        return None, ('MT5 history quality was %g%%, below the %g%% floor, so this result is kept but not offered as '
                      'evidence.' % (quality, QUALITY_FLOOR))
    role, level, status, reasons = ROLES[relation]
    return dict(kind='prove', run_kind='single-pass', role=role, level=level,
                contamination=dict(status=status, reasons=list(reasons)), held_out_lock_id=held_out_lock_id,
                selection_used=relation == 'overlaps_selection', journal_ref_kind='holdup-result',
                metrics_source='tester-report', drawdown_sampling=SAMPLING.get(model), ai_trust='not-applicable',
                scorer_rule='contamination unknown is treated exactly like contaminated, never as clean'), None


class HoldupRunner(SeedRunner):
    """SeedRunner driver with hold-up members: one non-optimized MT5 pass of one frozen SET each."""
    OUTPUT_NOUN = 'Strategy Tester report'
    COMMAND_PREFIX = 'holdup'
    MEMBER_NOUN = 'test'
    ID_FLAG = '--holdup-id'

    def __init__(self, controller, *, process=None, clock=time.time, sleep=time.sleep, now=None):
        super().__init__(controller, process=process, clock=clock, sleep=sleep)
        self.base = controller.root / 'holdups'
        self.now = now
        # Hold-up tests run on the owner demo lane only (v1): next_step names goat.exe demo, never a studio
        # holdup-* command, which does not exist (Claude-Mac nit on GOAT-EA#197).
        self.cli_lane, self.next_step_budget = 'demo', 3600

    def path(self, batch_id):
        if not isinstance(batch_id, str) or not re.fullmatch('[A-Za-z0-9_-]{1,80}', batch_id):
            raise ValueError('Hold-up test ID must use 1..80 letters/digits/underscore/hyphen')
        return self.base / batch_id

    def report_dir(self):
        return Path(self.c.install['terminal_data_root']) / 'MQL5/Files/GOATStudio/HoldupReports'

    # ---- plan ----------------------------------------------------------------------------------------
    def _plan(self, plan):
        if isinstance(plan, dict) and 'heldout_reveal' in plan:
            raise HeldOutRefused(REVEAL_CODE, 'A held-out reveal does not run through hold-up test v1: the reveal is the most '
                                 'valuable held-out test and its runner must first pass the native T3 proof '
                                 '(native_launch_qualified). Remove heldout_reveal; v1.1 enables it.')
        if not isinstance(plan, dict) or set(plan) != PLAN_KEYS or plan['schema_version'] != 1:
            raise ValueError('Hold-up plan requires exactly schema_version:1, job_timeout_seconds and tests')
        if type(plan['job_timeout_seconds']) is not int or not 60 <= plan['job_timeout_seconds'] <= 86400:
            raise ValueError('job_timeout_seconds must be 60..86400')
        tests = plan['tests']
        if not isinstance(tests, list) or not 1 <= len(tests) <= MAX_TESTS:
            raise ValueError('tests must list 1..%d hold-up tests' % MAX_TESTS)
        return tests

    def _bias_off(self, values, label):
        definition = self.c.schema['inputs'].get('Mode_Bias')
        if definition is None:
            return
        disabled = (definition.get('enum_choices') or {}).get('Bias_Disabled')
        if disabled is None:
            raise ValueError(BIAS_CODE + ': the installed input schema has Mode_Bias but no Bias_Disabled choice, so AI '
                             'bias cannot be proven off; nothing is accepted')
        try:
            current = Decimal(values['Mode_Bias'].split('||')[0])
        except (KeyError, InvalidOperation):
            current = None
        if current != disabled:
            raise ValueError(BIAS_CODE + ': ' + label + ' runs with AI bias on (Mode_Bias=' + str(values.get('Mode_Bias')) + '). A '
                             'tester window with AI bias on is never verdict evidence, so hold-up test v1 runs only '
                             'Mode_Bias=Bias_Disabled (' + str(disabled) + ').')

    def _named(self, source, raw, label, test):
        """Symbol and period from the SET (export file name, or a seed promotion beside it) and the plan; they must agree."""
        sources = []
        stem = source.name[:-4] if source.name.lower().endswith('.set') else source.name
        named = parse_stem(stem)
        if named:
            sources.append(('export file name', named['symbol'], named['period']))
        promotion = self._promotion(source, raw)
        if promotion:
            window = promotion.get('seed_window') or {}
            sources.append(('seed promotion', window.get('symbol'), window.get('period')))
        if test.get('symbol') is not None or test.get('period') is not None:
            sources.append(('plan', test.get('symbol'), test.get('period')))
        if not sources:
            raise ValueError(label + ': the SET does not name its symbol and period (not an export or a seed promotion); give '
                             'symbol and period in the plan')
        symbols = {s for _, s, _ in sources if s is not None}
        periods = {p for _, _, p in sources if p is not None}
        if len(symbols) != 1 or len(periods) != 1:
            raise ValueError(label + ': symbol/period disagree between ' + '; '.join('%s %s %s' % item for item in sources))
        symbol, period = symbols.pop(), periods.pop()
        if not re.fullmatch(r'[A-Za-z0-9_.# -]{1,64}', symbol):
            raise ValueError(label + ': symbol cannot be used in a tester file name')
        return symbol, period, [name for name, _, _ in sources]

    @staticmethod
    def _promotion(source, raw):
        receipt = source.parent / 'promotion.json'
        try:
            value = read_json_bounded(receipt) if receipt.is_file() else None
        except (OSError, ValueError):
            return None
        if not isinstance(value, dict) or (value.get('fixed_set') or {}).get('sha256') != hashlib.sha256(raw).hexdigest():
            return None   # the receipt describes another file
        return value

    def _exposure(self, source, text, raw):
        """The SET's own selection exposure [start, end), or None when it cannot be known."""
        try:
            windows = parse_header(text)
        except ValueError:
            windows = {}
        if windows:
            start = min(date.fromisoformat(w['start']) for w in windows.values())
            end = max(date.fromisoformat(w['end']) for w in windows.values()) + timedelta(days=1)
            return dict(start=start, end=end, basis='export SET header (' + '/'.join(sorted(windows)) + ')',
                        windows={k: dict(start=w['start'], end=w['end']) for k, w in sorted(windows.items())})
        promotion = self._promotion(source, raw)
        window = (promotion or {}).get('seed_window') or {}
        try:
            start = date.fromisoformat(window['from_date'].replace('.', '-'))
            end = date.fromisoformat(window['to_date'].replace('.', '-'))
        except (KeyError, AttributeError, ValueError):
            return None
        return dict(start=start, end=end, basis='seed promotion (seed window)',
                    windows=dict(SEED=dict(start=start.isoformat(), end=end.isoformat())))

    def _refuse_without_account_rows_input(self, label, after=''):
        """B58: only an EA that declares Sequence_Export_Account_Rows can omit a capture's account rows. An older one runs
        the startup config without it, writes the rows and stops a long capture at its 512 MiB bound after hours of tester
        time, so a test asking for it is refused at prepare, and again before its launch, unless the installed EA is a
        pinned build from B58 on (an unpinned binary's inputs are not known: refused too). The build test is the pin
        rule's own (studio_tester_report.declares_runtime_input), so the two never disagree on which EA declares it."""
        declared, build = tester_report.declares_runtime_input(self.c.install, ACCOUNT_ROWS_INPUT)
        if not declared:
            raise ValueError(CAPTURE_CODE + ': %s: capture_account_rows false needs an EA that declares %s (build B%d or later); '
                             'the installed EA is %s%s' % (label, ACCOUNT_ROWS_INPUT, ACCOUNT_ROWS_FIRST_BUILD,
                                                          build or 'not a pinned GOAT build, so its inputs are not known', after))

    def _refuse_without_headless_input(self, label, after=''):
        """B58 headless: only an EA that declares Chart_Headless runs a test with the switch on. An older one runs the startup
        config without it and its report could not show the switch, so a test asking for it is refused at prepare, and again
        before its launch, unless the installed EA is a pinned build from B58 on (the pin rule's own build test,
        studio_tester_report.declares_runtime_input; an unpinned binary's inputs are not known: refused too)."""
        declared, build = tester_report.declares_runtime_input(self.c.install, HEADLESS_INPUT)
        if declared is not True:
            raise ValueError(HEADLESS_CODE + ': %s: chart_headless true needs an EA that declares %s (build B%d or later); '
                             'the installed EA is %s%s' % (label, HEADLESS_INPUT, tester_report.RUNTIME_INPUT_FIRST_BUILD[HEADLESS_INPUT],
                                                          build or 'not a pinned GOAT build, so its inputs are not known', after))

    def _refuse_without_marks_input(self, label, after=''):
        """B60: only an EA that declares Sequence_Export_Marks_Seconds can write a capture's minute marks hourly. An older
        one runs the startup config without it, writes every minute frame and stops a long capture at its 512 MiB bound
        after hours of tester time, so a test asking for it is refused at prepare, and again before its launch, unless the
        installed EA is a pinned build from B60 on (the pin rule's own build test, studio_tester_report.declares_runtime_input;
        an unpinned binary's inputs are not known: refused too)."""
        declared, build = tester_report.declares_runtime_input(self.c.install, MARKS_INPUT)
        if declared is not True:   # B60: a pinned build before B60, or one whose build cannot be stated
            raise ValueError(CAPTURE_CODE + ': %s: capture_marks_seconds %d needs an EA that declares %s (build B%d or later); '
                             'the installed EA is %s%s' % (label, MARKS_SECONDS_HOURLY, MARKS_INPUT, MARKS_FIRST_BUILD,
                                                          build or 'not a pinned GOAT build, so its inputs are not known', after))

    def _refuse_without_event_rows_input(self, label, after=''):
        """B61: only an EA that declares Sequence_Export_Event_Rows can leave a capture's non-live event rows out. An older
        one runs the startup config without it and writes every event row, so a test asking for it is refused at prepare,
        and again before its launch, unless the installed EA is a pinned build from B61 on (the pin rule's own build test,
        studio_tester_report.declares_runtime_input; an unpinned binary's inputs are not known: refused too)."""
        declared, build = tester_report.declares_runtime_input(self.c.install, EVENT_ROWS_INPUT)
        if declared is not True:   # B61: a pinned build before B61, or one whose build cannot be stated
            raise ValueError(CAPTURE_CODE + ': %s: capture_event_rows %s needs an EA that declares %s (build B%d or later); '
                             'the installed EA is %s%s' % (label, EVENT_ROWS_LIVE, EVENT_ROWS_INPUT, EVENT_ROWS_FIRST_BUILD,
                                                          build or 'not a pinned GOAT build, so its inputs are not known', after))

    def _capture(self, label, alias, nonce, index, source, raw, exposure, start, end, tester, account_rows=True,
                 marks_seconds=MARKS_SECONDS_DEFAULT, event_rows=EVENT_ROWS_ALL):
        """GOAT-EA#340: one capture test's record and source-inputs snapshot, or a refusal before any write.

        The window must miss the SET's own SAMPLE and FWD (the weeks it was fitted on), so the SET must carry them (an export
        header); BOOS and FOOS may be overlapped and are labelled. The inputs are the catch-up capture's (studio_catchup
        ``_member``), with no window metadata in ``EA_Desc``: the export's windows do not describe a hold-up window, so the EA
        labels none. MT5 and the EA are not long-path aware, so their capture paths must stay plain (as a catch-up's).
        B58: ``account_rows`` False adds Sequence_Export_Account_Rows=false and records ``account_rows: omitted``; the
        default capture's record is unchanged. B60: ``marks_seconds`` 3600 adds Sequence_Export_Marks_Seconds=3600 and
        records ``marks_seconds: 3600``; the default capture's record is unchanged. B61: ``event_rows`` live adds
        Sequence_Export_Event_Rows=live and records ``event_rows: live``; the default capture's record is unchanged."""
        from studio_catchup import MAX_PATH, OUTPUT_PATH_ROOM, attempt_token
        windows = (exposure or {}).get('windows') or {}
        if not str((exposure or {}).get('basis') or '').startswith('export SET header') or not set(FITTED) <= set(windows):
            raise ValueError(CAPTURE_CODE + ': ' + label + ": a capture test needs the SET's own SAMPLE and FWD windows (an export "
                             'SET header) to prove its window misses the weeks the SET was fitted on; this SET names '
                             + (', '.join(sorted(windows)) or 'none'))
        labels = window_labels(start, end, windows)
        fitted = [kind for kind in FITTED if labels[kind] == 'overlaps']
        if fitted:
            raise ValueError(CAPTURE_CODE + ': %s: the window [%s, %s) overlaps the SET\'s %s, the weeks it was fitted on; a capture '
                             'test runs only outside SAMPLE and FWD' % (label, start.isoformat(), end.isoformat(), ' and '.join(
                                 '%s %s..%s' % (kind, windows[kind]['start'], windows[kind]['end']) for kind in fitted)))
        capture_id = 'holdup-' + nonce + '-' + str(index + 1).zfill(5)
        token = attempt_token(capture_id)
        common = Path(self.c.install['common_files_root'])
        for path, room, what in ((common / 'GOATSequencePending' / capture_id / 'source-inputs.set', 0, 'capture inputs'),
                                 (common / 'TEMP' / 'SQ' / token, 1 + OUTPUT_PATH_ROOM, "EA's sequence unit")):
            if len(os.path.abspath(path)) + room > MAX_PATH:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': the %s path in Common Files would pass the %d-character limit MT5 '
                                 'and the EA can use (%s)' % (what, MAX_PATH, path))
        # The export's own snapshot when it has one (as a catch-up capture), else the frozen SET's bytes (as a build migration).
        sibling = source.with_name(source.name[:-4] + '.goatseq') / 'source-inputs.set' if source.name.lower().endswith('.set') else None
        try:
            found = sibling is not None and sibling.is_file() and sibling.stat().st_size <= MAX_SNAPSHOT
            snapshot, origin = (sibling.read_bytes(), 'capture') if found else (raw, 'original_set')
        except OSError:
            snapshot, origin = raw, 'original_set'
        inputs = dict(EA_Desc=alias + '@{mode=EXPORT}', Sequence_Export_Enabled='true', Sequence_Export_Id=capture_id,
                      Sequence_Export_Start=tester['FromDate'], Sequence_Export_End=tester['ToDate'],
                      Sequence_Export_Model=str(CAPTURE_MODEL))
        if not account_rows:   # B58: account.csv's header only (GOAT_SequenceExport.mqh); every other run pins true
            inputs[ACCOUNT_ROWS_INPUT] = 'false'
        if marks_seconds != MARKS_SECONDS_DEFAULT:   # B60: the minute frame on hour ends only (GOAT_SequenceExport.mqh); every other run pins 60
            inputs[MARKS_INPUT] = str(marks_seconds)
        if event_rows != EVENT_ROWS_ALL:   # B61: an event frame's live rows only (GOAT_SequenceExport.mqh); every other run pins all
            inputs[EVENT_ROWS_INPUT] = event_rows
        record = dict(capture_id=capture_id, attempt_token=token, inputs=inputs, window_labels=labels,
                      source_inputs_origin=origin, source_inputs_sha256=hashlib.sha256(snapshot).hexdigest())
        if not account_rows:
            record['account_rows'] = ACCOUNT_ROWS_OMITTED
        if marks_seconds != MARKS_SECONDS_DEFAULT:
            record['marks_seconds'] = marks_seconds   # B60
        if event_rows != EVENT_ROWS_ALL:
            record['event_rows'] = event_rows   # B61
        return record, snapshot

    def _freeze(self, root, plan):
        tests = self._plan(plan)
        from studio_installed_build import refuse_pre_b38
        refuse_pre_b38(self.c.install)   # a pre-B38 EA: update it first (goatai#2350 6089668580)
        from studio_catchup import _validate_single_pass
        from studio_evidence_end import auto
        from studio_strategy_attribution import validate_ref
        install, account = self.c.install, self.c.session['account']
        latest_end = date.fromisoformat(auto(self.now)['iso']) + timedelta(days=1)
        nonce = uuid.uuid4().hex[:16]
        members, payloads, identities = [], [], set()
        # An export of a batch closed with exclude (studio_batch_close) is never re-tested, as in catch-up.
        from studio_batch_close import excluded_source, exclusions
        from studio_refusal import Refusal
        markers = exclusions(self.c.root)
        for index, test in enumerate(tests):
            label = 'Test %d' % (index + 1)
            if not isinstance(test, dict) or not TEST_KEYS <= set(test) or set(test) - TEST_KEYS - TEST_OPTIONAL:
                raise ValueError(label + ' requires set_path, set_sha256, window and tester (optional: symbol, period, strategy_ref, '
                                 'expect_init_refusal, capture, capture_account_rows, chart_headless, capture_marks_seconds, '
                                 'capture_event_rows)')
            # B57 (C4): a JSON boolean only (a string, number or null is malformed); false is an ordinary test.
            expect = test.get(EXPECT_KEY, False)
            if type(expect) is not bool:
                raise ValueError(EXPECT_CODE + ': ' + label + ': expect_init_refusal must be true or false, not ' + repr(expect)[:60])
            # GOAT-EA#340: the EA's sequence capture, a JSON boolean too; false is an ordinary test.
            capture = test.get(CAPTURE_KEY, False)
            if type(capture) is not bool:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture must be true or false, not ' + repr(capture)[:60])
            if capture and expect:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': a test expected to refuse at init never trades, so it has no '
                                 'sequence to capture; ask for one or the other')
            # B58: the capture's account rows, a JSON boolean too and only beside capture: true; true is the default capture.
            account_rows = test.get(ACCOUNT_ROWS_KEY, True)
            if type(account_rows) is not bool:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture_account_rows must be true or false, not ' + repr(account_rows)[:60])
            if ACCOUNT_ROWS_KEY in test and not capture:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture_account_rows applies only to a capture test (capture: true)')
            if not account_rows:
                self._refuse_without_account_rows_input(label)
            # B60: the capture's marks interval, a JSON integer (a boolean is not one), 60 or 3600 only, and only beside
            # capture: true; 60 is the default capture.
            marks_seconds = test.get(MARKS_KEY, MARKS_SECONDS_DEFAULT)
            if type(marks_seconds) is not int or marks_seconds not in (MARKS_SECONDS_DEFAULT, MARKS_SECONDS_HOURLY):
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture_marks_seconds must be 60 or 3600, not ' + repr(marks_seconds)[:60])
            if MARKS_KEY in test and not capture:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture_marks_seconds applies only to a capture test (capture: true)')
            if marks_seconds != MARKS_SECONDS_DEFAULT:
                self._refuse_without_marks_input(label)
            # B61: the capture's event rows, a JSON string, "all" or "live" only (exactly: the EA compares the text), and only
            # beside capture: true; "all" is the default capture.
            event_rows = test.get(EVENT_ROWS_KEY, EVENT_ROWS_ALL)
            if type(event_rows) is not str or event_rows not in (EVENT_ROWS_ALL, EVENT_ROWS_LIVE):
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture_event_rows must be "all" or "live", not ' + repr(event_rows)[:60])
            if EVENT_ROWS_KEY in test and not capture:
                raise ValueError(CAPTURE_CODE + ': ' + label + ': capture_event_rows applies only to a capture test (capture: true)')
            if event_rows != EVENT_ROWS_ALL:
                self._refuse_without_event_rows_input(label)
            # B58 headless: the live switch, a JSON boolean too and only on a plain test; true sets Chart_Headless=true.
            headless = test.get(HEADLESS_KEY, False)
            if type(headless) is not bool:
                raise ValueError(HEADLESS_CODE + ': ' + label + ': chart_headless must be true or false, not ' + repr(headless)[:60])
            if headless and (capture or expect):
                raise ValueError(HEADLESS_CODE + ': ' + label + ': chart_headless applies only to a plain test (not beside capture '
                                 'or expect_init_refusal)')
            if headless:
                self._refuse_without_headless_input(label)
            strategy_ref = validate_ref(test.get('strategy_ref'), label)
            if not isinstance(test['set_path'], str) or not Path(test['set_path']).is_absolute():
                raise ValueError(label + ': set_path must be an absolute .set path')
            if not isinstance(test['set_sha256'], str) or not re.fullmatch('[0-9a-f]{64}', test['set_sha256']):
                raise ValueError(label + ': set_sha256 must be the 64-hex sha256 of the frozen SET')
            source, raw, text = source_bytes(test['set_path'])
            actual = hashlib.sha256(raw).hexdigest()
            if actual != test['set_sha256']:
                raise ValueError(label + ': ' + str(source) + ' is not the frozen SET: its sha256 is ' + actual + ', the plan binds '
                                 + test['set_sha256'] + '. Nothing was prepared.')
            excluded = excluded_source(markers, source, actual)
            if excluded is not None:
                raise Refusal(label + ': ' + str(source) + ' is an export of batch ' + excluded['batch_id'] + ', closed with exclude ('
                              + str(excluded['reason']) + '); an excluded export is never re-tested. Nothing was prepared.',
                              'HOLDUP_SOURCE_EXCLUDED', batch_id=excluded['batch_id'], set_sha256=actual)
            # RISK_NOT_CHOSEN, risk per sequence, schema; B57 (C4): an expected refusal skips only the init mirror here, which
            # expected_init_refusal then asks itself and which must refuse.
            valid = validate_raw(raw, self.c.schema, self.c.policy, ea_init=not expect)
            if valid['active_axes']:
                raise ValueError(label + ': a hold-up test runs one frozen SET, but this SET still searches ' + ', '.join(
                    sorted(valid['active_axes'])) + '. Freeze one candidate first (seed-promote fixed.set or an export).')
            values = read_values(raw)
            if values.get('Mode_Operation') != OP_STANDARD:
                raise ValueError(label + ': the SET is not in standard operation mode (Mode_Operation=9)')
            if is_starter(values):
                raise ValueError(label + ': a GOAT starter SET is a blank, not a strategy; build the idea with build-set first')
            self._bias_off(values, label)
            expected = expected_init_refusal(values, self.c.schema, label) if expect else None   # B57 (C4)
            symbol, period, named_by = self._named(source, raw, label, test)
            window = test['window']
            if not isinstance(window, dict) or not {'start', 'end'} <= set(window) or set(window) - {'start', 'end', 'split'}:
                raise ValueError(label + ': window is {start, end[, split]} in broker days, half-open [start, end)')
            start = _day(window['start'], label + ' window.start')
            end = latest_end if window['end'] == 'auto' else _day(window['end'], label + ' window.end')
            if not start < end:
                raise ValueError(label + ': window.start must be before window.end')
            if end > latest_end:
                raise ValueError(label + ': window.end %s reaches into the unfinished week; the latest end is %s (the day after '
                                 'the last closed Friday), or use "auto"' % (end.isoformat(), latest_end.isoformat()))
            split = None
            if window.get('split') is not None:
                split = _day(window['split'], label + ' window.split')
                if not start < split < end:
                    raise ValueError(label + ': window.split must fall inside the window')
            facts = test['tester']
            if not isinstance(facts, dict) or set(facts) != TESTER_KEYS:
                raise ValueError(label + ': tester must give exactly Model, ExecutionMode, Deposit, Currency and Leverage')
            if type(facts['ExecutionMode']) is not int or not 0 <= facts['ExecutionMode'] <= 600000:
                raise ValueError(label + ': ExecutionMode must be a fixed delay 0..600000 ms (a random delay cannot reproduce)')
            if type(facts['Deposit']) not in (int, float) or not facts['Deposit'] > 0:
                raise ValueError(label + ': Deposit must be a positive number')
            alias = 'H' + nonce + '_' + str(index + 1).zfill(5)
            tester = dict(Expert=install['ea_relative_path'], Symbol=symbol, Period=period, Model=facts['Model'],
                          ExecutionMode=facts['ExecutionMode'], Optimization=0, FromDate=_mt5(start), ToDate=_mt5(end), ForwardMode=0,
                          Deposit=facts['Deposit'], Currency=facts['Currency'], Leverage=facts['Leverage'], UseLocal=1, UseRemote=0,
                          UseCloud=0, Visual=0, ShutdownTerminal=1, ReplaceReport=0,
                          Report='MQL5\\Files\\GOATStudio\\HoldupReports\\' + alias + '.htm')
            _validate_single_pass(tester)
            if capture and facts['Model'] != CAPTURE_MODEL:
                raise ValueError(CAPTURE_CODE + ': ' + label + ": the EA's sequence capture runs only on real ticks (Model 4), as a "
                                 'catch-up capture does; this test asks Model %r' % (facts['Model'],))
            frozen_text, count = re.subn(r'(?m)^EA_Desc=[^\r\n]*', lambda _: 'EA_Desc=' + alias, text)
            if count != 1:
                raise ValueError(label + ': the SET needs exactly one EA_Desc line')
            frozen = b'\xff\xfe' + frozen_text.encode('utf-16-le')
            frozen_values = read_values(frozen)
            if {k: v for k, v in frozen_values.items() if k != 'EA_Desc'} != {k: v for k, v in values.items() if k != 'EA_Desc'}:
                raise ValueError(label + ': freezing changed a trading value')
            # A capture test is its own test beside a plain one of the same SET and window (GOAT-EA#340); a plain test's
            # identity is unchanged. B58: so is a capture without account rows beside a default capture, whose identity is
            # unchanged.
            identity = sha([variant_id(values), symbol, period, tester['FromDate'], tester['ToDate'], split and split.isoformat(), facts]
                           + (['capture'] if capture else []) + ([] if account_rows else ['account_rows_off'])
                           + (['chart_headless'] if headless else [])   # B58 headless: its own test; a plain test's identity is unchanged
                           + ([] if marks_seconds == MARKS_SECONDS_DEFAULT else ['marks_seconds_%d' % marks_seconds])   # B60: so is a default capture's
                           + ([] if event_rows == EVENT_ROWS_ALL else ['event_rows_' + event_rows]))   # B61: and again
            if identity in identities:
                raise ValueError(label + ' repeats another test (same values, symbol, period, window and tester)')
            identities.add(identity)
            exposure = self._exposure(source, text, raw)
            relation = relation_of(start, end, exposure)
            run_values, capture_record, snapshot = frozen_values, None, None
            if capture:   # GOAT-EA#340: refused here unless the window misses SAMPLE and FWD; nothing is written yet
                capture_record, snapshot = self._capture(label, alias, nonce, index, source, raw, exposure, start, end, tester,
                                                         account_rows, marks_seconds, event_rows)
                run_values = dict(frozen_values, **capture_record['inputs'])
            if headless:   # B58 headless: set in this test's startup config only; the .set and its sha stay the frozen bytes
                run_values = dict(run_values, **{HEADLESS_INPUT: 'true'})
            # [Charts]: every member runs MT5 on GOAT Research, never the monitor profile (studio_research_profile).
            # [TesterInputs]: the frozen values (with a capture test's export inputs), then every input this build declares
            # that the SET omits, pinned to its compiled default. MT5 runs an omitted input at the value the terminal last
            # used, so without this a run inherits another run's state (GOAT-EA#250: sequence export ON under an earlier
            # catch-up's id). The .set file and its sha stay the frozen bytes; only the startup config carries the pins.
            tester_inputs = dict(run_values, **tester_report.omitted_input_defaults(run_values, self.c.schema))
            sections = {'Common': {'Login': account['login'], 'Server': account['server']}, 'Charts': {'ProfileLast': 'GOAT Research'},
                        'Experts': {'Enabled': 0, 'AllowLiveTrading': 0}, 'Tester': tester, 'TesterInputs': tester_inputs}
            ini = ''
            for section, items in sections.items():
                ini += '[' + section + ']\r\n'
                for key, value in items.items():
                    if any(c in str(value) for c in '\r\n\x00'):
                        raise ValueError(label + ': unsafe startup value ' + key)
                    ini += key + '=' + str(value) + '\r\n'
            config = ini.encode('utf-16')
            set_path = root / (alias + '.set')
            config_path = Path(install['terminal_data_root']) / 'config/GOATStudio/Holdups' / (alias + '.ini')
            member = dict(member_id=identity, index=index, alias=alias, account=account, tester=tester, frame_target=1,
                          source_path=str(source), source_sha256=actual, set_path=str(set_path),
                          set_sha256=hashlib.sha256(frozen).hexdigest(), config_path=str(config_path),
                          config_sha256=hashlib.sha256(config).hexdigest(), values=frozen_values, variant_id=variant_id(values),
                          window=dict(start=start.isoformat(), end=end.isoformat(), split=split and split.isoformat(),
                                      end_requested=window['end']),
                          named_by=named_by,
                          relation=dict(relation=relation, basis=(exposure or {}).get('basis'),
                                        exposure=None if exposure is None else dict(start=exposure['start'].isoformat(),
                                                                                    end=exposure['end'].isoformat()),
                                        windows=(exposure or {}).get('windows')))
            if strategy_ref is not None:
                member['strategy_ref'] = strategy_ref
            if expected is not None:
                member[EXPECT_KEY] = expected   # B57 (C4): the rule, its EA lines and its alert; only these members carry the key
            if headless:
                member[HEADLESS_KEY] = True     # B58 headless: only these members carry the key
            payloads.extend([(set_path, frozen), (config_path, config)])
            if capture_record is not None:
                # GOAT-EA#340: only capture members carry the key; the snapshot is kept create-only beside the frozen SET.
                staged = root / (alias + '.source-inputs.set')
                member[CAPTURE_KEY] = dict(capture_record, source_inputs_path=str(staged))
                payloads.append((staged, snapshot))
            members.append(member)
        # Held-out lock (GOAT-EA#145): no member of a locked strategy may read its window (again before each launch).
        from studio_heldout_guard import check_seed_jobs
        check_seed_jobs(self.c, plan, members)
        return members, payloads

    def validate(self, plan):
        """Non-executing check of a hold-up plan and every SET it names: no file, process or terminal effect."""
        members, _ = self._freeze(self.base / 'validation-only', plan)
        return dict(schema_version=1, valid=True, writes=False, native_launch_qualified=False, mode=MODE, plan_sha256=sha(plan),
                    test_count=len(members), tests=[self._preview(m) for m in members[:MAX_PUBLIC]])

    @staticmethod
    def _preview(member):
        tester = member['tester']
        preview = dict(alias=member['alias'], symbol=tester['Symbol'], period=tester['Period'], model=tester['Model'],
                       window=member['window'], relation=member['relation']['relation'], relation_basis=member['relation']['basis'],
                       source_path=member['source_path'], source_sha256=member['source_sha256'], named_by=member['named_by'])
        if member.get(EXPECT_KEY):   # B57 (C4)
            preview[EXPECT_KEY] = dict(rule=member[EXPECT_KEY]['rule'], alert=member[EXPECT_KEY]['alert'])
        if member.get(CAPTURE_KEY):  # GOAT-EA#340
            capture = member[CAPTURE_KEY]
            preview[CAPTURE_KEY] = dict(capture_id=capture['capture_id'], window_labels=capture['window_labels'],
                                        source_inputs_origin=capture['source_inputs_origin'])
            if capture.get('account_rows'):   # B58: only a capture without account rows says so
                preview[CAPTURE_KEY]['account_rows'] = capture['account_rows']
            if capture.get('marks_seconds'):  # B60: only a capture with hourly marks says so
                preview[CAPTURE_KEY]['marks_seconds'] = capture['marks_seconds']
            if capture.get('event_rows'):     # B61: only a capture with live event rows says so
                preview[CAPTURE_KEY]['event_rows'] = capture['event_rows']
        if member.get(HEADLESS_KEY):    # B58 headless
            preview[HEADLESS_KEY] = True
        return preview

    def prepare(self, batch_id, plan):
        root = self.path(batch_id)
        if root.exists():
            _, old, _ = self._read(batch_id)
            if old['plan_sha256'] != sha(plan):
                raise ValueError('Hold-up test ID already belongs to a different plan; choose a new ID')
            return self.status(batch_id)
        members, payloads = self._freeze(root, plan)
        manifest = dict(schema_version=1, batch_id=batch_id, installation_sha256=sha(self.c.install), schema_sha256=sha(self.c.schema),
                        plan_sha256=sha(plan), plan=plan, created_unix=self.clock(), members=members, mode=MODE,
                        native_launch_qualified=False)
        if len(json.dumps(manifest).encode('utf-8')) > MAX_MANIFEST_BYTES:
            raise ValueError('Hold-up manifest exceeds 128 MiB; split the plan')
        root.mkdir(parents=True, exist_ok=False)
        self.report_dir().mkdir(parents=True, exist_ok=True)
        for path, raw in payloads:
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open('xb') as stream:
                stream.write(raw)
        write_json(root / 'manifest.json', manifest)
        state = dict(schema_version=1, batch_id=batch_id, manifest_sha256=digest(root / 'manifest.json'), status='prepared', generation=None,
                     members=[dict(member_id=m['member_id'], alias=m['alias'], status='pending', attempts=0, result=None) for m in members])
        self._save(root, state)
        return self.status(batch_id) | dict(preview=[self._preview(m) for m in members[:MAX_PUBLIC]])

    # ---- native hooks ---------------------------------------------------------------------------------
    def _verify_prepared(self, batch_id, manifest):
        """Hold-up members are single Optimization=0 passes with no axes. A package prepared before the input pins
        (GOAT-EA#250, e.g. audit-1018-exp03) is refused before any process effect: its configs would inherit stale values."""
        tester_report.refuse_unpinned_package(batch_id, manifest['members'], self.c.schema, self.COMMAND_PREFIX, self.c.install)

    def _outputs(self, member):
        path = self.report_dir() / (member['alias'] + '.htm')
        return [path] if path.is_file() else []

    def _own_output(self, spec, item):
        """The member's own report, in HoldupReports, not a link, written after its start. (path, reason)."""
        paths = self._outputs(spec)
        if not paths:
            return None, 'No report from this test exists; nothing is inferred'
        path = paths[0]
        try:
            if path.is_symlink() or not path.is_file():
                return None, 'The test report is a link or not a regular file'
            if path.resolve().parent != self.report_dir().resolve():
                return None, 'The test report is outside its report folder'
            if path.stat().st_mtime < item.get('started_unix', 0) - 2:
                return None, 'The test report predates its start'
        except OSError as exc:
            return None, 'The test report cannot be read (' + str(exc) + ')'
        return path, None

    @staticmethod
    def _retain(raw, target):
        """Create-only write into the hold-up folder; an existing file must be exactly these bytes."""
        if target.exists():
            if target.read_bytes() != raw:
                raise ValueError('A different retained copy already exists: ' + target.name)
            return
        with target.open('xb') as stream:
            stream.write(raw); stream.flush(); os.fsync(stream.fileno())

    def _read(self, batch_id):
        """The seed checks, plus each completed test's retained deal list (Codex P2 on GOAT-EA#161)."""
        root, manifest, state = super()._read(batch_id)
        for item in state['members']:
            if item.get('result'):
                result = read_seed_json(item['result']['path'], MAX_RESULT_BYTES)
                if result.get('status') == REFUSAL_STATUS:
                    # B57 (C4): no deal list; the evidence file is checked by SeedRunner._read (xml_path), a kept report here.
                    kept = (result.get('init_refusal') or {}).get('report') or {}
                    if kept.get('copy_path') and (Path(kept['copy_path']).parent != root or digest(kept['copy_path']) != kept['sha256']):
                        raise ValueError('Retained hold-up init-refusal report changed: ' + item['alias'])
                    continue
                deals = Path(result['deals_path'])
                if deals.parent != root or not deals.is_file() or digest(deals) != result['deals_sha256']:
                    raise ValueError('Retained hold-up deal list changed: ' + item['alias'])
                captured = result.get(CAPTURE_KEY)
                if captured:   # GOAT-EA#340: the moved unit, checked like the deal list on every read
                    from studio_catchup import plain
                    folder = Path(plain(captured['folder']))
                    for field in ('manifest', 'deals', 'set'):
                        path = Path(captured[field + '_path'])
                        if folder.parent != root or not plain(path).startswith(str(folder) + os.sep) or not path.is_file() \
                                or digest(path) != captured[field + '_sha256']:
                            raise ValueError('Retained hold-up capture changed: ' + item['alias'] + ' (' + field + ')')
        return root, manifest, state

    # ---- GOAT-EA#340: the EA's sequence capture -------------------------------------------------------
    def _pending(self, capture):
        """The EA's capture namespace (GoatTraceInit): Common Files\\GOATSequencePending\\<capture id>."""
        return Path(self.c.install['common_files_root']) / 'GOATSequencePending' / capture['capture_id']

    def _units(self, capture):
        """The EA's unit SETs in this capture's attempt folder (Common Files\\TEMP\\SQ\\<token>, studio_catchup)."""
        folder = Path(self.c.install['common_files_root']) / 'TEMP' / 'SQ' / capture['attempt_token']
        return sorted(p for p in folder.glob('*.set') if p.is_file()) if folder.is_dir() else []

    def _retry_blocked(self, spec):
        """A capture test whose first attempt already wrote its native capture cannot be re-run under the same capture id
        (GoatTraceInit refuses a namespace holding run.csv), as a catch-up capture (Codex P2 on GOAT-EA#363)."""
        capture = spec.get(CAPTURE_KEY)
        if capture and (self._pending(capture) / 'run.csv').exists():
            return ('its EA had already written its native capture (GOATSequencePending\\%s\\run.csv) and a re-run under the same '
                    'capture id is refused' % capture['capture_id'])
        return None

    def _stray_output(self, root, spec):
        """A pending capture test's output before its start also includes its native capture and any unit of its attempt."""
        found = super()._stray_output(root, spec)
        capture = spec.get(CAPTURE_KEY)
        if capture:
            run = self._pending(capture) / 'run.csv'
            found += ([str(run)] if run.exists() else []) + [str(p) for p in self._units(capture)]
        return found

    def _stage_capture(self, spec):
        """Stage the EA's source-inputs snapshot (GoatTraceInit refuses without it), create-only, before any process effect."""
        capture = spec[CAPTURE_KEY]
        raw = Path(capture['source_inputs_path']).read_bytes()
        if hashlib.sha256(raw).hexdigest() != capture['source_inputs_sha256']:
            raise ValueError(CAPTURE_CODE + ': the frozen capture inputs changed since prepare: ' + capture['source_inputs_path'])
        pending = self._pending(capture)
        target = pending / 'source-inputs.set'
        if (pending / 'run.csv').exists():
            raise ValueError(CAPTURE_CODE + ': the capture namespace %s already holds a native capture; a capture id is never '
                             're-run' % capture['capture_id'])
        if target.exists():
            if target.read_bytes() != raw:
                raise ValueError(CAPTURE_CODE + ': the capture namespace %s already holds different inputs' % capture['capture_id'])
            return
        pending.mkdir(parents=True, exist_ok=True)
        with target.open('xb') as stream:
            stream.write(raw)

    def _collect_capture(self, spec, report, root):
        """The EA's unit of one capture test: checked like a catch-up capture, then moved create-only into
        ``<hold-up>\\<alias>\\``. An earlier interrupted collection that already moved it is read where it lies."""
        from studio_catchup import CatchupRunner, OUTPUT_PATH_ROOM, _tester_inputs_section, check_retest_inputs, io_path
        capture, tester = spec[CAPTURE_KEY], spec['tester']
        folder = io_path(root / spec['alias'], OUTPUT_PATH_ROOM)
        units = self._units(capture)
        if not units and folder.is_dir():
            units = sorted(p for p in folder.glob('*.set') if p.is_file())
        if len(units) != 1:
            raise ValueError(CAPTURE_CODE + ': expected exactly one sequence unit from the capture pass (Common Files\\TEMP\\SQ\\%s), '
                             'found %d' % (capture['attempt_token'], len(units)))
        unit = units[0]
        retest = read_export(unit)
        if (retest['symbol'], retest['period'], retest['alias']) != (tester['Symbol'], tester['Period'], spec['alias']):
            raise ValueError(CAPTURE_CODE + ': the sequence unit names %s %s %s, not this test' % (retest['symbol'], retest['period'], retest['alias']))
        sequence = retest.get('capture')
        if not sequence or sequence['run_id'] != capture['capture_id']:
            raise ValueError(CAPTURE_CODE + ': the sequence capture is missing or belongs to another attempt'
                             + ('' if not retest['problems'] else ' (' + '; '.join(retest['problems'])[:300] + ')'))
        window = tuple(server_msc(datetime.strptime(tester[key], '%Y.%m.%d').date()) for key in ('FromDate', 'ToDate'))
        if (sequence['requested_start_msc'], sequence['requested_end_msc']) != window:
            raise ValueError(CAPTURE_CODE + ': the capture window differs from the frozen test window')
        if not sequence['complete']:
            raise ValueError(CAPTURE_CODE + ': the capture is not complete (%s%s), so the test keeps no result'
                             % (sequence['status'], ': ' + sequence['reason'] if sequence['reason'] else ''))
        # B58: the account rows are what the test asked for. An omission was checked by read_export (studio_evidence
        # account_rows: manifest and completion.csv agree, account.csv is its header alone); a default capture must not say
        # it, and its account.csv must hold rows (a header alone or no file, unexplained by the package, fails closed).
        wanted = capture.get('account_rows', ACCOUNT_ROWS_WRITTEN)
        found = sequence.get('account_rows', ACCOUNT_ROWS_WRITTEN)
        if found != wanted:
            raise ValueError(CAPTURE_CODE + (': the test asked for a capture without account rows (capture_account_rows false), but '
                                             'the capture does not say it omitted them' if wanted == ACCOUNT_ROWS_OMITTED else
                                             ': the capture says it omitted its account rows, but the test did not ask for that'))
        if wanted == ACCOUNT_ROWS_WRITTEN:
            try:
                written = account_csv_rows(Path(sequence['path']).parent / 'account.csv')
            except (OSError, ValueError) as exc:
                raise ValueError(CAPTURE_CODE + ': the capture account.csv cannot be read (' + str(exc) + ')') from None
            if not written:
                raise ValueError(CAPTURE_CODE + ': the capture account.csv holds no account rows, and the capture does not say it '
                                 'omitted them')
        # B60: the marks interval is what the test asked for. An hourly claim was checked by read_export (studio_evidence
        # marks_interval: manifest and completion.csv both say 3600 with one count); a default capture must say nothing.
        wanted_marks = capture.get('marks_seconds', MARKS_SECONDS_DEFAULT)
        found_marks = sequence.get('marks_seconds', MARKS_SECONDS_DEFAULT)
        if found_marks != wanted_marks:
            raise ValueError(CAPTURE_CODE + (': the test asked for a capture with hourly marks (capture_marks_seconds 3600), but the '
                                             'capture does not say it wrote them hourly' if wanted_marks == MARKS_SECONDS_HOURLY else
                                             ': the capture says it wrote its marks hourly (marks_seconds 3600), but the test did not '
                                             'ask for that'))
        # B61: the event rows are what the test asked for. A live claim was checked by read_export (studio_evidence
        # event_rows: manifest and completion.csv both say live with one count); a default capture must say nothing.
        wanted_events = capture.get('event_rows', EVENT_ROWS_ALL)
        found_events = sequence.get('event_rows', EVENT_ROWS_ALL)
        if found_events != wanted_events:
            raise ValueError(CAPTURE_CODE + (': the test asked for a capture with live event rows (capture_event_rows live), but the '
                                             'capture does not say it wrote them live' if wanted_events == EVENT_ROWS_LIVE else
                                             ': the capture says it wrote only its live event rows (event_rows live), but the test '
                                             'did not ask for that'))
        config = Path(spec['config_path']).read_bytes()
        if hashlib.sha256(config).hexdigest() != spec['config_sha256']:
            raise ValueError('The hold-up startup config changed since it was prepared: ' + spec['config_path'])
        try:
            exported = read_values(unit.read_bytes())
        except (OSError, ValueError, UnicodeError):
            exported = None
        try:
            compared = check_retest_inputs(_tester_inputs_section(config), exported, report['inputs'], self.c.schema)
        except ValueError as exc:
            raise ValueError(CAPTURE_CODE + ': the capture did not run the inputs its config set: ' + str(exc)) from None
        # The deal rows carry the sequence ids the backcast needs (GOAT-EA#340): read where the EA wrote them, before the move.
        deals = Path(sequence['path']).parent / 'deals.csv'
        if not deals.is_file():
            raise ValueError(CAPTURE_CODE + ': the capture has no deals.csv')
        with deals.open(encoding='utf-8', newline='') as stream:
            reader = csv.DictReader(stream)
            missing = [name for name in SEQUENCE_COLUMNS if name not in (reader.fieldnames or [])]
            if missing:
                raise ValueError(CAPTURE_CODE + ': the capture deals.csv has no ' + ' or '.join(missing) + ' column')
            rows, sequences = 0, set()
            for row in reader:
                rows += 1
                sequences.add(row['sequence_id'])
        deals_sha256 = digest(deals)
        moved = unit if unit.parent == folder else CatchupRunner._move(self, unit, folder)
        kept = read_export(moved)
        sequence = kept.get('capture') or {}
        manifest_path = Path(sequence.get('path') or moved.with_name(moved.name[:-4] + '.goatseq') / 'manifest.json')
        deals = manifest_path.parent / 'deals.csv'
        if not sequence.get('complete') or not deals.is_file() or digest(deals) != deals_sha256 \
                or sequence.get('account_rows', ACCOUNT_ROWS_WRITTEN) != wanted \
                or sequence.get('marks_seconds', MARKS_SECONDS_DEFAULT) != wanted_marks \
                or sequence.get('event_rows', EVENT_ROWS_ALL) != wanted_events:
            raise ValueError(CAPTURE_CODE + ': the moved capture is not the unit that was checked')
        return dict(capture_id=capture['capture_id'], folder=str(folder), set_path=str(moved), set_sha256=digest(moved),
                    manifest_path=str(manifest_path), manifest_sha256=digest(manifest_path), deals_path=str(deals),
                    deals_sha256=digest(deals), deal_rows=rows, sequence_count=len(sequences - {''}),
                    status=sequence['status'], build_id=sequence.get('build_id'), server=sequence.get('server'),
                    requested=dict(start=spec['window']['start'], end=spec['window']['end']),
                    observed_msc=dict(start=sequence['observed_start_msc'], end=sequence['observed_end_msc']),
                    window_labels=capture['window_labels'], inputs_compared=compared,
                    source_inputs_origin=capture['source_inputs_origin'], source_inputs_sha256=capture['source_inputs_sha256'],
                    **(dict(account_rows=ACCOUNT_ROWS_OMITTED, account_rows_omitted=sequence['account_rows_omitted'])
                       if wanted == ACCOUNT_ROWS_OMITTED else {}),
                    **(dict(marks_seconds=MARKS_SECONDS_HOURLY, marks_frames_skipped=sequence['marks_frames_skipped'])
                       if wanted_marks == MARKS_SECONDS_HOURLY else {}),   # B60
                    **(dict(event_rows=EVENT_ROWS_LIVE, event_rows_skipped=sequence['event_rows_skipped'])
                       if wanted_events == EVENT_ROWS_LIVE else {}))   # B61

    def _before_start(self, spec):
        """A pre-B38 EA never starts a hold-up member (goatai#2350 6089668580): its evidence could not be attributed to a
        build (studio_installed_build.refuse_pre_b38). Otherwise the seed checks, then a capture test's snapshot
        (GOAT-EA#340). B58: a capture without account rows starts only while the installed EA still declares the input
        (an EA updated or rolled back since prepare), refused before anything is staged. B58 headless: the same for a test
        with the switch on. B60: the same for a capture with hourly marks. B61: and for a capture with live event rows."""
        from studio_installed_build import refuse_pre_b38
        refuse_pre_b38(self.c.install)
        started = super()._before_start(spec)
        if (spec.get(CAPTURE_KEY) or {}).get('account_rows') == ACCOUNT_ROWS_OMITTED:
            self._refuse_without_account_rows_input(spec['alias'], '; nothing was started')
        if spec.get(HEADLESS_KEY):
            self._refuse_without_headless_input(spec['alias'], '; nothing was started')
        if (spec.get(CAPTURE_KEY) or {}).get('marks_seconds', MARKS_SECONDS_DEFAULT) != MARKS_SECONDS_DEFAULT:
            self._refuse_without_marks_input(spec['alias'], '; nothing was started')
        if (spec.get(CAPTURE_KEY) or {}).get('event_rows', EVENT_ROWS_ALL) != EVENT_ROWS_ALL:
            self._refuse_without_event_rows_input(spec['alias'], '; nothing was started')
        if spec.get(CAPTURE_KEY):
            self._stage_capture(spec)
        return started

    def _installed_build_id(self):
        """The one installed-build resolver (studio_installed_build via CatchupRunner): the build of the installed
        binary, or None when it cannot be stated (an unpinned binary, or a fresh activation status that disagrees).
        A hold-up result records it as identity; it never decides comparability, so it never fails a collection."""
        from studio_catchup import CatchupRunner
        return CatchupRunner._installed_build_id(self, strict=False)

    def _collect(self, path, spec, manifest):
        """Parse and check MT5's report, keep its copy and the deal list, and build the hold-up result."""
        from studio_catchup_verdict import model_tag
        root = self.path(manifest['batch_id'])
        report = tester_report.read_report(path)
        tester = spec['tester']
        expected = spec.get(EXPECT_KEY)
        if expected:
            # B57 (C4): reached only when _settle_expected_refusal found no proof. A test expected to refuse at init never
            # yields a trading result: an empty report stays a fast-fail (one re-run), any other report is a failure.
            if fast_fail.names_nothing(report):
                raise fast_fail.EmptyReport(EXPECT_CODE + ': expected the EA to refuse at init (rule ' + expected['rule'] + '); MT5 wrote '
                                            'an empty report (no expert, no symbol) and the agent logs of the attempt hold no such '
                                            'refusal, so nothing is inferred')
            try:
                trades = tester_report.metrics(report)['trades']
            except (ValueError, KeyError, TypeError):
                trades = 'an unreadable number of'
            raise ValueError(EXPECT_CODE + ': expected the EA to refuse at init (rule %s, "%s"), but MT5 ran the test: its report '
                             'names %s on %s %s with %s trades, and the agent logs of the attempt do not show the refusal. A test '
                             'expected to refuse that runs is a failure.' % (expected['rule'], expected['alert'],
                                                                             report['settings'].get('expert'), report['settings'].get('symbol'),
                                                                             report['settings'].get('period'), trades))
        capture = spec.get(CAPTURE_KEY)
        try:
            # GOAT-EA#340: a capture test ran its frozen values plus the capture inputs its config set, so MT5's report must
            # show exactly those (EA_Desc=<alias>@{mode=EXPORT} and Sequence_Export_*); a plain test is unchanged. B58 headless:
            # a headless test's report must show Chart_Headless=true (never beside a capture).
            ran = dict(spec['values'], **capture['inputs']) if capture else spec['values']
            if spec.get(HEADLESS_KEY):
                ran = dict(ran, **{HEADLESS_INPUT: 'true'})
            checks = tester_report.check(report, values=ran,
                                         schema=self.c.schema,
                                         expert=Path(self.c.install['ea_relative_path'].replace('\\', '/')).stem,
                                         symbol=tester['Symbol'], period=tester['Period'], from_date=tester['FromDate'],
                                         to_date=tester['ToDate'], deposit=tester['Deposit'], currency=tester['Currency'],
                                         leverage=tester['Leverage'])
        except ValueError as exc:
            # B57: a report naming no expert and no symbol is a test that never ran (the 2026-11-27 SP500 probe). Same refusal,
            # typed, so the runner's fast-fail rule can re-run it once (studio_fast_fail); any other refusal is unchanged.
            if fast_fail.names_nothing(report):
                raise fast_fail.EmptyReport(str(exc)) from None
            raise
        # GOAT-EA#340: the EA's unit is checked and moved before anything of the test is kept, so a capture that fails
        # leaves no result (the member fails with the reason; its capture id is never re-run).
        captured = self._collect_capture(spec, report, root) if capture else None
        copy = root / (spec['alias'] + '.report.htm')
        self._retain(Path(path).read_bytes(), copy)
        if digest(copy) != report['sha256']:
            raise ValueError('The retained report copy differs from the report that was checked')
        deals_path = root / (spec['alias'] + '.deals.json')
        # Derived from the checked report and written create-only: an earlier interrupted collection must have
        # left exactly these bytes, never a stale or edited deal list.
        self._retain((json.dumps(dict(schema='goat-holdup-deals-v1', alias=spec['alias'], report_sha256=report['sha256'],
                                      deals=tester_report.deal_rows(report)), sort_keys=True, separators=(',', ':')) + '\n').encode('utf-8'),
                     deals_path)
        per_week, daily, segments = tester_report.deal_views(report, split=spec['window'].get('split'))
        figures = tester_report.metrics(report)
        quality = report['history_quality_pct']
        relation = spec['relation']['relation']
        evidence, evidence_reason = evidence_hint(relation, quality=quality, model=tester['Model'])
        tag = model_tag(tester['Model'], tester['Period'], source='holdup_plan')
        summary = dict(net=figures['net'], trades=figures['trades'], pf=figures['profit_factor'], win_rate_pct=figures['win_rate_pct'],
                       equity_dd_relative_pct=figures['equity_dd_relative_pct'], equity_dd_max_money=figures['equity_dd_max_money'],
                       history_quality_pct=quality, relation=relation, evidence_role=(evidence or {}).get('role'),
                       evidence_offered=evidence is not None, model=tester['Model'], model_rung=tag['model_rung'],
                       plain='%s %s %s to %s: net %s over %d trades, PF %s, max equity drawdown %s%% (MT5, %s). %s' % (
                           tester['Symbol'], tester['Period'], spec['window']['start'], spec['window']['end'], figures['net'],
                           figures['trades'], figures['profit_factor'], figures['equity_dd_relative_pct'],
                           report['history_quality_text'], evidence_reason or ('Offered as %s evidence (%s).' % (evidence['role'], evidence['level']))))
        extra = {}
        if captured:
            # GOAT-EA#340: MT5's history quality is stated with the capture; below 100 % real ticks is said, never hidden.
            full = quality is not None and quality >= 100
            captured.update(history_quality_pct=quality, history_quality_text=report['history_quality_text'], history_quality_full=full)
            summary[CAPTURE_KEY] = dict(capture_id=captured['capture_id'], deal_rows=captured['deal_rows'],
                                        sequence_count=captured['sequence_count'], history_quality_full=full)
            omitted = captured.get('account_rows') == ACCOUNT_ROWS_OMITTED   # B58: said only when the test asked for it
            if omitted:
                summary[CAPTURE_KEY]['account_rows'] = ACCOUNT_ROWS_OMITTED
            hourly = captured.get('marks_seconds') == MARKS_SECONDS_HOURLY   # B60: said only when the test asked for it
            if hourly:
                summary[CAPTURE_KEY]['marks_seconds'] = MARKS_SECONDS_HOURLY
            live = captured.get('event_rows') == EVENT_ROWS_LIVE   # B61: said only when the test asked for it
            if live:
                summary[CAPTURE_KEY]['event_rows'] = EVENT_ROWS_LIVE
            summary['plain'] += ' Sequence capture %s: %d deal row(s) in %d sequence(s)%s%s%s%s.' % (
                captured['capture_id'], captured['deal_rows'], captured['sequence_count'],
                '' if full else '; MT5 history quality was %s, below 100%% real ticks' % report['history_quality_text'],
                '; account rows not written, as the test asked (%d omitted)' % captured['account_rows_omitted'] if omitted else '',
                '; marks written hourly, as the test asked (%d minute frame(s) skipped)' % captured['marks_frames_skipped'] if hourly else '',
                '; event rows written for live sequences only, as the test asked (%d row(s) not written)'
                % captured['event_rows_skipped'] if live else '')
            extra[CAPTURE_KEY] = captured
        if spec.get(HEADLESS_KEY):   # B58 headless: said only when the test asked for it
            summary[HEADLESS_KEY] = True
            summary['plain'] += ' Ran with the headless live switch on (Chart_Headless=true), as the test asked.'
            extra[HEADLESS_KEY] = True
        return dict(schema=RESULT_SCHEMA, schema_version=1, status='verified_holdup_test', holdup_id=manifest['batch_id'],
                    alias=spec['alias'], member_id=spec['member_id'], path=str(copy), sha256=report['sha256'],
                    mt5_report_path=str(path), deals_path=str(deals_path), deals_sha256=digest(deals_path),
                    identity=dict(set_path=spec['source_path'], set_sha256=spec['source_sha256'], variant_id=spec['variant_id'],
                                  frozen_set_sha256=spec['set_sha256'], config_sha256=spec['config_sha256'],
                                  installed_ea_sha256=self.c.install['ea_sha256'], installed_build_id=self._installed_build_id(),
                                  mt5_build=report['mt5_build'], report_server=report['server'], server=spec['account']['server']),
                    conditions=dict(symbol=tester['Symbol'], period=tester['Period'], model=tester['Model'], model_tag=tag,
                                    window=dict(start=spec['window']['start'], end=spec['window']['end']), split=spec['window'].get('split'),
                                    deposit=tester['Deposit'], currency=tester['Currency'], leverage=tester['Leverage'],
                                    execution_mode=tester['ExecutionMode'], history_quality_pct=quality,
                                    history_quality_text=report['history_quality_text'], company=report['settings']['company']),
                    metrics=figures, per_week=per_week, daily=daily, segments=segments, checks=checks,
                    relation=spec['relation'], evidence=evidence, evidence_reason=evidence_reason, strategy_ref=spec.get('strategy_ref'),
                    writes=dict(export=False, promotion=False, library=False, ledger=False, catalog=False),
                    native_launch_qualified=False, scope=SCOPE, summary=summary, **extra)

    def _kept_refusal_lines(self):
        """Every agent-log line any hold-up test already keeps as init-refusal evidence (``<alias>.init-refusal.json`` in
        every hold-up folder), by identity, with the record that keeps it. A record that cannot be read raises (the caller
        then proves nothing: reuse cannot be ruled out)."""
        kept = {}
        for record in sorted(self.base.glob('*/*.init-refusal.json')):
            value = read_json_bounded(record)
            if not isinstance(value, dict) or not isinstance(value.get('matched'), list):
                raise ValueError('not an init-refusal record: ' + str(record))
            for line in value['matched']:
                kept[_line_key(line)] = str(record)
        return kept

    def _settle_expected_refusal(self, root, manifest, spec, item, paths):
        """B57 (C4, spec 6.4 check 1): settle an ended test that expects an init refusal from its own proof only:
        (1) the attempt's MT5 agent logs are readable (studio_fast_fail.window_lines, which fails closed), and so is every
        kept init-refusal record; only the lines timestamped at or after this attempt's launch start are judged (Codex P2
        on GOAT-EA#367); (2) one of them ends with the expected rule's alert and is not a line another test already keeps
        as evidence; (3) none shows another init refusal (another rule's alert, or "Initialization Failed"/"Initialization
        Stopped" with other text); (4) none is a trade (source Trade); (5) MT5 wrote no report, or one report, written
        after the start, that names nothing or shows no trade. Then the evidence (and any report) is
        kept create-only and the test is completed with a verified_init_refusal result. Otherwise nothing is written, the
        reason is kept in ``init_refusal``, and the member ends as any member without a result (failed or missing_output)."""
        from studio_ea_init_rules import EA_INIT_RULES
        expected = spec[EXPECT_KEY]
        started, finished = item.get('started_unix'), self.clock()

        def unproven(reason):
            item['init_refusal'] = dict(proven=False, rule=expected['rule'], reason=reason)
            if not paths:   # with a report, _collect states the failure itself
                item['error'] = (EXPECT_CODE + ': expected the EA to refuse at init (rule ' + expected['rule'] + '), but ' + reason
                                 + '. Nothing is inferred: the test has no result.')
            return False

        if type(started) not in (int, float):
            return unproven('the attempt has no start time')
        try:
            lines = fast_fail.window_lines(self.c.install, started, finished, agents_root=getattr(self, 'agents_root', None))
        except (OSError, ValueError) as exc:
            return unproven('the MT5 agent logs of the attempt could not be read (' + str(exc)[:200] + ')')
        # Codex P2 on GOAT-EA#367: the window is padded 5 s before the launch, so it can hold the previous test's alert. Proof
        # is per attempt, both legs: (1) only a line whose own timestamp is at or after THIS attempt's launch start
        # (started_unix, recorded before the launch) is this attempt's (window_lines never returns a line whose timestamp
        # cannot be parsed); (2) no alert line already kept as any hold-up test's evidence (<alias>.init-refusal.json) is
        # proof again. The pre-launch lines are never judged at all: not proof, not a disqualifier.
        try:
            kept_by = self._kept_refusal_lines()
        except (OSError, ValueError, KeyError, TypeError) as exc:
            return unproven('a kept init-refusal record could not be read, so the reuse of its alert cannot be ruled out ('
                            + str(exc)[:200] + ')')
        own = [line for line in lines if type(line.get('unix')) in (int, float) and line['unix'] >= started]
        alert = expected['alert']
        others = {r['alert'] for r in EA_INIT_RULES if r['alert'] != alert}
        alerting = [line for line in own if line['message'].endswith(alert)]
        reused = [line for line in alerting if _line_key(line) in kept_by]
        matched = [line for line in alerting if _line_key(line) not in kept_by]
        other = [line for line in own if not line['message'].endswith(alert)
                 and (any(line['message'].endswith(a) for a in others) or 'Initialization Failed' in line['message']
                      or 'Initialization Stopped' in line['message'])]
        traded = [line for line in own if line['source'] == 'Trade']
        if not matched:
            return unproven('the agent logs since its launch (%d of %d line(s) in the padded window) hold no line ending with its '
                            'alert "%s" that is not already another test\'s kept evidence (%d earlier line(s) and %d reused '
                            'line(s) are never proof)' % (len(own), len(lines), alert, len(lines) - len(own), len(reused)))
        if other:
            return unproven('the agent logs of the attempt show another init refusal: ' + other[0]['message'][:200])
        if traded:
            return unproven('the agent logs of the attempt show a trade: ' + traded[0]['message'][:200])
        if len(paths) > 1:
            return unproven('more than one report names this test')
        kept = None
        if paths:
            path = Path(paths[0])
            try:
                if path.stat().st_mtime < started - 2:
                    return unproven('its report predates the attempt')
                report = tester_report.read_report(path)
                trades = 0 if fast_fail.names_nothing(report) else tester_report.metrics(report)['trades']
            except (OSError, ValueError, KeyError, TypeError) as exc:
                return unproven('its report could not be read (' + str(exc)[:200] + ')')
            if trades:
                return unproven('its report shows %s trade(s)' % trades)
            copy = root / (spec['alias'] + '.report.htm')
            try:
                self._retain(path.read_bytes(), copy)
            except (OSError, ValueError) as exc:
                return unproven('its report could not be kept (' + str(exc)[:200] + ')')
            kept = dict(mt5_report_path=str(path), copy_path=str(copy), sha256=digest(copy), names_nothing=fast_fail.names_nothing(report))
        evidence = dict(schema=REFUSAL_SCHEMA, holdup_id=manifest['batch_id'], alias=spec['alias'], member_id=spec['member_id'],
                        expected=expected, matched=matched, matched_count=len(matched), lines_in_window=len(lines),
                        lines_since_launch=len(own),
                        window=dict(started_unix=started, finished_unix=finished, pad_seconds=fast_fail.WINDOW_PAD_SECONDS,
                                    clock='local', proof_from='started_unix'),
                        report=kept, installed_ea_sha256=self.c.install['ea_sha256'])
        target = root / (spec['alias'] + '.init-refusal.json')
        try:
            self._retain((json.dumps(evidence, sort_keys=True, separators=(',', ':')) + '\n').encode('utf-8'), target)
        except (OSError, ValueError) as exc:
            return unproven('its evidence could not be kept (' + str(exc)[:200] + ')')
        tester = spec['tester']
        plain = ('%s %s %s to %s: the EA refused at init as expected, rule %s ("%s"); %d agent-log line(s) show it, nothing traded, '
                 'and %s. Build verification (spec 6.4 check 1), never trading evidence.'
                 % (tester['Symbol'], tester['Period'], spec['window']['start'], spec['window']['end'], expected['rule'], alert,
                    len(matched), 'MT5 wrote no report' if kept is None else "MT5's report shows no trade"))
        result = dict(schema=RESULT_SCHEMA, schema_version=1, status=REFUSAL_STATUS, holdup_id=manifest['batch_id'],
                      alias=spec['alias'], member_id=spec['member_id'], path=str(target), sha256=digest(target),
                      mt5_report_path=None if kept is None else kept['mt5_report_path'], deals_path=None, deals_sha256=None,
                      expected_init_refusal=expected, init_refusal=evidence,
                      identity=dict(set_path=spec['source_path'], set_sha256=spec['source_sha256'], variant_id=spec['variant_id'],
                                    frozen_set_sha256=spec['set_sha256'], config_sha256=spec['config_sha256'],
                                    installed_ea_sha256=self.c.install['ea_sha256'], installed_build_id=self._installed_build_id(),
                                    server=spec['account']['server']),
                      conditions=dict(symbol=tester['Symbol'], period=tester['Period'], model=tester['Model'],
                                      window=dict(start=spec['window']['start'], end=spec['window']['end'])),
                      metrics=None, per_week=None, daily=None, segments=None, checks=None, relation=spec['relation'],
                      evidence=None, evidence_reason='An expected init refusal is build verification, never trading evidence.',
                      strategy_ref=spec.get('strategy_ref'),
                      writes=dict(export=False, promotion=False, library=False, ledger=False, catalog=False),
                      native_launch_qualified=False, scope=SCOPE,
                      summary=dict(net=None, trades=0, init_refusal=expected['rule'], evidence_offered=False,
                                   relation=spec['relation']['relation'], model=tester['Model'], plain=plain))
        write_json(root / (spec['alias'] + '.result.json'), result)
        item['result'] = dict(path=str(root / (spec['alias'] + '.result.json')), sha256=digest(root / (spec['alias'] + '.result.json')),
                              summary=result['summary'], xml_path=str(target), xml_sha256=result['sha256'])
        item['init_refusal'] = dict(proven=True, rule=expected['rule'], evidence_path=str(target))
        for key in ('error', 'empty_report', 'observed_xml'):
            item.pop(key, None)
        item['status'] = 'completed'
        return True

    # ---- reports --------------------------------------------------------------------------------------
    def report(self, batch_id):
        self.status(batch_id)
        root, manifest, state = self._read(batch_id)
        rows = []
        for spec, item in zip(manifest['members'], state['members']):
            result = read_seed_json(item['result']['path']) if item.get('result') else None
            rows.append(dict(alias=spec['alias'], status=item['status'], symbol=spec['tester']['Symbol'], period=spec['tester']['Period'],
                             model=spec['tester']['Model'], window=spec['window'], set_path=spec['source_path'],
                             set_sha256=spec['source_sha256'], relation=spec['relation']['relation'],
                             summary=result['summary'] if result else None, metrics=result['metrics'] if result else None,
                             segments=result['segments'] if result else None, per_week=result['per_week'] if result else None,
                             evidence=result['evidence'] if result else None, evidence_reason=result['evidence_reason'] if result else None,
                             result_path=item['result']['path'] if result else None, report_path=result['path'] if result else None,
                             deals_path=result['deals_path'] if result else None, error=item.get('error'),
                             **({EXPECT_KEY: dict(rule=spec[EXPECT_KEY]['rule'], proven=(item.get('init_refusal') or {}).get('proven'))}
                                if spec.get(EXPECT_KEY) else {})))   # B57 (C4)
        value = dict(schema_version=1, batch_id=batch_id, mode=MODE, status=state['status'], members=rows,
                     stopped_reason=state.get('stopped_reason'), failed_members=state.get('failed_members'),
                     native_launch_qualified=False, scope=SCOPE)
        write_json(root / 'report.json', value)
        if len(rows) > MAX_PUBLIC:
            return {k: v for k, v in value.items() if k != 'members'} | dict(member_count=len(rows), members_omitted=True,
                                                                             report_path=str(root / 'report.json'))
        return value | dict(report_path=str(root / 'report.json'))
