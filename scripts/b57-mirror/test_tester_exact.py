"""Unit tests of the B57 mirror's tester-exact rules, fix items 2, 3 and 5 (Claude-Mac goatai#2943 7365561752 item 1,
7370692163 item 3), on synthetic bars (synth.py). Offline.
    python -I -B test_tester_exact.py        (unittest; exit 0 = all pass)

Each rule is read twice: the rule's own function (trail_stop, modify_refused, tester_spread, mlps_counts_closes) on the cases
T3's 12-03 checks showed, and the engine on a synthetic path where that rule alone decides how the first sequence ends. The
same path run by e44c2533 (PIN), and by this mirror with the switch off, ends the other way: the rules run on the B57 path
only (tester_exact = GoatBrkSeqOn), so a switch-off SET keeps e44c2533's statements.

Scenario times are server time on Wed 2026-08-05 (W). The 08:00-10:00 H1 bars give a 3-bar channel of 1.09999-1.10001
(BRK_Mode=1, BRK_TF_=60, BRK_Bars=3); a level set at 10:59 closes the 10:00 bar outside it and the sequence starts at the
11:00 bar's first tick. The spread field is 5 points; 1 pip = 0.0001."""
import os, sys, unittest
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
from synth import PIN, B, Path, market, write_set, run, hm, MON, PT

W = MON + 2 * 86400
def at(day, h, m=0): return day + h * 3600 + m * 60
def bar(m1, t): return int(np.searchsorted(m1["time"], t))
def first_exit(r):
    t, side, why, start_t, legs = r["_exits"][0]
    return (hm(t), "BUY" if side == B.BUY else "SELL", why)
def three(m1, over):
    """The B57 path, e44c2533, and this mirror with the switch off, on the same bars and SET."""
    return (run(B, market(B, m1), write_set(over)), run(PIN, market(PIN, m1), write_set(over)),
            run(B, market(B, m1), write_set(over, ("BRK_Start_Seq",))))

class TrailStop(unittest.TestCase):
    """Item 2: a trailing step sends NormalizeDouble(bid - Size_TSL, _Digits), clamped to NormalizeDouble(bid - _Point,
    _Digits) (main:2940/2948; a sell's from the ask, main:2970/2978)."""
    def test_rounded_to_the_digits(self):
        tsl = 2.44 * 10 * PT                                                       # TSL_Size=2.44 pips: 0.000244
        self.assertEqual(B.trail_stop(B.BUY, 1.10180, tsl, PT, 5), 1.10156)        # 1.101556 -> 1.10156
        self.assertEqual(B.trail_stop(B.SELL, 1.10180, tsl, PT, 5), 1.10204)       # 1.102044 -> 1.10204
        self.assertEqual(B.trail_stop(B.BUY, 1.10100, 0.000024, PT, 5), 1.10098)   # 1.100976 -> 1.10098
        self.assertEqual(B.trail_stop(B.SELL, 1.10100, 0.000024, PT, 5), 1.10102)
        self.assertEqual(B.trail_stop(B.BUY, 155.123, 0.0237, 0.001, 3), 155.099)  # 3 digits: 155.0993 -> 155.099
    def test_clamped_one_point_from_the_quote(self):
        # a size under a point rounds onto the quote itself: the clamp sends one point away, never the quote or beyond
        self.assertEqual(B.trail_stop(B.BUY, 1.10100, 0.000004, PT, 5), 1.10099)
        self.assertEqual(B.trail_stop(B.SELL, 1.10100, 0.000004, PT, 5), 1.10101)
        self.assertEqual(B.trail_stop(B.BUY, 1.10100, 0.0, PT, 5), 1.10099)
    def test_always_a_price_of_the_digits(self):
        rng = np.random.default_rng(20261203)
        for _ in range(2000):
            q = round(float(rng.uniform(0.5, 2.0)), 5); tsl = float(rng.uniform(0.0, 0.003))
            for side in (B.BUY, B.SELL):
                x = B.trail_stop(side, q, tsl, PT, 5)
                self.assertEqual(x, round(x, 5))
                self.assertTrue(x < q if side == B.BUY else x > q, (side, q, tsl, x))
    def test_engine_stop_on_the_rounded_level(self):
        # BUY at 11:00 (ask 1.10105; lock 1.10155, TP 1.10205), TSL_Size=2.44. The 11:02 bar: 1.10100, 1.10099, high 1.10180,
        # close 1.10156. At the high the trail sends 1.10156 (1.101556 rounded); the close at 1.10156 stops the sequence.
        # e44c2533 keeps 1.101556: the close is above it, and its stop comes at 11:03 on the bar's low (1.10155).
        p = Path(); p.set_level(at(W, 10, 59), 1.10100); p.set_level(at(W, 11, 2), 1.10156)
        m1 = p.build(); m1["high"][bar(m1, at(W, 11, 2))] = 1.10180
        rb, rp, ro = three(m1, {"TSL_Size": 2.44})
        self.assertEqual(first_exit(rb), ("2026.08.05 11:02", "BUY", "stop"))
        self.assertEqual(first_exit(rp), ("2026.08.05 11:03", "BUY", "stop"))
        self.assertEqual(first_exit(ro), first_exit(rp))

class ModifyRefused(unittest.TestCase):
    """Item 3: the broker refuses a TP/SL rewrite with either on the wrong side of the market (stops level 0; the tester
    journals "failed modify ... [Invalid stops]"), and the positions keep their TP and SL."""
    def test_buy_reads_the_bid(self):
        f = lambda tp, sl: B.modify_refused(B.BUY, tp, sl, 1.10100, 1.10105)
        self.assertFalse(f(1.10200, 1.10000)); self.assertFalse(f(None, None)); self.assertFalse(f(1.10200, None)); self.assertFalse(f(None, 1.10000))
        self.assertFalse(f(1.10100, 1.10100))                     # at the bid: accepted
        self.assertTrue(f(1.10099, None))                         # TP under the bid
        self.assertTrue(f(None, 1.10101))                         # SL over the bid
        self.assertTrue(f(1.10099, 1.10101))
        self.assertFalse(f(1.10103, None))                        # TP between bid and ask: accepted (a buy reads the bid)
        self.assertTrue(f(1.10200, 1.10103))                      # SL between bid and ask: refused
    def test_sell_reads_the_ask(self):
        f = lambda tp, sl: B.modify_refused(B.SELL, tp, sl, 1.10100, 1.10105)
        self.assertFalse(f(1.10000, 1.10200)); self.assertFalse(f(None, None)); self.assertFalse(f(1.10105, 1.10105))
        self.assertTrue(f(1.10106, None))                         # TP over the ask
        self.assertTrue(f(None, 1.10104))                         # SL under the ask
        self.assertFalse(f(1.10102, None))                        # between bid and ask: accepted
    def test_engine_keeps_the_old_tp(self):
        # CumPartial (Mode_Lots_Prog=5, Lots_Exponent 2.2, Partial_Profit_Factor 20), TP = Lock = 12 pips from the average.
        # BUY 0.10 at 11:00 (1.10105); 11:11 adds 0.12 at 1.09895: average 1.0999045, TP 1.10110. 11:21 opens at 1.10100 (ask
        # 1.10105, the retrace level): the cut closes 0.04 of the 1.10105 level, the average falls to 1.09965 and UpdateLockTPSL
        # sends TP 1.10085, under the bid: refused, the positions keep 1.10110, hit at 11:30 (high 1.10111). e44c2533 moves the
        # TP to 1.10085 and takes it on the 11:21 bar's next tick.
        self.assertTrue(B.modify_refused(B.BUY, 1.10085, None, 1.10100, 1.10105))
        rb, rp, ro = three(cumpartial_path(), dict(CP, Lock_Profit_Size=12, TP_Pips=1))
        self.assertEqual(first_exit(rb), ("2026.08.05 11:30", "BUY", "tp"))
        self.assertEqual(first_exit(rp), ("2026.08.05 11:21", "BUY", "tp"))
        self.assertEqual(first_exit(ro), first_exit(rp))

CP = dict(Mode_Lots_Prog=5, Lots_Exponent=2.2, Lots_Factor=1.0, Partial_Profit_Factor=20, Grid_Factor=1.0)
def cumpartial_path(tail=None):
    p = Path()
    p.set_level(at(W, 10, 59), 1.10100)     # break: BUY at 11:00, ask 1.10105
    p.set_level(at(W, 11, 10), 1.09890)     # 11:11 opens at 1.09890: ask 1.09895 is 21 pips down, past the 20-pip grid: the add
    p.set_level(at(W, 11, 20), 1.10100)     # 11:21 opens at 1.10100: ask 1.10105, the retrace level: the partial close
    if tail: tail(p)
    else: p.set_level(at(W, 11, 30), 1.10110)
    return p.build()

class TesterSpread(unittest.TestCase):
    """Item 5 (a): the tester never quotes a zero spread field: it carries the last non-zero field forward."""
    def test_carry_forward(self):
        self.assertEqual(B.tester_spread(np.array([5, 0, 0, 7, 0, 3])).tolist(), [5, 5, 5, 7, 7, 3])
        self.assertEqual(B.tester_spread(np.array([0, 0, 4, 0])).tolist(), [0, 0, 4, 4])     # leading zeros: nothing before them
        self.assertEqual(B.tester_spread(np.array([0, 0])).tolist(), [0, 0])
        self.assertEqual(B.tester_spread(np.array([6, 2, 9])).tolist(), [6, 2, 9])
        self.assertEqual(B.tester_spread(np.array([], dtype=np.int64)).tolist(), [])
        self.assertEqual(B.tester_spread(np.array([5, 0])).dtype, np.int64)
    def test_engine_start_at_a_zero_field_minute(self):
        # The 11:00 bar's spread field is 0. The B57 path quotes 5 points: the BUY opens at 1.10105, TP 1.10205; the 11:03
        # high of 1.10202 only trails (stop 1.10152), and the close stops it. e44c2533 quotes 0: opens at 1.10100, TP 1.10200,
        # taken at the 11:03 high.
        p = Path(); p.set_level(at(W, 10, 59), 1.10100)
        m1 = p.build(); m1["spread"][bar(m1, at(W, 11, 0))] = 0; m1["high"][bar(m1, at(W, 11, 3))] = 1.10202
        rb, rp, ro = three(m1, {})
        self.assertEqual(first_exit(rb), ("2026.08.05 11:03", "BUY", "stop"))
        self.assertEqual(first_exit(rp), ("2026.08.05 11:03", "BUY", "tp"))
        self.assertEqual(first_exit(ro), first_exit(rp))

class TesterQuotes(unittest.TestCase):
    """Item 5 (b) and (c): every quote is a price of the symbol's digits: the ask (bid + spread x point, rounded), and the
    tick path generated from a bar whose stored price is not the double of its 5-digit value."""
    def test_ask_rounded(self):
        # SELL at 11:00 from 1.09898 (TP 1.09798, lock 1.09848). The 11:05 bar's low is 1.09793: bid + 5 points is
        # 1.0979800000000002 in floats, one ulp over the TP; the tester quotes the ask 1.09798 and takes the TP. e44c2533
        # misses it, trails to 1.09848 and stops on the bar's high.
        tp = round(1.09898 - 0.001, 5); low = 1.09793; spr = float(np.int64(5) * PT)
        self.assertEqual(tp, 1.09798); self.assertGreater(low + spr, tp); self.assertEqual(round(low + spr, 5), tp)
        p = Path(); p.set_level(at(W, 10, 59), 1.09898)
        m1 = p.build(); m1["low"][bar(m1, at(W, 11, 5))] = low
        rb, rp, ro = three(m1, {})
        self.assertEqual(first_exit(rb), ("2026.08.05 11:05", "SELL", "tp"))
        self.assertEqual(first_exit(rp), ("2026.08.05 11:05", "SELL", "stop"))
        self.assertEqual(first_exit(ro), first_exit(rp))
    def test_tick_path_rounded(self):
        # BUY at 11:00 (TP 1.10205). The 11:05 bar's stored high is 1.1020499999999998, one ulp under 1.10205 (T3's GBPUSD
        # M1 low of 10-20 17:31 read 1.3403800000000001). The tester's tick is 1.10205 and takes the TP; e44c2533 reads the
        # double, misses it, trails and stops on the close. Stored as 1.10205 exactly, both take the TP.
        off = float(np.nextafter(1.10205, 0)); self.assertNotEqual(off, 1.10205); self.assertEqual(round(off, 5), 1.10205)
        def bars(high):
            p = Path(); p.set_level(at(W, 10, 59), 1.10100)
            m1 = p.build(); m1["high"][bar(m1, at(W, 11, 5))] = high; return m1
        rb, rp, ro = three(bars(off), {})
        self.assertEqual(first_exit(rb), ("2026.08.05 11:05", "BUY", "tp"))
        self.assertEqual(first_exit(rp), ("2026.08.05 11:05", "BUY", "stop"))
        self.assertEqual(first_exit(ro), first_exit(rp))
        rb2, rp2, _ = three(bars(1.10205), {})
        self.assertEqual((first_exit(rb2), first_exit(rp2)), (first_exit(rb), ("2026.08.05 11:05", "BUY", "tp")))
    def test_signals_keep_the_stored_bars(self):
        # the rounding is the tick path's only: the break levels the evidence records read the stored bars
        p = Path(); p.set_level(at(W, 10, 59), 1.10100)
        m1 = p.build(); j = bar(m1, at(W, 9, 30)); m1["high"][j] = float(np.nextafter(1.10001, 2))
        rb = run(B, market(B, m1), write_set({}))
        self.assertEqual(rb["_b57_starts"][0]["level"], "1.10001")

class MlpsLedger(unittest.TestCase):
    """Item 5 (d): under Ledger_Legacy (the default, and an omitted input's value) the MLPS reads the open positions alone:
    closeLots closes from a fresh CTrade (magic 0, main:3012-3013, 3059) and AccumulateSequenceDealPL books MAGIC1's deals only
    (main:1599). Under Ledger_PositionJoin (Ledger_Mode=1) it also counts the closes before the sequence ends."""
    def test_reading(self):
        self.assertFalse(B.mlps_counts_closes(B.P({})))
        self.assertFalse(B.mlps_counts_closes(B.P({"Ledger_Mode": "0"})))
        self.assertTrue(B.mlps_counts_closes(B.P({"Ledger_Mode": "1"})))
        self.assertTrue(B.mlps_counts_closes(B.P({"Ledger_Mode": "1.0"})))
        self.assertNotIn("Ledger_Mode", B.DEFAULTS)                     # e44c2533's inputs untouched
    def test_engine_legacy_reads_open_only(self):
        # The CumPartial path with TP = Lock = 15 pips (no refusal, no trail), Risk 30, hard close. The 11:21 cut books
        # 0.04 x (1.10100 - 1.10105) = -0.20; then the open P/L is 0.06 x (bid - 1.10105) + 0.12 x (bid - 1.09895), x 100000.
        # The 11:40 bar falls to 1.09799 (low 1.09799) and stays flat there to 11:50: open -29.88, with the cut -30.08.
        # Legacy closes at 11:51 (low 1.09789: -31.68); PositionJoin and e44c2533 at 11:40.
        def tail(p):
            p.set_level(at(W, 11, 40), 1.09799); p.flat(at(W, 11, 41), at(W, 11, 51)); p.set_level(at(W, 11, 51), 1.09790)
        m1 = cumpartial_path(tail); m1["low"][bar(m1, at(W, 11, 40))] = 1.09799
        over = dict(CP, Lock_Profit_Size=15, TP_Pips=1, Risk=30, Sequence_MLPS_Hard_Close="true")
        rb, rp, ro = three(m1, over)
        self.assertEqual(first_exit(rb), ("2026.08.05 11:51", "BUY", "MLPS"))
        self.assertEqual(first_exit(run(B, market(B, m1), write_set(dict(over, Ledger_Mode=1)))), ("2026.08.05 11:40", "BUY", "MLPS"))
        self.assertEqual(first_exit(rp), ("2026.08.05 11:40", "BUY", "MLPS"))
        self.assertEqual(first_exit(ro), first_exit(rp))

if __name__ == "__main__":
    unittest.main(verbosity=2)
