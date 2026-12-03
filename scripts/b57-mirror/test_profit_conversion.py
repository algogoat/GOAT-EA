"""Option (b) for the 15 refused assets (Claude-Mac goatai#2943 7363668676): --profit-conversion snapshot prices a profit
currency other than the account currency at the receipt's tick value, the account money the terminal reported for one tick
at the read. The tester converts each deal and each swap charge at its own time's rate, so this is an approximation; the
check pass on Banker (GBPJPY and USDCAD) decides whether it may row those assets.

What these tests hold:
- without the flag a foreign profit currency is refused exactly as before (the 12-02 rows' refusal of 15 assets);
- with it, swap and the contract value come from the receipt's tick value, and the run records the conversion;
- --swap-check then lets the tick value move (a cross's moves with its conversion rate between two reads) and records the
  move, while any other field that moved still refuses;
- a run without the flag writes no conversion record (its output is the file before this change, byte for byte).
Fixture: the WS30 swap case (fixtures/ws30-20261104-swap) with the receipt's profit currency edited, so the numbers are the
USD run's and only the conversion path differs.
  python -B test_profit_conversion.py      (B57_MIRROR_UNDER_TEST=<file> runs it against another copy)"""
import os, sys, json, unittest, tempfile, subprocess
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import synth as S

B = S.B
FIX = os.path.join(S.HERE, "fixtures", "ws30-20261104-swap")
SET = os.path.join(FIX, "b57fx-c3-nbar-rev__current.set")
REC = os.path.join(FIX, "swap-receipt-t3-ws30-20261202T1821Z.json")
BARS = os.path.join(FIX, "bars.npz")
_TMP = tempfile.mkdtemp(prefix="b57-conv-tests-")
REFUSAL = "profit currency JPY is not the account currency USD: the conversion is not modelled"

def receipt_copy(**edit):
    """A copy of the receipt with WS30's spec fields edited and its spec sha recomputed (a genuine read of that spec)."""
    rec = json.load(open(REC, encoding="utf-8")); rec["symbols"]["WS30"]["spec"].update(edit)
    rec["symbols"]["WS30"]["spec_sha256"] = B.swap_spec_sha(rec["symbols"]["WS30"]["spec"])
    p = tempfile.mktemp(suffix=".json", dir=_TMP)
    with open(p, "w", encoding="utf-8") as fh: json.dump(rec, fh)
    return p
def spec(**edit):
    s, _ = B.load_swap_receipt(REC, "WS30"); return dict(s, **edit)
def cli(*extra, out=True):
    d5 = os.path.join(_TMP, "m5"); os.makedirs(d5, exist_ok=True)
    if not os.path.exists(os.path.join(d5, "WS30.npy")):
        with np.load(BARS) as z: np.save(os.path.join(d5, "WS30.npy"), z["m5"])
    o = tempfile.mktemp(suffix=".json", dir=_TMP)
    argv = [sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", SET, "--symbol", "WS30", "--bars", d5, "--m1", BARS,
            "--from", "2026-11-03", "--to", "2026-11-05", "--no-variants", "--json"] + (["--b57-starts-out", o] if out else []) + list(extra)
    return subprocess.run(argv, capture_output=True, text=True), o
def starts_and_cuts(path):
    j = json.load(open(path, encoding="utf-8")); return j["starts"], j["cuts"]

class Model(unittest.TestCase):
    def test_a_foreign_profit_currency_is_refused_without_the_flag(self):
        with self.assertRaises(B.SwapSpecRefused) as cm: B.swap_model(spec(currency_profit="JPY"))
        self.assertEqual(str(cm.exception), REFUSAL)
        with self.assertRaises(B.SwapSpecRefused) as cm: B.swap_model(spec(currency_profit="JPY"), conversion="per-deal")
        self.assertIn("profit conversion 'per-deal' is not modelled", str(cm.exception))
    def test_snapshot_prices_swap_at_the_receipts_tick_value(self):
        # a GBPJPY-shaped spec: the tick (0.001 JPY on 1 lot) worth 0.6425 USD at the read; swap in points
        s = spec(currency_profit="JPY", point=0.001, digits=3, trade_tick_size=0.001, trade_tick_value=0.6425, trade_contract_size=100000.0,
                 swap_long=4.2, swap_short=-15.6, swap_rollover3days=3)
        m = B.swap_model(s, conversion="snapshot")
        self.assertAlmostEqual(m["buy"], 4.2 * 0.6425, places=12); self.assertAlmostEqual(m["sell"], -15.6 * 0.6425, places=12)
        self.assertEqual(m["r3"], 3); self.assertEqual(sorted(m), ["buy", "r3", "sell"])
        self.assertAlmostEqual(B.spec_contract_value(s), 642.5, places=9)             # the lots and the MLPS P/L read the same snapshot
    def test_snapshot_changes_nothing_for_the_account_currency(self):
        self.assertEqual(B.swap_model(spec(), conversion="snapshot"), B.swap_model(spec()))
        self.assertEqual(B.swap_model(spec()), dict(buy=-7.88, sell=3.6, r3=5))
    def test_the_points_mode_rule_still_comes_first(self):
        with self.assertRaises(B.SwapSpecRefused) as cm: B.swap_model(spec(currency_profit="JPY", swap_mode=2), conversion="snapshot")
        self.assertIn("swap_mode 2 is not modelled", str(cm.exception))

class Check(unittest.TestCase):
    def setUp(self): self.pinned = B.load_swap_receipt(receipt_copy(currency_profit="JPY"), "WS30")
    def fresh(self, **edit): return B.load_swap_receipt(receipt_copy(currency_profit="JPY", **edit), "WS30")
    def test_equal_reads_pass_both_ways(self):
        self.assertEqual(B.swap_check(self.pinned, self.fresh(), "WS30"), [])
        self.assertEqual(B.swap_check(self.pinned, self.fresh(), "WS30", moving=("trade_tick_value",)), [])
    def test_only_the_tick_value_may_move(self):
        self.assertEqual(B.swap_check(self.pinned, self.fresh(trade_tick_value=1.02), "WS30", moving=("trade_tick_value",)),
                         [("trade_tick_value", 1.0, 1.02)])
        with self.assertRaises(B.SwapSpecRefused) as cm:                            # without the allowance it refuses, as before
            B.swap_check(self.pinned, self.fresh(trade_tick_value=1.02), "WS30")
        self.assertIn("trade_tick_value 1.0 -> 1.02", str(cm.exception))
        for edit in (dict(swap_long=-7.95), dict(swap_short=3.5), dict(swap_rollover3days=3), dict(trade_tick_size=0.5), dict(point=0.1)):
            with self.assertRaises(B.SwapSpecRefused) as cm:
                B.swap_check(self.pinned, self.fresh(trade_tick_value=1.02, **edit), "WS30", moving=("trade_tick_value",))
            self.assertIn(list(edit)[0], str(cm.exception)); self.assertNotIn("trade_tick_value", str(cm.exception))

class Cli(unittest.TestCase):
    def test_without_the_flag_the_refusal_stands(self):
        r, o = cli("--swap-receipt", receipt_copy(currency_profit="JPY"))
        self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("REFUSED (swap spec): " + REFUSAL, r.stdout)
        self.assertFalse(os.path.exists(o))
    def test_snapshot_runs_and_records_the_conversion(self):
        r0, o0 = cli("--swap-receipt", REC)                                          # the USD run
        r1, o1 = cli("--swap-receipt", receipt_copy(currency_profit="JPY"), "--profit-conversion", "snapshot")
        self.assertEqual((r0.returncode, r1.returncode), (0, 0), r0.stdout + r0.stderr + r1.stdout + r1.stderr)
        self.assertEqual(starts_and_cuts(o1), starts_and_cuts(o0))                  # same tick value: the same starts and cuts
        pc = json.load(open(o1, encoding="utf-8"))["profit_conversion"]
        self.assertEqual((pc["mode"], pc["currency_profit"], pc["account_currency"], pc["needed"], pc["trade_tick_value"], pc["trade_tick_size"]),
                         ("snapshot", "JPY", "USD", True, 1.0, 1.0))
        self.assertNotIn("tick_value_at_check", pc)
        rep = json.loads(r1.stdout)
        self.assertEqual(rep["profit_conversion"], pc)
        self.assertIn("profit conversion snapshot: JPY profit priced at the receipt's tick value 1.0 (the tester converts at each deal's time)", rep["notes"])
        self.assertNotIn("profit_conversion", json.load(open(o0, encoding="utf-8")))  # no flag, no record
        self.assertNotIn("profit_conversion", json.loads(r0.stdout))
    def test_snapshot_with_a_check_whose_tick_value_moved(self):
        rec = receipt_copy(currency_profit="JPY")
        r1, o1 = cli("--swap-receipt", rec, "--profit-conversion", "snapshot")
        r2, o2 = cli("--swap-receipt", rec, "--profit-conversion", "snapshot", "--swap-check", receipt_copy(currency_profit="JPY", trade_tick_value=1.02))
        self.assertEqual((r1.returncode, r2.returncode), (0, 0), r2.stdout + r2.stderr)
        self.assertEqual(starts_and_cuts(o2), starts_and_cuts(o1))                  # the snapshot is the pinned receipt's value
        j = json.load(open(o2, encoding="utf-8"))
        self.assertIn("except trade_tick_value 1.0 -> 1.02 (+2.0000%), allowed by --profit-conversion snapshot", j["swap"]["check"])
        self.assertEqual(j["profit_conversion"]["tick_value_at_check"], 1.02)
        # a swap rate that moved as well still refuses, named; nothing written
        r3, o3 = cli("--swap-receipt", rec, "--profit-conversion", "snapshot", "--swap-check",
                     receipt_copy(currency_profit="JPY", trade_tick_value=1.02, swap_long=-7.95))
        self.assertEqual(r3.returncode, 4, r3.stdout + r3.stderr); self.assertIn("swap_long -7.88 -> -7.95", r3.stdout)
        self.assertNotIn("trade_tick_value", r3.stdout); self.assertFalse(os.path.exists(o3))
    def test_without_the_flag_a_moved_tick_value_still_refuses(self):
        r, o = cli("--swap-receipt", REC, "--swap-check", receipt_copy(trade_tick_value=1.02))
        self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("trade_tick_value 1.0 -> 1.02", r.stdout)
        self.assertFalse(os.path.exists(o))
    def test_the_flag_on_an_account_currency_symbol_changes_no_result(self):
        r0, o0 = cli("--swap-receipt", REC)
        r1, o1 = cli("--swap-receipt", REC, "--profit-conversion", "snapshot")
        self.assertEqual((r0.returncode, r1.returncode), (0, 0), r1.stdout + r1.stderr)
        self.assertEqual(starts_and_cuts(o1), starts_and_cuts(o0))
        pc = json.load(open(o1, encoding="utf-8"))["profit_conversion"]
        self.assertFalse(pc["needed"])
        self.assertIn("profit conversion snapshot: not needed, the profit currency is the account currency", json.loads(r1.stdout)["notes"])
    def test_the_flag_needs_a_receipt(self):
        r, o = cli("--no-swap", "--profit-conversion", "snapshot")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr); self.assertIn("--profit-conversion needs --swap-receipt", r.stderr)
        self.assertFalse(os.path.exists(o))

if __name__ == "__main__":
    unittest.main(verbosity=2)
