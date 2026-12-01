B57 (`V1.49-BETA17-57`) is **B56 plus handle-reset and the breakout start path**: B56 (B55 plus swap-spec, `V1.49-BETA17-56`,
`candidate-builds/beta17-B56/`) plus GOAT-EA#362 (handle-reset) and GOAT-EA#367 (PR A: `BRK_Start_Seq`), with its own identity
(GOAT-EA#368), per the B57 plan (goatai#2943 7237988754). **Research only.** It supersedes no candidate: B56 is retained as
built, B55 stays the demo candidate, B54 the research build and B53 the experiments' final build.

**What changes (both in the entrypoint, each in marked `// B57:begin/end <item>` blocks or on lines marked B57).**
- **handle-reset (GOAT-EA#361, #362).** `GoatFileCloseReset` closes only a valid handle and always resets it to
  `INVALID_HANDLE`. The seven closes of `FileTester_handle`, `FileCSV_handle` and `FileSET_handle` go through it, so
  `OnTesterDeinit` can no longer close the seed-farming XML through a stale handle. No trading path.
- **brk-start-seq (PR A of `docs/b55/BREAKOUT_SEQUENCE_SPEC.md`, GOAT-EA#311 ruling 6789761527; GOAT-EA#367).** With the
  sinput `BRK_Start_Seq` on, breakout A (`BRK_NBar` or `BRK_PriorDay`) starts an `Engine_Grid` sequence: the break opens its
  first position.
  - One start per signal direction per trigger bar, keyed by bar time; `BRK_Once_Per_Level` reused, so a prior-day level
    starts at most once a day.
  - The ATR handles are created for pip-only sizes too (ruling Q6).
  - A tester-only start evidence line.
  - B55's not-built refusal is gone. The switch stays tester-only, and with it off (its default) every path is B56's
    (`scripts/test_b57_parity.cjs` on the harness fixtures).
- The line also carries the controller's fast-fail re-run (GOAT-EA#363), which is not in the EX5.

**Build**
- `GOAT_BUILD_ID` is `V1.49-BETA17-57`, marker `B57` (GOAT-EA#368, merged as `63b7876c` into `claude-pc/b57-line`: the two
  defines, the tests bound to them, and the compile-receipt rule below).
- **Compiled once** from `63b7876c2f28c2ee0543aaa730b0088c94ed802f` (a clean detached worktree) with the pinned portable
  MetaEditor (sha256 `cf2750bd…`, 5.0.0.6230), Idle, outside every terminal folder, with B56's include root copied (308 files,
  include_tree_digest `a1e27721…`; `tools/compile-ea.ps1` `5f6af306`):
  `Result: 0 errors, 0 warnings, 44996 ms elapsed, cpu='X64 Regular'`, 42-file closure.
- `GOAT V1.49.ex5`: sha256 **`65f125293109eeea1cfed6854a149d3a7f0ee00eb418b73750dc09b18946f2c0`**, 2,708,900 bytes. MetaEditor
  output is not byte-reproducible, so this is the one binary to use.
- Entrypoint `GOAT V1.49.mq5` sha256 `11531e9b…` (pinned in `controller/contracts/v149/dependencies.json`), input header
  `e3490885…` (B56's and B55's, unchanged).
- Against B56 the closure differs in exactly one file, `GOAT V1.49.mq5` (`scripts/test_b57_no_drift.cjs`).
- **The first build under the compile-receipt rule** (goatai#2943 7237988754, `scripts/candidate_compile_receipt.py`):
  `compile-receipt.json`'s `source_head` is the compiled commit itself, not prose, and the full MetaEditor log is kept here as
  `compile.log` (UTF-16LE, byte-exact, sha256 `f202a51b…`, 61,408 bytes), bound by `compile_log_sha256` and `compile_log_bytes`.
- `controller/studio_installed_build.py` pins this binary as `V1.49-BETA17-57`. B56's, B55's, B54's and B53's rows stay.

**Historical wording (Claude-Mac goatai#2943 7300691738).** Two texts still describe B55, on purpose:
- the OnInit alert at `GOAT V1.49.mq5:5156` reads "BRK_Start_Seq is tester-only in B55" (the rule itself is B57's: the switch
  is tester-only here too);
- the input-header comment at `GOAT_Inputs_Definitions.mqh:1013` says PR A0 declares the switch and OnInit refuses it.

Both are left as they are. Changing the alert would move the controller's init mirror (`controller/studio_ea_init_rules.py`)
and two harness tests; changing the header comment would change the input header's hash, and B56-to-B57 trading equivalence
must stay provable on an identical header.

**Not done.** No native qualification, no externals manifest, no admission row; the root `GOAT V1.49.ex5` is unchanged. Owed
before any tester lane runs B57, in order (Claude-Mac 7298324950):
1. **Gate 0:** flags-off parity, B57 against B56, on every file in the pool at PR A's merge.
2. **The native Banker parity against the immediate parent, B56 `e467c3b8`,** on this EX5.
3. The spec's section 6.4 first-EX5 checks.
4. Claude-Mac's go before anything runs with `BRK_Start_Seq` on. B57 exports re-test only on B57.
