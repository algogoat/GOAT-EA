# V1.49-BETA17-61 (B61): live event rows for the loss backcast

A research build. B58 (`candidate-builds/beta17-B58`) stays the forward demo candidate.

## What changes

- One sinput, `Sequence_Export_Event_Rows` (`GOAT_SequencePackage.mqh`, `GOAT_SequenceExport.mqh`). The default, `all`,
  is B60's capture byte for byte. `live` writes an event or initial frame's `marks.csv` row only for a sequence that is
  logically active, holds lots, or had a lifecycle row or a deal since the previous event frame. A row left out still
  counts toward the row ordinal and the 1M-row switch, writes no bytes, and is counted as `event_rows_skipped`. The
  manifest and the completion footers name the mode when it is not `all`. Any other value refuses export init.
- Exports pin `all`: `RunAndStoreSet`'s setting compare and the child audit (`GOATPortfolioChildAudit.mqh`).
- The controller reads the mode from both the manifest and the completion footers, and refuses a one-sided claim or a
  footer key stated twice (`studio_evidence.package_event_rows`). The catch-up re-base refuses a live capture.
- No trading path changes.

## The build

- Compiled once from `9ece4a5003535e09c4e1748a751afb0aa3ededce` (a clean detached worktree), `tools/compile-ea.ps1` 5f6af306.
- MetaEditor 5.0.0.6380, sha256 `0f1f2386d27b3996dbad4d2cbf2b060ac1f3d536fcd38d4885d92b7a4e46c9af` (equal to Terminal 3's installed MetaEditor64.exe), `/portable`,
  Idle priority, outside every terminal folder, as B60.
- Include root: B58's and B60's (308 files, digest `a1e277210b3a924fc17a8ee467d3165b59fc2fb25fe3d60b30ab9a7ff2327215`).
- 42-file closure (B60's), `Result: 0 errors, 0 warnings, 39412 ms elapsed, cpu='X64 Regular'`.
- `GOAT V1.49.ex5`: sha256 `547da58cecae12dfc0dedcb49fe9128a8cd02e12341c29c1f55dea9fa4b3a463`, 2750898 bytes. `compile.log`: the full MetaEditor log, byte-exact.

## Before any use

Claude-Mac's admission for the backcast, then gate 5 on T3 (goatai loser-backcast prereg section 15 entry 9).
Compile is not admission. The root `GOAT V1.49.ex5` (05acac50) is AE29, not B61.
