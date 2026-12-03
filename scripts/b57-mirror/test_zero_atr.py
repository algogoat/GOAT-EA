"""A valid zero ATR at a grid start, in the B57 mirror: a named refusal (GOAT-EA#379 Codex P2 4782684074; Claude-Mac goatai#2943
7377833207: "The zero-ATR finding goes in its own PR as a named refusal, after the event-order PR").

The EA: a grid start reads GetSize's ATR_Buf[0], the iMA(ATR_Method, ATR_Period) of iATR(1) on ATR_TF at shift 0, the forming bar
(b57:10678-10680; fix item 4). SizesUnavailable (b57:1667-1675) refuses only GOAT_ATR_UNAVAILABLE (EMPTY_VALUE), so a valid zero
is not a refusal: the start goes ahead with every ATR-sized size at zero. With Mode_Lots=2, FindCumLoss (b57:2551-2568) is then
0 at every lot, and SolveStartLotsByRisk (b57:1285-1331) keeps the first lot it tries. The mirror does not model that start.
On the B57 path, a start that reads a valid zero ATR refuses the run, naming the start (ZeroAtrStartRefused; the command line
exits 8 and writes nothing). An unavailable ATR (none read, NaN) stays a skipped start, as SizesUnavailable does
(test_profiler_b57.py, test_refused_order_records_nothing). A pip-only start reads no ATR and is never refused for it
(test_pip_only_start_never_refused_for_atr). A switch-off SET keeps e44c2533's statements.

Reach: a zero needs ATR_Period=1 with no gap at the forming bar's first tick, or flat bars over a whole period. ATR_Period is 600
in every SET and seed plan of the B57 rows; only the mirror's own tests reach it.
    python -I -B test_zero_atr.py      (unittest; exit 0 = all pass)"""
import os, sys, json, tempfile, subprocess, unittest
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import synth as S
from synth import PIN, B, Path, market, write_set, run, canon, hm, MON

W = MON + 2 * 86400                                            # Wed 2026-08-05
def at(h, m=0): return W + h * 3600 + m * 60
# ATR-sized grid (Grid_Size=-2), ATR_Period=1 (SMA) on M5, session from 10:20; the 10:00 M15 bar breaks up (test_profiler_b57's ATR_SET)
ATR_SET = {"BRK_TF_": 15, "ATR_Period": 1, "Grid_Size": -2, "Active_Time_Weekday": 1, "Active_Time_ASIA": "10:20-22:30", "Active_Time_Friday": 1}
def flat_path(move_1022=False):
    """The 10:00 M15 bar closes at 1.10050 above the channel (1.10001); the M5 bar 10:15 is flat. 10:20's first tick is the flat
    close, so the forming 10:20 bar's true range is 0 there: ATR(1) reads a valid zero at the first start attempt."""
    p = Path(); p.set_level(at(10, 14), 1.10050); p.flat(at(10, 15), at(10, 20))
    if move_1022: p.set_level(at(10, 22), 1.10060)
    return p.build()

class NamedRefusal(unittest.TestCase):
    def test_zero_atr_start_refuses_the_run(self):
        with self.assertRaises(B.ZeroAtrStartRefused) as cm: run(B, market(B, flat_path()), write_set(ATR_SET))
        text = str(cm.exception)
        self.assertIn("2026.08.05 10:20", text); self.assertIn("BUY", text); self.assertIn("tick 0", text)
        self.assertIn("valid zero ATR", text); self.assertIn("not modelled", text)
    def test_the_first_zero_read_refuses_whatever_comes_after(self):
        # The same bars with a move at 10:22: 10:23 would read a positive ATR, but the run is refused at 10:20, the first start
        # attempt that read zero (the mirror up to 879448b3 skipped 10:20-10:22 and started at 10:23, where the EA started at 10:20).
        with self.assertRaises(B.ZeroAtrStartRefused) as cm: run(B, market(B, flat_path(True)), write_set(ATR_SET))
        self.assertIn("2026.08.05 10:20", str(cm.exception))
    def test_with_the_variants_too(self):
        with self.assertRaises(B.ZeroAtrStartRefused): run(B, market(B, flat_path()), write_set(ATR_SET), loo=True)

class NotRefused(unittest.TestCase):
    def test_switch_off_is_e44c2533(self):
        # Without BRK_Start_Seq the mirror runs e44c2533's statements, which skip a zero ATR (shift 1) and start at 10:25.
        m1 = flat_path(); st = write_set(ATR_SET, ("BRK_Start_Seq",))
        a = run(PIN, market(PIN, m1), st, loo=True); b = run(B, market(B, m1), st, loo=True)
        self.assertEqual(canon(a), canon(b)); self.assertNotIn("b57_start_path", b)
        self.assertEqual([(hm(t), sd) for t, sd in b["_starts"]][:1], [("2026.08.05 10:25", B.BUY)])
    def test_pip_sizes_read_no_atr(self):
        # Every size in pips: GetSize never reads ATR (b57:10631-10642), so the zero is never read and 10:20 starts.
        over = {k: v for k, v in ATR_SET.items() if k != "Grid_Size"}
        rb = run(B, market(B, flat_path()), write_set(over))
        self.assertEqual([x["time"] for x in rb["_b57_starts"]], ["2026.08.05 10:20"])
        self.assertTrue(rb["b57_start_path"]["pip_only_sizes"])
    def test_period_600_reads_no_zero(self):
        # The rows' ATR_Period: the same bars and grid start at 10:20 on a positive ATR (600 M5 bars of ordinary ranges).
        rb = run(B, market(B, flat_path()), write_set(dict(ATR_SET, ATR_Period=600)))
        self.assertEqual([x["time"] for x in rb["_b57_starts"]], ["2026.08.05 10:20"])
        self.assertFalse(rb["b57_start_path"]["pip_only_sizes"])

class CommandLine(unittest.TestCase):
    def test_exit_8_and_nothing_written(self):
        m1 = flat_path(); a5 = B.aggregate(m1, 300)
        m5 = B._struct(a5["t"], a5["o"], a5["h"], a5["l"], a5["c"], np.full(len(a5["t"]), S.SP_POINTS, np.int64))
        d = tempfile.mkdtemp(prefix="b57-zero-atr-"); d5 = os.path.join(d, "m5"); d1 = os.path.join(d, "m1"); os.makedirs(d5); os.makedirs(d1)
        np.save(os.path.join(d5, "EURUSD.npy"), m5); np.save(os.path.join(d1, "EURUSD.npy"), m1)
        with open(os.path.join(d5, "meta.json"), "w") as fh: json.dump({"symbols": {"EURUSD": {"point": 1e-05}}}, fh)
        out = os.path.join(d, "starts.json")
        argv = [sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", write_set(ATR_SET), "--symbol", "EURUSD",
                "--bars", d5, "--m1", d1, "--from", "2026-08-04", "--to", "2026-08-14", "--no-variants", "--b57-starts-out", out, "--no-swap"]
        r = subprocess.run(argv, capture_output=True, text=True)
        self.assertEqual(r.returncode, 8, r.stdout + r.stderr)
        self.assertIn("REFUSED (zero ATR start)", r.stdout); self.assertIn("2026.08.05 10:20", r.stdout)
        self.assertFalse(os.path.exists(out))
        r2 = subprocess.run(argv[:argv.index("--b57-starts-out")] + ["--no-swap"], capture_output=True, text=True)
        self.assertEqual(r2.returncode, 8, r2.stdout + r2.stderr)                   # the report run too

if __name__ == "__main__":
    unittest.main(verbosity=2)
