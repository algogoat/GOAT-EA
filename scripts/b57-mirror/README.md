# B57 mirror in the offline rows profiler (`profiler_b57.py`)

Built 2026-12-01 by Claude-PC Ops, offline: no terminal, no MT5 SDK, no attach, no download, no push, no post. Bars are the
files already on G:. Create-only: nothing outside this folder was written or changed.

**Purpose.** goatai prereg `docs/preregs/brk-start-seq-20261201.md` (main `04fe3b5b0`), section 3 O14 and section 13 stage A
item 8: a `BRK_Start_Seq` SET needs a rows table before any seed, and the pinned profiler `e44c2533` would over-count it
(it starts a grid sequence whenever the condition holds and the side is free, `profiler.py:763-766`, and latches the prior
day on the single engine only, `:749-762`).

**Status: regressions 1 and 2 pass; regression 3 cannot run yet** (B57 has not been run with the switch on). Its harness is
built and tested on synthetic journals. By O14 the rows wait on all three: **no rows yet.**

**Update 2026-12-02.** Regression 3 ran on T3's first-EX5 check 3 passes: 84 of 85 starts at tolerance 0. The one miss
(NBar reversed, 11-04) was swap: the EA's MLPS P/L counts it and this mirror left it out. The mirror now counts swap (section
**Swap** below); regression 3 runs once more on the same four passes, tolerance 0. Rows stay off until it is 85 of 85.
Later on 12-02: on a CumPartial SET (every hawk-base SET) a close before the sequence ends now books the tester's money into the
realized P/L (section **Closes before a sequence ends**), checked on T3's four CumPartial passes: 68 of 68 cuts.

**Update 2026-12-03 (the mirror fix, item 1).** `--profit-conversion per-time` prices a profit currency other than the account's
at each moment's conversion quote, as the terminal does (section **A profit currency other than the account's**). Without the
flag every output is byte-identical to the file before it. **The mirror still selects nothing:** a path is used for selection
only after it has passed the tester at tolerance 0 on a SET that exercises it (Claude-Mac goatai#2943 7365102523 item 4), and
items 2-5 of the fix are open.

**Update 2026-12-03 (the mirror fix, items 2-5).** On the B57 path the mirror now quotes, trails, modifies, sizes and reads the
MLPS as the tester and the EA do (section **The mirror fix, items 2-5**). With them **all 10 tester runs of T3's two 12-03 checks
match at tolerance 0**: 509 of 509 starts, 147 of 147 cuts at the tester's price. Regression 3 stays 85 of 85 starts, and its
CumPartial passes 73 of 73 starts and 68 of 68 cuts. A switch-off SET is unchanged. Whether a path now selects is Claude-Mac's
ruling (7365102523 item 4); the section lists what these runs exercise.

## What the mirror copies

EA source: GOAT-EA `claude-pc/b57-line` at `2c47895d7`. That commit is not in the local clone; it was read through the GitHub
API (read-only): it is the merge of `63b7876c2` (B57's compiled head) and `748d2bd8` (the candidate folder), and its
`GOAT V1.49.mq5` (blob `3473643d`), `GOAT_Inputs_Definitions.mqh` (`7d64e53f`) and `docs/b55/BREAKOUT_SEQUENCE_SPEC.md`
(`991ce455`) are byte-identical to `63b7876c2` and to the local worktree `GOAT-EA\b57-candidate` (HEAD `748d2bd8`), which is
what was read. Line numbers below are that file's (`b57:<line>`).

The mirror runs only when `GoatBrkSeqOn` holds: `BRK_Start_Seq=true`, `Engine_Mode` not single, `BRK_Mode` on (b57:8742-8745).

| EA | Mirror |
|---|---|
| OnInit refusals for a switch-on SET (b57:5129-5133, 5153-5155; the defaults of both delays are 1) | `b57_init_refusal`: the SET raises `B57InitRefused` with the EA's alert text and has no row; a one-term-off variant the EA would refuse (e.g. "BRK off") is listed under `b57_start_path.loo_refused`, never profiled |
| `GoatBrkSeqSkip` item 1: skip while `g_GoatBrkSeqBar[signal] == g_GoatBrkSigBar` (b57:8749) | the key is the open time of the last closed `BRK_TF_` bar at the check, which is the bar `UpdateCurrentSignals` evaluated in that same check before `SignalEntryTrigger` (b57:8405, 8420-8422, 9159) |
| item 2: `GoatBrkLatched` for PriorDay with `BRK_Once_Per_Level` (b57:8692-8695, 8750) | the single engine's `latch_brk`, now read and written on the grid too |
| both checked before every side, `Reverse_Seq` and `Allow_Opposite_Seq` test, keyed by the SIGNAL's direction (b57:9238, 9291) | same order, keyed by the signal |
| `GoatBrkSeqStarted` marks the bar and `GoatBrkLatch` marks D only when the attempt made a sequence active (b57:8754-8759; call sites 9262, 9314) | marked only when `start()` returns True |
| evidence line "GOAT signals: BRK sequence start signal= side= mode= bar= close= level= symbol=" (b57:8760-8762) | one record per start (`_b57_starts`, `--b57-starts-out`) with the same fields, the check time and the price |
| ATR handles exist with pip-only sizes (b57:5070); `GoatBrkSignal` reads no break unless ATR > 0 (b57:8646); pip sizes never read ATR (`GoatSizeNeedsAtr`, b57:10631-10642) | the break's buffer always reads ATR (as `e44c2533` already did); the term is nulled unless ATR > 0 (`e44c2533` nulls NaN only); a pip-only start is never refused for an unread ATR |
| every other term ANDed with the break (b57:9224-9231); adds, locks, trails, exits unchanged (spec 3.8) | unchanged code |

**A refused order.** The profiler has no broker refusals. Its only start refusal is `SizesUnavailable` (an ATR-sized size with
ATR not > 0, b57:2610) or a zero start lot; such an attempt records nothing and the same trigger bar stays eligible, as the EA's
(test `test_refused_order_records_nothing`). Every refusal the profiler cannot see (broker reject, margin, dashboard, first-order
gates) is treated as a fill, so the mirror records at the first attempt where the EA might record later on the same bar.

**Switch off.** The switch-off path runs `e44c2533`'s statements; the added lines are guards that read False. The full diff
from `e44c2533` is 120 added and 6 changed lines, every one marked "B57 mirror".

## What could not be mirrored exactly

1. **Exits, and so the next start.** Exits are simulated on the 4-tick M1 path (open, low/high, high/low, close), not the
   tester's ticks (`e44c2533`'s own limit). A sequence that ends a bar earlier or later in the tester can move a start to
   another check of the same trigger bar, or past its end. B57 makes this rarer (one start per bar) but not impossible. Check 3
   is what measures it.
2. **Refusals the profiler cannot see** (broker reject, margin, dashboard and first-order gates) count as fills (see above).
3. **Bars.** The mirror reads the T3 exports under `round14a-cadence\abnormal-week`, with D1 aggregated from M5 by server day.
   The tester reads its own history. A PriorDay D or an N-bar channel differs wherever the two histories differ; the harness
   prints close and level per start to show it.
4. **The evidence time.** The mirror's check time is the M1 bar's open; the EA prints at the tick's time. Under Model 1
   (check 3's model) the first tick of an M1 bar is at second 0, so the harness compares minutes.
5. **M5 base.** With no M1 bars the mirror checks on the 4 ticks of each M5 bar (`e44c2533`'s approximation). Check 3 and any
   row need M1 bars.
6. **The latch rebuild** from deal history at OnInit (`GoatBrkLatchRebuild`, b57:8704-8728): a tester pass has no deal history,
   so the EA's latch starts empty and the mirror's does too. Its live behaviour (spec 3.5 item 4) is not mirrored; the switch is
   tester-only.
7. **OnInit:** only the input-only refusals of the breakout blocks. The grid's general rules (b57:4990, 4995) and the chart-period
   rules (5134-5135; the chart is M1) are not repeated, as `e44c2533` checks them for no SET.
8. **Unchanged from `e44c2533`'s NOT_IMPLEMENTED list** for every SET: news and bias gates (off in the templates), rollover block,
   `Gate_Recheck`, max spread, margin and equity stops, commission, slippage. (Swap was on this list until 12-02; see **Swap**.
   Commission is booked on a close before the sequence ends, as the tester books it, and counts in the MLPS P/L under
   Ledger_PositionJoin only; see **Closes before a sequence ends** and item 5 (d).)
9. **Volume limits.** Lots are normalised as `NormalizedLots` does (main:944-958) and a RiskperSeq start lot is solved as
   `SolveStartLotsByRisk` does (main:1285-1331), on a fixed grid: step 0.01, minimum 0.01, no maximum, for every symbol. The EA
   reads the symbol's `SYMBOL_VOLUME_STEP`, `_MIN` and `_MAX` (main:946-948, 1288-1290). On Darwinex-Demo the volume of every
   deal in the 12-02 B57 Banker hold-ups is a whole multiple of 0.01 (103,069 deals on 23 symbols); a symbol with a coarser
   step or a higher minimum would get other lots here than in the tester. The `NOT_IMPLEMENTED` entry for lots
   said, until GOAT-EA#374's review, that lots were in units of the start lot with no RiskperSeq solver; the solver was already
   here (`e44c2533`'s note, `profiler.py:40`, is stale the same way and stays as pinned).
10. **The single engine's trail and partial close** (main:9352-9474, 9482-9734) are not modelled. A single SET that sets
    `Single_Trail_Start_ATR`, `Single_Trail_ATR` or `Single_Partial_ATR` is flagged (Claude-Mac goatai#2943 7368102794 ruling 2,
    7374516773): the note "Single trail/partial not modelled: the count is a lower bound", with the inputs it sets, and the row
    is marked `count_bound: "lower"` (`"neither"` if the MACD term, an upper bound, is on as well; absent on every other SET).
    In the EA a trail moves the stop only in the trade's favour (main:9359-9361, 9465-9468) and a partial close takes part of
    the position once (main:9482-9483), so a trade ends no later than here. The rule that goes with it (section 15): a row
    flagged as a lower bound gets a tester row before it is left out if it is within 20% under the bar (104 to 129); the tester
    row decides, and the bar stays 130. OnInit refuses the three inputs on the grid (main:5097, 5102), so no grid SET is flagged.

Checked and exact: `Allow_Opposite_Seq` reads `Seq_X.Traded` in the EA and `other.active` here. `Traded` is set and cleared with
`Active` for a real sequence (b57:916, 2718), and the switch forbids virtual ones, so the two agree.

**Found in `e44c2533` while reading (kept unchanged for switch-off SETs, so that they stay byte-equal):**
- it reads a break when ATR is exactly 0 (it nulls NaN only); the EA does not (b57:8646). On real bars an ATR is never exactly 0,
  and kestrel's official rows reproduce;
- its grid start refuses an unread ATR even when every size is in pips (only during the ATR warm-up);
- BRK_GRID_NO_SWITCH_LINE

## Regression 1: equal to `e44c2533` on every non-BRK_Start_Seq SET

FILLED_IN_BELOW

## Regression 2: kestrel's official rows

FILLED_IN_BELOW

## Regression 3: the harness for first-EX5 check 3

It cannot run yet: B57 has not been run with the switch on. When check 3's four passes exist (NBar and PriorDay, as built and
reversed; spec 6.4 check 3; symbol and window by O15):

```
python -I -B profiler_b57.py --set <the pass's SET> --symbol <S> --bars <M5 folder> --m1 <M1 folder> --from <d0> --to <d1> --no-variants --b57-starts-out mirror-<pass>.json --swap-receipt <receipt of the passes' swap spec> --swap-check <a fresh read of it>
python -I -B check3_harness.py --mirror mirror-<pass>.json --journal <Agent-...\logs\yyyymmdd.log> --pass <n> [--once-per-day] --out check3-<pass>.json
```

(Since 12-02 the profiler refuses to run without either `--swap-receipt` or `--no-swap`.)

**Contract value** (money per 1.0 of price per lot; Claude-Mac goatai#2943 7355479285). With a receipt, it is the receipt's
`trade_tick_value / trade_tick_size`. A `--contract-value` that differs from it is refused (exit 5, both values named); a zero,
negative or non-finite tick value or size is refused (exit 4). Without a receipt (`--no-swap`) it is `--contract-value` when
given, else `contract_value()`, a by-symbol assumption. The result and the `--b57-starts-out` file record the value, the by-symbol
value and the source; when the receipt's value differs from the by-symbol one, the result carries a note. WS30's is 1.0 both ways.

**The swap record is enforced.** The harness refuses (verdict REFUSED, exit 3) a mirror file whose swap record is not checked:
no record (a file from before the swap fix), swap off (`--no-swap`), or a receipt given without `--swap-check`. A file is
checked when the profiler ran with `--swap-receipt` and a `--swap-check` that matched. `--unchecked-swap-ok "<reason>"` judges
such a file anyway; the reason must not be blank and the verdict line names it (`SWAP UNCHECKED (...), judged under
--unchecked-swap-ok "..."`). A checked file's verdict line ends `swap checked`.

The M1 bars must be the terminal's own history for that symbol and window (exported before the check, P&L-blind). The harness:
- parses the MetaTester agent log (UTF-16, tab-separated), splits it into passes at "testing of ... started" and reads the build
  line `GOAT_BUILD_ID`;
- **matches** the mirror's starts against the EA's evidence lines by (check minute, signal, side, trigger bar) and, unless
  `--keys-only`, close and level as printed; any mirror-only or EA-only start is a FAIL;
- runs the EA's own check-3 expectations from the journal alone: each evidence line has "Sequence Started @" and "Lvl 01 ...
  Filled" on its side in the same second; no Lvl 01 without one; none beside a Lvl 02+; at most one per signal direction per
  trigger bar, and (`--once-per-day`) per D (calendar reading); the "Sequence Ended" reasons are listed;
- verdict PASS (exit 0) only at tolerance 0. `--tolerance-minutes N` reports near matches as PASS_WITH_TOLERANCE, never PASS.

Tested on synthetic journals written the way MetaTester writes them, from the mirror's own starts on synthetic bars
(`test_check3_harness.py`, 11 tests): an untouched journal passes (UTF-16 and UTF-8); a missing start, an extra (stale) start, a
start one minute late, a changed level, a wrong side or signal, a missing companion line, a Lvl 01 without evidence, a start
beside a Lvl 02, two starts on one D, two passes without `--pass` and a pass on another symbol each fail for their own reason;
the profiler's command line `--b57-starts-out` round-trips into a PASS; a line in the shape of a real agent log
(`Agent-127.0.0.1-3024\logs\20261201.log`) parses. The swap record: a file with no record, with swap off, or with a receipt
and no check is REFUSED (exit 3) and judged only under `--unchecked-swap-ok`, named in the verdict line; a blank reason is an
argument error; through the profiler's own command line, `--no-swap` gives 3 and then PASS under the flag, and a receipt with a
matching `--swap-check` gives PASS with no flag. Against the pre-change harness (`ed14f370`), the two tests that cover this fail
and the other nine pass.

## Swap (2026-12-02, Claude-Mac goatai#2943 7354336655)

**Why.** Regression 3's one miss: NBar reversed `02eabfa6`, the BUY sequence started 11-03 06:00. The EA's sequence P/L is
realized + the sum of POSITION_PROFIT + POSITION_SWAP over the open levels (GOAT V1.49.mq5:1941-1955). Three levels were held
over the 11-03/11-04 rollover; the EA crossed the MLPS limit at 05:03:20 and started again at 05:04. Without swap the mirror was
still inside the limit at that tick; the swap booked on the three closing deals is the gap, to the cent. It crossed at 05:06 and
started at 05:07.

**What is counted.** At each server midnight every open level is charged lots x `swap_long` (buy) or `swap_short` (sell) in
points x point x tick_value / tick_size. The day that ENDS at the midnight sets the multiplier: x3 on `swap_rollover3days`, x0
on Saturday and Sunday, x1 otherwise. Each charge is rounded to the cent. The charges sit on the level (POSITION_SWAP) and count
in the MLPS P/L only; locks, trails, TP and SL are prices and do not move.

**Checked against the tester.** Every WS30 position on T3's 12-02 B57 passes (check 3's four, the check 5 lane pass and check
6) that was held overnight: 96 of 96 booked swaps equal this rule to the cent. That covers Monday to Thursday nights, and
multi-night holds, which are rounded per night (two nights of 0.34 x 3.6 booked 2.44, not 2.45). Reading the triple day as the
day that STARTS at the midnight matched none of the 32 positions held over a Thursday night. None of those passes held a position
over a weekend.

**The weekend (Claude-Mac goatai#2943 7355479285 item 3), from deals already on record, no new pass.** Gate 0's 303 files hold no
position over a Friday night. T3's four 12-02 CumPartial passes (section **Closes before a sequence ends**) do. Replayed night by
night at the receipt's rates, every one of their positions held over a Friday night: the Friday x3 and the weekend x0 match 36 of
36 closing deals and 29 of 29 positions. The other readings match fewer: every night x1, 15 of 36; no triple (weekend x0), 5; a
Wednesday x3, 7; the triple on the day that STARTS at the midnight, 12. **Not verified:** a symbol whose triple day is Wednesday
(the FX convention) held over a weekend. Every position above is WS30, whose triple day is Friday, so the rule's weekend x0 for
such a symbol is taken from the spec and has not been seen in a pass.

**Where the rates come from.** The tester applies the symbol's current spec to the whole test, so the rates are the terminal's
live spec when the passes ran. They are read into a receipt (Ops PC `research\swap-spec-reads\read_symbol_swap_receipt.py`: SDK
read-only, demo account, refuses another terminal; spec sha256 over the canonical JSON). `--swap-receipt` names the receipt. It
is refused if its recorded spec sha is not its spec's own, if a field is missing, if the mode is not points (1), or if the profit
currency is not the account currency (unless `--profit-conversion per-time` is given; section **A profit currency other than the
account's**). Broker swap drifts, so a later run also passes `--swap-check <a fresh read>`. Any
difference in any spec field refuses the run (exit 4, the fields named); it never runs on new values silently. The result and the
`--b57-starts-out` file carry the receipt's file sha, the spec sha and the check result. The 12-02 receipt: T3, WS30, read
18:21Z; swap_mode 1, long -7.88, short 3.6, triple day 5 (Friday); spec sha `dcc644fd`, file sha `3019b107`.

**Not modelled.** Ledger_Mode PositionJoin's opening commission and DEAL_FEE. With Ledger_Mode=0 (every catalog SET) the EA
counts no commission on open levels. A close before the sequence ends is booked since 12-02 (next section); which ledger lets
the MLPS count it is item 5 (d) (12-03).

**Test.** `test_swap_mlps.py` (16 tests) uses the case itself as its fixture (`fixtures/ws30-20261104-swap`). That is a slice of
T3's WS30 export (M5 10-27..11-04, M1 11-03..11-04), the SET and the receipt, all pinned by sha. On this slice the mirror gives
the same 11-03..11-04 exits, starts and charges as on the full window. The test asserts:
- the MLPS exit at 05:03;
- the EA's restart line at 05:04 (SELL signal, BUY side, bar 04:00, close 51422, level 51521);
- the charge of -8.04 on three levels at the 11-04 midnight;
- the 05:06 / 05:07 miss when swap is left out;
- the command line with a matching and a drifted `--swap-check`;
- the receipt refusals, the night multipliers and the rounding;
- the contract value: taken from the receipt's tick value / tick size; a `--contract-value` that differs is refused (exit 5);
  a receipt with a zero tick size or tick value is refused (exit 4); without a receipt the flag, else the by-symbol value, is
  used and recorded.

Run against the pre-fix mirror (`B57_MIRROR_UNDER_TEST=<92750eba>`), the case fails: exit 05:06 where the EA's is 05:03, and no
swap charged. Against the pre-change profiler (`2477d7d9`), the five contract-value tests fail and the other eleven pass.

## Closes before a sequence ends (CumPartial; 2026-12-02, Claude-Mac goatai#2943 7355479285 item 4)

**Why.** The tester books every closing deal's profit + commission + swap. Before a sequence ends, lots close only on a
CumPartial (Mode_Lots_Prog=5) retrace partial close or an unwind (a next lot below zero, main:2646-2668, 3004-3079). On such a
cut the mirror counted the price move only: it left out the commission, and the cut level's swap was dropped.

**Corrected 12-03 (item 5 (d)).** Until 12-03 this section said that with Ledger_Mode=0 the EA adds such a deal to the
sequence's realized P/L (main:1589-1605) and that the MLPS compares that plus the open levels with Risk (main:1941-1955). It
does not. closeLots sends these closes from a fresh CTrade with magic 0 (main:3012-3013, 3059), and AccumulateSequenceDealPL
books MAGIC1's deals only (main:1599). So under Ledger_Legacy, the default, the MLPS reads the open levels' profit and swap
alone; only under Ledger_PositionJoin does it count the cuts. The booking below is unchanged: it is what the tester books, and
the cut log reports it. Hawk base `db36010a` is CumPartial (Partial_Profit_Factor 20), and so is every brk-start-seq template built on
it. Until this fix, no such SET could go through regression 3.

**What is counted** (with a swap receipt). Each cut is a closing deal, booked the way the tester books it, to the cent:
- profit: the lots cut x the price move x the contract value;
- commission: the rate x the lots cut (`--commission-per-lot`, money per lot per side);
- swap: everything the level carries if the whole level closes; otherwise the pro-rata share, carried x cut / lots before, with
  the level keeping the rest.

The sum goes into the sequence's realized money, as the tester books it. On the B57 path the MLPS P/L reads it beside the open
levels' profit and swap under Ledger_PositionJoin only (item 5 (d)); a switch-off SET keeps `e44c2533`'s reading, which always
counts it. With `--no-swap`, the mirror keeps `e44c2533`'s arithmetic (the cut's price move only) and takes no commission.

**The commission is never assumed.** With a receipt, a SET that can close lots before its sequence ends (`mid_sequence_closes`:
Mode_Lots_Prog=5, or a planned ladder level below zero) is refused without `--commission-per-lot` (exit 6, nothing written); it
is never taken as 0. A negative or non-finite value is an argument error, and so is `--commission-per-lot` with `--no-swap`.
`profile()` raises the same refusal as a ValueError. The result records the commission and the number of cuts. The
`--b57-starts-out` file records every cut: time, side, sequence start, level, lots before, cut, whole, price, profit, commission,
swap, realized after, and the sequence's P/L just after it at its price, as the tester books it (what the MLPS reads under
Ledger_PositionJoin).

**Checked against the tester.** T3, 12-02: B57 `65f12529`, terminal64 and metatester64 5.0.0.6230, demo, WS30 2026.10.12-11.14,
commission 0.35 per lot per side. The four passes are check 3's SETs (NBar and PriorDay, as built and reversed) on hawk base
`db36010a`'s ladder.
- The tester's rules, read from the deals of all four passes:
  - a partial close books money_round(carried x cut / lots before), and the position keeps the rest (7 of 7);
  - a whole close books all it carries (112 of 112);
  - a close with nothing carried books 0 (147 of 147);
  - every deal's commission is the rate x lots, to the cent (266 of 266 closing, 246 of 246 opening).
- **How far the pro-rata rule is shown** (Claude-Mac, GOAT-EA#374 review 3/4): it rests on those 7 partial closes, all on one
  symbol (WS30, these four passes), beside the 112 whole closes. No partial close on any other symbol, or in another account
  currency, has been checked against the tester. A row or a check that applies it elsewhere relies on WS30's 7.
- Regression 3 with the fix: 31, 15, 16 and 11 starts, all matched at tolerance 0. The fix moves no start on these four passes;
  the mirror before it matched them too.
- The fix against the tester:
  - each of the 68 cuts is a tester closing deal (same minute, side, lots and price);
  - each cut's profit, commission and swap equal that deal's (68 of 68 each);
  - the realized money after each cut is the sum of the sequence's closing deals so far (68 of 68);
  - the P/L after each cut equals the P/L derived from the tester's deals and the receipt alone (68 of 68).
  That last derivation is the closing deals so far, plus each open level's profit at the deal's price, plus the swap each open
  level carries: its later closing deals' swap, less the nights charged after the cut. The first run of that check read 41 of 68,
  because the checking tool counted levels opened after a cut as open at it. With that fixed: 68 of 68.

**Test.** `test_cumpartial_money.py` (12 tests) uses one sequence from those passes as its fixture
(`fixtures/ws30-20261026-cumpartial`). The fixture holds a slice of T3's WS30 export (M5 10-13..10-29, M1 10-20..10-29), the SET,
the receipt and the tester's deals of that sequence, each pinned by sha. On this slice the mirror gives the same start, cuts,
charges and exit as on the full window.

The sequence: a BUY started Friday 10-23 02:36. It cut 0.10 of a 0.12 level at 18:00, and its six levels carried the Friday x3
over the weekend. On Monday 10-26 17:14 it cut 0.08 of the 0.23 level, which carried -5.44. The tester booked -1.89 of that, and
the level kept -3.55 until the 10-28 23:01 stop. Every expected amount in the test is the tester's, or is derived from the
tester's deals and the receipt; none comes from the mirror.

The test asserts:
- the start, the stop and the three charges (-9.93 x3, -2.69, -2.69). They are all booked on the closing deals;
- each cut's profit, commission and swap, and the realized money after it;
- the -1.89 share and the -3.55 kept;
- the P/L after each cut;
- the ValueError without a commission;
- which SETs can close lots early;
- the command line: exit 6 without the commission; the cuts written with the tester's money; the argument errors.

Run against the pre-fix profilers, `2477d7d9` (#371) and `5c9fdaa3` (#373), ten of the twelve fail. The two that pass check the
fixture's pins and the sequence's start, stop and charges, which were right before the fix. Ten one-rule mutants of the fix are
all killed:
- the MLPS P/L without the cut money;
- the swap share not booked;
- the commission not booked;
- the share, the commission or the profit not rounded (three mutants);
- the share taken over the lots kept;
- the level keeping the unrounded pro-rata;
- the command line not requiring the commission;
- `--no-swap` accepting it.

## A profit currency other than the account's (`--profit-conversion per-time`; 2026-12-03, the mirror fix, item 1)

**Why.** The (b) check (Claude-Mac goatai#2943 7363668676 item 7; plan 7364597399, result 7365077993) ran nbar-m15 on GBPJPY and
USDCAD on T3, [2026-10-12, 2026-11-14), B57 `65f12529`, and failed on both. GOAT-EA#378's snapshot mode priced every deal, open
level and swap charge at the receipt's tick value. The tester converts each at its own moment's rate, and the EA sizes each
start at the tick value of the start tick, so the snapshot's GBPJPY start lot of 10-27 was not the tester's. Claude-Mac
7365102523 item 4 and 7365561752 item 2: convert per time; #378's snapshot is reworked here and never merged.

**The terminal's rule**, read live on T3 on 12-03 (Ops PC `research\b57-conv-check\rate-rule-1203`: USDCAD, USDJPY, GBPJPY, EURCHF,
USDCHF, EURGBP, EURAUD, 4 rounds each, every tick value equal to the quote below). A profitable amount is priced at the quote
that gives the smaller account amount, a losing amount at the other:
- through USDxxx (the account currency first; the symbol's own quote when it is the traded symbol, as USDCAD): profit at 1/ask,
  loss at 1/bid;
- through xxxUSD (the account currency second): profit at the bid, loss at the ask.

**What the mirror converts, and when.**
- The start lot: at the profit value of the start tick. The EA reads `SYMBOL_TRADE_TICK_VALUE` (b57:1034-1046) in the risk solver
  and in FindCumLoss (b57:1131, 2555).
- Each open level's POSITION_PROFIT in the MLPS P/L (b57:1952), each closing deal's DEAL_PROFIT (b57:1591) and each swap charge:
  by its own sign, at its own moment (`conv_money`). A swap charge is converted at the first check after the server midnight,
  where the mirror charges it.
- The conversion symbol's quote at a check: its bar with the same open time, at the same tick of its own 4-tick path. A minute
  without its own bar keeps its last close. It reads M1 when the run is on M1, else M5.

**Command line.** `--profit-conversion per-time` needs `--swap-receipt`, which supplies the currencies, the contract and the swap
points.
- **Conversion symbol.** A symbol whose base is not the account currency also needs `--conversion-symbol` (USDJPY for GBPJPY,
  GBPUSD for EURGBP). Its bars go in the same `--bars` and `--m1` folders.
- **Swap check.** With `--swap-check`, the tick value may differ between the two reads, because it moves with the rate; the
  difference is recorded. Every other field must still be equal.
- **Refusals (exit 7).** A conversion that cannot be set up is refused: a symbol that does not quote the two currencies, no
  bars, no M1 bars on an M1 run, or no bar at the first check.
- **Record.** The result and the `--b57-starts-out` file record the conversion (`profit_conversion`).
- **Without the flag**, a foreign profit currency is refused as before (exit 4).

**Without the flag nothing changes.** On 10 real cells, the file before item 1 (`f694d963`) and this one give byte-identical
stdout, exit code and `--b57-starts-out` file:
- EURUSD on two brkseq SETs, XAUUSD and NDX, with receipt, check and commission;
- GBPCAD refused by the check (exit 4), refused by the model (exit 4), and with `--no-swap`;
- USDJPY with `--no-swap`;
- hawk base `db36010a` on EURUSD with its one-term-off variants;
- USDCAD refused (exit 4).

**On the (b) cells.** The same bars, SET, receipt, check and commission as the frozen predictions, compared with the same tester
passes by `compare_convcheck.py` (`884f033e`). Item 1 alone does not make (b) pass. With items 2-5 (next section) both cells
match at tolerance 0.

| | snapshot (frozen) | per-time |
|---|---|---|
| USDCAD starts: mirror / EA / matched | 46 / 45 / 37 | 47 / 45 / 37 |
| USDCAD cuts | 13 of 17 placed; worst money gap 0.022% of Risk | 13 of 17 placed; every one equal to the cent |
| GBPJPY starts: mirror / EA / matched | 42 / 42 / 39 | 42 / 42 / 41 |
| GBPJPY cuts | mirror 19, tester 16, 15 placed; worst 0.058% of Risk | 16 and 16, all placed; 15 equal to the cent |

- **USDCAD's one new mirror-only start (10-16 17:33 SELL)** follows the BUY sequence's MLPS exit, which the tester logs at
  17:01:40 (P/L -504.54 against -500.00). That sequence holds item 4's add (tester 10-15 02:44, mirror 02:45), so its ladder
  differs from the tester's before the breach.
- **GBPJPY's one cut off by 0.10** (11-12 17:19, SELL level 1, 0.01 lot). The tester's 1.73 is 277 JPY (211.899 to 211.622) at
  USDJPY 159.95, the 17:19 quote. The snapshot gave 1.62 on the same cut and per-time gives 1.63. Both put the level's opening
  about 1.6 pips under the tester's 211.899 fill at 16:00:00. So the gap is the add's fill, not the conversion; it is traced
  with items 4-5.

**Test.** `test_profit_conversion.py` (25 tests with item 1; 26 with item 5's conversion quotes, next section):
- the refusal without the flag;
- the three quote cases (own, through USDxxx, through xxxUSD) and the 12-03 read;
- the sign split on open levels, closing deals and swap charges;
- the start lot at the start tick's profit value;
- the flag on a symbol whose profit currency is the account currency: only the record changes;
- the refusals (a cross without `--conversion-symbol`, wrong currencies, missing bars: exit 7);
- `swap_check`'s one moving field;
- the wiring, on the WS30 fixtures with a stand-in conversion that moves the profit and loss values apart;
- GBPJPY through USDJPY and USDCAD on its own quotes, on synthetic bars.

The 12-03 read is written into the test as the terminal's doubles (CI cannot read the Ops PC). Every expected value comes from
that read, from a run without a conversion, or from the bars; none is read off the code under test.

Against `f694d963`, 22 of the 25 fail. A mutation run plants 22 one-rule faults; all 22 are caught. Among them:
- profit and loss values swapped;
- each quote case on the wrong side;
- the swap converted at the wrong tick or always at the loss value;
- the start lot at the loss value or at the receipt's value;
- the open levels netted before converting.

With item 1, the five test files ran 87 tests, all passing; the count with items 2-5 is in the next section.

## The mirror fix, items 2-5 (2026-12-03): the tester's quotes, trails, modifies, start ATR and MLPS ledger

**Why.** Claude-Mac goatai#2943 7365561752 item 1 (the fix order: "All 10 tester runs must match at tolerance 0 before (b)
runs again") and 7370692163 item 3. The 10 runs are T3's two 12-03 checks of nbar-m15 (`fb4727f0`; [2026-10-12, 2026-11-14);
B57 `65f12529`; terminal64 and metatester64 5.0.0.6230):
- the ATR check: EURUSD, AUDUSD, GBPUSD, NZDUSD, XAUUSD, XAGUSD, NDX, SP500 (hold-up `H8d2a2e2843014cac`);
- the (b) check: GBPJPY and USDCAD (`H15014186935a48b9`).

Item 1 left both checks short of tolerance 0. Each remaining difference was traced, in the tester's journal and deals, to one of
the rules below.

**The rules.** Each is a function in `profiler_b57.py`, so its test reads the rule itself.
- **Item 2, the trail (`trail_stop`).** A trailing step sends NormalizeDouble(bid - Size_TSL, _Digits), clamped to
  NormalizeDouble(bid - MIN_SPLVL x _Point, _Digits) (main:2940/2948; a sell's from the ask, main:2970/2978; MIN_SPLVL taken as
  1 point). The stop is always a price of the symbol's digits. `e44c2533` kept the unrounded level, so a tick between the two
  levels stopped one and not the other.
- **Item 3, a refused modify (`modify_refused`).** UpdateLockTPSL rewrites every position's TP and SL (main:2886-2900). The broker
  refuses the request when either is on the wrong side of the market (stops level 0): a buy's TP under the bid or SL over it, a
  sell's TP over the ask or SL under it. The tester journals "failed modify ... [Invalid stops]". The positions keep their TP
  and SL until the next UpdateLockTPSL, which comes after an add, a harvest or an unwind (main:2330, 2444, 2662, 2733); no tick
  re-sends it. A start carries its own stops, so nothing is modified there.
- **Item 4, the ATR a grid start reads (`Checks.atr0`, `atr_for_start`).** GetSize's ATR_Buf[0] (main:10654-10683): the forming
  ATR_TF bar at shift 0. It is refreshed only on a call whose bid or ask differs from the last refresh's while neither sequence
  is active. In the tester the only such calls are the start's own (Add_Level, main:2605-2609), so a start reads the forming bar
  at its own tick, and a start made while the other side runs keeps the value of the last refresh. `e44c2533` read the closed
  bar (shift 1).
- **Item 5, the tester's quotes and the MLPS ledger.**
  - (a) **Zero spread (`tester_spread`).** A bar's spread field is the smallest real-tick spread of its minute, and 0 when one
    tick had ask = bid. The tester never quotes that 0: it carries the last non-zero field forward. On T3's two checks, every
    journal quote of the 10 assets agrees: 74 of 74 in zero-field minutes equal the last non-zero field before them, and 1,101
    of 1,101 in the other minutes equal their own field. Leading zeros, with nothing before them, stay 0.
  - (b) **The ask is rounded to the digits.** bid + spread x point is not always the double the tester quotes:
    1.12187 + 0.00002 = 1.1218899999999998, one ulp under a 1.12189 stop. EURUSD's 11-05 15:52:40 stop went unseen that way.
  - (c) **The tick path is rounded to the digits; the signals keep reading the stored bars**, as the EA's indicators do. Of T3's
    12-03 M1 prices, 13% of GBPUSD's, 12% of USDCAD's and 3% of EURUSD's are not the double of their 5-digit value. GBPUSD's M1
    low at 10-20 17:31 reads 1.3403800000000001, and the tester hit a 1.34038 stop on it at 17:31:40. Under `--profit-conversion
    per-time`, the conversion symbol's quotes are rounded the same way and take the tester's spread.
  - (d) **The MLPS ledger (`mlps_counts_closes`).** The MLPS hard close counts a close made before the sequence ends (a CumPartial
    partial close or an unwind) only under Ledger_PositionJoin (Ledger_Mode=1). Under Ledger_Legacy, the default and an omitted
    input's value (defs:842-845), it reads the open positions' POSITION_PROFIT + POSITION_SWAP alone (main:1941-1955). The
    reason: closeLots closes from a fresh CTrade with magic 0 (main:3012-3013, 3059), and AccumulateSequenceDealPL books MAGIC1's
    deals only (main:1599). On T3's two checks, every MLPS breach with its deals (8 of 8) printed the profit + swap of the
    positions it closed and nothing else. 4 of them followed cuts in the same sequence (XAUUSD 10-14 and 11-11, XAGUSD 11-12,
    NDX 11-05). The cut log still books each cut as the tester does (section **Closes before a sequence ends**, corrected).

**Gating.** Every rule runs on the B57 path only: `tester_exact(p)` is `b57_seq_on(p)` (GoatBrkSeqOn). A switch-off SET runs
`e44c2533`'s statements and stays byte-equal to it (`SwitchOffIsE44c2533`). Each engine test below also runs the switch-off SET
beside `e44c2533` and asserts the two agree.

**Result: the 10 runs at tolerance 0** (Ops PC `research\b57-conv-check\bench-final-a5bbc28f`). The profiler is `a5bbc28f`.
The bars, SET, receipts and commissions are the 12-03 predictions'. The comparison is with the same tester passes, through
`compare_convcheck.py` (`884f033e`) and the harness (`f55a5f39`):

| Asset | Starts: mirror / EA / matched | Cuts placed at the tester's price |
|---|---|---|
| EURUSD | 48 / 48 / 48 | 19 of 19 |
| AUDUSD | 46 / 46 / 46 | 23 of 23 |
| GBPUSD | 57 / 57 / 57 | 17 of 17 |
| NZDUSD | 46 / 46 / 46 | 18 of 18 |
| XAUUSD | 60 / 60 / 60 | 10 of 10 |
| XAGUSD | 64 / 64 / 64 | 7 of 7 |
| NDX | 59 / 59 / 59 | 7 of 7 |
| SP500 | 42 / 42 / 42 | 13 of 13 |
| GBPJPY | 42 / 42 / 42 | 16 of 16 |
| USDCAD | 45 / 45 / 45 | 17 of 17 |

All 10 PASS:
- 509 of 509 starts, with no mirror-only or EA-only start and no close or level that differs;
- 147 of 147 cuts.

**What the 10 runs exercise.** One SET, nbar-m15 (`fb4727f0`), on 10 assets:
- NBar on M15 (20 bars), the grid engine, CumPartial (Partial_Profit_Factor 20);
- a RiskperSeq start lot (Risk 500) with the MLPS hard close, under Ledger_Legacy;
- ATR-sized grid, lock and trail (ATR on M5);
- per-time conversion on GBPJPY (through USDJPY) and USDCAD.

Regression 3 adds NBar and PriorDay, as built and reversed, with pip sizes (grid 10, lock 30, trail 5) and Cum and CumPartial
ladders, on WS30, also under Ledger_Legacy. No tester run exercises PriorDay on the 10 assets, or Ledger_PositionJoin.

**The money that still differs is commission only.**
- AUDUSD: 0.01 on 8 of its 23 cuts.
- XAGUSD: 0.01 or 0.02 on 6 of its 7 cuts (worst 0.004% of Risk 500).

The bench passes one commission per lot per side for each asset (`--commission-per-lot`), while Darwinex charges FX and metals
on notional, which moves with the price from deal to deal. It changes no start, cut or exit in the 10 runs, and it is not
modelled here.

**Regression 3 on `a5bbc28f`** (Ops PC `research\b57-conv-check\regression3-a5bbc28f`). Items 2-5 apply on the B57 path, so every
check-3 SET goes through them.
- The four first-EX5 check 3 passes match 32, 23, 17 and 13 starts at tolerance 0 (85 of 85).
- T3's four CumPartial passes through `check_cut_money2.py` (`2a923cd4`): 31, 15, 16 and 11 starts (73 of 73), and 68 of 68
  cuts. Each cut's profit, commission and swap, the realized money after it and the P/L after it are equal.

**Test.** `test_tester_exact.py` (14 tests, synthetic bars) tests each rule twice:
- The rule's function, on the cases T3's checks showed:
  - the trail: rounding on 5 and 3 digits, the one-point clamp, and 2,000 random quotes that always give a price of the digits;
  - the modify: both sides of the market for a buy and a sell;
  - the zero spread: the carry-forward, including leading zeros;
  - the ledger reading.
- The engine, on a path where that rule alone decides how the first sequence ends. `e44c2533` and the switch-off SET end the
  other way:
  - **trail:** TSL 2.44 pips trails to 1.10156 (1.101556 rounded), and the close at 1.10156 stops the B57 path at 11:02;
    `e44c2533` stops at 11:03;
  - **modify:** a CumPartial cut moves the TP under the bid, the modify is refused, and the positions keep the old TP (taken at
    11:30); `e44c2533` takes the new TP at 11:21;
  - **zero spread at the start minute:** the B57 path opens at 1.10105 and stops at 11:03; `e44c2533` opens at 1.10100 and takes
    TP 1.10200;
  - **ask:** a SELL's TP is 1.09798, and bid 1.09793 + 5 points is 1.0979800000000002; the B57 path takes the TP, `e44c2533`
    stops;
  - **tick path:** a stored high of 1.1020499999999998 takes TP 1.10205 on the B57 path; stored as 1.10205, both take it;
  - **MLPS:** a CumPartial cut books -0.20 and Risk is 30; Legacy closes at 11:51, while PositionJoin and `e44c2533` close at
    11:40 (open -29.88, with the cut -30.08).

Item 4 is tested in `test_profiler_b57.py` (`test_refused_order_records_nothing`, `test_atr_buf_refreshes_only_on_a_new_quote`).
Item 5 on the conversion quotes is tested in `test_profit_conversion.py` (`test_bind_on_the_b57_path_quotes_as_the_tester`).

**Mutation check** (Ops PC `research\b57-conv-check\tools\mutate_tester_exact.py`, run on `a5bbc28f`). Six one-rule mutants each
remove one rule from the engine:
- the trail unrounded;
- the modify never refused;
- the zero spread quoted;
- the ask unrounded;
- the ticks unrounded;
- the MLPS always booked.

Each is killed by its own engine test and by no other.

**All six test files: 104 tests pass** (`test_profiler_b57.py` 25, `test_check3_harness.py` 11, `test_swap_mlps.py` 16,
`test_cumpartial_money.py` 12, `test_profit_conversion.py` 26, `test_tester_exact.py` 14).

## Event order at a broker close (2026-12-03, Claude-Mac goatai#2943 7375742815 ruling 2)

**Why.** (b) again (T3, 12-03; the frozen nbar-m15 SET `fb4727f0` on 15 more assets, [2026-10-12, 2026-11-14)) was compared
with the predictions made on `689e0de3`, the profiler of GOAT-EA#379's head. GBPCAD differed on 2026-10-26. The SELL sequence's
trailed stop was hit on 11:09's first tick (journal 11:09:00 "Sell Sequence Ended (Trade(s) closed)"). The tester started the
next SELL at 11:10:00; the mirror started it at 11:09. Its next start then followed at 12:02, while the tester's came at 12:54.

**The EA's order.** A broker stop or target fills on a tick. The EA ends that sequence only in OnTradeTransaction
(b57:7453-7463), and the tester runs OnTradeTransaction after the tick's OnTick. So the tick's trigger (OnTick b57:8422 ->
SignalEntryTrigger b57:9220) still reads the sequence as Active and Traded:
- its own side does not start on that tick (`!Seq.Active`);
- with `Allow_Opposite_Seq=false`, the other side does not either (`Allow_Opposite_Seq || !Seq_other.Traded`);
- a start of the other side on that tick (`Allow_Opposite_Seq=true`) reads GetSize's ATR_Buf without a refresh, because a side
  is still active for GetSize there (main:10654-10683; item 4).

The held start comes at the next check. A close on a later tick of a bar changes nothing: on an M1 base the next check is the
next bar's first tick, after the close in either order.

**The mirror.** Step 1 (broker stops and targets) marks the side it closed on this tick (`bclosed`). Step 4b's sequence path
treats that side as active for this tick's trigger, for its own test and for the other side's, and logs each start it holds.
`atr_for_start` treats it as active too. Like items 2-5, the rule runs on the B57 path only (`tester_exact`), so a switch-off SET
keeps `e44c2533`'s statements. A held start is reported:
- in the starts file as `held_starts` (time in the starts' format, tick, side), present only when one was held;
- in the report as `b57_start_path.held_by_broker_close`.

**Result.** The fix is `879448b3`. The 15 (b)-again predictions were remade on it with their frozen argv. 14 are byte-identical
to the frozen ones, so their (b)-again verdicts stand. GBPCAD changed: 46 starts, 1 of them held (11:09 SELL, tick 0). The harness
on (b) again's pass 8 gives PASS: mirror 46, EA 46, matched 46, mirror-only 0, EA-only 0.

The two proofs above are unchanged on `879448b3` (Ops PC `research\b57-conv-check\bench-eo-879448b3` and `regression3-879448b3`):
- the 10 runs at tolerance 0: 10 PASS, 509 of 509 starts and 147 of 147 cuts;
- regression 3: the four first-EX5 check 3 passes, 85 of 85 starts; T3's four CumPartial passes, 73 starts and 68 of 68 cuts.

**Test.** `test_event_order.py` (8 tests) uses the case itself as its fixture (`fixtures/gbpcad-20261026-event-order`,
MANIFEST.json). The fixture is a slice of T3's export `bars-t3-bagain-20261203`: GBPCAD and its conversion symbol USDCAD, M5 from
10-19 and M1 from 10-23, to 10-27. It also holds the SET, the rows' swap receipt and T3's live read it is checked against, and
the tester's own EA lines of that pass on 10-26. The run is the predictions' argv on [2026-10-26, 2026-10-27).
- **Trace:** the mirror's 10-26 starts are the tester's evidence lines (08:30, 11:10, 12:54 SELL; trigger bar, close and level),
  through `check3_harness.compare` at tolerance 0. 11:09 is held, and no start is made there.
- **Negative case:** the 12:53:40 close is inside its bar, and the next start is at the next check, 12:54, with nothing held.
- **Synthetic cases** (NBar H1, Wed 2026-08-05). A BUY started at 11:00 takes its profit at 12:00, when a new trigger bar is up:
  - on the bar's first tick (a gap open), the BUY start is held to 12:01;
  - on a later tick of the bar, nothing is held and every copy starts at 12:01;
  - with `Allow_Opposite_Seq=false`, a SELL due at 12:00 is held to 12:01;
  - with `Allow_Opposite_Seq=true` and an ATR-sized grid, the SELL starts at 12:00 on the ATR value the BUY's 11:00 start read.
    When the BUY's profit came inside the 11:59 bar instead, the SELL's start refreshes it.

  `e44c2533` and the switch-off SET start on the close's own tick.

With `B57_MIRROR_UNDER_TEST` set to the parent copy `689e0de3`, 6 of the 8 fail:
- the trace test: mirror-only 11:09 and 12:02, EA-only 11:10 and 12:54;
- the held start: none;
- the 12:54 negative case, because the parent's 11:09 start leads to a 12:02 start instead;
- the three synthetic first-tick cases: the same-side start at 12:00, the other side's at 12:00, and the ATR refreshed at 12:00.

The two that pass are the fixture's pins and the later-tick case, where the rule changes nothing.

**All seven test files: 112 tests pass** (the six above, 104, and `test_event_order.py` 8).

## A valid zero ATR at a start: a named refusal (2026-12-03, GOAT-EA#379 Codex P2 4782684074, Claude-Mac goatai#2943 7377833207)

**Why.** Item 4 made a grid start read the forming ATR_TF bar (GetSize's `ATR_Buf[0]` at shift 0, b57:10678-10680). With
ATR_Period=1 and no gap, the forming bar's true range at its first tick is 0, so the start reads a valid zero. The mirror up to
`879448b3` took that zero for an unavailable ATR: it skipped the start and tried again at the next check. The EA does not
refuse it. GetSize answers `GOAT_ATR_UNAVAILABLE` (EMPTY_VALUE) only for an empty `ATR_Buf` (b57:10684), and SizesUnavailable
(b57:1667-1675) refuses only that value, so the start goes ahead with every ATR-sized size at zero. With `Mode_Lots=2`,
FindCumLoss (b57:2551-2568) is then 0 at every lot, and SolveStartLotsByRisk (b57:1285-1331) keeps the first lot it tries, from
the middle of its range. The mirror's solver would take the minimum lot.

**The rule.** The mirror does not model a start on zero ATR-sized sizes, so it does not guess one. On the B57 path:
- a start that reads a valid zero ATR refuses the run (`ZeroAtrStartRefused`). The reason names the start's time, side and
  tick. The command line prints `REFUSED (zero ATR start): ...`, exits 8 and writes no starts file;
- an unavailable ATR (none read yet, NaN) stays a skipped start, as SizesUnavailable does. The attempt records nothing, and
  the bar stays eligible;
- a pip-only start reads no ATR (b57:10631-10642), so it is never refused for one.

A switch-off SET keeps `e44c2533`'s statements: it skips a zero ATR, as before.

**Reach.** A zero needs ATR_Period=1, or flat bars over a whole period. ATR_Period is 600 in every SET and seed plan of the
B57 rows (738 entries, never optimised). No prediction or check so far is affected.

**Tests.**
- `test_zero_atr.py` (7 tests):
  - the refusal names 10:20, BUY and tick 0;
  - the same bars with a 10:22 move still refuse at 10:20, the first zero read, where the old mirror started at 10:23;
  - the run with the variants refuses too;
  - the command line exits 8 and writes nothing;
  - negatives: the switch-off SET equals `e44c2533` and starts at 10:25; pip sizes start at 10:20; ATR_Period=600 starts at
    10:20 on a positive ATR.
- `test_profiler_b57.py`, two tests rewritten, since a zero now refuses the run:
  - "a refused attempt records nothing" now uses an unavailable ATR: NaN at the 10:20-10:22 attempts, injected at
    `Checks.atr0`, because synthetic bars always hold the forming bar's history. The result is unchanged: 3 skipped attempts,
    then a start at 10:23 on the same trigger bar.
  - "ATR_Buf refreshes only on a new quote" now reads its attempts through a zero start lot (Lots=0.001), with ATR_Period=3 so
    that every read is a valid positive ATR:
    - 10:20 refreshes;
    - 10:21-10:24 keep the value at the same quote;
    - 10:25's new quote refreshes;
    - 10:26-10:29 keep that value.

**Result.** The fix is `598e6ae3`. On it:
- **all eight test files pass: 119 tests** (the seven above, 112, and `test_zero_atr.py` 7);
- with `B57_MIRROR_UNDER_TEST` set to the parent copy `879448b3`, `test_zero_atr.py` fails 4 of its 7: the three refusal tests
  and the command line. Its three negatives pass, and so do all 25 tests of `test_profiler_b57.py`, the two rewritten ones
  included;
- the two proofs are unchanged (Ops PC `research\b57-conv-check\bench-za-598e6ae3` and `regression3-598e6ae3`):
  - the 10 runs at tolerance 0: 10 PASS, 509 of 509 starts and 147 of 147 cuts;
  - regression 3: the four first-EX5 check 3 passes, 85 of 85 starts; T3's four CumPartial passes, 73 starts and 68 of 68
    cuts.

## Unit tests and mutation check

`test_profiler_b57.py` (25 tests, synthetic bars from `synth.py`; times are server time on Wed 2026-08-05 unless named):
- **single trail/partial flag** (what could not be mirrored, item 10): the D1-hunt fixture `08-dipper` (trail and partial set)
  is flagged with its three inputs and marked `count_bound: "lower"`, or `"neither"` with MACD on as well; `11-dipper-plain`,
  the same single SET with plain exits (no trail, partial or break-even; the TP at 2R), has no flag and no mark;
- **stale break:** NBar H1; the 11:00 start takes profit at 11:01. The mirror's starts are 11:00 (bar 10:00) and 12:00 (the next
  break bar, 11:00); `e44c2533` restarts at 11:02 on the stale break;
- **PriorDay with the latch:** two up-crosses and two down-crosses of Tuesday's range on Wednesday, one up-cross on Thursday:
  latch on gives BUY 10:15, SELL 12:15, BUY Thu 10:15 (one per direction per D); latch off gives all five; random walks
  (3 weeks, both `Reverse_Seq`) never show two starts per (signal, D);
- **NBar once per trigger bar per direction:** `Reverse_Seq` keys by the signal (the up break's faded SELL is not restarted, the
  down break then starts a BUY); a start blocked by `Allow_Opposite_Seq=false` records nothing and starts later on the same bar;
  an unavailable ATR (`SizesUnavailable`, NaN at three attempts) records nothing and the same bar starts at 10:23; with no new
  quote the start ATR is not refreshed (10:20 and 10:25 refresh, the other eight attempts keep the value; item 4; a valid zero
  ATR refuses the run instead, `test_zero_atr.py`); random walks (M5 and M15 triggers, both
  `Reverse_Seq`, long-only, M1 and M5 bases) never show two starts per (signal, trigger bar), and never one inside its bar;
- **ATR:** with every size in pips the buffer still reads ATR (a 1-point break inside a 1-ATR buffer does not start); a pip-only
  start is not refused when ATR reads 0 (`e44c2533` waits to 10:25); an ATR of exactly 0 at the trigger bar's close reads no break;
- **OnInit refusals** (8 cases, the EA's alert text) and the refused "BRK off" variant;
- **switch off is `e44c2533`:** the full output (funnel, entries, starts, exits, one-term-off variants) is identical on grid BRK
  SETs with the switch absent or false, single-engine BRK SETs (kestrel/harrier shape), non-BRK SETs, the M5 base and the
  installed Hawk Trend Breakout on the real EURUSD bars.

`mutation_check.py` bends one rule at a time in a temporary copy: **9 of 9 non-equivalent mutants are killed**
(`regression\mutation-check-r2.json`): bar skip removed; bar recorded under the position side; latch not called on the grid;
latch keyed by the position side; a start recorded on a refused order; the ATR > 0 rule dropped; the switch read as always on;
the delay refusal dropped; the pip-only refusal kept. One mutant is equivalent and survives by construction: keying the whole
bar key by the position side, because with `Reverse_Seq` fixed per SET the position is a one-to-one function of the signal on
the grid (`Random_Direction`, which breaks that, is single-only). The first run (`mutation-check.json`) had two survivors; it
led to `test_pip_only_start_never_refused_for_atr` and to the record-only mutant.

## Interpreter

The brief's `C:\GOAT\python313-3.13.16\python.exe` has no numpy, so it cannot import the profiler. Every run here used the suite
Python `...\goat-suite\python\python.exe` (3.13.15, numpy 2.2.6) with `-I -B`, at Idle priority, the working folder being the
session scratchpad. The rows on record were written with 3.12.14 and numpy 2.3.5; they reproduce exactly (regression 2 and the
rows-on-record check), so nothing here depends on the numpy version.

## Files

- `profiler.py`: the pinned `e44c2533` profiler, byte-identical to the Ops PC's copy (sha256 checked in `synth.py`).
- `profiler_b57.py`: the B57 mirror, `e44c2533` extended with the B57 start path and the rules above.
- `check3_harness.py`: compares a mirror starts file with a tester journal's evidence lines (regression 3 and the checks since).
- `synth.py`: synthetic bars and SETs for the unit tests.
- Tests, each runnable on its own with `python -I -B <file>` (CI runs every `test_*.py` here):
  - `test_profiler_b57.py`: the start path on synthetic bars;
  - `test_check3_harness.py`: the harness on synthetic journals;
  - `test_swap_mlps.py`: swap in the MLPS P/L, on its case (`fixtures/ws30-20261104-swap`);
  - `test_cumpartial_money.py`: closes before a sequence ends, on its case (`fixtures/ws30-20261026-cumpartial`);
  - `test_profit_conversion.py`: per-time profit conversion (item 1);
  - `test_tester_exact.py`: items 2, 3 and 5 on synthetic bars;
  - `test_event_order.py`: the event order at a broker close, on its case (`fixtures/gbpcad-20261026-event-order`);
  - `test_zero_atr.py`: a valid zero ATR at a start, a named refusal.
- `fixtures/`: one folder per case. Each has a `MANIFEST.json` with its source and pins. Nothing in this folder is normalised
  (`.gitattributes`: `scripts/b57-mirror/** -text`).

The mutation tools and their records stay on the Ops PC: `mutation_check.py` and `regression\mutation-check-r2.json` under
`research\brk-start-seq\profiler-b57`, and `mutate_tester_exact.py` under `research\b57-conv-check\tools`.
