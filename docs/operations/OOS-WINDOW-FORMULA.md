# OOS window formula: every research date from O and the export Friday

Decided by Vince on 2026-10-05 (goatai#1885, comment 6004797676; the demo rule was corrected the
same day in comment 6004826858). It replaces "whatever gap the export happens to leave".
Code: `controller/studio_oos_windows.py` (rule `goat-oos-windows-v1`, evaluation
`goat-oos-window-rule-v1`). Tests: `controller/test_studio_oos_windows.py` and the mutation check
`scripts/test_oos_windows_controller_mutations.py`.

Revised by Vince on 2026-10-11 ("YES LOCK IT IN", goatai#2350 6106946678; Claude-Mac's review
6106961195, ruled a beta.38 must-fix in 6162820519 as `P-beta38-oos-formula-boos-third`): BOOS is
**1/3 O (= FWD)**, not 1/2 O, and it is a **lenient "not broken" gate**. Every window record now
stamps `oosFormula: "boos-1/3"`; see "Stamped windows keep their formula" below.

Revised on 2026-11-11 (Claude-Mac, goatai#2750 comments 6787022949 and 6788392334): **rule version
2** of the pass rule. The BOOS loss leg applies only for an **O of 12 months or more** (52 weeks);
it is off at 3 and 6 months. The in-sample drawdown both windows are compared with is SAMPLE +
FWD's, not SAMPLE's alone. Every `oos_rule` names its `ruleVersion`; see "The pass rule" and "Rule
versions" below.

## The windows

O is the optimization period: SAMPLE + FWD. From oldest to newest:

| Window | Length | Role |
|---|---|---|
| BOOS | 1/3 O (= FWD), immediately before SAMPLE | lenient "not broken" gate only |
| SAMPLE | 2/3 O | the optimizer fits here |
| FWD | 1/3 O | ranks and picks passes |
| FOOS | 1/4 O, ending at the export Friday | held out: pass/fail only, **never used for ranking** |

Optimization end = export Friday − FOOS. The controller computes every date from O and the export
Friday; nobody types FromDate, ForwardDate, ToDate or BackOOSDate by hand for a formula plan.

## Units, rounding and day alignment

- **O is counted in whole trading weeks.** A plan gives `optimization_months` or
  `optimization_weeks`. A month is exactly 13/3 weeks (52 weeks a year), rounded half up, so 3, 6,
  12 and 24 months are exactly 13, 26, 52 and 104 weeks (1 month = 4 weeks, 2 = 9, 18 = 78).
  Weeks make leap years and month lengths irrelevant and keep every window a whole number of
  trading weeks, comparable with the weekly evidence files.
- **Rounding.** BOOS, FWD and FOOS, the windows that judge, are rounded **up**, so none is ever
  shorter than its exact share of O. SAMPLE = O − FWD absorbs the rounding, so SAMPLE + FWD = O
  exactly.
- **Day alignment** follows `studio_evidence_end` (goat-closed-week-v1). Broker server days; a
  week ends at the Friday close (server Saturday 00:00). Every window runs Saturday through
  Friday inclusive, and every MT5 boundary is a Saturday: `FromDate` is inclusive and `ToDate`
  is exclusive, so `ToDate` = the Saturday after the optimization end, just like
  `tester_to_date` = evidence end + 1 day.
- **The export Friday** defaults to AUTO = the latest fully closed Friday, resolved exactly as
  `evidence-end` resolves it (before the Friday close it is still last Friday). An explicit value
  must be a closed Friday; any other day is refused, never moved.

| O (months) | O (weeks) | BOOS | SAMPLE | FWD | FOOS |
|---|---|---|---|---|---|
| 3 | 13 | 5 | 8 | 5 | 4 |
| 6 | 26 | 9 | 17 | 9 | 7 |
| 12 | 52 | 18 | 34 | 18 | 13 |
| 24 | 104 | 35 | 69 | 35 | 26 |

## Worked example: O = 12 months, export Friday 2026-10-02

O = 52 weeks: BOOS 18, SAMPLE 34, FWD 18, FOOS 13 weeks.

| Window | First day | Last day (inclusive) |
|---|---|---|
| BOOS | Sat 2025-03-01 | Fri 2025-07-04 |
| SAMPLE | Sat 2025-07-05 | Fri 2026-02-27 |
| FWD | Sat 2026-02-28 | Fri 2026-07-03 |
| FOOS (held out) | Sat 2026-07-04 | Fri 2026-10-02 |

- Optimization end: Fri 2026-07-03.
- Tester: `FromDate=2025.07.05`, `ForwardMode=4`, `ForwardDate=2026.02.28`, `ToDate=2026.07.04`.
- Export: `BackOOSDate=2025.03.01`, `IncludeBackOOS=1`, `EvidenceEnd=2026.07.04`.
- FOOS replay: OOS catch-up with `evidence_end` 2026-10-02.
- Seed hunts with the same O read SAMPLE only: `FromDate=2025.07.05`, `ToDate=2026.02.28`, `ForwardMode=0`.

The table above is pinned in `test_studio_oos_windows.py`; so are O = 3, 6 and 24 months and
a FOOS that spans the 2024-02-29 leap day. A test also pins BOOS = FWD for every O from 2 to 520
weeks, so the fraction cannot drift back to 1/2.

### Stamped windows keep their formula

Before the 2026-10-11 lock reached the controller, BOOS was 1/2 O (3 months: 7 weeks; 6: 13;
12: 26; 24: 52). Plans, prepared batches, runs and catch-ups from that time keep those windows:

- Every record (`native_batch.oos_windows`, the seed manifest's `oos_windows`, `batch-status`)
  stamps `oosFormula`: `boos-1/3` from now on. A record without the key was stamped under 1/2 O
  and reads `boos-1/2`.
- Preparation and activation (`verify_native`) re-derive a record from its own O, export Friday
  **and stamped formula**, never the current one, then check the native and export BOOS dates
  against that record. A 1/2 O batch keeps validating; a 1/3 O record cannot pass as a 1/2 O one.
- `batch-resume` successors keep their source's formula (`oos_windows.oosFormula` in the
  successor plan), so a 1/2 O batch resumes with its own 1/2 O dates. New plans leave
  `oosFormula` out.
- Catch-up judging recognises an export's formula from its dates, because the export and its
  run folder carry only dates. A 1/2 O export is measured on its own 1/2 O windows, but its BOOS
  is judged with the same **lenient** bar as every BOOS (Claude-Mac, goatai#2350 6165051704: the
  window length follows the stamp, the bar is the locked rule). Where both formulas give the same
  dates (O = 2 or 4 weeks, where 1/2 O and 1/3 O round up to the same BOOS), `boos-1/2` is stamped
  unless the caller passes the stamped formula (`judge_retest(..., oos_formula=...)`); the windows
  and the bar are the same either way. `oos_rule` stamps `oosFormula` (which windows) and
  `boosGate: "lenient_p10"`. The SAMPLE, FWD and FOOS dates are identical under both formulas;
  only BOOS differs.

## How FOOS is held out with the EA's existing inputs (no EA change)

The EA's export search ranks and trims sets on metrics measured over the **whole export test**,
from `BackOOSDate` to the export end (`StartExporter`: the MinSR/MinARF pass test and
`SortAndTrimExports`). If the export ran to the export Friday, FOOS would be part of that ranking.
So a formula batch uses only existing inputs:

1. The optimization is `FromDate`..`ToDate` with `ForwardMode=4`/`ForwardDate` (SAMPLE + FWD).
2. The export includes BOOS (`IncludeBackOOS=1`, `BackOOSDate`) and stops at the optimization end:
   `EvidenceEnd` = `ToDate`, the earliest end the EA accepts (it refuses an EvidenceEnd before the
   optimization window end). That day is the Saturday after the last optimization Friday, with no
   FX trading, so no FOOS trading day reaches the export or its ranking.
3. FOOS is judged afterwards by the controller-side held-out replay that already exists, **OOS
   catch-up**: one non-optimized pass of the frozen exported values from the export's start to
   the export Friday, judged only on the days after the export's end. Each catch-up verdict now
   carries `oos_rule` (below).

Only EA builds whose monitor reports `goat-evidence-end-v1` (FU35+) can stop exports there, so
`prepare-batch` refuses a formula plan on older builds instead of letting FOOS leak. Activation
and preparation re-derive every date from the recorded O and export Friday and refuse any
difference, including an export end that reaches FOOS. The record also carries a
`heldout_lock` window (`start` = FOOS first day, `end` = export Friday + 1, `revealableAfter` =
export Friday) in the shape the desktop's held-out lock registry uses; the controller never
writes that registry.

### Known limits of v1 (accepted by Claude-Mac, goatai#1885 comment 6007861974)

**BOOS is only partly out of sample (`boosContaminatedBy: "ea_trim"`).** The batch export includes
BOOS (`IncludeBackOOS=1`), and the current EA measures each export's SR and ARF, applies the
MinSR/MinARF pass test and runs `SortAndTrimExports` over the whole export test, BOOS start through
the optimization end. So BOOS partly selects which passes the EA keeps: a real leak, accepted for
v1. Every `oos_rule` the controller writes carries `boosContaminatedBy: "ea_trim"` (also on
`not_applicable` and `no_data` results), so the desktop and the house manifest can show
**"BOOS: partial"**. A BOOS pass is weaker evidence than a FOOS pass: **v1 house portfolios rest
mainly on FOOS**, which never reaches any ranking. The planned fix (the next EA bundle measures
export SR/ARF and the trim on SAMPLE + FWD only) is Claude-Mac's to admit; when it ships, exports
from that EA will carry no stamp (`boosContaminatedBy: null`).

**Saturday-trading symbols (crypto): one FOOS day sits inside the export.** The EA refuses an
EvidenceEnd before the optimization window end, so the export ends on the first FOOS day, a
Saturday. FX, metals and index CFDs do not trade then; for a symbol that does, that is one day of
FOOS's 4 or more weeks (13 weeks at O = 12 months), judged in FOOS as usual. Accepted.
## The pass rule (`judge`, `goat-oos-window-rule-v1`): the source of truth

Claude-Mac ruled (goatai#1885 comment 6005864453) that this controller evaluator is the source of
truth. The desktop sift (goatai#2274) uses the same constants, result names and definitions, and
the shared fixture `controller/fixtures/oos-holdout-gate-cases.json` pins both to identical
results (see "Shared fixture" below).

For each OOS window (BOOS and FOOS):

1. **At least 30 trades.** Fewer is `not_eligible_yet`: too few to judge either way, never a
   failure. A window is **never shortened** to reach the floor, and a window under the floor is
   never judged on PF or DD.
2. With the floor met **FOOS** passes on **PF ≥ 1.0 AND DD ≤ 1.5 × in-sample DD**, the DD bar
   computed exactly (2·DD ≤ 3·in-sample DD, no float rounding at the bar). The **in-sample DD is
   the equity drawdown over SAMPLE and FWD together**: from SAMPLE's first day through FWD's last
   day, the whole O span and the drawdown the selection saw, measured as every window's drawdown
   is (equity with floating P/L, the same samples, the peak starting at the span's opening
   equity). BOOS and FOOS stay outside it. The multiple stays 1.5. Until the test covers the whole
   span there is no in-sample DD: `not_measured`.
3. **BOOS is the lenient "not broken" gate** (Vince 6106946678, Claude-Mac 6106961195). It fails
   on **DD > 1.5 × in-sample DD**. It also fails on a **loss worse than `in_sample_p10`**, the
   10th percentile (linear interpolation, as numpy `linear` and Excel `PERCENTILE.INC`) of the net
   results of every window of **BOOS's own length** inside SAMPLE, the first starting on SAMPLE's
   first day and each next one **one week** later, but **only for an O of 12 months or more**:
   `o_weeks` ≥ 52 (`MIN_LOSS_LEG_O_WEEKS`, 12 months by the module's own conversion, 13/3 weeks a
   month). **Below 12 months the loss leg is not applied** (it is off at O = 3 and 6 months):
   SAMPLE then holds only 4 and 9 such windows (SAMPLE weeks − BOOS weeks + 1), a 10th percentile
   of a handful of fitted windows is not a distribution, and applying it made BOOS a profit
   requirement, which the lock says it never is. A BOOS loss alone then does not fail the file;
   the drawdown leg still judges it. From 12 months up SAMPLE holds 17 windows and more (17 and 35
   at O = 12 and 24 months). **The leg is decided by O, never by the window count**: the count
   steps unevenly with O (9, 10, 9, 10 windows at 26, 27, 28, 29 weeks), so a count threshold
   would flip week by week (Claude-Mac 6788392334). O is SAMPLE + FWD in weeks for every formula:
   a `boos-1/2` record of 12 months has O = 52 weeks and gets the leg, on its 9 windows. A BOOS
   loss whose O is not known is `not_measured`, and so is a loss the leg applies to with no
   `in_sample_p10`. BOOS is never a profit requirement and never a ranking input. The BOOS result
   carries `gate: "lenient_p10"`, `in_sample_p10`, `in_sample_windows`, `loss_leg_applied`,
   `o_weeks` and `min_loss_leg_o_weeks`; every `oos_rule` carries `ruleVersion`, `o_weeks`,
   `loss_leg_applied`, `in_sample_windows` (printed, not a decision input), `oosFormula`,
   `boosGate` and `oosUsedForSelection: "gate_only"`; `bar.min_loss_leg_o_weeks` (52) and
   `bar.min_loss_leg_o_months` (12) state the threshold and `bar.in_sample` names what the
   in-sample DD was measured over (`"SAMPLE+FWD"`). (`controller/studio_oos_windows.py`: `percentile`,
   `_loss_leg`, `judge_window(..., lenient=True)`, and `in_sample_p10` and `in_sample_span` in
   `judge_retest`.) The same lenient bar applies to a 1/2 O export stamped before the lock, on its
   own 1/2 O windows (Claude-Mac 6165051704).

Window results, in this order:

| Result | When |
|---|---|
| `no_data` | No such window, the window has not been tested, or there is no trade count for it. |
| `not_eligible_yet` | Fewer than 30 trades, or FOOS not tested through the export Friday yet. |
| `fail` | 30+ trades and a measured DD above 1.5 × in-sample DD, or (FOOS) a measured PF below 1.0 (net below 0), or (BOOS, at an O of 12 months or more) a loss worse than `in_sample_p10`. |
| `not_measured` | 30+ trades, nothing measured failed, but PF, the window DD or the in-sample DD (> 0) is missing, or (BOOS) a loss whose O is not known. |
| `pass` | 30+ trades, PF ≥ 1.0 (BOOS: not broken) and DD ≤ 1.5 × in-sample DD, all measured. |

A set takes the first of `fail`, `not_eligible_yet`, `not_measured`, `no_data`, `pass` that either
window has, so it passes only when both pass, and a set with fewer than 30 FOOS trades is not
eligible yet. `not_applicable` (outside the five) means the dates were not formula dates or the
export already contained FOOS days. FWD and SAMPLE never change the verdict except through the
in-sample drawdown, and every result says `used_for_ranking: false`.

### Rule versions

Every `oos_rule` names the rule it was judged under: `ruleVersion`. The record schema name
(`goat-oos-window-rule-v1`) did not change.

| Version | In-sample DD | BOOS loss leg | Records |
|---|---|---|---|
| 2 (current; Claude-Mac, goatai#2750 6787022949 and 6788392334, 2026-11-11) | SAMPLE + FWD together | only for an O of 12 months or more (`o_weeks` ≥ 52) | `ruleVersion: 2`, `o_weeks`, `loss_leg_applied`, `in_sample_windows`, `bar.in_sample: "SAMPLE+FWD"`, `bar.min_loss_leg_o_weeks: 52` |
| 1 (2026-10-05 to 2026-11-11) | SAMPLE alone | at every O | no `ruleVersion` (a record without one is version 1), `bar.in_sample: "SAMPLE"` |

Nothing rewrites a stored verdict. `judge`, `judge_window` and `judge_retest` still judge under
version 1 (`rule_version=1`), value for value as before
(`controller/test_studio_oos_rule_v1_unchanged.py` runs the old evaluator from history next to the
current one). `oos-rule-recount` reads stored catch-ups and judges each file again under both
versions, next to its stored verdict, and writes nothing (see `controller/DEMO-AGENT-TOOLS.md`).

### Definitions (the desktop must match these exactly)

- **Days**: broker server calendar days; a window is `[first_day 00:00, last_day + 1 day 00:00)`.
- **Trades**: positions opened in the window (entry deals inside it), the count the EA writes as
  `Trades=` in its BOOS/SAMPLE/FWD/FOOS header lines.
- **PL**: the net result of those positions: profit + swap + commission + fee over their deals
  inside the window. All costs are included; a position still open at the window end counts only
  its deals so far.
- **PF**: those deal results summed where positive, over the absolute sum where not positive
  (deal level). PF ≥ 1.0 is exactly PL ≥ 0, which is what the gate tests; no negative deal result
  (no losing trades) passes.
- **DD**: an **equity** drawdown (not balance) in account money: the deepest fall of the sampled
  equity (the one-minute equity rows of the export or re-test CSV, floating P/L included) below
  its running peak, the peak starting at the window's opening equity (the last sample before the
  window, else its first sample). The same definition for the in-sample span, BOOS and FOOS.
- **In-sample DD**: that DD over SAMPLE and FWD together (SAMPLE's first day through FWD's last
  day), the peak starting at the span's opening equity. 0 or unknown leaves no limit:
  `not_measured`. (Rule version 1: SAMPLE's DD alone.)
- **In-sample windows**: the rolling SAMPLE windows of BOOS's own length that `in_sample_p10` is
  taken over, one week apart. Printed on every record; it does not decide the loss leg.
- **O for the loss leg**: SAMPLE + FWD in whole weeks (`o_weeks`), for 1/3 O and 1/2 O BOOS
  windows alike. The BOOS loss leg applies from 52 weeks (12 months).
- **FOOS with catch-up weeks**: FOOS runs from the Saturday after the optimization end through the
  export Friday. A catch-up re-test that runs later extends FOOS to the re-test's end: those weeks
  follow the optimization end and are never ranked, so they **count toward the 30-trade floor**
  (and PF and DD are measured over the same extended window). FOOS is never judged before its full
  1/4 O has been tested.

In the controller, trades, PL and PF come from the re-test's complete deal capture (Model 4
sequence capture); without it the window is `no_data`. DD comes from the re-test's equity CSV.

### Shared fixture

`controller/fixtures/oos-holdout-gate-cases.json` (schema `goat-oos-holdout-gate-cases-v1`)
holds the rules, the definitions, 63 window cases, 22 set cases and 5 date cases. Every case names
its `rule_version`: the 32 window and 9 set cases that existed before version 2 are unchanged (now
`rule_version: 1`) and stay, so stored version 1 verdicts remain reproducible; version 2 cases give `optimization_max_drawdown` (SAMPLE +
FWD), `o_weeks` (the O that decides the loss leg) and `in_sample_windows` (printed).
`rule_change_proofs` pairs cases with the same inputs that version 1 fails and version 2 passes,
for each of the two changes (the loss leg at O = 13 and 26 weeks); `still_not_a_pass_under_v2`
names the version 2 cases that still fail, are not eligible yet or are not measured (a loss worse
than the p10 at 52 and 104 weeks, an unknown O). The 51-week case passes where the 52-week case
with the same loss fails.
`controller/test_studio_oos_windows.py` runs every case and checks the file's rules against the
module constants. The same bytes live at goatai `docs/fixtures/oos-holdout-gate-cases.json`, where
the desktop gate test runs every case. Change it in GOAT-EA first, then copy the identical file to
goatai in a paired PR; never edit one copy alone.
Where it is reported (additive; nothing already reported changed):

- `catchup-report` rows and each catch-up result: `oos_rule` with the per-window numbers and
  reasons; the result summary and `evidence-version.json` carry it too. The catch-up verdict
  (`held_up`, `weakened`, ...) and the export qualification stamp (`goat-export-qualification-v1`)
  are unchanged and stay separate: qualification says which sets passed the run's export
  thresholds, `oos_rule` says whether a formula set passed its BOOS and FOOS.
- `batch-status` of a formula batch: `oos_windows` with every window and the FOOS replay to run.

## Evidence for live decisions: the latest closed day (catch-up only)

Vince's rule (goatai#1885 comment 6008215775): evidence for a live decision runs to the latest
**closed day**, not the last Friday. The optimization windows and exports are unchanged: they stay
Friday-anchored and the weekly date math above does not move.

- **Catch-up only** may end on any closed trading day. `evidence_end: "auto_day"` resolves like
  `auto`, but to the latest closed trading day (rule `goat-closed-day-v1`). That is the newest
  Mon–Fri broker day, not a full market holiday, whose server date has rolled over (D-1 close). On
  Wednesday at 18:00 broker time it is Tuesday; on Saturday, Sunday and Monday it is Friday. An
  explicit closed weekday works too. Today and future days are refused.
  `evidence-end --value auto_day` shows it.
- Use it for decisions that need the newest evidence: a candidate's gate check, the basket FOOS
  test when adding or swapping a member, a manual re-optimize, a hard-stop replacement.
- **One decision, one date.** `auto_day` is resolved once, at `catchup-prepare`, and recorded in
  the catch-up manifest (`evidence_end: {mode: "auto_day", iso: ...}`). Every other run in the same
  decision passes that **explicit date**, never `auto_day` again, because `auto_day` moves every
  day. A re-prepared catch-up keeps its recorded date.
- **Stamped everywhere** for the version changelog:
  - `evidenceEnd` and `evidenceEndMode` on every catch-up result (the verdict, the result
    summary and `evidence-version.json`) and on the desktop `catch_up` import stamp;
  - `evidenceEnd` on every `oos_rule` and on each `catchup-report` row;
  - `qualification.evidence_end.rule` reads `goat-closed-day-v1` for an `auto_day` end.
- **FOOS floor:** catch-up days after the export Friday, through a mid-week closed day, count
  toward FOOS's 30 trades; FOOS is judged through the catch-up's `evidenceEnd` (or the earlier
  re-test end), never further.
- **Exports refuse `auto_day`.** `prepare-batch` `evidence_end` and `oos_windows.export_friday`
  refuse it, and `oos_windows.export_friday` still refuses any non-Friday. Batch plans with an
  explicit, non-Friday `evidence_end` keep working with their existing warning, for backward
  compatibility. A formula batch's own export end is a Saturday by design.
### Evidence-end stamps: nominal, effective and mode

MT5's tester `ToDate` is **exclusive**. Every place that stamps `evidenceEnd` (the nominal end that
was asked for) also stamps **`evidenceEndEffective`**: the last day the test really covers, which
is the exclusive `ToDate` minus one day (Claude-Mac, goatai#1885 6008626040). Both appear on:

- the batch evidence-end policy (`native_batch.evidence_end`, `batch-status`);
- every catch-up verdict, result summary, `evidence-version.json` and `catch_up` stamp;
- every `oos_rule` and each `catchup-report` row.

`evidenceEndMode` says how the end was chosen (Claude-Mac, 6008569394 and 6008626040):

| Mode | Meaning |
|---|---|
| `auto` | latest closed Friday |
| `auto_day` | latest closed trading day (catch-up only) |
| `explicit` | an explicit Friday |
| `explicit_day` | a catch-up's explicit closed weekday, e.g. the recorded date of one decision |
| `legacy_explicit` | an older export plan's explicit non-Friday end: kept with its warning, never refused |
| `legacy_thursday_cut` | an EA build without EvidenceEnd: the exports end at its own last Friday, which MT5 excludes, so they cover through the Thursday before the nominal Friday (warned; OOS catch-up brings them to the Friday) |
| `oos_windows` | a formula batch: the export ends at the optimization end by design |

Rules:

- **Formula batches** are refused unless `evidenceEndEffective` equals the nominal end. Their
  EvidenceEnd is the Saturday `ToDate` (for example 2026-07-04), the EA exports to the next day
  (exclusive), and the stamp proves the two are equal.
- **Catch-up** passes `ToDate` = evidence end + 1 day, so the closed day is fully covered and
  `evidenceEndEffective` equals `evidenceEnd`. Prepare refuses a member whose `ToDate` would not
  cover it.
## Exact pre-FOOS metrics at export (`goat-export-window-metrics-v1`)

Claude-Mac's ruling (goatai#1885 comment 6006565005): the desktop estimated pre-FOOS ARF and
Sharpe by scaling the EA's full-period header values. The EA writes its header and file-name
metrics over the whole export test and is not changed here, so the **controller** computes exact
values from what each export unit already holds: the equity CSV and, when the export carries a
complete sequence capture, its `deals.csv` (`controller/studio_window_metrics.py`).

Where: the report pipeline. `finish` → `reports` → each member's `exports.files[]` item (the
per-set records the agent imports into the matrix) carries `window_metrics`:

```json
"window_metrics": {
  "schema": "goat-export-window-metrics-v1",
  "basis": "controller_replay_of_export_csv_and_capture",
  "preFoos":         {"from": "...", "to": "...", "days": 0, "profit": 0, "pf": 0, "pfNote": null, "trades": 0,
                      "tradeSource": "capture_deals", "maxDd": 0, "ddPct": 0, "arf": 0, "sharpe": 0,
                      "recoveryFactor": 0, "equityNet": 0},
  "selectionWindow": {"...": "same fields"},
  "fullExport":      {"...": "same fields"},
  "optimizationEnd": "YYYY-MM-DD", "foosStart": "YYYY-MM-DD", "tradeSource": "capture_deals | set_header_or_none"
}
```

- `preFoos`: everything the export holds before FOOS, from the export start (BOOS start when the
  export includes BOOS, else SAMPLE start) through the optimization end (MT5 `ToDate` − 1 day).
- `selectionWindow`: SAMPLE + FWD only, `FromDate` through the optimization end (house portfolios
  rank on this span).
- `fullExport`: the whole export with the same definitions, so the desktop compares like with like.
- `from`/`to` are inclusive broker days; `days` counts Mon–Fri days.
- `trades`, `profit`, `pf`, `pfNote`: the OOS evaluator's definitions (positions opened in the
  window; net of profit + swap + commission + fee; deal-level PF, `pfNote: "no losing deals"` when
  nothing lost). Without a complete capture, `trades` and `profit` are the sums of the EA's SET
  header window lines (`tradeSource: "set_header"`) when they cover the window exactly, and `pf` is
  null; otherwise all three are null.
- `maxDd`, `ddPct`: the evaluator's equity drawdown (peak starting at the window's opening
  equity); `ddPct` is the deepest fall as a percent of the running peak at that moment.
- `recoveryFactor` = `profit` / `maxDd`; `equityNet` = closing − opening equity.
- `arf`: the EA's header ARF (monthly ARF from `OnTester`) replayed on the one-minute samples:
  Return / (EA MeanDD of the five deepest drawdown episodes / opening equity) / (days / 21.7). The
  EA measures on ticks and counts days with ticks, so it can differ slightly from a header ARF over
  the same span.
- `sharpe`: daily equity returns (Mon–Fri closes, carried forward), mean / sample standard
  deviation × √252. It is **not** MT5's `STAT_SHARPE_RATIO` (the header SR); compare it only with
  `fullExport.sharpe`.
- A unit whose CSV cannot be read gets `window_metrics: {status: "unavailable", reason}`; the
  export's status and qualification never change because of it. For a held-out-locked export the
  whole `window_metrics` (and `oos_rule`) is redacted like every other tested value.

## When the broker's swaps changed: re-based catch-up evidence (`goat-catchup-rebase-v2`)

Decided on goatai#1885. The first native catch-up (B40, `cu1002b40`) re-tested 28 exports with the
same build, inputs, model, server, deposit, leverage and currency. Three reproduced exactly; 25 missed
the exact `reproduced` check by small amounts. Ops found the cause (6009311876): **swap-rate
changes**. MT5's tester applies the symbol's CURRENT swap rates to all history, and Darwinex updates
them. Ops then showed that the tester is deterministic except swap (6029461500): re-test vs re-test,
orders.csv is byte-identical and the deals are identical in every column except magic (run-local) and
swap. Claude-Mac's ruling (6029484888) replaced the v1 rule (a deal-level swap step, else aggregate drift
bars) with an exact-behaviour, swap-only rule; his follow-up (6030527041) set the swap bound and the failure
causes below. `controller/studio_catchup_rebase.py` decides each
re-test's `comparison`:

| `comparison` | When | What happens |
|---|---|---|
| `comparable` | Identity holds and the re-test reproduced the original exactly | Fast path, unchanged: new weeks judged, the original FOOS restored on import |
| `comparable_rebased` | Identity holds, no exact reproduction, and every rule below holds | New weeks judged; the re-test becomes the evidence for **every** window |
| `requalify` | Identity holds and any rule failed or could not be measured (fail-safe) | A **new candidate**: full gates on the re-test, no carried status; the reasons name every failed rule |
| `not_comparable` | Any identity check failed (build, inputs, EA name, model, symbol, server, deposit, leverage, currency) | Unchanged: nothing is judged |

**The rules**, over the original span (from the original's start up to, not including, its last minute:
the forced close, as in the exact reproduction check), in order. Every rule is evaluated; the first that
fails is `firstFailingRule`, `firstFailingCause` says why, and `firstDifference` is its first differing row.
Causes are the rule name, or `deals:fill_timing` (the orders are identical and only closing deals filled at
another tick: their time and/or price, and so profit, differ) or `capture:incomplete` (the capture stopped
early, for example at the EA's 2,000,000-row cap). Both stay `requalify`.

| Rule | Must hold (re-test vs original) |
|---|---|
| `capture` | orders.csv, deals.csv, marks.csv and account.csv of a complete sequence capture on both runs; an account.csv with no row counts as missing (B58: a capture run with `Sequence_Export_Account_Rows=false` writes its header only); so does a marks.csv of hourly marks (B60: a capture run with `Sequence_Export_Marks_Seconds=3600`, as its manifest and completion.csv say), and one of live event rows only (B61: a capture run with `Sequence_Export_Event_Rows=live`, as its manifest and completion.csv say) |
| `orders` | every order identical, in every column except the capture's `ordinal` (a row counter shared by all capture files) |
| `deals` | every deal identical on time, type, entry, lots, price **and profit**; magic (run-local) is ignored, swap is judged below |
| `swap` | \|Δ total swap\| ≤ max(0.025% of the tester **deposit**, 2% of the **original's** \|net P/L\| over the span), i.e. $25 on 100k; the deposit is the one the identity check compares (unknown: not measured); total swap = realized swap + floating swap of positions still open (marks.csv) |
| `balance` | on every capture account row, Δ balance = Δ realized swap, within $0.01 |
| `equity` | on every capture account row, Δ equity = Δ cumulative swap (realized + floating), within $0.01 |
| `max_dd` | \|Δ max DD\| ≤ 10% of the original's max DD (the export equity CSV, as the export measures it) |

Bars are compared exactly (decimal arithmetic): a value on the bar passes. Anything else is a behaviour
difference: there is **no aggregate pass path**. If broker history revisions move a deal, the set is
re-judged as a new candidate. Commission or fee differences move the balance without swap, so the balance
rule catches them.

Which rows the money rules read. The export equity CSV samples a row only when price or equity moved
enough, so a swap change can add or drop a row after a rollover (13 of the 25 B40 re-tests did), and its
equity column is a minute low, not a point value. The capture's account.csv records balance and equity at
fixed moments instead: every minute and every trading event, identical in both runs when the behaviour is
identical. The EA writes each moment's marks (per sequence: realized swap, floating swap) just before
its account row, under one ordinal counter, so the swap at a row is exact: every mark with a smaller
ordinal. One tester detail: at the rollover the tester charges swap on the open positions but
recalculates account equity only on the next tick, so until a tick arrives (the market is often closed
just after midnight) the account's equity still shows the swap before the charge. The equity rule therefore
takes the swap difference as of the row's last tick (`quote_server_time_msc`). Account rows that do not
line up (a different event or minute) fail both money rules. Without account rows (B58: a run whose capture
left them out, or no row before the cut on either run) the money rules are not measured: they fail and are
never passed on zero rows. The swap and money rules need the minute grid: the swap total at the cut takes each
sequence's latest mark before it, and the equity rule looks the swap up at a row's last tick between account
rows. So a run whose capture wrote its marks hourly (B60: `Sequence_Export_Marks_Seconds=3600`, the minute frame
written on hour ends only, a floating swap up to 59 minutes stale) has its marks.csv never read: the capture
rule fails and swap, balance and equity are not measured, each naming the hourly marks. An exact reproduction
reads no marks, so it stays comparable. The same holds for a run whose capture wrote live event rows only (B61:
`Sequence_Export_Event_Rows=live`, Claude-Mac goatai#3136 7601056465: an event frame writes a row only for a
sequence logically active, holding lots, or with a lifecycle row or a deal since the previous event frame; every
row not written keeps its ordinal and carries the values of the sequence's last written row). Its latest mark before a cut should equal what every event row would give, the ended sequence's row at
its ending event being the carry row, but until gate 5 on T3 proves that equality its marks.csv is never read here:
the capture rule fails and swap, balance and equity are not measured, each naming the live event rows (named after
the hourly marks when a run has both). Catch-ups and exports pin `all`.

**Review flag** (Claude-Mac APPROVE, goatai#1885 6010080246): a re-based re-test whose |final balance
delta| > 5% of |original net profit| carries `tickHistoryDrift.reviewFlag: true` and a `reviewReason`. A
swap change can change a carry-heavy set's economics. A drift that cannot be sized (balance or deposit
unknown) is flagged too. Exactly 5% is not flagged.

**Across builds** (a re-test on another build under an ACTIVE trading-equivalence certificate) the rule
is the same. With no aggregate path, build drift and history drift cannot stack. `rebase.crossBuild`
records it.

With `comparable_rebased` (and for a `requalify` candidate), the re-test is the evidence for BOOS,
SAMPLE, FWD and FOOS, each recomputed on the re-test alone (`rebasedWindows`,
`goat-catchup-rebased-windows-v1`, the `studio_window_metrics` fields): SAMPLE [FromDate,
ForwardDate − 1], FWD [ForwardDate, ToDate − 1], BOOS [BackOOSDate, FromDate − 1], FOOS [ToDate,
the judged end]. There is **no splice** of the old export with new weeks: the import stamp's
`original_foos` is null, `windowsBasis` is `retest` and `windows` carries the re-based windows. The
OOS window gates above (`oos_rule`) already measure every window on the re-test, so they run on the
re-based evidence and judge FOOS on it; the `oos_rule` of a re-based or requalified result says
`evidenceBasis: "retest"` (and `candidate: "new"` for `requalify`).

Stamps, on the verdict, the result summary, `evidence-version.json` and the desktop `catch_up`
import stamp (next to `evidenceEnd`):

- `comparison`: one of the four values above;
- `historyBasis {originalExportedAt, retestAt}`: the two SET files' modification times (UTC), plus
  each run's end; null for `comparable` and `not_comparable`;
- `historyBasis.originalExportedAtBasis: "set_mtime"` says where `originalExportedAt` comes from (the
  capture has no export timestamp yet);
- `tickHistoryDrift {dealCountDelta, pfDelta, balanceDelta, ddDelta, maxEquityGap, swapDelta, swapBound,
  originalSwap, retestSwap, cause, reviewFlag, reviewReason}`: re-test minus original over the original
  span; `maxEquityGap` is the largest |equity difference| over the minutes both runs sampled; `cause` is
  `swap_or_spec` for a re-based re-test, else `history_or_behaviour`. Null for `comparable` and
  `not_comparable`;
- `firstFailingRule`, `firstFailingCause` and `firstDifference` (verdict and summary; `rebase` on the evidence-version also
  keeps every rule's result, detail and values).

Follow-up (B42 EA item): the EA should stamp the symbol's swap and commission spec in the export
capture, so a later re-test can name a swap change directly.

The import stamp also says `carriesStatus` (false for `requalify`) and `candidate: "new"` for
`requalify`. A `requalify` version never catches the original export up (`evidence-scan` keeps it
`behind` with `previous_attempt.verdict: requalify`); its re-test SET is the new candidate.
`controller/fixtures/catchup-rebase-cases.json` pins the bar: exact reproduction, every rule failing first,
a just-pass and a just-fail for every boundary (the swap bound's deposit term in both directions and its
P/L term, $0.01 balance and equity, 10% max DD in both directions), the last-tick equity, the
`deals:fill_timing` and `capture:incomplete` causes, identity mismatches, a multi-rule fail and the review
flag; `scripts/test_catchup_rebase_controller_mutations.py` weakens every rule, boundary and
branch.

## Plans

Batch plan (`prepare-batch`): add `"oos_windows": {"optimization_months": 12}` (or
`"optimization_weeks": 52`, and optionally `"export_friday": "2026-10-02"`; default `auto`).
Members may omit `FromDate`, `ToDate`, `ForwardMode` and `ForwardDate`, and the export may omit
`BackOOSDate` and `IncludeBackOOS`; leave out `evidence_end` too. Any of them you do give must equal
the formula exactly, or prepare refuses and names the difference. The frozen plan records every
resulting date explicitly plus the whole window record (`native_batch.oos_windows`), hash-bound
with the plan. `batch-resume` successors keep the same O and the same resolved export Friday.

Seed plan (`seed-prepare`/`seed-validate`): the same `oos_windows` key. Seed jobs read SAMPLE
only (`FromDate` = SAMPLE start, `ToDate` = `ForwardDate`, `ForwardMode=0`), so FWD, BOOS and FOOS
stay unseen for the batch that ranks and judges the promoted candidates.

Backward compatibility: a plan without `oos_windows` is unchanged byte for byte in what it stages,
and existing SETs, saved `.goatbatch` files and explicit-date plans work exactly as before. No
EA input, enum or MQL file changed.

## Demo: FOOS's continuation, not scaled with O

Demo is the live test after export. It continues FOOS but does not scale with O:

- It lasts **at least 4 weeks AND at least 30 trades**, and a decision is due by **6 weeks**.
- A set still under 30 trades at 6 weeks is **"too slow to judge here"**: never promote it on thin
  data.
- The 4-week floor makes every set see several weekly cycles and major releases (NFP, CPI, a
  central-bank meeting).
- For M1 and other high-frequency sets the main demo check is **execution parity**: live vs
  backtest over the same weeks, with real spread, slippage and commission.
- It is judged on **PF ≥ 1.0** plus live vs backtest over the same weeks, at the **portfolio**
  level.

This is documented (`studio_oos_windows.DEMO_RULE`); nothing in the controller automates demo yet.

## How agents talk about it

- Say the windows with their dates: "O is 12 months. The optimizer fits on 5 Jul 2025 to 27 Feb
  2026 and ranks on 28 Feb to 3 Jul 2026. BOOS (1 Mar to 4 Jul 2025) and the held-out FOOS
  (4 Jul to 2 Oct 2026) are pass/fail checks only."
- FOOS is held out: never describe it as part of the ranking, never pick or sort sets by FOOS
  results, and never show FOOS numbers as a reason a set was chosen.
- `not_eligible_yet` is not a failure: "it has 22 trades in FOOS; it needs 30 (catch-up weeks count) before it can be
  judged". Never suggest shortening a window or picking a different O to get past the floor.
- `no_data` and `not_measured` are not passes: say which measurement is missing (usually the deal capture,
  or a drawdown that was not measured).
- Say "BOOS: partial" whenever you report a BOOS result: the current EA's export trim partly selected on\n  BOOS (`boosContaminatedBy: "ea_trim"`). Lead with FOOS; v1 house portfolios rest mainly on it.\n- A pass is a pass of two checks on held-out data (FOOS fully, BOOS partly), not proof of an edge; demo comes next.
