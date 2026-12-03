"""The EA's event order at a broker close, in the B57 mirror (Claude-Mac goatai#2943 7375742815 ruling 2: the event-order fix in
its own pull request, with the GBPCAD 10-26 trace test and a negative case).

The rule. A broker stop or target fills on a tick. The EA ends that sequence only in OnTradeTransaction (b57:7453-7463), and the
tester runs OnTradeTransaction after the tick's OnTick. So the tick's trigger (OnTick b57:8422 -> SignalEntryTrigger b57:9220)
still reads the sequence as Active and Traded:
  - its own side does not start on that tick (!Seq.Active);
  - with Allow_Opposite_Seq=false, the other side does not either (Allow_Opposite_Seq || !Seq_other.Traded);
  - a start of the other side on that tick (Allow_Opposite_Seq=true) reads GetSize's ATR_Buf without a refresh, because a side
    is still active for GetSize there (main:10654-10683; fix item 4).
The held start comes at the next check. A close on a later tick of a bar changes nothing: on an M1 base the next check is the
next bar's first tick, after the close in either order. The rule runs on the B57 path only (tester_exact).

The case (fixtures/gbpcad-20261026-event-order, MANIFEST.json): (b) again's GBPCAD pass on T3, 12-03 (B57 65f12529, terminal64
/ metatester64 5.0.0.6230), with the frozen brkseq NBar M15 SET (Allow_Opposite_Seq=false). On 2026-10-26 the SELL sequence's
trailed stop was hit on 11:09's first tick (journal 11:09:00 "Sell Sequence Ended (Trade(s) closed)"), and the EA started the
next SELL at 11:10:00. The mirror up to 689e0de3 started it at 11:09, and its next start followed at 12:02 (the tester's:
12:54). The negative case is the same day's 12:53:40 close, inside its bar: the next start is at the next check, 12:54:00.

The fixture holds a slice of T3's export bars-t3-bagain-20261203 (GBPCAD and its conversion symbol USDCAD; M5 from 10-19, M1
from 10-23, to 10-27), the SET, the rows' swap receipt and T3's live read it is checked against, and the tester's own EA lines
of that pass on 10-26 (journal-gbpcad-20261026.log), each pinned by sha256 below. The run is the predictions' argv
(make_predictions.ps1 f52bf547: commission 3.3 per lot per side, per-time conversion through USDCAD) on [2026-10-26,
2026-10-27). On this slice the mirror up to 689e0de3 gives the same 10-26 starts as on the full window [2026-10-12, 2026-11-14)
(MANIFEST check 1). Every expected start is the tester's (the journal), compared through check3_harness at tolerance 0.

The synthetic cases (synth.py; Wed 2026-08-05, NBar H1, spread 5 points, 1 pip = 0.0001): a BUY starts at 11:00 (ask 1.10105,
TP 1.10205) and takes its profit at 12:00, when the 11:00 H1 bar is a new trigger bar. On the bar's first tick (a gap open) the
next start is held to 12:01; on a later tick of the bar nothing is held, and the start is at 12:01 as before. e44c2533 and the
switch-off SET start on the close's own tick.
  python -I -B test_event_order.py      (B57_MIRROR_UNDER_TEST=<file> runs it against another copy: 689e0de3 fails 6 of the 8,
                                         all but the pins and the later-tick case)"""
import os, sys, json, shutil, hashlib, tempfile, subprocess, unittest
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import synth as S
import check3_harness as H
from synth import PIN, B, Path, market, write_set, run, hm, MON, PT

FIX = os.path.join(S.HERE, "fixtures", "gbpcad-20261026-event-order")
SET = os.path.join(FIX, "brkseq-nbar-m15__current.set")
REC = os.path.join(FIX, "swap-receipt-t3-row23-20261202T2110Z.json")
CHK = os.path.join(FIX, "swap-receipt-t3-bagain-20261203T0949Z.json")
BARS = os.path.join(FIX, "bars.npz")
META = os.path.join(FIX, "meta.json")
JOURNAL = os.path.join(FIX, "journal-gbpcad-20261026.log")
PINS = {SET: "fb4727f081509282d589405b4d728df225fd9769f7a6600a465f16334745b8d3",
        REC: "126df68bc1c7ae2d180e7896eeb0c1fa44f2ad533526512d1bb650a6a6056de4",
        CHK: "4d0b89a9fb74f736d625c80982b2873c4084f30003ed92b0a6f26430395cf291",
        BARS: "7d5ef35290c16c1095719f0de16f4db59ef30591b2bb46f4bc3d0c7e805eceb8",
        META: "72162abfaa8c1cb714060f4fb8ba013aa83f2b21e8627b35ecc58e56004d7dca",
        JOURNAL: "47dfbf4aab9d3200799ae950f05ceeabcb0b54c8f686822b81c2902340229643"}
COM = "3.3"                      # the predictions' GBPCAD commission per lot per side (make_predictions.ps1 f52bf547)
DAY = "2026.10.26"
def raw(p):
    with open(p, "rb") as fh: return fh.read()
SHA = lambda p: hashlib.sha256(raw(p)).hexdigest()
_TMP = tempfile.mkdtemp(prefix="b57-event-order-tests-")
def on_day(xs): return [x for x in xs if x["time"].startswith(DAY)]
def journal(): return H.parse_journal(JOURNAL)[0]["lines"]

_RUN = {}
def case_run():
    """The predictions' argv on the slice [2026-10-26, 2026-10-27), run once: exit code, stdout, stderr and the starts file."""
    if not _RUN:
        d5 = os.path.join(_TMP, "m5"); os.makedirs(d5)
        with np.load(BARS) as z:
            np.save(os.path.join(d5, "GBPCAD.npy"), z["m5"]); np.save(os.path.join(d5, "USDCAD.npy"), z["USDCAD_m5"])
        shutil.copyfile(META, os.path.join(d5, "meta.json"))
        o = os.path.join(_TMP, "starts.json")
        argv = [sys.executable, "-I", "-B", "-X", "utf8", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", SET, "--symbol", "GBPCAD",
                "--bars", d5, "--m1", BARS, "--from", "2026-10-26", "--to", "2026-10-27", "--swap-receipt", REC, "--swap-check", CHK,
                "--commission-per-lot", COM, "--profit-conversion", "per-time", "--conversion-symbol", "USDCAD", "--no-variants", "--json",
                "--b57-starts-out", o]
        r = subprocess.run(argv, capture_output=True, text=True)
        _RUN.update(rc=r.returncode, out=r.stdout, err=r.stderr, starts=json.loads(raw(o).decode("utf-8")) if os.path.exists(o) else None)
    return _RUN

class The1026Case(unittest.TestCase):
    def ran(self):
        r = case_run()
        self.assertEqual(r["rc"], 0, (r["out"][-600:], r["err"][-600:]))
        return r

    def test_fixture_is_the_case(self):
        for p, want in PINS.items(): self.assertEqual(SHA(p), want, os.path.basename(p))
        p = B.P(B.read_set(SET)[0])
        self.assertEqual((p.b("BRK_Start_Seq"), p.i("BRK_Mode"), p.i("BRK_TF_"), p.b("Allow_Opposite_Seq")), (True, 1, 15, False))
        lines = journal()
        self.assertEqual([t for (t, x) in lines if "Sell Sequence Ended (Trade(s) closed)" in x],
                         ["2026.10.26 11:09:00", "2026.10.26 12:53:40", "2026.10.26 20:26:20"])
        self.assertEqual([t for (t, x) in lines if "Sell Sequence Started @" in x],
                         ["2026.10.26 08:30:00", "2026.10.26 11:10:00", "2026.10.26 12:54:00"])
        self.assertFalse([t for (t, x) in lines if "Buy Sequence" in x])

    def test_starts_are_the_testers(self):
        # The trace test: the mirror's 10-26 starts are the tester's evidence lines (check minute, signal, side, trigger bar, close
        # and level), at tolerance 0, through the harness's own comparison.
        r = self.ran()
        ea, _, _, _ = H.ea_events(journal())
        self.assertEqual([e["time"] + " " + e["side"] for e in ea], ["2026.10.26 08:30 SELL", "2026.10.26 11:10 SELL", "2026.10.26 12:54 SELL"])
        c = H.compare(on_day(r["starts"]["starts"]), ea, 0, False)
        self.assertEqual((c["mirror_starts"], c["ea_starts"], c["matched"], c["mirror_only"], c["ea_only"], c["close_or_level_differ"]),
                         (3, 3, 3, [], [], []))
        self.assertTrue(c["match"])

    def test_the_stop_on_the_first_tick_holds_the_start(self):
        r = self.ran()
        self.assertEqual(r["starts"].get("held_starts"), [dict(time="2026.10.26 11:09", tick=0, side="SELL")])
        self.assertEqual(json.loads(r["out"])["b57_start_path"].get("held_by_broker_close"), 1)
        mine = {x["time"]: x for x in on_day(r["starts"]["starts"])}
        self.assertNotIn("2026.10.26 11:09", mine)
        self.assertEqual((mine["2026.10.26 11:10"]["side"], mine["2026.10.26 11:10"]["bar"]), ("SELL", "2026.10.26 10:45"))

    def test_a_close_inside_its_bar_holds_nothing(self):
        # The negative case: the 12:53:40 close is on a later tick of the 12:53 bar. The next check is 12:54:00, the first after
        # the close in either order, and the start is there with nothing held.
        r = self.ran()
        mine = {x["time"]: x for x in on_day(r["starts"]["starts"])}
        self.assertEqual((mine["2026.10.26 12:54"]["side"], mine["2026.10.26 12:54"]["bar"]), ("SELL", "2026.10.26 12:30"))
        self.assertEqual([h for h in r["starts"].get("held_starts", []) if h["time"] >= "2026.10.26 12:00"], [])

# ---- synthetic cases -------------------------------------------------------------------------------------------------------
W = MON + 2 * 86400                                            # Wed 2026-08-05
def at(h, m=0): return W + h * 3600 + m * 60
def bar(m1, t): return int(np.searchsorted(m1["time"], t))
def side(sd): return "BUY" if sd == B.BUY else "SELL"
def starts(r): return [(hm(t), side(sd)) for t, sd in r["_starts"]]
def first_exit(r):
    t, sd, why, s0, legs = r["_exits"][0]
    return (hm(t), side(sd), why)
def held(r): return [(hm(t), k, side(sd)) for t, k, sd in r.get("_held_starts", [])]

def tp_path(close_1100, tp="12:00 first tick"):
    """BUY at 11:00: the 10:00 H1 bar breaks up (ask 1.10105, TP 1.10205). From 11:30 the level is close_1100, where the 11:00 H1
    bar closes: above 08:00-10:00 (high 1.10101) a new BUY trigger bar, below it (low 1.09999) a SELL one, from the 12:00 checks.
    tp: "12:00 first tick", the 12:00 bar opens at 1.10210 (a gap) and the TP fills on its first tick; "12:00 later tick", the
    12:00 bar opens at the level and its high, 1.10210, takes the TP on its third tick; "11:59", the 11:59 bar's high does."""
    p = Path(); p.set_level(at(10, 59), 1.10100); p.set_level(at(11, 30), close_1100)
    m1 = p.build()
    if tp == "12:00 first tick":
        i = bar(m1, at(12, 0)); m1["open"][i] = 1.10210; m1["high"][i] = round(max(1.10210, m1["close"][i]) + PT, 5)
    elif tp == "12:00 later tick": m1["high"][bar(m1, at(12, 0))] = 1.10210
    elif tp == "11:59": m1["high"][bar(m1, at(11, 59))] = 1.10210
    else: raise ValueError(tp)
    return m1
def three(m1, over=None):
    """The B57 path, e44c2533, and this mirror with the switch off, on the same bars and SET."""
    return (run(B, market(B, m1), write_set(over)), run(PIN, market(PIN, m1), write_set(over)),
            run(B, market(B, m1), write_set(over, ("BRK_Start_Seq",))))
def start_atr(m1, over):
    """run_engine's start_atr log on the B57 path: (check minute, tick, side, the ATR the attempt read, refreshed there)."""
    d, _ = B.read_set(write_set(over)); p = B.P(d); C = B.Checks(market(B, m1), p, MON + 86400, MON + 11 * 86400, [])
    out = B.run_engine(C, p, C.comb(B.BUY), C.comb(B.SELL))
    return [(hm(t), k, side(sd), a, fresh) for (t, k, sd, a, fresh, closed) in out.get("start_atr", [])]

class SameSide(unittest.TestCase):
    """The side the broker closed does not start again on that tick (!Seq.Active); the next check starts it."""
    def test_close_on_the_first_tick_holds_the_start(self):
        rb, rp, ro = three(tp_path(1.10120))
        self.assertEqual(first_exit(rb), ("2026.08.05 12:00", "BUY", "tp"))
        self.assertEqual(starts(rb), [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:01", "BUY")])
        self.assertEqual(held(rb), [("2026.08.05 12:00", 0, "BUY")])
        self.assertEqual(rb["b57_start_path"].get("held_by_broker_close"), 1)
        for r in (rp, ro):                                     # e44c2533 and the switch-off SET: on the close's own tick
            self.assertEqual(first_exit(r), ("2026.08.05 12:00", "BUY", "tp"))
            self.assertEqual(starts(r)[:2], [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:00", "BUY")])
            self.assertEqual(held(r), [])

    def test_close_on_a_later_tick_holds_nothing(self):
        # The negative case: the TP fills on the 12:00 bar's third tick. Its first tick saw the sequence open, so the next check
        # is 12:01 whatever the order, and every copy starts there.
        rb, rp, ro = three(tp_path(1.10120, "12:00 later tick"))
        self.assertEqual(first_exit(rb), ("2026.08.05 12:00", "BUY", "tp"))
        self.assertEqual(starts(rb), [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:01", "BUY")])
        self.assertEqual(held(rb), [])
        self.assertNotIn("held_by_broker_close", rb["b57_start_path"])
        for r in (rp, ro):
            self.assertEqual(first_exit(r), ("2026.08.05 12:00", "BUY", "tp"))
            self.assertEqual(starts(r)[:2], [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:01", "BUY")])

class OtherSide(unittest.TestCase):
    """The 11:00 H1 bar closes below the channel: a SELL trigger bar from 12:00, while the BUY runs to its 12:00 TP."""
    def test_held_without_allow_opposite(self):
        # Allow_Opposite_Seq=false: the BUY the broker closed is still Traded for this tick's SELL test, so the SELL waits for 12:01.
        rb, rp, ro = three(tp_path(1.09950), {"Allow_Opposite_Seq": "false"})
        self.assertEqual(first_exit(rb), ("2026.08.05 12:00", "BUY", "tp"))
        self.assertEqual(starts(rb), [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:01", "SELL")])
        self.assertEqual(held(rb), [("2026.08.05 12:00", 0, "SELL")])
        for r in (rp, ro):
            self.assertEqual(starts(r)[:2], [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:00", "SELL")])
            self.assertEqual(held(r), [])

    def test_allow_opposite_starts_on_the_tick_without_a_refresh(self):
        # Allow_Opposite_Seq=true with an ATR-sized grid (Grid_Size=-2, ATR on M5, so GetSize reads ATR_Buf): the SELL starts on
        # the tick the broker took the BUY's profit, and GetSize still sees the BUY active there, so the SELL keeps the value the
        # BUY's 11:00 start read. When the BUY's profit is taken inside the 11:59 bar instead, nothing is active at 12:00 and the
        # SELL's start refreshes ATR_Buf on its new quote.
        over = {"Allow_Opposite_Seq": "true", "Grid_Size": -2}
        on_tick = start_atr(tp_path(1.09950), over)
        self.assertEqual([x[:3] + x[4:] for x in on_tick], [("2026.08.05 11:00", 0, "BUY", True), ("2026.08.05 12:00", 0, "SELL", False)])
        self.assertEqual(on_tick[1][3], on_tick[0][3])
        before = start_atr(tp_path(1.09950, "11:59"), over)
        self.assertEqual([x[:3] + x[4:] for x in before], [("2026.08.05 11:00", 0, "BUY", True), ("2026.08.05 12:00", 0, "SELL", True)])
        self.assertNotEqual(before[1][3], before[0][3])
        rb = run(B, market(B, tp_path(1.09950)), write_set(over))
        self.assertEqual(starts(rb), [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:00", "SELL")])
        self.assertEqual(held(rb), [])

if __name__ == "__main__":
    unittest.main(verbosity=2)
