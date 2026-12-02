"""Tests of check3_harness.py on synthetic tester journals. Offline.
    python -I -B -W ignore::ResourceWarning test_check3_harness.py

A synthetic journal is written the way the EA and MetaTester write theirs (UTF-16 LE with BOM, tab-separated, the EA's lines as
"<server time>   <text>", Add_Level's "Sequence Started @" and "Lvl 01 ... Filled" before GoatBrkSeqStarted's evidence line in the
same second). Its starts come from the mirror itself on synthetic bars (synth.py), so an untouched journal must PASS and each
planted defect must FAIL for its own reason."""
import os, sys, json, copy, tempfile, unittest, contextlib, io
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import synth as S
import check3_harness as H
import test_profiler_b57 as T

TMP = tempfile.mkdtemp(prefix="b57-check3-tests-")
_n = [0]
def tmp(name):
    _n[0] += 1; return os.path.join(TMP, "%03d-%s" % (_n[0], name))

def mirror_file(recs, symbol="EURUSD", set_name="synthetic.set"):
    p = tmp("mirror.json")
    with open(p, "wb") as fh: fh.write(json.dumps(dict(set=set_name, symbol=symbol, window=None, base="M1", starts=recs), indent=1).encode("utf-8"))
    return p

def journal(passes, path=None, bom=True):
    """passes: list of dict(symbol, starts=[mirror-style records], extra=[(server 'yyyy.mm.dd hh:mm:ss', text)]); writes a MetaTester log."""
    L = ["CS\t0\t09:20:56.806\tStartup\tMetaTester 5 build 6230, 25 Sep 2026"]
    for k, P in enumerate(passes):
        sym = P.get("symbol", "EURUSD"); src = "GOAT V1.49 (%s,M1)" % sym; lt = "10:%02d:00.000" % k
        L.append("CS\t0\t%s\tTester\t%s,M1: testing of Experts\\GOAT-EA\\GOAT V1.49.ex5 from 2026.08.03 00:00 to 2026.08.15 00:00 started with inputs:" % (lt, sym))
        L.append("CS\t0\t%s\t%s\t2026.08.03 00:00:00   GOAT_BUILD_ID=V1.49-BETA17-57 PATH=C:\\x\\GOAT V1.49.ex5" % (lt, src))
        rows = list(P.get("extra", []))
        for x in P["starts"]:
            sec = x["time"] + ":00"; side = x["side"].capitalize(); tag = "Hdeadbeef_00001"
            if not x.get("_no_companion"):
                rows.append((sec, "%s %s Sequence Started @ %s" % (tag, side, x["price"] if "price" in x else "1.10000")))
                rows.append((sec, "%s %s Lvl 01: Price=%s Lots=0.10/0.10 Filled" % (tag, side, x.get("price", "1.10000"))))
            if not x.get("_no_evidence"):
                rows.append((sec, "GOAT signals: BRK sequence start signal=%s side=%s mode=%s bar=%s close=%s level=%s symbol=%s" % (
                    x["signal"], x["side"], x["mode"], x["bar"], x["close"], x["level"], x["symbol"])))
        rows.sort(key=lambda r: r[0])
        for sec, text in rows: L.append("CS\t0\t%s\t%s\t%s   %s" % (lt, src, sec, text))
        L.append("CS\t0\t%s\tTester\tfinal balance 100000.00 USD" % lt)
    path = path or tmp("agent.log")
    with open(path, "wb") as fh: fh.write((b"\xff\xfe" if bom else b"") + ("\r\n".join(L) + "\r\n").encode("utf-16-le" if bom else "utf-8"))
    return path

def run(*argv):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf): code = H.main(list(argv))
    return code, buf.getvalue()

class Harness(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        m1 = T.stale_path(); r = S.run(S.B, S.market(S.B, m1), S.write_set())
        cls.nbar = r["_b57_starts"]                          # 2 starts
        m1 = T.pday_path(); r = S.run(S.B, S.market(S.B, m1), S.write_set(dict(T.PDAY, BRK_Once_Per_Level="false")))
        cls.pday = r["_b57_starts"]                          # 5 starts, two per direction on W
        r = S.run(S.B, S.market(S.B, m1), S.write_set(T.PDAY))
        cls.pday_latched = r["_b57_starts"]                  # 3 starts
        assert len(cls.nbar) == 2 and len(cls.pday) == 5 and len(cls.pday_latched) == 3
    def check(self, recs, ea_recs=None, extra=(), args=(), want=0, want_text=None, ea_symbol="EURUSD", bom=True):
        mf = mirror_file(recs); jf = journal([dict(symbol=ea_symbol, starts=recs if ea_recs is None else ea_recs, extra=list(extra))], bom=bom)
        out = tmp("report.json"); code, text = run("--mirror", mf, "--journal", jf, "--out", out, *args)
        self.assertEqual(code, want, text)
        if want_text: self.assertIn(want_text, text)
        return json.load(open(out, encoding="utf-8"))
    def test_identical_passes(self):
        rep = self.check(self.nbar, want_text="PASS: mirror 2, EA 2, matched 2")
        self.assertEqual(rep["pass_header"]["build"], "V1.49-BETA17-57")
        self.check(self.pday_latched, args=("--once-per-day",), want_text="PASS: mirror 3, EA 3, matched 3")
        self.check(self.pday, want_text="PASS: mirror 5, EA 5")
        self.check(self.nbar, bom=False, want_text="PASS")                       # UTF-8 journal
    def test_ea_missing_a_start(self):
        rep = self.check(self.pday, ea_recs=self.pday[:2] + self.pday[3:], want=1, want_text="FAIL")
        self.assertEqual(rep["comparison"]["mirror_only"], [[self.pday[2]["time"], "SELL", "SELL", self.pday[2]["bar"]]])
    def test_ea_extra_start(self):
        extra = dict(self.nbar[0], time="2026.08.05 11:02")                     # the stale restart e44c2533 would count
        rep = self.check(self.nbar, ea_recs=self.nbar + [extra], want=1)
        self.assertEqual(len(rep["comparison"]["ea_only"]), 1)
        self.assertTrue(rep["internal_checks"]["d_twice_per_bar"])              # and the journal itself shows two on one bar
    def test_shifted_minute(self):
        moved = [dict(self.nbar[0], time="2026.08.05 11:01")] + self.nbar[1:]
        self.check(self.nbar, ea_recs=moved, want=1, want_text="FAIL")
        rep = self.check(self.nbar, ea_recs=moved, args=("--tolerance-minutes", "1"), want=1, want_text="PASS_WITH_TOLERANCE")
        self.assertEqual(len(rep["comparison"]["near_within_tolerance"]), 1)
    def test_level_differs(self):
        bad = [dict(self.nbar[0], level="1.10002")] + self.nbar[1:]
        rep = self.check(self.nbar, ea_recs=bad, want=1)
        self.assertEqual(len(rep["comparison"]["close_or_level_differ"]), 1)
        self.check(self.nbar, ea_recs=bad, args=("--keys-only",), want=0)
    def test_wrong_side_or_signal(self):
        self.check(self.nbar, ea_recs=[dict(self.nbar[0], side="SELL")] + self.nbar[1:], want=1)
        self.check(self.nbar, ea_recs=[dict(self.nbar[0], signal="SELL")] + self.nbar[1:], want=1)
    def test_internal_checks(self):
        rep = self.check(self.nbar, ea_recs=[dict(self.nbar[0], _no_companion=True)] + self.nbar[1:], want=1)
        self.assertEqual(len(rep["internal_checks"]["a_missing_companion"]), 1)
        rep = self.check(self.nbar, ea_recs=self.nbar, extra=[("2026.08.05 13:00:00", "Hdeadbeef_00001 Buy Lvl 01: Price=1.1 Lots=0.10/0.10 Filled")], want=1)
        self.assertEqual(len(rep["internal_checks"]["b_fill_without_evidence"]), 1)
        rep = self.check(self.nbar, ea_recs=self.nbar, extra=[("2026.08.05 12:00:00", "Hdeadbeef_00001 Buy Lvl 02: Price=1.1 Lots=0.12/0.22 Filled")], want=1)
        self.assertEqual(len(rep["internal_checks"]["c_beside_an_add"]), 1)
        two_a_day = self.pday                                                   # latch off: two BUY on W's D
        rep = self.check(two_a_day, args=("--once-per-day",), want=1)
        self.assertEqual([x["day"] for x in rep["internal_checks"]["d_twice_per_day"]], ["2026.08.04", "2026.08.04"])
        rep = self.check(self.nbar, extra=[("2026.08.05 15:00:00", "Hdeadbeef_00001 Buy Sequence Ended (Trailing Stop)")])
        self.assertEqual(rep["sequence_ended_reasons"], {"Trailing Stop": 1})
    def test_passes_and_symbols(self):
        jf = journal([dict(symbol="EURUSD", starts=self.pday), dict(symbol="EURUSD", starts=self.nbar)])
        mf = mirror_file(self.nbar)
        self.assertEqual(run("--mirror", mf, "--journal", jf)[0], 2)             # two passes: --pass is required
        self.assertEqual(run("--mirror", mf, "--journal", jf, "--pass", "2")[0], 0)
        self.assertEqual(run("--mirror", mf, "--journal", jf, "--pass", "1")[0], 1)
        self.assertEqual(run("--mirror", mf, "--journal", jf, "--pass", "3")[0], 2)
        jf2 = journal([dict(symbol="GBPUSD", starts=self.nbar)])
        self.assertEqual(run("--mirror", mf, "--journal", jf2)[0], 2)           # the pass is on another symbol
    def test_cli_round_trip(self):
        # profiler_b57.py's own command line, --b57-starts-out, on synthetic bars saved as .npy, then the harness on a journal
        # written from those records: PASS; and the records equal the in-process run's.
        import subprocess, numpy as np
        m1 = T.stale_path(); a5 = S.B.aggregate(m1, 300)
        m5 = S.B._struct(a5["t"], a5["o"], a5["h"], a5["l"], a5["c"], np.full(len(a5["t"]), S.SP_POINTS, np.int64))
        d5 = tmp("bars-m5"); d1 = tmp("bars-m1"); os.makedirs(d5); os.makedirs(d1)
        np.save(os.path.join(d5, "EURUSD.npy"), m5); np.save(os.path.join(d1, "EURUSD.npy"), m1)
        with open(os.path.join(d5, "meta.json"), "w") as fh: json.dump({"symbols": {"EURUSD": {"point": 1e-05}}}, fh)
        out = tmp("starts.json"); st = S.write_set()
        r = subprocess.run([sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", st, "--symbol", "EURUSD", "--bars", d5,
                            "--m1", d1, "--from", "2026-08-04", "--to", "2026-08-14", "--no-variants", "--b57-starts-out", out, "--no-swap"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr); self.assertIn("B57 start path: 2 evidence starts", r.stdout)
        recs = json.load(open(out, encoding="utf-8"))["starts"]
        self.assertEqual(recs, self.nbar)
        jf = journal([dict(symbol="EURUSD", starts=recs)])
        self.assertEqual(run("--mirror", out, "--journal", jf)[0], 0)
        r2 = subprocess.run([sys.executable, "-I", "-B", S.B57_PATH, "--set", S.write_set({"Delay_Trade": 1}), "--symbol", "EURUSD", "--bars", d5,
                             "--m1", d1, "--from", "2026-08-04", "--to", "2026-08-14", "--no-swap"], capture_output=True, text=True)
        self.assertEqual(r2.returncode, 2); self.assertIn("REFUSED (OnInit)", r2.stdout)
        # neither --swap-receipt nor --no-swap: argparse refuses before any bar is read (swap is never left out silently)
        r3 = subprocess.run([sys.executable, "-I", "-B", S.B57_PATH, "--set", st, "--symbol", "EURUSD", "--bars", d5,
                             "--m1", d1, "--from", "2026-08-04", "--to", "2026-08-14"], capture_output=True, text=True)
        self.assertEqual(r3.returncode, 2); self.assertIn("one of the arguments --swap-receipt --no-swap is required", r3.stderr)
    def test_real_agent_log_shape(self):
        # a line copied in the shape of a real MetaTester agent log (Tester\\...\\Agent-127.0.0.1-3024\\logs, 2026-12-01)
        text = ("\ufeffCS\t0\t00:01:20.494\tTester\tEURCAD,M1: testing of Experts\\GOAT-EA\\GOAT V1.49.ex5 from 2026.10.12 00:00 to 2026.11.07 00:00 started with inputs:\r\n"
                "CS\t0\t00:01:20.691\tGOAT V1.49 (EURCAD,M1)\t2026.10.12 12:31:00   H323afb90392d439b_00001 Buy Lvl 02: Price=1.59549 Lots=0.02/0.02 Filled\r\n"
                "CS\t0\t00:01:21.631\tTester\tfinal balance 100295.15 USD\r\n")
        p = tmp("real-shape.log")
        with open(p, "wb") as fh: fh.write(text.encode("utf-16-le"))
        P = H.parse_journal(p)
        self.assertEqual((len(P), P[0]["symbol"], P[0]["from"], P[0]["ended"], len(P[0]["lines"])), (1, "EURCAD", "2026.10.12 00:00", True, 1))

if __name__ == "__main__":
    unittest.main(verbosity=2)
