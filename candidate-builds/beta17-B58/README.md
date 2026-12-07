B58 (`V1.49-BETA17-58`) is **B57 plus account-rows, chart-reads, headless and warm**: B57 (`V1.49-BETA17-57`,
`candidate-builds/beta17-B57/`) plus GOAT-EA#387 (account-rows; follow-up #389), #395 (chart-reads), #396 (headless) and #397
(warm), with its own identity (GOAT-EA#398), per the B58 plan (goatai#2943 7469552948; merges approved 7482523868). It
supersedes no candidate: B57 is retained as built, B56 and B55 stay as they are.

**What changes (six files, each changed line marked B58 or inside a `// B58:begin/end <item>` block).**
- **account-rows (loser-backcast prereg section 8 item 6; GOAT-EA#387).** The sinput `Sequence_Export_Account_Rows`
  (default `true` = B57's capture). With it `false`, a sequence capture writes `account.csv`'s header only and records the
  omitted count; the ordinal and row count advance as if the rows were written. No trading path.
- **chart-reads (B58 item 1, PR 1; GOAT-EA#395).** The CID walk and the direction guard read a liveness stamp (a temporary
  global variable), not `ChartGetString` on another chart. The direction guard never reclaims an owner on a stamp, and
  `GlobalVariableTemp` is checked before `Set`. What this costs against B57: a crash without `OnDeinit` holds the direction
  lock until the chart closes or the terminal restarts (a fenced reclaim is offered as B59).
- **headless (B58 item 1, PR 2; GOAT-EA#396; ruling (B), goatai#2943 7470056613).** The append-only sinput `Chart_Headless`
  (default `false` = B57's behaviour). On a live chart that is not Dash or Batch, no main-thread-waiting chart call is
  reachable from `OnTick`, `OnTimer`, `OnTradeTransaction` or `OnChartEvent` (the source check, GOAT-EA#391's tool, with the
  switch on); status goes to the log only, without login or balance.
- **warm (B58 item 2, PR 3; GOAT-EA#397).** With `Chart_Headless` on, `OnInit` warms every root indicator handle (100 ms poll,
  30 s cap). A handle still cold leaves its slot (`INVALID_HANDLE`) until `BarsCalculated` covers every bar its roots read,
  rechecked in the timer; no root copies a cold handle.
- With `Chart_Headless` off and `Sequence_Export_Account_Rows` at its default, every trading path is B57's.

**Build**
- `GOAT_BUILD_ID` is `V1.49-BETA17-58`, marker `B58` (GOAT-EA#398, merged as `d237c16` into `claude-pc/b57-line`: the two
  defines and the tests bound to them).
- **Compiled once** from `d237c16c519af973a723c3211ea0cf27cbc25def` (a clean detached worktree) with the pinned portable MetaEditor (sha256 `cf2750bd…`,
  5.0.0.6230), Idle, outside every terminal folder, with B56's include root copied (308 files, include_tree_digest
  `a1e27721…`; `tools/compile-ea.ps1` `5f6af306`): `Result: 0 errors, 0 warnings, 83774 ms elapsed, cpu='X64 Regular'`, 42-file closure.
- `GOAT V1.49.ex5`: sha256 **`b3a654c1f2e3df6262b73fed729e17de3444487c49c328abbe1572d42807e9fb`**, 2,736,128 bytes. MetaEditor output is not byte-reproducible, so this is the one binary to
  use.
- Entrypoint `GOAT V1.49.mq5` sha256 `bea9240f…` (pinned in `controller/contracts/v149/dependencies.json`), input header
  `e3490885…` (B57's, unchanged).
- Against B57 the closure differs in exactly six files: `GOAT V1.49.mq5`, `GOAT_DirectionGuard.mqh`,
  `GOATPortfolioChildAudit.mqh`, `GOATStudioSettingCompare.mqh`, `GOAT_SequenceExport.mqh` and `GOAT_SequencePackage.mqh`
  (`scripts/test_b58_no_drift.cjs`).
- Under the compile-receipt rule (`scripts/candidate_compile_receipt.py`): `compile-receipt.json`'s `source_head` is the
  compiled commit, and the full MetaEditor log is kept here as `compile.log` (UTF-16LE, byte-exact, sha256 `c463c5ec…`,
  61,408 bytes).
- `controller/studio_installed_build.py` pins this binary as `V1.49-BETA17-58`. B57's, B56's, B55's, B54's and B53's rows stay.

**The root `GOAT V1.49.ex5` is not B58.** It is AE29 (`V1.49-AGENT-EXPORT-DISPLAY-29`, sha256 `05acac50…`, 2,318,646 bytes),
committed in `894c1e6` (2026-09-29) and unchanged since; `controller/test_studio_recovery_diagnostics_source.py` and
`controller/test_studio_start_protocol_candidate.py` pin it as the retained root binary. It is not in `PINNED_BUILDS`, so the
controller never states it as an installed build. B58's binary is this folder's only.

**Not done.** No native qualification, no externals manifest, no admission row. Owed before any install on 09/10, in order:
1. **The 16x2 deal comparison against B57** with `Chart_Headless` on (goatai#2943 7482516435): plan A `1f421021` (B57), plan B
   `c6fb2458` (`chart_headless: true`; the report must list `Chart_Headless=true`), read by `o6b2_build_ref_hr.py` `2fc75043`.
2. The switch-on source check on this commit, posted with this EX5's hash.
3. Claude-Mac's install ruling. Each install goes through the product's install path with its pin check.
