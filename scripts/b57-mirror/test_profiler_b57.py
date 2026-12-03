"""Unit tests of the B57 start-path mirror on synthetic bars (synth.py). Offline.
    python -I -B test_profiler_b57.py        (unittest; exit 0 = all pass)

Scenario times are server time on Wed 2026-08-05 (W) and Thu 2026-08-06 (TH); levels in price, 1 pip = 0.0001."""
import os, sys, unittest
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
import synth as S
from synth import PIN, B, Path, market, write_set, run, canon, hm, MON

W = MON + 2 * 86400; TH = MON + 3 * 86400
def at(day, h, m=0): return day + h * 3600 + m * 60

def starts(r): return [(hm(t), "BUY" if sd == 0 else "SELL") for t, sd in r["_starts"]]
def b57(r): return [(x["time"], x["signal"], x["side"], x["bar"]) for x in r["_b57_starts"]]
def engine(m1, over, unavailable_before=None):
    """run_engine on the B57 path, read directly (its b57 log and start_atr). With unavailable_before, every start attempt of a
    check before that time finds no ATR (NaN: GetSize's ATR_Buf empty, CopyBuffer has nothing yet), injected at Checks.atr0
    because synthetic bars always hold the forming bar's history."""
    d, _ = B.read_set(write_set(over)); p = B.P(d); C = B.Checks(market(B, m1), p, MON + 86400, MON + 11 * 86400, [])
    if unavailable_before is not None:
        real = C.atr0
        C.atr0 = lambda i, ticks: float("nan") if int(C.T[i]) < unavailable_before else real(i, ticks)
    return B.run_engine(C, p, C.comb(B.BUY), C.comb(B.SELL))

# ---- scenario 1: NBar H1, a sequence that takes its profit one minute into the bar after the break -------------------
def stale_path():
    p = Path()
    p.set_level(at(W, 10, 59), 1.10100)     # trigger bar 10:00 closes above the 3-bar channel (high 1.10001)
    p.set_level(at(W, 11, 1), 1.10300)      # 11:01: the 11:00 start (ask 1.10105, TP 1.10205) takes its profit
    return p.build()                        # the 11:00 bar closes 1.10300 above 08:00-10:00 (high 1.10101): a new break bar

# ---- scenario 2: PriorDay M15, two up-crosses and two down-crosses on W, one up-cross on TH ---------------------------
def pday_path():
    p = Path()
    for (h0, up) in ((10, True), (11, True), (12, False), (13, False)):
        p.set_level(at(W, h0, 14), 1.10050 if up else 1.09900)    # the M15 bar h0:00 closes across Tue's high/low (1.10001/1.09999)
        p.set_level(at(W, h0, 16), 1.10200 if up else 1.09750)    # the sequence started at h0:15 takes its 10-pip profit
        p.set_level(at(W, h0, 17), 1.10000)                       # back inside the prior day's range
    p.set_level(at(TH, 10, 14), 1.10250)                          # TH: crosses W's high (1.10201)
    p.set_level(at(TH, 10, 16), 1.10400); p.set_level(at(TH, 10, 17), 1.10000)
    return p.build()
PDAY = dict(BRK_Mode=2, BRK_TF_=15)

class SwitchAndRefusals(unittest.TestCase):
    def test_switch_reading(self):
        self.assertTrue(B.b57_seq_on(B.P(dict(BRK_Start_Seq="true", Engine_Mode=0, BRK_Mode=1))))
        self.assertFalse(B.b57_seq_on(B.P(dict(Engine_Mode=0, BRK_Mode=1))))                        # absent = false (defs:1016)
        self.assertFalse(B.b57_seq_on(B.P(dict(BRK_Start_Seq="false", Engine_Mode=0, BRK_Mode=1))))
        self.assertNotIn("BRK_Start_Seq", B.DEFAULTS)                                                # e44c2533's inputs untouched
    def test_oninit_refusals(self):
        M = market(B, stale_path())
        cases = [({"Delay_Trade": 1}, (), "Delay_Trade=0 and Delay_Trade_Live=0"),
                 ({}, ("Delay_Trade", "Delay_Trade_Live"), "Delay_Trade=0 and Delay_Trade_Live=0"),   # the EA defaults are 1
                 ({"Engine_Mode": 1, "Single_SL_ATR": 1.0}, (), "needs the grid engine"),
                 ({"BRK_Mode": 0}, (), "needs a breakout mode"),
                 ({"BRK_Bars": 1}, (), "BRK_Bars must be between 2 and 500"),
                 ({"BRK_Buffer_ATR": 6.0}, (), "BRK_Buffer_ATR must be between 0 and 5"),
                 ({"BRK_Mode": 2, "BRK_TF_": 1440}, (), "needs a trigger timeframe below D1"),
                 ({"ORB_Mode": 1}, (), "ORB_Mode needs the single-trade engine")]
        for over, drop, text in cases:
            with self.assertRaises(B.B57InitRefused, msg=str(over)) as cm: run(B, M, write_set(over, drop))
            self.assertIn(text, str(cm.exception))
    def test_loo_brk_off_is_refused(self):
        r = run(B, market(B, stale_path()), write_set(), loo=True)
        self.assertIn("BRK off", r["b57_start_path"]["loo_refused"])
        self.assertNotIn("BRK off", r["one_term_off"])

class StaleBreak(unittest.TestCase):
    """A stale break is never restarted after a sequence closes within its trigger bar; the next break bar starts one."""
    @classmethod
    def setUpClass(cls):
        m1 = stale_path(); cls.set = write_set()
        cls.rb = run(B, market(B, m1), cls.set); cls.rp = run(PIN, market(PIN, m1), cls.set)
    def test_mirror_starts(self):
        self.assertEqual(b57(self.rb), [("2026.08.05 11:00", "BUY", "BUY", "2026.08.05 10:00"),
                                        ("2026.08.05 12:00", "BUY", "BUY", "2026.08.05 11:00")])
        self.assertEqual(starts(self.rb), [("2026.08.05 11:00", "BUY"), ("2026.08.05 12:00", "BUY")])
        self.assertEqual(self.rb["entries"]["exits"], {"tp": 1})
        self.assertGreater(self.rb["b57_start_path"]["blocked_same_bar"], 0)       # 11:02-11:59 were blocked by the bar key
        self.assertEqual(self.rb["b57_start_path"]["blocked_day_latch"], 0)
    def test_e44c2533_restarts_on_the_stale_break(self):
        self.assertEqual(starts(self.rp), [("2026.08.05 11:00", "BUY"), ("2026.08.05 11:02", "BUY")])   # the over-count O14 names
        self.assertNotIn("b57_start_path", self.rp)
    def test_evidence_record(self):
        x = self.rb["_b57_starts"][0]
        self.assertEqual((x["signal"], x["side"], x["mode"], x["bar"], x["close"], x["level"], x["symbol"], x["tick"]),
                         ("BUY", "BUY", "NBar", "2026.08.05 10:00", "1.10100", "1.10001", "EURUSD", 0))
        self.assertEqual(self.rb["_b57_starts"][1]["level"], "1.10101")
        self.assertTrue(self.rb["b57_start_path"]["pip_only_sizes"])

class NBarOncePerBar(unittest.TestCase):
    """NBar: one start per trigger bar per signal direction, keyed by the signal (Reverse_Seq), and a blocked attempt
    (Allow_Opposite_Seq=false) records nothing."""
    def test_reverse_keyed_by_signal(self):
        p = Path()
        p.set_level(at(W, 10, 59), 1.10100)    # up break at the 10:00 bar: Reverse_Seq starts a SELL at 11:00 (TP 1.10000)
        p.set_level(at(W, 11, 1), 1.09990)     # the SELL takes its profit at 11:01
        p.set_level(at(W, 11, 2), 1.10100)     # back: the same up break still reads, so e44c2533 starts a second faded SELL
        p.set_level(at(W, 13, 59), 1.09800)    # down break at the 13:00 bar: a different signal direction starts a BUY
        m1 = p.build(); st = write_set({"Reverse_Seq": "true"})
        rb = run(B, market(B, m1), st); rp = run(PIN, market(PIN, m1), st)
        self.assertEqual(b57(rb), [("2026.08.05 11:00", "BUY", "SELL", "2026.08.05 10:00"),
                                   ("2026.08.05 14:00", "SELL", "BUY", "2026.08.05 13:00")])
        self.assertEqual(starts(rp)[:2], [("2026.08.05 11:00", "SELL"), ("2026.08.05 11:02", "SELL")])
    def test_blocked_attempt_records_nothing(self):
        p = Path()
        p.set_level(at(W, 9, 59), 1.09900)     # down break at the 09:00 bar: SELL at 10:00 (TP 1.09800)
        p.set_level(at(W, 10, 59), 1.10100)    # up break at the 10:00 bar: the BUY is blocked while the SELL runs
        p.set_level(at(W, 11, 20), 1.09750)    # the SELL takes its profit at 11:20
        p.set_level(at(W, 11, 21), 1.10100)    # the up break (10:00 bar) is still the evaluated bar: the BUY starts at 11:21
        st = write_set({"Allow_Opposite_Seq": "false"})
        rb = run(B, market(B, p.build()), st)
        self.assertEqual(b57(rb), [("2026.08.05 10:00", "SELL", "SELL", "2026.08.05 09:00"),
                                   ("2026.08.05 11:21", "BUY", "BUY", "2026.08.05 10:00")])
    ATR_SET = {"BRK_TF_": 15, "ATR_Period": 1, "Grid_Size": -2, "Active_Time_Weekday": 1, "Active_Time_ASIA": "10:20-22:30",
               "Active_Time_Friday": 1}
    def test_refused_order_records_nothing(self):
        # ATR-sized grid, ATR_Period=1 (SMA) on M5. Session from 10:20. The 10:00 M15 bar breaks. The start attempts at 10:20,
        # 10:21 and 10:22 find no ATR (an empty ATR_Buf: SizesUnavailable, b57:1667-1675, 2610; injected as NaN, see engine):
        # each is refused and records nothing (b57:8754-8759). 10:23 reads the forming 10:20 bar over 10:20-10:22's range,
        # 1.10049-1.10061 (ATR 0.00012), and starts on the SAME trigger bar, which the three refusals did not mark. (Until
        # 879448b3 this test read a valid zero ATR at 10:20 as the refusal; the EA starts on a zero, so a zero now refuses the
        # run, named: test_zero_atr.py.)
        p = Path(); p.set_level(at(W, 10, 14), 1.10050); p.flat(at(W, 10, 15), at(W, 10, 20)); p.set_level(at(W, 10, 22), 1.10060)
        out = engine(p.build(), self.ATR_SET, unavailable_before=at(W, 10, 23))
        self.assertEqual([(x["time"], x["signal"], x["side"], x["bar"]) for x in out["b57"]["log"]], [("2026.08.05 10:23", "BUY", "BUY", "2026.08.05 10:00")])
        self.assertEqual(out["b57"]["refused_attempts"], 3)
        self.assertFalse(out["b57"]["pip_only_sizes"])
        self.assertEqual([(hm(t), k, fresh) for (t, k, sd, a, fresh, closed) in out["start_atr"]],
                         [("2026.08.05 10:%02d" % m, 0, True) for m in (20, 21, 22, 23)])   # an empty buffer is read again at every attempt
        self.assertAlmostEqual(out["start_atr"][-1][3], 0.00012, places=9)
    def test_atr_buf_refreshes_only_on_a_new_quote(self):
        # Fix item 4 (GetSize, main:10654-10683): ATR_Buf[0] is refreshed only on a call whose quote differs from the last
        # refresh's while no sequence runs. Read through start attempts that read ATR and are then refused for a zero start lot
        # (Lots=0.001 is below the minimum volume, NormalizedLots gives 0; nothing recorded), with ATR_Period=3 so that every read
        # is a valid positive ATR (a valid zero refuses the run: test_zero_atr.py). 10:20-10:24 open at 1.10050: 10:20 refreshes
        # (the 10:10 bar's range over three: 0.00052 / 3) and 10:21-10:24 keep that value; 10:24 closes a pip lower, so 10:25
        # opens at a new quote and refreshes (the 10:20 bar's range over three: 0.00012 / 3); 10:26-10:29 keep that. The 10:15
        # M15 bar closes inside the channel, so the 10:00 bar's checks are the only attempts.
        p = Path(); p.set_level(at(W, 10, 14), 1.10050); p.flat(at(W, 10, 15), at(W, 10, 20)); p.set_level(at(W, 10, 24), 1.10040)
        out = engine(p.build(), dict(self.ATR_SET, ATR_Period=3, Lots=0.001))
        log = out["start_atr"]
        self.assertEqual([(hm(t), k, fresh) for (t, k, sd, a, fresh, closed) in log],
                         [("2026.08.05 10:%02d" % m, 0, m in (20, 25)) for m in range(20, 30)])
        self.assertTrue(all(x[3] == log[0][3] for x in log[:5])); self.assertTrue(all(x[3] == log[5][3] for x in log[5:]))
        self.assertAlmostEqual(log[0][3], 0.00052 / 3, places=9); self.assertAlmostEqual(log[5][3], 0.00012 / 3, places=9)
        self.assertEqual((out["b57"]["refused_attempts"], out["b57"]["log"], out["starts"]), (10, [], []))
    def test_pip_only_start_never_refused_for_atr(self):
        # The same bars with every size in pips: GetSize never reads ATR (b57:10631-10642), so the first check (10:20) starts,
        # although ATR reads 0 there; e44c2533 refuses on ATR 0 whatever the sizes and starts at 10:25.
        p = Path(); p.set_level(at(W, 10, 14), 1.10050); p.flat(at(W, 10, 15), at(W, 10, 20)); m1 = p.build()
        st = write_set({"BRK_TF_": 15, "ATR_Period": 1, "Active_Time_Weekday": 1, "Active_Time_ASIA": "10:20-22:30", "Active_Time_Friday": 1})
        rb = run(B, market(B, m1), st); rp = run(PIN, market(PIN, m1), st)
        self.assertEqual(b57(rb), [("2026.08.05 10:20", "BUY", "BUY", "2026.08.05 10:00")])
        self.assertEqual((rb["b57_start_path"]["refused_attempts"], rb["b57_start_path"]["pip_only_sizes"]), (0, True))
        self.assertEqual(starts(rp), [("2026.08.05 10:25", "BUY")])
    def test_random_walk_properties(self):
        rng = np.random.default_rng(20261201); total = 0
        for trial in range(4):
            m1 = random_walk(rng)
            for over in ({"BRK_TF_": 15, "BRK_Bars": 5}, {"BRK_TF_": 15, "BRK_Bars": 5, "Reverse_Seq": "true", "Allow_Opposite_Seq": "false"},
                         {"BRK_TF_": 5, "BRK_Bars": 8, "Mode_Trade": 1}):
                over = dict(over, Lock_Profit_Size=2, TP_Pips=1, TSL_Size=1, Grid_Size=3, Grid_Min=1, Grid_Max=10)
                rb = run(B, market(B, m1), write_set(over)); recs = rb["_b57_starts"]
                keys = [(x["signal"], x["bar_t"]) for x in recs]
                self.assertEqual(len(keys), len(set(keys)), (trial, over))                       # once per (signal, trigger bar)
                tf = over["BRK_TF_"] * 60
                for x in recs: self.assertGreaterEqual(x["t"], x["bar_t"] + tf)                   # never intrabar
                self.assertEqual(len(recs), rb["entries"]["starts"])                              # one record per start
                self.assertGreater(len(recs), 0); total += len(recs)
        self.assertGreater(total, 300)

def random_walk(rng, weeks=2):
    p = Path(weeks=weeks); m = p.build(); n = len(m)
    c = np.round(1.10000 + np.cumsum(rng.normal(0, 3e-5, n)), 5); o = np.r_[1.10000, c[:-1]]
    w = np.round(np.abs(rng.normal(0, 2e-5, n)), 5) + 1e-5
    return S.B._struct(m["time"], o, np.round(np.maximum(o, c) + w, 5), np.round(np.minimum(o, c) - w, 5), c, m["spread"])

class PriorDayLatch(unittest.TestCase):
    """PriorDay with BRK_Once_Per_Level: one start per signal direction per day D; off, each fresh cross may start one."""
    @classmethod
    def setUpClass(cls):
        cls.m1 = pday_path()
        cls.on = run(B, market(B, cls.m1), write_set(PDAY))
        cls.off = run(B, market(B, cls.m1), write_set(dict(PDAY, BRK_Once_Per_Level="false")))
        cls.pin = run(PIN, market(PIN, cls.m1), write_set(PDAY))
    def test_latch_on(self):
        self.assertEqual(b57(self.on), [("2026.08.05 10:15", "BUY", "BUY", "2026.08.05 10:00"),
                                        ("2026.08.05 12:15", "SELL", "SELL", "2026.08.05 12:00"),
                                        ("2026.08.06 10:15", "BUY", "BUY", "2026.08.06 10:00")])
        self.assertEqual([x["day"] for x in self.on["_b57_starts"]], ["2026.08.04", "2026.08.04", "2026.08.05"])
        self.assertGreater(self.on["b57_start_path"]["blocked_day_latch"], 0)
        self.assertEqual(self.on["_b57_starts"][0]["level"], "1.10001"); self.assertEqual(self.on["_b57_starts"][1]["level"], "1.09999")
    def test_latch_off(self):
        self.assertEqual(b57(self.off), [("2026.08.05 10:15", "BUY", "BUY", "2026.08.05 10:00"),
                                         ("2026.08.05 11:15", "BUY", "BUY", "2026.08.05 11:00"),
                                         ("2026.08.05 12:15", "SELL", "SELL", "2026.08.05 12:00"),
                                         ("2026.08.05 13:15", "SELL", "SELL", "2026.08.05 13:00"),
                                         ("2026.08.06 10:15", "BUY", "BUY", "2026.08.06 10:00")])
        self.assertEqual(self.off["b57_start_path"]["blocked_day_latch"], 0)
    def test_e44c2533_grid_has_no_latch(self):
        self.assertGreater(len(self.pin["_starts"]), len(self.off["_starts"]))   # e44c2533 restarts inside the break bars
    def test_random_walk_once_per_day(self):
        rng = np.random.default_rng(1201); n = 0; blocked = 0
        for trial in range(4):
            m1 = random_walk(rng, weeks=3)
            for rev in ("false", "true"):
                over = dict(PDAY, Reverse_Seq=rev, Lock_Profit_Size=2, TP_Pips=1, TSL_Size=1, Grid_Size=3, Grid_Min=1, Grid_Max=10)
                rb = run(B, market(B, m1), write_set(over), t1=MON + 18 * 86400); recs = rb["_b57_starts"]
                keys = [(x["signal"], x["day"]) for x in recs]
                self.assertEqual(len(keys), len(set(keys)), (trial, rev))
                self.assertTrue(all(x["mode"] == "PriorDay" for x in recs))
                if rev == "true": self.assertTrue(all(x["signal"] != x["side"] for x in recs))
                n += len(recs); blocked += rb["b57_start_path"]["blocked_day_latch"]
        self.assertGreater(n, 10); self.assertGreater(blocked, 0)

class AtrRules(unittest.TestCase):
    def test_pip_sizes_still_read_the_buffer_atr(self):
        p = Path(); p.set_level(at(W, 10, 59), 1.10002)       # 1 point past the channel: inside a 1-ATR buffer
        p.set_level(at(W, 13, 59), 1.10100)                   # well past it
        m1 = p.build()
        r0 = run(B, market(B, m1), write_set({"BRK_Buffer_ATR": 0.0})); r1 = run(B, market(B, m1), write_set({"BRK_Buffer_ATR": 1.0}))
        self.assertTrue(r1["b57_start_path"]["pip_only_sizes"])
        self.assertEqual([x[0] for x in b57(r0)], ["2026.08.05 11:00"])
        self.assertEqual([x[0] for x in b57(r1)], ["2026.08.05 14:00"])
        self.assertGreater(float(r1["_b57_starts"][0]["level"]), 1.10003)   # channel high 1.10003 plus the ATR buffer
    def test_zero_atr_nulls_the_break(self):
        # GoatBrkSignal: "ATR unreadable" unless ATR > 0 (b57:8646). ATR_Period=1 and a flat M5 bar 10:10 give ATR 0 at the
        # 10:00 M15 bar's close: the mirror reads no break; e44c2533 (NaN only) reads one and starts at 10:20.
        p = Path(); p.set_level(at(W, 10, 9), 1.10050); p.flat(at(W, 10, 10), at(W, 10, 15))
        m1 = p.build(); st = write_set({"BRK_TF_": 15, "ATR_Period": 1})
        rb = run(B, market(B, m1), st); rp = run(PIN, market(PIN, m1), st)
        self.assertEqual(b57(rb), [])
        self.assertEqual(starts(rp), [("2026.08.05 10:20", "BUY")])

class SwitchOffIsE44c2533(unittest.TestCase):
    """With the switch off (or on any non-BRK SET) the full profile output, starts and exits included, equals e44c2533's."""
    def same(self, m1, over, drop=("BRK_Start_Seq",), loo=True):
        st = write_set(over, drop)
        a = run(PIN, market(PIN, m1), st, loo=loo); b = run(B, market(B, m1), st, loo=loo)
        self.assertEqual(canon(a), canon(b), over); self.assertNotIn("b57_start_path", b)
        return a
    def test_grid_brk_switch_off(self):
        for m1 in (stale_path(), pday_path()):
            for over in ({}, PDAY, dict(PDAY, BRK_Once_Per_Level="false"), {"Reverse_Seq": "true"}, {"Allow_Opposite_Seq": "false"}):
                self.same(m1, over)
        self.same(stale_path(), {"BRK_Start_Seq": "false"}, drop=())    # written as false: also off
    def test_single_engine_brk(self):                       # kestrel / harrier shape: the mirror must not touch the single engine
        for m1 in (stale_path(), pday_path(), random_walk(np.random.default_rng(7))):
            for over in ({"Engine_Mode": 1, "Single_SL_ATR": 1.5, "Single_TP_R": 1.0},
                         dict(PDAY, Engine_Mode=1, Single_SL_ATR=1.5, Single_TP_ATR=2.0, Single_Exit_Opposite="true")):
                self.same(m1, over)
    def test_non_brk_sets(self):
        m1 = random_walk(np.random.default_rng(11))
        for over in ({"BRK_Mode": 0, "RSI_Mode": 1, "RSI_Level": 70}, {"BRK_Mode": 0, "RSI_Mode": 1, "EMA_Mode": 1, "ADX_Mode": 2, "Mode_Lots_Prog": 5},
                     {"BRK_Mode": 0, "BB_Mode": 3, "BB_Period": 40, "Grid_Size": -1.0, "Lock_Profit_Size": -1.0}):
            self.same(m1, over)
    def test_m5_base(self):                                 # no M1: the M5 base with its 3 sub-checks
        m1 = random_walk(np.random.default_rng(3))
        st = write_set({"BRK_TF_": 15, "BRK_Bars": 5}, ("BRK_Start_Seq",))
        def m5only(mod):
            M = market(mod, m1); M.m1 = None; M.tf.pop(1, None); return M
        a = run(PIN, m5only(PIN), st, loo=True); b = run(B, m5only(B), st, loo=True)
        self.assertEqual(a["base"], "M5"); self.assertEqual(canon(a), canon(b))
    def test_switch_on_m5_base_once_per_bar(self):
        m1 = random_walk(np.random.default_rng(5))
        M = market(B, m1); M.m1 = None; M.tf.pop(1, None)
        rb = run(B, M, write_set({"BRK_TF_": 15, "BRK_Bars": 5, "Lock_Profit_Size": 2, "TP_Pips": 1, "TSL_Size": 1}))
        keys = [(x["signal"], x["bar_t"]) for x in rb["_b57_starts"]]
        self.assertEqual(rb["base"], "M5"); self.assertEqual(len(keys), len(set(keys))); self.assertGreater(len(keys), 3)
    def test_real_bars_catalog_set(self):
        cat = r"C:\Users\web\AppData\Local\Programs\GOAT Command Center Optimizer\resources\goat-suite\catalog\templates\Hawk Trend Breakout.set"
        aw = r"G:\GOAT-Build-Artifacts\interim-ops-20261108\round14a-cadence\abnormal-week"
        if not os.path.exists(cat): self.skipTest("catalog not installed")
        if not os.path.isdir(aw): self.skipTest("the Ops PC's abnormal-week bars are not on this machine")
        out = []
        for mod in (PIN, B):
            m5, point, src = mod.load_m5([os.path.join(aw, "bars", "bars-t3")], "EURUSD"); m1 = mod.load_m1(os.path.join(aw, "bars-m1", "bars-t3"), "EURUSD")
            M = mod.Market("EURUSD", m5, point, m1); M.cv = 100000.0
            out.append(canon(mod.profile(M, cat, mod.mk(2026, 8, 8), mod.mk(2026, 11, 7), loo=True, keep_entries=True)))
        self.assertEqual(out[0], out[1])

FIX_D1 = os.path.normpath(os.path.join(HERE, "..", "fixtures", "hunt-d1"))
class SingleTrailPartialFlag(unittest.TestCase):
    """Claude-Mac goatai#2943 7374516773: a single SET that sets Single_Trail_Start_ATR, Single_Trail_ATR or Single_Partial_ATR
    is flagged and its row marked a lower bound. The two D1-hunt fixtures are the same single SET but for the exits: 08-dipper
    trails and closes a part, 11-dipper-plain does neither."""
    def test_dipper_flagged_plain_not(self):
        m1 = random_walk(np.random.default_rng(7))
        p08 = os.path.join(FIX_D1, "08-dipper-tp-d1trend-single.set"); p11 = os.path.join(FIX_D1, "11-dipper-tp-d1trend-single-plain.set")
        r08 = run(B, market(B, m1), p08); r11 = run(B, market(B, m1), p11)
        self.assertEqual((r08["engine"], r11["engine"]), ("single", "single"))
        f08 = [n for n in r08["notes"] if n.startswith(B.SINGLE_UNMODELLED_NOTE)]
        self.assertEqual(f08, [B.SINGLE_UNMODELLED_NOTE + " (Single_Trail_Start_ATR=2, Single_Trail_ATR=3, Single_Partial_ATR=4; "
                                                         "main:9352-9474 trail, 9482-9734 partial close)"])
        self.assertEqual(r08["count_bound"], "lower")
        self.assertEqual([n for n in r11["notes"] if "trail/partial" in n], []); self.assertNotIn("count_bound", r11)
        self.assertEqual(B.count_bound(B.P(B.read_set(p08)[0], {"MACD_Mode": 1})), "neither")   # MACD's upper bound as well: neither

if __name__ == "__main__":
    unittest.main(verbosity=2)
