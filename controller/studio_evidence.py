"""Read exported GOAT evidence (kept SET + equity CSV + optional .goatseq capture).

Read-only and bounded: nothing here writes, launches or changes MT5 or controller
state. Large capture files (account.csv, marks.csv) are never read here: account.csv is
opened only when its package says the rows were omitted (B58, ``account_rows``) or a
reader asks whether it holds rows (``account_csv_rows``), and then only its first 4 KiB.
A package's marks interval (B60, ``marks_interval``) and event rows (B61, ``event_rows``)
are read from its manifest and completion.csv; marks.csv itself is never opened.

An export unit is ``<stem>.set`` with its ``<stem>.csv`` equity curve and, when
sequence capture was on, a ``<stem>.goatseq`` folder. Kept units live under
``Common Files\\GOAT\\R<run>\\deploy\\<member alias>\\<symbol>\\`` next to the run's
``export_settings.GOAT`` and ``manifest.json``; a desktop library copy keeps the
unit but not the run files.

Evidence end: the last broker server calendar day the export's test covers. The
capture's observed end is authoritative when the capture completed; otherwise the
SET header's FOOS end (the EA writes the date of the last tick it saw), then the
equity CSV's last row. Dates are broker server dates, never UTC.
"""
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal, InvalidOperation
import hashlib
import json
from pathlib import Path
import re

from strategy_registry import inspect_set
from studio_export_qualification import (file_name_tokens, qualify, thresholds_from_settings_text, thresholds_from_values,
                                         unavailable_thresholds)
from studio_settings import PERIODS

MAX_SET_BYTES = 4 * 1024 * 1024
MAX_SMALL_JSON = 8 * 1024 * 1024
MAX_RUN_MANIFEST = 64 * 1024 * 1024
MAX_SETS = 10000
CSV_TAIL_BYTES = 4096
COMPLETE = 'complete-awaiting-import-verification'
WINDOWS = ('BOOS', 'SAMPLE', 'FWD', 'FOOS')
DEFAULT_THRESHOLDS = dict(MinARF=0.2, MinSR=2.5)
_METRICS = ('Trds', 'Prf', 'DD', 'PF', 'SR', 'ARF')
_NUMBER = r'(-?\d+(?:\.\d+)?)'
_TAIL = (r',(?P<period>' + '|'.join(sorted(PERIODS, key=len, reverse=True)) + r')'
         + ''.join('_' + key + '=' + _NUMBER for key in _METRICS))
_WINDOW = re.compile(r'^;\s*(BOOS|SAMPLE|FWD|FOOS):\s*(\d{4}\.\d{2}\.\d{2})-(\d{4}\.\d{2}\.\d{2})'
                     r'\s+Days=(\d+)\s+Trades=(\d+)\s+PL=(-?\d+(?:\.\d+)?)\s*$')
# B58 (goatai loser-backcast prereg docs/preregs/loser-backcast-20261203.md section 8, storage item 6): a capture run with
# Sequence_Export_Account_Rows=false writes account.csv's header only and says so twice, in the manifest's sampling block
# ("accountRows":"omitted", "accountRowsOmitted":<n>) and in completion.csv (account_rows,omitted; account_rows_omitted,<n>).
# Every other capture (every build before B58, and B58 at its default) writes its account rows and says nothing.
ACCOUNT_ROWS_WRITTEN, ACCOUNT_ROWS_OMITTED = 'written', 'omitted'
ACCOUNT_HEADER = ('ordinal,server_time_msc,quote_server_time_msc,reason,balance,equity,margin,positions,orders,ledger_realized,'
                  'ledger_floating,balance_residual,equity_residual')     # GoatTraceInit's account.csv header
ACCOUNT_HEAD_BYTES = 4096
# B60 (goatai loser-backcast prereg docs/preregs/loser-backcast-20261203.md section 15 entry 7): a capture run with
# Sequence_Export_Marks_Seconds=3600 writes its periodic "minute" frame (that frame's marks and account rows) only on hour
# ends and says so twice, in the manifest's sampling block ("marksSeconds":3600, "marksFramesSkipped":<n>) and in
# completion.csv (marks_seconds,3600; marks_frames_skipped,<n>). Every other capture (every build before B60, and B60 at its
# default 60) writes the minute frames and says nothing. Event frames, deals.csv and orders.csv are the same either way.
MARKS_SECONDS_DEFAULT, MARKS_SECONDS_HOURLY = 60, 3600
# B61 (Claude-Mac goatai#3136 7601056465): a capture run with Sequence_Export_Event_Rows=live writes an event frame's marks
# row only for a sequence live in it (logically active, holding lots, or with a lifecycle row or a deal since the previous
# event frame) and says so twice, in the manifest's sampling block ("eventRows":"live", "eventRowsSkipped":<n>) and in
# completion.csv (event_rows,live; event_rows_skipped,<n>). Every other capture (every build before B61, and B61 at its
# default "all") writes every event frame's rows and says nothing. Minute frames, tester_finished, deinit, deals.csv and
# orders.csv are the same either way.
EVENT_ROWS_ALL, EVENT_ROWS_LIVE = 'all', 'live'


def mt5_date(text):
    return datetime.strptime(text, '%Y.%m.%d').date()


def server_date(msc):
    """Broker server calendar date of a wall-clock-as-unix-ms stamp."""
    return datetime.fromtimestamp(msc / 1000, timezone.utc).date()


def server_msc(day):
    """Wall-clock-as-unix-ms of 00:00 broker server time on ``day``."""
    return int(datetime.combine(day, datetime.min.time(), tzinfo=timezone.utc).timestamp() * 1000)


def weekdays(first, last):
    """Mon-Fri days in the inclusive range; zero when the range is empty."""
    if last < first:
        return 0
    days = (last - first).days + 1
    full, rest = divmod(days, 7)
    return full * 5 + sum((first + timedelta(days=i)).weekday() < 5 for i in range(rest))


def _read(path, limit):
    from studio_run_folder_archive import checked     # a file of an archived run folder is verified before it is read
    path = Path(checked(path))
    with path.open('rb') as stream:
        raw = stream.read(limit + 1)
    if len(raw) > limit:
        raise ValueError('Evidence file exceeds its byte bound: ' + path.name)
    return raw


def read_json_bounded(path, limit=MAX_SMALL_JSON):
    def unique(pairs):
        value = {}
        for key, item in pairs:
            if key in value:
                raise ValueError('Duplicate JSON key in ' + Path(path).name)
            value[key] = item
        return value
    raw = _read(path, limit)
    return json.loads(raw.decode('utf-16' if raw.startswith(b'\xff\xfe') else 'utf-8-sig'), object_pairs_hook=unique)


def read_ini(path, limit=64 * 1024):
    """Flat key=value reader for small native INI files (export_settings.GOAT)."""
    raw = _read(path, limit)
    values = {}
    for line in raw.decode('utf-16' if raw.startswith(b'\xff\xfe') else 'utf-8-sig').splitlines():
        line = line.strip()
        if not line or line.startswith((';', '[')) or '=' not in line:
            continue
        key, value = line.split('=', 1)
        values[key.strip()] = value.strip()
    return values


class _KeyValues(dict):
    """A key,value file's rows (the last value of each key, as before), and ``repeated``: every key written more than once.
    B61 (Codex goatai#3136 7605447059): a claim reader (account_rows, marks_interval, event_rows) refuses a claim key that
    repeats, rather than reading its last value: two contradictory lines could otherwise pass the two-source check."""
    repeated = frozenset()


def _key_values(path, limit=64 * 1024):
    rows, repeated = _KeyValues(), set()
    for line in _read(path, limit).decode('utf-8-sig').splitlines()[1:]:
        if ',' in line:
            key, value = line.split(',', 1)
            if key in rows:
                repeated.add(key)
            rows[key] = value
    rows.repeated = frozenset(repeated)
    return rows


def _stated_once(completion, keys, claim):
    """Fails closed (ValueError) when completion.csv states one of a claim's keys more than once (Codex 7605447059)."""
    twice = sorted(set(getattr(completion, 'repeated', ())) & set(keys))
    if twice:
        raise ValueError('Sequence package %s: completion.csv states %s more than once; a capture states each claim once'
                         % (claim, ', '.join(twice)))


def unit_paths(set_path):
    """Sibling paths of one export unit. Stems contain dots, so never use with_suffix."""
    set_path = Path(set_path)
    if set_path.suffix.lower() != '.set':
        raise ValueError('Export unit must be named by its .set file')
    stem = set_path.name[:-4]
    return dict(set=set_path, csv=set_path.with_name(stem + '.csv'), goatseq=set_path.with_name(stem + '.goatseq'), stem=stem)


def parse_header(text):
    """BOOS/SAMPLE/FWD/FOOS window lines the EA writes into an exported SET."""
    windows = {}
    for line in text.splitlines():
        match = _WINDOW.match(line)
        if match:
            kind = match[1]
            if kind in windows:
                raise ValueError('Duplicate ' + kind + ' window in SET header')
            windows[kind] = dict(start=mt5_date(match[2]).isoformat(), end=mt5_date(match[3]).isoformat(),
                                 days=int(match[4]), trades=int(match[5]), pl=float(match[6]))
    return windows


# B49b (F8; goatai#2587 6433828681, Claude-Mac 6433854745 ruling 3, 6443122557): from B49b every export says which export
# format wrote it, on one more stamp line after the B44 one: '; EXPORT format:2 rank:arf_sr|pf'. Format 2 exports were
# written with the F8 fixes (the trim keeps only passing rows, mismatched forward rows are rejected, the BOOS / SAMPLE /
# FWD P/L include each window's last day, the equity CSV has a final row), so they are a new evidence segment. A SET
# without the line is format 1 (every build before B49b, which ranked its trim on ARF x SR). Format 1 and format 2
# exports never pool: a reader that combines exports calls require_one_export_format.
EXPORT_FORMAT_PREFIX = '; EXPORT format'
_EXPORT_FORMAT = re.compile(r'; EXPORT format:(\d+) rank:(arf_sr|pf)')
STAMPED_EXPORT_FORMATS = (2,)
MIXED_EXPORT_FORMAT = 'MIXED_EXPORT_FORMAT'


def parse_export_format(text):
    """``{'format': n, 'rank': 'arf_sr'|'pf'}`` from a SET header; format 1 (arf_sr) without the stamp line.

    Fails closed: a stamp line that does not parse, names a format this controller does not know, or repeats,
    raises ValueError, so an export is never read as the wrong segment."""
    found = []
    for line in text.splitlines():
        line = line.lstrip('﻿').strip()
        if not line.startswith(EXPORT_FORMAT_PREFIX):
            continue
        match = _EXPORT_FORMAT.fullmatch(line)
        if not match:
            raise ValueError('Unreadable export-format stamp in SET header: ' + line[:80])
        found.append(dict(format=int(match[1]), rank=match[2]))
    if len(found) > 1:
        raise ValueError('Duplicate export-format stamp in SET header')
    if not found:
        return dict(format=1, rank='arf_sr')
    if found[0]['format'] not in STAMPED_EXPORT_FORMATS:
        raise ValueError('Unknown export format %d in SET header (this controller reads 1 and %s)'
                         % (found[0]['format'], ', '.join(map(str, STAMPED_EXPORT_FORMATS))))
    return found[0]


def require_one_export_format(exports):
    """The one export format of ``exports`` (read_export results), or None when empty. Exports of different formats
    are different evidence segments and never pool: a mix raises ValueError (MIXED_EXPORT_FORMAT)."""
    formats = sorted({export['export_format'] for export in exports})
    if len(formats) > 1:
        counts = ', '.join('format %d: %d' % (f, sum(1 for e in exports if e['export_format'] == f)) for f in formats)
        raise ValueError(MIXED_EXPORT_FORMAT + ': exports of different export formats never pool (' + counts + ')')
    return formats[0] if formats else None


def parse_stem(stem, symbol=None):
    """``<EA name> <SYMBOL>,<PERIOD>_Trds=.._Prf=.._DD=.._PF=.._SR=.._ARF=..`` (EA names contain spaces).

    With a known symbol (capture asset or run tester) the split is exact; without
    one the symbol is taken as the last space-free token before the comma.
    """
    symbol_pattern = re.escape(symbol) if symbol else r'[^ ]+'
    match = re.fullmatch(r'(?P<ea>.+) (?P<symbol>' + symbol_pattern + ')' + _TAIL, stem)
    if not match:
        return None
    metrics = {}
    for key, value in zip(_METRICS, match.groups()[3:]):
        try:
            metrics[key] = float(Decimal(value))
        except InvalidOperation:
            return None
    return dict(ea_name=match['ea'], symbol=match['symbol'], period=match['period'],
                metrics=dict(trades=metrics['Trds'], profit=metrics['Prf'], dd=metrics['DD'], pf=metrics['PF'],
                             sr=metrics['SR'], arf=metrics['ARF']))


def csv_last_date(csv_path):
    """Date of the equity CSV's last row, reading only its tail."""
    from studio_run_folder_archive import checked
    path = Path(checked(csv_path))
    size = path.stat().st_size
    with path.open('rb') as stream:
        head = stream.read(2)
        stream.seek(max(0, size - CSV_TAIL_BYTES))
        tail = stream.read(CSV_TAIL_BYTES)
    if head == b'\xff\xfe':
        if (size - len(tail)) % 2:
            tail = tail[1:]
        text = tail.decode('utf-16-le', errors='ignore')
    else:
        text = tail.decode('utf-8', errors='ignore')
    for line in reversed(text.splitlines()):
        match = re.match(r'﻿?(\d{4}\.\d{2}\.\d{2}) \d{2}:\d{2}\t', line)
        if match:
            return mt5_date(match[1]).isoformat()
    return None


def account_csv_rows(path):
    """Does a capture's account.csv hold account rows? False when it is the EA's account header alone (B58 with
    Sequence_Export_Account_Rows=false), True when anything follows the header. Reads at most ACCOUNT_HEAD_BYTES (+1).
    Fails closed (ValueError): a missing file, or one that does not start with the EA's account header."""
    from studio_run_folder_archive import checked
    path = Path(checked(path))
    if not path.is_file():
        raise ValueError('account.csv is missing')
    with path.open('rb') as stream:
        head = stream.read(ACCOUNT_HEAD_BYTES + 1)
    lines = head[:ACCOUNT_HEAD_BYTES].decode('utf-8-sig', errors='replace').splitlines()
    if not lines or lines[0] != ACCOUNT_HEADER:
        raise ValueError("account.csv does not start with the EA's account header")
    return len(head) > ACCOUNT_HEAD_BYTES or any(line.strip() for line in lines[1:])


def account_rows(folder, manifest, completion):
    """B58: (state, omitted count) of a package's account rows. ('written', None) when the package does not say they were
    omitted; ('omitted', n) when its manifest and completion.csv both say so with the same count and its account.csv is
    the EA's header alone. Fails closed (ValueError): an omission said in one place only, with another word or count, or
    beside an account.csv that is missing or holds rows; a footer key stated twice (Codex 7605447059). A package that says nothing is not opened here: a reader that
    needs the rows checks account.csv itself (account_csv_rows; studio_holdup, studio_catchup_rebase)."""
    _stated_once(completion, ('account_rows', 'account_rows_omitted'), 'account rows')
    sampling = manifest.get('sampling') if isinstance(manifest.get('sampling'), dict) else {}
    said = {key: sampling[key] for key in ('accountRows', 'accountRowsOmitted') if key in sampling}
    footers = {key: completion[key] for key in ('account_rows', 'account_rows_omitted') if key in completion}
    if not said and not footers:
        return ACCOUNT_ROWS_WRITTEN, None
    count = said.get('accountRowsOmitted')
    if said.get('accountRows') != ACCOUNT_ROWS_OMITTED or footers.get('account_rows') != ACCOUNT_ROWS_OMITTED \
            or type(count) is not int or count < 0 or footers.get('account_rows_omitted') != str(count):
        raise ValueError('Sequence package account rows: the manifest says %s and completion.csv %s; a capture without its account '
                         'rows says "omitted" with the same count in both' % (json.dumps(said, sort_keys=True)[:160],
                                                                              json.dumps(footers, sort_keys=True)[:160]))
    try:
        rows = account_csv_rows(Path(folder) / 'account.csv')
    except ValueError as exc:
        raise ValueError('Sequence package account rows: the package says they were omitted, but ' + str(exc)) from None
    if rows:
        raise ValueError('Sequence package account rows: the package says they were omitted, but account.csv holds rows')
    return ACCOUNT_ROWS_OMITTED, count


def marks_interval(manifest, completion):
    """B60: (seconds, frames skipped) of a package's periodic marks. (60, 0) when the package says nothing; (3600, n) when
    its manifest and completion.csv both say 3600 with the same count. Fails closed (ValueError): an interval said in one
    place only, another interval (60 included: the EA writes nothing at its default), or a count that is not a whole
    number or differs between the two; a footer key stated twice (Codex 7605447059). Reads no capture file."""
    _stated_once(completion, ('marks_seconds', 'marks_frames_skipped'), 'marks interval')
    sampling = manifest.get('sampling') if isinstance(manifest.get('sampling'), dict) else {}
    said = {key: sampling[key] for key in ('marksSeconds', 'marksFramesSkipped') if key in sampling}
    footers = {key: completion[key] for key in ('marks_seconds', 'marks_frames_skipped') if key in completion}
    if not said and not footers:
        return MARKS_SECONDS_DEFAULT, 0
    seconds, count = said.get('marksSeconds'), said.get('marksFramesSkipped')
    if type(seconds) is not int or seconds != MARKS_SECONDS_HOURLY or footers.get('marks_seconds') != str(seconds) \
            or type(count) is not int or count < 0 or footers.get('marks_frames_skipped') != str(count):
        raise ValueError('Sequence package marks interval: the manifest says %s and completion.csv %s; a capture with hourly '
                         'marks says 3600 with the same count of skipped frames in both' % (json.dumps(said, sort_keys=True)[:160],
                                                                                            json.dumps(footers, sort_keys=True)[:160]))
    return seconds, count


def package_marks_interval(goatseq):
    """B60: ``marks_interval`` of the package in ``goatseq``, from its manifest.json and completion.csv only (marks.csv is
    never opened). Both are read before any default: (60, 0) only when neither states an interval (a folder with neither
    file included). A claim in one of them only fails closed, a missing manifest.json beside completion.csv's hourly
    footers included (Codex 7594005184, Claude-Mac 7594015076: a partial or copied package must not pass as minute marks).
    Fails closed (ValueError) as marks_interval, and on a manifest that is not an object."""
    folder = Path(goatseq)
    completion = _key_values(folder / 'completion.csv') if (folder / 'completion.csv').is_file() else {}
    if not (folder / 'manifest.json').is_file():
        return marks_interval({}, completion)
    manifest = read_json_bounded(folder / 'manifest.json')
    if not isinstance(manifest, dict):
        raise ValueError('Unsupported sequence package manifest')
    return marks_interval(manifest, completion)


def event_rows(manifest, completion):
    """B61: (mode, rows skipped) of a package's event-frame marks rows. ('all', 0) when the package says nothing; ('live', n)
    when its manifest and completion.csv both say live with the same count. Fails closed (ValueError): a mode said in one
    place only, another mode ("all" included: the EA writes nothing at its default), or a count that is not a whole number
    or differs between the two; a footer key stated twice, even with one value (Codex goatai#3136 7605447059: repeated
    contradictory lines were read as their last value). Reads no capture file."""
    _stated_once(completion, ('event_rows', 'event_rows_skipped'), 'event rows')
    sampling = manifest.get('sampling') if isinstance(manifest.get('sampling'), dict) else {}
    said = {key: sampling[key] for key in ('eventRows', 'eventRowsSkipped') if key in sampling}
    footers = {key: completion[key] for key in ('event_rows', 'event_rows_skipped') if key in completion}
    if not said and not footers:
        return EVENT_ROWS_ALL, 0
    mode, count = said.get('eventRows'), said.get('eventRowsSkipped')
    if mode != EVENT_ROWS_LIVE or footers.get('event_rows') != mode \
            or type(count) is not int or count < 0 or footers.get('event_rows_skipped') != str(count):
        raise ValueError('Sequence package event rows: the manifest says %s and completion.csv %s; a capture with live event '
                         'rows says live with the same count of skipped rows in both' % (json.dumps(said, sort_keys=True)[:160],
                                                                                          json.dumps(footers, sort_keys=True)[:160]))
    return mode, count


def package_event_rows(goatseq):
    """B61: ``event_rows`` of the package in ``goatseq``, from its manifest.json and completion.csv only (marks.csv is never
    opened), read as ``package_marks_interval`` reads B60's claim: both files before any default; ('all', 0) only when
    neither states a mode (a folder with neither file included); a claim in one of them only fails closed, a missing
    manifest.json beside completion.csv's live footers included. Fails closed (ValueError) as event_rows, and on a manifest
    that is not an object."""
    folder = Path(goatseq)
    completion = _key_values(folder / 'completion.csv') if (folder / 'completion.csv').is_file() else {}
    if not (folder / 'manifest.json').is_file():
        return event_rows({}, completion)
    manifest = read_json_bounded(folder / 'manifest.json')
    if not isinstance(manifest, dict):
        raise ValueError('Unsupported sequence package manifest')
    return event_rows(manifest, completion)


def read_capture(goatseq, set_sha256):
    """Small facts from a .goatseq package: manifest, run.csv and completion.csv only (and, when the package says its
    account rows were omitted, account.csv's header: ``account_rows``; only then the result names them). B60: a package
    that says its marks were written hourly names ``marks_seconds`` and ``marks_frames_skipped`` (``marks_interval``); a
    default capture's facts are unchanged. B61: likewise a package that says its event rows were written live names
    ``event_rows`` and ``event_rows_skipped`` (``event_rows``)."""
    folder = Path(goatseq)
    manifest_path = folder / 'manifest.json'
    if not manifest_path.is_file():
        return None
    manifest = read_json_bounded(manifest_path)
    if not isinstance(manifest, dict) or manifest.get('schemaVersion') != 'goat-sequence-export-v1':
        raise ValueError('Unsupported sequence package manifest')
    requested, observed = manifest.get('requestedPeriod') or {}, manifest.get('observedPeriod') or {}
    for value in (requested.get('startServerMsc'), requested.get('endServerMsc'), observed.get('startServerMsc'), observed.get('endServerMsc')):
        if type(value) is not int or value <= 0:
            raise ValueError('Sequence package periods must be positive integer milliseconds')
    completion = _key_values(folder / 'completion.csv') if (folder / 'completion.csv').is_file() else {}
    run = _key_values(folder / 'run.csv') if (folder / 'run.csv').is_file() else {}
    exported = (manifest.get('exports') or {}).get('set') or {}
    complete = manifest.get('status') == COMPLETE and completion.get('capture_status', '').startswith('complete')
    try:
        rows, omitted = account_rows(folder, manifest, completion)
    except ValueError:
        if complete:
            raise
        rows, omitted = None, None   # an incomplete capture keeps its own reason; no reader takes its account rows
    try:
        marks, skipped = marks_interval(manifest, completion)
    except ValueError:
        if complete:
            raise
        marks, skipped = None, None  # B60: the same; no reader takes an incomplete capture's marks
    try:
        events, events_skipped = event_rows(manifest, completion)
    except ValueError:
        if complete:
            raise
        events, events_skipped = None, None  # B61: the same
    return dict(path=str(manifest_path), manifest_sha256=hashlib.sha256(_read(manifest_path, MAX_SMALL_JSON)).hexdigest(),
                status=manifest.get('status'), reason=manifest.get('reason') or completion.get('error') or '',
                complete=complete, run_id=manifest.get('runId'), asset=manifest.get('asset'), build_id=manifest.get('buildId'),
                model=manifest.get('model'), currency=manifest.get('currency'), initial_equity=manifest.get('initialEquity'),
                leverage=manifest.get('leverage'), server=(manifest.get('timeBasis') or {}).get('server'),
                requested_start_msc=requested['startServerMsc'], requested_end_msc=requested['endServerMsc'],
                observed_start_msc=observed['startServerMsc'], observed_end_msc=observed['endServerMsc'],
                set_binding_matches=exported.get('sha256') == set_sha256, account=run.get('account'),
                **(dict(marks_seconds=marks, marks_frames_skipped=skipped) if marks == MARKS_SECONDS_HOURLY else {}),
                **(dict(event_rows=events, event_rows_skipped=events_skipped) if events == EVENT_ROWS_LIVE else {}),
                **(dict(account_rows=rows, account_rows_omitted=omitted) if rows == ACCOUNT_ROWS_OMITTED else {}))


def find_run_root(set_path):
    """``R<run>`` folder above ``deploy\\<alias>\\<symbol>\\<file>.set``, when present."""
    parents = Path(set_path).resolve().parents
    if len(parents) > 3 and parents[2].name.lower() == 'deploy':
        root = parents[3]
        if (root / 'export_settings.GOAT').is_file():
            return root
    return None


class RunContext:
    """Run-level facts (thresholds, member tester settings), parsed once per run."""

    def __init__(self):
        self._runs = {}

    def get(self, root):
        if root is None:
            return None
        key = str(root)
        if key not in self._runs:
            settings_path = root / 'export_settings.GOAT'
            settings_raw = _read(settings_path, 64 * 1024)
            settings = read_ini(settings_path)
            jobs, ea_sha256 = {}, None
            manifest_path = root / 'manifest.json'
            if manifest_path.is_file():
                manifest = read_json_bounded(manifest_path, MAX_RUN_MANIFEST)
                ea_sha256 = manifest.get('ea_sha256') if isinstance(manifest.get('ea_sha256'), str) else None
                for job in manifest.get('jobs') or []:
                    if isinstance(job, dict) and isinstance(job.get('run_alias'), str) and isinstance(job.get('tester'), dict):
                        jobs[job['run_alias']] = job['tester']
            self._runs[key] = dict(root=key, run_id=root.name, export_settings=settings, testers=jobs, ea_sha256=ea_sha256,
                                   export_settings_path=str(settings_path),
                                   export_settings_text=settings_raw.decode('utf-16' if settings_raw.startswith(b'\xff\xfe') else 'utf-8-sig'))
        return self._runs[key]


def _number(text):
    try:
        value = float(Decimal(text))
    except (InvalidOperation, TypeError):
        return None
    return value


def thresholds(run):
    settings = (run or {}).get('export_settings') or {}
    values, basis = {}, 'run_export_settings'
    for key, default in DEFAULT_THRESHOLDS.items():
        number = _number(settings.get(key))
        if number is None:
            number, basis = default, 'goat_minimum_defaults'
        values[key] = number
    return dict(min_arf=values['MinARF'], min_sr=values['MinSR'], basis=basis)


def read_export(set_path, *, runs=None):
    """Facts about one kept export unit. Raises ValueError only for an unreadable SET.

    A unit inside a run folder moved by ``evidence-archive --run-folders`` is read from its archive copy
    (studio_run_folder_archive): ``set_path`` stays the cited path, ``archived_set_path`` names the copy read, and
    ``csv_path`` / ``capture.path`` are where those files are read now."""
    from studio_evidence_archive import ArchiveUnreachable
    from studio_run_folder_archive import checked, locate
    cited = unit_paths(set_path)['set']
    physical, moved = locate(cited)
    paths = unit_paths(physical)
    if moved and (paths['goatseq'] / 'deals.csv').is_file():
        checked(paths['goatseq'] / 'deals.csv')     # later readers open it by capture.path: verified once here
    raw = _read(paths['set'], MAX_SET_BYTES)
    info = inspect_set(raw)
    text = raw.decode('utf-16') if raw.startswith(b'\xff\xfe') else raw.decode('utf-8-sig')
    if info['axes']:
        raise ValueError('Exported SET still has optimization axes; catch-up needs frozen values')
    windows = parse_header(text)
    export_format = parse_export_format(text)
    problems = []
    capture = None
    if paths['goatseq'].is_dir():
        try:
            capture = read_capture(paths['goatseq'], info['sha256'])
        except ArchiveUnreachable:
            raise                                     # an archived copy that cannot be trusted refuses, never "unreadable"
        except (OSError, ValueError) as exc:
            problems.append('Sequence package unreadable: ' + str(exc))
    if capture and not capture['set_binding_matches']:
        problems.append('Sequence package is bound to a different SET; it is not this export\'s evidence')
        capture = None
    run = (runs or RunContext()).get(find_run_root(paths['set']))
    alias = info['ea_desc']
    tester = (run or {}).get('testers', {}).get(alias)
    hint = (capture or {}).get('asset') or (tester or {}).get('Symbol')
    named = parse_stem(paths['stem'], hint) if hint else None
    named = named or parse_stem(paths['stem'])
    if named is None:
        problems.append('File name does not follow the GOAT export pattern (EA SYMBOL,PERIOD_Trds=..._ARF=...)')
    csv_end = csv_last_date(paths['csv']) if paths['csv'].is_file() else None
    if not paths['csv'].is_file():
        problems.append('Equity CSV missing next to the SET')
    if capture and capture['complete']:
        end, source = server_date(capture['observed_end_msc']), 'capture'
    elif 'FOOS' in windows:
        end, source = date.fromisoformat(windows['FOOS']['end']), 'set_header'
    elif csv_end:
        end, source = date.fromisoformat(csv_end), 'equity_csv'
    else:
        end, source = None, None
        problems.append('No evidence end: no complete capture, FOOS header or equity CSV')
    if capture:
        start = server_date(capture['requested_start_msc'])
    elif 'BOOS' in windows:
        start = date.fromisoformat(windows['BOOS']['start'])
    elif 'SAMPLE' in windows:
        start = date.fromisoformat(windows['SAMPLE']['start'])
    else:
        start = None
    requested_end = server_date(capture['requested_end_msc']) - timedelta(days=1) if capture else None
    member = paths['set'].parent.parent.name if run else None
    limits = thresholds(run)
    metrics = named['metrics'] if named else None
    # One shared judgement (goat-export-qualification-v1). Only the run's own export_settings.GOAT
    # can make a set pass: without the run (a library copy) the margins below still read against
    # GOAT's minimum defaults for a scored qualification, but the stamp is unknown, never passed.
    tokens = file_name_tokens(paths['stem'])
    qualification = qualify(tokens,
                            thresholds_from_settings_text(run['export_settings_text'], path=run['export_settings_path'])
                            if run and run.get('export_settings_text') is not None else
                            unavailable_thresholds('No run export_settings.GOAT next to this export (a library copy)'),
                            header=text)
    passing = qualification['status'] == 'passed'
    # Catch-up eligibility is a re-test policy, not qualification, and stays as it was: the EA's own
    # rounded comparison (ea_native_passed), against GOAT's minimum defaults for a library copy.
    native = qualification['ea_native_passed']
    if 'thresholds_unavailable' in qualification['missed']:
        native = qualify(tokens, thresholds_from_values(limits['min_sr'], limits['min_arf'], limits['basis']))['ea_native_passed']
    retest_eligible = bool(native)
    # Margins say how far inside or outside each bar the export sits, so a later scored
    # qualification can weigh a near miss instead of treating the bars as rigid.
    if metrics:
        limits = dict(limits, profit_positive=metrics['profit'] > 0, arf_margin=round(metrics['arf'] - limits['min_arf'], 6),
                      sr_margin=round(metrics['sr'] - limits['min_sr'], 6), source='export_file_name_metrics')
    return dict(schema='goat-export-evidence-v1', set_path=str(cited), set_sha256=info['sha256'],
                **(dict(archived_set_path=str(paths['set'])) if moved else {}),
                values_sha256=info['canonical_sha256'], alias=alias, member=member,
                ea_name=named and named['ea_name'], symbol=named and named['symbol'], period=named and named['period'],
                metrics=metrics, windows=windows, export_format=export_format['format'], export_rank=export_format['rank'],
                csv_path=str(paths['csv']) if paths['csv'].is_file() else None,
                csv_last_date=csv_end, capture=capture,
                evidence_start=start and start.isoformat(), evidence_end=end and end.isoformat(), evidence_end_source=source,
                requested_end=requested_end and requested_end.isoformat(),
                history_short=bool(capture and capture['complete'] and requested_end and end and end < requested_end),
                run=run and dict(root=run['root'], run_id=run['run_id'], back_oos_date=run['export_settings'].get('BackOOSDate'),
                                 include_back_oos=run['export_settings'].get('IncludeBackOOS'), ea_sha256=run.get('ea_sha256')),
                tester=tester, threshold=dict(limits, passing=passing, status=qualification['status'], missed=qualification['missed'],
                                              retest_eligible=retest_eligible),
                qualification=dict(qualification, set_sha256=info['sha256']), problems=problems)


def collect_sets(sources, limit=MAX_SETS):
    """Kept export SETs under each source (a .set file, member, deploy or run folder)."""
    from studio_run_folder_archive import logical, resolve
    found, seen = [], set()
    for source in sources:
        cited = Path(source)
        if not cited.is_absolute():
            raise ValueError('Evidence sources must be absolute paths')
        # A source inside a run folder moved by evidence-archive --run-folders is walked in its archive copy; each
        # SET found is still named by its cited path (read_export reads it from the copy).
        path = resolve(cited, None)
        if path.is_file():
            candidates = [cited] if path.suffix.lower() == '.set' else []
            if not candidates:
                raise ValueError('Evidence source file must be an exported .set: ' + str(cited))
        elif path.is_dir():
            deploy = path / 'deploy'
            base = deploy if deploy.is_dir() and (path / 'export_settings.GOAT').is_file() else path
            candidates = sorted(logical(p, path, cited) for p in base.rglob('*.set')
                                if not any(part.lower().endswith('.goatseq') for part in p.relative_to(base).parts[:-1]))
        else:
            raise ValueError('Evidence source not found: ' + str(path))
        for candidate in candidates:
            key = str(candidate.resolve()).lower()
            if key in seen:
                continue
            seen.add(key)
            found.append(candidate)
            if len(found) > limit:
                raise ValueError('More than %d exported SETs; scan fewer sources at once' % limit)
    return found


def scan(sources):
    """Read every kept export under ``sources``. Unreadable units are reported, not skipped silently."""
    from studio_evidence_archive import ArchiveUnreachable
    runs, exports, unreadable = RunContext(), [], []
    for set_path in collect_sets(sources):
        try:
            exports.append(read_export(set_path, runs=runs))
        except ArchiveUnreachable:
            raise                 # an archived unit that cannot be read refuses the scan; it is never one unit fewer
        except (OSError, ValueError, UnicodeError) as exc:
            unreadable.append(dict(set_path=str(set_path), reason=str(exc)))
    return exports, unreadable
