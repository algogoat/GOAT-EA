"""Synthetic bars and SETs for the B57 mirror's tests (test_profiler_b57.py, test_check3_harness.py). Offline, no files read
except the two profilers. Prices are a piecewise-constant level per M1 bar: open = the previous close, close = the level,
high/low = max/min(open, close) +/- 1 point (so every ordinary bar has a range and ATR > 0), or exactly flat where asked.

Time is server time; 2026-08-03 is a Monday. The week runs Mon-Fri 00:00-23:59; there are no weekend bars."""
import os, sys, hashlib, importlib.util, tempfile, json
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
PIN_PATH = os.environ.get("E44C2533_PROFILER") or os.path.join(HERE, "profiler.py")   # the repo copy, byte-identical to the Ops PC's (sha checked below)
PIN_SHA = "e44c25336c9c64cff8323a77ab34b4e6ecf769ab2a7a57dd875dfd693191de0a"
B57_PATH = os.environ.get("B57_MIRROR_UNDER_TEST") or os.path.join(HERE, "profiler_b57.py")   # a mutant copy, for mutation runs only
sha = lambda p: hashlib.sha256(open(p, "rb").read()).hexdigest()

def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
assert sha(PIN_PATH) == PIN_SHA, "the pinned profiler is not e44c2533"
PIN = load("profiler_pin_e44c2533", PIN_PATH)
B = load("profiler_b57", B57_PATH)

PT = 0.00001; PIP = 10 * PT; SP_POINTS = 5
def mk(y, m, d, hh=0, mm=0): return B.mk(y, m, d, hh, mm)
MON = mk(2026, 8, 3)

class Path:
    """M1 bars Mon 2026-08-03 .. Fri of week `weeks`, level 1.10000 unless set. set_level(t, v): from minute t on the
    level is v (until the next change). flat(t0, t1): bars in [t0, t1) have o = h = l = c (the level must not change there)."""
    def __init__(self, weeks=2, base=1.10000):
        self.base = base; self.changes = {}; self.flat_ranges = []; self.weeks = weeks; self.zig = {}
    def set_level(self, t, v): self.changes[int(t)] = v; return self
    def flat(self, t0, t1): self.flat_ranges.append((int(t0), int(t1))); return self
    def build(self):
        ts_ = []
        for w in range(self.weeks):
            for dday in range(5):
                d0 = MON + (7 * w + dday) * 86400
                ts_.extend(range(d0, d0 + 86400, 60))
        T = np.array(ts_, dtype=np.int64); n = len(T)
        lvl = np.empty(n); cur = self.base; ch = self.changes
        for i, t in enumerate(T.tolist()):
            if t in ch: cur = ch[t]
            lvl[i] = cur
        o = np.empty(n); h = np.empty(n); l = np.empty(n); c = lvl.copy()
        prev = self.base
        flat = np.zeros(n, bool)
        for (a, b) in self.flat_ranges: flat |= (T >= a) & (T < b)
        for i in range(n):
            o[i] = prev
            if flat[i]: h[i] = l[i] = max(o[i], c[i]); assert abs(o[i] - c[i]) < 1e-12, "a flat bar cannot move"
            else: h[i] = max(o[i], c[i]) + PT; l[i] = min(o[i], c[i]) - PT
            prev = c[i]
        r = np.round
        return B._struct(T, r(o, 5), r(h, 5), r(l, 5), r(c, 5), np.full(n, SP_POINTS, np.int64))

def market(mod, m1, symbol="EURUSD"):
    """A Market of module `mod` (PIN or B) on the M1 bars, with M5 aggregated from them (as the M1 exports and the M5 exports agree)."""
    a5 = mod.aggregate(m1, 300)
    m5 = mod._struct(a5["t"], a5["o"], a5["h"], a5["l"], a5["c"], np.full(len(a5["t"]), SP_POINTS, np.int64))
    M = mod.Market(symbol, m5, PT, m1); M.cv = 100000.0
    return M

BASE_SET = dict(
    Engine_Mode=0, BRK_Start_Seq="true", BRK_Mode=1, BRK_TF_=60, BRK_Bars=3, BRK_Buffer_ATR=0.0, BRK_Once_Per_Level="true",
    RSI_Mode=0, EMA_Mode=0, ADX_Mode=0, BB_Mode=0, MACD_Mode=0, RSI2_Mode=0, ORB_Mode=0,
    Delay_Trade=0, Delay_Trade_Live=0, Delay_Lots_Add="false", Signal_Sample_Period=99, Sequence_Sample_Period=99,
    ATR_TF_=5, ATR_Period=3, ATR_Method=1, Grid_Size=20, Grid_Min=10, Grid_Max=50, Grid_Exponent=1.2, Lock_Profit_Size=5,
    Lock_Profit_Flexibility=1.0, TP_Pips=2, SL_Pips=0, TSL_Size=5, Mode_Trail=0, Max_Seq_Trades=10, Mode_Lots=0, Lots=0.1,
    Mode_Lots_Prog=1, Active_Time_Weekday=6, Active_Time_Friday=6, Trade_Friday="true", Action_Dayend=0, Action_Friday=0,
    Mode_Trade=0, Allow_Opposite_Seq="true", Reverse_Seq="false", Mode_News=1, Mode_Bias=1)

_TMP = tempfile.mkdtemp(prefix="b57-mirror-tests-")
_n = [0]
def write_set(over=None, drop=()):
    d = dict(BASE_SET); d.update(over or {})
    for k in drop: d.pop(k, None)
    _n[0] += 1; path = os.path.join(_TMP, "t%03d.set" % _n[0])
    with open(path, "wb") as fh: fh.write(("".join("%s=%s\n" % (k, v) for k, v in d.items())).encode("utf-8"))
    return path

def run(mod, M, set_path, t0=None, t1=None, loo=False):
    t0 = t0 if t0 is not None else MON + 86400; t1 = t1 if t1 is not None else MON + 11 * 86400
    return mod.profile(M, set_path, t0, t1, primary=None, overrides=None, loo=loo, keep_entries=True)

def canon(r):
    def conv(x):
        if isinstance(x, (np.integer,)): return int(x)
        if isinstance(x, (np.floating,)): return float(x)
        if isinstance(x, np.ndarray): return x.tolist()
        raise TypeError(type(x))
    return json.dumps(r, sort_keys=True, default=conv)

def hm(t): return B.b57_ea_time(t)
