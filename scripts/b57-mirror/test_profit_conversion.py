"""Profit conversion per-time in the mirror (the mirror fix, item 1: Claude-Mac goatai#2943; GOAT-EA#378's snapshot mode
reworked, never merged).

The terminal prices a profit currency other than the account's at the conversion quote of each moment: a profitable amount
at the quote giving the smaller account amount, a losing amount at the other (USDxxx: 1/ask and 1/bid; xxxUSD: bid and ask).
The EA sizes a start from SYMBOL_TRADE_TICK_VALUE, the profit value at the start tick (b57:1034-1046); its MLPS P/L reads
each open level's POSITION_PROFIT (b57:1952) and adds each closing deal's DEAL_PROFIT (b57:1591), which the tester converts
by their own sign at their own moment; a swap charge is converted by its sign at the first check after the server midnight,
where the mirror charges it. --profit-conversion per-time does the same (ProfitConversion).

READ_1203 is T3's live read of 2026-12-03 04:27Z (Ops PC research\\b57-conv-check\\rate-rule-1203\\read-20261203T042727Z.json,
terminal build 6230, a USD account), round 0: each symbol's quote, tick size and tick values, and its conversion symbol's
quote, written here as the terminal's doubles (CI cannot read the Ops PC). The wiring tests move the profit and the loss
values apart with a stand-in conversion (Fixed) on the WS30 fixtures, whose profit currency is the account's, and run a real
conversion on synthetic bars. Every expected value comes from T3's read, from a run without a conversion, or from the bars;
none is read off the code under test.
  python -B test_profit_conversion.py      (B57_MIRROR_UNDER_TEST=<file> runs it against another copy; f694d963 fails)"""
import os, sys, json, math, random, unittest, hashlib, tempfile, subprocess
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import synth as S

B = S.B
NBF = os.path.join(S.HERE, "fixtures", "ws30-20261104-swap"); CPF = os.path.join(S.HERE, "fixtures", "ws30-20261026-cumpartial")
NB_SET = os.path.join(NBF, "b57fx-c3-nbar-rev__current.set"); NB_BARS = os.path.join(NBF, "bars.npz")
CP_SET = os.path.join(CPF, "b57cp-nbar-built-cumpartial__current.set"); CP_BARS = os.path.join(CPF, "bars.npz")
REC = os.path.join(NBF, "swap-receipt-t3-ws30-20261202T1821Z.json")
PINS = {NB_SET: "02eabfa6d6c8c5f08ab34e48e057bc7810a8022c61c403140d451d9c70ba42c5",
        NB_BARS: "a32562fb33bc49ff1eb8fbe8bdb14a790d2db0dedc4fd86a2b74dc46f6190926",
        CP_SET: "57917c1acc8319972ee344875e5e02e7547a312cfbff29b3d533046c7b271962",
        CP_BARS: "f4b40533786c3320e45fc561e32a77377baaf792a3416d6815c2d5d9a75032be",
        REC: "3019b107d7e96d5647049a34f159d687cf3584f83b03d85b0a202e8c7eeb9dc2"}
NB_T = (B.mk(2026, 11, 3), B.mk(2026, 11, 5)); CP_T = (B.mk(2026, 10, 20), B.mk(2026, 10, 30))
COM = 0.35                       # T3's WS30 commission per lot per side (test_cumpartial_money.py)
_TMP = tempfile.mkdtemp(prefix="b57-conversion-tests-")
def raw(p):
    with open(p, "rb") as fh: return fh.read()
SHA = lambda p: hashlib.sha256(raw(p)).hexdigest()

# T3's read, 2026-12-03 04:27Z, round 0 (the three later rounds agree with the rule the same way):
# (symbol, conversion symbol, bid, ask, tick size, tick value profit, tick value loss, conversion bid, conversion ask, inverse,
#  profit currency, digits). SYMBOL_TRADE_TICK_VALUE equals the profit value on all seven; contract 100000; account USD.
READ_1203 = [
    ("USDCAD", "USDCAD", 1.42657, 1.42666, 1e-05, 0.700937854849789, 0.7009820758883196, 1.42657, 1.42666, True, "CAD", 5),
    ("USDJPY", "USDJPY", 160.82, 160.828, 0.001, 0.6217822767179845, 0.6218132073125233, 160.82, 160.828, True, "JPY", 3),
    ("GBPJPY", "USDJPY", 208.478, 208.497, 0.001, 0.6217822767179845, 0.6218132073125233, 160.82, 160.828, True, "JPY", 3),
    ("EURCHF", "USDCHF", 0.92148, 0.92153, 1e-05, 1.1737640264801166, 1.1738191379472251, 0.85192, 0.85196, True, "CHF", 5),
    ("USDCHF", "USDCHF", 0.85192, 0.85196, 1e-05, 1.1737640264801166, 1.1738191379472251, 0.85192, 0.85196, True, "CHF", 5),
    ("EURGBP", "GBPUSD", 0.83432, 0.8344, 1e-05, 1.2963400000000003, 1.2964000000000002, 1.29634, 1.2964, False, "GBP", 5),
    ("EURAUD", "AUDUSD", 1.63351, 1.63362, 1e-05, 0.66211, 0.66217, 0.66211, 0.66217, False, "AUD", 5),
]
READ_1203_T = 1796279246                                     # the read's quote time (the terminal's symbol time, round 0)
CPOINT = {"USDJPY": 0.001, "USDCHF": 1e-05, "GBPUSD": 1e-05, "AUDUSD": 1e-05}

def fx_spec(symbol, profit, tick_size, tick_value, digits, swap=(0.0, 0.0), r3=3, account="USD"):
    """A receipt spec of an FX symbol (every field load_swap_receipt checks); point = tick size."""
    return dict(swap_mode=1, swap_long=swap[0], swap_short=swap[1], swap_rollover3days=r3, trade_contract_size=100000.0,
                trade_tick_value=tick_value, trade_tick_size=tick_size, point=tick_size, digits=digits, currency_base=symbol[:3],
                currency_profit=profit, currency_margin=symbol[:3], trade_calc_mode=0, account_currency=account)
def quote_bars(times, bids, spread_pts):
    """Flat bars (open = high = low = close = the bid) at the given times, the given spread in points."""
    t = np.asarray(times, np.int64); b = np.asarray(bids, float)
    return B._struct(t, b, b, b, b, np.full(len(t), spread_pts, np.int64))
def m5_of(m1):
    a = B.aggregate(m1, 300)
    return B._struct(a["t"], a["o"], a["h"], a["l"], a["c"], np.full(len(a["t"]), int(m1["spread"][0]), np.int64))
def write_receipt(path, specs):
    rec = dict(symbols={s: dict(spec=sp, spec_sha256=B.swap_spec_sha(sp)) for s, sp in specs.items()})
    with open(path, "w", encoding="utf-8") as fh: json.dump(rec, fh)
    return path

class Fixed:
    """A stand-in conversion: (profit, loss) by tick index k, the same on every check, and the swap points it charges. It moves
    the two values apart on bars whose own profit currency is the account's."""
    def __init__(self, P, L, swap_pts=(-7.88, 3.6), point=1.0):      # WS30's receipt: swap -7.88 / 3.6 points, point 1.0
        self.P = list(P); self.L = list(L); self.swap_pts = {B.BUY: swap_pts[0], B.SELL: swap_pts[1]}; self.point = point; self.bound = None
    def bind(self, T, base_min=5, exact=False): self.bound = (len(T), base_min)   # exact: ProfitConversion.bind's item-5 switch, nothing to do here
    def at(self, i, k, bid, ask): return self.P[k], self.L[k]

def ws30(npz, conv=None, cv=1.0):
    with np.load(npz) as z: m5, m1 = z["m5"], z["m1"]
    M = B.Market("WS30", m5, 1.0, m1); M.cv = cv
    if conv is not None: M.conv = conv
    return M
def ws30_swap():
    spec, _ = B.load_swap_receipt(REC, "WS30"); return B.swap_model(spec)
def engine(M, set_path, window, over=None, swap=None, commission=None):
    d, _ = B.read_set(set_path); p = B.P(d, {k: str(v) for k, v in (over or {}).items()} or None)
    C = B.Checks(M, p, window[0], window[1], [])
    return B.run_engine(C, p, C.comb(B.BUY), C.comb(B.SELL), swap=ws30_swap() if swap is None else swap, commission=commission)

TUE, WED = S.MON + 86400, S.MON + 2 * 86400                  # 2026-08-04, 2026-08-05
def brk_path(day, after=()):
    """M1 bars at 1.10000. At 10:59 of `day` the level steps to 1.10100, so the 10:00 H1 bar closes above the three before it
    and the B57 NBar start buys at 11:00 at the ask 1.10105 (spread 5 points). after: (hh, mm, level) steps later that day."""
    p = S.Path(weeks=2).set_level(day + 10 * 3600 + 59 * 60, 1.10100)
    for hh, mm, v in after: p.set_level(day + hh * 3600 + mm * 60, v)
    return p.build()

class TheRule(unittest.TestCase):
    def test_read_1203_is_the_rule(self):
        # each tick value T3 reported is the rule's at the quotes it reported with it: profit and loss, times the tick size
        for (sym, cs, bid, ask, tsize, tvp, tvl, cbid, cask, inverse, prof, digits) in READ_1203:
            self.assertLess(tvp, tvl, sym)                   # the read itself: a profit is worth less than a loss of the same size
            pc = B.ProfitConversion(fx_spec(sym, prof, tsize, tvp, digits), sym, None if cs == sym else cs)
            self.assertEqual((pc.own, pc.inverse, pc.conv_symbol), (cs == sym, inverse, cs), sym)
            if not pc.own:
                pc.attach(quote_bars([READ_1203_T], [cbid], int(round((cask - cbid) / CPOINT[cs]))), CPOINT[cs]); pc.bind([READ_1203_T])
            for k in range(4):
                vp, vl = pc.at(0, k, bid, ask)
                self.assertTrue(math.isclose(vp * tsize, tvp, rel_tol=1e-12, abs_tol=0.0), (sym, k, vp * tsize, tvp))
                self.assertTrue(math.isclose(vl * tsize, tvl, rel_tol=1e-12, abs_tol=0.0), (sym, k, vl * tsize, tvl))

    def test_three_cases(self):
        own = B.ProfitConversion(fx_spec("USDCAD", "CAD", 1e-5, 0.7, 5), "USDCAD")
        self.assertEqual(own.at(0, 0, 1.25, 1.28), (100000.0 / 1.28, 100000.0 / 1.25))          # its own ask, its own bid
        self.assertTrue(B.ProfitConversion(fx_spec("USDCAD", "CAD", 1e-5, 0.7, 5), "USDCAD", "USDCAD").own)
        t = [B.mk(2026, 8, 5, 10, 0)]
        inv = B.ProfitConversion(fx_spec("GBPJPY", "JPY", 0.001, 0.6, 3), "GBPJPY", "USDJPY", quote_bars(t, [150.0], 10), 0.001); inv.bind(t)
        self.assertEqual(inv.at(0, 0, 9.9, 9.9), (100000.0 / (150.0 + 10 * 0.001), 100000.0 / 150.0))   # USDJPY's ask and bid, never GBPJPY's
        drc = B.ProfitConversion(fx_spec("EURGBP", "GBP", 1e-5, 1.3, 5), "EURGBP", "GBPUSD", quote_bars(t, [1.25], 6), 1e-5); drc.bind(t)
        self.assertEqual(drc.at(0, 0, 9.9, 9.9), (100000.0 * 1.25, 100000.0 * (1.25 + 6 * 1e-5)))     # GBPUSD's bid and ask

    def test_refusals(self):
        R = B.SwapSpecRefused; gj = fx_spec("GBPJPY", "JPY", 0.001, 0.6, 3); t = [B.mk(2026, 8, 5, 10, 0)]
        for f, msg in ((lambda: B.ProfitConversion(fx_spec("EURUSD", "USD", 1e-5, 1.0, 5), "EURUSD"), "nothing to convert"),
                       (lambda: B.ProfitConversion(gj, "GBPJPY"), "name the conversion symbol"),
                       (lambda: B.ProfitConversion(gj, "GBPJPY", "EURJPY"), "does not quote JPY against USD"),
                       (lambda: B.ProfitConversion(fx_spec("USDCAD", "CAD", 1e-5, 0.7, 5), "USDCAD", "USDJPY"), "does not quote CAD against USD")):
            with self.assertRaises(R) as cm: f()
            self.assertIn(msg, str(cm.exception))
        pc = B.ProfitConversion(gj, "GBPJPY", "USDJPY")
        with self.assertRaises(R): pc.bind(t)                                              # no bars attached
        for bars, pt in ((None, 0.001), (quote_bars([], [], 8), 0.001), (quote_bars(t, [150.0], 8), 0.0), (quote_bars(t, [150.0], 8), None)):
            with self.assertRaises(R): pc.attach(bars, pt)
        with self.assertRaises(R): pc.attach(quote_bars(t, [150.0], 8), 0.001, quote_bars([], [], 8))   # an empty M1 set
        pc.attach(quote_bars(t, [150.0], 8), 0.001)
        with self.assertRaises(R) as cm: pc.bind([t[0] - 60, t[0]])                        # no bar at or before the first check
        self.assertIn("no bar at or before", str(cm.exception))
        with self.assertRaises(R) as cm: pc.bind(t, 1)                                     # a run on M1, and no M1 bars given
        self.assertIn("no M1 bars", str(cm.exception))

    def test_bind_follows_the_bars_of_the_runs_base(self):
        t = B.mk(2026, 8, 5, 10, 0)
        m1 = B._struct(np.array([t, t + 60], np.int64), [150.0, 150.5], [150.6, 150.7], [149.9, 149.8], [150.5, 150.0], np.array([8, 10], np.int64))
        pc = B.ProfitConversion(fx_spec("GBPJPY", "JPY", 0.001, 0.6, 3), "GBPJPY", "USDJPY"); pc.attach(quote_bars([t], [140.0], 8), 0.001, m1)
        pc.bind([t, t + 60, t + 120], 1)
        self.assertEqual(pc.bid, [[150.0, 149.9, 150.6, 150.5],                  # an up bar: open, low, high, close
                                  [150.5, 150.7, 149.8, 150.0],                  # a down bar: open, high, low, close
                                  [150.0, 150.0, 150.0, 150.0]])                 # a minute without a bar of its own: the last close
        for i, sp in ((0, 8), (1, 10), (2, 10)):
            self.assertEqual(pc.ask[i], [x + sp * 0.001 for x in pc.bid[i]])
        self.assertEqual(pc.bound, dict(base="M1", checks=3, without_own_bar=1))
        pc.bind([t, t + 300], 5)                                                 # a run on M5 reads the M5 bars
        self.assertEqual((pc.bid, pc.bound), ([[140.0] * 4, [140.0] * 4], dict(base="M5", checks=2, without_own_bar=1)))

    def test_bind_on_the_b57_path_quotes_as_the_tester(self):
        # Fix item 5 (exact, the B57 path): the quotes are prices of the conversion symbol's digits (a stored 149.90800000000002
        # reads 149.908), and the ask carries the tester's spread: a zero spread field takes the last non-zero one (tester_spread)
        t = B.mk(2026, 8, 5, 10, 0)
        m1 = B._struct(np.array([t, t + 60, t + 120], np.int64), [150.0, 150.5, 150.0], [150.6, 150.7, 150.2], [np.nextafter(149.908, 200.0), 149.8, 149.95],
                       [150.5, 150.0, 150.1], np.array([8, 0, 10], np.int64))
        pc = B.ProfitConversion(fx_spec("GBPJPY", "JPY", 0.001, 0.6, 3), "GBPJPY", "USDJPY"); pc.attach(quote_bars([t], [140.0], 8), 0.001, m1)
        pc.bind([t, t + 60, t + 120], 1, True)
        self.assertEqual(pc.bid[0], [150.0, 149.908, 150.6, 150.5])
        for i, sp in ((0, 8), (1, 8), (2, 10)):                                  # the 10:01 bar's field 0 quotes 10:00's 8
            self.assertEqual(pc.ask[i], [round(x + sp * 0.001, 3) for x in pc.bid[i]])
        pc.bind([t, t + 60, t + 120], 1)                                         # off the B57 path: item 1's stored quotes and field
        self.assertEqual(pc.bid[0][1], np.nextafter(149.908, 200.0)); self.assertEqual(pc.ask[1], [x + 0 * 0.001 for x in pc.bid[1]])

    def test_the_profit_value_is_never_above_the_loss_value(self):
        rnd = random.Random(1203); T = [B.mk(2026, 8, 5) + 60 * i for i in range(200)]
        def bars(lo, hi, pt):
            o = [rnd.uniform(lo, hi) for _ in T]; c = [rnd.uniform(lo, hi) for _ in T]
            h = [max(a, b) + rnd.uniform(0, 50) * pt for a, b in zip(o, c)]; l = [min(a, b) - rnd.uniform(0, 50) * pt for a, b in zip(o, c)]
            return B._struct(np.array(T, np.int64), o, h, l, c, np.array([rnd.randint(0, 40) for _ in T], np.int64))
        inv = B.ProfitConversion(fx_spec("GBPJPY", "JPY", 0.001, 0.6, 3), "GBPJPY", "USDJPY", bars(140.0, 160.0, 0.001), 0.001); inv.bind(T)
        drc = B.ProfitConversion(fx_spec("EURGBP", "GBP", 1e-5, 1.3, 5), "EURGBP", "GBPUSD", bars(1.2, 1.4, 1e-5), 1e-5); drc.bind(T)
        own = B.ProfitConversion(fx_spec("USDCAD", "CAD", 1e-5, 0.7, 5), "USDCAD")
        for i in range(len(T)):
            for k in range(4):
                for pc in (inv, drc):
                    vp, vl = pc.at(i, k, None, None); self.assertLessEqual(vp, vl, (pc.conv_symbol, i, k))
                bid = rnd.uniform(1.3, 1.5); vp, vl = own.at(i, k, bid, bid + rnd.randint(0, 40) * 1e-5); self.assertLessEqual(vp, vl)

class Units(unittest.TestCase):
    def test_conv_money(self):
        self.assertEqual(B.conv_money(12.5, 2.0, 3.0), 25.0)                    # a profit at the profit value
        self.assertEqual(B.conv_money(-12.5, 2.0, 3.0), -37.5)                  # a loss at the loss value
        self.assertEqual(B.conv_money(0.0, 2.0, 3.0), 0.0)
        for u in (7.3, -7.3, 0.0): self.assertEqual(B.conv_money(u, 1.7, 1.7), u * 1.7)   # one value: the arithmetic before item 1

    def test_load_m1_named_reads_only_that_symbol(self):
        T = [B.mk(2026, 8, 5) + 60 * i for i in range(150)]
        gj, uj = quote_bars(T, [150.0] * 150, 8), quote_bars(T, [160.0] * 150, 8)
        p = os.path.join(_TMP, "named-a.npz"); np.savez(p, m1=gj, GBPJPY_m1=gj)
        self.assertIsNone(B.load_m1_named(p, "USDJPY"))
        self.assertEqual(float(B.load_m1(p, "USDJPY")["close"][0]), 150.0)    # load_m1 would hand back the traded symbol's bars
        p = os.path.join(_TMP, "named-b.npz"); np.savez(p, m1=gj, USDJPY_m1=uj)
        self.assertEqual(float(B.load_m1_named(p, "USDJPY")["close"][0]), 160.0)
        d = os.path.join(_TMP, "named-dir"); os.makedirs(d, exist_ok=True); np.save(os.path.join(d, "USDJPY.npy"), uj)
        self.assertEqual(float(B.load_m1_named(d, "USDJPY")["close"][0]), 160.0)
        self.assertIsNone(B.load_m1_named(None, "USDJPY"))

    def test_swap_model_per_time(self):
        uj = fx_spec("USDJPY", "JPY", 0.001, 0.6217822767179845, 3, swap=(10.4, -25.3))
        with self.assertRaises(B.SwapSpecRefused): B.swap_model(uj)                              # foreign, no flag: refused as before
        with self.assertRaises(B.SwapSpecRefused): B.swap_model(uj, conversion="snapshot")       # only per-time is modelled
        m = B.swap_model(uj, conversion="per-time"); pv = 0.001 * 0.6217822767179845 / 0.001
        self.assertEqual((m["buy"], m["sell"], m["r3"]), (10.4 * pv, -25.3 * pv, 3))           # the receipt's values, for the record
        self.assertTrue(m["charged"].startswith("per-time"))
        ws, _ = B.load_swap_receipt(REC, "WS30")
        self.assertEqual(B.swap_model(ws, conversion="per-time"), B.swap_model(ws))            # the account currency: nothing changes
        with self.assertRaises(B.SwapSpecRefused): B.swap_model(ws, conversion="snapshot")

    def test_swap_check_lets_only_the_tick_value_move(self):
        a = fx_spec("USDJPY", "JPY", 0.001, 0.6217822767179845, 3, swap=(10.4, -25.3)); pa = (a, B.swap_spec_sha(a))
        b = dict(a, trade_tick_value=0.6218132073125233); pb = (b, B.swap_spec_sha(b))
        mv = ("trade_tick_value",)
        self.assertEqual(B.swap_check(pa, (dict(a), pa[1]), "USDJPY", moving=mv), [])
        self.assertEqual(B.swap_check(pa, pb, "USDJPY", moving=mv), [("trade_tick_value", 0.6217822767179845, 0.6218132073125233)])
        with self.assertRaises(B.SwapSpecRefused) as cm: B.swap_check(pa, pb, "USDJPY")        # without the flag: refused, the field named
        self.assertIn("trade_tick_value", str(cm.exception))
        c = dict(b, swap_long=10.5)
        with self.assertRaises(B.SwapSpecRefused) as cm: B.swap_check(pa, (c, B.swap_spec_sha(c)), "USDJPY", moving=mv)
        self.assertIn("swap_long 10.4 -> 10.5", str(cm.exception)); self.assertNotIn("trade_tick_value", str(cm.exception))

class OnTheFixtures(unittest.TestCase):
    def test_fixtures_are_pinned(self):
        for p, want in PINS.items(): self.assertEqual(SHA(p), want, os.path.basename(p))

    def test_equal_values_change_nothing(self):
        # a conversion whose profit and loss values both equal the contract value (WS30: 1.0) runs exactly as without one
        for set_path, npz, win, com in ((NB_SET, NB_BARS, NB_T, None), (CP_SET, CP_BARS, CP_T, COM)):
            base = engine(ws30(npz), set_path, win, commission=com)
            conv = engine(ws30(npz, Fixed([1.0] * 4, [1.0] * 4)), set_path, win, commission=com)
            for k in ("starts", "exits", "legs", "start_lots", "swap_log", "cut_log"): self.assertEqual(conv[k], base[k], (os.path.basename(set_path), k))
            self.assertTrue(base["starts"] and base["swap_log"], "the run has starts and charges to compare")
        self.assertTrue(base["cut_log"], "CumPartial: closes before the sequence ends, compared too")

    def test_the_start_lot_is_sized_at_the_start_ticks_profit_value(self):
        # SolveStartLotsByRisk reads SYMBOL_TRADE_TICK_VALUE, the profit value, at the start tick (tick 0 of the check on M1):
        # the first start's lot is that of a run without a conversion whose contract value is that value, whatever the loss
        # value and the later ticks' values are.
        lots = []
        for v0, rest in ((2.0, 5.0), (5.0, 2.0)):
            conv = engine(ws30(NB_BARS, Fixed([v0] + [rest] * 3, [rest] * 4)), NB_SET, NB_T)
            plain = engine(ws30(NB_BARS, cv=v0), NB_SET, NB_T)
            self.assertEqual((conv["starts"][0], conv["start_lots"][0]), (plain["starts"][0], plain["start_lots"][0]), v0)
            lots.append(conv["start_lots"][0])
        self.assertGreater(lots[0], lots[1])                                   # money per lot up, lots down, at the same Risk

    def test_a_closing_deal_is_converted_by_its_sign(self):
        # fixed lots and no MLPS: the deals are the same whatever the values, only their money moves
        def cuts(set_path, npz, win, over, P, L):
            r = engine(ws30(npz, Fixed(P, L)), set_path, win, over, commission=COM)
            return [c[:8] for c in r["cut_log"]], [c[8] for c in r["cut_log"]]
        for set_path, npz, win, over, sign in (
                (CP_SET, CP_BARS, CP_T, dict(Mode_Lots=0, Sequence_MLPS_Hard_Close="false"), +1),                  # CumPartial: profitable cuts
                (NB_SET, NB_BARS, NB_T, dict(Mode_Lots=0, Sequence_MLPS_Hard_Close="false", Lots_Factor=-1), -1)):  # an unwind: cuts at a loss
            deals, base = cuts(set_path, npz, win, over, [1.0] * 4, [1.0] * 4)
            dP, mP = cuts(set_path, npz, win, over, [2.0] * 4, [1.0] * 4)
            dL, mL = cuts(set_path, npz, win, over, [1.0] * 4, [2.0] * 4)
            self.assertEqual((dP, dL), (deals, deals)); self.assertTrue(base)
            if sign > 0:
                self.assertTrue(min(base) >= 0 and max(base) > 0, base)
                self.assertEqual((mP, mL), ([B.money_round(2 * x) for x in base], base))
            else:
                self.assertTrue(max(base) < 0, base)
                self.assertEqual((mL, mP), ([B.money_round(2 * x) for x in base], base))

    def test_a_swap_charge_is_converted_by_its_sign_at_the_first_quote_after_midnight(self):
        over = dict(Mode_Lots=0, Sequence_MLPS_Hard_Close="false")
        def charges(P, L, pts):
            r = engine(ws30(NB_BARS, Fixed(P, L, swap_pts=pts)), NB_SET, NB_T, over)
            return [(x[0], x[1], x[2], x[3], x[5]) for x in r["swap_log"]], [x[4] for x in r["swap_log"]]
        keys, base = charges([1.0] * 4, [1.0] * 4, (-7.88, 3.6))
        self.assertTrue(any(k[1] == B.BUY for k in keys), keys)               # the 11-03 06:00 BUY sequence held over the 11-04 midnight
        # tick 0 carries the values (2 for a loss, 3 for a profit); ticks 1-3 carry 9, which no charge may read
        for pts, want in (((-7.88, 3.6), {B.BUY: 2.0, B.SELL: 3.0}),         # the buy swap a cost (loss value), the sell swap a credit (profit value)
                          ((7.88, -3.6), {B.BUY: -3.0, B.SELL: -2.0})):      # flipped: the buy swap a credit, the sell swap a cost
            k2, m2 = charges([3.0, 9.0, 9.0, 9.0], [2.0, 9.0, 9.0, 9.0], pts)
            self.assertEqual(k2, keys)
            for (when, side, start, n, mult), a, b in zip(keys, m2, base):
                f = want[side]                                                # each level to the cent: |round(f x) - f round(x)| <= 0.005 (1 + |f|)
                self.assertLessEqual(abs(a - f * b), 0.005 * (1 + abs(f)) * n + 1e-9, (B.ts(when), B.SIDE[side], a, b))

class Synthetic(unittest.TestCase):
    def test_mlps_reads_the_loss_value_of_each_tick(self):
        m1 = brk_path(WED, ((11, 1, 1.09700), (11, 2, 1.09500), (11, 3, 1.09000)))
        set_path = S.write_set(dict(Mode_Trade=1, Max_Seq_Trades=1, Risk=100, Sequence_MLPS_Hard_Close="true", Mode_Lots=0, Lots=0.1))
        def exits(P, L):
            M = S.market(B, m1); M.conv = Fixed(P, L, swap_pts=(0.0, 0.0), point=S.PT)
            r = engine(M, set_path, (TUE, S.MON + 4 * 86400), swap=dict(buy=0.0, sell=0.0, r3=5))
            self.assertEqual([(B.ts(t), sd) for t, sd in r["starts"]], [("2026-08-05 11:00", B.BUY)])
            return [(B.ts(t), why) for (t, sd, why, st, legs) in r["exits"]]
        # 0.1 lot bought at 1.10105, Risk 100: at a loss value of 1e5 the sequence crosses at a bid of 1.09105 (11:03's low
        # 1.08999), at 2e5 at 1.09605 (11:02's low 1.09499); a down bar's ticks are open, high, low, close
        self.assertEqual(exits([1e5] * 4, [1e5] * 4), [("2026-08-05 11:03", "MLPS")])
        self.assertEqual(exits([9e5] * 4, [1e5] * 4), [("2026-08-05 11:03", "MLPS")])           # the profit value plays no part in a loss
        self.assertEqual(exits([1e5] * 4, [2e5] * 4), [("2026-08-05 11:02", "MLPS")])
        self.assertEqual(exits([1e5] * 4, [1e5, 1e5, 2e5, 1e5]), [("2026-08-05 11:02", "MLPS")])  # 2e5 on the low's tick only

    def test_the_mlps_pl_converts_each_open_level_by_its_own_sign(self):
        # A CumPartial BUY sequence of three levels; its retrace cut closes the top level at a loss and leaves one level just
        # under water and one in profit. The P/L just after the cut, as the tester books it (the cut log's; what the MLPS reads
        # under Ledger_PositionJoin), converts each by its own sign.
        m1 = brk_path(WED, ((11, 1, 1.09800), (11, 2, 1.09500), (11, 5, 1.09800)))
        set_path = S.write_set(dict(Mode_Trade=1, Max_Seq_Trades=3, Sequence_MLPS_Hard_Close="false", Mode_Lots=0, Lots=0.1, Mode_Lots_Prog=5,
                                    Lots_Exponent=2.0, Lots_Factor=1.0, Partial_Profit_Factor=25, Grid_Exponent=1.0, Grid_Factor=1.0))
        M = S.market(B, m1); M.conv = Fixed([2e5] * 4, [1e5] * 4, swap_pts=(0.0, 0.0), point=S.PT)
        r = engine(M, set_path, (TUE, S.MON + 4 * 86400), swap=dict(buy=0.0, sell=0.0, r3=5), commission=0.0)
        # 11:00 buy 0.1 at 1.10105; 11:02 add 0.1 at 1.09805 (20 pips under); 11:03 add 0.2 at 1.09505 (CumPartial: standing x
        # (2 - 1)); 11:06 the ask is back at 1.09805, the retrace level: cut 25% of 0.4 = 0.1, the first level of that size (the
        # top one), at the bid 1.09800
        self.assertEqual([(B.ts(c[0]), c[1], B.ts(c[2]), c[3], round(c[4], 2), round(c[5], 2), c[6], c[7]) for c in r["cut_log"]],
                         [("2026-08-05 11:06", B.BUY, "2026-08-05 11:00", 0, 0.1, 0.1, True, 1.098)])
        c = r["cut_log"][0]
        self.assertEqual((c[8], c[11]), (-30.5, -30.5))                    # 0.1 x -0.00305 x 1e5: a loss at the loss value
        # open: 0.1 x (1.09800 - 1.09805) x 1e5 = -0.5 (a loss) and 0.2 x (1.09800 - 1.09505) x 2e5 = +118 (a profit);
        # all at the loss value it would be 28.0, the net converted as one amount 86.5
        self.assertAlmostEqual(c[12], -0.5 + 118.0 - 30.5, places=6)

    def gbpjpy(self, set_over, usdjpy_bid, swap=(-70.0, 0.0), window=(TUE, WED + 12 * 3600)):
        """A GBPJPY-like run through a real conversion: GBP base, JPY profit, USDJPY bars on the same minutes."""
        m1 = brk_path(TUE); spec = fx_spec("GBPJPY", "JPY", 1e-5, 0.9, 5, swap=swap, r3=5)
        uj = quote_bars(m1["time"], usdjpy_bid(m1["time"]), 8)
        M = S.market(B, m1, "GBPJPY"); M.conv = B.ProfitConversion(spec, "GBPJPY", "USDJPY"); M.conv.attach(m5_of(uj), 0.001, uj)
        return engine(M, S.write_set(set_over), window, swap=B.swap_model(spec, conversion="per-time")), M

    def test_a_real_conversion_charges_the_swap_at_the_first_quote_after_midnight(self):
        # USDJPY 100.000 up to Tuesday 23:59, 200.000 from Wednesday 00:00; 1 lot held over the midnight, swap -70 points:
        # -70 x 0.00001 x 100000 / 200.000 = -0.35 (at Tuesday's last quote it would be -0.70)
        r, M = self.gbpjpy(dict(Mode_Trade=1, Max_Seq_Trades=1, Sequence_MLPS_Hard_Close="false", Mode_Lots=0, Lots=1.0),
                           lambda T: np.where(T < WED, 100.0, 200.0))
        self.assertEqual([(B.ts(t), sd) for t, sd in r["starts"]], [("2026-08-04 11:00", B.BUY)])
        self.assertEqual([(B.ts(x[0]), x[1], B.ts(x[2]), x[3], x[4], x[5]) for x in r["swap_log"]],
                         [("2026-08-05 00:00", B.BUY, "2026-08-04 11:00", 1, -0.35, 1)])
        self.assertEqual(M.conv.bound, dict(base="M1", checks=36 * 60, without_own_bar=0))

    def test_a_real_conversion_sizes_the_start_at_its_start_quote(self):
        over = dict(Mode_Trade=1, Max_Seq_Trades=5, Sequence_MLPS_Hard_Close="false", Mode_Lots=2, Risk=100)
        r, _ = self.gbpjpy(over, lambda T: np.full(len(T), 150.0))
        M = S.market(B, brk_path(TUE), "GBPJPY"); M.cv = 100000.0 / (150.0 + 8 * 0.001)        # contract / USDJPY's ask
        plain = engine(M, S.write_set(over), (TUE, WED + 12 * 3600), swap=dict(buy=0.0, sell=0.0, r3=5))
        self.assertEqual((r["starts"][0], r["start_lots"][0]), (plain["starts"][0], plain["start_lots"][0]))

class CommandLine(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        d = cls.d = tempfile.mkdtemp(prefix="cli-", dir=_TMP)
        gj = brk_path(TUE)
        keep = (gj["time"] < TUE + 12 * 3600) | (gj["time"] >= TUE + 12 * 3600 + 180)           # USDJPY lacks Tuesday 12:00-12:02
        uj = quote_bars(gj["time"][keep], np.where(gj["time"][keep] < WED, 150.0, 151.0), 8)
        cls.m5 = os.path.join(d, "m5"); cls.bare = os.path.join(d, "m5-no-usdjpy")
        for folder, syms in ((cls.m5, dict(GBPJPY=gj, USDJPY=uj, USDCAD=gj, EURUSD=gj)), (cls.bare, dict(GBPJPY=gj))):
            os.makedirs(folder)
            for s, b in syms.items(): np.save(os.path.join(folder, s + ".npy"), m5_of(b))
            with open(os.path.join(folder, "meta.json"), "w", encoding="utf-8") as fh:
                json.dump(dict(symbols={s: dict(point=(0.001 if s == "USDJPY" else 1e-05)) for s in syms}), fh)
        cls.npz = os.path.join(d, "gbpjpy-usdjpy.npz"); np.savez(cls.npz, GBPJPY_m1=gj, USDJPY_m1=uj)
        cls.npz_only = os.path.join(d, "gbpjpy-only.npz"); np.savez(cls.npz_only, GBPJPY_m1=gj)
        specs = dict(GBPJPY=fx_spec("GBPJPY", "JPY", 1e-5, 0.9, 5, swap=(-70.0, 10.0)), USDCAD=fx_spec("USDCAD", "CAD", 1e-5, 0.7, 5, swap=(-30.0, 5.0)),
                     EURUSD=fx_spec("EURUSD", "USD", 1e-5, 1.0, 5, swap=(-10.0, 2.0)))
        cls.rec = write_receipt(os.path.join(d, "receipt.json"), specs)
        cls.rec_tv = write_receipt(os.path.join(d, "receipt-tv.json"), dict(specs, GBPJPY=dict(specs["GBPJPY"], trade_tick_value=0.91),
                                                                             EURUSD=dict(specs["EURUSD"], trade_tick_value=1.01)))
        cls.rec_swap = write_receipt(os.path.join(d, "receipt-swap.json"), dict(specs, GBPJPY=dict(specs["GBPJPY"], trade_tick_value=0.91, swap_long=-71.0)))
        cls.set = S.write_set(dict(Mode_Trade=1, Max_Seq_Trades=5, Sequence_MLPS_Hard_Close="false"))
        cls.F = ("--swap-receipt", cls.rec, "--profit-conversion", "per-time")

    def cli(self, symbol, *extra, bars=None, out=False):
        o = tempfile.mktemp(suffix=".json", dir=self.d)
        argv = [sys.executable, "-I", "-B", "-W", "ignore::ResourceWarning", S.B57_PATH, "--set", self.set, "--symbol", symbol,
                "--bars", bars or self.m5, "--from", "2026-08-04", "--to", "2026-08-07", "--no-variants", "--json"] + (["--b57-starts-out", o] if out else []) + list(extra)
        return subprocess.run(argv, capture_output=True, text=True), o

    def test_a_foreign_profit_currency_is_refused_without_the_flag(self):
        for sym in ("GBPJPY", "USDCAD"):
            r, o = self.cli(sym, "--swap-receipt", self.rec, out=True)
            self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("REFUSED (swap spec)", r.stdout)
            self.assertIn("the conversion is not modelled", r.stdout); self.assertFalse(os.path.exists(o))

    def test_argument_rules(self):
        r, _ = self.cli("GBPJPY", "--no-swap", "--profit-conversion", "per-time")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr); self.assertIn("--profit-conversion needs --swap-receipt", r.stderr)
        r, _ = self.cli("GBPJPY", "--swap-receipt", self.rec, "--conversion-symbol", "USDJPY")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr); self.assertIn("--conversion-symbol needs --profit-conversion", r.stderr)
        r, _ = self.cli("GBPJPY", "--swap-receipt", self.rec, "--profit-conversion", "snapshot")
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr)                                    # not a choice

    def test_a_conversion_that_cannot_be_set_up_is_refused(self):
        for extra, bars, msg in (((), None, "name the conversion symbol"),
                                 (("--conversion-symbol", "EURJPY"), None, "does not quote JPY against USD"),
                                 (("--conversion-symbol", "USDJPY"), self.bare, "no M5 bars for USDJPY"),
                                 (("--conversion-symbol", "USDJPY", "--m1", self.npz_only), None, "has no M1 bars")):
            r, o = self.cli("GBPJPY", *(self.F + extra), bars=bars, out=True)
            self.assertEqual(r.returncode, 7, (msg, r.stdout + r.stderr)); self.assertIn("REFUSED (profit conversion)", r.stdout)
            self.assertIn(msg, r.stdout); self.assertFalse(os.path.exists(o))

    def test_gbpjpy_through_usdjpy(self):
        r, o = self.cli("GBPJPY", *self.F, "--conversion-symbol", "USDJPY", "--m1", self.npz, out=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        rep = json.loads(r.stdout); pc = rep["profit_conversion"]
        self.assertEqual((pc["mode"], pc["needed"], pc["currency_profit"], pc["account_currency"], pc["conversion_symbol"], pc["own_quotes"], pc["inverse"]),
                         ("per-time", True, "JPY", "USD", "USDJPY", False, True))
        self.assertEqual(pc["aligned"], dict(base="M1", checks=3 * 1440, without_own_bar=3))
        self.assertEqual(pc["conversion_bar_sources"], [os.path.join(self.m5, "USDJPY.npy"), self.npz])
        self.assertTrue(rep["swap"]["charged"].startswith("per-time"))
        self.assertIn("profit conversion per-time: JPY profit priced at each moment's USDJPY quote (the contract value above is the receipt's, not used for money)", rep["notes"])
        j = json.loads(raw(o).decode("utf-8"))
        self.assertTrue(j["starts"]); self.assertEqual((list(j)[-1], j["profit_conversion"]), ("profit_conversion", pc))

    def test_usdcad_on_its_own_quotes(self):
        r, _ = self.cli("USDCAD", *self.F)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        pc = json.loads(r.stdout)["profit_conversion"]
        self.assertEqual((pc["needed"], pc["conversion_symbol"], pc["own_quotes"], pc["inverse"], pc["conversion_bar_sources"], pc["aligned"]),
                         (True, "USDCAD", True, True, [], None))

    def test_swap_check_lets_the_tick_value_move_under_the_flag_only(self):
        F = self.F + ("--conversion-symbol", "USDJPY", "--m1", self.npz)
        r, _ = self.cli("GBPJPY", *F, "--swap-check", self.rec_tv)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr); rep = json.loads(r.stdout)
        self.assertIn("except trade_tick_value 0.9 -> 0.91 (+1.1111%), allowed by --profit-conversion per-time", rep["swap"]["check"])
        self.assertEqual(rep["profit_conversion"]["trade_tick_value_at_check"], 0.91)
        r, _ = self.cli("GBPJPY", "--swap-receipt", self.rec, "--swap-check", self.rec_tv)       # no flag: refused, the field named
        self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("trade_tick_value 0.9 -> 0.91", r.stdout)
        r, _ = self.cli("GBPJPY", *F, "--swap-check", self.rec_swap)                             # another field moved too: refused
        self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("swap_long -70.0 -> -71.0", r.stdout)
        self.assertNotIn("trade_tick_value", r.stdout)
        r, _ = self.cli("EURUSD", *self.F, "--swap-check", self.rec_tv)                          # the account currency: no move allowed
        self.assertEqual(r.returncode, 4, r.stdout + r.stderr); self.assertIn("trade_tick_value 1.0 -> 1.01", r.stdout)

    def test_the_account_currency_needs_no_conversion(self):
        r, o = self.cli("EURUSD", *self.F, out=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr); rep = json.loads(r.stdout)
        self.assertEqual(rep.pop("profit_conversion"), dict(mode="per-time", currency_profit="USD", account_currency="USD", needed=False,
                                                            receipt="receipt.json", trade_tick_value_at_read=1.0))
        rep["notes"].remove("profit conversion per-time: not needed, the profit currency is the account currency")
        r0, o0 = self.cli("EURUSD", "--swap-receipt", self.rec, out=True)                         # otherwise the run without the flag
        self.assertEqual(r0.returncode, 0, r0.stdout + r0.stderr); self.assertEqual(rep, json.loads(r0.stdout))
        j, j0 = json.loads(raw(o).decode("utf-8")), json.loads(raw(o0).decode("utf-8")); j.pop("profit_conversion")
        self.assertEqual(j, j0)

if __name__ == "__main__":
    unittest.main(verbosity=2)
