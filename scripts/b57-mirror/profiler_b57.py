# GOAT signal-funnel profiler ("the strangle audit"), offline, read-only, bar history only. No MT5 SDK, no orders.
#   python -I profiler.py --set <file> --symbol <S> --bars <dir> [--bars <dir2>] [--m1 <npz>] --from <date> --to <date> --json
# Every term is a port of GOAT V1.49.mq5 (b54-identity); the citations are "main:<line>" for that file, "defs:<line>" for
# GOAT_Inputs_Definitions.mqh and "clock:<line>" for GOAT_NYClock.mqh. See IMPLEMENTED / NOT_IMPLEMENTED below.
#
# profiler_b57.py = the pinned profiler e44c2533 plus the B57 start-path mirror (goatai prereg brk-start-seq-20261201 O14).
# Every B57 line is marked "B57 mirror" and cites "b57:<line>" = GOAT V1.49.mq5 on GOAT-EA claude-pc/b57-line 2c47895d7
# (blob 3473643d, the same file as 63b7876c2, B57's compiled head). The mirror runs only when a SET has BRK_Start_Seq=true
# on Engine_Grid with a BRK_Mode (GoatBrkSeqOn, b57:8742-8745); every other SET runs e44c2533's statements, the added
# guards reading false. See B57_MIRROR below and README.md beside this file.
# 2026-12-02 (Claude-Mac goatai#2943 7354336655): the MLPS P/L counts swap the way the EA does (main:1952), from a receipt of the
# terminal's live symbol spec; the command line needs --swap-receipt (with --swap-check on a later run) or an explicit --no-swap.
# With swap off (profile(..., swap=None), the default) every statement computes exactly what e44c2533 computes.
# 2026-12-03 (Claude-Mac goatai#2943, the mirror fix, item 1; GOAT-EA#378's snapshot mode reworked, never merged):
# --profit-conversion per-time prices a profit currency other than the account's at the conversion symbol's quote of each
# moment, as the terminal does (ProfitConversion below). Without the flag such a symbol is refused as before, and every output
# of a run without it is byte-identical to the file before this change.
import os, sys, json, math, argparse, collections, hashlib
from datetime import datetime, timezone
import numpy as np

H = 3600; D = 86400; BUY = 0; SELL = 1; NUL = -1; BOTH = 2
SIDE = {BUY: "buy", SELL: "sell"}

IMPLEMENTED = [
 "Signal cadence: Signal_Sample_Period=M_Current -> once per new chart (M1) bar, Shift_Sig=1 (main:8264-8269, defs:1591-1600)",
 "RSI term: iRSI(RSI_TF,RSI_Period,RSI_Price) read at shift 1 at EVERY signal check; modes OverBS / OverBSCross / OBSCEngulf (main:8740-8772)",
 "EMA term: EMA_Count iMA(EMA_TF, int(EMA_Period*EMA_Exponent^i), EMA_Method, EMA_Price), strict stack order, Trade_* modes (main:5155-5157, 8788-8827)",
 "ADX term: iADX(ADX_TF,ADX_Period), ADX>=ADX_Level and DI order, values rounded to digits, Trade_* modes (main:8830-8858)",
 "BB term: iBands(BB_TF,BB_Period,BB_Deviation,PRICE_CLOSE) vs the CHART close at shift 1, sampled once per new BB_TF bar at the first check that calls UpdateCurrentSignals (main:8785, 8861-8890)",
 "RSI2 term: as RSI, sampled once per new RSI2_TF bar (main:8932-8965)",
 "BRK term (N-bar, prior day) and ORB term (range, entry window, Friday cutoff, fresh cross), with their once-per-level/date latches (main:8498-8556, 8631-8706)",
 "Trigger = AND of the enabled terms per side, range modes read both sides (main:9041-9048, 9092-9099)",
 "Sessions: Active_Time_Weekday / Active_Time_Friday windows built from the three session strings, server time; Fri/Sat/Sun use the Friday window (main:4580-4638, 7949-7967)",
 "Trade_Friday (no new start on a Friday), Trade_December in the tester (main:7972-7976, 8292)",
 "Mode_Trade, Allow_Opposite_Seq, Reverse_Seq (main:9058-9075, 9109-9125)",
 "Grid engine start: a side starts whenever the combined signal reads true, the side is idle and (Allow_Opposite_Seq or the other side has not traded): NO per-episode latch (main:9069-9074)",
 "Grid sizes frozen at the start from the ATR (iMA(ATR_Method, ATR_Period) of iATR(1) on ATR_TF): grid, lock, TP=TP_Pips*LP, SL, TSL and their floors (main:4655-4671, 4991-4996, 5034-5042, 10467-10553)",
 "Grid adds on the sequence cadence (new M1 bar): price beyond Level_Last -/+ GRID_VALID(level) and (RSI off or RSI_Sig on the side) (main:8317-8392, 10513-10527)",
 "Lots ladder shape (Start, Last, Cum, Cum2, CumPartial) with Lots_Max / Lots_Max_Cum, CumPartial dynamic next lot, unwind on a negative lot, CumPartial retrace partial close (main:1344-1525, 2391-2453, 2571-2776, 3004-3079)",
 "Start lot: FixedLots = Lots_Input; RiskperSeq = SolveStartLotsByRisk (main:1285-1331), the lot on the volume-step grid whose plan's largest cumulative loss (FindCumLoss, main:2551-2568, at the contract value) is nearest Risk; every lot normalised as NormalizedLots does (main:944-958). The grid is fixed: see NOT_IMPLEMENTED",
 "Lock level = lots-weighted entry +/- Lock_Profit_Size*Lock_Factor(count), trailing stop from the lock (Trail_Lock / Trail_Lock_Pro, min step), TP, SL (main:2778-2860, 2923-2997, 8205-8219)",
 "Sequence MLPS hard close in ladder units; CloseAtMaxLevels (main:1985-2009, 2551-2568, 2766-2774)",
 "Swap in the sequence P/L that MLPS reads (main:1941-1955: POSITION_PROFIT + POSITION_SWAP per open level): at each server midnight every open level is charged lots x swap_long / swap_short (points mode) x the point value, x3 when the day ending at that midnight is swap_rollover3days, x0 for Saturday and Sunday, each charge rounded to the cent; the rates come from a receipt of the terminal's live symbol spec (--swap-receipt), checked against a fresh read (--swap-check). Checked against the tester's booked swap: 96 of 96 overnight positions on T3's 12-02 WS30 passes (none was held over a weekend, so the x3 / x0 days are coded from the spec, not yet seen in a pass)",
 "Action_Dayend / Action_Friday = Close at the session end, StopOut until the next day (main:7563-7569, 8110-8142, 10069)",
 "Single engine: armed once per signal episode, Single_Flat_Only, ORB/BRK latch, SL=Single_SL_ATR*ATR(closed bar), TP in R or ATR, stop inside stops+spread refused, opposite-signal exit, time stop, break-even (main:9050-9139, 9164-9188, 10586-10666)",
 "Server clock: ServerClock_NYClose (server = New York + 7 h), US/EU DST rules (clock:41-133)",
 "Tick path inside a bar: open, then low-high (up bar) or high-low (down bar), then close: the tester's 1-minute-OHLC order when the base is M1",
]
NOT_IMPLEMENTED = [
 "MACD term: 'MACD - GOAT 2.ex5' is a compiled resource with no source in the repo (main:176, 5160-5161, 8896-8929). It is NOT modelled: a SET with MACD_Mode on is profiled WITHOUT it and flagged (its counts are an upper bound).",
 "News and AI-bias gates (main:7614-7930): every catalog and pool SET has Mode_News=1 (News_Disabled) and Mode_Bias=1 (Bias_Disabled); a SET with either on is flagged, the gate is not applied.",
 "Delay_Trade / virtual sequences (main:2582-2603, 9065, 9073): all catalog and pool SETs have Delay_Trade=0; a SET with a delay is flagged and run as if 0.",
 "Rollover_Block_Minutes (clock:231), Clock_NewYork sessions, Server_Clock_Model other than NYClose, Random_Direction, Gate_Recheck, Max_Spread_Points, Min_Margin_Level_PC, equity/daily loss stops, Lots_Prog_Peak / PeakSmart ladders, Single trailing / partial close (main:9352-9474, 9482-9734: a single SET that sets Single_Trail_Start_ATR, Single_Trail_ATR or Single_Partial_ATR is flagged and its count is a lower bound, count_bound \"lower\", or \"neither\" with the MACD term on; Claude-Mac goatai#2943 7368102794, 7374516773).",
 "The symbol's own volume limits: the EA reads SYMBOL_VOLUME_STEP, _MIN and _MAX (main:946-948, 1288-1290); the mirror uses a 0.01 step and a 0.01 minimum for every symbol and no maximum. ScaledLots' equity scaling (main:1120, 4924) is not modelled: such a SET runs Lots_Input x 100. (This entry used to say lots were in units of the start lot with no RiskperSeq solver; the solver was already here. Claude-Mac, GOAT-EA#374 review 2/4.)",
 "Commission and fees. The P/L the EA's MLPS reads is SequenceRealizedPL + each open position's POSITION_PROFIT + POSITION_SWAP (CurrentSequencePL, main:1941-1955): no commission on open levels. With Ledger_Mode=0 (Legacy, the default) a CumPartial partial close or an unwind never reaches SequenceRealizedPL: closeLots sends it from a fresh CTrade, magic 0 (main:3012-3013, 3059), and AccumulateSequenceDealPL books MAGIC1's deals only (main:1599), so the MLPS reads the open positions alone (item 5, mlps_counts_closes: 8 of 8 tester breaches of 12-03, 4 of them after cuts; on the B57 path; a switch-off SET keeps e44c2533's realized + open). With a swap receipt the mirror still books those closes as the tester does, for the money it reports (--commission-per-lot; the profit, the commission and the level's swap share, each to the cent, checked on T3's four 12-02 CumPartial passes); with --no-swap their realized P/L is the price move only (e44c2533's arithmetic). Ledger_Mode PositionJoin: the closes carry MAGIC1 and the MLPS counts them, as modelled; its opening commission and DEAL_FEE (main:1636-1648) are not modelled. Slippage and real ticks are not modelled. Exits are simulated on the 4-tick bar path, so a sequence's end (and the next start) can differ from the tester by a bar.",
]
B57_EA = ("GOAT-EA claude-pc/b57-line 2c47895d7 (= 63b7876c2 for the EA files): GOAT V1.49.mq5 blob 3473643d, "
          "GOAT_Inputs_Definitions.mqh blob 7d64e53f, docs/b55/BREAKOUT_SEQUENCE_SPEC.md blob 991ce455")
B57_MIRROR = [
 "Switch: BRK_Start_Seq (sinput bool, default false, defs:1016; WriteSet writes it only when on, defs:646). The mirror runs when GoatBrkSeqOn holds: the switch, Engine_Mode != Engine_Single, BRK_Mode != BRK_Disabled (b57:8742-8745)",
 "OnInit refusals for a SET with the switch on, input-only rules in the EA's order: ORB on the grid (b57:5129), BRK with ORB (5130), BRK_Bars 2..500 (5131), BRK_Buffer_ATR 0..5 (5132), PriorDay on D1 (5133), then b55-init: no BRK_Mode (5153), the single engine (5154), Delay_Trade or Delay_Trade_Live not 0 (5155). The SET is refused with the EA's alert text, never profiled",
 "Item 1, one start per signal direction per trigger bar (spec 3.5 item 1): GoatBrkSeqSkip skips while g_GoatBrkSeqBar[signal] equals g_GoatBrkSigBar, the open time of the trigger bar BRK_Sig was last evaluated on (b57:8644, 8749); here the open of the last closed BRK_TF_ bar at the check, which is the bar UpdateCurrentSignals evaluated before that check's SignalEntryTrigger (b57:8405, 8420-8422, 9159)",
 "Item 2, PriorDay with BRK_Once_Per_Level: at most one start per signal direction per D, the latch GoatBrkLatched / GoatBrkLatch as built for the single, called from the grid branch (b57:8692-8699, 8750, 8759)",
 "Both keyed by the SIGNAL's direction, checked before the side, Reverse_Seq and Allow_Opposite_Seq tests, as at b57:9238 and 9291",
 "Recording: GoatBrkSeqStarted marks the bar (and, PriorDay, D) only when the start attempt made a sequence active (b57:8754-8759, call sites 9262, 9314); an attempt the engine refuses records nothing and the same bar stays eligible. The profiler's start refusals are SizesUnavailable (an ATR size with no ATR read yet, an empty ATR_Buf: b57:1667-1675, 2610, 10684) and a zero start lot; both record nothing. A valid zero ATR is not one of them: the EA starts on it with every ATR-sized size at zero, which the mirror does not model, so the run is refused with the start named (exit 8)",
 "Evidence: one record per start in the EA's line 'GOAT signals: BRK sequence start signal= side= mode= bar= close= level= symbol=' (b57:8760-8762), with the check time",
 "ATR (spec 3.3, ruling Q6): the handles exist with every size in pips (b57:5070), so the break's buffer reads ATR whatever the size mode; GoatBrkSignal nulls the term unless ATR > 0 (b57:8646; e44c2533 nulls NaN only); a pip-only start never reads ATR (GoatSizeNeedsAtr, b57:10631-10642), so it is never refused for an unread ATR",
 "Every other term stays ANDed with the break (b57:9224-9231); adds, locks, trails and exits are the grid's, unchanged (spec 3.8)",
]

# ---------------- time helpers and the EA's clock (GOAT_NYClock.mqh:41-133) -----------------------------------------
def mk(y, m, d, hh=0, mm=0, ss=0): return int(datetime(y, m, d, hh, mm, ss, tzinfo=timezone.utc).timestamp())
def ts(x): return datetime.fromtimestamp(int(x), tz=timezone.utc).strftime("%Y-%m-%d %H:%M")
def parse_date(s):
    s = s.strip().replace(".", "-")
    for f in ("%Y-%m-%d %H:%M:%S", "%Y-%m-%d %H:%M", "%Y-%m-%d"):
        try: return int(datetime.strptime(s, f).replace(tzinfo=timezone.utc).timestamp())
        except ValueError: pass
    raise ValueError("bad date " + s)
def wd(t): return (datetime.fromtimestamp(int(t), tz=timezone.utc).weekday() + 1) % 7      # 0 = Sunday
def nth_sunday(y, mo, n): return 1 + (7 - wd(mk(y, mo, 1))) % 7 + 7 * (n - 1)
def last_sunday(y, mo, last): return last - wd(mk(y, mo, last))
def yr(t): return datetime.fromtimestamp(int(t), tz=timezone.utc).year
def us_dst(u): y = yr(u); return mk(y, 3, nth_sunday(y, 3, 2)) + 7 * H <= u < mk(y, 11, nth_sunday(y, 11, 1)) + 6 * H
def eu_dst(u): y = yr(u); return mk(y, 3, last_sunday(y, 3, 31)) + H <= u < mk(y, 10, last_sunday(y, 10, 31)) + H
def server_to_utc(s):                       # NYClose (clock:103-109)
    ny = s - 7 * H; us = ny + 4 * H
    return us if us_dst(us) else ny + 5 * H
def utc_to_server(u): return u + (3 * H if us_dst(u) else 2 * H)
def ny_time(s): return s - 7 * H            # clock:121
def london_time(s):                         # clock:128-133
    u = server_to_utc(s); return u + H if eu_dst(u) else u
def wd_arr(t): return ((t // D) + 4) % 7    # vectorised weekday, 0 = Sunday (1970-01-01 was a Thursday)

# ---------------- SET files -----------------------------------------------------------------------------------------
DEFAULTS = dict(   # the EA's input defaults (defs:650-1004) for inputs a SET does not carry
 Signal_Sample_Period=1, Sequence_Sample_Period=1, Trailing_Sample_Period=-1, Allow_New_Sequence="true", Allow_Opposite_Seq="true",
 Reverse_Seq="false", Mode_Trade=0, Grid_Size=10.0, Grid_Min=1.0, Grid_Max=30.0, Grid_Exponent=1.2, Grid_Factor=1.0,
 Lock_Profit_Size=30.0, Lock_Profit_Flexibility=1.0, TP_Pips=2.0, SL_Pips=0.0, RRR=0.0, Mode_RRR=0, TSL_Size=5.0, Mode_Trail=0,
 Delay_Trade=1, Delay_Trade_Live=1, Delay_Lots_Add="true", Max_Seq_Trades=10, CloseAtMaxLevels="false", ATR_TF_=1, ATR_Period=100,
 ATR_Method=1, Mode_Lots=0, Risk=500, Sequence_MLPS_Hard_Close="false", Lots_Max=10.0, Lots_Max_Cum=50.0, Lots_Exponent=1.2,
 Lots_Factor=1.0, Mode_Lots_Prog=1, Partial_Profit_Factor=10.0, RSI_Mode=1, RSI_TF_=1, RSI_Period=4, RSI_Price=6, RSI_Level=80,
 EMA_Mode=1, EMA_TF_=15, EMA_Method=1, EMA_Price=6, EMA_Count=5, EMA_Period=7, EMA_Exponent=1.5, EMA_MustCheck="false",
 ADX_Mode=1, ADX_TF_=15, ADX_Period=14, ADX_Level=30, ADX_MustCheck="false", BB_Mode=0, BB_TF_=60, BB_Period=120, BB_Deviation=1.5,
 BB_MustCheck="false", MACD_Mode=0, MACD_Mode_Trend=0, MACD_TF_=15, MACD_MustCheck="false", RSI2_Mode=0, RSI2_TF_=15, RSI2_Period=13,
 RSI2_Price=6, RSI2_Level=70, RSI2_MustCheck="false", Active_Time_Weekday=6, Active_Time_Friday=1, Active_Time_ASIA="01:30-11:00",
 Active_Time_EU="10:00-19:00", Active_Time_US="15:00-22:30", Action_Dayend=0, Action_Friday=0, Trade_Friday="true", Mode_Bias=1,
 Mode_News=1, Trade_December="true", Engine_Mode=0, Single_SL_ATR=0.0, Single_TP_ATR=0.0, Single_TP_R=0.0,
 Single_Exit_Opposite="false", Single_Time_Stop_Bars=0, Single_Time_Stop_TF=0, Clock_Mode=0, Server_Clock_Model=0,
 Rollover_Block_Minutes=0, Random_Direction="false", Single_Flat_Only="false", Single_BE_ATR=0.0, Single_Trail_Start_ATR=0.0,
 Single_Trail_ATR=0.0, Single_Partial_ATR=0.0, BRK_Mode=0, BRK_TF_=60, BRK_Bars=20, BRK_Buffer_ATR=0.0, BRK_Once_Per_Level="true",
 ORB_Mode=0, ORB_Clock=0, ORB_TF_=5, ORB_Start_Minute=570, ORB_Range_Minutes=30, ORB_Entry_Minutes=0, ORB_Buffer_ATR=0.0,
 ORB_Min_Range_ATR=0.0, ORB_Max_Range_ATR=0.0, Gate_Recheck=0)

def read_set(path):
    b = open(path, "rb").read()
    if b[:2] == b"\xff\xfe": s = b[2:].decode("utf-16-le")
    elif b[:3] == b"\xef\xbb\xbf": s = b[3:].decode("utf-8")
    else:
        try: s = b.decode("utf-8")
        except UnicodeDecodeError: s = b.decode("utf-16-le")
    d = collections.OrderedDict(); head = []
    for ln in s.splitlines():
        ln = ln.strip()
        if not ln: continue
        if ln.startswith(";"): head.append(ln); continue
        if "=" not in ln: continue
        k, v = ln.split("=", 1); d[k.strip()] = v.split("||")[0].strip()
    return d, head

class P:
    """A SET's inputs with the EA defaults behind them."""
    def __init__(self, d, overrides=None):
        self.raw = dict(DEFAULTS); self.raw.update(d)
        if overrides: self.raw.update(overrides)
    def f(self, k): return float(self.raw[k])
    def i(self, k): return int(float(self.raw[k]))
    def b(self, k): return str(self.raw[k]).strip().lower() in ("true", "1")
    def s(self, k): return str(self.raw[k])

# The single engine's trail and partial close are not modelled (Claude-Mac goatai#2943 7368102794 ruling 2, 7374516773). In the
# EA a trail moves the stop only in the trade's favour (main:9359-9361, 9465-9468) and a partial close takes part of the
# position once (main:9482-9483), so a trade ends no later than here: the SET is flagged and its count is a lower bound.
# OnInit refuses all three inputs on the grid (main:5097, 5102), so only a single SET is flagged.
SINGLE_UNMODELLED = ("Single_Trail_Start_ATR", "Single_Trail_ATR", "Single_Partial_ATR")
SINGLE_UNMODELLED_NOTE = "Single trail/partial not modelled: the count is a lower bound"
def single_unmodelled(p):
    """The trail and partial-close inputs a single SET sets (main:9352-9474 trail, 9482-9734 partial close); [] otherwise."""
    return [k for k in SINGLE_UNMODELLED if p.f(k) != 0.0] if p.i("Engine_Mode") == 1 else []
def count_bound(p):
    """The row's mark: "lower" for a flagged single SET, "neither" when the MACD term (an upper bound, see NOT_IMPLEMENTED)
    is on as well, None otherwise. With None the result carries no count_bound, so every unflagged output is unchanged."""
    if not single_unmodelled(p): return None
    return "neither" if "MACD" in enabled_terms(p) else "lower"

# ---------------- B57 mirror: the switch and its OnInit refusals ------------------------------------------------------
def b57_switch(p):                        # B57 mirror: BRK_Start_Seq, default false (defs:1016); not in DEFAULTS, so e44c2533's inputs are untouched
    return str(p.raw.get("BRK_Start_Seq", "false")).strip().lower() in ("true", "1")
def b57_seq_on(p):                        # B57 mirror: GoatBrkSeqOn (b57:8742-8745)
    return b57_switch(p) and p.i("Engine_Mode") != 1 and p.i("BRK_Mode") != 0
class B57InitRefused(Exception):
    """The EA's OnInit refuses this SET (INIT_PARAMETERS_INCORRECT): it never runs, so it has no row."""
class ZeroAtrStartRefused(Exception):
    """A B57-path grid start read a valid zero ATR: GetSize's ATR_Buf[0] filled with 0 (b57:10678-10680), not an empty buffer
    (GOAT_ATR_UNAVAILABLE, b57:10684). The EA does not refuse it: SizesUnavailable refuses EMPTY_VALUE only (b57:1667-1675), so
    the start goes ahead with every ATR-sized size at zero, and with Mode_Lots=2 SolveStartLotsByRisk (b57:1285-1331) keeps the
    first lot it tries, FindCumLoss (b57:2551-2568) being 0 at every lot. The mirror does not model that start, so the run is
    refused with the start named (GOAT-EA#379 Codex P2 4782684074; Claude-Mac goatai#2943 7377833207). It needs ATR_Period=1
    (or flat bars over a whole period); every B57 row SET has ATR_Period=600."""
def zero_atr_reason(t, side, tick):
    return ("a grid start at %s (%s, tick %d) read a valid zero ATR (GetSize's ATR_Buf[0] = 0, not EMPTY_VALUE): the EA starts "
            "there with every ATR-sized size at zero, which the mirror has not modelled" % (b57_ea_time(t), "BUY" if side == BUY else "SELL", tick))
def b57_init_refusal(p):
    """B57 mirror: OnInit's input-only refusals that a SET with the switch on can meet, in the EA's order; None = accepted.
    The grid's general rules (b57:4990, 4995) and the chart-period rules (5134, 5135: the chart is M1, so no BRK_TF_ is
    shorter) are not repeated here, as e44c2533 does not check them for any SET."""
    if not b57_switch(p): return None
    brk = p.i("BRK_Mode"); orb = p.i("ORB_Mode")
    if orb != 0 and p.i("Engine_Mode") != 1: return "Initialization Failed: ORB_Mode needs the single-trade engine (Engine_Mode=Engine_Single)."        # b57:5129
    if brk != 0 and orb != 0: return "Initialization Failed: BRK_Mode and ORB_Mode cannot both be on (one breakout family per SET)."                     # b57:5130
    if brk == 1 and (p.i("BRK_Bars") < 2 or p.i("BRK_Bars") > 500): return "Initialization Failed: BRK_Bars must be between 2 and 500 with BRK_Mode=BRK_NBar."   # b57:5131
    if brk != 0 and (p.f("BRK_Buffer_ATR") < 0.0 or p.f("BRK_Buffer_ATR") > 5.0): return "Initialization Failed: BRK_Buffer_ATR must be between 0 and 5."     # b57:5132
    if brk == 2 and p.i("BRK_TF_") == 1440: return "Initialization Failed: BRK_Mode=BRK_PriorDay needs a trigger timeframe below D1 (BRK_TF_=TF_D1 is the prior day's own timeframe)."   # b57:5133
    if brk == 0: return "Initialization Failed: BRK_Start_Seq needs a breakout mode (BRK_Mode=BRK_NBar or BRK_PriorDay)."                                     # b57:5153
    if p.i("Engine_Mode") == 1: return "Initialization Failed: BRK_Start_Seq needs the grid engine (Engine_Mode=Engine_Grid)."                                  # b57:5154
    if p.i("Delay_Trade") != 0 or p.i("Delay_Trade_Live") != 0:                                                                                                    # b57:5155
        return "Initialization Failed: BRK_Start_Seq needs Delay_Trade=0 and Delay_Trade_Live=0 (the break opens the sequence's first position)."
    return None
def b57_ea_time(t): return datetime.fromtimestamp(int(t), tz=timezone.utc).strftime("%Y.%m.%d %H:%M")   # TimeToString(.., TIME_DATE|TIME_MINUTES)

# ---------------- bars ----------------------------------------------------------------------------------------------
def _struct(t, o, h, l, c, sp):
    a = np.zeros(len(t), dtype=[("time", "i8"), ("open", "f8"), ("high", "f8"), ("low", "f8"), ("close", "f8"), ("spread", "i8")])
    a["time"] = t; a["open"] = o; a["high"] = h; a["low"] = l; a["close"] = c; a["spread"] = sp
    return a

def load_m5(dirs, symbol):
    """M5 bars in SERVER time. <dir>\\<SYM>.npy = MT5 copy_rates (server time); <dir>\\<SYM>.csv = time_utc,open,high,low,close,
    spread_points,point (UTC, converted with the EA's own NYClose clock). Later dirs fill what earlier ones lack."""
    parts = []; point = None; src = []
    for d in dirs:
        f = os.path.join(d, symbol + ".npy")
        if os.path.exists(f):
            r = np.load(f); parts.append(_struct(r["time"], r["open"], r["high"], r["low"], r["close"], r["spread"])); src.append(f)
            for mj in (os.path.join(d, "meta.json"), os.path.join(os.path.dirname(os.path.abspath(d)), "meta.json")):
                if os.path.exists(mj) and point is None:
                    try: point = float(json.load(open(mj))["symbols"][symbol]["point"])
                    except Exception: pass
            continue
        f = os.path.join(d, symbol + ".csv")
        if os.path.exists(f):
            m = np.genfromtxt(f, delimiter=",", skip_header=1)
            u = m[:, 0].astype(np.int64); sv = np.array([utc_to_server(int(x)) for x in u], dtype=np.int64)
            parts.append(_struct(sv, m[:, 1], m[:, 2], m[:, 3], m[:, 4], m[:, 5].astype(np.int64))); src.append(f)
            if point is None: point = float(m[0, 6])
    if not parts: raise FileNotFoundError("no M5 bars for %s in %s" % (symbol, dirs))
    a = np.concatenate(parts); _, idx = np.unique(a["time"], return_index=True); a = a[np.sort(idx)]
    if point is None:
        dec = max(len(("%.6f" % x).rstrip("0").split(".")[1]) for x in a["close"][:500]); point = 10.0 ** -dec
    return a, point, src

def load_m1(path, symbol):
    if not path: return None
    if path.lower().endswith(".npz"):
        z = np.load(path)
        for k in ("B_m1", "m1", symbol + "_m1"):
            if k in z.files and len(z[k]) > 100:
                r = z[k]; return _struct(r["time"], r["open"], r["high"], r["low"], r["close"], r["spread"])
        return None
    f = os.path.join(path, symbol + "_M1.npy")
    if not os.path.exists(f): f = os.path.join(path, symbol + ".npy")     # a folder of M1 exports, one <SYM>.npy each (server time)
    if os.path.exists(f):
        r = np.load(f); return _struct(r["time"], r["open"], r["high"], r["low"], r["close"], r["spread"])
    return None

def tester_spread(sp):
    """Item 5: the spread the tester quotes on a bar's generated ticks ("1 minutes OHLC"). A bar's spread field is the smallest
    real-tick spread of its minute, 0 when one tick had ask = bid (81 of 81 minutes read from T3's real ticks); the tester never
    quotes that 0: it carries the last non-zero field forward. T3's two 12-03 checks, every journal quote of the 10 assets:
    74 of 74 in zero-field minutes equal the last non-zero field before them, 1,101 of 1,101 in the other minutes equal their
    own field. Leading zeros, with nothing before them, stay 0."""
    sp = np.asarray(sp).astype(np.int64)
    idx = np.where(sp > 0, np.arange(len(sp)), -1)
    idx = np.maximum.accumulate(idx) if len(sp) else idx
    return np.where(idx >= 0, sp[np.maximum(idx, 0)], 0)

# ---------------- B57 mirror: the tester-exact rules (fix items 2-5) ------------------------------------------------------
# What the tester and the EA do where e44c2533 approximates, read from T3's 12-03 checks (Claude-Mac goatai#2943 7365561752
# item 1, 7370692163 item 3). They run on the B57 path only (tester_exact: GoatBrkSeqOn): a switch-off SET runs e44c2533's
# statements and stays byte-equal to it (Regression 1). Each rule is a function here so its test reads the rule itself.
def tester_exact(p):
    return b57_seq_on(p)

def trail_stop(side, quote, tsl, point, digits):
    """Item 2: the stop a trailing step sends, NormalizeDouble(bid - Size_TSL, _Digits) clamped to NormalizeDouble(bid -
    MIN_SPLVL x _Point, _Digits) (main:2940/2948; a sell's from the ask, main:2970/2978; MIN_SPLVL = max(stops level, freeze
    level, 1), taken as 1 point): always a price the symbol can quote."""
    if side == BUY: return min(round(quote - tsl, digits), round(quote - point, digits))
    return max(round(quote + tsl, digits), round(quote + point, digits))

def modify_refused(side, tp, sl, bid, ask):
    """Item 3: the broker refuses a position's TP/SL rewrite when either is on the wrong side of the market (stops level 0:
    a buy's TP below the bid or SL above it, a sell's TP above the ask or SL below it; the tester journals "failed modify
    ... [Invalid stops]"). None is an unset TP or SL."""
    if side == BUY: return not ((tp is None or tp >= bid) and (sl is None or sl <= bid))
    return not ((tp is None or tp <= ask) and (sl is None or sl >= ask))

def mlps_counts_closes(p):
    """Item 5: whether the P/L the MLPS reads counts a close made before the sequence ends (a CumPartial partial close or an
    unwind). Only under Ledger_PositionJoin: under Ledger_Legacy (the default, and an omitted input's value, defs:842-845)
    closeLots sends the close from a fresh CTrade, magic 0 (main:3012-3013, 3059), and AccumulateSequenceDealPL books
    MAGIC1's deals only (main:1599), so SequenceRealizedPL never sees it and CurrentSequencePL (main:1941-1955) is the open
    positions' POSITION_PROFIT + POSITION_SWAP. T3's two 12-03 checks: every MLPS breach with its deals, 8 of 8, printed the
    profit + swap of the positions it closed and nothing else; 4 of them followed cuts in the same sequence (XAUUSD 10-14 and
    11-11, XAGUSD 11-12, NDX 11-05, cuts of -31.26, -1.40, -45.68 and -37.58), none of which is in the printed P/L.
    Ledger_Mode is not in DEFAULTS (e44c2533's inputs)."""
    return int(float(p.raw.get("Ledger_Mode", 0))) == 1

def aggregate(src, tfsec):
    t = src["time"]; key = t - t % tfsec
    starts = np.flatnonzero(np.r_[True, key[1:] != key[:-1]]); ends = np.r_[starts[1:], len(t)]
    o = src["open"][starts]; c = src["close"][ends - 1]
    h = np.maximum.reduceat(src["high"], starts); l = np.minimum.reduceat(src["low"], starts)
    return dict(t=key[starts].astype(np.int64), o=o, h=h, l=l, c=c)

class Market:
    def __init__(self, symbol, m5, point, m1=None):
        self.symbol = symbol; self.point = point; self.digits = int(round(-math.log10(point)))
        self.m5 = m5; self.m1 = m1; self.cache = {}; self.tf = {}
        self.tf[5] = dict(t=m5["time"].astype(np.int64), o=m5["open"], h=m5["high"], l=m5["low"], c=m5["close"])
        for mins in (15, 60, 240, 1440): self.tf[mins] = aggregate(m5, mins * 60)
        if m1 is not None: self.tf[1] = dict(t=m1["time"].astype(np.int64), o=m1["open"], h=m1["high"], l=m1["low"], c=m1["close"])
    def bars(self, mins): return self.tf[mins]
    def price(self, mins, kind):          # ENUM_MODE_PRICE (defs:132-150)
        b = self.tf[mins]
        if kind == 6: return (b["h"] + b["l"] + b["c"]) / 3.0
        if kind == 7: return (b["h"] + b["l"] + 2 * b["c"]) / 4.0
        if kind == 5: return (b["h"] + b["l"]) / 2.0
        return b["c"]
    def memo(self, key, fn):
        if key not in self.cache: self.cache[key] = fn()
        return self.cache[key]

# ---------------- MT5 built-in indicator recurrences -------------------------------------------------------------------
def rsi_mt5(p, n):
    N = len(p); out = np.full(N, np.nan)
    if N <= n: return out
    d = np.diff(p); up = np.where(d > 0, d, 0.0); dn = np.where(d < 0, -d, 0.0)
    pos = up[:n].sum() / n; neg = dn[:n].sum() / n
    out[n] = 100 - 100 / (1 + pos / neg) if neg != 0 else (100.0 if pos != 0 else 50.0)
    upl = up.tolist(); dnl = dn.tolist(); o = out.tolist(); k = n - 1
    for i in range(n + 1, N):
        pos = (pos * k + upl[i - 1]) / n; neg = (neg * k + dnl[i - 1]) / n
        o[i] = 100 - 100 / (1 + pos / neg) if neg != 0 else (100.0 if pos != 0 else 50.0)
    return np.array(o)
def ma(p, n, method):                     # ENUM_MA_METHOD: 0 SMA, 1 EMA, 2 SMMA, 3 LWMA
    N = len(p); n = max(int(n), 1); out = np.full(N, np.nan)
    if N < n: return out
    if method == 0:
        cs = np.cumsum(np.r_[0.0, p]); out[n - 1:] = (cs[n:] - cs[:-n]) / n; return out
    if method == 1:
        a = 2.0 / (n + 1); pl = p.tolist(); o = [0.0] * N; o[0] = pl[0]; b = 1 - a
        for i in range(1, N): o[i] = pl[i] * a + o[i - 1] * b
        return np.array(o)
    if method == 2:
        pl = p.tolist(); o = [float("nan")] * N; o[n - 1] = sum(pl[:n]) / n
        for i in range(n, N): o[i] = (o[i - 1] * (n - 1) + pl[i]) / n
        return np.array(o)
    w = np.arange(1, n + 1, dtype=float); out[n - 1:] = np.convolve(p, w[::-1], "valid") / w.sum(); return out
def adx_mt5(h, l, c, n):
    N = len(c); a = 2.0 / (n + 1); b = 1 - a
    hl = h.tolist(); ll = l.tolist(); cl = c.tolist(); pdi = [0.0] * N; ndi = [0.0] * N; adx = [0.0] * N
    for i in range(1, N):
        tp = hl[i] - hl[i - 1]; tn = ll[i - 1] - ll[i]
        if tp < 0: tp = 0.0
        if tn < 0: tn = 0.0
        if tp > tn: tn = 0.0
        elif tp < tn: tp = 0.0
        else: tp = tn = 0.0
        tr = max(abs(hl[i] - ll[i]), abs(hl[i] - cl[i - 1]), abs(ll[i] - cl[i - 1]))
        pd = 100.0 * tp / tr if tr != 0 else 0.0; nd = 100.0 * tn / tr if tr != 0 else 0.0
        pdi[i] = pd * a + pdi[i - 1] * b; ndi[i] = nd * a + ndi[i - 1] * b
        s = pdi[i] + ndi[i]; tmp = 100.0 * abs((pdi[i] - ndi[i]) / s) if s != 0 else 0.0
        adx[i] = tmp * a + adx[i - 1] * b
    return np.array(adx), np.array(pdi), np.array(ndi)
def bands(c, n, dev):
    N = len(c); mid = ma(c, n, 0); sd = np.full(N, np.nan)
    if N >= n:
        cs = np.cumsum(np.r_[0.0, c]); cs2 = np.cumsum(np.r_[0.0, c * c])
        m = (cs[n:] - cs[:-n]) / n; v = (cs2[n:] - cs2[:-n]) / n - m * m
        sd[n - 1:] = np.sqrt(np.maximum(v, 0.0))
    return mid + dev * sd, mid - dev * sd
def true_range(h, l, c):                  # iATR(period 1): a bar's true range against the previous close (the first bar reads 0)
    tr = np.zeros(len(c)); tr[1:] = np.maximum(h[1:], c[:-1]) - np.minimum(l[1:], c[:-1])
    return tr
def atr_ma(h, l, c, n, method_goat):      # ENUM_MODE_MA: 0 EMA, 1 SMA, 2 LWMA on iATR(period 1) (main:5034-5042)
    return ma(true_range(h, l, c), n, {0: 1, 1: 0, 2: 3}.get(method_goat, 0))

# ---------------- per-timeframe term signals ---------------------------------------------------------------------------
def trade_mode_map(trend, mode):          # main:8815-8827 (the same for ADX 8846-8858)
    out = np.full(len(trend), NUL)
    tb = trend == BUY; tsl = trend == SELL; tn = ~(tb | tsl)
    if mode in (1, 2): out[tb] = BUY; out[tsl] = SELL
    if mode in (5, 4): out[tb] = SELL; out[tsl] = BUY
    if mode in (3, 2, 4): out[tn] = BOTH
    return out
def rsi_sig(M, tf, period, price, level, mode):
    def fn():
        r = rsi_mt5(M.price(tf, price), period); b = M.bars(tf); out = np.full(len(r), NUL)
        prev = np.r_[np.nan, r[:-1]]
        with np.errstate(invalid="ignore"):
            if mode == 1:                                                      # main:8746-8750
                out[r <= 100 - level] = BUY; out[(r >= level) & (out == NUL)] = SELL
            elif mode == 2:                                                    # main:8758-8762
                out[(prev <= 100 - level) & (r > 100 - level) & (r < 50.0)] = BUY
                out[(prev >= level) & (r < level) & (r > 50.0) & (out == NUL)] = SELL
            elif mode == 3:                                                    # main:8764-8771
                po = np.r_[np.nan, b["o"][:-1]]
                out[(prev <= 100 - level) & (r > 100 - level) & (b["c"] > po)] = BUY
                out[(prev >= level) & (r < level) & (b["c"] < po) & (out == NUL)] = SELL
        out[np.isnan(r)] = NUL
        return out
    return M.memo(("rsi", tf, period, price, level, mode), fn)
def ema_sig(M, tf, period, expo, count, method, price, mode):
    def fn():
        p = M.price(tf, price); es = [ma(p, int(period * expo ** i), method) for i in range(count)]
        vb = np.zeros(len(p), bool); vs = np.zeros(len(p), bool)
        with np.errstate(invalid="ignore"):
            for i in range(count):
                for j in range(count):
                    if i > j: vb |= es[i] > es[j]                              # main:8800
                    if i < j: vs |= es[i] > es[j]                              # main:8801
        trend = np.where(~vb, BUY, np.where(~vs, SELL, NUL))                   # main:8806-8810
        out = trade_mode_map(trend, mode)
        nan = np.zeros(len(p), bool)
        for e in es: nan |= np.isnan(e)
        out[nan] = NUL
        return out
    return M.memo(("ema", tf, period, expo, count, method, price, mode), fn)
def adx_sig(M, tf, period, level, mode):
    def fn():
        b = M.bars(tf); a, p_, n_ = adx_mt5(b["h"], b["l"], b["c"], period)
        a = np.round(a, M.digits); p_ = np.round(p_, M.digits); n_ = np.round(n_, M.digits)   # main:8836-8838
        trend = np.where((a >= level) & (p_ > n_), BUY, np.where((a >= level) & (p_ < n_), SELL, NUL))   # main:8840-8844
        return trade_mode_map(trend, mode)
    return M.memo(("adx", tf, period, level, mode), fn)

def last_closed(tf_t, T, tfsec):          # bar 1 of the timeframe at a tick at T (the bar before the one holding T)
    return np.searchsorted(tf_t, T - T % tfsec, "left") - 1

# ---------------- a SET's term table -----------------------------------------------------------------------------------
TERM_ORDER = ["ORB", "BRK", "RSI", "EMA", "ADX", "BB", "MACD", "RSI2"]
MODE_KEY = dict(RSI="RSI_Mode", EMA="EMA_Mode", ADX="ADX_Mode", BB="BB_Mode", MACD="MACD_Mode", RSI2="RSI2_Mode", BRK="BRK_Mode", ORB="ORB_Mode")
TF_KEY = dict(RSI="RSI_TF_", EMA="EMA_TF_", ADX="ADX_TF_", BB="BB_TF_", MACD="MACD_TF_", RSI2="RSI2_TF_", BRK="BRK_TF_", ORB="ORB_TF_")
TRADE_MODES = {1: "Trend", 2: "Trend+Range", 3: "Range", 4: "Counter+Range", 5: "Counter"}
def term_desc(p, t):
    m = p.i(MODE_KEY[t]); tf = p.i(TF_KEY[t]); tfn = {0: "chart", 1: "M1", 5: "M5", 15: "M15", 60: "H1", 240: "H4", 1440: "D1"}.get(tf, str(tf))
    if t == "RSI": return "RSI(%d) %s %s lvl %g" % (p.i("RSI_Period"), tfn, {1: "OverBS", 2: "CrossBack", 3: "CrossBack+Engulf"}[m], p.f("RSI_Level"))
    if t == "RSI2": return "RSI2(%d) %s %s lvl %g" % (p.i("RSI2_Period"), tfn, {1: "OverBS", 2: "CrossBack", 3: "CrossBack+Engulf"}[m], p.f("RSI2_Level"))
    if t == "EMA": return "MA stack x%d (%d, x%g) %s %s" % (p.i("EMA_Count"), p.i("EMA_Period"), p.f("EMA_Exponent"), tfn, TRADE_MODES[m])
    if t == "ADX": return "ADX(%d) %s %s lvl %g" % (p.i("ADX_Period"), tfn, TRADE_MODES[m], p.f("ADX_Level"))
    if t == "BB": return "BB(%d, %g) %s %s" % (p.i("BB_Period"), p.f("BB_Deviation"), tfn, {1: "InsideChannel", 2: "OverBS (fade)", 3: "Trend (breakout)"}[m])
    if t == "MACD": return "MACD %s %s [NOT MODELLED]" % (tfn, TRADE_MODES.get(m, m))
    if t == "BRK": return "BRK %s %s" % ({1: "N-bar(%d)" % p.i("BRK_Bars"), 2: "PriorDay"}[m], tfn)
    if t == "ORB": return "ORB %s %d+%d min %s" % ({0: "NY", 1: "London"}[p.i("ORB_Clock")], p.i("ORB_Start_Minute"), p.i("ORB_Range_Minutes"), tfn)
def enabled_terms(p): return [t for t in TERM_ORDER if p.i(MODE_KEY[t]) != 0]

def session_windows(p):                   # main:4580-4638
    def hm(s):
        a, b = s.split("-"); x = a.split(":"); y = b.split(":"); return int(x[0]) * 60 + int(x[1]), int(y[0]) * 60 + int(y[1])
    ses = [hm(p.s("Active_Time_ASIA")), hm(p.s("Active_Time_EU")), hm(p.s("Active_Time_US"))]
    wdm = {1: [0], 2: [0, 1], 3: [1], 4: [1, 2], 5: [2], 6: [0, 1, 2]}.get(p.i("Active_Time_Weekday"), [])
    fr = p.i("Active_Time_Friday"); frm = wdm if fr == 7 else {1: [0], 2: [0, 1], 3: [1], 4: [1, 2], 5: [2], 6: [0, 1, 2]}.get(fr, [])
    def win(idx):
        if not idx: return (0, 0)
        return (min(ses[j][0] for j in idx), max(ses[j][1] for j in idx))
    return win(wdm), win(frm)

class Checks:
    """Everything the EA reads at each signal check (one per base bar), as arrays over the window."""
    def __init__(self, M, p, t0, t1, notes):
        self.M = M; self.p = p
        has_m1 = M.m1 is not None and M.m1["time"][0] <= t0 + 3 * D and M.m1["time"][-1] >= t1 - 3 * D
        self.base_min = 1 if has_m1 else 5
        base = M.m1 if has_m1 else M.m5
        i0 = int(np.searchsorted(base["time"], t0, "left")); i1 = int(np.searchsorted(base["time"], t1, "left"))
        self.i0 = i0; self.i1 = i1; self.base = base
        T = base["time"][i0:i1].astype(np.int64); self.T = T; self.n = len(T)
        self.o = base["open"][i0:i1]; self.h = base["high"][i0:i1]; self.l = base["low"][i0:i1]; self.c = base["close"][i0:i1]
        self.spr = (tester_spread(base["spread"]) if tester_exact(p) else base["spread"])[i0:i1] * M.point   # item 5 on the B57 path
        self.prev_close = np.r_[base["close"][i0 - 1] if i0 > 0 else base["open"][i0], self.c[:-1]] if self.n else self.c
        self.notes = notes
        if not has_m1: notes.append("base=M5: the EA checks once per M1 bar; here on the 4 ticks of each M5 bar (validated against real deals: starts within about +/-12%, legs within about +/-10%)")
        self.dow = wd_arr(T); self.mod = (T % D) // 60
        (ws, we), (fs, fe) = session_windows(p); self.win_wd = (ws, we); self.win_fr = (fs, fe)
        is_wd = (self.dow >= 1) & (self.dow <= 4)
        self.act_wd_all = (self.mod >= ws) & (self.mod < we)                    # the Mon-Thu window on every day
        self.act = np.where(is_wd, self.act_wd_all, (self.mod >= fs) & (self.mod < fe))   # main:7949-7967
        self.end_min = np.where(is_wd, we, fe)
        self.fri_ok = np.ones(self.n, bool) if p.b("Trade_Friday") else (self.dow != 5)   # main:7972
        self.dec_ok = np.ones(self.n, bool)
        if not p.b("Trade_December"):
            self.dec_ok = np.array([datetime.fromtimestamp(int(x), tz=timezone.utc).month != 12 for x in T], bool)   # main:7975
        self.any_must = any(p.b(k) for k in ("EMA_MustCheck", "ADX_MustCheck", "BB_MustCheck", "MACD_MustCheck", "RSI2_MustCheck"))  # main:8275
        self.sig = {}; self.terms = []
        for t in enabled_terms(p):
            if t == "MACD":
                notes.append("MACD_Mode=%d is ON but NOT MODELLED (compiled indicator, no source): counts are an upper bound" % p.i("MACD_Mode")); continue
            self.sig[t] = self._term(t); self.terms.append(t)
        # ATR at each check: the closed ATR_TF bar, what a single reads (shift 1, main:9336). A grid start reads shift 0 through
        # GetSize's ATR_Buf instead: atr0() below, called by the sequence loop at each start (item 4).
        atf = self._tf(p.i("ATR_TF_"), "ATR")
        b = M.bars(atf); am = M.memo(("atr", atf, p.i("ATR_Period"), p.i("ATR_Method")), lambda: atr_ma(b["h"], b["l"], b["c"], p.i("ATR_Period"), p.i("ATR_Method")))
        j = last_closed(b["t"], T, atf * 60); self.atr = np.where(j >= 0, am[np.maximum(j, 0)], np.nan)
        self.atr_b = b; self.atr_am = am; self.atr_tfsec = atf * 60; self.atr_n = max(p.i("ATR_Period"), 1); self.atr_m = p.i("ATR_Method")
        self.atr_tr = M.memo(("tr", atf), lambda: true_range(b["h"], b["l"], b["c"]))
        if p.i("Mode_News") != 1: notes.append("Mode_News=%d is ON: the news gate is NOT applied" % p.i("Mode_News"))
        if p.i("Mode_Bias") != 1: notes.append("Mode_Bias=%d is ON: the AI-bias gate is NOT applied" % p.i("Mode_Bias"))
        if p.i("Delay_Trade") != 0 and p.i("Engine_Mode") == 0: notes.append("Delay_Trade=%d: virtual sequences are NOT modelled (run as 0)" % p.i("Delay_Trade"))
        if p.i("Rollover_Block_Minutes") > 0: notes.append("Rollover_Block_Minutes=%d not modelled (the window around 00:00 server lies outside every session used)" % p.i("Rollover_Block_Minutes"))
        if p.i("Clock_Mode") != 0 or p.i("Server_Clock_Model") != 0: notes.append("Clock_Mode/Server_Clock_Model not default: NOT modelled")
        if p.i("Signal_Sample_Period") not in (99, 1): notes.append("Signal_Sample_Period=%d (tick/second): profiled on the M1 bar cadence" % p.i("Signal_Sample_Period"))
        if p.i("Mode_Lots_Prog") in (4, 6): notes.append("Lots_Prog_Peak/PeakSmart ladder not modelled (run as Cum)")
        su = single_unmodelled(p)
        if su: notes.append("%s (%s; main:9352-9474 trail, 9482-9734 partial close)" % (SINGLE_UNMODELLED_NOTE, ", ".join("%s=%g" % (k, p.f(k)) for k in su)))
    def atr0(self, i, ticks):
        """Item 4: ATR_Buf[0] as GetSize fills it at a tick of check i (main:10678-10680: CopyBuffer of ATR_MA_handle at shift 1,
        then at shift 0 over it), the iMA(ATR_Method, ATR_Period) of iATR(1) on ATR_TF at shift 0. The forming bar's true range
        uses the high and low it has seen so far: the base bars of this check's ATR_TF bar before this check, then this
        check's ticks up to the one being read (ticks). NaN when the history is short."""
        b = self.atr_b; t = int(self.T[i]); ft = t - t % self.atr_tfsec
        f = int(np.searchsorted(b["t"], ft, "left"))
        if f < 1 or f >= len(b["t"]) or int(b["t"][f]) != ft: return float("nan")
        hi = max(ticks); lo = min(ticks); base = self.base
        j0 = int(np.searchsorted(base["time"], ft, "left")); j1 = self.i0 + i
        if j1 > j0: hi = max(hi, float(base["high"][j0:j1].max())); lo = min(lo, float(base["low"][j0:j1].min()))
        pc = float(b["c"][f - 1]); trf = max(hi, pc) - min(lo, pc); tr = self.atr_tr; n = self.atr_n; m = self.atr_m
        if m == 0:                                             # EMA: one step from the closed bar's value
            prev = float(self.atr_am[f - 1]); a = 2.0 / (n + 1)
            return trf * a + prev * (1 - a) if prev == prev else float("nan")
        if f - n + 1 < 0: return float("nan")
        if m == 2:                                             # LWMA: weights 1..n, the forming bar weighted n
            w = np.arange(1, n, dtype=float)
            return (float(np.dot(w, tr[f - n + 1:f])) + n * trf) / (n * (n + 1) / 2.0)
        return (float(tr[f - n + 1:f].sum()) + trf) / n          # SMA (ATR_Method 1, and the mirror's default)
    def _tf(self, mins, what):
        if mins == 0: mins = 1
        if mins == 1 and 1 not in self.M.tf:
            self.notes.append("%s is on M1 but only M5 bars exist for this window: sampled on M5 (APPROXIMATION, not the SET's term)" % what); return 5
        if mins == 1 and self.base_min != 1:
            self.notes.append("%s is on M1 but the window is outside the M1 history: sampled on M5 (APPROXIMATION)" % what); return 5
        return mins
    def _lookup(self, arr, tf):
        b = self.M.bars(tf); j = last_closed(b["t"], self.T, tf * 60)
        return np.where(j >= 0, arr[np.maximum(j, 0)], NUL)
    def _term(self, t):
        p = self.p; M = self.M
        if t == "RSI":
            tf = self._tf(p.i("RSI_TF_"), "RSI"); return self._lookup(rsi_sig(M, tf, p.i("RSI_Period"), p.i("RSI_Price"), p.f("RSI_Level"), p.i("RSI_Mode")), tf)
        if t == "RSI2":
            tf = self._tf(p.i("RSI2_TF_"), "RSI2"); return self._lookup(rsi_sig(M, tf, p.i("RSI2_Period"), p.i("RSI2_Price"), p.f("RSI2_Level"), p.i("RSI2_Mode")), tf)
        if t == "EMA":
            tf = self._tf(p.i("EMA_TF_"), "EMA"); need = int(p.i("EMA_Period") * p.f("EMA_Exponent") ** (p.i("EMA_Count") - 1))
            have = int(np.searchsorted(M.bars(tf)["t"], self.T[0])) if self.n else 0
            if have < 2 * need: self.notes.append("EMA warm-up is short: %d %s bars before the window for a slowest period of %d" % (have, "M%d" % tf, need))
            return self._lookup(ema_sig(M, tf, p.i("EMA_Period"), p.f("EMA_Exponent"), p.i("EMA_Count"), p.i("EMA_Method"), p.i("EMA_Price"), p.i("EMA_Mode")), tf)
        if t == "ADX":
            tf = self._tf(p.i("ADX_TF_"), "ADX"); return self._lookup(adx_sig(M, tf, p.i("ADX_Period"), p.f("ADX_Level"), p.i("ADX_Mode")), tf)
        if t == "BB": return self._bb()
        if t == "BRK": return self._brk()
        if t == "ORB": return self._orb()
    def _bb(self):
        """Sampled once per new BB_TF bar, at the first check that calls UpdateCurrentSignals (Active, or any MustCheck
        input true: main:8275, 8290), against the chart close at shift 1 at that moment (main:8785, 8864-8890)."""
        p = self.p; M = self.M; tf = self._tf(p.i("BB_TF_"), "BB"); b = M.bars(tf); mode = p.i("BB_Mode")
        up, lo = M.memo(("bb", tf, p.i("BB_Period"), p.f("BB_Deviation")), lambda: bands(b["c"], p.i("BB_Period"), p.f("BB_Deviation")))
        up = np.round(up, M.digits); lo = np.round(lo, M.digits)
        j = last_closed(b["t"], self.T, tf * 60); fb = self.T - self.T % (tf * 60)
        called = self.act | self.any_must
        out = np.full(self.n, NUL); held = NUL; last = -1
        jl = j.tolist(); fbl = fb.tolist(); cl = called.tolist(); pc = self.prev_close.tolist(); upl = up.tolist(); lol = lo.tolist()
        for i in range(self.n):
            if cl[i] and fbl[i] != last:
                last = fbl[i]; k = jl[i]; held = NUL
                if k >= 0 and upl[k] == upl[k]:
                    cb = pc[i]
                    if mode == 1:
                        if lol[k] < cb < upl[k]: held = BOTH
                    elif mode == 2:
                        if cb < lol[k]: held = BUY
                        if cb > upl[k]: held = SELL
                    elif mode == 3:
                        if cb < lol[k]: held = SELL
                        if cb > upl[k]: held = BUY
            out[i] = held
        return out
    def _atr_at(self, t_close):           # GoatBrkATR (main:8473-8481): the newest ATR_TF bar closed at or before t
        p = self.p; M = self.M; atf = 5 if (p.i("ATR_TF_") in (0, 1) and 1 not in M.tf) else max(p.i("ATR_TF_"), 1)
        b = M.bars(atf); am = M.memo(("atr", atf, p.i("ATR_Period"), p.i("ATR_Method")), lambda: atr_ma(b["h"], b["l"], b["c"], p.i("ATR_Period"), p.i("ATR_Method")))
        j = np.searchsorted(b["t"], t_close - atf * 60, "right") - 1
        return np.where(j >= 0, am[np.maximum(j, 0)], np.nan)
    def _brk(self):
        p = self.p; M = self.M; tf = self._tf(p.i("BRK_TF_"), "BRK"); b = M.bars(tf); n = len(b["t"]); mode = p.i("BRK_Mode")
        atr = self._atr_at(b["t"] + tf * 60); buf = p.f("BRK_Buffer_ATR") * atr; sig = np.full(n, NUL); day = np.zeros(n, np.int64)
        c = b["c"]
        if mode == 1:                                                           # main:8507-8525
            N = p.i("BRK_Bars")
            for k in range(N, n):
                up = b["h"][k - N:k].max(); dn = b["l"][k - N:k].min()
                if c[k] > up + buf[k]: sig[k] = BUY
                elif c[k] < dn - buf[k]: sig[k] = SELL
        else:                                                                   # main:8526-8543
            d1 = M.bars(1440)
            for k in range(1, n):
                kd = int(np.searchsorted(d1["t"], b["t"][k], "right")) - 1; j = kd - 1
                while j >= 0 and not (1 <= wd(d1["t"][j]) <= 5): j -= 1
                if j < 0 or kd - j > 7: continue
                pdh = d1["h"][j]; pdl = d1["l"][j]; day[k] = d1["t"][j]
                if c[k] > pdh + buf[k] and c[k - 1] <= pdh + buf[k]: sig[k] = BUY
                elif c[k] < pdl - buf[k] and c[k - 1] >= pdl - buf[k]: sig[k] = SELL
        sig[np.isnan(atr)] = NUL
        if b57_seq_on(p): sig[~(atr > 0)] = NUL                                # B57 mirror: GoatBrkSignal reads "ATR unreadable" unless ATR > 0 (b57:8646)
        j = last_closed(b["t"], self.T, tf * 60); self.brk_day = np.where(j >= 0, day[np.maximum(j, 0)], 0)
        if b57_seq_on(p): self._b57_trigger(b, j, mode, atr)                   # B57 mirror: g_GoatBrkSigBar / SigClose / SigLevel per check
        return np.where(j >= 0, sig[np.maximum(j, 0)], NUL)
    def _b57_trigger(self, b, j, mode, atr):
        """B57 mirror: what GoatBrkSignal keeps for the start path at each check (b57:8644, 8662, 8681): the evaluated trigger
        bar's open time (the re-entry key), its close and the level each signal direction had to clear, buffer included. The
        levels repeat _brk's own channel / prior-day reads; they feed the evidence record only, never a decision."""
        p = self.p; M = self.M; n = len(b["t"]); c = b["c"]; buf = p.f("BRK_Buffer_ATR") * atr
        lb = np.zeros(n); ls = np.zeros(n)
        if mode == 1:
            N = p.i("BRK_Bars")
            for k in range(N, n): lb[k] = b["h"][k - N:k].max() + buf[k]; ls[k] = b["l"][k - N:k].min() - buf[k]
        else:
            d1 = M.bars(1440)
            for k in range(1, n):
                kd = int(np.searchsorted(d1["t"], b["t"][k], "right")) - 1; jj = kd - 1
                while jj >= 0 and not (1 <= wd(d1["t"][jj]) <= 5): jj -= 1
                if jj < 0 or kd - jj > 7: continue
                lb[k] = d1["h"][jj] + buf[k]; ls[k] = d1["l"][jj] - buf[k]
        jm = np.maximum(j, 0); ok = j >= 0
        self.b57_bar = np.where(ok, b["t"][jm], 0).astype(np.int64)            # g_GoatBrkSigBar (0 = none evaluated yet)
        self.b57_close = np.where(ok, c[jm], 0.0)
        self.b57_level = {BUY: np.where(ok, lb[jm], 0.0), SELL: np.where(ok, ls[jm], 0.0)}
    def _orb(self):
        p = self.p; M = self.M; tf = self._tf(p.i("ORB_TF_"), "ORB"); b = M.bars(tf); n = len(b["t"]); tfs = tf * 60
        london = p.i("ORB_Clock") == 1; S = p.i("ORB_Start_Minute"); R = p.i("ORB_Range_Minutes"); E = p.i("ORB_Entry_Minutes")
        src = M.m1 if (M.m1 is not None and self.base_min == 1) else M.m5; st = src["time"]; per = 1 if src is M.m1 else 5
        if per == 5: self.notes.append("ORB range read from M5 bars (exact high/low when the window is a multiple of 5 minutes; the M1 bar count rule is taken as met when all M5 bars exist)")
        sig = np.full(n, NUL); day_a = np.zeros(n, np.int64); cache = {}
        atr = self._atr_at(b["t"] + tfs); c = b["c"]; bufk = p.f("ORB_Buffer_ATR")
        for k in range(1, n):
            op = int(b["t"][k]); a = london_time(op) if london else ny_time(op); day = a - a % D; dow = wd(day)
            if dow < 1 or dow > 5: continue                                     # main:8678
            day_a[k] = day; off = a - op; off_ny = ny_time(op) - op; sr = S + R
            if a < day + sr * 60: continue                                      # main:8683
            e_end = day + (sr + E) * 60 - off if E > 0 else day + 17 * H - off_ny   # main:8684
            if dow == 5 and e_end > day + (16 * 60 + 55) * 60 - off_ny: e_end = day + (16 * 60 + 55) * 60 - off_ny   # main:8685
            if op + tfs >= e_end: continue                                      # main:8686
            if day not in cache:                                                # main:8631-8666
                w0 = day + S * 60 - off; w1 = w0 + R * 60
                a0 = int(np.searchsorted(st, w0, "left")); a1 = int(np.searchsorted(st, w1, "left")); m = a1 - a0
                ok = (2 * m * per >= R) if per == 1 else (m >= R // 5)
                hi = float(src["high"][a0:a1].max()) if m else 0.0; lo = float(src["low"][a0:a1].min()) if m else 0.0
                if ok and (p.f("ORB_Min_Range_ATR") > 0 or p.f("ORB_Max_Range_ATR") > 0):
                    ar = float(self._atr_at(np.array([w1 - (w1 % tfs)]))[0])
                    if not ar > 0: ok = False
                    elif p.f("ORB_Min_Range_ATR") > 0 and hi - lo < p.f("ORB_Min_Range_ATR") * ar: ok = False
                    elif p.f("ORB_Max_Range_ATR") > 0 and hi - lo > p.f("ORB_Max_Range_ATR") * ar: ok = False
                cache[day] = (ok, hi, lo)
            ok, hi, lo = cache[day]
            if not ok: continue
            buf = bufk * atr[k] if bufk > 0 else 0.0
            if buf != buf: continue
            if c[k] > hi + buf and c[k - 1] <= hi + buf: sig[k] = BUY           # main:8693
            elif c[k] < lo - buf and c[k - 1] >= lo - buf: sig[k] = SELL        # main:8694
        j = last_closed(b["t"], self.T, tfs); self.orb_day = np.where(j >= 0, day_a[np.maximum(j, 0)], 0)
        return np.where(j >= 0, sig[np.maximum(j, 0)], NUL)
    def aligned(self, t, side):
        s = self.sig[t]
        if t in ("RSI", "BRK", "ORB"): return s == side                        # main:9041, 9047-9048
        return (s == side) | (s == BOTH)                                        # main:9042-9046
    def comb(self, side, skip=()):
        m = np.ones(self.n, bool)
        for t in self.terms:
            if t not in skip: m &= self.aligned(t, side)
        return m

# ---------------- the engine -------------------------------------------------------------------------------------------
class Seq:
    __slots__ = ("side", "active", "lv_p", "lv_l", "lv_e", "trades", "g", "lp", "tp_size", "sl_size", "tsl", "lock", "tp", "sl_level",
                 "sl_b", "last", "retrace", "retr_trig", "realized", "risk_u", "plan", "atr", "start_t", "single", "entry", "be_done", "legs", "entry_bar",
                 "lv_s",                                    # lv_s: swap money charged to each level so far (POSITION_SWAP)
                 "realized_m")                              # realized_m: the closing deals' money so far, with swap on, as the tester books it (the MLPS counts it under Ledger_PositionJoin only)
    def __init__(self, side): self.side = side; self.active = False

def grid_valid(p, level_count, grid, gmin, gmax):          # main:10513-10527
    N = max(p.i("Max_Seq_Trades"), 1); w2 = level_count / N; w1 = 1.0 - w2; E = p.f("Grid_Exponent")
    if E <= 0: return grid
    f = w1 / E + w2 / (E * p.f("Grid_Factor"))
    if -1e-12 <= f <= 1e-12: f = -1e-12 if f < 0 else 1e-12
    size = grid * (1.0 / f) ** (level_count - 1)
    return min(max(size, gmin), gmax)
def size_of(v, atr, point):                                 # main:10498-10551 (-ve = ATR multiple, +ve = pips)
    return v * 10 * point if v > 0 else (-v * atr if v < 0 else 0.0)
def plan_lots(p):                                           # main:1344-1525, in units of the start lot
    N = max(p.i("Max_Seq_Trades"), 1); E = p.f("Lots_Exponent"); F = p.f("Lots_Factor"); mode = p.i("Mode_Lots_Prog")
    raw = [0.0] * N; cum = 0.0
    for lvl in range(N):
        w2 = lvl / N; w1 = 1 - w2; leff = w1 * E + w2 * E * F
        if lvl == 0:
            raw[0] = 1.0; cum = 1.0 / (1.0 - 1.0 / leff) if (mode == 3 and leff > 1 + 1e-9) else 1.0; continue
        if mode == 0: l = leff
        elif mode == 1: l = w1 * E ** lvl + (-1 if E * F < 0 else 1) * w2 * abs(E * F) ** lvl
        else:
            l = cum * (leff - 1.0); cum += l
            if cum < 0: cum = 0.0
        raw[lvl] = l
    c = 0.0; peak = 0.0
    for l in raw:
        c += l; c = max(c, 0.0); peak = max(peak, c)
    mc = p.f("Lots_Max_Cum"); sf = mc / peak if peak > mc else 1.0
    raw = [raw[0]] + [x * sf for x in raw[1:]]
    cums = []; c = 0.0
    for l in raw: c = max(c + l, 0.0); cums.append(c)
    return raw, cums
def mid_sequence_closes(p):
    """True when the SET can close lots before its sequence ends (closeLots, main:3004-3079): every CumPartial SET
    (Mode_Lots_Prog=5: the retrace partial close at Partial_Profit_Factor, and an unwind when the dynamic next lot is negative),
    or a planned ladder level below zero (an unwind, main:2646-2668). Only these book closing deals into the sequence's realized
    P/L while it runs."""
    if p.i("Mode_Lots_Prog") == 5: return True
    raw, _ = plan_lots(p)
    return any(x < 0 for x in raw[1:])

def contract_value(symbol, price, rates=None):
    """Account money (USD) per 1.0 of price per 1.0 lot, BY SYMBOL: an ASSUMPTION. FX = 100000 units of the base at fixed
    conversion rates; metals and indices are the usual contract sizes. Since the MLPS P/L counts money (#371), the exit minute
    depends on it as well as the lot rounding, so a run with a swap receipt takes the value from the receipt's spec instead
    (spec_contract_value, Claude-Mac goatai#2943 7355479285); this table is used only without one."""
    s = symbol.upper(); rates = rates or {}
    if s == "XAUUSD": return 100.0
    if s == "XAGUSD": return 5000.0
    if s in ("SP500", "NDX", "US500", "USTEC", "NAS100"): return 10.0      # calibrated: the parity run's first lots are ~1/11 of a contract-value-1 solve
    if s in ("WS30", "US30", "GER40", "UK100"): return 1.0                 # WS30 checked against the parity run's first lots (0.05 vs 0.04)
    if len(s) == 6:
        base, quote = s[:3], s[3:]
        if quote == "USD": return 100000.0
        if base == "USD": return 100000.0 / price
        q = rates.get(quote) or {"CAD": 1.0 / 1.42, "CHF": 1.0 / 0.83, "JPY": 1.0 / 150.0, "GBP": 1.32, "AUD": 0.70, "NZD": 0.60, "EUR": 1.12}.get(quote)
        if q: return 100000.0 * q                           # q = USD per 1 unit of the quote currency
    return 100000.0

# ---------------- swap (Claude-Mac goatai#2943 7354336655: count swap the way the EA does, main:1952) ---------------------
# The tester applies the symbol's CURRENT swap spec to the whole test, so the rates are the terminal's live spec at the time
# of the passes, read into a receipt (Ops PC research\swap-spec-reads\read_symbol_swap_receipt.py: SDK read-only, demo,
# spec sha256 = canonical JSON). Broker swap drifts: a later run passes a fresh read with --swap-check and is refused on any
# difference, never run on new values silently.
SWAP_SPEC_FIELDS = ("swap_mode", "swap_long", "swap_short", "swap_rollover3days", "trade_contract_size", "trade_tick_value",
                    "trade_tick_size", "point", "digits", "currency_base", "currency_profit", "currency_margin", "trade_calc_mode",
                    "account_currency")
class SwapSpecRefused(Exception):
    """The swap receipt is unreadable or inconsistent, its mode is not modelled, or the live spec differs from it."""
def swap_spec_sha(spec): return hashlib.sha256(json.dumps(spec, sort_keys=True, separators=(",", ":")).encode("utf-8")).hexdigest()
def load_swap_receipt(path, symbol):
    """(spec, spec_sha256) of `symbol` in a receipt; refused when the symbol is missing, a field is missing, or the recorded
    spec_sha256 is not the spec's own."""
    try:
        with open(path, "rb") as fh: rec = json.loads(fh.read().decode("utf-8"))
    except (OSError, ValueError, UnicodeDecodeError) as e: raise SwapSpecRefused("swap receipt %s unreadable: %s" % (path, e))
    ent = (rec.get("symbols") or {}).get(symbol) if isinstance(rec, dict) else None
    if not isinstance(ent, dict) or not isinstance(ent.get("spec"), dict): raise SwapSpecRefused("swap receipt %s has no spec for %s" % (path, symbol))
    spec = ent["spec"]; missing = [k for k in SWAP_SPEC_FIELDS if k not in spec]
    if missing: raise SwapSpecRefused("swap receipt %s: %s's spec lacks %s" % (path, symbol, ", ".join(missing)))
    sha = swap_spec_sha(spec)
    if sha != ent.get("spec_sha256"): raise SwapSpecRefused("swap receipt %s: %s's recorded spec_sha256 is not its spec's (%s)" % (path, symbol, sha))
    return spec, sha
def swap_check(pinned, fresh, symbol, moving=()):
    """A fresh read of the live spec must equal the pinned receipt's spec; any difference refuses the run, fields named.
    moving: fields allowed to differ, only under --profit-conversion for a foreign profit currency (trade_tick_value: it moves
    with the conversion rate between two reads, and the run prices each moment at its own quote, not at either read).
    Returns [(field, pinned value, fresh value)] for the moving fields that differ; every other difference still refuses."""
    (a, sa), (b, sb) = pinned, fresh
    if sa == sb: return []
    keys = sorted(set(a) | set(b))
    diff = ["%s %r -> %r" % (k, a.get(k), b.get(k)) for k in keys if a.get(k) != b.get(k) and k not in moving]
    if diff: raise SwapSpecRefused("the live %s swap spec differs from the pinned receipt: %s" % (symbol, "; ".join(diff)))
    return [(k, a.get(k), b.get(k)) for k in keys if a.get(k) != b.get(k)]
def swap_model(spec, conversion=None):
    """Account money per 1.0 lot per night, buy and sell, and the triple day. Only SYMBOL_SWAP_MODE_POINTS (1) is modelled
    (the mode checked against the tester): points x point x tick_value / tick_size per lot, in the profit currency, which
    must be the account currency, unless conversion is "per-time": then a foreign profit currency is accepted, buy and sell
    stay the receipt's values for the record, and run_engine charges each night at that night's conversion quote
    (ProfitConversion). Anything else stays refused."""
    if int(spec["swap_mode"]) != 1: raise SwapSpecRefused("swap_mode %s is not modelled (only 1 = points)" % spec["swap_mode"])
    if conversion is not None and conversion not in PROFIT_CONVERSIONS:
        raise SwapSpecRefused("profit conversion %r is not modelled (only %s)" % (conversion, ", ".join(PROFIT_CONVERSIONS)))
    foreign = spec["currency_profit"] != spec["account_currency"]
    if foreign and conversion is None:
        raise SwapSpecRefused("profit currency %s is not the account currency %s: the conversion is not modelled" % (spec["currency_profit"], spec["account_currency"]))
    pv = float(spec["point"]) * float(spec["trade_tick_value"]) / float(spec["trade_tick_size"])
    out = dict(buy=float(spec["swap_long"]) * pv, sell=float(spec["swap_short"]) * pv, r3=int(spec["swap_rollover3days"]))
    if foreign: out["charged"] = "per-time: each night at the conversion quote of the first check after midnight; buy and sell above are at the receipt's tick value"
    return out

# ---------------- profit conversion (the mirror fix, item 1: Claude-Mac goatai#2943; GOAT-EA#378 reworked) ---------------
# The terminal prices a foreign profit currency at the conversion symbol's quote of the moment: a profitable amount at the
# quote that gives the smaller account amount, a losing amount at the other. trade_tick_value equals trade_tick_value_profit;
# through USDxxx (the account currency first) the profit tick is 1/ask and the loss tick 1/bid; through xxxUSD the profit
# tick is the bid and the loss tick the ask. Read live on T3, 2026-12-03 (Ops research\b57-conv-check\rate-rule-1203: USDCAD,
# USDJPY, GBPJPY, EURCHF, USDCHF, EURGBP, EURAUD, 4 rounds each, every value equal to that quote).
# The EA sizes a start from SYMBOL_TRADE_TICK_VALUE (PriceValuePerPointPerLot, b57:1034-1046, read by the risk solver and
# FindCumLoss, b57:1131, 2555): the profit value at the start tick. Its MLPS P/L reads each open level's POSITION_PROFIT
# (b57:1952) and a closing deal's DEAL_PROFIT (b57:1591): the tester converts each by its own sign at that moment. A swap
# charge is converted by its sign at the first check after the server midnight, where the mirror charges it.
PROFIT_CONVERSIONS = ("per-time",)
def conv_money(u, cvp, cvl):
    """An amount u in price x lots, in account money by its sign: a profit (u >= 0) at the profit value cvp, a loss at the
    loss value cvl. The one rule for each open level's POSITION_PROFIT, each closing deal's DEAL_PROFIT and each swap charge
    under --profit-conversion per-time. With cvp == cvl == cv it is u * cv, the arithmetic of the file before item 1."""
    return u * (cvp if u >= 0 else cvl)
def load_m1_named(path, symbol):
    """M1 bars of `symbol` only (the conversion symbol): from an .npz only under the key <SYM>_m1 (load_m1 would hand back the
    traded symbol's own 'm1' / 'B_m1' bars under any name); from a folder <SYM>_M1.npy or <SYM>.npy. None when absent."""
    if not path: return None
    if path.lower().endswith(".npz"):
        with np.load(path) as z:
            k = symbol + "_m1"
            if k not in z.files or not len(z[k]): return None
            r = z[k]; return _struct(r["time"], r["open"], r["high"], r["low"], r["close"], r["spread"])
    return load_m1(path, symbol)
CONVERSION_RULE = ("per-time: a profitable amount at the conversion quote giving the smaller account amount (USDxxx: 1/ask, "
                   "xxxUSD: bid), a losing amount at the other (USDxxx: 1/bid, xxxUSD: ask); the start lot at the profit value of "
                   "the start tick (SYMBOL_TRADE_TICK_VALUE, b57:1034-1046); open levels, closing deals and swap charges by their "
                   "own sign at their own moment (b57:1952, 1591). Rule read live on T3 2026-12-03 (rate-rule-1203)")
class ProfitConversion:
    """Account money per 1.0 of price per 1.0 lot for a symbol whose profit currency is not the account currency, at each
    tick of the run: (profit, loss) = contract x the two conversion rates of that moment.
    - Its own quotes when the account currency is its base (USDCAD, USDJPY, USDCHF): profit 1/ask, loss 1/bid.
    - Otherwise the named conversion symbol's (USDJPY for GBPJPY, GBPUSD for EURGBP), at the bar of the same open time and the
      same tick of the 4-tick path, its own (o, l, h, c) or (o, h, l, c); a minute it has no bar keeps its last close."""
    def __init__(self, spec, symbol, conv_symbol=None, conv_bars=None, conv_point=None):
        acc, prof, base = spec["account_currency"], spec["currency_profit"], spec["currency_base"]
        if prof == acc: raise SwapSpecRefused("%s's profit currency is the account currency %s: nothing to convert" % (symbol, acc))
        self.contract = float(spec["trade_contract_size"]); self.point = float(spec["point"])
        self.swap_pts = {BUY: float(spec["swap_long"]), SELL: float(spec["swap_short"])}
        self.bid = self.ask = None
        if conv_symbol in (None, symbol):
            if base != acc:
                raise SwapSpecRefused("profit currency %s: name the conversion symbol (--conversion-symbol %s%s or %s%s) and give its bars"
                                      % (prof, acc, prof, prof, acc))
            self.own, self.inverse, self.conv_symbol = True, True, symbol
            return
        if conv_symbol.upper() == acc + prof: self.inverse = True
        elif conv_symbol.upper() == prof + acc: self.inverse = False
        else: raise SwapSpecRefused("conversion symbol %s does not quote %s against %s (want %s%s or %s%s)" % (conv_symbol, prof, acc, acc, prof, prof, acc))
        self.own, self.conv_symbol, self.bars, self.m1, self.cpoint = False, conv_symbol, None, None, None
        if conv_bars is not None or conv_point is not None: self.attach(conv_bars, conv_point)
    def attach(self, conv_bars, conv_point, m1=None):
        """The conversion symbol's M5 bars and point, and its M1 bars for a run on M1 (main reads them only after the currencies
        above passed)."""
        if conv_bars is None or not len(conv_bars) or not (conv_point and conv_point > 0):
            raise SwapSpecRefused("conversion symbol %s: no bars" % self.conv_symbol)
        if m1 is not None and not len(m1): raise SwapSpecRefused("conversion symbol %s: no M1 bars" % self.conv_symbol)
        self.bars, self.cpoint, self.m1 = conv_bars, float(conv_point), m1
    def bind(self, T, base_min=5, exact=False):
        """Aligns the conversion symbol's quotes to the run's check times T on the run's own base: its M1 bars when the run is on
        M1 (base_min 1), else its M5 bars (a run whose M1 export does not cover the window falls back to M5, and so does this).
        Refused when that base has no bar at or before the first check. exact (the B57 path, item 5): its quotes are prices of
        its digits and its spread is the tester's (tester_spread); else the stored bars and spread field, as item 1 had them."""
        if self.own: return
        b = self.m1 if base_min == 1 else self.bars
        if b is None: raise SwapSpecRefused("conversion symbol %s: no %s bars" % (self.conv_symbol, "M1" if base_min == 1 else "M5"))
        bt = b["time"].astype(np.int64); T = np.asarray(T, dtype=np.int64)
        j = np.searchsorted(bt, T, "right") - 1
        if len(T) and int(j.min()) < 0: raise SwapSpecRefused("conversion symbol %s: no bar at or before %s" % (self.conv_symbol, ts(int(T[0]))))
        j = np.maximum(j, 0); same = bt[j] == T
        o, h, l, c = b["open"][j], b["high"][j], b["low"][j], b["close"][j]; up = c >= o
        path = np.stack([o, np.where(up, l, h), np.where(up, h, l), c], axis=1)
        path[~same] = c[~same][:, None]
        if exact:                                                # item 5: quotes are prices of its digits, its ask as the tester quotes it
            cdg = int(round(-math.log10(self.cpoint))); path = np.round(path, cdg)
            self.bid = path.tolist(); self.ask = np.round(path + (tester_spread(b["spread"])[j] * self.cpoint)[:, None], cdg).tolist()
        else:
            self.bid = path.tolist(); self.ask = (path + (b["spread"][j] * self.cpoint)[:, None]).tolist()
        self.bound = dict(base="M%d" % base_min, checks=int(len(T)), without_own_bar=int((~same).sum()))
    def at(self, i, k, bid, ask):
        """(profit, loss): account money per 1.0 of price per 1.0 lot at tick k of check i (bid, ask: the symbol's own quote)."""
        if self.own: return self.contract / ask, self.contract / bid
        if self.inverse: return self.contract / self.ask[i][k], self.contract / self.bid[i][k]
        return self.contract * self.bid[i][k], self.contract * self.ask[i][k]
def spec_contract_value(spec):
    """Account money per 1.0 of price per 1.0 lot from a receipt's spec: SYMBOL_TRADE_TICK_VALUE / SYMBOL_TRADE_TICK_SIZE as
    the terminal reported them at the read (the tick value is in the deposit currency). Replaces contract_value()'s by-symbol
    assumption whenever a receipt is given (Claude-Mac goatai#2943 7355479285); refused when the two fields give no value."""
    tv, tsz = float(spec["trade_tick_value"]), float(spec["trade_tick_size"])
    if not (tv > 0 and tsz > 0 and math.isfinite(tv) and math.isfinite(tsz)):
        raise SwapSpecRefused("trade_tick_value %r / trade_tick_size %r give no contract value" % (spec["trade_tick_value"], spec["trade_tick_size"]))
    return tv / tsz
def swap_mults(prev_day, day, r3):
    """Multipliers for the server midnights between day indexes prev_day and day (server time // 86400), one per midnight:
    the day ENDING at it is charged x3 on swap_rollover3days (ENUM_DAY_OF_WEEK, 0 = Sunday), x0 on Saturday and Sunday,
    else x1. The day that ends decides: a Thursday-to-Friday midnight is x1 with swap_rollover3days = Friday (the tester's
    booked swap on T3's 12-02 WS30 passes; the day-that-starts reading matched none of the 32 positions held over a
    Thursday night)."""
    out = []
    for e in range(prev_day, day):
        w = (e + 4) % 7                                     # 1970-01-01 (day 0) was a Thursday
        out.append(3 if w == r3 else (0 if w in (6, 0) else 1))
    return out
def money_round(x):                                         # NormalizeDouble(x, 2): to the cent, half away from zero
    return math.copysign(math.floor(abs(x) * 100.0 + 0.5 + 1e-9) / 100.0, x)

def run_engine(C, p, comb_buy, comb_sell, cv=None, vstep=0.01, vmin=0.01, swap=None, commission=None):
    """The start / add / exit loop on the 4-tick path of each base bar. Returns starts [(t, side)], legs, exits.
    swap: None (no swap; e44c2533's arithmetic exactly) or swap_model()'s dict: open levels are charged at each server
    midnight and the charges count in the MLPS P/L (main:1952). With swap on, a close before the sequence ends (a CumPartial
    partial close or an unwind) adds its closing deal's money to the realized P/L as the tester books it and the EA reads it:
    the profit to the cent, the commission (commission: money per lot per side, required when such a close happens), and the
    level's swap, all of it if the whole level closes, else a pro-rata share to the cent, the level keeping the rest."""
    M = C.M; point = M.point; n = C.n
    cv_sym = contract_value(M.symbol, float(C.c[-1]) if n else 1.0)   # the by-symbol assumption, reported beside the value used
    if cv is None: cv = getattr(M, "cv", None) or cv_sym
    # Item 1 (ProfitConversion): with a foreign profit currency under --profit-conversion per-time, the profit and loss values
    # move with each tick's conversion quote (cvp, cvl). Without it both stay cv, so every product below is e44c2533's / #374's.
    exact = tester_exact(p)                                   # items 2-5 on the B57 path; a switch-off SET runs e44c2533's statements
    conv = getattr(M, "conv", None); cvp = cvl = cv
    if conv is not None:
        if swap is None: raise ValueError("--profit-conversion needs the swap receipt (money is booked, not price moves)")
        conv.bind(C.T, C.base_min, exact)
    T = C.T.tolist(); SP = C.spr.tolist()
    if exact:
        # Item 5: the quotes the tester generates from a bar are prices of the symbol's digits. Some stored bar prices are not:
        # T3's GBPUSD M1 low at 2026-10-20 17:31 reads 1.3403800000000001, and the tester hit a 1.34038 stop on it at 17:31:40.
        # Of T3's 12-03 M1 prices, 13% of GBPUSD's, 12% of USDCAD's and 3% of EURUSD's are not the double of their 5-digit
        # value; AUDUSD's, NZDUSD's, XAUUSD's, XAGUSD's, NDX's, SP500's, GBPJPY's and USDJPY's all are. The tick path is
        # rounded to the digits; the signals keep reading the stored bars, as the EA's indicators do.
        O, Hh, L, Cc = (np.round(x, M.digits).tolist() for x in (C.o, C.h, C.l, C.c))
    else:
        O = C.o.tolist(); Hh = C.h.tolist(); L = C.l.tolist(); Cc = C.c.tolist()
    act = C.act.tolist(); friok = C.fri_ok.tolist(); decok = C.dec_ok.tolist(); atr = C.atr.tolist(); dow = C.dow.tolist(); mod = C.mod.tolist()
    endm = C.end_min.tolist(); cb = comb_buy.tolist(); cs = comb_sell.tolist()
    rsi_on = p.i("RSI_Mode") != 0 and "RSI" in C.sig; rsig = C.sig["RSI"].tolist() if rsi_on else None
    single = p.i("Engine_Mode") == 1; allow_new = p.b("Allow_New_Sequence"); allow_opp = p.b("Allow_Opposite_Seq"); rev = p.b("Reverse_Seq")
    mt = p.i("Mode_Trade"); buy_en = mt in (0, 1); sell_en = mt in (0, 2)
    N = max(p.i("Max_Seq_Trades"), 1); close_max = p.b("CloseAtMaxLevels"); risk = p.f("Risk"); hard = p.b("Sequence_MLPS_Hard_Close") and risk > 0
    lmode = p.i("Mode_Lots_Prog"); ppf = max(0.0, min(100.0, p.f("Partial_Profit_Factor"))) * 0.01; lots_max = p.f("Lots_Max"); lots_max_cum = p.f("Lots_Max_Cum")
    mode_lots = p.i("Mode_Lots"); lots_in = float(p.raw.get("Lots_Input", p.raw.get("Lots", 0.1)))
    flex = p.f("Lock_Profit_Flexibility"); trail_pro = p.i("Mode_Trail") == 1
    gmin_v = p.f("Grid_Min"); gmax_v = p.f("Grid_Max"); lp_v = p.f("Lock_Profit_Size"); tp_v = p.f("TP_Pips") * lp_v; tsl_v = p.f("TSL_Size"); sl_v = p.f("SL_Pips"); g_v = p.f("Grid_Size")
    if -0.5 < gmin_v < 0.5: gmin_v = -0.5                     # main:4991
    if -1.0 < gmax_v < 1.0: gmax_v = 999999.0                 # main:4992
    if -1.0 < lp_v < 1.0: lp_v = 0.0                          # main:4993
    if -1.0 < tp_v < 1.0: tp_v = 0.0                          # main:4994
    if -0.5 < tsl_v < 0.5: tsl_v = -0.5                       # main:4996
    raw, cums = plan_lots(p)
    dayend_close = p.i("Action_Dayend") == 2; fri_close = p.i("Action_Friday") == 2
    mlps_booked = mlps_counts_closes(p) or not exact          # item 5: does the MLPS P/L count the closes before the end (e44c2533: always)
    flat_only = p.b("Single_Flat_Only"); exit_opp = p.b("Single_Exit_Opposite"); ts_bars = p.i("Single_Time_Stop_Bars")
    ts_tf = p.i("Single_Time_Stop_TF") or C.base_min; be_atr = p.f("Single_BE_ATR")
    if single and ts_bars > 0:
        tb = M.bars(ts_tf if ts_tf in M.tf else 5)["t"]; ts_idx = (np.searchsorted(tb, C.T - C.T % (ts_tf * 60), "right") - 1).tolist()
    orb_day = getattr(C, "orb_day", None); brk_day = getattr(C, "brk_day", None)
    orb_on = orb_day is not None and "ORB" in C.terms; brk_latch_on = brk_day is not None and p.i("BRK_Mode") == 2 and p.b("BRK_Once_Per_Level")
    if orb_on: orb_day = orb_day.tolist()
    if brk_day is not None: brk_day = brk_day.tolist()
    b57 = b57_seq_on(p)                                       # B57 mirror: GoatBrkSeqOn (b57:8742-8745); False on every switch-off SET
    b57_pip = b57 and not (g_v < 0 or lp_v < 0 or sl_v < 0 or tp_v < 0 or tsl_v < 0 or gmin_v < 0 or gmax_v < 0)   # b57:5070 / 10656 on the adjusted sizes: no size reads ATR
    if b57:
        b57_bar = C.b57_bar.tolist(); b57_close = C.b57_close.tolist(); b57_lvl = {sd_: C.b57_level[sd_].tolist() for sd_ in (BUY, SELL)}
        b57_mode = p.i("BRK_Mode"); b57_seq_bar = [0, 0]; b57_log = []; b57_blocked = [0, 0]; b57_refused = [0]
    sq = [Seq(BUY), Seq(SELL)]; armed = [True, True]; latch_orb = [0, 0]; latch_brk = [0, 0]
    starts = []; exits = []; legs = 0; refused = 0; stopout = False; cur_day = -1; start_lots = []; swap_log = []; cut_log = []
    refused_mod = []                                          # item 3: (time, side, sequence start, TP sent, SL sent, TP kept, SL kept, bid, ask)
    atr_buf = [None, None]                                    # item 4: GetSize's ATR_Buf[0] and the (bid, ask) of its last refresh
    atr_log = []                                              # item 4: (time, tick, side, ATR the start used, refreshed here, closed-bar ATR)
    bclosed = [False, False]                                  # event order (B57 path): the side whose sequence the broker closed on THIS tick
    held = []                                                 # event order: (time, tick, side) of each start a broker close on its tick held back

    def atr_for_start(i, k, ticks, bid, ask, side):
        # Item 4 (GetSize, main:10654-10683): ATR_Buf[0] is refreshed only inside GetSize, and only on a call whose bid or ask
        # differs from the last refresh's while neither sequence is active (or while the buffer is empty). In the tester the
        # only such calls come from Add_Level at a start (main:2605-2609, before Active is set; SolveStartLotsByRisk's
        # BuildDistances reads at the same quote), so a start reads the forming ATR_TF bar at its own tick, and a start
        # made while the other side runs keeps the value of the last refresh. Every size it freezes reads that value.
        # Event order: a side the broker closed on this tick is still Active in the EA here (OnTradeTransaction ends it after
        # OnTick), so GetSize does not refresh for a start of the other side on that tick.
        fresh = atr_buf[0] is None or not (atr_buf[0] == atr_buf[0]) or (not (sq[0].active or bclosed[0]) and not (sq[1].active or bclosed[1]) and (bid, ask) != atr_buf[1])
        if fresh: atr_buf[0] = C.atr0(i, ticks[:k + 1]); atr_buf[1] = (bid, ask)
        atr_log.append((T[i], k, side, atr_buf[0], fresh, atr[i]))
        return atr_buf[0]
    sub = C.base_min == 5 and os.environ.get("PF_SUBCHECK", "1") == "1"   # M5 base: the signal and sequence checks also run on the 3 later ticks of the bar (stand-ins for the M1 checks inside it)

    def norm(x):                                               # NormalizedLots (main:944-958)
        k = math.floor(abs(x) / vstep + 0.5); v = k * vstep
        if v < vmin - 1e-12: return 0.0
        return v if x >= 0 else -v
    def update_lock(s, quote=None):                            # UpdateLockTPSL (main:2778-2903)
        tot = 0.0; ent = 0.0
        for q in range(len(s.lv_l)):
            if s.lv_l[q] > 0: ent += s.lv_l[q] * s.lv_p[q]; tot += s.lv_l[q]
        if tot <= 0: return False
        ent /= tot; lf = 1.0
        if s.trades > 0 and flex < 1.0: lf = 1 - (1 - flex) * (s.trades / N) ** 2
        sg = 1 if s.side == BUY else -1
        s.lock = round(ent + sg * s.lp * lf, M.digits) if s.lp != 0 else (9e18 if s.side == BUY else -9e18)
        tp = round(ent + sg * s.tp_size, M.digits) if s.tp_size != 0 else None
        s.sl_level = round(ent - sg * s.sl_size, M.digits) if s.sl_size != 0 else None
        # Every position's TP and SL are rewritten to Level_TP / Level_SL by one PositionModify each (main:2886-2900). Item 3:
        # the broker refuses that request when either is on the wrong side of the market (stops level 0: a buy's TP >= bid and
        # SL <= bid, a sell's TP <= ask and SL >= ask; the tester journals "failed modify ... [Invalid stops]"), and the
        # positions keep their TP and SL until the EA's next UpdateLockTPSL: after an add, a harvest or an unwind (main:2330,
        # 2444, 2662, 2733); no tick re-sends it. quote = (t, bid, ask) of that event's check; None is a start, whose order
        # carries its own stops (OpenPosition), so nothing is modified there. B57 path only (tester_exact).
        if quote is not None and exact:
            qt, qb, qa = quote
            if modify_refused(s.side, tp, s.sl_level, qb, qa):
                if (tp, s.sl_level) != (s.tp, s.sl_b):
                    refused_mod.append((qt, s.side, s.start_t, tp, s.sl_level, s.tp, s.sl_b, qb, qa))
                return True
        s.tp = tp
        s.sl_b = s.sl_level                                     # every position's SL is rewritten to Level_SL (main:2886-2900)
        return True
    def standing(s): return sum(x for x in s.lv_l if x > 0)
    def close_lots(s, req, px, t):                             # closeLots (main:3004-3079)
        req = math.floor((req + vstep * 0.5) / vstep) * vstep
        guard = 64
        while req >= vmin - 1e-9 and guard > 0:
            guard -= 1; pick = -1
            for q in range(len(s.lv_l)):
                if s.lv_l[q] > 0 and abs(s.lv_l[q] - req) < vstep * 0.5: pick = q; break
            if pick < 0:
                best = 9e18
                for q in range(len(s.lv_l)):
                    v = s.lv_l[q]
                    if v > 0 and v - req >= 0 and v - req < best: best = v - req; pick = q
            if pick < 0:
                bv = 0.0
                for q in range(len(s.lv_l)):
                    if s.lv_l[q] > bv: bv = s.lv_l[q]; pick = q
            if pick < 0: break
            pv = s.lv_l[pick]; cut = math.floor((min(req, pv) + vstep * 0.5) / vstep) * vstep
            full = (pv - cut) < vmin + 1e-9
            if cut < vmin - 1e-9: full = True
            if full: cut = pv
            dpx = (px - s.lv_e[pick]) if s.side == BUY else (s.lv_e[pick] - px)
            s.realized += cut * dpx
            if swap is None:                                       # e44c2533's arithmetic (no swap: lv_s stays 0)
                s.lv_s[pick] = 0.0 if full else s.lv_s[pick] * (pv - cut) / pv
            else:
                # The closing deal, as the tester books it; the EA adds DEAL_PROFIT + DEAL_COMMISSION + DEAL_SWAP of every OUT
                # deal to the sequence's realized P/L (Ledger_Mode=0, main:1589-1605). Checked on T3's four 12-02 CumPartial
                # passes: a whole level books all the swap it carries (112 of 112), a partial close books the pro-rata share
                # rounded to the cent and the position keeps the rest (7 of 7), every deal's commission is the rate x lots
                # rounded to the cent (512 of 512), and each cut's price is the deal's (68 of 68).
                if commission is None:
                    raise ValueError("a close before the sequence ends needs the commission per lot (--commission-per-lot)")
                # Every amount goes to the cent by one rule, money_round (NormalizeDouble's half away from zero), never Python's
                # round(): its operands here are already whole cents plus float noise, so the two cannot differ, but one rule
                # keeps it that way (Claude-Mac, GOAT-EA#374 review 1/4).
                carried = s.lv_s[pick]
                share = money_round(carried) if full else money_round(carried * cut / pv)
                prof = money_round(conv_money(cut * dpx, cvp, cvl)); com = money_round(-commission * cut)   # DEAL_PROFIT, converted by its sign (item 1)
                s.realized_m = money_round(s.realized_m + prof + com + share)
                s.lv_s[pick] = 0.0 if full else money_round(carried - share)
            s.lv_l[pick] = 0.0 if full else pv - cut; req -= cut
            if swap is not None:                                   # the deal, and the sequence's money P/L just after it at its price as the tester books it (what the MLPS reads under Ledger_PositionJoin only: item 5)
                cut_log.append((t, s.side, s.start_t, pick, pv, cut, full, px, prof, com, share, s.realized_m, pl_units(s, px, px)))
    def end(s, t, why):
        s.active = False; exits.append((t, s.side, why, s.start_t, s.legs))
    def start(s, i, t, level, a):
        nonlocal legs
        if not b57_pip and not (a == a): return False          # SizesUnavailable (main:2610, b57:1667-1675): no ATR read yet, a skipped start; B57 mirror: a pip-only start reads no ATR (b57:10631-10642)
        if not b57_pip and a <= 0:
            if exact: raise ZeroAtrStartRefused(zero_atr_reason(t, s.side, atr_log[-1][1] if atr_log else 0))   # a valid zero: the EA starts on it, the mirror does not model that
            return False                                        # e44c2533's statement (a switch-off SET)
        g = size_of(g_v, a, point); gmin = size_of(gmin_v, a, point); gmax = size_of(gmax_v, a, point) if gmax_v != 999999.0 else 9e18
        dist = [0.0] + [grid_valid(p, q, g, gmin, gmax) for q in range(1, N)]   # BuildDistances steps (main:2455-2466)
        def plan_for(l0):
            ln = [norm(l0 * x) for x in raw]; cu = []; c_ = 0.0
            for x in ln: c_ = max(c_ + x, 0.0); cu.append(c_)
            loss = 0.0; mx = 0.0
            for q in range(1, N): loss += dist[q] * cvp * cu[q - 1]; mx = max(mx, loss)   # FindCumLoss (main:2551-2568); cvp: the start tick's SYMBOL_TRADE_TICK_VALUE (item 1)
            return ln, mx
        if mode_lots == 2:                                      # SolveStartLotsByRisk (main:1285-1331): the step-grid lot nearest the risk
            lnu, mxu = plan_for(1.0); est = risk / mxu if mxu > 0 else vmin
            k0 = int(round(est / vstep)); best = None
            for k in range(max(1, k0 - 6), k0 + 7):
                l0 = norm(k * vstep)
                if l0 <= 0: continue
                ln, mx = plan_for(l0); err = abs(mx - risk)
                if best is None or err < best[0]: best = (err, l0, ln)
            if best is None: l0 = vmin; ln, _ = plan_for(l0)
            else: l0, ln = best[1], best[2]
        else:
            l0 = norm(lots_in * (100.0 if mode_lots == 1 else 1.0)); ln, _ = plan_for(l0)
        if l0 <= 0: return False
        s.active = True; s.single = False; s.atr = a; s.g = g; s.lp = size_of(lp_v, a, point); s.tp_size = size_of(tp_v, a, point)
        s.sl_size = size_of(sl_v, a, point); s.tsl = size_of(tsl_v, a, point)
        s.lv_p = [level]; s.lv_l = [l0]; s.lv_e = [level]; s.lv_s = [0.0]; s.trades = 1; s.last = level; s.retrace = 0.0; s.retr_trig = False; s.realized = 0.0
        s.realized_m = 0.0; s.risk_u = l0; s.plan = (gmin, gmax, ln); s.start_t = t; s.legs = 1; s.sl_b = None; s.be_done = False
        update_lock(s); starts.append((t, s.side)); legs += 1; start_lots.append(l0)
        return True
    def start_single(s, i, t, price, a, spr):
        nonlocal legs, refused
        if not (a == a) or a <= 0: return False
        size_sl = p.f("Single_SL_ATR") * a
        if size_sl <= spr: refused += 1; return False            # main:9183-9188 (stops level taken as 0)
        size_tp = p.f("Single_TP_R") * size_sl if p.f("Single_TP_R") > 0 else (p.f("Single_TP_ATR") * a if p.f("Single_TP_ATR") > 0 else 0.0)
        sg = 1 if s.side == BUY else -1
        s.active = True; s.single = True; s.atr = a; s.entry = price; s.sl_b = price - sg * size_sl; s.tp = price + sg * size_tp if size_tp > 0 else None
        s.lock = 9e18 if s.side == BUY else -9e18; s.lv_p = [price]; s.lv_l = [1.0]; s.lv_e = [price]; s.lv_s = [0.0]; s.trades = 1; s.last = price; s.realized = 0.0
        s.realized_m = 0.0; s.risk_u = 1.0; s.start_t = t; s.legs = 1; s.be_done = False; s.retrace = 0.0; s.retr_trig = False; s.tsl = 0.0; s.plan = (0.0, 0.0, [1.0])
        starts.append((t, s.side)); legs += 1
        return True
    def add_level(s, i, t, level, px_close, quote):
        nonlocal legs
        lc = len(s.lv_p); l0 = s.risk_u
        if not (lc < 99 and s.trades < N):                       # main:2579, 2766-2774
            if close_max: end(s, t, "max levels")
            return
        st = standing(s)
        if lmode == 5:                                          # CalcNextLotsCumPartial (main:2391-2415)
            if st <= 0: lots = 0.0
            else:
                lvl = min(lc, N - 1); w2 = lvl / N; leff = (1 - w2) * p.f("Lots_Exponent") + w2 * p.f("Lots_Exponent") * p.f("Lots_Factor")
                lots = st * (leff - 1.0)
                if lots > 0 and lots_max_cum > 0:
                    rem = l0 * lots_max_cum - st
                    lots = 0.0 if rem <= 0 else min(lots, rem)
                if lots > 0 and lots_max > 0.01: lots = min(lots, lots_max * l0)
                lots = norm(lots)
        else:
            lots = norm(s.plan[2][min(lc, N - 1)])
        if lots < 0 and -lots >= vmin:                           # unwind (main:2646-2668)
            close_lots(s, -lots, px_close, t); s.trades += 1; s.lv_p.append(level); s.lv_l.append(0.0); s.lv_e.append(level); s.lv_s.append(0.0); s.last = level
            if not update_lock(s, quote): end(s, t, "unwound flat")
            return
        if abs(lots) < vmin: return                             # main:2682-2686 (a zero order opens nothing)
        if lots <= 0: return
        if lots > lots_max * l0 and lots_max > 0.01: lots = norm(lots_max * l0)   # main:2688
        prev = s.last
        s.trades += 1; s.lv_p.append(level); s.lv_l.append(lots); s.lv_e.append(level); s.lv_s.append(0.0); s.last = level; s.legs += 1; legs += 1
        if lmode == 5 and not s.retr_trig: s.retrace = prev      # main:2731
        update_lock(s, quote)
    def pl_units(s, bid, ask, booked=True):                     # the sequence's money P/L: realized + open (main:1941-1955)
        # booked=False: the open positions alone, what the MLPS reads under Ledger_Legacy (item 5; NOT_IMPLEMENTED's
        # "Commission and fees"); booked=True adds the closing deals' money, as the tester books it (the cut log's P/L after)
        px = bid if s.side == BUY else ask; sg = 1 if s.side == BUY else -1; sw = 0.0
        v = s.realized if (swap is None and booked) else 0.0    # with swap on, realized is the closing deals' money (realized_m)
        rm = s.realized_m if booked else 0.0
        if conv is not None:                                    # item 1: each level's POSITION_PROFIT converted by its own sign
            m_ = 0.0
            for q in range(len(s.lv_l)):
                if s.lv_l[q] > 0:
                    m_ += conv_money(s.lv_l[q] * sg * (px - s.lv_e[q]), cvp, cvl); sw += s.lv_s[q]
            return m_ + sw + rm
        for q in range(len(s.lv_l)):
            if s.lv_l[q] > 0: v += s.lv_l[q] * sg * (px - s.lv_e[q]); sw += s.lv_s[q]   # POSITION_PROFIT + POSITION_SWAP (main:1952)
        return v * cv + sw if swap is None else v * cv + sw + rm

    # Item 5 (B57 path): bid + spread x point is not always the double the tester quotes (1.12187 + 0.00002 = 1.1218899999999998,
    # one ulp under a 1.12189 stop: EURUSD's 11-05 15:52:40 stop went unseen); every ask is rounded to the symbol's digits, as
    # the tester's quotes and every stop, target and lock the EA sends are (NormalizeDouble).
    dg = M.digits
    for i in range(n):
        t = T[i]; spr = SP[i]; o = O[i]; c = Cc[i]
        d = t // D
        if d != cur_day:                                           # IsNewDay (main:7563-7569)
            if swap is not None and cur_day >= 0:                  # the server midnights since the last bar: charge every open level
                if conv is not None: cp0, cl0 = conv.at(i, 0, o, round(o + spr, dg) if exact else o + spr)   # item 1: this check's first quote converts the charge, by its sign
                for k_, mult in enumerate(swap_mults(cur_day, d, swap["r3"])):
                    if mult == 0: continue
                    for s in sq:
                        if not s.active: continue
                        rate = swap["buy"] if s.side == BUY else swap["sell"]; n_ = 0; tot = 0.0
                        if conv is not None:
                            rate = conv_money(conv.swap_pts[s.side] * conv.point, cp0, cl0)
                        for q in range(len(s.lv_l)):
                            if s.lv_l[q] > 0:
                                amt = money_round(s.lv_l[q] * rate * mult); s.lv_s[q] += amt; tot += amt; n_ += 1
                        if n_: swap_log.append(((cur_day + k_ + 1) * D, s.side, s.start_t, n_, round(tot, 2), mult))
            cur_day = d; stopout = False
        any_active = sq[0].active or sq[1].active
        runs = act[i] and allow_new and friok[i] and decok[i]      # SignalEntryTrigger runs on this check (main:8279, 8292)
        if not any_active and not (runs and (cb[i] or cs[i])):
            if runs:                                               # the trigger ran and read false: the episode ends (main:9088, 9138)
                armed[BUY] = True; armed[SELL] = True
            continue
        ticks = (o, L[i], Hh[i], c) if c >= o else (o, Hh[i], L[i], c)
        for k in range(4):
            bid = ticks[k]; ask = round(bid + spr, dg) if exact else bid + spr   # item 5: the tester's ask is a price of the symbol's digits
            if conv is not None: cvp, cvl = conv.at(i, k, bid, ask)   # item 1: this tick's conversion quotes
            # 1. broker stops and targets. Event order (B57 path; Claude-Mac goatai#2943 7375742815 ruling 2): the EA ends a sequence
            # the broker closed only in OnTradeTransaction (b57:7453-7463), which the tester runs after this tick's OnTick, so this
            # tick's trigger (OnTick b57:8422 -> SignalEntryTrigger 9220) still sees it Active and Traded. bclosed carries that to
            # step 4b's sequence path (and to GetSize, atr_for_start). GBPCAD 2026-10-26: a stop on 11:09's first tick, the
            # tester's next SELL start at 11:10.
            bclosed[0] = bclosed[1] = False
            for s in sq:
                if not s.active: continue
                if s.side == BUY:
                    if s.sl_b is not None and bid <= s.sl_b: end(s, t, "stop"); bclosed[BUY] = exact; continue
                    if s.tp is not None and bid >= s.tp: end(s, t, "tp"); bclosed[BUY] = exact; continue
                else:
                    if s.sl_b is not None and ask >= s.sl_b: end(s, t, "stop"); bclosed[SELL] = exact; continue
                    if s.tp is not None and ask <= s.tp: end(s, t, "tp"); bclosed[SELL] = exact; continue
            # 2. the per-second block: day end / Friday close (main:8110-8142)
            if k == 0 and not act[i] and mod[i] >= endm[i] and endm[i] > 0:
                if dayend_close or (fri_close and dow[i] == 5):
                    stopout = True
                    for s in sq:
                        if s.active: end(s, t, "session close")
            # 3. trailing from the lock (main:8205-8219, 2923-2997); a single's break-even
            for s in sq:
                if not s.active: continue
                if s.single:
                    if be_atr > 0 and not s.be_done:
                        if (s.side == BUY and bid - s.entry >= be_atr * s.atr) or (s.side == SELL and s.entry - ask >= be_atr * s.atr):
                            s.sl_b = s.entry; s.be_done = True
                    continue
                # Item 2 (B57 path): the EA sends the trailed stop and its legal clamp normalized to the symbol's digits
                # (trail_stop); e44c2533 kept them unrounded.
                if s.side == BUY:
                    if bid > s.lock and (not trail_pro or bid > s.lock + s.tsl):
                        new = trail_stop(BUY, bid, s.tsl, point, dg) if exact else min(bid - s.tsl, bid - point); step = max(0.0001 * bid, 5 * point)
                        if s.sl_b is None or (new > s.sl_b and new - s.sl_b >= step): s.sl_b = new
                else:
                    if ask < s.lock and (not trail_pro or ask < s.lock - s.tsl):
                        new = trail_stop(SELL, ask, s.tsl, point, dg) if exact else max(ask + s.tsl, ask + point); step = max(0.0001 * ask, 5 * point)
                        if s.sl_b is None or (new < s.sl_b and s.sl_b - new >= step): s.sl_b = new
            if k == 0:
                # 4a. a single's opposite-signal exit and time stop (main:10586-10666), in or out of session
                if single:
                    lg = cs[i] if rev else cb[i]; sh = cb[i] if rev else cs[i]
                    if exit_opp:
                        if sq[0].active and sh and not lg: end(sq[0], t, "opposite signal")
                        if sq[1].active and lg and not sh: end(sq[1], t, "opposite signal")
                pass
            if k == 0 or sub:
                # 4b. SignalEntryTrigger (main:8292, 9037-9140)
                if runs:
                    for sd in (BUY, SELL):
                        sig = cb[i] if sd == BUY else cs[i]
                        if not sig: armed[sd] = True; continue
                        pos = (1 - sd) if rev else sd                # Reverse_Seq opens the other side (main:9058, 9109)
                        s = sq[pos]; other = sq[1 - pos]
                        if single:
                            was = armed[sd]
                            if brk_latch_on and brk_day[i] > 0 and latch_brk[sd] == brk_day[i]: pass
                            elif orb_on and orb_day[i] > 0 and latch_orb[sd] == orb_day[i]: pass
                            elif not s.active and ((pos == BUY and buy_en) or (pos == SELL and sell_en)):
                                if flat_only and (sq[0].active or sq[1].active): pass
                                elif armed[sd] and (allow_opp or not other.active) and not stopout:
                                    price = ask if pos == BUY else bid
                                    if start_single(s, i, t, price, atr[i], spr):
                                        armed[sd] = False
                                        if ts_bars > 0: s.entry_bar = ts_idx[i]
                            if was and not armed[sd]:
                                if orb_on: latch_orb[sd] = orb_day[i]
                                if brk_day is not None and p.i("BRK_Mode") == 2: latch_brk[sd] = brk_day[i]
                        else:
                            # Event order (step 1): a side the broker closed on this tick is still Active and Traded for this tick's
                            # trigger, for its own side's test (!Seq.Active, b57:9220) and the opposite side's (Allow_Opposite_Seq ||
                            # !Seq_other.Traded); its next start is at the next check. A close on a later tick of the bar is
                            # unchanged: on an M1 base step 4b runs at the next check's first tick, after it.
                            busy = s.active or bclosed[pos]; obusy = other.active or bclosed[1 - pos]
                            en = (pos == BUY and buy_en) or (pos == SELL and sell_en)
                            if b57 and ((b57_bar[i] > 0 and b57_seq_bar[sd] == b57_bar[i]) or (brk_latch_on and brk_day[i] > 0 and latch_brk[sd] == brk_day[i])):
                                # B57 mirror: GoatBrkSeqSkip (b57:8746-8751, called at 9238 / 9291 before every side test): item 1, this
                                # trigger bar already started a sequence for this signal direction; item 2, PriorDay latch on this D
                                if not busy and en and (allow_opp or not obusy) and not stopout:
                                    b57_blocked[0 if (b57_bar[i] > 0 and b57_seq_bar[sd] == b57_bar[i]) else 1] += 1   # counted only where a start would have been tried
                            elif not s.active and en and (allow_opp or not other.active) and not stopout and (busy or (not allow_opp and obusy)):
                                held.append((t, k, pos))                     # only a broker close on this tick stops this start
                            elif not busy and en:
                                if (allow_opp or not obusy) and not stopout:
                                    if start(s, i, t, ask if pos == BUY else bid, atr_for_start(i, k, ticks, bid, ask, pos) if exact else atr[i]) and b57:
                                        # B57 mirror: GoatBrkSeqStarted (b57:8754-8763, called at 9262 / 9314): only a start that made a sequence
                                        # active marks the bar and, PriorDay, D (GoatBrkLatch, b57:8696-8699); its evidence line
                                        b57_seq_bar[sd] = b57_bar[i]
                                        if b57_mode == 2: latch_brk[sd] = brk_day[i]
                                        b57_log.append(dict(t=int(t), time=b57_ea_time(t), tick=k, signal=SIDE[sd].upper(), side=SIDE[pos].upper(),
                                                            mode="NBar" if b57_mode == 1 else "PriorDay", bar_t=int(b57_bar[i]), bar=b57_ea_time(b57_bar[i]),
                                                            close="%.*f" % (M.digits, b57_close[i]), level="%.*f" % (M.digits, b57_lvl[sd][i]),
                                                            day=(b57_ea_time(brk_day[i])[:10] if b57_mode == 2 else None), symbol=M.symbol,
                                                            price=float(ask if pos == BUY else bid)))
                                    elif b57: b57_refused[0] += 1                # a refused attempt records nothing; the bar stays eligible
            if k == 0:
                # 4c. a single's time stop, on each new bar of its timeframe, after the signal block (main:8308, 10617-10666)
                if single and ts_bars > 0:
                    for s in sq:
                        if s.active and s.start_t != t and ts_idx[i] - s.entry_bar >= ts_bars: end(s, t, "time stop")
            # 5. MLPS (main:8311-8312, 1985-2009): on the B57 path under Ledger_Legacy, the open positions alone (item 5,
            # mlps_counts_closes)
            if hard:
                for s in sq:
                    if s.active and not s.single and pl_units(s, bid, ask, mlps_booked) <= -risk: end(s, t, "MLPS")
            # 6. the sequence check: CumPartial retrace, then the grid add (main:8317-8392)
            if (k == 0 or sub) and not single:
                for s in sq:
                    if not s.active: continue
                    gmin, gmax = s.plan[0], s.plan[1]
                    if s.side == BUY:
                        if lmode == 5 and ppf > 0 and len(s.lv_p) >= 2 and s.retrace > 0 and ask >= s.retrace:
                            st = standing(s); cut = norm(st * ppf)
                            if cut > st: cut = norm(st)
                            if cut > 0:
                                close_lots(s, cut, bid, t)
                                if not update_lock(s, (t, bid, ask)): end(s, t, "retrace flat"); continue
                            s.retr_trig = True; nxt = [x for x in s.lv_p if x > s.retrace + point]; s.retrace = min(nxt) if nxt else 0.0
                        if ask < s.last - grid_valid(p, len(s.lv_p), s.g, gmin, gmax) and (not rsi_on or rsig[i] == BUY) and not stopout:
                            add_level(s, i, t, ask, bid, (t, bid, ask))
                    else:
                        if lmode == 5 and ppf > 0 and len(s.lv_p) >= 2 and s.retrace > 0 and bid <= s.retrace:
                            st = standing(s); cut = norm(st * ppf)
                            if cut > st: cut = norm(st)
                            if cut > 0:
                                close_lots(s, cut, ask, t)
                                if not update_lock(s, (t, bid, ask)): end(s, t, "retrace flat"); continue
                            s.retr_trig = True; nxt = [x for x in s.lv_p if x < s.retrace - point]; s.retrace = max(nxt) if nxt else 0.0
                        if bid > s.last + grid_valid(p, len(s.lv_p), s.g, gmin, gmax) and (not rsi_on or rsig[i] == SELL) and not stopout:
                            add_level(s, i, t, bid, ask, (t, bid, ask))
    out = dict(starts=starts, legs=legs, exits=exits, refused=refused, start_lots=start_lots, cv=cv, cv_by_symbol=cv_sym)
    if swap is not None: out["swap_log"] = swap_log          # (midnight, side, sequence start, levels charged, money, multiplier)
    if swap is not None: out["cut_log"] = cut_log            # (time, side, sequence start, level, lots before, cut, whole, price, profit, commission, swap, realized after, P/L after)
    if refused_mod: out["refused_modifies"] = refused_mod     # item 3: the TP/SL rewrites the broker refuses (kept only when one happened)
    if atr_log: out["start_atr"] = atr_log                    # item 4: the ATR each grid start attempt read
    if held: out["held_starts"] = held                        # event order: the starts a broker close on their tick held back (only when one did)
    if b57: out["b57"] = dict(log=b57_log, blocked_same_bar=b57_blocked[0], blocked_day_latch=b57_blocked[1], refused_attempts=b57_refused[0], pip_only_sizes=b57_pip)
    return out

# ---------------- funnel -------------------------------------------------------------------------------------------------
OWN_HINT = "named by the template's name/family"
def pick_primary(C, p, want=None):
    terms = C.terms
    if want and want in terms: return want
    for t in ("ORB", "BRK"):
        if t in terms: return t
    def rate(t): return float(C.aligned(t, BUY).mean() + C.aligned(t, SELL).mean())
    trig = [t for t in terms if t in ("RSI", "RSI2") or (t == "BB" and p.i("BB_Mode") in (2, 3))]
    pool = trig or terms
    return min(pool, key=rate) if pool else None

def episodes(mask):
    e = mask & ~np.r_[False, mask[:-1]]; return np.cumsum(e) * mask, int(e.sum())

def profile(M, set_path, t0, t1, primary=None, overrides=None, loo=True, keep_entries=False, swap=None, commission=None):
    """swap: None, or swap_model()'s dict (plus any receipt fields, copied to the result's "swap" record).
    commission: money per lot per side on each closing deal; with swap on it is required when the SET can close lots before
    its sequence ends (mid_sequence_closes), and those closes count in the realized P/L as the tester books them."""
    d, head = read_set(set_path); p = P(d, overrides); notes = []
    if b57_switch(p) and b57_init_refusal(p): raise B57InitRefused(b57_init_refusal(p))   # B57 mirror: OnInit refuses it, so it never runs
    if swap is not None and mid_sequence_closes(p):
        if commission is None: raise ValueError("this SET closes lots before its sequence ends: with swap on it needs the commission per lot")
        notes.append("closes before the sequence ends (%s) count in the realized P/L as the tester books them: the profit to the cent, "
                     "commission %g per lot per side, the level's swap (all of it on a whole level, else a pro-rata share to the cent)" % (
                         "CumPartial" if p.i("Mode_Lots_Prog") == 5 else "unwind", commission))
    C = Checks(M, p, t0, t1, notes)
    weeks = (t1 - t0) / (7.0 * D)
    if C.n == 0: return dict(set=os.path.basename(set_path), error="no bars in the window")
    span = (C.T[-1] - C.T[0]) / (7.0 * D)
    prim = pick_primary(C, p, primary)
    rows = []; res = dict(set=os.path.basename(set_path), symbol=M.symbol, window=[ts(t0), ts(t1)], weeks=round(weeks, 2), bars_span_weeks=round(span, 2),
                          base="M%d" % C.base_min, engine="single" if p.i("Engine_Mode") == 1 else "grid", primary=prim,
                          terms={t: term_desc(p, t) for t in enabled_terms(p)}, notes=notes,
                          sessions=dict(weekday="%02d:%02d-%02d:%02d" % (C.win_wd[0] // 60, C.win_wd[0] % 60, C.win_wd[1] // 60, C.win_wd[1] % 60),
                                        friday="%02d:%02d-%02d:%02d" % (C.win_fr[0] // 60, C.win_fr[0] % 60, C.win_fr[1] // 60, C.win_fr[1] % 60),
                                        Trade_Friday=p.b("Trade_Friday"), Action_Dayend=p.i("Action_Dayend"), Action_Friday=p.i("Action_Friday"),
                                        Allow_Opposite_Seq=p.b("Allow_Opposite_Seq"), Mode_Trade=p.i("Mode_Trade")))
    cb = count_bound(p)
    if cb: res["count_bound"] = cb      # the row's mark (Claude-Mac goatai#2943 7374516773); absent on every unflagged SET
    mt = p.i("Mode_Trade"); side_on = {BUY: mt in (0, 1), SELL: mt in (0, 2)}
    if p.b("Reverse_Seq"): side_on = {BUY: mt in (0, 2), SELL: mt in (0, 1)}
    comb = {BUY: C.comb(BUY), SELL: C.comb(SELL)}
    base_run = run_engine(C, p, comb[BUY], comb[SELL], swap=swap, commission=commission)
    if swap is not None:
        res["swap"] = dict({k: v for k, v in swap.items() if k not in ("buy", "sell", "r3")}, buy_per_lot_per_night=swap["buy"],
                           sell_per_lot_per_night=swap["sell"], rollover3days=swap["r3"], charges=len(base_run["swap_log"]))
        res["closes_before_end"] = dict(possible=mid_sequence_closes(p), commission_per_lot_per_side=commission, cuts=len(base_run["cut_log"]))
    # in-order funnel, in primary-signal EPISODES (a run of consecutive checks on which the primary reads one side)
    if prim:
        ep = {}; nprim = 0
        for sd in (BUY, SELL):
            ep[sd], k = episodes(C.aligned(prim, sd)); nprim += k
        def surv(maskfn):
            return sum(int(np.unique(ep[sd][maskfn(sd) & (ep[sd] > 0)]).size) for sd in (BUY, SELL))
        cur = {BUY: C.aligned(prim, BUY).copy(), SELL: C.aligned(prim, SELL).copy()}
        rows.append(dict(term="PRIMARY " + prim, detail=term_desc(p, prim), signals_in=None, signals_out=nprim)); last = nprim
        def step(name, detail, fn):
            nonlocal last
            for sd in (BUY, SELL): cur[sd] = cur[sd] & fn(sd)
            out = surv(lambda sd: cur[sd]); rows.append(dict(term=name, detail=detail, signals_in=last, signals_out=out)); last = out
        for t in C.terms:
            if t != prim: step(t, term_desc(p, t), lambda sd, t=t: C.aligned(t, sd))
        out = surv(lambda sd: cur[sd] & C.act_wd_all)
        rows.append(dict(term="Weekday hours", detail="Mon-Thu window %s applied to every day" % res["sessions"]["weekday"], signals_in=last, signals_out=out)); last = out
        step("Friday window", "Friday window %s in place of it on Fridays" % res["sessions"]["friday"], lambda sd: C.act)
        step("Trade_Friday", "no new start on a Friday" if not p.b("Trade_Friday") else "on (no effect)", lambda sd: C.fri_ok & C.dec_ok)
        step("Mode_Trade", {0: "long and short", 1: "long only", 2: "short only"}[mt], lambda sd: np.full(C.n, side_on[sd]))
        step("News / AI bias", "off in this SET" if (p.i("Mode_News") == 1 and p.i("Mode_Bias") == 1) else "ON, NOT MODELLED", lambda sd: np.ones(C.n, bool))
        st_ep = set()
        for (t, sd) in base_run["starts"]:
            sig_side = (1 - sd) if p.b("Reverse_Seq") else sd
            i = int(np.searchsorted(C.T, t)); st_ep.add((sig_side, int(ep[sig_side][i])))
        st_ep = {x for x in st_ep if x[1] > 0}
        eng = ("armed once per episode, side idle, %sORB/BRK latch%s" % ("flat-only, " if p.b("Single_Flat_Only") else "", "" )) if p.i("Engine_Mode") == 1 else \
              ("side idle%s; day-end/Friday close stop" % ("" if p.b("Allow_Opposite_Seq") else ", other side not in a trade (Allow_Opposite_Seq=false)"))
        if b57_seq_on(p): eng += "; B57: one start per signal direction per trigger bar%s" % (", one per D (BRK_Once_Per_Level)" if (p.i("BRK_Mode") == 2 and p.b("BRK_Once_Per_Level")) else "")
        rows.append(dict(term="Engine rules", detail=eng, signals_in=last, signals_out=len(st_ep)))
        res["primary_episodes"] = nprim; res["episodes_with_entry"] = len(st_ep)
        res["share_of_primary_becoming_entries"] = round(len(st_ep) / nprim, 5) if nprim else None
    res["funnel"] = rows
    starts = base_run["starts"]; nst = len(starts)
    blocks = collections.Counter(int((t - t0) // (28 * D)) for t, _ in starts); nb = max(int(weeks // 4), 1)
    per_block = [blocks.get(k, 0) for k in range(nb)]
    why = collections.Counter(e[2] for e in base_run["exits"])
    res["entries"] = dict(counted="sequence starts" if p.i("Engine_Mode") == 0 else "single entries", starts=nst, legs_est=base_run["legs"],
                          starts_per_13w=round(nst * 13 / weeks, 1), starts_per_4w=round(nst * 4 / weeks, 1),
                          legs_per_13w=round(base_run["legs"] * 13 / weeks, 1), legs_per_4w=round(base_run["legs"] * 4 / weeks, 1),
                          starts_by_4w_block=per_block, min_4w_block=min(per_block), median_4w_block=float(np.median(per_block)),
                          exits=dict(why), refused_stop_inside_spread=base_run["refused"],
                          start_lot_median=(float(np.median(base_run["start_lots"])) if base_run["start_lots"] else None), contract_value=base_run["cv"])
    M.cv_by_symbol = base_run["cv_by_symbol"]                 # for main()'s contract-value record only: res stays e44c2533's on switch-off SETs
    if keep_entries: res["_starts"] = starts; res["_exits"] = base_run["exits"]
    if keep_entries and swap is not None: res["_swap_log"] = base_run["swap_log"]; res["_cut_log"] = base_run["cut_log"]
    if keep_entries and base_run.get("held_starts"): res["_held_starts"] = base_run["held_starts"]
    if "b57" in base_run:                                     # B57 mirror: present only on a switch-on SET
        g = base_run["b57"]
        res["b57_start_path"] = dict(on=True, ea=B57_EA, evidence_starts=len(g["log"]), blocked_same_bar=g["blocked_same_bar"],
                                     blocked_day_latch=g["blocked_day_latch"], refused_attempts=g["refused_attempts"], pip_only_sizes=g["pip_only_sizes"],
                                     once_per_level=(p.b("BRK_Once_Per_Level") if p.i("BRK_Mode") == 2 else None), loo_refused={})
        if base_run.get("held_starts"): res["b57_start_path"]["held_by_broker_close"] = len(base_run["held_starts"])   # event order (only when one was)
        if keep_entries: res["_b57_starts"] = g["log"]
    if loo:
        variants = collections.OrderedDict()
        for t in enabled_terms(p):
            if t == "MACD": continue
            variants[t + " off"] = {MODE_KEY[t]: 0}
        if not p.b("Trade_Friday") or p.i("Active_Time_Friday") != 7:
            variants["Friday rules off (Trade_Friday=true, Friday window = weekday)"] = dict(Trade_Friday="true", Active_Time_Friday=7)
        if p.i("Active_Time_Weekday") != 6: variants["Session = all three (01:30-22:30)"] = dict(Active_Time_Weekday=6)
        if not p.b("Allow_Opposite_Seq"): variants["Allow_Opposite_Seq=true"] = dict(Allow_Opposite_Seq="true")
        if p.b("Single_Flat_Only"): variants["Single_Flat_Only off"] = dict(Single_Flat_Only="false")
        out = collections.OrderedDict()
        for name, ov in variants.items():
            o2 = dict(overrides or {}); o2.update(ov); p2 = P(d, o2)
            if b57_switch(p2) and b57_init_refusal(p2):           # B57 mirror: e.g. "BRK off" with the switch on is refused at OnInit (b57:5153)
                res["b57_start_path"]["loo_refused"][name] = b57_init_refusal(p2); continue
            C2 = Checks(M, p2, t0, t1, [])
            r2 = run_engine(C2, p2, C2.comb(BUY), C2.comb(SELL), swap=swap, commission=commission)
            out[name] = dict(starts=len(r2["starts"]), legs_est=r2["legs"], starts_per_13w=round(len(r2["starts"]) * 13 / weeks, 1),
                             legs_per_13w=round(r2["legs"] * 13 / weeks, 1), delta_starts=len(r2["starts"]) - nst)
        res["one_term_off"] = out
        cand = {k: v for k, v in out.items() if not (prim and k == prim + " off")}
        if cand:
            k = max(cand, key=lambda x: cand[x]["starts"]); res["biggest_remover"] = dict(term=k, **cand[k])
        if rows:
            drops = [(r["signals_in"] - r["signals_out"], r["term"]) for r in rows if r["signals_in"] is not None]
            if drops: dmax = max(drops); res["biggest_in_order_drop"] = dict(term=dmax[1], removed=dmax[0])
    return res

# ---------------- real deals (validation) --------------------------------------------------------------------------------
def deal_starts(deals):
    """Tester deals -> sequence starts (an 'in' deal on a side holding no volume) and every 'in' deal."""
    vol = {BUY: 0.0, SELL: 0.0}; st = []; ins = []
    for d in deals:
        if d.get("type") not in ("buy", "sell"): continue
        t = parse_date(d["time"]); v = float(d["volume"] or 0)
        if d["direction"] == "in":
            sd = BUY if d["type"] == "buy" else SELL
            if vol[sd] < 1e-9: st.append((t, sd))
            vol[sd] += v; ins.append((t, sd))
        elif d["direction"] == "out":
            sd = SELL if d["type"] == "buy" else BUY
            vol[sd] = max(0.0, vol[sd] - v)
    return st, ins
def match(sim, real, tol):
    used = [False] * len(real); m = 0
    for (t, sd) in sim:
        for k, (rt, rs) in enumerate(real):
            if not used[k] and rs == sd and abs(rt - t) <= tol: used[k] = True; m += 1; break
    return m

def text_report(r):
    L = []
    L.append("%s on %s  %s..%s (%.1f weeks, base %s, %s engine)" % (r["set"], r["symbol"], r["window"][0], r["window"][1], r["weeks"], r["base"], r["engine"]))
    for n_ in r["notes"]: L.append("  NOTE: " + n_)
    if "contract_value" in r: L.append("  contract value %s per 1.0 of price per lot: %s" % (r["contract_value"]["value"], r["contract_value"]["source"]))
    if (r.get("closes_before_end") or {}).get("possible"):
        cb = r["closes_before_end"]
        L.append("  closes before the sequence ends: %d, booked into the realized P/L with commission %s per lot per side" % (cb["cuts"], cb["commission_per_lot_per_side"]))
    L.append("  %-16s %-58s %9s %9s" % ("term", "detail", "in", "out"))
    for row in r["funnel"]:
        L.append("  %-16s %-58s %9s %9d" % (row["term"], row["detail"][:58], "" if row["signals_in"] is None else row["signals_in"], row["signals_out"]))
    e = r["entries"]
    L.append("  entries (%s): %d = %.1f per 13 weeks, %.1f per 4 weeks; legs (est.) %d = %.1f per 13 weeks, %.1f per 4 weeks; 4-week blocks min %d median %g" % (
        e["counted"], e["starts"], e["starts_per_13w"], e["starts_per_4w"], e["legs_est"], e["legs_per_13w"], e["legs_per_4w"], e["min_4w_block"], e["median_4w_block"]))
    for k, v in r.get("one_term_off", {}).items():
        L.append("  one switch off: %-62s starts %5d (%+d)  per 13w %.1f  legs/13w %.1f" % (k, v["starts"], v["delta_starts"], v["starts_per_13w"], v["legs_per_13w"]))
    if "b57_start_path" in r:                                 # B57 mirror
        g = r["b57_start_path"]
        L.append("  B57 start path: %d evidence starts; blocked by the bar key %d, by the PriorDay latch %d; refused attempts %d; pip-only sizes %s" % (
            g["evidence_starts"], g["blocked_same_bar"], g["blocked_day_latch"], g["refused_attempts"], g["pip_only_sizes"]))
        if g.get("held_by_broker_close"):
            L.append("  B57 start path: %d start(s) held to the next check by a broker close on their tick (event order)" % g["held_by_broker_close"])
        for k, v in g["loo_refused"].items(): L.append("  one switch off: %-62s REFUSED at OnInit: %s" % (k, v))
    return "\n".join(L)

def main():
    ap = argparse.ArgumentParser(description="GOAT signal-funnel profiler (offline, read-only)")
    ap.add_argument("--set", required=True); ap.add_argument("--symbol", required=True)
    ap.add_argument("--bars", action="append", required=True, help="folder with <SYM>.csv (UTC M5) or <SYM>.npy (server-time M5); repeatable")
    ap.add_argument("--m1", default=None, help="optional .npz with M1 bars (key B_m1 / m1) in server time")
    ap.add_argument("--from", dest="t0", required=True); ap.add_argument("--to", dest="t1", required=True)
    ap.add_argument("--primary", default=None); ap.add_argument("--json", action="store_true"); ap.add_argument("--no-variants", action="store_true")
    ap.add_argument("--contract-value", type=float, default=None,
                    help="account money per 1.0 of price per lot. With --swap-receipt the value is the receipt's trade_tick_value / "
                         "trade_tick_size and this flag must equal it (else refused, exit 5); without a receipt it replaces the "
                         "by-symbol assumption")
    ap.add_argument("--b57-starts-out", default=None, help="B57 mirror: write the start-evidence records of a BRK_Start_Seq SET to this JSON file (create-only)")
    sw = ap.add_mutually_exclusive_group(required=True)      # swap is never left out silently: a receipt, or --no-swap said out loud
    sw.add_argument("--swap-receipt", default=None, help="receipt of the symbol's live swap spec on the terminal that ran the passes (read_symbol_swap_receipt.py); the MLPS P/L counts swap from it")
    sw.add_argument("--no-swap", action="store_true", help="no swap in the MLPS P/L (the mirror before 12-02); recorded in the output")
    ap.add_argument("--swap-check", default=None, help="a fresh receipt of the live spec: the run is refused unless its spec equals --swap-receipt's (broker swap drifts)")
    ap.add_argument("--profit-conversion", choices=PROFIT_CONVERSIONS, default=None,
                    help="the mirror fix, item 1 (Claude-Mac goatai#2943; GOAT-EA#378 reworked): price a profit currency other than the "
                         "account's at each moment's conversion quote, as the terminal does (" + CONVERSION_RULE + "). Needs "
                         "--swap-receipt; a symbol whose base is not the account currency also needs --conversion-symbol with its bars "
                         "in the same --bars / --m1 folders. With --swap-check the tick value may differ (recorded); every other "
                         "field must still equal. Recorded in the output; without it a foreign profit currency is refused (exit 4). "
                         "A conversion that cannot be set up is refused (exit 7)")
    ap.add_argument("--conversion-symbol", default=None,
                    help="with --profit-conversion: the symbol that quotes the profit currency against the account currency (USDJPY "
                         "for GBPJPY, GBPUSD for EURGBP); not needed when the account currency is the symbol's base (USDCAD)")
    ap.add_argument("--commission-per-lot", type=float, default=None,
                    help="the account's commission in money per lot per side, charged on every deal and rounded to the cent (the "
                         "12-02 T3 passes: WS30 0.35). With --swap-receipt it is required for a SET that closes lots before its "
                         "sequence ends (CumPartial, or an unwind): those closing deals count in the realized P/L (else refused, exit 6)")
    a = ap.parse_args()
    if a.swap_check and not a.swap_receipt: ap.error("--swap-check needs --swap-receipt")
    if a.commission_per_lot is not None and not (a.commission_per_lot >= 0 and math.isfinite(a.commission_per_lot)):
        ap.error("--commission-per-lot must be a finite amount >= 0")
    if a.commission_per_lot is not None and a.no_swap:
        ap.error("--commission-per-lot needs --swap-receipt (with --no-swap the mirror is e44c2533's arithmetic: a cut counts its price move only)")
    if a.profit_conversion and not a.swap_receipt:
        ap.error("--profit-conversion needs --swap-receipt (the currencies, the contract and the swap points come from it)")
    if a.conversion_symbol and not a.profit_conversion:
        ap.error("--conversion-symbol needs --profit-conversion")
    swap = None; cv_rec = None; conv_rec = None
    if a.swap_receipt:
        try:
            pinned = load_swap_receipt(a.swap_receipt, a.symbol); check = "not checked (no --swap-check)"
            foreign = pinned[0]["currency_profit"] != pinned[0]["account_currency"]
            if a.profit_conversion:
                sp_ = pinned[0]
                conv_rec = dict(mode=a.profit_conversion, currency_profit=sp_["currency_profit"], account_currency=sp_["account_currency"],
                                needed=foreign, receipt=os.path.basename(a.swap_receipt), trade_tick_value_at_read=sp_["trade_tick_value"])
            if a.swap_check:
                moved = swap_check(pinned, load_swap_receipt(a.swap_check, a.symbol), a.symbol,
                                   moving=("trade_tick_value",) if (a.profit_conversion and foreign) else ())
                check = "the live spec in %s (file sha256 %s) equals the receipt's" % (os.path.basename(a.swap_check), hashlib.sha256(open(a.swap_check, "rb").read()).hexdigest())
                if moved:
                    k_, v0, v1 = moved[0]
                    check += " except %s %r -> %r (%+.4f%%), allowed by --profit-conversion %s (each moment is priced at its own quote)" % (
                        k_, v0, v1, 100.0 * (float(v1) / float(v0) - 1.0), a.profit_conversion)
                    conv_rec["trade_tick_value_at_check"] = v1
            cv_rec = spec_contract_value(pinned[0]); swap = swap_model(pinned[0], conversion=a.profit_conversion)   # the value first: swap_model divides by the tick size
        except SwapSpecRefused as e:
            print("REFUSED (swap spec): %s" % e); return 4
        swap.update(receipt=os.path.basename(a.swap_receipt), receipt_sha256=hashlib.sha256(open(a.swap_receipt, "rb").read()).hexdigest(),
                    spec_sha256=pinned[1], check=check, checked=bool(a.swap_check))
        # Contract value from the receipt (Claude-Mac goatai#2943 7355479285): the money the MLPS P/L compares with Risk depends on
        # it, so with a receipt the spec's value is used and a --contract-value that differs from it is refused, never chosen.
        if a.contract_value is not None and not math.isclose(a.contract_value, cv_rec, rel_tol=1e-12, abs_tol=0.0):
            print("REFUSED (contract value): --contract-value %r differs from the receipt's trade_tick_value / trade_tick_size = %r" % (a.contract_value, cv_rec))
            return 5
        # Closes before the sequence ends book money into the realized P/L (Claude-Mac goatai#2943 7355479285 item 4): with swap
        # on, such a SET needs the commission; it is never taken as 0 silently.
        if a.commission_per_lot is None and mid_sequence_closes(P(read_set(a.set)[0], None)):
            print("REFUSED (commission): this SET closes lots before its sequence ends (Mode_Lots_Prog=5 or an unwind), so the closing "
                  "deals' commission counts in the MLPS P/L: give --commission-per-lot (money per lot per side)")
            return 6
    m5, point, src = load_m5(a.bars, a.symbol); m1 = load_m1(a.m1, a.symbol)
    M = Market(a.symbol, m5, point, m1)
    if cv_rec is not None: M.cv = cv_rec
    elif a.contract_value: M.cv = a.contract_value
    if conv_rec is not None and conv_rec["needed"]:            # item 1: the conversion, on the run's own base (M1 when --m1 has the symbol)
        try:
            pc = ProfitConversion(pinned[0], a.symbol, a.conversion_symbol); csrc = []   # the currencies first, before any bars are read
            if not pc.own:
                cs = pc.conv_symbol; c5, cpt, csrc = load_m5(a.bars, cs); c1 = None
                if m1 is not None:                             # the run is on M1 when --m1 covers its window: the conversion's M1 too
                    c1 = load_m1_named(a.m1, cs)
                    if c1 is None: raise SwapSpecRefused("conversion symbol %s has no M1 bars in %s, which has %s's" % (cs, a.m1, a.symbol))
                    csrc = csrc + [a.m1]
                pc.attach(c5, cpt, c1)
            M.conv = pc
        except (SwapSpecRefused, FileNotFoundError) as e:
            print("REFUSED (profit conversion): %s" % e); return 7
        conv_rec.update(conversion_symbol=M.conv.conv_symbol, own_quotes=M.conv.own, inverse=M.conv.inverse, rule=CONVERSION_RULE,
                        conversion_bar_sources=csrc)
    com = a.commission_per_lot if swap is not None else None
    try:
        r = profile(M, a.set, parse_date(a.t0), parse_date(a.t1), primary=a.primary, loo=not a.no_variants, keep_entries=bool(a.b57_starts_out), swap=swap,
                    commission=com)
    except B57InitRefused as e:                               # B57 mirror: the EA refuses the SET at OnInit
        print("REFUSED (OnInit): %s" % e); return 2
    except SwapSpecRefused as e:                              # item 1: the conversion symbol has no bar at the window's first check
        print("REFUSED (profit conversion): %s" % e); return 7
    except ZeroAtrStartRefused as e:                          # a valid zero ATR at a B57 grid start: not modelled, the start named
        print("REFUSED (zero ATR start): %s" % e); return 8
    if conv_rec is not None and getattr(M, "conv", None) is not None: conv_rec["aligned"] = getattr(M.conv, "bound", None)
    if swap is None: r["swap"] = dict(off=True, why="--no-swap", checked=False)
    if com is not None: r["commission"] = dict(per_lot_per_side=com, source="--commission-per-lot")
    e_ = r.get("entries") or {}; by_sym = getattr(M, "cv_by_symbol", None)
    r["contract_value"] = dict(value=e_.get("contract_value"), by_symbol=by_sym,
                               source=("the receipt's spec, trade_tick_value / trade_tick_size (%s)" % os.path.basename(a.swap_receipt)) if cv_rec is not None
                                      else ("--contract-value" if a.contract_value else "by symbol (an assumption: contract_value())"))
    if cv_rec is not None and by_sym is not None and not math.isclose(cv_rec, by_sym, rel_tol=1e-9):
        r.setdefault("notes", []).append("contract value: the receipt's %g replaces the by-symbol assumption %g" % (cv_rec, by_sym))
    if conv_rec is not None:                                  # only with the flag, so every run without it is byte-identical
        r["profit_conversion"] = conv_rec
        r.setdefault("notes", []).append(("profit conversion per-time: %s profit priced at each moment's %s quote (the contract value above is the receipt's, "
                                          "not used for money)" % (conv_rec["currency_profit"], conv_rec["conversion_symbol"])) if conv_rec["needed"]
                                         else "profit conversion per-time: not needed, the profit currency is the account currency")
    r.pop("_swap_log", None); cuts = r.pop("_cut_log", None); held = r.pop("_held_starts", None)
    r["bar_sources"] = src; r["not_implemented"] = NOT_IMPLEMENTED
    if "b57_start_path" in r: r["b57_mirror"] = B57_MIRROR
    if a.b57_starts_out:
        recs = r.pop("_b57_starts", None); r.pop("_starts", None); r.pop("_exits", None)
        if recs is None: print("no B57 start path on this SET (BRK_Start_Seq is off)"); return 3
        out_ = dict(set=r["set"], symbol=r["symbol"], window=r["window"], base=r["base"], ea=B57_EA, swap=r["swap"],
                    contract_value=r["contract_value"], commission=r.get("commission"), starts=recs,
                    cuts=[dict(time=ts(c[0]), side=SIDE[c[1]], seq_start=ts(c[2]), level=c[3], lots_before=round(c[4], 2), cut=round(c[5], 2),
                               whole=bool(c[6]), price=c[7], profit=c[8], commission=c[9], swap=c[10], realized_after=c[11],
                               pl_after=round(c[12], 2))
                          for c in (cuts or [])])
        if conv_rec is not None: out_["profit_conversion"] = conv_rec   # last, and only with the flag (byte-identical otherwise)
        if held: out_["held_starts"] = [dict(time=b57_ea_time(h[0]), tick=h[1], side=SIDE[h[2]].upper()) for h in held]   # event order, in the starts' (EA's) time format; only when one was
        with open(a.b57_starts_out, "xb") as fh:
            fh.write(json.dumps(out_, indent=1).encode("utf-8"))
    print(json.dumps(r, indent=1) if a.json else text_report(r))
    return 0

if __name__ == "__main__":
    sys.exit(main())
