# B57: the first-EX5 checks (spec 6.4)

`docs/b55/BREAKOUT_SEQUENCE_SPEC.md` section 6.4 lists the checks that run once, on the PC, on the first EX5 of this line
that Claude-Mac admits. They become this file at assembly. This file records what ran on that EX5 and what each check
showed.

- **The EX5:** B57 `65f12529` (`V1.49-BETA17-57`), installed on T3 for the tester only. It went in with a pin check and an
  install receipt, and B56 `e467c3b8` was restored with a readback afterwards. Terminal build: terminal64 / metatester64
  5.0.0.6230.
- **The route:** the product's hold-up lane, one frozen SET and one pass per test, rendered with `Mode_Bias=1`. Run on
  2026-12-02, except check 2, which ran on Banker.
- **What was read:** every verdict is P&L-blind. The hold-up reports' metrics, summary and evidence fields were not read
  for any check.
- Ids are comments on goatai#2943. The list and its rulings: 7353576061, ruled in 7353590415.

| # | Check (spec 6.4) | Result | Posts |
|---|---|---|---|
| 1 | Native OnInit of each `b55-axes` SET at each probe | **Pass.** 28 hold-up tests (WS30 M1, 2026-11-02, Model 1, plan `62ea2151`). 13 were refused with `INIT_PARAMETERS_INCORRECT` and their probe's exact alert: 4 `BRK_SEQ_WITH_DELAY`, 3 `BRK_SEQ_WITHOUT_BRK`, 3 `BRK_SEQ_WITH_SINGLE`, 3 `BRK_WITHOUT_SINGLE`. The 15 meant to load ran. | 7354288470; accepted in 7354336655 |
| 2 | Native Banker parity, switch off | **Pass.** 303 of 303 files identical: every deal row and the report metrics, 103,372 deals, 303 distinct SET shas. Run against B56 `e467c3b8`, B57's immediate parent, where the spec says B54. | 7359590806 item 1 |
| 3 | Four tester passes on real history | **Pass.** 85 starts. Every start line is followed in the same second by "Sequence Started @" and "Lvl 01 ... Filled" on its side. No Lvl 01 appears without one, and no start sits beside an add. There is at most one start per signal direction per trigger bar, and per day on PriorDay. The only end reasons are "Trade(s) closed" and "Sequence Exit: MLPS breached". | 7354288470; accepted in 7354336655 |
| 4 | Independent replay of check 3's entries | **Pass, after a mirror fix.** (a) and (b), regression 3 at tolerance 0: 84 of 85 on the first run, then 85 of 85 on the same four passes after GOAT-EA#371. (c) 143 adds checked, none closer than one grid step (`GRID_VALID`), none skipped. | 7354288470, 7354336655, 7355433187 |
| 5 | One SET of check 3 again in visual mode | **Pass, by the INI route.** 73 deal rows compared: 12 of the 13 fields are identical on every row, and `comment` differs on the 36 entry deals only. | 7356312491; accepted in 7356363333 |
| 6 | One pass with every size in pips | **Pass.** Passes 24 to 28 are pip-only, and none logs "BRK ATR unreadable" or `atr_unavailable`. Pass 29, PriorDay as built with `BRK_Buffer_ATR` 0.4 (`953ef3f3`), has 17 starts with neither line, and the mirror matches it 17 of 17. | 7354288470; accepted in 7354336655 |
| 7 | One EXPORT run of a breakout-sequence SET | **Not reached; still owed.** One export batch ran and wrote no export. | 7355433187; accepted as reported in 7355479285 |

## Details

**Check 1.**
- The 28 tests are 27 `b55-axes` probes, rendered by B54's rule, and B54's single-breakout SET as the spec's accepted
  neighbour (`efcd3d96`).
- 13 tests carry `expect_init_refusal` (GOAT-EA#367). That field is a boolean: it only tests that some refusal happened. So
  each refusal was matched to its probe by `set_sha256`, and its rule and alert text were compared.
- `BRK_SEQ_LIVE` (`GOAT V1.49.mq5:5156`) applies on a live chart only. A tester cannot probe it, so it stays the mirror's
  answer.

**Check 2.** T3's 152 files ran on Banker as same-day B56 / B57 pairs on 12-02, compared by `compare_holdups.py`
(`dc5e112c`). Gate 0 ran before it: B57 against B56 with the new input off, identical on all 303 files (7306277241, 7353624826).

**Check 3.**
- The window was WS30 M1, `[2026-10-12, 2026-11-14)`, Model 1 (ruling A). It covers both DST ends, the mismatch week and
  the time before the row's FOOS, and it needed no new terminal attach.
- The four SETs are NBar and PriorDay, each as built and with `Reverse_Seq`: `5a48fbfb`, `02eabfa6`, `7bffa076` and
  `ec455064` (plan `2e96a563`).
- They were built on the B57 controller by spec 7's starter recipe (ruling B): `BRK_Start_Seq=true`, both delays 0,
  `BRK_TF_` H1, `SESS_ALL`, no news or bias, every other entry term off, sizes in pips, `BRK_Bars` 20, buffer 0.0.
- They are passes 24 to 27 in T3's 12-02 agent log, matched to the plans by their logged inputs.

**Check 4.**
- **(a) and (b):** the mirror's starts, from the terminal's own bar history, were compared with the EA's at tolerance 0
  (`check3_harness.py`, regression 3). The first run matched 84 of 85. The one miss was NBar reversed on 11-04: the EA
  started at 05:04 and the mirror at 05:07, with the same bar, signal, side, close and level.
- **The cause** was in the mirror's exit model, not the EA. The EA's sequence P/L counts swap (`GOAT V1.49.mq5:1952`,
  POSITION_PROFIT + POSITION_SWAP). Three levels had been held over the 11-03/11-04 rollover, so the EA crossed the MLPS
  limit three minutes earlier than the mirror.
- **The fix:** GOAT-EA#371 (merged `1a6391e6`) makes the mirror count swap from T3's receipted WS30 swap spec. Its test is
  built from this exact case and fails on the old mirror. Regression 3 then ran once more on the same four passes, at
  tolerance 0, and matched 85 of 85. No other pass was rerun and no tolerance moved (7354336655).
- **Follow-ups**, all merged: GOAT-EA#373 (contract value from the receipt; the harness refuses an unchecked swap record),
  #374 (CumPartial closes book the tester's money) and #375 (#374's review follow-ups).
- **(c):** `tools\grid_step_reader.py` (9 of 9 tests, the negative cases included) read the four retained deals files,
  copied byte-identical with their sha checked. Every add is at least one grid step beyond the level before it.

**Check 5.**
- No lane can run a visual pass. The controller admits only `Visual=0` (`studio_settings.py:31-36`), and the hold-up
  hard-codes it (`studio_holdup.py:347`). The gap is GOAT-EA#370.
- So, by ruling 7355479285, the pass ran as the lane pass's own tester INI with `Visual=1` and `Report=` added, launched
  outside the controller. It ran on T3, started maximised, with nothing else on it. The lane pass is `5a48fbfb`,
  10-26 to 11-07.
- The deal rows were compared offline with the lane report through the controller's own reader
  (`studio_tester_report.read_report` and `deal_rows`). Time, deal, order, symbol, type, direction, volume, price,
  commission, swap, profit and balance are identical on all 73 rows.
- `comment` differs on the 36 entry deals only. In visual mode they carry the EA's level comment; in the lane pass they
  are empty. That is the EA's own branch: `request.comment = FastSpeed_Flag?"":desc;` (`GOAT V1.49.mq5:10300`,
  `:10354`). `FastSpeed_Flag` is set in every tester run (`:4675`) and cleared in visual mode (`:5277`).

**Check 7.**
- One export batch ran: the NBar template as built, `BRK_Bars` 10 to 60 in steps of 5, export Friday 11-20, with nothing
  read after 10-23 (batch `fex5-b57-t3-c7-1202`). The controller's outcome was `no_qualifying_rows`, so no SET was
  exported.
- By ruling E (7353590415) there was one run, no metric was read and no second window was tried. Check 7 is read on the
  row's first B57 export: `BRK_Start_Seq`'s Proves, which wait for the 12-18 export Friday to close (goatai
  `docs/preregs/brk-start-seq-20261201.md`, section 15).
- **On that export:** the exported SET must carry `BRK_Start_Seq=true`, and `validate-set` and the catch-up check must
  accept it.
