"""MT5's own single-test report (Strategy Tester Report HTML), read and checked without trusting the EA.

A hold-up test (studio_holdup) runs one frozen SET as one MT5 tester pass with ``Report=...htm``. MT5 then
writes its usual report: a Settings table (Expert, Symbol, Period with dates, every input as
``name=value``, Company, Currency, Initial Deposit, Leverage), Results, Orders and Deals. This module
reads that file (UTF-16 or UTF-8), checks it against what was frozen, and reconciles it with itself:

* the report's inputs are exactly the frozen SET's inputs, value for value (so MT5 ran the bound bytes);
* Expert, Symbol, Period, dates, deposit, currency and leverage are the frozen tester settings;
* every deal's balance is the previous balance plus its commission, swap and profit; the deal totals
  equal the totals row and Total Net Profit; the last balance is the deposit plus the net; the trading
  deal count is Total Deals and the closing deals are Total Trades.

Drawdown is MT5's own (equity and balance, over the tested model's ticks), never the EA CSV. Only
English reports are read: another MT5 language refuses with a plain reason (as CTRL-046).
"""
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
import hashlib
from html.parser import HTMLParser
from pathlib import Path
import re

MAX_REPORT_BYTES = 64 * 1024 * 1024
DEAL_COLUMNS = ['Time', 'Deal', 'Symbol', 'Type', 'Direction', 'Volume', 'Price', 'Order', 'Commission', 'Swap', 'Profit',
                'Balance', 'Comment']
TRADING_TYPES = frozenset(('buy', 'sell'))
CLOSING = frozenset(('out', 'in/out', 'out by'))
DIRECTIONS = frozenset(('in', 'out', 'in/out', 'out by'))
CENT = Decimal('0.01')
TOLERANCE = Decimal('0.011')        # report money is printed to the cent
SETTINGS = ('Expert:', 'Symbol:', 'Period:', 'Company:', 'Currency:', 'Initial Deposit:', 'Leverage:')
NAME = re.compile(r'[A-Za-z_][A-Za-z0-9_]*')
NOT_ENGLISH = ('This MT5 report is not in English (its labels were not found), so GOAT cannot read it. Switch MT5 to '
               'English (View > Languages > English), restart MT5 and run the test again.')


class _Rows(HTMLParser):
    """Every table row as a list of cell texts (entities decoded, whitespace trimmed)."""

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.rows, self.row, self.cell = [], None, None

    def handle_starttag(self, tag, attrs):
        if tag == 'tr':
            self.row = []
        elif tag in ('td', 'th') and self.row is not None:
            self.cell = []

    def handle_endtag(self, tag):
        if tag in ('td', 'th') and self.cell is not None and self.row is not None:
            self.row.append(''.join(self.cell).replace('\xa0', ' ').strip())
            self.cell = None
        elif tag == 'tr' and self.row is not None:
            self.rows.append(self.row)
            self.row = None

    def handle_data(self, data):
        if self.cell is not None:
            self.cell.append(data)


def money(text):
    """'100 000.00' -> Decimal; '' -> None."""
    cleaned = (text or '').replace(' ', '').replace('\xa0', '')
    if cleaned == '':
        return None
    try:
        value = Decimal(cleaned)
    except InvalidOperation:
        raise ValueError('MT5 report number unreadable: ' + repr(text)) from None
    if not value.is_finite():
        raise ValueError('MT5 report number unreadable: ' + repr(text))
    return value


def pair(text):
    """'1 960.36 (1.96%)' or '1.96% (1 960.36)' or '55 (42.97%)' -> (first, second) without the % signs."""
    match = re.fullmatch(r'\s*([-\d .]+?)%?\s*\(\s*([-\d .]+?)%?\s*\)\s*', text or '')
    if not match:
        raise ValueError('MT5 report value unreadable: ' + repr(text))
    return money(match[1]), money(match[2])


def _f(value):
    return None if value is None else float(value)


def _int(value):
    if value is None or value != value.to_integral_value():
        raise ValueError('MT5 report count unreadable: ' + repr(value))
    return int(value)


def _labels(rows):
    """label -> value for every 'Label:' cell followed by a value cell (first occurrence wins)."""
    found = {}
    for row in rows:
        for index in range(len(row) - 1):
            if row[index].endswith(':') and row[index] not in found:
                found[row[index]] = row[index + 1]
    return found


def _inputs(rows):
    """The Settings table's inputs, in order: the 'Inputs:' row, then rows with an empty label until 'Company:'."""
    start = next((i for i, row in enumerate(rows) if row and row[0] == 'Inputs:'), None)
    if start is None:
        raise ValueError(NOT_ENGLISH)
    entries = [rows[start][1] if len(rows[start]) > 1 else '']
    for row in rows[start + 1:]:
        if not row or row[0] != '' or len(row) != 2:
            break
        entries.append(row[1])
    values = {}
    for entry in entries:
        name, sep, value = entry.partition('=')
        if not sep or not NAME.fullmatch(name):
            continue        # group separators such as '=====GENERAL SETTINGS=====   ='
        if name in values:
            raise ValueError('MT5 report lists input ' + name + ' twice')
        values[name] = value
    return values


def _deals(rows):
    start = next((i for i, row in enumerate(rows) if row == ['Deals']), None)
    if start is None or start + 1 >= len(rows) or rows[start + 1] != DEAL_COLUMNS:
        raise ValueError('MT5 report has no Deals table with the expected columns')
    deals, totals = [], None
    for row in rows[start + 2:]:
        if len(row) != len(DEAL_COLUMNS):
            totals = row
            break
        record = dict(zip(DEAL_COLUMNS, row))
        try:
            when = datetime.strptime(record['Time'], '%Y.%m.%d %H:%M:%S')
            number = int(record['Deal'])
        except ValueError:
            raise ValueError('MT5 report deal row unreadable: ' + ' | '.join(row)) from None
        kind, direction = record['Type'], record['Direction']
        if kind in TRADING_TYPES and direction not in DIRECTIONS:
            raise ValueError('MT5 report deal %d has an unknown direction %r' % (number, direction))
        deals.append(dict(time=when.strftime('%Y-%m-%d %H:%M:%S'), deal=number, symbol=record['Symbol'], type=kind,
                          direction=direction, volume=money(record['Volume']), price=money(record['Price']),
                          order=record['Order'], commission=money(record['Commission']) or Decimal(0),
                          swap=money(record['Swap']) or Decimal(0), profit=money(record['Profit']) or Decimal(0),
                          balance=money(record['Balance']), comment=record['Comment']))
    if totals is None or len([c for c in totals if c != '']) < 4:
        raise ValueError('MT5 report Deals table has no totals row')
    numbers = [money(c) for c in totals if c != '']
    return deals, dict(commission=numbers[0], swap=numbers[1], profit=numbers[2], balance=numbers[3])


def read_report(path, *, limit=MAX_REPORT_BYTES):
    """Parse one MT5 single-test report. Raises ValueError with a plain reason; never guesses a value."""
    path = Path(path)
    with path.open('rb') as stream:
        raw = stream.read(limit + 1)
    if len(raw) > limit:
        raise ValueError('MT5 report exceeds %d MiB' % (limit // (1024 * 1024)))
    try:
        text = raw.decode('utf-16') if raw[:2] in (b'\xff\xfe', b'\xfe\xff') else raw.decode('utf-8-sig')
    except UnicodeError:
        raise ValueError('MT5 report is not UTF-16 or UTF-8 text') from None
    parser = _Rows()
    parser.feed(text)
    parser.close()
    rows = parser.rows
    if not any(row == ['Strategy Tester Report'] for row in rows[:3]):
        raise ValueError(NOT_ENGLISH if '<html' in text[:4096].lower() else 'Not an MT5 Strategy Tester report')
    labels = _labels(rows)
    missing = [key for key in SETTINGS + ('Total Net Profit:', 'Total Trades:', 'Total Deals:', 'History Quality:') if key not in labels]
    if missing:
        raise ValueError(NOT_ENGLISH + ' Missing: ' + ', '.join(missing))
    period = re.fullmatch(r'(\S+) \((\d{4}\.\d{2}\.\d{2}) - (\d{4}\.\d{2}\.\d{2})\)', labels['Period:'])
    if not period:
        raise ValueError('MT5 report Period unreadable: ' + labels['Period:'])
    server = next((m for m in (re.fullmatch(r'(.+) \(Build (\d+)\)', row[0]) for row in rows[:4] if len(row) == 1) if m), None)
    quality = re.match(r'\s*(\d+(?:\.\d+)?)\s*%', labels['History Quality:'])
    deals, totals = _deals(rows)
    equity_max, balance_max = pair(labels.get('Equity Drawdown Maximal:')), pair(labels.get('Balance Drawdown Maximal:'))
    equity_rel, balance_rel = pair(labels.get('Equity Drawdown Relative:')), pair(labels.get('Balance Drawdown Relative:'))
    won = pair(labels.get('Profit Trades (% of total):'))
    short, long_ = pair(labels.get('Short Trades (won %):')), pair(labels.get('Long Trades (won %):'))
    results = dict(
        net=money(labels['Total Net Profit:']), gross_profit=money(labels.get('Gross Profit:')), gross_loss=money(labels.get('Gross Loss:')),
        profit_factor=money(labels.get('Profit Factor:')), expected_payoff=money(labels.get('Expected Payoff:')),
        recovery_factor=money(labels.get('Recovery Factor:')), sharpe_ratio=money(labels.get('Sharpe Ratio:')),
        trades=_int(money(labels['Total Trades:'])), deals=_int(money(labels['Total Deals:'])),
        profit_trades=_int(won[0]), win_rate_pct=won[1], short_trades=_int(short[0]), short_won_pct=short[1],
        long_trades=_int(long_[0]), long_won_pct=long_[1],
        largest_profit_trade=money(labels.get('Largest profit trade:')), largest_loss_trade=money(labels.get('Largest loss trade:')),
        equity_dd_max_money=equity_max[0], equity_dd_max_pct=equity_max[1], equity_dd_relative_pct=equity_rel[0],
        equity_dd_relative_money=equity_rel[1], balance_dd_max_money=balance_max[0], balance_dd_max_pct=balance_max[1],
        balance_dd_relative_pct=balance_rel[0], balance_dd_relative_money=balance_rel[1],
        balance_dd_absolute=money(labels.get('Balance Drawdown Absolute:')), equity_dd_absolute=money(labels.get('Equity Drawdown Absolute:')),
        bars=_int(money(labels['Bars:'])) if labels.get('Bars:') else None, ticks=_int(money(labels['Ticks:'])) if labels.get('Ticks:') else None)
    return dict(path=str(path), sha256=hashlib.sha256(raw).hexdigest(), size_bytes=len(raw),
                server=server[1] if server else None, mt5_build=int(server[2]) if server else None,
                settings=dict(expert=labels['Expert:'], symbol=labels['Symbol:'], period=period[1],
                              from_date=period[2], to_date=period[3], company=labels['Company:'], currency=labels['Currency:'],
                              deposit=money(labels['Initial Deposit:']), leverage=labels['Leverage:']),
                inputs=_inputs(rows), results=results, deals=deals, totals=totals,
                history_quality_text=labels['History Quality:'],
                history_quality_pct=float(quality[1]) if quality else None)


# ---------------------------------------------------------------------------
# Checks against the frozen member, and the report's own arithmetic
# ---------------------------------------------------------------------------

def _same_input(name, frozen, reported, definition):
    """Does MT5's printed value equal the frozen SET value? Only the value field of a SET tuple counts."""
    kind = (definition or {}).get('type')
    if kind == 'string' or definition is None:
        return frozen.strip() == reported.strip()
    value = frozen.split('||')[0].strip()
    reported = reported.strip()
    if kind == 'bool':
        truth = {'true': True, '1': True, 'false': False, '0': False}
        return value.lower() in truth and reported.lower() in truth and truth[value.lower()] == truth[reported.lower()]
    if kind == 'datetime':
        def moment(text):
            # MT5's report prints a datetime input as epoch seconds (Download_StartDate=1735689600 is the SET's
            # 2025.01.01; GOAT-EA#250): read both spellings as the same instant.
            if re.fullmatch(r'\d{1,12}', text):
                return datetime(1970, 1, 1) + timedelta(seconds=int(text))
            for fmt in ('%Y.%m.%d %H:%M:%S', '%Y.%m.%d %H:%M', '%Y.%m.%d'):
                try:
                    return datetime.strptime(text, fmt)
                except ValueError:
                    continue
            return None
        return moment(value) is not None and moment(value) == moment(reported)
    try:
        a, b = Decimal(value), Decimal(reported)
    except InvalidOperation:
        return False
    if kind in ('double', 'float'):
        # MT5 prints doubles with up to 8 decimals: an absolute half unit of the 8th decimal is the only
        # rounding it can add (never proportional to the value; Codex P2 on GOAT-EA#161).
        return abs(a - b) <= Decimal('0.000000005')
    return a == b


# Every input the EA declares outside the input contract (the EA source and the files it includes), with its compiled
# default and whether it is an optimizable `input` (optimizable=True) or a fixed `sinput`. No frozen SET carries them, not
# even a current V1.49 export, and MT5 runs an input a startup config omits at the value the terminal LAST used, not at
# the EA default: the 2026-10-18 hold-up reports ran sequence export ON under an earlier catch-up's Sequence_Export_Id
# (GOAT-EA#250). So the runners pin these (and every omitted contract input) to their defaults, and the report check
# accepts an omitted input only at its default. The installed B43 report lists exactly the contract inputs plus the
# first nine below; BlindExport is declared from the next V1.49 build on, Sequence_Export_Account_Rows and Chart_Headless from B58,
# Sequence_Export_Marks_Seconds from B60, Sequence_Export_Event_Rows from B61 (a pin a build without it ignores, as B43 ignores
# BlindExport's).
# test_studio_tester_report proves this table equals every declaration in the supported sources, so a changed default or
# a new input fails a test.
RUNTIME_INPUT_DEFAULTS = {
    'Sequence_Export_Enabled': ('false', dict(type='bool')),
    'Sequence_Export_Id': ('', dict(type='string')),
    'Sequence_Export_Start': ('0', dict(type='datetime')),
    'Sequence_Export_End': ('0', dict(type='datetime')),
    'Sequence_Export_Model': ('4', dict(type='int')),
    'GOAT_FitnessRunNonce': ('0', dict(type='long', optimizable=True)),
    'Studio_MonitorRunPath': ('', dict(type='string')),
    'Studio_ReadOnlyMonitor': ('false', dict(type='bool')),        # true makes V1.48/V1.49 refuse at OnInit
    'Dashboard_Resume_Saved': ('false', dict(type='bool')),
    'BlindExport': ('false', dict(type='bool', optimizable=True)),
    # B58 (goatai loser-backcast prereg section 8 item 6): false writes account.csv's header only. Only a hold-up capture
    # that asks for it sets false (studio_holdup capture_account_rows); every other run pins true, so no run inherits a
    # false a hold-up left in the terminal's tester inputs.
    'Sequence_Export_Account_Rows': ('true', dict(type='bool')),
    # B58 (Claude-Mac goatai#2943 7470056613): the headless live switch, a chart display input. Only a hold-up test that
    # asks for it sets true (studio_holdup chart_headless); every other run pins false, so no run inherits a true a
    # comparison left in the terminal's tester inputs.
    'Chart_Headless': ('false', dict(type='bool')),
    # B60 (goatai loser-backcast prereg section 15 entry 7): the capture's periodic marks interval in seconds; 3600 writes the
    # "minute" marks frame only on hour ends (the EA refuses any value but 60 and 3600 at capture init). Only a hold-up
    # capture that asks for it sets 3600 (studio_holdup capture_marks_seconds); every other run pins 60, so no run inherits a
    # 3600 a hold-up left in the terminal's tester inputs.
    'Sequence_Export_Marks_Seconds': ('60', dict(type='int')),
    # B61 (Claude-Mac goatai#3136 7601056465): which sequences an event frame writes a marks row for; live writes only the
    # sequences live in that frame (the EA refuses any value but all and live at capture init). Only a hold-up capture that
    # asks for it sets live (studio_holdup capture_event_rows); every other run pins all, so no run inherits a live a hold-up
    # left in the terminal's tester inputs.
    'Sequence_Export_Event_Rows': ('all', dict(type='string')),
    # DW1R2. Never inherit a disabled window guard from another test.
    'Decision_Windows': ('true', dict(type='bool')),
}

# The first EA build that declares an entry added to RUNTIME_INPUT_DEFAULTS after the pins shipped (GOAT-EA#250/#252,
# 2026-10-18), by the number after the build ID's last hyphen (V1.49-BETA17-58: 58). A pinned build before it does not
# declare the input, so a startup config without that pin inherits nothing there and unpinned_inputs does not require it;
# a build that cannot be stated requires it (fail closed). studio_holdup's capture_account_rows, chart_headless,
# capture_marks_seconds and capture_event_rows gates read the same test.
RUNTIME_INPUT_FIRST_BUILD = {'Sequence_Export_Account_Rows': 58, 'Chart_Headless': 58, 'Sequence_Export_Marks_Seconds': 60,
                             'Sequence_Export_Event_Rows': 61}


def declares_runtime_input(install, name):
    """(declared, build ID) of the installed EA for a RUNTIME_INPUT_FIRST_BUILD input: True for a pinned build from the
    input's first build on, False for a pinned build before it, None when the build cannot be stated (a binary not in
    PINNED_BUILDS, a pre-B38 EA, an activation status that disagrees, an unreadable receipt) or carries no number.
    The one build test behind the pin rule (undeclared_runtime_inputs) and studio_holdup's capture_account_rows,
    chart_headless, capture_marks_seconds and capture_event_rows gates."""
    build = _runtime_build(install)
    return _declares(build, name), build


def _runtime_build(install):
    from studio_installed_build import build_id
    try:
        return build_id(install, strict=False)
    except (KeyError, TypeError, AttributeError):  # Unreadable receipt.
        return None


def _declares(build, name):
    # DW1R2 inherits the four numbered runtime inputs from its B61 base.
    # It has no numeric suffix. Never infer support for a later addition.
    if build == 'V1.49-DW1R2':
        return True if name == 'Decision_Windows' or RUNTIME_INPUT_FIRST_BUILD[name] <= 61 else None
    if name == 'Decision_Windows':
        # Only verified pre-window releases can safely omit this pin.
        prior = re.fullmatch(r'V1\.49-(?:BETA17|EA-EXPERIENCE|NDX-SYMBOL-MAP|START-PROTOCOL-ROUTE|TERMINAL-ISOLATION)-(\d+)', build or '')
        return False if prior and int(prior[1]) <= 61 else None
    number = re.fullmatch(r'.*-(\d+)', build or '')
    return int(number[1]) >= RUNTIME_INPUT_FIRST_BUILD[name] if number else None


def undeclared_runtime_inputs(install):
    """Only exempt pins the verified installed build provably lacks."""
    build = _runtime_build(install)
    return frozenset(name for name in (*RUNTIME_INPUT_FIRST_BUILD, 'Decision_Windows')
                     if _declares(build, name) is False)


def omitted_input_defaults(values, schema):
    """{name: default} for every input this build declares that the frozen SET omits, in SET spelling: the contract's
    readable defaults plus RUNTIME_INPUT_DEFAULTS. The hold-up runner writes these into [TesterInputs] so MT5 never runs
    a stale value; an omitted contract input whose default cannot be read is left out (its report check fails closed)."""
    defaults = {}
    for name, definition in (schema.get('inputs') or {}).items():
        if name not in values:
            default = _schema_default(definition, schema.get('defines'))
            if default is not None:
                defaults[name] = default
    for name, (default, _) in RUNTIME_INPUT_DEFAULTS.items():
        if name not in values:
            defaults[name] = default
    return defaults


PACKAGE_PREDATES_INPUT_PINNING = 'PACKAGE_PREDATES_INPUT_PINNING'


def unpinned_inputs(config, schema, undeclared=()):
    """Inputs this build declares that a persisted startup config (UTF-16 bytes) does not set: [] for a config written
    with the pins (GOAT-EA#250), the omitted names for one prepared before them. Run before every launch (Codex P1 on
    GOAT-EA#252): a package prepared earlier would otherwise reuse its unpinned config and inherit stale values.
    ``undeclared`` (undeclared_runtime_inputs): inputs the installed EA provably does not declare. A config without their
    pin inherits nothing, so they are not required."""
    section, inputs = None, set()
    for line in config.decode('utf-16').splitlines():
        stripped = line.strip()
        if stripped.startswith('[') and stripped.endswith(']'):
            section = stripped[1:-1]
        elif section == 'TesterInputs' and '=' in line:
            inputs.add(line.split('=', 1)[0])
    return sorted(set(omitted_input_defaults(dict.fromkeys(inputs, ''), schema)) - set(undeclared))


def refuse_unpinned_package(batch_id, members, schema, kind, install):
    """Refuse (structured, before any process effect) a package whose member configs predate the input pins.

    ``install``: the installation receipt the runner verified against the installed EX5 just before this call (every
    _verify_prepared follows SeedRunner._read), read for the build only. A pin the installed EA provably does not declare
    is not required, so a deploy that adds a pin (Sequence_Export_Account_Rows, B58; Sequence_Export_Marks_Seconds, B60;
    Sequence_Export_Event_Rows, B61) does not refuse the packages prepared before it on a build that ignores the pin (B57
    and earlier; B59 and earlier for B60's; B60 and earlier for B61's; second reader P1-1 on GOAT-EA#387)."""
    from pathlib import Path
    undeclared = undeclared_runtime_inputs(install)
    for member in members:
        missing = unpinned_inputs(Path(member['config_path']).read_bytes(), schema, undeclared)
        if missing:
            from studio_refusal import Refusal
            # Plain words for a beginner (Claude-Mac goatai#2587 6253445446): what happened, that nothing ran, and the one step.
            # The engineering detail (which inputs the old package left unset) is a field for an agent, never the sentence.
            raise Refusal('This batch was prepared by an older version of GOAT and cannot run with this one, so nothing was '
                          'started. Prepare it again from the same plan (your agent can do this), then start the new batch. '
                          'Batches prepared now run as they are.',
                          PACKAGE_PREDATES_INPUT_PINNING, batch_id=batch_id, kind=kind, prepare_again=True,
                          unpinned_inputs=missing[:12],
                          next_action='Prepare the same plan again under a new batch ID, then start that batch.')


def pinned_tester_inputs(values, schema):
    """[TesterInputs] for any controller-launched run: ``values`` unchanged, plus every omitted input at its compiled
    default. An optimizable non-string pin is spelled ``d||d||0||d||N`` (studio_optimization_inputs): a plain value
    line only replaces the value, so a stale optimize flag in the terminal's tester profile would otherwise add an
    axis to an optimization run. Single-pass runs ignore the flag, so the same spelling is safe everywhere."""
    pinned = dict(values)
    for name, default in omitted_input_defaults(values, schema).items():
        definition = (schema.get('inputs') or {}).get(name) or RUNTIME_INPUT_DEFAULTS.get(name, (None, None))[1]
        if definition and definition.get('optimizable') and definition.get('type') != 'string':
            default = default + '||' + default + '||0||' + default + '||N'
        pinned[name] = default
    return pinned


def _schema_default(definition, defines):
    """The SET-spelled default of a contract input, or None when it cannot be read (fails closed)."""
    expression = (definition or {}).get('default_expression')
    if not isinstance(expression, str) or not expression.strip():
        return None
    expression = expression.strip()
    for _ in range(4):                                   # a #define name (GOAT_DEFAULT_BIAS_MODE -> Bias_Opens)
        if expression in (defines or {}):
            expression = str(defines[expression]).strip()
    choices = definition.get('enum_choices') or {}
    if expression in choices:
        return str(choices[expression])
    datetime_literal = re.fullmatch(r"D'([^']*)'", expression)
    if datetime_literal:
        return datetime_literal.group(1)
    string_literal = re.fullmatch(r'"(.*)"', expression)
    if string_literal:
        return string_literal.group(1)
    if expression in ('true', 'false') or re.fullmatch(r'-?\d+(\.\d+)?', expression):
        return expression
    return None


def _unset_input_problem(name, ran, definitions, defines):
    """An input MT5 reports that the frozen SET omits runs at the EA default (the append-only input contract). It is a
    mismatch only when it ran at another value, or when GOAT cannot tell its default (fails closed); None when fine."""
    if name in RUNTIME_INPUT_DEFAULTS:
        default, definition = RUNTIME_INPUT_DEFAULTS[name]
    elif name in definitions:
        definition = definitions[name]
        default = _schema_default(definition, defines)
        if default is None:
            return '%s ran %s (its default is unknown)' % (name, ran)
    else:
        return '%s ran %s (not an input GOAT knows)' % (name, ran)
    return None if _same_input(name, default, ran, definition) else '%s ran %s, default %s' % (name, ran, default)


def check(report, *, values, schema, expert, symbol, period, from_date, to_date, deposit, currency, leverage):
    """Every check of one report against its frozen member. Returns the checks; raises one ValueError naming
    every failure (a member with a failed check keeps no result: it fails with this reason)."""
    problems = []
    definitions = schema.get('inputs') or {}
    reported = report['inputs']
    missing = sorted(set(values) - set(reported))
    unset = [problem for problem in (_unset_input_problem(name, reported[name], definitions, schema.get('defines'))
                                     for name in sorted(set(reported) - set(values))) if problem]
    if missing:
        problems.append('the report does not list frozen input(s) ' + ', '.join(missing[:8]))
    if unset:
        problems.append('MT5 ran input(s) the frozen SET does not set, not at their default: ' + '; '.join(unset[:8]))
    # A runtime input a run sets on purpose (a hold-up capture's Sequence_Export_*: GOAT-EA#340) is compared by its declared
    # type, as at its default: MT5 prints a datetime input as epoch seconds.
    differ = [name for name in values if name in reported and not _same_input(
        name, values[name], reported[name], definitions.get(name) or RUNTIME_INPUT_DEFAULTS.get(name, (None, None))[1])]
    if differ:
        problems.append('MT5 ran different inputs than the frozen SET: ' + '; '.join(
            '%s frozen %s, ran %s' % (name, values[name].split('||')[0], reported[name]) for name in differ[:8]))
    settings = report['settings']
    expected = dict(expert=expert, symbol=symbol, period=period, from_date=from_date, to_date=to_date, currency=currency,
                    leverage=leverage)
    for key, value in expected.items():
        if str(settings[key]) != str(value):
            problems.append('report %s is %s, the frozen test ran %s' % (key.replace('_', ' '), settings[key], value))
    if settings['deposit'] is None or abs(settings['deposit'] - Decimal(str(deposit))) > TOLERANCE:
        problems.append('report initial deposit is %s, the frozen test used %s' % (settings['deposit'], deposit))
    deals, totals, results = report['deals'], report['totals'], report['results']
    if not deals or deals[0]['type'] != 'balance':
        problems.append('the report\'s first deal is not the initial balance')
    cash = [d for d in deals[1:] if d['type'] not in TRADING_TYPES]
    if cash:
        problems.append('the report has non-trading cash deals (%s); GOAT reads only a plain deposit and trades'
                        % ', '.join(sorted({d['type'] for d in cash})))
    trading = [d for d in deals if d['type'] in TRADING_TYPES]
    chain = True
    previous = deals[0]['balance'] if deals else None
    for deal in deals[1:]:
        if previous is None or deal['balance'] is None or abs(previous + deal['commission'] + deal['swap'] + deal['profit']
                                                                 - deal['balance']) > TOLERANCE:
            chain = False
            break
        previous = deal['balance']
    if not chain:
        problems.append('deal %s balance does not follow from the previous balance' % deal['deal'])
    sums = dict(commission=sum((d['commission'] for d in trading), Decimal(0)), swap=sum((d['swap'] for d in trading), Decimal(0)),
                profit=sum((d['profit'] for d in trading), Decimal(0)))
    net = sums['commission'] + sums['swap'] + sums['profit']
    totals_match = all(abs(sums[k] - totals[k]) <= TOLERANCE for k in sums) and deals and abs(deals[-1]['balance'] - totals['balance']) <= TOLERANCE
    if not totals_match:
        problems.append('the deal rows do not add up to the report\'s totals row')
    net_reconciles = abs(net - results['net']) <= TOLERANCE
    if not net_reconciles:
        problems.append('the deals add up to %s, the report says Total Net Profit %s' % (net.quantize(CENT), results['net']))
    balance_reconciles = bool(deals) and settings['deposit'] is not None and abs(deals[-1]['balance'] - settings['deposit'] - results['net']) <= TOLERANCE
    if not balance_reconciles:
        problems.append('the last balance is not the deposit plus Total Net Profit')
    deals_match = len(trading) == results['deals']
    if not deals_match:
        problems.append('%d trading deals listed, the report says Total Deals %d' % (len(trading), results['deals']))
    closes = sum(d['direction'] in CLOSING for d in trading)
    trades_match = closes == results['trades']
    if not trades_match:
        problems.append('%d closing deals listed, the report says Total Trades %d' % (closes, results['trades']))
    if problems:
        raise ValueError('The MT5 report did not pass the hold-up checks: ' + '; '.join(problems) + '.')
    return dict(inputs_match=True, inputs_checked=len(values), settings_match=True, balance_chain=True, totals_match=True,
                net_reconciles=True, balance_reconciles=True, deals_match=True, trades_match=True)


# ---------------------------------------------------------------------------
# Derived views of the deal list (realised P/L by broker day and week; segments)
# ---------------------------------------------------------------------------

def _deal_net(deal):
    return deal['commission'] + deal['swap'] + deal['profit']


def _segment(deals, opening_balance):
    gains = sum((_deal_net(d) for d in deals if _deal_net(d) > 0), Decimal(0))
    losses = -sum((_deal_net(d) for d in deals if _deal_net(d) < 0), Decimal(0))
    peak, worst, worst_pct = opening_balance, Decimal(0), Decimal(0)
    for deal in deals:
        peak = max(peak, deal['balance'])
        drop = peak - deal['balance']
        if drop > worst:
            worst, worst_pct = drop, (drop / peak * 100 if peak > 0 else Decimal(0))
    return dict(net=_f(sum((_deal_net(d) for d in deals), Decimal(0)).quantize(CENT)), deals=len(deals),
                closed_trades=sum(d['direction'] in CLOSING for d in deals),
                pf=None if losses == 0 else round(float(gains / losses), 4), pf_basis='deal net (commission + swap + profit)',
                balance_dd_money=_f(worst.quantize(CENT)), balance_dd_pct=round(float(worst_pct), 4),
                dd_basis='closed balance only (MT5 equity drawdown needs the whole test)')


def deal_views(report, *, split=None):
    """per_week, daily and (with ``split``, a date) segments, from the trading deals. Realised P/L only."""
    deals = [d for d in report['deals'] if d['type'] in TRADING_TYPES]
    opening = report['deals'][0]['balance'] if report['deals'] else Decimal(0)
    weeks, days = {}, {}
    for deal in deals:
        day = date.fromisoformat(deal['time'][:10])
        monday = (day - timedelta(days=day.weekday())).isoformat()
        week = weeks.setdefault(monday, dict(week_start=monday, net=Decimal(0), deals=0, closed_trades=0))
        week['net'] += _deal_net(deal); week['deals'] += 1; week['closed_trades'] += deal['direction'] in CLOSING
        entry = days.setdefault(day.isoformat(), dict(day=day.isoformat(), net=Decimal(0), balance_close=None))
        entry['net'] += _deal_net(deal); entry['balance_close'] = deal['balance']
    per_week = [dict(w, net=_f(w['net'].quantize(CENT))) for _, w in sorted(weeks.items())]
    daily = [dict(d, net=_f(d['net'].quantize(CENT)), balance_close=_f(d['balance_close'])) for _, d in sorted(days.items())]
    segments = None
    if split is not None:
        cut = split.isoformat() if isinstance(split, date) else str(split)
        before = [d for d in deals if d['time'][:10] < cut]
        after = [d for d in deals if d['time'][:10] >= cut]
        opening_after = before[-1]['balance'] if before else opening
        segments = dict(split=cut, before=_segment(before, opening), after=_segment(after, opening_after))
    return per_week, daily, segments


def metrics(report):
    """MT5's own result figures as plain numbers (drawdown from MT5's equity/balance, never the EA CSV)."""
    return {key: (_f(value) if isinstance(value, Decimal) else value) for key, value in report['results'].items()}


def deal_rows(report):
    """The full deal list as JSON-safe rows (money as strings to the cent, exactly as MT5 printed it)."""
    def text(value):
        return None if value is None else str(value)
    return [dict(d, volume=text(d['volume']), price=text(d['price']), commission=text(d['commission']), swap=text(d['swap']),
                 profit=text(d['profit']), balance=text(d['balance'])) for d in report['deals']]
