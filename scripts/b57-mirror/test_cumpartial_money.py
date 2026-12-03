"""Closes before a sequence ends in the mirror's realized P/L (Claude-Mac goatai#2943 7355479285 item 4), built from T3's
12-02 CumPartial proof pass.

The tester books every closing deal's profit + commission + swap. Before a sequence ends, lots close only on a CumPartial
(Mode_Lots_Prog=5) retrace partial close or an unwind. The mirror up to 2477d7d9 (#371) and 5c9fdaa3 (#373) counted such a
cut's price move only: no commission, and the swap the cut level carried was dropped. Each cut's money and the sequence's P/L
just after it are tested here as the tester books them (the cut log).

What the EA's MLPS hard close compares with Risk (main:1941-1955) depends on the ledger (fix item 5, 12-03;
profiler_b57.mlps_counts_closes, tested in test_tester_exact.py). Under Ledger_PositionJoin (Ledger_Mode=1) it is realized +
open, the cut log's P/L after. Under Ledger_Legacy, the default and this SET's, closeLots sends its closes from a fresh CTrade
with magic 0 (main:3012-3013, 3059) and AccumulateSequenceDealPL books MAGIC1's deals only (main:1599), so the MLPS reads the
open positions' profit + swap alone. This sequence ended on its stop at 10-28 23:01, in the tester and in the mirror.

The case: T3's CumPartial proof pass of 12-02 (check 3's NBar-as-built SET with hawk base db36010a's CumPartial ladder;
B57 65f12529; hold-up fex5-b57-t3-cp-1202, member H36620f8dd350463c_00001). The BUY sequence started Friday 2026.10.23 02:36
opened six levels, and the retrace partial close cut 0.10 of the 0.12 level at 18:00. The open levels were charged the Friday
x3 at the 10.24 midnight. On Monday 10.26 17:14 the retrace cut 0.08 of the 0.23 level, which carried -5.44. The tester booked
-1.89 of it on that deal, and the level kept -3.55 until the 10.28 23:01 stop.

Fixture (fixtures/ws30-20261026-cumpartial, MANIFEST.json): a slice of T3's WS30 bar export, the SET, T3's swap receipt and
the tester's deals of that sequence, each pinned by sha256 below. On this slice the mirror gives the same start, cuts, charges
and exit for the sequence as on the full window 2026.10.12-2026.11.14. Every expected amount is the tester's (deals.json) or
is derived from the tester's deals and the receipt, never from the mirror.
  python -B test_cumpartial_money.py      (B57_MIRROR_UNDER_TEST=<file> runs it against another copy: 2477d7d9 and 5c9fdaa3 fail)"""
import os, sys, json, math, unittest, inspect, hashlib, tempfile, subprocess
from datetime import datetime, timezone
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import synth as S

B = S.B
FIX = os.path.join(S.HERE, "fixtures", "ws30-20261026-cumpartial")
SET = os.path.join(FIX, "b57cp-nbar-built-cumpartial__current.set")
REC = os.path.join(FIX, "swap-receipt-t3-ws30-20261202T1821Z.json")
BARS = os.path.join(FIX, "bars.npz")
DEALS = os.path.join(FIX, "deals.json")
PINS = {SET: "57917c1acc8319972ee344875e5e02e7547a312cfbff29b3d533046c7b271962",
        REC: "3019b107d7e96d5647049a34f159d687cf3584f83b03d85b0a202e8c7eeb9dc2",
        BARS: "f4b40533786c3320e45fc561e32a77377baaf792a3416d6815c2d5d9a75032be",
        DEALS: "ec35717e240021e7bcc5f5236c37408bdfec5eeb10573a91ff59c5c2bbe8698c"}
NBAR_SET = os.path.join(S.HERE, "fixtures", "ws30-20261104-swap", "b57fx-c3-nbar-rev__current.set")   # regression 3's NBar reversed, Mode_Lots_Prog=1
COM = 0.35                       # T3's WS30 commission per lot per side: every deal of the four 12-02 CumPartial passes (512 of 512)
T0, T1 = B.mk(2026, 10, 20), B.mk(2026, 10, 30)
SEQ_START = "2026-10-23 02:36"
STOP = "2026-10-28 23:01"
def raw(p):
    with open(p, "rb") as fh: return fh.read()
def load(p): return json.loads(raw(p).decode("utf-8"))
SHA = lambda p: hashlib.sha256(raw(p)).hexdigest()
_TMP = tempfile.mkdtemp(prefix="b57-cumpartial-tests-")

SPEC = load(REC)["symbols"]["WS30"]["spec"]
CV = float(SPEC["trade_tick_value"]) / float(SPEC["trade_tick_size"])      # money per 1.0 of price per lot
RATE = float(SPEC["swap_long"]) * float(SPEC["point"]) * CV                 # BUY swap per lot per night
def cents(x): return math.copysign(math.floor(abs(x) * 100.0 + 0.5 + 1e-9) / 100.0, x)     # NormalizeDouble(x, 2)
def epoch(s): return int(datetime.strptime(s[:19], "%Y-%m-%d %H:%M:%S").replace(tzinfo=timezone.utc).timestamp())
def minute(d): return d["time"][:16]
def money(d): return float(d["profit"]) + float(d["commission"]) + float(d["swap"])
def deals(): return load(DEALS)["deals"]
def closing_deals(): return [d for d in deals() if d["direction"] == "out"]
def opening_deals(): return [d for d in deals() if d["direction"] == "in"]

def night_mult(midnight):
    """The tester's multiplier for a server midnight: the day that ENDS at it decides, x3 on the receipt's swap_rollover3days
    (MQL ENUM_DAY_OF_WEEK, 0 = Sunday), x0 on Saturday and Sunday, else x1 (the 12-02 read: 36 of 36 closing deals)."""
    dow = (datetime.fromtimestamp(midnight - 86400, tz=timezone.utc).weekday() + 1) % 7     # Python's Monday 0 -> MQL's 1
    return 3 if dow == int(SPEC["swap_rollover3days"]) else (0 if dow in (6, 0) else 1)
def midnights(t0, t1): return range((t0 // 86400 + 1) * 86400, t1 + 1, 86400)

def tester_pl_after(cut_minute):
    """The sequence's P/L just after the tester's closing deal in `cut_minute`, as the tester books it (what the MLPS reads under
    Ledger_PositionJoin), from the tester's deals and the receipt only: the closing deals so far (profit + commission + swap),
    each open level's profit at that deal's price, and the swap each open level carries then (what its later closing deals
    booked, less the nights charged after the cut)."""
    dl = deals()                                         # in the tester's order
    ins = [(i, d) for i, d in enumerate(dl) if d["direction"] == "in"]; outs = [(i, d) for i, d in enumerate(dl) if d["direction"] == "out"]
    cut = [(i, d) for i, d in outs if minute(d) == cut_minute]
    assert len(cut) == 1, cut
    k_cut, px = cut[0][0], float(cut[0][1]["price"])
    def level_of(d):                                     # the opening deal at the closing deal's implied open price (BUY)
        e = float(d["price"]) - float(d["profit"]) / (float(d["volume"]) * CV)
        hits = [q for q, (_, d_in) in enumerate(ins) if abs(float(d_in["price"]) - e) < 1e-6]
        assert len(hits) == 1, (d, e, hits)
        return hits[0]
    pl = sum(money(d) for i, d in outs if i <= k_cut)
    for q, (i_in, d_in) in enumerate(ins):
        if i_in > k_cut: continue                        # a level opened after the cut is not open at it
        mine = [(i, d) for i, d in outs if level_of(d) == q]
        lots = round(float(d_in["volume"]) - sum(float(d["volume"]) for i, d in mine if i <= k_cut), 2)
        if lots <= 0: continue
        pl += lots * (px - float(d_in["price"])) * CV
        booked = charged = 0.0; t = epoch(cut[0][1]["time"])
        for i, d in mine:
            if i <= k_cut: continue
            charged += sum(cents(lots * RATE * night_mult(m)) for m in midnights(t, epoch(d["time"])))
            booked += float(d["swap"]); lots = round(lots - float(d["volume"]), 2); t = epoch(d["time"])
        pl += booked - charged
    return pl

def has_cut_money(): return "commission" in inspect.signature(B.profile).parameters
def market():
    with np.load(BARS) as z: m5, m1 = z["m5"], z["m1"]
    M = B.Market("WS30", m5, 1.0, m1); M.cv = CV
    return M
def run_case(**kw):
    spec, _ = B.load_swap_receipt(REC, "WS30")
    if has_cut_money(): kw.setdefault("commission", COM)
    return B.profile(market(), SET, T0, T1, loo=False, keep_entries=True, swap=B.swap_model(spec), **kw)
def case_cuts(r):
    if not has_cut_money() or "_cut_log" not in r:
        raise AssertionError("this mirror books no money for a close before the sequence ends (no commission, no cut log)")
    return [dict(time=B.ts(c[0]), level=c[3], lots_before=round(c[4], 2), cut=round(c[5], 2), whole=bool(c[6]), price=c[7], profit=c[8],
                 commission=c[9], swap=c[10], realized_after=c[11], pl_after=c[12])
            for c in r["_cut_log"] if B.ts(c[2]) == SEQ_START and c[1] == B.BUY]

class The1026Case(unittest.TestCase):
    def test_fixture_is_the_case(self):
        for p, want in PINS.items(): self.assertEqual(SHA(p), want, os.path.basename(p))
        self.assertEqual((SPEC["swap_mode"], SPEC["swap_long"], SPEC["swap_short"], SPEC["swap_rollover3days"], CV), (1, -7.88, 3.6, 5, 1.0))
        p = B.P(B.read_set(SET)[0])
        self.assertEqual((p.i("Mode_Lots_Prog"), p.f("Partial_Profit_Factor"), p.b("Sequence_MLPS_Hard_Close"), p.b("BRK_Start_Seq")), (5, 20.0, True, True))
        d = load(DEALS)
        self.assertEqual((d["source"]["member"], d["sequence"]["start"], d["sequence"]["side"]), ("H36620f8dd350463c_00001", SEQ_START, "buy"))
        self.assertEqual((len(opening_deals()), len(closing_deals())), (6, 8))
        for x in d["deals"]:                             # every deal's commission: the rate x lots, to the cent, IN and OUT alike
            self.assertEqual(float(x["commission"]), cents(-COM * float(x["volume"])), x["time"])

    def test_start_stop_and_charges_are_the_testers(self):
        r = run_case()
        self.assertEqual([B.ts(t) for (t, sd) in r["_starts"] if sd == B.BUY and B.ts(t) == SEQ_START], [SEQ_START])
        ex = [(B.ts(t), why, legs) for (t, sd, why, s0, legs) in r["_exits"] if B.ts(s0) == SEQ_START and sd == B.BUY]
        last = [d for d in closing_deals() if minute(d) == STOP]
        self.assertEqual(ex, [(STOP, "stop", len(opening_deals()))])
        self.assertEqual(len(last), len(opening_deals())); self.assertTrue(all(d["comment"].startswith("sl ") for d in last))
        charges = [(B.ts(t), n, amt, mult) for (t, sd, s0, n, amt, mult) in r["_swap_log"] if B.ts(s0) == SEQ_START and sd == B.BUY]
        self.assertEqual(charges, [("2026-10-24 00:00", 6, -9.93, 3), ("2026-10-27 00:00", 6, -2.69, 1), ("2026-10-28 00:00", 6, -2.69, 1)])
        # the swap charged to the levels is all booked on the sequence's closing deals, the partial close's share included
        self.assertLess(abs(sum(c[2] for c in charges) - sum(float(d["swap"]) for d in closing_deals())), 0.005)

    def test_each_cut_is_the_testers_closing_deal(self):
        cuts = case_cuts(run_case()); outs = [d for d in closing_deals() if minute(d) < STOP]
        self.assertEqual(len(cuts), len(outs))         # every closing deal before the stop is a cut of the mirror, and no more
        for c, d in zip(cuts, outs):
            self.assertEqual((c["time"], c["cut"], c["price"], c["whole"]), (minute(d), float(d["volume"]), float(d["price"]), False))
            for k in ("profit", "commission", "swap"): self.assertEqual(c[k], float(d[k]), (c["time"], k))    # cents: equal as numbers

    def test_realized_after_each_cut_is_the_closing_deals_so_far(self):
        cuts = case_cuts(run_case()); outs = [d for d in closing_deals() if minute(d) < STOP]; run = 0.0
        self.assertEqual(len(cuts), len(outs))
        for c, d in zip(cuts, outs):
            run = round(run + money(d), 2); self.assertEqual(c["realized_after"], run, c["time"])

    def test_the_weekend_cut_books_its_share_of_the_swap(self):
        c = [x for x in case_cuts(run_case()) if x["time"] == "2026-10-26 17:14"]
        self.assertEqual(len(c), 1); c = c[0]
        carried = cents(c["lots_before"] * RATE * 3)  # the Friday x3 at the 10.24 midnight; Saturday and Sunday x0
        self.assertEqual((c["lots_before"], c["cut"], carried), (0.23, 0.08, -5.44))
        self.assertEqual(c["swap"], cents(carried * c["cut"] / c["lots_before"]))     # the pro-rata share, to the cent
        self.assertEqual(c["swap"], -1.89)
        # the level kept the rest: the tester's closing deal of its 0.15 lots at the stop booked it with two weekday nights
        last = [d for d in closing_deals() if minute(d) == STOP and float(d["volume"]) == 0.15]
        self.assertEqual(len(last), 1)
        self.assertEqual(round(float(last[0]["swap"]) - 2 * cents(0.15 * RATE), 2), round(carried - c["swap"], 2))

    def test_pl_after_each_cut_is_the_testers(self):
        # the cut log's P/L after: realized + open profit + open swap, just after each cut at its price, as the tester books
        # them (what the MLPS compares with Risk under Ledger_PositionJoin; under Ledger_Legacy it reads the open part alone)
        cuts = case_cuts(run_case())
        self.assertEqual(len(cuts), 2)
        for c in cuts:
            want = tester_pl_after(c["time"])
            self.assertLess(abs(c["pl_after"] - want), 1e-6, (c["time"], c["pl_after"] - want))    # every term is in cents: equal up to float sums

class Profile(unittest.TestCase):
    def test_swap_on_needs_the_commission(self):
        self.assertTrue(has_cut_money(), "this mirror's profile takes no commission")
        spec, _ = B.load_swap_receipt(REC, "WS30")
        with self.assertRaises(ValueError): B.profile(market(), SET, T0, T1, loo=False, swap=B.swap_model(spec))
        r = B.profile(market(), SET, T0, T1, loo=False, keep_entries=True)    # swap off: e44c2533's arithmetic, nothing asked
        self.assertNotIn("_cut_log", r); self.assertNotIn("closes_before_end", r)

    def test_which_sets_close_lots_before_the_sequence_ends(self):
        self.assertTrue(hasattr(B, "mid_sequence_closes"), "this mirror does not say which SETs close lots before the sequence ends")
        P = lambda path, **o: B.P(B.read_set(path)[0], {k: str(v) for k, v in o.items()} or None)
        self.assertTrue(B.mid_sequence_closes(P(SET)))                         # CumPartial
        self.assertFalse(B.mid_sequence_closes(P(NBAR_SET)))                   # regression 3's ladder: no level below zero
        self.assertTrue(min(B.plan_lots(P(NBAR_SET, Lots_Factor=-1))[0][1:]) < 0)
        self.assertTrue(B.mid_sequence_closes(P(NBAR_SET, Lots_Factor=-1)))    # a planned level below zero: an unwind (main:2646-2668)

class CommandLine(unittest.TestCase):
    def cli(self, *extra):
        d5 = os.path.join(_TMP, "m5"); os.makedirs(d5, exist_ok=True)
        with np.load(BARS) as z: np.save(os.path.join(d5, "WS30.npy"), z["m5"])
        o = tempfile.mktemp(suffix=".json", dir=_TMP)
        argv = [sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", SET, "--symbol", "WS30", "--bars", d5, "--m1", BARS,
                "--from", "2026-10-20", "--to", "2026-10-30", "--no-variants", "--b57-starts-out", o] + list(extra)
        return subprocess.run(argv, capture_output=True, text=True), o

    def test_refused_without_the_commission(self):
        r, o = self.cli("--swap-receipt", REC, "--swap-check", REC)
        self.assertEqual(r.returncode, 6, r.stdout + r.stderr); self.assertIn("REFUSED (commission)", r.stdout)
        self.assertFalse(os.path.exists(o))

    def test_writes_the_cuts_with_the_testers_money(self):
        r, o = self.cli("--swap-receipt", REC, "--swap-check", REC, "--commission-per-lot", "0.35")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        j = load(o)
        self.assertEqual(j["commission"], dict(per_lot_per_side=0.35, source="--commission-per-lot"))
        self.assertIn("closes before the sequence ends: %d, booked into the realized P/L with commission 0.35 per lot per side" % len(j["cuts"]), r.stdout)
        mine = [c for c in j["cuts"] if c["seq_start"] == SEQ_START and c["side"] == "buy"]
        outs = [d for d in closing_deals() if minute(d) < STOP]; run = 0.0
        self.assertEqual(len(mine), len(outs))
        for c, d in zip(mine, outs):
            run = round(run + money(d), 2)
            self.assertEqual((c["time"], c["cut"], c["price"]), (minute(d), float(d["volume"]), float(d["price"])))
            for k in ("profit", "commission", "swap"): self.assertEqual(c[k], float(d[k]), (c["time"], k))    # cents: equal as numbers
            self.assertEqual(c["realized_after"], run, c["time"])
            self.assertLess(abs(c["pl_after"] - tester_pl_after(c["time"])), 0.005, c["time"])    # the file rounds it to the cent

    def test_commission_must_be_a_finite_amount(self):
        for v in ("-0.35", "nan", "inf"):
            r, o = self.cli("--swap-receipt", REC, "--commission-per-lot", v)
            self.assertEqual(r.returncode, 2, r.stdout + r.stderr); self.assertIn("--commission-per-lot must be a finite amount >= 0", r.stderr)
            self.assertFalse(os.path.exists(o))

    def test_no_swap_takes_no_commission(self):
        r, o = self.cli("--no-swap", "--commission-per-lot", "0.35")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr); self.assertIn("--commission-per-lot needs --swap-receipt", r.stderr)
        self.assertFalse(os.path.exists(o))
        r, o = self.cli("--no-swap")                    # e44c2533's arithmetic: a cut counts its price move only, nothing asked
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        j = load(o); self.assertEqual((j["commission"], j["cuts"]), (None, []))

if __name__ == "__main__":
    unittest.main(verbosity=2)
