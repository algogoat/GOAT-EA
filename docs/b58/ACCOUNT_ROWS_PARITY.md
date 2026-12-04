# B58: account-rows parity on T3 (owed with the first B58 EX5; not run)

**What it checks.** B58's `Sequence_Export_Account_Rows` (`GOAT_SequencePackage.mqh:12`, default `true`) lets a capture
leave out its `account.csv` data rows (goatai `docs/preregs/loser-backcast-20261203.md` section 8, storage item 6). The
skip (`GOAT_SequenceExport.mqh:238-243`) still advances the shared ordinal and the row count, and counts no bytes toward
the 512 MiB bound (`GOAT_SequenceExport.mqh:57`, line 53 on B57). The harness (`scripts/test_b58_account_rows.cjs`) runs
the converted MQL5 on recorded inputs. It does not prove MetaEditor's compile, MT5's tester or the files a real run
writes. This check does, once, on T3, with the first B58 EX5 Claude-Mac admits, before any `capture_account_rows: false`
test feeds the loser-backcast row.

**Why docs/b58, not docs/b57.** B57 is sealed (`V1.49-BETA17-57` from `63b7876c`, identity in `748d2bd8`) and this tree
has no docs/b57. The account-rows item opens the B58 line (its source is marked `B58:begin account-rows`), so its native
check sits with B58, as docs/b54 holds B54's first-EX5 checks.

## Before the run

1. The controller with this change is deployed: its hold-up lane knows `capture_account_rows`, pins
   `Sequence_Export_Account_Rows=true` on every other run, and reads the package's omission claim. With B57 installed
   (or any pinned build before B58), the deploy refuses no seed, catch-up or hold-up batch prepared before it: those
   builds do not declare the input, so a member config without its pin inherits nothing and is not refused for it
   (`controller/studio_tester_report.py`, `undeclared_runtime_inputs`). Where the installed build cannot be stated (a
   binary not in `PINNED_BUILDS`, or an activation status that names another build), the pin stays required: a batch
   prepared before the deploy is refused there (`PACKAGE_PREDATES_INPUT_PINNING`) at its next start, resume or member
   launch. No native campaign start may be in progress across the deploy: a campaign created with runtime pins
   (`startup_runtime_pins`) now pins this input too, so the startup sha its start recorded before the deploy no longer
   matches, and the start fails closed (`controller/studio_open_activation.py`, `controller/studio_native_request.py`).
2. The B58 EX5 is built from this line, its identity committed under `candidate-builds/`, and its sha added to
   `PINNED_BUILDS` (`controller/studio_installed_build.py`). Until then the lane refuses `capture_account_rows: false` at
   prepare and again before the launch (`controller/studio_holdup.py`, `_refuse_without_account_rows_input`).
3. B58 goes on a terminal only when that terminal has no prepared but unfinished seed, catch-up or hold-up batch. Once
   B58 is installed, a batch prepared before the install can no longer be started, resumed or driven, whichever
   controller prepared it: the install rewrites the installation receipt the batch is bound to
   (`controller/studio_seed.py:110`, "Seed manifest/installation/schema identity changed"). A batch the old controller
   prepared with B58 already installed is refused as well (`PACKAGE_PREDATES_INPUT_PINNING`: B58 declares the input and
   the batch does not pin it). Either way the batch is prepared again, which re-runs the members that already finished.
4. Claude-Mac's APPROVE, the pin check and server admission. Then the build goes on T3 only, for the tester
   (`demo_agent install-build` with its sha), and the readback is posted.
5. The `terminal64` and `metatester64` builds are recorded with the result.

## The runs

The product's hold-up lane (`holdup-validate`, `-prepare`, `-start`, `-report`), one frozen SET with an export header,
its own symbol and period, Model 4, ExecutionMode 0, the SET's deposit, currency and leverage. The window is 4 to 8
weeks that miss the SET's SAMPLE and FWD (the lane refuses those), every held-out lock (`check-heldout-locks.ps1`
first) and the loser-backcast's scored span, so the run reveals nothing a prereg holds back. It crosses the symbol's
triple-swap day and a weekend, and the default capture stays far under 512 MiB.

| Hold-up | Test | Plan fields |
|---|---|---|
| A | A1, rows on | `capture: true` |
| A | A2, rows off | `capture: true, capture_account_rows: false` |
| B | B1, control | `capture: true` (its own hold-up: one plan refuses a repeated test) |

B1 is the baseline. Two default runs of one SET already differ where every tester run differs: MAGIC1 is
`MathRand()+9` per tester run (`GOAT V1.49.mq5:5211`), so `deal_magic` in deals.csv and `magic` in run.csv differ, and
each test has its own alias and capture id, so `EA_Desc`, `run_id`, `strategy_id`, `effective_inputs_sha256`,
`source_set_sha256_claim` and the unit's file names differ. A2 must differ from A1 exactly as B1 differs from A1, plus
the account-rows lines below, and nothing else.

## Expected, file by file

Each row compares A1 with A2, and A1 with B1. Record the bytes and sha256 of every package file of all three.

| File | Expected | Bytes |
|---|---|---|
| marks.csv | byte-identical | equal |
| deals.csv | every row and field identical, ordinals included, with `deal_magic` masked | equal when the two magics have as many digits |
| orders.csv, lifecycle.csv | byte-identical | equal |
| account.csv | A2: the header line alone (`ordinal,...,equity_residual`, 156 characters) | A2: 158 with CRLF |
| completion.csv | A2 adds `account_rows,omitted` and `account_rows_omitted,<n>` after `marks_interval_changed_at`; every other line as A1 vs B1, `rows` included (an omitted row still counts) | A2 = A1 + 45 + digits of n |
| manifest.json | A2's `sampling` adds `"accountRows":"omitted","accountRowsOmitted":<n>`; its `rawFiles` binding of account.csv names the header-only file (`"bytes":158` and its sha256); every other field as A1 vs B1 | A2 = A1 + 46 + digits of n + 3 - digits of A1's account.csv `bytes` |
| run.csv, native-ledger.csv | as A1 vs B1 | record |
| the unit's equity CSV | identical rows | equal |

`n` equals the number of data rows in A1's account.csv (each `GoatTraceMarks` call writes one account row or omits
one). The three MT5 reports show the same trades and net. A2's hold-up result names `account_rows: omitted` and `n`;
A1's and B1's name neither.

## The check fails when

- any marks.csv byte, or any deals.csv field other than `deal_magic`, differs between A1 and A2 while A1 and B1 agree;
- an ordinal in deals.csv, marks.csv, orders.csv or lifecycle.csv differs between A1 and A2;
- A2's account.csv holds anything after its header, or `n` is not A1's account row count;
- the `rows` footer differs between A1 and A2;
- A2's capture is incomplete or names the 512 MiB limit;
- the lane refuses A2's collection, or keeps A1 or B1 with an omission claim.

A failure stops the line: no `capture_account_rows: false` test feeds the backcast until it is explained.

## Not part of this check

- The 47-month captures the backcast needs: its own run, after its ruling.
- The desktop app's package reader (goatai `desktop/main/services/sequencePackageService.ts`) parses the manifest
  strictly; it must learn the two `sampling` keys before a package without account rows reaches the app.
