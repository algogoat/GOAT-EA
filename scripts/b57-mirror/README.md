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
   Commission is counted where the EA's MLPS P/L counts it, on a close before the sequence ends; see **Closes before a sequence
   ends**.)
9. **Volume limits.** Lots are normalised as `NormalizedLots` does (main:944-958) and a RiskperSeq start lot is solved as
   `SolveStartLotsByRisk` does (main:1285-1331), on a fixed grid: step 0.01, minimum 0.01, no maximum, for every symbol. The EA
   reads the symbol's `SYMBOL_VOLUME_STEP`, `_MIN` and `_MAX` (main:946-948, 1288-1290). On Darwinex-Demo the volume of every
   deal in the 12-02 B57 Banker hold-ups is a whole multiple of 0.01 (103,069 deals on 23 symbols); a symbol with a coarser
   step or a higher minimum would get other lots here than in the tester. The `NOT_IMPLEMENTED` entry for lots
   said, until GOAT-EA#374's review, that lots were in units of the start lot with no RiskperSeq solver; the solver was already
   here (`e44c2533`'s note, `profiler.py:40`, is stale the same way and stays as pinned).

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

**Not modelled.** Ledger_Mode PositionJoin (opening commission and DEAL_FEE). With Ledger_Mode=0 (every catalog SET) the EA
counts no commission on open levels. A close before the sequence ends is modelled since 12-02 (next section).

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

**Why.** With Ledger_Mode=0 the EA adds every closing deal's profit + commission + swap to its sequence's realized P/L
(main:1589-1605). The MLPS hard close compares that plus the open levels' profit and swap with Risk (main:1941-1955). Before a
sequence ends, lots close only on a CumPartial (Mode_Lots_Prog=5) retrace partial close or an unwind (a next lot below zero,
main:2646-2668, 3004-3079). On such a cut the mirror counted the price move only: it left out the commission, and the cut level's
swap was dropped. Hawk base `db36010a` is CumPartial (Partial_Profit_Factor 20), and so is every brk-start-seq template built on
it. Until this fix, no such SET could go through regression 3.

**What is counted** (with a swap receipt). Each cut is a closing deal, booked the way the tester books it, to the cent:
- profit: the lots cut x the price move x the contract value;
- commission: the rate x the lots cut (`--commission-per-lot`, money per lot per side);
- swap: everything the level carries if the whole level closes; otherwise the pro-rata share, carried x cut / lots before, with
  the level keeping the rest.

The sum goes into the sequence's realized P/L. The MLPS P/L reads it beside the open levels' profit and swap. With `--no-swap`,
the mirror keeps `e44c2533`'s arithmetic (the cut's price move only) and takes no commission.

**The commission is never assumed.** With a receipt, a SET that can close lots before its sequence ends (`mid_sequence_closes`:
Mode_Lots_Prog=5, or a planned ladder level below zero) is refused without `--commission-per-lot` (exit 6, nothing written); it
is never taken as 0. A negative or non-finite value is an argument error, and so is `--commission-per-lot` with `--no-swap`.
`profile()` raises the same refusal as a ValueError. The result records the commission and the number of cuts. The
`--b57-starts-out` file records every cut: time, side, sequence start, level, lots before, cut, whole, price, profit, commission,
swap, realized after, and the sequence's P/L just after it at its price (what the MLPS reads).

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
passes by `compare_convcheck.py` (`884f033e`). Item 1 alone does not make (b) pass; items 2-5 are open.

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

**Test.** `test_profit_conversion.py` (25 tests):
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

All five test files: 87 tests pass.

## Unit tests and mutation check

`test_profiler_b57.py` (23 tests, synthetic bars from `synth.py`; times are server time on Wed 2026-08-05 unless named):
- **stale break:** NBar H1; the 11:00 start takes profit at 11:01. The mirror's starts are 11:00 (bar 10:00) and 12:00 (the next
  break bar, 11:00); `e44c2533` restarts at 11:02 on the stale break;
- **PriorDay with the latch:** two up-crosses and two down-crosses of Tuesday's range on Wednesday, one up-cross on Thursday:
  latch on gives BUY 10:15, SELL 12:15, BUY Thu 10:15 (one per direction per D); latch off gives all five; random walks
  (3 weeks, both `Reverse_Seq`) never show two starts per (signal, D);
- **NBar once per trigger bar per direction:** `Reverse_Seq` keys by the signal (the up break's faded SELL is not restarted, the
  down break then starts a BUY); a start blocked by `Allow_Opposite_Seq=false` records nothing and starts later on the same bar;
  a `SizesUnavailable` refusal records nothing and the same bar starts at 10:25; random walks (M5 and M15 triggers, both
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

FILLED_IN_BELOW
