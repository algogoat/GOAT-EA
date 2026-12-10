"""Mutation check for the hold-up test (studio_holdup, studio_tester_report and their wiring), goatai#1885.

Each guard that keeps a hold-up result honest is removed in a temporary copy of controller/, and the
hold-up tests must fail: the hash binding, the frozen-inputs check, the report's own reconciliation,
the refusals (search axis, AI bias, held-out reveal, unfinished week, held-out lock), the history
quality floor, the trial-journal peek, the held-out redaction of hold-up replies, the EA's sequence
capture in a hold-up test (GOAT-EA#340: its refusals, inputs, staging, collection checks and re-reads),
and B58's capture without account rows (the plan option, the build gate at prepare and launch, the input
and its pin, and the package's omission claim as studio_evidence reads it and the collection checks it),
and the rule that requires that pin of a package only where the installed EA declares the input (the one
build test it shares with the gate, and its wiring into the hold-up runner's check); the same for B60's capture with
hourly marks and B61's capture with live event rows (the plan option, the build gates, the input and its pin, the
package's claim as studio_evidence reads it, the collection check and the result).
The repository is never modified. Works with an embedded Python that ignores cwd.

The copy's parent holds the repository's top-level EA sources, which test_studio_tester_report's
completeness test reads (GOAT-EA#250), and the unmutated copy must pass before any mutant is read. Until
both were added, that test failed in every copy from 0e11270 (2026-10-18) on, and every mutant read as caught.
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CONTROLLER = REPO / 'controller'
RUNNER = ('import sys,unittest\n'
          'root=sys.argv[1]\n'
          'sys.path[:]=[p for p in sys.path if not p.rstrip("\\\\/").lower().endswith("controller")]\n'
          'sys.path.insert(0,root)\n'
          'suite=unittest.TestSuite()\n'
          'for name in ("test_studio_holdup.py","test_studio_tester_report.py","test_demo_holdup_agent.py","test_studio_evidence.py"):\n'
          '    suite.addTests(unittest.defaultTestLoader.discover(root,pattern=name,top_level_dir=root))\n'
          'result=unittest.TextTestRunner(stream=open(sys.argv[2],"w"),verbosity=1).run(suite)\n'
          'sys.exit(0 if result.wasSuccessful() else 1)\n')
HOLDUP = 'studio_holdup.py'
REPORT = 'studio_tester_report.py'
EVIDENCE = 'studio_evidence.py'
MUTATIONS = [
    ('other SET bytes accepted', HOLDUP, "            if actual != test['set_sha256']:", "            if False:"),
    ('a searching SET accepted', HOLDUP, "            if valid['active_axes']:", "            if False:"),
    ('AI bias on accepted', HOLDUP, "        if current != disabled:", "        if False:"),
    ('a held-out reveal accepted in v1', HOLDUP, "        if isinstance(plan, dict) and 'heldout_reveal' in plan:", "        if False:"),
    ('a window into the unfinished week accepted', HOLDUP, "            if end > latest_end:", "            if False:"),
    ('held-out lock not enforced at prepare', HOLDUP, "        check_seed_jobs(self.c, plan, members)\n", "\n"),
    ('evidence offered below the quality floor', HOLDUP, "    if quality < QUALITY_FLOOR:", "    if False:"),
    ('MT5 inputs never compared', REPORT,
     "    differ = [name for name in values if name in reported and not _same_input(\n"
     "        name, values[name], reported[name], definitions.get(name) or RUNTIME_INPUT_DEFAULTS.get(name, (None, None))[1])]",
     "    differ = []"),
    # GOAT-EA#340: a runtime input a run sets (a capture's Sequence_Export_*) is compared by its declared type.
    ('a set runtime input compared as text', REPORT,
     "definitions.get(name) or RUNTIME_INPUT_DEFAULTS.get(name, (None, None))[1])]", "definitions.get(name))]"),
    # GOAT-EA#250: an input the SET omits is accepted only at its compiled default, and the runner pins it there.
    ('omitted MT5 inputs never refused', REPORT, "    if unset:\n        problems.append('MT5 ran input(s)", "    if False:\n        problems.append('MT5 ran input(s)"),
    ('an omitted input accepted at any value', REPORT, "    return None if _same_input(name, default, ran, definition) else",
     "    return None if True else"),
    ('an unknown input waved through', REPORT, "        return '%s ran %s (not an input GOAT knows)' % (name, ran)", "        return None"),
    ('an unreadable default waved through', REPORT, "            return '%s ran %s (its default is unknown)' % (name, ran)", "            return None"),
    ('the runner pins nothing', HOLDUP,
     "            tester_inputs = dict(run_values, **tester_report.omitted_input_defaults(run_values, self.c.schema))",
     "            tester_inputs = dict(run_values)"),
    ('epoch datetimes never read', REPORT, "            if re.fullmatch(r'\\d{1,12}', text):", "            if False:"),
    ('report settings never compared', REPORT, "        if str(settings[key]) != str(value):", "        if False:"),
    ('deal balance chain not checked', REPORT, "    if not chain:", "    if False:"),
    ('net not reconciled with the deals', REPORT, "    net_reconciles = abs(net - results['net']) <= TOLERANCE", "    net_reconciles = True"),
    ('deal count not reconciled', REPORT, "    deals_match = len(trading) == results['deals']", "    deals_match = True"),
    ('a non-English report read anyway', REPORT, "    if missing:\n        raise ValueError(NOT_ENGLISH", "    if False:\n        raise ValueError(NOT_ENGLISH"),
    ('doubles compared with a relative tolerance', REPORT,
     "        return abs(a - b) <= Decimal('0.000000005')\n",
     "        return abs(a - b) <= Decimal('0.000000005') * max(Decimal(1), abs(a))\n"),
    ('retained deal list not verified on read', HOLDUP,
     "                if deals.parent != root or not deals.is_file() or digest(deals) != result['deals_sha256']:", "                if False:"),
    ('a stale retained deal list accepted', HOLDUP,
     "            if target.read_bytes() != raw:\n                raise ValueError('A different retained copy already exists: '",
     "            if False:\n                raise ValueError('A different retained copy already exists: '"),
    ('hold-up tests are not peeks', 'studio_trial_journal.py',
     "            windows = [w for w in (_window(role, _day(window.get('start')), _day(window.get('end')), relation=relation),) if w]",
     "            windows = []"),
    ('hold-up replies not redacted under a lock', 'studio_heldout_guard.py',
     "            for folder in ('seeds', 'catchups', 'holdups'):", "            for folder in ('seeds', 'catchups'):"),
    # GOAT-EA#340: the EA's sequence capture in a hold-up test.
    ('a capture over the fitted weeks accepted', HOLDUP, "        if fitted:\n", "        if False:\n"),
    ('a capture on another model accepted', HOLDUP, "            if capture and facts['Model'] != CAPTURE_MODEL:", "            if False:"),
    ('the capture inputs never set', HOLDUP,
     "                run_values = dict(frozen_values, **capture_record['inputs'])", "                run_values = frozen_values"),
    ('the snapshot never staged', HOLDUP, "        if spec.get(CAPTURE_KEY):\n            self._stage_capture(spec)",
     "        if False:\n            self._stage_capture(spec)"),
    ('the snapshot staged from edited inputs', HOLDUP,
     "        if hashlib.sha256(raw).hexdigest() != capture['source_inputs_sha256']:", "        if False:"),
    ('a snapshot staged over a native capture', HOLDUP, "        if (pending / 'run.csv').exists():", "        if False:"),
    ('a staged snapshot of other inputs kept', HOLDUP,
     "            if target.read_bytes() != raw:\n                raise ValueError(CAPTURE_CODE + ': the capture namespace %s already holds different inputs'",
     "            if False:\n                raise ValueError(CAPTURE_CODE + ': the capture namespace %s already holds different inputs'"),
    ('a capture id re-run after its native capture', HOLDUP,
     "        if capture and (self._pending(capture) / 'run.csv').exists():", "        if False:"),
    ("a capture test's report read against the frozen values only", HOLDUP,
     "ran = dict(spec['values'], **capture['inputs']) if capture else spec['values']", "ran = spec['values']"),   # B58 headless: the values the report is read against are named first
    ('a unit of another attempt accepted', HOLDUP,
     "        if not sequence or sequence['run_id'] != capture['capture_id']:", "        if not sequence:"),
    ('a capture of another window accepted', HOLDUP,
     "        if (sequence['requested_start_msc'], sequence['requested_end_msc']) != window:", "        if False:"),
    ('an incomplete capture accepted', HOLDUP, "        if not sequence['complete']:", "        if False:"),
    ("the capture's own inputs never compared", HOLDUP,
     "            compared = check_retest_inputs(_tester_inputs_section(config), exported, report['inputs'], self.c.schema)",
     "            compared = 0"),
    ('deal rows without sequence ids accepted', HOLDUP,
     "            if missing:\n                raise ValueError(CAPTURE_CODE + ': the capture deals.csv has no '",
     "            if False:\n                raise ValueError(CAPTURE_CODE + ': the capture deals.csv has no '"),
    ('a retained capture not verified on read', HOLDUP, "                if captured:   # GOAT-EA#340: the moved unit",
     "                if False:   # GOAT-EA#340: the moved unit"),
    # B58: a capture without account rows (goatai loser-backcast prereg section 8, storage item 6).
    ('a capture_account_rows that is not a boolean accepted', HOLDUP, "            if type(account_rows) is not bool:", "            if False:"),
    ('capture_account_rows accepted without a capture', HOLDUP, "            if ACCOUNT_ROWS_KEY in test and not capture:", "            if False:"),
    ('the build gate skipped at prepare', HOLDUP,
     "            if not account_rows:\n                self._refuse_without_account_rows_input(label)",
     "            if False:\n                self._refuse_without_account_rows_input(label)"),
    ('a build before B58 accepted', HOLDUP, "        if not declared:", "        if declared is None:"),
    ('an unpinned EA accepted', HOLDUP, "        if not declared:", "        if declared is False:"),
    # Second reader P1-1 on GOAT-EA#387: the pin is required only where the installed EA declares the input (B58 on),
    # and wherever the build cannot be stated; one build test (declares_runtime_input) for the pin rule and the gate.
    ('the account-rows pin never required', REPORT,
     "    return frozenset(name for name in RUNTIME_INPUT_FIRST_BUILD if declares_runtime_input(install, name)[0] is False)",
     "    return frozenset(RUNTIME_INPUT_FIRST_BUILD)"),
    ('the account-rows pin required on every build', REPORT,
     "    return frozenset(name for name in RUNTIME_INPUT_FIRST_BUILD if declares_runtime_input(install, name)[0] is False)",
     "    return frozenset()"),
    ('an unknown build exempted from the pin', REPORT, "declares_runtime_input(install, name)[0] is False)",
     "declares_runtime_input(install, name)[0] is not True)"),
    ('B58 itself read as not declaring the input', REPORT, "    return int(number[1]) >= RUNTIME_INPUT_FIRST_BUILD[name], build",
     "    return int(number[1]) > RUNTIME_INPUT_FIRST_BUILD[name], build"),
    ('an unreadable receipt escapes the build test', REPORT, "    except (KeyError, TypeError, AttributeError):        # an unreadable",
     "    except ():        # an unreadable"),
    ("the hold-up runner's check never given the installed build", HOLDUP,
     "refuse_unpinned_package(batch_id, manifest['members'], self.c.schema, self.COMMAND_PREFIX, self.c.install)",
     "refuse_unpinned_package(batch_id, manifest['members'], self.c.schema, self.COMMAND_PREFIX, None)"),
    ('the build gate skipped before the launch', HOLDUP,
     "        if (spec.get(CAPTURE_KEY) or {}).get('account_rows') == ACCOUNT_ROWS_OMITTED:", "        if False:"),
    ('the input never set false', HOLDUP, "            inputs[ACCOUNT_ROWS_INPUT] = 'false'", "            pass"),
    ('the omission not recorded on the member', HOLDUP, "            record['account_rows'] = ACCOUNT_ROWS_OMITTED", "            pass"),
    ('a test without account rows shares the default identity', HOLDUP, " + ([] if account_rows else ['account_rows_off'])", ""),
    ('the default pin (true) dropped', REPORT, "    'Sequence_Export_Account_Rows': ('true', dict(type='bool')),\n", ""),
    # B58 headless (Claude-Mac goatai#2943 7470056613): a plain test with the headless live switch on.
    ('a chart_headless that is not a boolean accepted', HOLDUP, "            if type(headless) is not bool:", "            if False:"),
    ('chart_headless accepted beside a capture or an expected refusal', HOLDUP, "            if headless and (capture or expect):",
     "            if False:"),
    ('the headless build gate skipped at prepare', HOLDUP,
     "            if headless:\n                self._refuse_without_headless_input(label)",
     "            if False:\n                self._refuse_without_headless_input(label)"),
    ('a build before B58 accepted for a headless test', HOLDUP, "        if declared is not True:", "        if declared is None:"),
    ('an unpinned EA accepted for a headless test', HOLDUP, "        if declared is not True:", "        if declared is False:"),
    ('the headless build gate skipped before the launch', HOLDUP,
     "        if spec.get(HEADLESS_KEY):\n            self._refuse_without_headless_input(", "        if False:\n            self._refuse_without_headless_input("),
    ('the switch never set true', HOLDUP, "                run_values = dict(run_values, **{HEADLESS_INPUT: 'true'})", "                pass"),
    ('a headless test shares the plain identity', HOLDUP, "(['chart_headless'] if headless else [])", "[]"),
    ('the headless member key not recorded', HOLDUP, "                member[HEADLESS_KEY] = True     # B58 headless", "                pass     # B58 headless"),
    ("a headless test's report never checked for the switch", HOLDUP, "                ran = dict(ran, **{HEADLESS_INPUT: 'true'})", "                pass"),
    ('a headless result not said', HOLDUP, "            extra[HEADLESS_KEY] = True", "            pass"),
    ('the headless pin (false) dropped', REPORT, "    'Chart_Headless': ('false', dict(type='bool')),\n", ""),
    ('a capture that wrote its rows accepted for a test without them', HOLDUP, "        if found != wanted:",
     "        if found != wanted and wanted == ACCOUNT_ROWS_WRITTEN:"),
    ('a capture that omitted its rows accepted for a default test', HOLDUP, "        if found != wanted:",
     "        if found != wanted and wanted == ACCOUNT_ROWS_OMITTED:"),
    ('a default capture with a header-only account.csv accepted', HOLDUP, "            if not written:", "            if False:"),
    ('a default capture with an unreadable account.csv accepted', HOLDUP,
     "                raise ValueError(CAPTURE_CODE + ': the capture account.csv cannot be read (' + str(exc) + ')') from None",
     "                written = True"),
    ('the result does not say the rows were omitted', HOLDUP,
     "            if omitted:\n                summary[CAPTURE_KEY]['account_rows'] = ACCOUNT_ROWS_OMITTED",
     "            if False:\n                summary[CAPTURE_KEY]['account_rows'] = ACCOUNT_ROWS_OMITTED"),
    # B58: the package's own claim (studio_evidence.account_rows / account_csv_rows), read by every capture reader.
    ("the manifest's word never read", EVIDENCE, "said.get('accountRows') != ACCOUNT_ROWS_OMITTED", "False"),
    ("completion.csv's word never read", EVIDENCE, "footers.get('account_rows') != ACCOUNT_ROWS_OMITTED", "False"),
    ('an omitted count that is not a whole number accepted', EVIDENCE, "or type(count) is not int or count < 0", "or False"),
    ('counts that disagree accepted', EVIDENCE, " or footers.get('account_rows_omitted') != str(count):", ":"),
    ('an omission beside account rows accepted', EVIDENCE,
     "    if rows:\n        raise ValueError('Sequence package account rows: the package says they were omitted, but account.csv holds rows')",
     "    if False:\n        raise ValueError('Sequence package account rows: the package says they were omitted, but account.csv holds rows')"),
    ('an omission beside a missing or foreign account.csv accepted', EVIDENCE,
     "        raise ValueError('Sequence package account rows: the package says they were omitted, but ' + str(exc)) from None",
     "        rows = False"),
    ('any first line taken for the account header', EVIDENCE, "    if not lines or lines[0] != ACCOUNT_HEADER:", "    if not lines:"),
    ('a header-only account.csv read as holding rows', EVIDENCE,
     "    return len(head) > ACCOUNT_HEAD_BYTES or any(line.strip() for line in lines[1:])", "    return True"),
    ('a bad omission claim on a complete capture ignored', EVIDENCE, "        if complete:\n            raise\n",
     "        if False:\n            raise\n"),
    ('the omission never named in the capture facts', EVIDENCE,
     "**(dict(account_rows=rows, account_rows_omitted=omitted) if rows == ACCOUNT_ROWS_OMITTED else {}))", "**{})"),
    # B60: a capture with hourly marks (goatai loser-backcast prereg section 15, entry 7).
    ('a capture_marks_seconds other than 60 or 3600 accepted', HOLDUP,
     "            if type(marks_seconds) is not int or marks_seconds not in (MARKS_SECONDS_DEFAULT, MARKS_SECONDS_HOURLY):", "            if False:"),
    ('a capture_marks_seconds of another type accepted', HOLDUP,
     "            if type(marks_seconds) is not int or marks_seconds not in", "            if marks_seconds not in"),
    ('capture_marks_seconds accepted without a capture', HOLDUP, "            if MARKS_KEY in test and not capture:", "            if False:"),
    ('the marks build gate skipped at prepare', HOLDUP,
     "            if marks_seconds != MARKS_SECONDS_DEFAULT:\n                self._refuse_without_marks_input(label)",
     "            if False:\n                self._refuse_without_marks_input(label)"),
    ('a build before B60 accepted for hourly marks', HOLDUP, "        if declared is not True:   # B60", "        if declared is None:   # B60"),
    ('an unpinned EA accepted for hourly marks', HOLDUP, "        if declared is not True:   # B60", "        if declared is False:   # B60"),
    ('the marks build gate skipped before the launch', HOLDUP,
     "        if (spec.get(CAPTURE_KEY) or {}).get('marks_seconds', MARKS_SECONDS_DEFAULT) != MARKS_SECONDS_DEFAULT:", "        if False:"),
    ('the input never set 3600', HOLDUP, "            inputs[MARKS_INPUT] = str(marks_seconds)", "            pass"),
    ('hourly marks not recorded on the member', HOLDUP, "            record['marks_seconds'] = marks_seconds   # B60", "            pass   # B60"),
    ('a test with hourly marks shares the default identity', HOLDUP,
     "+ ([] if marks_seconds == MARKS_SECONDS_DEFAULT else ['marks_seconds_%d' % marks_seconds])", "+ []"),
    ('the marks pin (60) dropped', REPORT, "    'Sequence_Export_Marks_Seconds': ('60', dict(type='int')),\n", ""),
    ('B58 read as declaring the marks input', REPORT, "'Sequence_Export_Marks_Seconds': 60,", "'Sequence_Export_Marks_Seconds': 58,"),   # anchor moved by B61
    ('a capture with minute marks accepted for an hourly test', HOLDUP, "        if found_marks != wanted_marks:",
     "        if found_marks != wanted_marks and wanted_marks == MARKS_SECONDS_DEFAULT:"),
    ('a capture with hourly marks accepted for a default test', HOLDUP, "        if found_marks != wanted_marks:",
     "        if found_marks != wanted_marks and wanted_marks == MARKS_SECONDS_HOURLY:"),
    ('the hourly count never kept in the result', HOLDUP,   # anchor moved by B61 (its own kwargs follow)
     "                    **(dict(marks_seconds=MARKS_SECONDS_HOURLY, marks_frames_skipped=sequence['marks_frames_skipped'])\n"
     "                       if wanted_marks == MARKS_SECONDS_HOURLY else {}),   # B60\n", ""),
    ('the result does not say the marks were hourly', HOLDUP,
     "            if hourly:\n                summary[CAPTURE_KEY]['marks_seconds'] = MARKS_SECONDS_HOURLY",
     "            if False:\n                summary[CAPTURE_KEY]['marks_seconds'] = MARKS_SECONDS_HOURLY"),
    # B60: the package's own claim (studio_evidence.marks_interval), read by every capture reader.
    ("the manifest's interval never read", EVIDENCE, "    if type(seconds) is not int or seconds != MARKS_SECONDS_HOURLY or ", "    if "),
    ("completion.csv's interval never read", EVIDENCE, " or footers.get('marks_seconds') != str(seconds) \\", " \\"),
    ('a default interval said out loud accepted', EVIDENCE, " or seconds != MARKS_SECONDS_HOURLY or ", " or "),
    ('a skipped count that is not a whole number accepted', EVIDENCE,
     "            or type(count) is not int or count < 0 or footers.get('marks_frames_skipped')", "            or footers.get('marks_frames_skipped')"),
    ('skipped counts that disagree accepted', EVIDENCE, " or footers.get('marks_frames_skipped') != str(count):", ":"),
    ('an interval said in one place read as minute marks', EVIDENCE,
     "    if not said and not footers:\n        return MARKS_SECONDS_DEFAULT, 0", "    if not said or not footers:\n        return MARKS_SECONDS_DEFAULT, 0"),
    ('a bad marks claim on a complete capture ignored', EVIDENCE, "        if complete:\n            raise\n        marks, skipped = None, None",
     "        if False:\n            raise\n        marks, skipped = None, None"),
    ('the interval never named in the capture facts', EVIDENCE,
     "**(dict(marks_seconds=marks, marks_frames_skipped=skipped) if marks == MARKS_SECONDS_HOURLY else {}),", ""),
    # B61: a capture with live event rows (Claude-Mac goatai#3136 7601056465).
    ('a capture_event_rows other than all or live accepted', HOLDUP,
     "            if type(event_rows) is not str or event_rows not in (EVENT_ROWS_ALL, EVENT_ROWS_LIVE):", "            if False:"),
    ('a capture_event_rows spelt another way accepted', HOLDUP,
     "            if type(event_rows) is not str or event_rows not in (EVENT_ROWS_ALL, EVENT_ROWS_LIVE):",
     "            if type(event_rows) is not str or event_rows.strip().lower() not in (EVENT_ROWS_ALL, EVENT_ROWS_LIVE):"),
    ('capture_event_rows accepted without a capture', HOLDUP, "            if EVENT_ROWS_KEY in test and not capture:", "            if False:"),
    ('the event-rows build gate skipped at prepare', HOLDUP,
     "            if event_rows != EVENT_ROWS_ALL:\n                self._refuse_without_event_rows_input(label)",
     "            if False:\n                self._refuse_without_event_rows_input(label)"),
    ('a build before B61 accepted for live event rows', HOLDUP, "        if declared is not True:   # B61", "        if declared is None:   # B61"),
    ('an unpinned EA accepted for live event rows', HOLDUP, "        if declared is not True:   # B61", "        if declared is False:   # B61"),
    ('the event-rows build gate skipped before the launch', HOLDUP,
     "        if (spec.get(CAPTURE_KEY) or {}).get('event_rows', EVENT_ROWS_ALL) != EVENT_ROWS_ALL:", "        if False:"),
    ('the input never set live', HOLDUP, "            inputs[EVENT_ROWS_INPUT] = event_rows", "            pass"),
    ('live event rows not recorded on the member', HOLDUP, "            record['event_rows'] = event_rows   # B61", "            pass   # B61"),
    ('a test with live event rows shares the default identity', HOLDUP,
     "+ ([] if event_rows == EVENT_ROWS_ALL else ['event_rows_' + event_rows])", "+ []"),
    ('the event-rows pin (all) dropped', REPORT, "    'Sequence_Export_Event_Rows': ('all', dict(type='string')),\n", ""),
    ('B60 read as declaring the event-rows input', REPORT, "'Sequence_Export_Event_Rows': 61}", "'Sequence_Export_Event_Rows': 60}"),
    ('a capture with every event row accepted for a live test', HOLDUP, "        if found_events != wanted_events:",
     "        if found_events != wanted_events and wanted_events == EVENT_ROWS_ALL:"),
    ('a capture with live event rows accepted for a default test', HOLDUP, "        if found_events != wanted_events:",
     "        if found_events != wanted_events and wanted_events == EVENT_ROWS_LIVE:"),
    ('the live count never kept in the result', HOLDUP,
     "                    **(dict(event_rows=EVENT_ROWS_LIVE, event_rows_skipped=sequence['event_rows_skipped'])\n"
     "                       if wanted_events == EVENT_ROWS_LIVE else {}))   # B61", "                    )   # B61"),
    ('the result does not say the event rows were live', HOLDUP,
     "            if live:\n                summary[CAPTURE_KEY]['event_rows'] = EVENT_ROWS_LIVE",
     "            if False:\n                summary[CAPTURE_KEY]['event_rows'] = EVENT_ROWS_LIVE"),
    # B61: the package's own claim (studio_evidence.event_rows), read by every capture reader.
    ("the manifest's mode never read", EVIDENCE, "    if mode != EVENT_ROWS_LIVE or footers.get('event_rows') != mode \\",
     "    if footers.get('event_rows') != EVENT_ROWS_LIVE \\"),
    ("completion.csv's mode never read", EVIDENCE, " or footers.get('event_rows') != mode \\", " \\"),
    ('a default mode said out loud accepted', EVIDENCE, "    if mode != EVENT_ROWS_LIVE or ",
     "    if mode not in (EVENT_ROWS_ALL, EVENT_ROWS_LIVE) or "),
    ('a skipped row count that is not a whole number accepted', EVIDENCE,
     "            or type(count) is not int or count < 0 or footers.get('event_rows_skipped')", "            or footers.get('event_rows_skipped')"),
    ('skipped row counts that disagree accepted', EVIDENCE, " or footers.get('event_rows_skipped') != str(count):", ":"),
    ('a mode said in one place read as every event row', EVIDENCE,
     "    if not said and not footers:\n        return EVENT_ROWS_ALL, 0", "    if not said or not footers:\n        return EVENT_ROWS_ALL, 0"),
    ('a bad event-rows claim on a complete capture ignored', EVIDENCE,
     "        if complete:\n            raise\n        events, events_skipped = None, None",
     "        if False:\n            raise\n        events, events_skipped = None, None"),
    ('the event rows never named in the capture facts', EVIDENCE,
     "**(dict(event_rows=events, event_rows_skipped=events_skipped) if events == EVENT_ROWS_LIVE else {}),", ""),
]


def run(mutation=None):
    """The hold-up tests on a copy of controller/ with one mutation applied (none: the copy as it is).
    Returns the runner's exit code and its report."""
    with tempfile.TemporaryDirectory() as work:
        copy = Path(work) / 'controller'
        shutil.copytree(CONTROLLER, copy, ignore=shutil.ignore_patterns('__pycache__'))
        for source in REPO.glob('*.mq[5h]'):
            shutil.copy2(source, work)
        if mutation:
            label, name, old, new = mutation
            module = copy / name
            text = module.read_text(encoding='utf-8').replace('\r\n', '\n')
            if old not in text:
                raise SystemExit('mutation anchor missing: ' + label)
            module.write_text(text.replace(old, new, 1), encoding='utf-8')
        log = Path(work) / 'log.txt'
        result = subprocess.run([sys.executable, '-B', '-c', RUNNER, str(copy), str(log)], timeout=900,
                                capture_output=True, text=True,
                                creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        return result.returncode, (log.read_text(encoding='utf-8') if log.exists() else '')


def main():
    code, report = run()
    if code != 0:
        raise SystemExit('the unmutated copy fails the hold-up tests, so no mutant can be read:\n' + report[-3000:])
    caught = 0
    for mutation in MUTATIONS:
        code, report = run(mutation)
        # Caught means the hold-up tests ran and failed, not that the copy broke.
        failed = code == 1 and 'FAILED (' in report and 'ImportError' not in report and 'SyntaxError' not in report
        caught += failed
        print(('CAUGHT ' if failed else 'MISSED ') + mutation[0])
    print(f'{caught}/{len(MUTATIONS)} mutations caught')
    return 0 if caught == len(MUTATIONS) else 1


if __name__ == '__main__':
    sys.exit(main())
