"""Mutation check for the catch-up swap-only drift rule (goat-catchup-rebase-v2, goatai#1885 6029484888, 6030527041).

Each rule, each boundary (0.025%-of-deposit / 2%-of-net swap, $0.01 money, 10% max DD) and its direction, each failure cause, the first failing rule,
every verdict branch and every stamp (comparable_rebased, requalify, not_comparable, historyBasis,
tickHistoryDrift, firstFailingRule / firstDifference, the re-based windows with no splice), B58's account.csv
without rows (not measured, never passed), B60's hourly marks and B61's live event rows (never read, named) is weakened in a temporary copy of controller/, and
controller/test_studio_catchup_rebase.py or test_studio_catchup_verdict.py must fail. The repository is never modified. Works with an embedded Python that ignores cwd (sys.path is set
here). GOAT_MUTATION_TMP may name the scratch folder. The unmutated copy must pass before any mutant is read.
"""
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from mutation_budget import MutantClock  # B47: per-mutant time budget (log only)

CONTROLLER = Path(__file__).resolve().parent.parent / 'controller'
RUNNER = ('import sys,unittest\n'
          'root=sys.argv[1]\n'
          'sys.path[:]=[p for p in sys.path if not p.rstrip("\\\\/").lower().endswith("controller")]\n'
          'sys.path.insert(0,root)\n'
          'suite=unittest.defaultTestLoader.discover(root,pattern="test_studio_catchup_*.py",top_level_dir=root)\n'
          'result=unittest.TextTestRunner(stream=open(sys.argv[2],"w",encoding="utf-8"),verbosity=1).run(suite)\n'
          'sys.exit(0 if result.wasSuccessful() else 1)\n')
RULE = 'studio_catchup_rebase.py'
VERDICT = 'studio_catchup_verdict.py'
CATCHUP = 'studio_catchup.py'
EVIDENCE = 'studio_evidence.py'   # B60: the package's marks-interval claim the re-base reads; B61: and its event-rows claim
MUTATIONS = [
    # The swap rule (6030527041): max(0.025% of the tester DEPOSIT, 2% of the ORIGINAL's |net P/L|), both directions, inclusive.
    ('swap deposit share is 0.03%', RULE, "SWAP_OF_DEPOSIT = Decimal('0.00025')", "SWAP_OF_DEPOSIT = Decimal('0.0003')"),
    ('swap deposit share is 0.02%', RULE, "SWAP_OF_DEPOSIT = Decimal('0.00025')", "SWAP_OF_DEPOSIT = Decimal('0.0002')"),
    ('swap P/L share is 3%', RULE, "SWAP_OF_NET = Decimal('0.02')", "SWAP_OF_NET = Decimal('0.03')"),
    ('swap bound takes the smaller', RULE, "bound = max(SWAP_OF_DEPOSIT * swap['deposit'],", "bound = min(SWAP_OF_DEPOSIT * swap['deposit'],"),
    ('swap bound drops the P/L term', RULE, "SWAP_OF_NET * abs(swap['originalNet']))", "0)"),
    ("swap bound on the original's total swap, not its net", RULE, "SWAP_OF_NET * abs(swap['originalNet']))", "SWAP_OF_NET * abs(swap['original']))"),
    ("swap bound on the re-test's net", RULE, "SWAP_OF_NET * abs(swap['originalNet']))", "SWAP_OF_NET * abs(swap['originalNet'] + swap['delta']))"),
    ('swap bound is strict', RULE, '        ok = abs(delta) <= bound', '        ok = abs(delta) < bound'),
    ('swap bound is one-sided', RULE, '        ok = abs(delta) <= bound', '        ok = delta <= bound'),
    ('unmeasured swap passes', RULE, "        rules.append(_rule('swap', False, 'not measured (%s)' % why,", "        rules.append(_rule('swap', True, 'not measured (%s)' % why,"),
    ('judge drops the deposit', RULE, '_msc(cut),\n                            deposit=deposit)', '_msc(cut))'),
    # Failure causes (6030527041): deals:fill_timing, capture:incomplete.
    ('fill timing ignores the orders', RULE, "    if not orders_matched or len(original) != len(retest):", "    if len(original) != len(retest):"),
    ('fill timing for entries too', RULE, "timing = lambda a, b: (a['deal_entry'] in CLOSING_ENTRIES and", "timing = lambda a, b: (True and"),
    ('fill timing for any field', RULE, "changed(a, b) <= FILL_TIMING_FIELDS", "True"),
    ('fill timing for profit alone', RULE, "and bool(changed(a, b) & {'server_time_msc', 'price'}))", ")"),
    ('fill timing never logged', RULE, "cause = None if deals['matched'] else deal_cause(orders_matched, old_deals, new_deals)", "cause = None"),
    ('incomplete capture not named', RULE, "cause='capture:incomplete' if incomplete else 'capture'", "cause='capture'"),
    ('first failing cause dropped', RULE, "firstFailingCause=first['cause'],", "firstFailingCause=None,"),
    ('total swap ignores floating swap', RULE, 'return total, total + sum(floating.values(), Decimal(0))', 'return total, total'),
    # The money rules: a cent, inclusive; balance on realized swap, equity on cumulative swap as of the last tick.
    ('money tolerance is two cents', RULE, "MONEY_TOLERANCE = Decimal('0.01')", "MONEY_TOLERANCE = Decimal('0.02')"),
    ('money tolerance is strict', RULE, "if residual > MONEY_TOLERANCE and item['first'] is None:", "if residual >= MONEY_TOLERANCE and item['first'] is None:"),
    ('balance ignores the swap', RULE, "(('balance', b[2] - a[2], b[4] - a[4])", "(('balance', b[2] - a[2], 0)"),
    ('equity on the realized swap', RULE, "('equity', b[3] - a[3], equity_swap))", "('equity', b[3] - a[3], b[4] - a[4]))"),
    ('equity ignores the last tick', RULE, '        quote = a[6] if a[6] and a[6] == b[6] else a[0]', '        quote = a[0]'),
    ('marks applied by time, not ordinal', RULE, 'while pending is not None and pending[0] < ordinal:', 'while pending is not None and pending[1] <= stamp:'),
    ('account rows need not line up', RULE, '        if a is None or b is None or a[:2] != b[:2]:', '        if a is None or b is None:'),
    ('a missing account row is ignored', RULE, 'enumerate(zip_longest(original_states, retest_states))', 'enumerate(zip(original_states, retest_states))'),
    ('reader ignores the quote time', RULE, 'Decimal(row[e]), int(row[q])', 'Decimal(row[e]), int(row[t])'),
    # Exact behaviour: orders (all but the ordinal) and deals (time, type, entry, lots, price, profit; magic and swap ignored).
    ('orders compare the ordinal', RULE, "ORDER_IGNORED = frozenset(('ordinal',))", 'ORDER_IGNORED = frozenset()'),
    ('orders never differ', RULE, 'orders = compare_rows(cut(old_orders), cut(new_orders), old_fields)',
     'orders = compare_rows(cut(old_orders), cut(old_orders), old_fields)'),
    ('unmeasured orders pass', RULE, "rules.append(_rule('orders', False, 'not measured", "rules.append(_rule('orders', True, 'not measured"),
    ('deals compare magic', RULE, "'price', 'profit')\nNUMERIC", "'price', 'profit', 'deal_magic')\nNUMERIC"),
    ('deals compare swap', RULE, "'price', 'profit')\nNUMERIC", "'price', 'profit', 'swap')\nNUMERIC"),
    ('deals ignore profit', RULE, "'price', 'profit')\nNUMERIC", "'price')\nNUMERIC"),
    ('deals ignore price', RULE, "'lots', 'price', 'profit')\nNUMERIC", "'lots', 'profit')\nNUMERIC"),
    ('unmeasured deals pass', RULE, "rules.append(_rule('deals', False, 'not measured", "rules.append(_rule('deals', True, 'not measured"),
    ('capture ignored', RULE, "rules.append(_rule('capture', not missing,", "rules.append(_rule('capture', True,"),
    ('a missing capture file is not recorded', RULE, "            run['missing'].append(name + '.csv missing')\n", "            pass\n"),
    # Max DD within 10% relative, both directions, inclusive; unmeasured fails.
    ('DD bar is 11%', RULE, "DD_REL = Decimal('0.10')", "DD_REL = Decimal('0.11')"),
    ('DD bar is strict', RULE, '        ok = abs(b - a) <= limit', '        ok = abs(b - a) < limit'),
    ('DD bar is one-sided', RULE, '        ok = abs(b - a) <= limit', '        ok = (b - a) <= limit'),
    ('unmeasured DD passes', RULE, "rules.append(_rule('max_dd', False,", "rules.append(_rule('max_dd', True,"),
    # The verdict: anything failed is requalify (fail-safe); first failing rule logged; no aggregate path.
    ('a failed rule re-bases', RULE, "verdict=REQUALIFY, firstFailingRule=first['rule']", "verdict=REBASED, firstFailingRule=first['rule']"),
    ('a failed rule is not_comparable', RULE, "verdict=REQUALIFY, firstFailingRule=first['rule']", "verdict=NOT_COMPARABLE, firstFailingRule=first['rule']"),
    ('first failing rule is the last', RULE, "first = next((row for row in rules if not row['ok']), None)",
     "first = next((row for row in reversed(rules) if not row['ok']), None)"),
    ('only the first failure is named', RULE, "failed = [row['rule'] for row in rules if not row['ok']]",
     "failed = [row['rule'] for row in rules if not row['ok']][:1]"),
    ('nothing measured passes', RULE, "check = check or dict(rules=[_rule('capture', False,", "check = check or dict(rules=[_rule('capture', True,"),
    ('judge skips the behaviour check', RULE, 'check = behaviour_check(read_run(old_deals', 'check = None and behaviour_check(read_run(old_deals'),
    ('exact reproduction is not the fast path', RULE, '    if reproduced:\n        return dict(blank, verdict=COMPARABLE',
     '    if False:\n        return dict(blank, verdict=COMPARABLE'),
    ('reproduction outranks identity', RULE, '    if identity_failed:\n        return dict(blank, verdict=NOT_COMPARABLE',
     '    if identity_failed and not reproduced:\n        return dict(blank, verdict=NOT_COMPARABLE'),
    ('swap cause mislabelled', RULE, 'tickHistoryDrift=dict(stamp, cause=SWAP_OR_SPEC,', 'tickHistoryDrift=dict(stamp, cause=HISTORY_OR_BEHAVIOUR,'),
    ('requalify cause mislabelled', RULE, 'tickHistoryDrift=dict(stamp, cause=HISTORY_OR_BEHAVIOUR,', 'tickHistoryDrift=dict(stamp, cause=SWAP_OR_SPEC,'),
    # Review flag on a re-based set (Claude-Mac, goatai#1885 6010080246).
    ('swap review bar is 6%', RULE, "SWAP_REVIEW_OF_NET = Decimal('0.05')", "SWAP_REVIEW_OF_NET = Decimal('0.06')"),
    ('swap review bar is inclusive', RULE, '    if delta > limit:\n        return True, (', '    if delta >= limit:\n        return True, ('),
    ('swap review is one-sided', RULE, 'delta, limit = abs(r - o), SWAP_REVIEW_OF_NET', 'delta, limit = (r - o), SWAP_REVIEW_OF_NET'),
    ('swap review ignores a losing net', RULE, 'SWAP_REVIEW_OF_NET * abs(o - base)', 'SWAP_REVIEW_OF_NET * (o - base)'),
    ('unsized swap drift not flagged', RULE, "        return True, 'swap drift could not be sized", "        return False, 'swap drift could not be sized"),
    ('swap review flag dropped', RULE, 'cause=SWAP_OR_SPEC, reviewFlag=flag,', 'cause=SWAP_OR_SPEC, reviewFlag=False,'),
    # Across builds: the same rule, recorded.
    ('evaluate never sees a cross build', VERDICT, "    cross_build = bool(((pins or {}).get('equivalence') or {}).get('mode') == 'active')",
     '    cross_build = False'),
    ('judge drops the cross build', RULE, 'max_equity_gap=equity_gap(old_rows, new_rows, cut),\n                    cross_build=cross_build)',
     'max_equity_gap=equity_gap(old_rows, new_rows, cut))'),
    ('history basis source dropped', RULE, "originalExportedAtBasis='set_mtime',", ''),
    # The verdict module.
    ('reproduction counts as identity', VERDICT, "if not item['ok'] and item['check'] != 'reproduced']", "if not item['ok']]"),
    ('requalify judged as a continuation', VERDICT, '    elif comparison == rebase_rule.REQUALIFY:\n', '    elif False:\n'),
    ('re-based is not comparable', VERDICT, 'comparable=comparison in (rebase_rule.COMPARABLE, rebase_rule.REBASED)',
     'comparable=comparison == rebase_rule.COMPARABLE'),
    ('verdict drops the first failing rule', VERDICT,
     "firstFailingRule=rebase.get('firstFailingRule'), firstFailingCause=rebase.get('firstFailingCause'),\n                firstDifference=rebase.get('firstDifference'),", ''),
    # Measurement for the drift stamp: the original span, entries only, the equity gap.
    ('forced final minute counted', RULE, '    inside = [row for row in rows if row[0] < cut]', '    inside = [row for row in rows if row[0] <= cut]'),
    ('closes counted as deals', RULE, "deal_count=sum(row['deal_entry'] == '0' for row in inside)", 'deal_count=len(inside)'),
    ('equity gap is the smallest', RULE, 'return float(max(gaps)) if gaps else None', 'return float(min(gaps)) if gaps else None'),
    # Every window on the re-test, never spliced.
    ('FOOS starts at the original end', RULE, 'FOOS=(to_date, tested_through)',
     "FOOS=(date.fromisoformat(original['evidence_end']) + timedelta(days=1), tested_through)"),
    ('windows from the original run', VERDICT, 'rebase_rule.rebased_windows(original, retest, new_rows, new_deals,',
     "rebase_rule.rebased_windows(original, retest, old_rows, old_deals,"),
    ('no re-based windows for requalify', VERDICT, '    if comparison in (rebase_rule.REBASED, rebase_rule.REQUALIFY):\n        # The re-test',
     '    if comparison == rebase_rule.REBASED:\n        # The re-test'),
    ('import restores the original FOOS', CATCHUP, 'original_foos=None if rebased else original_foos', 'original_foos=original_foos'),
    ('import gets no re-based windows', CATCHUP, "windows=verdict.get('rebasedWindows') if rebased else None", 'windows=None'),
    ('requalify carries status', CATCHUP, "carriesStatus=verdict.get('comparison') in ('comparable', 'comparable_rebased')",
     'carriesStatus=True'),
    ('requalify catches the original up', CATCHUP, "get('verdict') not in UNCARRIED]", "get('verdict') not in UNJUDGED]"),
    # Stamps on the verdict, the summary (the receipt) and evidence-version.json.
    ('verdict drops the drift stamp', VERDICT, "tickHistoryDrift=rebase.get('tickHistoryDrift'), rebasedWindows=windows,",
     'rebasedWindows=windows,'),
    ('verdict drops the history basis', VERDICT, "historyBasis=rebase.get('historyBasis'), tickHistoryDrift=", 'tickHistoryDrift='),
    ('version drops the stamps', CATCHUP,
     "                       comparison=verdict.get('comparison'), historyBasis=verdict.get('historyBasis'),\n                       tickHistoryDrift=verdict.get('tickHistoryDrift'), rebase=verdict.get('rebase'),\n",
     "                       rebase=verdict.get('rebase'),\n"),
    ('summary drops the drift stamp', CATCHUP,
     "                       tickHistoryDrift=verdict.get('tickHistoryDrift'),\n                       firstFailingRule=",
     '                       firstFailingRule='),
    ('summary drops the first failing rule', CATCHUP,
     ",\n                       firstFailingRule=verdict.get('firstFailingRule'), firstFailingCause=verdict.get('firstFailingCause'),\n                       firstDifference=verdict.get('firstDifference'))", ')'),
    # The OOS formula gates on the re-based evidence.
    ('requalify skips the gates', CATCHUP, "        if verdict.get('verdict') in ('not_comparable', 'unjudged'):",
     "        if verdict.get('verdict') in ('not_comparable', 'unjudged', 'requalify'):"),
    ('gates not stamped with their basis', CATCHUP, "            result.update(evidenceBasis='retest', comparison=comparison,",
     "            result.update(comparison=comparison,"),
    ('drift not redacted inside a lock', 'studio_heldout_guard.py', "    'rebase', 'tickHistoryDrift', 'rebasedWindows', 'firstDifference',\n", ''),
    # B58: an account.csv without rows (Sequence_Export_Account_Rows=false writes its header alone) is not measured, never passed.
    ('a header-only account.csv read as measured', RULE,
     "            if name == 'account' and next(iter(read_account(path)), None) is None:", "            if False:"),
    ('rows omitted by the capture named as merely absent', RULE, "ROWS_OMITTED if said else NO_ACCOUNT_ROWS", "NO_ACCOUNT_ROWS"),
    ('the money rules not told why', RULE,
     "            why = next((m for m in missing if m.endswith((ROWS_OMITTED, NO_ACCOUNT_ROWS))), why)", "            pass"),
    ('unmeasured balance and equity pass', RULE, "            rules.append(_rule(name, False, 'not measured (%s)' % why))",
     "            rules.append(_rule(name, True, 'not measured (%s)' % why))"),
    ('no account row before the cut passes both money rules', RULE,
     "        if money['rows'] == 0 and money['balance']['ok'] and money['equity']['ok']:", "        if False:"),
    # B60: hourly marks (Sequence_Export_Marks_Seconds=3600) are never read: swap, balance and equity not measured, named.
    # (B61 moved these three anchors: read_run now collects both claims, and the namings take MARKS_HOURLY or EVENT_ROWS_LIVE.)
    ('hourly marks read as minute marks', RULE,
     "                unread = ([MARKS_HOURLY] if package_marks_interval(folder)[0] != MARKS_SECONDS_DEFAULT else []) \\",
     "                unread = ([] if package_marks_interval(folder)[0] != MARKS_SECONDS_DEFAULT else []) \\"),
    ('hourly marks named as merely absent on the swap rule', RULE,
     "next((m for m in missing if m.endswith((MARKS_HOURLY, EVENT_ROWS_LIVE))), 'marks.csv missing') if swap['delta'] is None",
     "'marks.csv missing' if swap['delta'] is None"),
    ('hourly marks named as merely absent on the money rules', RULE,
     "        else:       # B60: and so are hourly marks; B61: and live event rows\n"
     "            why = next((m for m in missing if m.endswith((MARKS_HOURLY, EVENT_ROWS_LIVE))), why)",
     "        else:       # B60: and so are hourly marks; B61: and live event rows\n            pass"),
    ('an hourly claim said in one place read as minute marks', EVIDENCE,
     "    if not said and not footers:\n        return MARKS_SECONDS_DEFAULT, 0", "    if not said or not footers:\n        return MARKS_SECONDS_DEFAULT, 0"),
    # Codex 7594005184 / Claude-Mac 7594015076: a package without manifest.json is read for completion.csv's claim first.
    ('a missing manifest read as minute marks beside hourly footers', EVIDENCE,
     "    if not (folder / 'manifest.json').is_file():\n        return marks_interval({}, completion)",
     "    if not (folder / 'manifest.json').is_file():\n        return MARKS_SECONDS_DEFAULT, 0"),
    # B61 (Claude-Mac goatai#3136 7601056465): live event rows (Sequence_Export_Event_Rows=live) are never read either until
    # gate 5 proves their swap reads equal an "all" capture's: swap, balance and equity not measured, named.
    ('live event rows read as every event row', RULE,
     "                    + ([EVENT_ROWS_LIVE] if package_event_rows(folder)[0] != EVENT_ROWS_ALL else [])",
     "                    + []"),
    ('a package with hourly marks and live event rows names only the first', RULE,
     "                    run['missing'].extend(unread)", "                    run['missing'].append(unread[0])"),
    ('live event rows named as merely absent on the swap rule', RULE,
     "m.endswith((MARKS_HOURLY, EVENT_ROWS_LIVE))), 'marks.csv missing')", "m.endswith(MARKS_HOURLY)), 'marks.csv missing')"),
    ('live event rows named as merely absent on the money rules', RULE,
     "m.endswith((MARKS_HOURLY, EVENT_ROWS_LIVE))), why)", "m.endswith(MARKS_HOURLY)), why)"),
    ('a live claim said in one place read as every event row', EVIDENCE,
     "    if not said and not footers:\n        return EVENT_ROWS_ALL, 0", "    if not said or not footers:\n        return EVENT_ROWS_ALL, 0"),
    ('a missing manifest read as every event row beside live footers', EVIDENCE,
     "    if not (folder / 'manifest.json').is_file():\n        return event_rows({}, completion)",
     "    if not (folder / 'manifest.json').is_file():\n        return EVENT_ROWS_ALL, 0"),
]


def run(mutation=None, scratch=None):
    """The catch-up tests on a copy of controller/ with one mutation applied (none: the copy as it is).
    Returns the runner's exit code and its report."""
    with tempfile.TemporaryDirectory(dir=scratch) as work:
        copy = Path(work) / 'controller'
        shutil.copytree(CONTROLLER, copy, ignore=shutil.ignore_patterns('__pycache__'))
        if mutation:
            label, name, old, new = mutation
            module = copy / name
            text = module.read_text(encoding='utf-8').replace('\r\n', '\n')
            if text.count(old) != 1:
                raise SystemExit('mutation anchor missing or repeated: ' + label)
            module.write_text(text.replace(old, new, 1), encoding='utf-8')
        log = Path(work) / 'log.txt'
        result = subprocess.run([sys.executable, '-B', '-c', RUNNER, str(copy), str(log)], timeout=900,
                                capture_output=True, text=True,
                                creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        return result.returncode, (log.read_text(encoding='utf-8') if log.exists() else '')


def main():
    scratch = os.environ.get('GOAT_MUTATION_TMP') or None
    # The unmutated copy must pass first: a copy that fails on its own (a test reading a file outside controller/, as the
    # hold-up script's did until 7d3f1e0) would read every mutant as caught (second reader P3-2 on GOAT-EA#387).
    code, report = run(scratch=scratch)
    if code != 0:
        raise SystemExit('the unmutated copy fails the catch-up tests, so no mutant can be read:\n' + report[-3000:])
    caught = 0
    clock = MutantClock(Path(__file__).stem)
    for mutation in MUTATIONS:
        label = mutation[0]
        started = clock.start()
        code, report = run(mutation, scratch)
        # Caught means the tests ran and failed, not that the copy broke.
        failed = code == 1 and 'FAILED (' in report and 'ImportError' not in report and 'SyntaxError' not in report
        caught += failed
        print(('CAUGHT ' if failed else 'MISSED ') + label + clock.lap(label, started))
    clock.report()
    print(f'{caught}/{len(MUTATIONS)} mutations caught')
    return 0 if caught == len(MUTATIONS) else 1


if __name__ == '__main__':
    sys.exit(main())
