"""Swap in the mirror's MLPS P/L (Claude-Mac goatai#2943 7354336655), built from regression 3's one miss.

The case: first-EX5 check 3's NBar reversed SET (02eabfa6) on T3's WS30 bars. The BUY sequence started 2026.11.03 06:00
held three of its levels over the 11-03/11-04 rollover. The EA (T3 12-02, pass 25) closed it on MLPS at 05:03:20, its
sequence P/L counting swap (GOAT V1.49.mq5:1952, POSITION_PROFIT + POSITION_SWAP), and started the next BUY sequence at
05:04:00. The tester booked -8.04 swap on the three closing deals. The mirror up to 92750eba left swap out: it crossed the
limit at 05:06 and started at 05:07, regression 3's 84 of 85.

Fixture (fixtures/ws30-20261104-swap, MANIFEST.json): a slice of T3's WS30 bar export, the SET and T3's swap receipt, each
pinned by sha256 below. On this slice the mirror gives the same 11-03..11-04 exits, starts and charges as on the full window.
  python -B test_swap_mlps.py      (B57_MIRROR_UNDER_TEST=<file> runs it against another copy, e.g. 92750eba: the case fails)"""
import os, sys, json, unittest, inspect, hashlib, tempfile, subprocess
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import synth as S

B = S.B
FIX = os.path.join(S.HERE, "fixtures", "ws30-20261104-swap")
SET = os.path.join(FIX, "b57fx-c3-nbar-rev__current.set")
REC = os.path.join(FIX, "swap-receipt-t3-ws30-20261202T1821Z.json")
BARS = os.path.join(FIX, "bars.npz")
PINS = {SET: "02eabfa6d6c8c5f08ab34e48e057bc7810a8022c61c403140d451d9c70ba42c5",
        REC: "3019b107d7e96d5647049a34f159d687cf3584f83b03d85b0a202e8c7eeb9dc2",
        BARS: "a32562fb33bc49ff1eb8fbe8bdb14a790d2db0dedc4fd86a2b74dc46f6190926"}
SPEC_SHA = "dcc644fd5d2a71e6700c6676a4f968f2e956d23479c8f3cf06305d03a65c73dd"
T0, T1 = B.mk(2026, 11, 3), B.mk(2026, 11, 5)
SEQ_START = "2026-11-03 06:00"
EA_EXIT = "2026-11-04 05:03"                                                          # 05:03:20, in the 05:03 M1 bar
EA_RESTART = ("2026.11.04 05:04", "SELL", "BUY", "2026.11.04 04:00", "51422", "51521")  # the EA's evidence line
SHA = lambda p: hashlib.sha256(open(p, "rb").read()).hexdigest()
_TMP = tempfile.mkdtemp(prefix="b57-swap-tests-")

def has_swap(): return "swap" in inspect.signature(B.profile).parameters
def market():
    with np.load(BARS) as z: m5, m1 = z["m5"], z["m1"]
    return B.Market("WS30", m5, 1.0, m1)
def run_case(with_swap=True):
    kw = {}
    if with_swap and has_swap():
        spec, _ = B.load_swap_receipt(REC, "WS30"); kw["swap"] = B.swap_model(spec)
    return B.profile(market(), SET, T0, T1, loo=False, keep_entries=True, **kw)
def case_exit(r):
    ex = [(B.ts(t), B.SIDE[sd], why) for (t, sd, why, st, legs) in r["_exits"] if B.ts(st) == SEQ_START and sd == B.BUY]
    assert len(ex) == 1, ex
    return ex[0]
def next_buy_start(r, after):
    st = [x for x in r["_b57_starts"] if x["side"] == "BUY" and x["time"] > after.replace("-", ".")]
    x = st[0]; return (x["time"], x["signal"], x["side"], x["bar"], x["close"], x["level"])
def receipt_copy(**edit):
    """A copy of the receipt with WS30's spec fields edited; 'fix_sha' recomputes the recorded spec sha (a genuine new read)."""
    fix_sha = edit.pop("fix_sha", True)
    rec = json.load(open(REC, encoding="utf-8")); rec["symbols"]["WS30"]["spec"].update(edit)
    if fix_sha: rec["symbols"]["WS30"]["spec_sha256"] = B.swap_spec_sha(rec["symbols"]["WS30"]["spec"])
    p = tempfile.mktemp(suffix=".json", dir=_TMP)
    with open(p, "w", encoding="utf-8") as fh: json.dump(rec, fh)
    return p

class The1104Case(unittest.TestCase):
    def test_fixture_is_the_case(self):
        for p, want in PINS.items(): self.assertEqual(SHA(p), want, os.path.basename(p))
        rec = json.load(open(REC, encoding="utf-8"))["symbols"]["WS30"]
        self.assertEqual(rec["spec_sha256"], SPEC_SHA)
        self.assertEqual((rec["spec"]["swap_mode"], rec["spec"]["swap_long"], rec["spec"]["swap_short"], rec["spec"]["swap_rollover3days"]), (1, -7.88, 3.6, 5))
    def test_mlps_exit_and_restart_match_the_ea(self):
        r = run_case(True)
        self.assertEqual(case_exit(r), (EA_EXIT, "buy", "MLPS"), "the EA closed the 11-03 06:00 BUY sequence on MLPS at 05:03:20")
        self.assertEqual(next_buy_start(r, EA_EXIT), EA_RESTART, "the EA started the next BUY sequence at 05:04:00")
    def test_swap_charged_is_the_testers(self):
        r = run_case(True)
        self.assertTrue("_swap_log" in r, "this mirror charges no swap")
        log = [(B.ts(t), B.SIDE[sd], n, amt, mult) for (t, sd, st, n, amt, mult) in r["_swap_log"] if B.ts(st) == SEQ_START]
        # the tester booked -2.21, -2.68, -3.15 on the three closing deals of the levels opened before 11-04 00:00 (0.28, 0.34, 0.40 lots)
        self.assertEqual(log, [("2026-11-04 00:00", "buy", 3, -8.04, 1)])
    def test_without_swap_the_miss_returns(self):
        r = run_case(False)                      # swap left out, as up to 92750eba: the 12-01 mirror's 05:06 / 05:07
        self.assertEqual(case_exit(r), ("2026-11-04 05:06", "buy", "MLPS"))
        self.assertEqual(next_buy_start(r, "2026-11-04 05:06")[0], "2026.11.04 05:07")
    def test_cli_with_receipt_and_check(self):
        # the command line regression 3 runs: --swap-receipt with --swap-check (a fresh read; here the same spec) -> the EA's restart
        d5 = os.path.join(_TMP, "m5"); os.makedirs(d5, exist_ok=True)
        with np.load(BARS) as z: np.save(os.path.join(d5, "WS30.npy"), z["m5"])
        out = os.path.join(_TMP, "starts-%d.json" % os.getpid())
        if os.path.exists(out): os.remove(out)
        base = [sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", SET, "--symbol", "WS30", "--bars", d5, "--m1", BARS,
                "--from", "2026-11-03", "--to", "2026-11-05", "--no-variants"]
        r = subprocess.run(base + ["--b57-starts-out", out, "--swap-receipt", REC, "--swap-check", receipt_copy()], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        j = json.load(open(out, encoding="utf-8"))
        self.assertIn(EA_RESTART, [(x["time"], x["signal"], x["side"], x["bar"], x["close"], x["level"]) for x in j["starts"]])
        self.assertEqual((j["swap"]["spec_sha256"], j["swap"]["receipt_sha256"], j["swap"]["charges"] > 0), (SPEC_SHA, PINS[REC], True))
        self.assertIn("equals the receipt's", j["swap"]["check"])
        # broker swap drifted: the fresh read differs -> refused (exit 4), the field named, nothing written
        out2 = out + ".drift"
        r = subprocess.run(base + ["--b57-starts-out", out2, "--swap-receipt", REC, "--swap-check", receipt_copy(swap_long=-7.95)], capture_output=True, text=True)
        self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("REFUSED (swap spec)", r.stdout); self.assertIn("swap_long -7.88 -> -7.95", r.stdout)
        self.assertFalse(os.path.exists(out2))

class SwapSpec(unittest.TestCase):
    def test_receipt_sha_must_be_its_specs(self):
        with self.assertRaises(B.SwapSpecRefused): B.load_swap_receipt(receipt_copy(swap_long=-7.89, fix_sha=False), "WS30")
    def test_missing_symbol_or_field(self):
        with self.assertRaises(B.SwapSpecRefused): B.load_swap_receipt(REC, "NDX")
        rec = json.load(open(REC, encoding="utf-8")); del rec["symbols"]["WS30"]["spec"]["swap_rollover3days"]
        rec["symbols"]["WS30"]["spec_sha256"] = B.swap_spec_sha(rec["symbols"]["WS30"]["spec"])
        p = tempfile.mktemp(suffix=".json", dir=_TMP)
        with open(p, "w", encoding="utf-8") as fh: json.dump(rec, fh)
        with self.assertRaises(B.SwapSpecRefused): B.load_swap_receipt(p, "WS30")
    def test_live_spec_must_equal_the_receipt(self):
        pinned = B.load_swap_receipt(REC, "WS30")
        B.swap_check(pinned, B.load_swap_receipt(receipt_copy(), "WS30"), "WS30")          # same spec: passes
        for edit in (dict(swap_long=-7.95), dict(swap_short=3.5), dict(swap_rollover3days=3), dict(swap_mode=2), dict(trade_tick_value=0.5)):
            with self.assertRaises(B.SwapSpecRefused) as cm: B.swap_check(pinned, B.load_swap_receipt(receipt_copy(**edit), "WS30"), "WS30")
            self.assertIn(list(edit)[0], str(cm.exception))
    def test_only_points_mode_in_the_account_currency(self):
        spec, _ = B.load_swap_receipt(REC, "WS30")
        self.assertEqual(B.swap_model(spec), dict(buy=-7.88, sell=3.6, r3=5))
        for edit in (dict(swap_mode=0), dict(swap_mode=2), dict(currency_profit="EUR")):
            with self.assertRaises(B.SwapSpecRefused): B.swap_model(dict(spec, **edit))
        self.assertEqual(B.swap_model(dict(spec, point=0.01, trade_tick_value=1.0, trade_tick_size=0.01))["buy"], -7.88)
    def test_night_multipliers(self):
        day = lambda y, m, d: B.mk(y, m, d) // 86400                         # 2026-11-02 is a Monday
        self.assertEqual(B.swap_mults(day(2026, 11, 2), day(2026, 11, 3), 5), [1])          # Mon -> Tue
        self.assertEqual(B.swap_mults(day(2026, 11, 5), day(2026, 11, 6), 5), [1])          # Thu -> Fri: x1 (the booked swap)
        self.assertEqual(B.swap_mults(day(2026, 11, 6), day(2026, 11, 9), 5), [3, 0, 0])    # Fri -> Mon: Friday x3, Sat/Sun x0
        self.assertEqual(B.swap_mults(day(2026, 11, 3), day(2026, 11, 6), 5), [1, 1, 1])    # Tue -> Fri
        self.assertEqual(B.swap_mults(day(2026, 11, 4), day(2026, 11, 5), 3), [3])          # Wed -> Thu with the FX triple day
        self.assertEqual(B.swap_mults(day(2026, 11, 4), day(2026, 11, 4), 5), [])           # same day
    def test_each_charge_rounded_to_the_cent(self):
        # the tester's per-night charges on 12-02: 0.28 x -7.88 = -2.2064 -> -2.21; 0.34 x 3.6 = 1.224 -> 1.22 (two nights booked 2.44, not 2.45)
        for x, want in ((-2.2064, -2.21), (1.224, 1.22), (1.008, 1.01), (3.152, 3.15), (-3.7824, -3.78), (0.005, 0.01), (-0.005, -0.01), (0.0, 0.0)):
            self.assertEqual(B.money_round(x), want, x)

class ContractValue(unittest.TestCase):
    """Claude-Mac goatai#2943 7355479285 item 1: with a receipt, money per 1.0 of price per lot comes from the spec
    (trade_tick_value / trade_tick_size); a --contract-value that differs from it is refused. The pre-fix mirror ignores the
    receipt here and uses its by-symbol table (WS30 = 1.0), so every test below fails on it."""
    def cli(self, *extra, out=True):
        d5 = os.path.join(_TMP, "m5cv"); os.makedirs(d5, exist_ok=True)
        with np.load(BARS) as z: np.save(os.path.join(d5, "WS30.npy"), z["m5"])
        o = tempfile.mktemp(suffix=".json", dir=_TMP)
        argv = [sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", SET, "--symbol", "WS30", "--bars", d5, "--m1", BARS,
                "--from", "2026-11-03", "--to", "2026-11-05", "--no-variants", "--json"] + (["--b57-starts-out", o] if out else []) + list(extra)
        r = subprocess.run(argv, capture_output=True, text=True)
        return r, o
    def test_spec_contract_value(self):
        spec, _ = B.load_swap_receipt(REC, "WS30")
        self.assertEqual(B.spec_contract_value(spec), 1.0)                                  # WS30: 1.0 / 1.0, the table's value too
        self.assertEqual(B.spec_contract_value(dict(spec, trade_tick_value=2.5, trade_tick_size=0.5)), 5.0)
        self.assertEqual(B.spec_contract_value(dict(spec, trade_tick_value=1.0, trade_tick_size=1e-05)), 1.0 / 1e-05)
        for edit in (dict(trade_tick_size=0.0), dict(trade_tick_value=0.0), dict(trade_tick_value=-1.0)):
            with self.assertRaises(B.SwapSpecRefused): B.spec_contract_value(dict(spec, **edit))
    def test_cli_takes_the_receipts_value(self):
        r, o = self.cli("--swap-receipt", receipt_copy(trade_tick_value=2.0))
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        rep = json.loads(r.stdout); cv = json.load(open(o, encoding="utf-8"))["contract_value"]
        self.assertEqual((cv["value"], cv["by_symbol"]), (2.0, 1.0)); self.assertTrue(cv["source"].startswith("the receipt's spec"), cv)
        self.assertEqual(rep["entries"]["contract_value"], 2.0)                             # the value the engine ran on
        self.assertIn("contract value: the receipt's 2 replaces the by-symbol assumption 1", rep["notes"])
        r1, o1 = self.cli("--swap-receipt", REC)                                            # WS30 as read: 1.0 both ways, no note
        self.assertEqual(r1.returncode, 0, r1.stdout + r1.stderr)
        self.assertEqual(json.load(open(o1, encoding="utf-8"))["contract_value"]["value"], 1.0)
        self.assertFalse([n for n in json.loads(r1.stdout)["notes"] if n.startswith("contract value")])
    def test_cli_refuses_a_flag_that_differs(self):
        rec = receipt_copy(trade_tick_value=2.0)
        r, o = self.cli("--swap-receipt", rec, "--contract-value", "1.0")
        self.assertEqual(r.returncode, 5, r.stdout + r.stderr); self.assertIn("REFUSED (contract value)", r.stdout)
        self.assertFalse(os.path.exists(o))
        r, o = self.cli("--swap-receipt", rec, "--contract-value", "2.0")                   # equal to the spec: runs
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr); self.assertEqual(json.load(open(o, encoding="utf-8"))["contract_value"]["value"], 2.0)
    def test_cli_refuses_a_receipt_with_no_contract_value(self):
        # a zero tick size or tick value is a refusal (exit 4), not a crash and not a run on a zero value
        for edit in (dict(trade_tick_size=0.0), dict(trade_tick_value=0.0)):
            r, o = self.cli("--swap-receipt", receipt_copy(**edit))
            self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("REFUSED (swap spec)", r.stdout)
            self.assertFalse(os.path.exists(o))
    def test_cli_without_a_receipt(self):
        r, o = self.cli("--no-swap")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(json.load(open(o, encoding="utf-8"))["contract_value"], dict(value=1.0, by_symbol=1.0, source="by symbol (an assumption: contract_value())"))
        r, o = self.cli("--no-swap", "--contract-value", "3.0")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(json.load(open(o, encoding="utf-8"))["contract_value"], dict(value=3.0, by_symbol=1.0, source="--contract-value"))

if __name__ == "__main__":
    unittest.main(verbosity=2)
