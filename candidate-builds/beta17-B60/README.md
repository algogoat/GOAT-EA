# V1.49-BETA17-60 (B60): hourly capture marks for the loss backcast

A research build. B58 (`candidate-builds/beta17-B58`) stays the forward demo candidate.

## What changes

- One sinput, `Sequence_Export_Marks_Seconds` (`GOAT_SequenceExport.mqh`). The default, 60, is B58's capture byte for
  byte. 3600 writes `marks.csv` on hour-end frames only: a skipped minute frame still counts toward the row ordinal and
  the 1M-row switch, writes no bytes, and is counted as `marks_frames_skipped`. The manifest and the completion footers
  name the interval when it is not 60. Any other value refuses export init.
- Exports pin 60: `RunAndStoreSet`'s setting compare and the child audit (`GOATPortfolioChildAudit.mqh`).
- The controller reads the interval from both the manifest and the completion footers and refuses a one-sided claim,
  including a missing manifest beside hourly footers (`studio_evidence.package_marks_interval`).
- No trading path changes.

## The build

- Compiled once from `c6cad38c82e74cc8ae7c49ac501746d5b0b33803` (a clean detached worktree), `tools/compile-ea.ps1` 5f6af306.
- MetaEditor 5.0.0.6380, sha256 `0f1f2386d27b3996dbad4d2cbf2b060ac1f3d536fcd38d4885d92b7a4e46c9af` (equal to Terminal 3's installed MetaEditor64.exe), `/portable`,
  Idle priority, outside every terminal folder. B58 and earlier were compiled on 6230.
- Include root: B58's (308 files, digest `a1e277210b3a924fc17a8ee467d3165b59fc2fb25fe3d60b30ab9a7ff2327215`). The standard-library folders the EA includes
  are byte-identical there and in Terminal 3's 6380 data folder; `ControlsPlus` is the EA's own.
- 42-file closure (B58's), `Result: 0 errors, 0 warnings, 32977 ms elapsed, cpu='X64 Regular'`.
- `GOAT V1.49.ex5`: sha256 `16f6e6b412f825a8785dc45f5fc34ed6de37fa406b7989f979a8c419ac9235fb`, 2748396 bytes. `compile.log`: the full MetaEditor log, byte-exact.

## Before any use

Claude-Mac's admission for the backcast, then gate 4 on T3 (goatai loser-backcast prereg section 15 entry 7).
Compile is not admission. The root `GOAT V1.49.ex5` (05acac50) is AE29, not B60.
