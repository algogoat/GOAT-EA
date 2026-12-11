import json
from pathlib import Path
import shutil
import tempfile
import unittest

import studio_evidence as ev

FIXTURES = Path(__file__).parent / 'fixtures' / 'oosc'
G6_AUDUSD = 'g6/deploy/R02291b683f2bc5a39857/AUDUSD/GOAT V1.49 AUDUSD,M1_Trds=406_Prf=278_DD=91_PF=1.57_SR=2.92_ARF=0.315.set'
G6_WS30_DONE = 'g6/deploy/R31019b1ffd701fff0826/WS30/GOAT V1.49 WS30,M1_Trds=1089_Prf=1695_DD=357_PF=1.51_SR=2.54_ARF=0.443.set'
G6_WS30_ROWS = 'g6/deploy/R31019b1ffd701fff0826/WS30/GOAT V1.49 WS30,M1_Trds=1215_Prf=1866_DD=430_PF=1.64_SR=3.08_ARF=0.504.set'
G6_XAUUSD = 'g6/deploy/R04049bbe9cc1b1fe6c3f/XAUUSD/GOAT V1.49 XAUUSD,M1_Trds=587_Prf=984_DD=3362_PF=1.05_SR=0.49_ARF=0.032.set'
R8_USDCHF = 'r8/deploy/R1696f82a0d700d5c7279/USDCHF/GOAT V1.49 USDCHF,M1_Trds=198_Prf=1990_DD=415_PF=3.82_SR=8.73_ARF=0.295.set'


class FixtureCase(unittest.TestCase):
    """Real exports from the g6 batch (window 2025.10.17-2026.08.28, forward 2026.07.17) and an
    earlier long run (BOOS 2024.12.26, 2025.06.26-2026.06.26, forward 2026.03.26), trimmed."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name) / 'GOAT'
        shutil.copytree(FIXTURES, self.root)

    def tearDown(self):
        self.tmp.cleanup()

    def path(self, relative):
        return self.root / relative


class ReadExportTests(FixtureCase):
    def test_complete_capture_sets_the_evidence_end(self):
        export = ev.read_export(self.path(G6_AUDUSD))
        self.assertEqual((export['ea_name'], export['symbol'], export['period']), ('GOAT V1.49', 'AUDUSD', 'M1'))
        self.assertEqual(export['metrics'], dict(trades=406, profit=278, dd=91, pf=1.57, sr=2.92, arf=0.315))
        self.assertEqual(export['alias'], 'R02291b683f2bc5a39857')
        self.assertEqual(export['member'], 'R02291b683f2bc5a39857')
        self.assertEqual((export['evidence_start'], export['evidence_end'], export['evidence_end_source']),
                         ('2025-10-03', '2026-09-30', 'capture'))
        # The EA asked for ToDate 2026.10.02 (Thursday evidence); this symbol's ticks ended a day early.
        self.assertEqual(export['requested_end'], '2026-10-01')
        self.assertTrue(export['history_short'])
        self.assertEqual(export['windows']['FWD'], dict(start='2026-07-17', end='2026-08-28', days=30, trades=44, pl=21.0))
        self.assertEqual(export['windows']['FOOS']['end'], '2026-09-30')
        self.assertEqual(export['csv_last_date'], '2026-09-30')
        self.assertTrue(export['capture']['complete'])
        self.assertTrue(export['capture']['set_binding_matches'])
        self.assertEqual(export['capture']['initial_equity'], 100000)
        self.assertEqual(export['threshold'], dict(min_arf=0.2, min_sr=2.5, basis='run_export_settings', passing=True, profit_positive=True,
                                                   arf_margin=0.115, sr_margin=0.42, source='export_file_name_metrics',
                                                   status='passed', missed=[], retest_eligible=True))
        self.assertEqual((export['qualification']['schema'], export['qualification']['status'], export['qualification']['set_sha256']),
                         ('goat-export-qualification-v1', 'passed', export['set_sha256']))
        self.assertEqual(export['tester']['ForwardDate'], '2026.07.17')
        self.assertEqual(export['tester']['ExecutionMode'], 0)
        self.assertEqual(export['run']['run_id'], 'g6')
        self.assertEqual(export['problems'], [])
        self.assertEqual(len(export['values_sha256']), 64)

    def test_full_thursday_end_and_incomplete_capture_uses_header(self):
        done = ev.read_export(self.path(G6_WS30_DONE))
        self.assertEqual((done['evidence_end'], done['history_short']), ('2026-10-01', False))
        rows = ev.read_export(self.path(G6_WS30_ROWS))
        self.assertFalse(rows['capture']['complete'])
        self.assertIn('row resource limit', rows['capture']['reason'])
        self.assertEqual((rows['evidence_end'], rows['evidence_end_source']), ('2026-10-01', 'set_header'))
        self.assertTrue(rows['threshold']['passing'])

    def test_below_threshold_keep_is_flagged(self):
        export = ev.read_export(self.path(G6_XAUUSD))
        self.assertFalse(export['threshold']['passing'])
        self.assertEqual((export['threshold']['arf_margin'], export['threshold']['sr_margin']), (-0.168, -2.01))
        self.assertEqual((export['qualification']['status'], export['qualification']['missed'],
                          export['qualification']['selection']), ('below_threshold', ['SR', 'ARF'], 'best_of_failed_search'))
        self.assertEqual(export['evidence_end'], '2026-10-01')

    def test_earlier_run_ends_last_thursday(self):
        export = ev.read_export(self.path(R8_USDCHF))
        self.assertEqual((export['evidence_start'], export['evidence_end']), ('2024-12-26', '2026-09-24'))
        self.assertEqual(export['tester']['ForwardDate'], '2026.03.26')
        self.assertEqual(export['run']['back_oos_date'], '2024.12.26')

    def test_library_copy_without_run_files(self):
        copy = self.root / 'library' / 'source'
        copy.mkdir(parents=True)
        stem = Path(G6_AUDUSD).name[:-4]
        source = self.path(G6_AUDUSD).parent
        for name in (stem + '.set', stem + '.csv'):
            shutil.copyfile(source / name, copy / name)
        shutil.copytree(source / (stem + '.goatseq'), copy / (stem + '.goatseq'))
        export = ev.read_export(copy / (stem + '.set'))
        self.assertIsNone(export['run'])
        self.assertIsNone(export['tester'])
        # Margins still read against GOAT's minimum defaults (for a scored qualification), but without
        # the run's own export_settings.GOAT nothing may pass (goat-export-qualification-v1).
        self.assertEqual(export['threshold']['basis'], 'goat_minimum_defaults')
        self.assertFalse(export['threshold']['passing'])
        self.assertEqual((export['qualification']['status'], export['qualification']['missed']), ('unknown', ['thresholds_unavailable']))
        self.assertTrue(export['threshold']['retest_eligible'])   # catch-up eligibility is unchanged
        self.assertEqual(export['evidence_end'], '2026-09-30')

    def test_capture_bound_to_another_set_is_not_evidence(self):
        stem = Path(G6_AUDUSD).name[:-4]
        manifest = self.path(G6_AUDUSD).parent / (stem + '.goatseq') / 'manifest.json'
        value = json.loads(manifest.read_text(encoding='utf-8'))
        value['exports']['set']['sha256'] = '0' * 64
        manifest.write_text(json.dumps(value), encoding='utf-8')
        export = ev.read_export(self.path(G6_AUDUSD))
        self.assertIsNone(export['capture'])
        self.assertEqual(export['evidence_end_source'], 'set_header')
        self.assertIn('bound to a different SET', export['problems'][0])

    def test_optimization_set_is_not_an_export(self):
        bad = self.root / 'template.set'
        bad.write_bytes('EA_Desc=x\r\nGrid_Size=1||1||1||3||Y\r\n'.encode('utf-16'))
        with self.assertRaisesRegex(ValueError, 'optimization axes'):
            ev.read_export(bad)

    def test_stem_parser_handles_spaces(self):
        parsed = ev.parse_stem('GOAT V1.49 GER40 cash,H1_Trds=10_Prf=-5.5_DD=3_PF=0.9_SR=1_ARF=0.1', 'GER40 cash')
        self.assertEqual((parsed['ea_name'], parsed['symbol'], parsed['period']), ('GOAT V1.49', 'GER40 cash', 'H1'))
        self.assertEqual(parsed['metrics']['profit'], -5.5)
        self.assertEqual(ev.parse_stem('GOAT V1.49 US500#,MN1_Trds=1_Prf=1_DD=1_PF=1_SR=1_ARF=1')['period'], 'MN1')
        self.assertIsNone(ev.parse_stem('GOAT V1.49 AUDUSD,M1_Trds=1'))

    def test_weekdays_and_server_dates(self):
        from datetime import date
        self.assertEqual(ev.weekdays(date(2026, 9, 25), date(2026, 10, 2)), 6)
        self.assertEqual(ev.weekdays(date(2026, 10, 1), date(2026, 10, 2)), 2)
        self.assertEqual(ev.weekdays(date(2026, 10, 3), date(2026, 10, 4)), 0)
        self.assertEqual(ev.weekdays(date(2026, 10, 2), date(2026, 10, 1)), 0)
        self.assertEqual(ev.server_date(1790812798000).isoformat(), '2026-09-30')
        self.assertEqual(ev.server_msc(date(2026, 10, 2)), 1790899200000)


class AccountRowsTests(unittest.TestCase):
    """B58 (goatai loser-backcast prereg section 8, storage item 6): a capture run with Sequence_Export_Account_Rows=false
    writes account.csv's header only and says so in its manifest and completion.csv. The package is read as omitted only
    when both say so with one count beside a header-only account.csv; anything else fails closed. A package that says
    nothing is read as before: its account.csv is not opened."""

    def setUp(self):
        from datetime import date
        from test_studio_catchup_verdict import daily, make_unit, omit_account_rows, trading
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.rows = daily(date(2026, 1, 5), date(2026, 2, 27), 10000, 5)
        self.unit = lambda name, **kw: make_unit(Path(self.tmp.name) / name, rows=self.rows,
                                                 deals=trading(date(2026, 1, 5), date(2026, 2, 27), 1, 2.0), **kw)
        self.omit = omit_account_rows
        self.units = 0

    def package(self, set_path):
        return Path(str(set_path)[:-4] + '.goatseq')

    def edit(self, path, old, new):
        text = path.read_text(encoding='utf-8')
        self.assertIn(old, text)
        path.write_text(text.replace(old, new, 1), encoding='utf-8')

    def test_a_package_that_says_nothing_is_read_as_before_without_opening_account_csv(self):
        set_path = self.unit('plain')
        before = ev.read_capture(self.package(set_path), None)
        self.assertNotIn('account_rows', before)
        self.assertNotIn('account_rows_omitted', before)
        (self.package(set_path) / 'account.csv').unlink()        # never opened: the committed fixtures carry none
        self.assertEqual(ev.read_capture(self.package(set_path), None), before)
        self.assertEqual(ev.account_rows(self.package(set_path), {}, {}), (ev.ACCOUNT_ROWS_WRITTEN, None))

    def test_an_omission_said_in_both_places_beside_the_header_is_read(self):
        set_path = self.unit('omitted')
        package, count = self.omit(set_path)
        self.assertEqual(count, len(self.rows))
        self.assertEqual((package / 'account.csv').read_bytes(), (ev.ACCOUNT_HEADER + '\r\n').encode('utf-8'))
        capture = ev.read_capture(package, None)
        self.assertTrue(capture['complete'])
        self.assertEqual((capture['account_rows'], capture['account_rows_omitted']), ('omitted', count))
        export = ev.read_export(set_path)
        self.assertEqual((export['problems'], export['evidence_end_source']), ([], 'capture'))
        self.assertEqual(export['capture']['account_rows'], 'omitted')

    def refused(self, mutate, pattern):
        self.units += 1
        set_path = self.unit('refused%d' % self.units)
        package, count = self.omit(set_path)
        mutate(package, count)
        with self.assertRaisesRegex(ValueError, pattern):
            ev.read_capture(package, None)
        export = ev.read_export(set_path)
        self.assertIsNone(export['capture'])
        self.assertRegex(export['problems'][0], '^Sequence package unreadable: ' + pattern)

    def test_an_omission_said_in_one_place_only_is_refused(self):
        def manifest_only(package, count):
            self.edit(package / 'completion.csv', 'account_rows,omitted\naccount_rows_omitted,%d\n' % count, '')
        def completion_only(package, count):
            manifest = json.loads((package / 'manifest.json').read_text(encoding='utf-8'))
            del manifest['sampling']['accountRows'], manifest['sampling']['accountRowsOmitted']
            (package / 'manifest.json').write_text(json.dumps(manifest), encoding='utf-8')
        for mutate in (manifest_only, completion_only):
            with self.subTest(mutate.__name__):
                self.refused(mutate, 'Sequence package account rows: the manifest says')

    def test_an_omission_with_another_word_or_count_is_refused(self):
        def sampling(**change):
            def mutate(package, count):
                manifest = json.loads((package / 'manifest.json').read_text(encoding='utf-8'))
                manifest['sampling'].update({k: (v(count) if callable(v) else v) for k, v in change.items()})
                (package / 'manifest.json').write_text(json.dumps(manifest), encoding='utf-8')
            return mutate
        cases = dict(manifest_word=sampling(accountRows='sampled'), count_as_text=sampling(accountRowsOmitted=lambda n: str(n)),
                     count_negative=sampling(accountRowsOmitted=-1), count_as_bool=sampling(accountRowsOmitted=True),
                     counts_disagree=sampling(accountRowsOmitted=lambda n: n + 1),
                     completion_word=lambda package, count: self.edit(package / 'completion.csv', 'account_rows,omitted', 'account_rows,written'))
        for name, mutate in cases.items():
            with self.subTest(name):
                self.refused(mutate, 'Sequence package account rows: the manifest says')

    def test_an_omission_beside_rows_or_no_header_is_refused(self):
        row = '1,1767607200000,1767607200000,minute,10000,10000,0,0,0,0,0,0,0\r\n'
        cases = dict(rows=(lambda package, count: (package / 'account.csv').write_bytes((ev.ACCOUNT_HEADER + '\r\n' + row).encode('utf-8')),
                           'account.csv holds rows'),
                     missing=(lambda package, count: (package / 'account.csv').unlink(), 'account.csv is missing'),
                     other_header=(lambda package, count: (package / 'account.csv').write_bytes(b'ordinal,balance\r\n'),
                                   "account.csv does not start with the EA's account header"))
        for name, (mutate, pattern) in cases.items():
            with self.subTest(name):
                self.refused(mutate, 'Sequence package account rows: the package says they were omitted, but ' + pattern)

    def test_an_incomplete_capture_keeps_its_own_reason(self):
        set_path = self.unit('incomplete', complete=False)
        package, count = self.omit(set_path)
        self.edit(package / 'completion.csv', 'account_rows,omitted\n', '')
        capture = ev.read_capture(package, None)
        self.assertEqual((capture['complete'], capture['reason']), (False, '2000000 row resource limit exceeded'))
        self.assertNotIn('account_rows', capture)

    def test_account_csv_rows_reads_only_its_head(self):
        path = Path(self.tmp.name) / 'account.csv'
        header = ev.ACCOUNT_HEADER.encode('utf-8')
        for raw, expected in ((header + b'\r\n', False), (header, False), (b'\xef\xbb\xbf' + header + b'\n', False),
                              (header + b'\r\n\r\n', False), (header + b'\r\n1,2,3\r\n', True),
                              (header + b'\r\n' + b'\r\n' * ev.ACCOUNT_HEAD_BYTES, True)):
            with self.subTest(raw=raw[-12:]):
                path.write_bytes(raw)
                self.assertIs(ev.account_csv_rows(path), expected)
        for raw in (b'', b'ordinal,server_time_msc\r\n1,2\r\n'):
            path.write_bytes(raw)
            with self.assertRaisesRegex(ValueError, "does not start with the EA's account header"):
                ev.account_csv_rows(path)
        path.unlink()
        with self.assertRaisesRegex(ValueError, 'account.csv is missing'):
            ev.account_csv_rows(path)


class MarksIntervalTests(unittest.TestCase):
    """B60 (goatai loser-backcast prereg section 15, entry 7): a capture run with Sequence_Export_Marks_Seconds=3600 writes its
    minute frame on hour ends only and says so in its manifest (sampling marksSeconds, marksFramesSkipped) and completion.csv
    (marks_seconds, marks_frames_skipped). The package is read as hourly only when both say 3600 with one count; anything
    else fails closed. A package that says nothing is a minute capture (60, 0), read as before; marks.csv is never opened."""

    def setUp(self):
        from datetime import date
        from test_studio_catchup_verdict import daily, hourly_marks, make_unit, omit_account_rows, trading
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.rows = daily(date(2026, 1, 5), date(2026, 2, 27), 10000, 5)
        self.unit = lambda name, **kw: make_unit(Path(self.tmp.name) / name, rows=self.rows,
                                                 deals=trading(date(2026, 1, 5), date(2026, 2, 27), 1, 2.0), **kw)
        self.hourly, self.omit = hourly_marks, omit_account_rows
        self.units = 0

    def package(self, set_path):
        return Path(str(set_path)[:-4] + '.goatseq')

    def edit(self, path, old, new):
        text = path.read_text(encoding='utf-8')
        self.assertIn(old, text)
        path.write_text(text.replace(old, new, 1), encoding='utf-8')

    def sampling(self, package, **change):
        manifest = json.loads((package / 'manifest.json').read_text(encoding='utf-8'))
        manifest['sampling'].update(change)
        for key in [key for key, value in change.items() if value is None]:
            del manifest['sampling'][key]
        (package / 'manifest.json').write_text(json.dumps(manifest), encoding='utf-8')

    def test_a_package_that_says_nothing_is_a_minute_capture_read_as_before(self):
        set_path = self.unit('plain')
        package = self.package(set_path)
        before = ev.read_capture(package, None)
        self.assertNotIn('marks_seconds', before)
        self.assertNotIn('marks_frames_skipped', before)
        (package / 'marks.csv').unlink()                       # never opened
        self.assertEqual(ev.read_capture(package, None), before)
        self.assertEqual(ev.marks_interval({}, {}), (ev.MARKS_SECONDS_DEFAULT, 0))
        self.assertEqual(ev.package_marks_interval(package), (60, 0))
        (package / 'manifest.json').unlink()                   # no manifest states no interval, as read_capture reads none
        self.assertEqual(ev.package_marks_interval(package), (60, 0))

    def test_hourly_marks_said_in_both_places_are_read(self):
        set_path = self.unit('hourly')
        package, skipped = self.hourly(set_path)
        self.assertEqual(skipped, 59 * len(self.rows))
        (package / 'marks.csv').unlink()                       # never opened
        capture = ev.read_capture(package, None)
        self.assertTrue(capture['complete'])
        self.assertEqual((capture['marks_seconds'], capture['marks_frames_skipped']), (3600, skipped))
        self.assertNotIn('account_rows', capture)
        self.assertEqual(ev.package_marks_interval(package), (3600, skipped))
        export = ev.read_export(set_path)
        self.assertEqual((export['problems'], export['evidence_end_source']), ([], 'capture'))
        self.assertEqual(export['capture']['marks_seconds'], 3600)
        self.assertEqual(ev.marks_interval(dict(sampling=dict(marksSeconds=3600, marksFramesSkipped=0)),
                                           dict(marks_seconds='3600', marks_frames_skipped='0')), (3600, 0))

    def test_hourly_marks_combine_with_account_rows_omitted(self):
        set_path = self.unit('both')
        package, omitted = self.omit(set_path)
        _, skipped = self.hourly(set_path)
        self.assertEqual(skipped, 59 * omitted)
        manifest = json.loads((package / 'manifest.json').read_text(encoding='utf-8'))
        self.assertEqual(list(manifest['sampling'])[-4:], ['marksSeconds', 'marksFramesSkipped', 'accountRows', 'accountRowsOmitted'])
        lines = (package / 'completion.csv').read_text(encoding='utf-8').splitlines()
        self.assertEqual(lines[1:5], ['account_rows,omitted', 'account_rows_omitted,%d' % omitted, 'marks_seconds,3600',
                                      'marks_frames_skipped,%d' % skipped])
        capture = ev.read_capture(package, None)
        self.assertEqual((capture['account_rows'], capture['account_rows_omitted'], capture['marks_seconds'], capture['marks_frames_skipped']),
                         ('omitted', omitted, 3600, skipped))
        # Each claim is checked on its own: a bad marks claim beside a good omission is refused, and the reverse.
        self.edit(package / 'completion.csv', 'marks_seconds,3600\n', 'marks_seconds,60\n')
        with self.assertRaisesRegex(ValueError, 'Sequence package marks interval: the manifest says'):
            ev.read_capture(package, None)
        self.edit(package / 'completion.csv', 'marks_seconds,60\n', 'marks_seconds,3600\n')
        self.edit(package / 'completion.csv', 'account_rows,omitted\n', '')
        with self.assertRaisesRegex(ValueError, 'Sequence package account rows: the manifest says'):
            ev.read_capture(package, None)
        self.assertEqual(ev.package_marks_interval(package), (3600, skipped))      # the marks claim alone still holds

    def refused(self, mutate, pattern='Sequence package marks interval: the manifest says'):
        self.units += 1
        set_path = self.unit('refused%d' % self.units)
        package, skipped = self.hourly(set_path)
        mutate(package, skipped)
        with self.assertRaisesRegex(ValueError, pattern):
            ev.read_capture(package, None)
        with self.assertRaisesRegex(ValueError, pattern):
            ev.package_marks_interval(package)
        export = ev.read_export(set_path)
        self.assertIsNone(export['capture'])
        self.assertRegex(export['problems'][0], '^Sequence package unreadable: ' + pattern)

    def test_hourly_marks_said_in_one_place_only_are_refused(self):
        def manifest_only(package, skipped):
            self.edit(package / 'completion.csv', 'marks_seconds,3600\nmarks_frames_skipped,%d\n' % skipped, '')
        def completion_only(package, skipped):
            self.sampling(package, marksSeconds=None, marksFramesSkipped=None)
        def count_in_manifest_only(package, skipped):
            self.edit(package / 'completion.csv', 'marks_frames_skipped,%d\n' % skipped, '')
        for mutate in (manifest_only, completion_only, count_in_manifest_only):
            with self.subTest(mutate.__name__):
                self.refused(mutate)

    def test_hourly_footers_beside_a_missing_manifest_are_refused_never_minute_marks(self):
        # Codex 7594005184, Claude-Mac 7594015076: a partial or copied package with completion.csv's hourly footers and no
        # manifest.json must not read as minute marks. Both files are read before any default, so the one-sided claim fails.
        set_path = self.unit('nomanifest')
        package, skipped = self.hourly(set_path)
        (package / 'manifest.json').unlink()
        self.assertIsNone(ev.read_capture(package, None))           # no manifest: read_capture reads no capture, as before
        with self.assertRaisesRegex(ValueError, r'Sequence package marks interval: the manifest says \{\} and completion.csv'):
            ev.package_marks_interval(package)
        # The count alone, or the interval alone, is a claim too.
        for line in ('marks_seconds,3600\n', 'marks_frames_skipped,%d\n' % skipped):
            with self.subTest(left=line.strip()):
                self.units += 1
                one = self.unit('nomanifest%d' % self.units)
                kept, count = self.hourly(one)
                (kept / 'manifest.json').unlink()
                other = 'marks_frames_skipped,%d\n' % count if line.startswith('marks_seconds') else 'marks_seconds,3600\n'
                self.edit(kept / 'completion.csv', other, '')
                with self.assertRaisesRegex(ValueError, 'Sequence package marks interval: the manifest says'):
                    ev.package_marks_interval(kept)
        # Neither file states an interval: the legacy default, as before (a folder with neither file included).
        bare = self.package(self.unit('bare'))
        (bare / 'manifest.json').unlink()
        self.assertEqual(ev.package_marks_interval(bare), (60, 0))
        (bare / 'completion.csv').unlink()
        self.assertEqual(ev.package_marks_interval(bare), (60, 0))

    def test_another_interval_or_count_is_refused(self):
        sampling = lambda **change: (lambda package, skipped: self.sampling(package, **{k: (v(skipped) if callable(v) else v)
                                                                                        for k, v in change.items()}))
        completion = lambda old, new: (lambda package, skipped: self.edit(package / 'completion.csv', old, new))
        cases = dict(manifest_60=sampling(marksSeconds=60), manifest_7200=sampling(marksSeconds=7200),
                     manifest_as_text=sampling(marksSeconds='3600'), manifest_as_float=sampling(marksSeconds=3600.0),
                     manifest_as_bool=sampling(marksSeconds=True), count_as_text=sampling(marksFramesSkipped=lambda n: str(n)),
                     count_negative=sampling(marksFramesSkipped=-1), count_as_bool=sampling(marksFramesSkipped=True),
                     counts_disagree=sampling(marksFramesSkipped=lambda n: n + 1),
                     completion_60=completion('marks_seconds,3600', 'marks_seconds,60'),
                     completion_spelled=completion('marks_seconds,3600', 'marks_seconds,3600.0'))
        for name, mutate in cases.items():
            with self.subTest(name):
                self.refused(mutate)
        # The default said out loud is refused too: the EA writes nothing at 60.
        said = (dict(sampling=dict(marksSeconds=60, marksFramesSkipped=0)), dict(marks_seconds='60', marks_frames_skipped='0'))
        with self.assertRaisesRegex(ValueError, 'Sequence package marks interval'):
            ev.marks_interval(*said)
        # A count that is not a whole number is refused even where both places spell it alike.
        for count in (-1, True, '5', 5.0):
            with self.subTest(count=count), self.assertRaisesRegex(ValueError, 'Sequence package marks interval'):
                ev.marks_interval(dict(sampling=dict(marksSeconds=3600, marksFramesSkipped=count)),
                                  dict(marks_seconds='3600', marks_frames_skipped=str(count)))

    def test_an_incomplete_capture_keeps_its_own_reason(self):
        set_path = self.unit('incomplete', complete=False)
        package, _ = self.hourly(set_path)
        self.edit(package / 'completion.csv', 'marks_seconds,3600\n', '')
        capture = ev.read_capture(package, None)
        self.assertEqual((capture['complete'], capture['reason']), (False, '2000000 row resource limit exceeded'))
        self.assertNotIn('marks_seconds', capture)


class EventRowsTests(unittest.TestCase):
    """B61 (Claude-Mac goatai#3136 7601056465): a capture run with Sequence_Export_Event_Rows=live writes an event frame's
    marks row only for the sequences live in it and says so in its manifest (sampling eventRows, eventRowsSkipped) and
    completion.csv (event_rows, event_rows_skipped). The package is read as live only when both say live with one count;
    anything else fails closed. A package that says nothing writes every event row ("all", 0), read as before; marks.csv is
    never opened."""

    def setUp(self):
        from datetime import date
        from test_studio_catchup_verdict import daily, hourly_marks, live_event_rows, make_unit, omit_account_rows, trading
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.rows = daily(date(2026, 1, 5), date(2026, 2, 27), 10000, 5)
        self.unit = lambda name, **kw: make_unit(Path(self.tmp.name) / name, rows=self.rows,
                                                 deals=trading(date(2026, 1, 5), date(2026, 2, 27), 1, 2.0), **kw)
        self.live, self.hourly, self.omit = live_event_rows, hourly_marks, omit_account_rows
        self.units = 0

    def package(self, set_path):
        return Path(str(set_path)[:-4] + '.goatseq')

    def edit(self, path, old, new):
        text = path.read_text(encoding='utf-8')
        self.assertIn(old, text)
        path.write_text(text.replace(old, new, 1), encoding='utf-8')

    def sampling(self, package, **change):
        manifest = json.loads((package / 'manifest.json').read_text(encoding='utf-8'))
        manifest['sampling'].update(change)
        for key in [key for key, value in change.items() if value is None]:
            del manifest['sampling'][key]
        (package / 'manifest.json').write_text(json.dumps(manifest), encoding='utf-8')

    def test_a_package_that_says_nothing_writes_every_event_row_read_as_before(self):
        set_path = self.unit('plain')
        package = self.package(set_path)
        before = ev.read_capture(package, None)
        self.assertNotIn('event_rows', before)
        self.assertNotIn('event_rows_skipped', before)
        (package / 'marks.csv').unlink()                       # never opened
        self.assertEqual(ev.read_capture(package, None), before)
        self.assertEqual(ev.event_rows({}, {}), (ev.EVENT_ROWS_ALL, 0))
        self.assertEqual(ev.package_event_rows(package), ('all', 0))
        (package / 'manifest.json').unlink()                   # no manifest states no mode, as read_capture reads none
        self.assertEqual(ev.package_event_rows(package), ('all', 0))

    def test_live_event_rows_said_in_both_places_are_read(self):
        set_path = self.unit('live')
        package, skipped = self.live(set_path)
        self.assertEqual(skipped, 3 * len(self.rows))
        (package / 'marks.csv').unlink()                       # never opened
        capture = ev.read_capture(package, None)
        self.assertTrue(capture['complete'])
        self.assertEqual((capture['event_rows'], capture['event_rows_skipped']), ('live', skipped))
        self.assertNotIn('account_rows', capture)
        self.assertNotIn('marks_seconds', capture)
        self.assertEqual(ev.package_event_rows(package), ('live', skipped))
        self.assertEqual(ev.package_marks_interval(package), (60, 0))   # the B60 claim is its own
        export = ev.read_export(set_path)
        self.assertEqual((export['problems'], export['evidence_end_source']), ([], 'capture'))
        self.assertEqual(export['capture']['event_rows'], 'live')
        self.assertEqual(ev.event_rows(dict(sampling=dict(eventRows='live', eventRowsSkipped=0)),
                                       dict(event_rows='live', event_rows_skipped='0')), ('live', 0))

    def test_live_event_rows_combine_with_hourly_marks_and_account_rows_omitted(self):
        set_path = self.unit('all3')
        package, omitted = self.omit(set_path)
        _, hourly = self.hourly(set_path)
        _, skipped = self.live(set_path)
        self.assertEqual(skipped, 3 * omitted)
        manifest = json.loads((package / 'manifest.json').read_text(encoding='utf-8'))
        self.assertEqual(list(manifest['sampling'])[-6:], ['marksSeconds', 'marksFramesSkipped', 'eventRows', 'eventRowsSkipped',
                                                           'accountRows', 'accountRowsOmitted'])
        lines = (package / 'completion.csv').read_text(encoding='utf-8').splitlines()
        self.assertEqual(lines[1:7], ['account_rows,omitted', 'account_rows_omitted,%d' % omitted, 'marks_seconds,3600',
                                      'marks_frames_skipped,%d' % hourly, 'event_rows,live', 'event_rows_skipped,%d' % skipped])
        capture = ev.read_capture(package, None)
        self.assertEqual((capture['account_rows'], capture['account_rows_omitted'], capture['marks_seconds'], capture['marks_frames_skipped'],
                          capture['event_rows'], capture['event_rows_skipped']), ('omitted', omitted, 3600, hourly, 'live', skipped))
        # Each claim is checked on its own: a bad event-rows claim beside good B58 and B60 claims is refused, and the reverse.
        self.edit(package / 'completion.csv', 'event_rows,live\n', 'event_rows,all\n')
        with self.assertRaisesRegex(ValueError, 'Sequence package event rows: the manifest says'):
            ev.read_capture(package, None)
        self.assertEqual(ev.package_marks_interval(package), (3600, hourly))      # the marks claim alone still holds
        self.edit(package / 'completion.csv', 'event_rows,all\n', 'event_rows,live\n')
        self.edit(package / 'completion.csv', 'marks_seconds,3600\n', '')
        with self.assertRaisesRegex(ValueError, 'Sequence package marks interval: the manifest says'):
            ev.read_capture(package, None)
        self.assertEqual(ev.package_event_rows(package), ('live', skipped))      # the event-rows claim alone still holds

    def refused(self, mutate, pattern='Sequence package event rows: the manifest says'):
        self.units += 1
        set_path = self.unit('refused%d' % self.units)
        package, skipped = self.live(set_path)
        mutate(package, skipped)
        with self.assertRaisesRegex(ValueError, pattern):
            ev.read_capture(package, None)
        with self.assertRaisesRegex(ValueError, pattern):
            ev.package_event_rows(package)
        export = ev.read_export(set_path)
        self.assertIsNone(export['capture'])
        self.assertRegex(export['problems'][0], '^Sequence package unreadable: ' + pattern)

    def test_codex_7605447059_a_repeated_event_rows_key_is_refused_not_read_as_its_last_value(self):
        # Codex goatai#3136 7605447059's case: completion.csv says all then live, and 99 then the true count, beside a
        # manifest that says live with the true count; read as each key's last value it would pass as ('live', n).
        def contradictory(package, skipped):
            self.edit(package / 'completion.csv', 'event_rows,live\nevent_rows_skipped,%d\n' % skipped,
                      'event_rows,all\nevent_rows_skipped,99\nevent_rows,live\nevent_rows_skipped,%d\n' % skipped)
        def one_key_twice_same_value(package, skipped):
            self.edit(package / 'completion.csv', 'event_rows,live\n', 'event_rows,live\nevent_rows,live\n')
        def count_twice(package, skipped):
            self.edit(package / 'completion.csv', 'event_rows_skipped,%d\n' % skipped,
                      'event_rows_skipped,%d\nevent_rows_skipped,%d\n' % (skipped + 1, skipped))
        for mutate, keys in ((contradictory, 'event_rows, event_rows_skipped'), (one_key_twice_same_value, 'event_rows'),
                             (count_twice, 'event_rows_skipped')):
            self.refused(mutate, 'Sequence package event rows: completion.csv states %s more than once' % keys)
        with self.assertRaisesRegex(ValueError, 'completion.csv states event_rows more than once'):
            completion = ev._KeyValues(event_rows='live', event_rows_skipped='7')
            completion.repeated = frozenset({'event_rows'})
            ev.event_rows(dict(sampling=dict(eventRows='live', eventRowsSkipped=7)), completion)
        self.assertEqual(ev.event_rows(dict(sampling=dict(eventRows='live', eventRowsSkipped=7)),
                                       dict(event_rows='live', event_rows_skipped='7')), ('live', 7))   # a plain dict: no repeats

    def test_codex_7605447059_the_b58_and_b60_claims_refuse_a_repeated_key_too(self):
        set_path = self.unit('every-claim-twice')
        package, omitted = self.omit(set_path)
        _, hourly = self.hourly(set_path)
        _, skipped = self.live(set_path)
        self.assertEqual(ev.read_capture(package, None)['event_rows'], 'live')
        for line, claim in (('marks_frames_skipped,%d\n' % hourly, 'marks interval'), ('account_rows,omitted\n', 'account rows')):
            self.edit(package / 'completion.csv', line, line + line)
            with self.assertRaisesRegex(ValueError, 'Sequence package %s: completion.csv states %s more than once'
                                        % (claim, line.split(',')[0])):
                ev.read_capture(package, None)
            self.edit(package / 'completion.csv', line + line, line)
        self.assertEqual(ev.read_capture(package, None)['event_rows_skipped'], skipped)
        footer = (package / 'completion.csv').read_text(encoding='utf-8')   # another key repeating is no claim's business
        (package / 'completion.csv').write_text(footer + 'note,a\nnote,b\n', encoding='utf-8')
        self.assertEqual(ev.read_capture(package, None)['account_rows_omitted'], omitted)

    def test_live_event_rows_said_in_one_place_only_are_refused(self):
        def manifest_only(package, skipped):
            self.edit(package / 'completion.csv', 'event_rows,live\nevent_rows_skipped,%d\n' % skipped, '')
        def completion_only(package, skipped):
            self.sampling(package, eventRows=None, eventRowsSkipped=None)
        def count_in_manifest_only(package, skipped):
            self.edit(package / 'completion.csv', 'event_rows_skipped,%d\n' % skipped, '')
        def mode_in_completion_only(package, skipped):
            self.sampling(package, eventRows=None)
        for mutate in (manifest_only, completion_only, count_in_manifest_only, mode_in_completion_only):
            with self.subTest(mutate.__name__):
                self.refused(mutate)

    def test_live_footers_beside_a_missing_manifest_are_refused_never_every_event_row(self):
        # As B60's claim (Codex 7594005184, Claude-Mac 7594015076): a partial or copied package with completion.csv's live
        # footers and no manifest.json must not read as an "all" capture. Both files are read before any default.
        set_path = self.unit('nomanifest')
        package, skipped = self.live(set_path)
        (package / 'manifest.json').unlink()
        self.assertIsNone(ev.read_capture(package, None))           # no manifest: read_capture reads no capture, as before
        with self.assertRaisesRegex(ValueError, r'Sequence package event rows: the manifest says \{\} and completion.csv'):
            ev.package_event_rows(package)
        for line in ('event_rows,live\n', 'event_rows_skipped,%d\n' % skipped):
            with self.subTest(left=line.strip()):
                self.units += 1
                one = self.unit('nomanifest%d' % self.units)
                kept, count = self.live(one)
                (kept / 'manifest.json').unlink()
                other = 'event_rows_skipped,%d\n' % count if line.startswith('event_rows,') else 'event_rows,live\n'
                self.edit(kept / 'completion.csv', other, '')
                with self.assertRaisesRegex(ValueError, 'Sequence package event rows: the manifest says'):
                    ev.package_event_rows(kept)
        bare = self.package(self.unit('bare'))
        (bare / 'manifest.json').unlink()
        self.assertEqual(ev.package_event_rows(bare), ('all', 0))
        (bare / 'completion.csv').unlink()
        self.assertEqual(ev.package_event_rows(bare), ('all', 0))

    def test_another_mode_or_count_is_refused(self):
        sampling = lambda **change: (lambda package, skipped: self.sampling(package, **{k: (v(skipped) if callable(v) else v)
                                                                                        for k, v in change.items()}))
        completion = lambda old, new: (lambda package, skipped: self.edit(package / 'completion.csv', old, new))
        cases = dict(manifest_all=sampling(eventRows='all'), manifest_capital=sampling(eventRows='Live'),
                     manifest_padded=sampling(eventRows='live '), manifest_as_bool=sampling(eventRows=True),
                     manifest_as_list=sampling(eventRows=['live']), count_as_text=sampling(eventRowsSkipped=lambda n: str(n)),
                     count_negative=sampling(eventRowsSkipped=-1), count_as_bool=sampling(eventRowsSkipped=True),
                     count_as_float=sampling(eventRowsSkipped=lambda n: float(n)),
                     counts_disagree=sampling(eventRowsSkipped=lambda n: n + 1),
                     completion_all=completion('event_rows,live', 'event_rows,all'),
                     completion_capital=completion('event_rows,live', 'event_rows,LIVE'))
        for name, mutate in cases.items():
            with self.subTest(name):
                self.refused(mutate)
        # The default said out loud is refused too: the EA writes nothing at all.
        said = (dict(sampling=dict(eventRows='all', eventRowsSkipped=0)), dict(event_rows='all', event_rows_skipped='0'))
        with self.assertRaisesRegex(ValueError, 'Sequence package event rows'):
            ev.event_rows(*said)
        # A count that is not a whole number is refused even where both places spell it alike.
        for count in (-1, True, '5', 5.0):
            with self.subTest(count=count), self.assertRaisesRegex(ValueError, 'Sequence package event rows'):
                ev.event_rows(dict(sampling=dict(eventRows='live', eventRowsSkipped=count)),
                              dict(event_rows='live', event_rows_skipped=str(count)))
        # The manifest's mode is read: a count in both places with the mode in completion.csv only is a one-sided claim.
        with self.assertRaisesRegex(ValueError, 'Sequence package event rows'):
            ev.event_rows(dict(sampling=dict(eventRowsSkipped=4)), dict(event_rows='live', event_rows_skipped='4'))

    def test_an_incomplete_capture_keeps_its_own_reason(self):
        set_path = self.unit('incomplete', complete=False)
        package, _ = self.live(set_path)
        self.edit(package / 'completion.csv', 'event_rows,live\n', '')
        capture = ev.read_capture(package, None)
        self.assertEqual((capture['complete'], capture['reason']), (False, '2000000 row resource limit exceeded'))
        self.assertNotIn('event_rows', capture)


class ScanTests(FixtureCase):
    def test_sources_of_every_shape(self):
        whole = ev.collect_sets([self.root])
        self.assertEqual(len(whole), 6)
        self.assertFalse(any('.goatseq' in str(p.parent) for p in whole))
        run = ev.collect_sets([self.root / 'g6'])
        self.assertEqual(len(run), 4)
        member = ev.collect_sets([self.root / 'g6' / 'deploy' / 'R31019b1ffd701fff0826'])
        self.assertEqual(len(member), 2)
        mixed = ev.collect_sets([self.path(G6_AUDUSD), self.root / 'g6', self.path(G6_AUDUSD)])
        self.assertEqual(len(mixed), 4)

    def test_sources_must_be_absolute_and_exist(self):
        with self.assertRaisesRegex(ValueError, 'absolute'):
            ev.collect_sets(['relative/folder'])
        with self.assertRaisesRegex(ValueError, 'not found'):
            ev.collect_sets([self.root / 'missing'])
        with self.assertRaisesRegex(ValueError, 'exported .set'):
            ev.collect_sets([self.root / 'g6' / 'manifest.json'])
        with self.assertRaisesRegex(ValueError, 'scan fewer'):
            ev.collect_sets([self.root], limit=2)

    def test_unreadable_units_are_reported(self):
        broken = self.root / 'g6' / 'deploy' / 'Rbroken' / 'EURUSD'
        broken.mkdir(parents=True)
        (broken / 'GOAT V1.49 EURUSD,M1_Trds=1_Prf=1_DD=1_PF=1_SR=1_ARF=1.set').write_bytes(b'\xff\xfe' + 'no assignment\r\n'.encode('utf-16-le'))
        exports, unreadable = ev.scan([self.root / 'g6'])
        self.assertEqual(len(exports), 4)
        self.assertEqual(len(unreadable), 1)
        self.assertIn('EURUSD', unreadable[0]['set_path'])

    def test_scan_never_writes(self):
        before = sorted((p.relative_to(self.root), p.stat().st_mtime_ns) for p in self.root.rglob('*'))
        ev.scan([self.root])
        after = sorted((p.relative_to(self.root), p.stat().st_mtime_ns) for p in self.root.rglob('*'))
        self.assertEqual(before, after)


if __name__ == '__main__':
    unittest.main()
