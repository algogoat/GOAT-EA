"""Regression 3 harness of the B57 mirror (O14: "it matches the native starts of first-EX5 check 3"). Offline, read-only.

Compares the mirror's start list (profiler_b57.py --b57-starts-out) with the EA's evidence lines in a tester journal:
    GOAT signals: BRK sequence start signal=<BUY|SELL> side=<BUY|SELL> mode=<NBar|PriorDay> bar=<yyyy.mm.dd hh:mi> close=<x> level=<x> symbol=<S>
(GoatBrkSeqStarted, GOAT V1.49.mq5:8760-8762 on GOAT-EA claude-pc/b57-line 2c47895d7).

    python -I -B check3_harness.py --mirror <starts.json> --journal <agent or terminal log> [--pass N] [--symbol S]
                                   [--from yyyy.mm.dd] [--to yyyy.mm.dd] [--tolerance-minutes 0] [--keys-only] [--out report.json]
                                   [--unchecked-swap-ok "<reason>"]
Exit 0 = PASS, 1 = FAIL, 2 = cannot judge (no pass found, several passes and no --pass, or a symbol/window mismatch),
3 = REFUSED: the mirror file's swap record is unchecked (see below).

The swap record (Claude-Mac goatai#2943 7355479285: "The check must be enforced, not optional"). The mirror's MLPS P/L counts
swap from a receipt of the live spec, and broker swap drifts, so a starts file is judged only when its record says the receipt
was checked against a fresh read (profiler_b57.py --swap-receipt with --swap-check: "checked": true). A file with no swap
record, with swap off (--no-swap) or with an unchecked receipt is REFUSED, unless --unchecked-swap-ok "<reason>" is given;
then it is judged and the verdict line names the flag, the record and the reason.

Journal format (MetaTester agent log, UTF-16 LE with BOM, or UTF-8): "<code>\\t0\\t<local time>\\t<source>\\t<message>", the EA's
lines with source "GOAT V1.49 (<SYM>,<TF>)" and message "<server yyyy.mm.dd hh:mm:ss>   <text>". A pass starts at the Tester line
"<SYM>,<TF>: testing of <ex5> from <date> to <date> started ..." and ends at "final balance". Several passes in one log are
told apart by those lines; --pass picks one (1-based, in file order).

The verdict (all at tolerance 0):
  1. MATCH: the mirror's starts and the EA's evidence lines are the same set of (check minute, signal, side, trigger bar);
     unless --keys-only, the printed close and level must also be equal (both are printed with the symbol's digits).
  2. The EA's own check-3 expectations (spec docs/b55/BREAKOUT_SEQUENCE_SPEC.md 6.4 check 3), read from the journal alone:
     a. each evidence line has, in the same server second, a "<Buy|Sell> Sequence Started @" and a "<Buy|Sell> Lvl 01: ... Filled"
        line on the side it names;
     b. no "Lvl 01 ... Filled" without an evidence line in the same second on that side;
     c. no evidence line in the same second as a "Lvl 02"+ fill on its side;
     d. at most one start per signal direction per trigger bar; PriorDay with --once-per-day: at most one per signal direction per
        D, D taken as the last Mon-Fri calendar day before the trigger bar's server date (a calendar reading of GoatBrkPriorDayAt);
     e. every "Sequence Ended (<reason>)" reason is listed (reported, never judged here: the list of existing reasons is the EA's).
--tolerance-minutes N > 0 also pairs starts with the same signal, side and bar within N minutes; the verdict is then at best
PASS_WITH_TOLERANCE, never PASS."""
import os, sys, re, json, argparse, collections
from datetime import datetime, timedelta
sys.dont_write_bytecode = True

EVID = re.compile(r"GOAT signals: BRK sequence start signal=(BUY|SELL) side=(BUY|SELL) mode=(NBar|PriorDay) bar=(\d{4}\.\d\d\.\d\d \d\d:\d\d) "
                  r"close=(\S+) level=(\S+) symbol=(\S+)")
STARTED = re.compile(r"\b(Buy|Sell) Sequence Started @ (\S+)")
LVL = re.compile(r"\b(Buy|Sell) Lvl (\d+): Price=(\S+) Lots=(\S+) Filled")
ENDED = re.compile(r"\b(Buy|Sell) Sequence Ended \(([^)]*)\)")
PASS_START = re.compile(r"^(\S+?),(\w+): testing of (.+?) from (\d{4}\.\d\d\.\d\d \d\d:\d\d) to (\d{4}\.\d\d\.\d\d \d\d:\d\d) started")
SRV = re.compile(r"^(\d{4}\.\d\d\.\d\d \d\d:\d\d:\d\d)\s+(.*)$")
EA_SRC = re.compile(r"^(.+) \(([^,()]+),(\w+)\)$")

def read_text(path):
    b = open(path, "rb").read()
    if b[:2] == b"\xff\xfe": return b[2:].decode("utf-16-le", errors="replace")
    if b[:3] == b"\xef\xbb\xbf": return b[3:].decode("utf-8", errors="replace")
    if len(b) > 1 and b[1:2] == b"\x00": return b.decode("utf-16-le", errors="replace")
    return b.decode("utf-8", errors="replace")

def parse_journal(path):
    """-> list of passes: dict(symbol, tf, ex5, from, to, build, lines=[(server 'yyyy.mm.dd hh:mm:ss', text)], ended)."""
    passes = []; cur = None; pre = []
    for ln in read_text(path).splitlines():
        parts = ln.split("\t")
        if len(parts) < 5: continue
        src, msg = parts[3], "\t".join(parts[4:])
        if src == "Tester":
            m = PASS_START.match(msg)
            if m:
                cur = dict(symbol=m.group(1), tf=m.group(2), ex5=m.group(3), **{"from": m.group(4), "to": m.group(5)}, build=None, lines=[], ended=False)
                passes.append(cur); continue
            if msg.startswith("final balance") and cur is not None: cur["ended"] = True; continue
        if EA_SRC.match(src):
            m = SRV.match(msg)
            if not m: continue
            row = (m.group(1), m.group(2))
            if cur is None: pre.append(row); continue
            if "GOAT_BUILD_ID=" in row[1] and cur["build"] is None: cur["build"] = row[1].split("GOAT_BUILD_ID=")[1].split()[0]
            cur["lines"].append(row)
    if not passes and pre:                                  # a terminal (non-agent) log or an excerpt: one pass, no header
        passes.append(dict(symbol=None, tf=None, ex5=None, **{"from": None, "to": None}, build=None, lines=pre, ended=None))
    return passes

def ea_events(lines):
    ev = []; started = collections.defaultdict(list); fills = collections.defaultdict(list); ended = collections.Counter()
    for (t, text) in lines:
        m = EVID.search(text)
        if m:
            ev.append(dict(time=t[:16], second=t, signal=m.group(1), side=m.group(2), mode=m.group(3), bar=m.group(4), close=m.group(5),
                           level=m.group(6), symbol=m.group(7))); continue
        m = STARTED.search(text)
        if m: started[(t, m.group(1).upper())].append(m.group(2)); continue
        m = LVL.search(text)
        if m: fills[(t, m.group(1).upper())].append(int(m.group(2))); continue
        m = ENDED.search(text)
        if m: ended[m.group(2)] += 1
    return ev, started, fills, ended

def prior_weekday(date_s):                                   # calendar reading of D: the last Mon-Fri day before the bar's date
    d = datetime.strptime(date_s, "%Y.%m.%d") - timedelta(days=1)
    while d.weekday() >= 5: d -= timedelta(days=1)
    return d.strftime("%Y.%m.%d")

def internal_checks(ev, started, fills, once_per_day):
    out = dict(a_missing_companion=[], b_fill_without_evidence=[], c_beside_an_add=[], d_twice_per_bar=[], d_twice_per_day=[])
    ev_keys = collections.Counter((e["second"], e["side"]) for e in ev)
    for e in ev:
        k = (e["second"], e["side"])
        if not started.get(k) or 1 not in fills.get(k, []): out["a_missing_companion"].append(e)
        if any(x >= 2 for x in fills.get(k, [])): out["c_beside_an_add"].append(e)
    for (t, side), lv in sorted(fills.items()):
        if 1 in lv and ev_keys[(t, side)] == 0: out["b_fill_without_evidence"].append(dict(second=t, side=side))
    per_bar = collections.Counter((e["signal"], e["bar"]) for e in ev)
    out["d_twice_per_bar"] = [dict(signal=s, bar=b, n=n) for (s, b), n in sorted(per_bar.items()) if n > 1]
    if once_per_day:
        per_day = collections.Counter((e["signal"], prior_weekday(e["bar"][:10])) for e in ev if e["mode"] == "PriorDay")
        out["d_twice_per_day"] = [dict(signal=s, day=d, n=n) for (s, d), n in sorted(per_day.items()) if n > 1]
    return out

def to_min(s): return datetime.strptime(s, "%Y.%m.%d %H:%M")

def compare(mirror, ea, tol, keys_only):
    key = lambda x: (x["time"], x["signal"], x["side"], x["bar"])
    mm = collections.Counter(key(x) for x in mirror); ee = collections.Counter(key(x) for x in ea)
    both = mm & ee; m_only = mm - ee; e_only = ee - mm
    first = lambda xs: {key(x): x for x in reversed(xs)}
    fm = first(mirror); fe = first(ea)
    price_diff = [dict(key=list(k), mirror=dict(close=fm[k]["close"], level=fm[k]["level"]), ea=dict(close=fe[k]["close"], level=fe[k]["level"]))
                  for k in sorted(both) if (fm[k]["close"], fm[k]["level"]) != (fe[k]["close"], fe[k]["level"])]
    near = []
    if tol > 0:
        mo = list(m_only.elements()); eo = list(e_only.elements()); used = [False] * len(eo)
        for k in mo:
            for j, q in enumerate(eo):
                if not used[j] and q[1:] == k[1:] and abs((to_min(q[0]) - to_min(k[0])).total_seconds()) <= 60 * tol:
                    used[j] = True; near.append(dict(mirror=list(k), ea=list(q))); break
    ok_keys = not m_only and not e_only
    return dict(mirror_starts=len(mirror), ea_starts=len(ea), matched=sum(both.values()),
                mirror_only=[list(k) for k in sorted(m_only.elements())], ea_only=[list(k) for k in sorted(e_only.elements())],
                close_or_level_differ=price_diff, near_within_tolerance=near,
                match=(ok_keys and (keys_only or not price_diff)),
                match_with_tolerance=(len(near) == sum(m_only.values()) == sum(e_only.values()) and (keys_only or not price_diff)))

CHECKED_TEXT = "the live spec in "      # profiler_b57.py's check text when --swap-check passed (files written before "checked" existed)
def swap_record_problem(sw):
    """None when the mirror file's swap record says the receipt was checked against a fresh read of the live spec; else why not."""
    if not isinstance(sw, dict): return "no swap record (a mirror file from before the swap fix)"
    if sw.get("off"): return "swap off (%s)" % (sw.get("why") or "--no-swap")
    if sw.get("checked") is True: return None
    if "checked" not in sw and str(sw.get("check", "")).startswith(CHECKED_TEXT): return None
    return "swap receipt not checked (%s)" % (sw.get("check") or "no check recorded")

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--mirror", required=True); ap.add_argument("--journal", required=True)
    ap.add_argument("--pass", dest="pass_no", type=int, default=None); ap.add_argument("--symbol", default=None)
    ap.add_argument("--from", dest="d0", default=None); ap.add_argument("--to", dest="d1", default=None)
    ap.add_argument("--tolerance-minutes", type=int, default=0); ap.add_argument("--keys-only", action="store_true")
    ap.add_argument("--once-per-day", action="store_true", help="the SET is PriorDay with BRK_Once_Per_Level=true")
    ap.add_argument("--out", default=None)
    ap.add_argument("--unchecked-swap-ok", dest="swap_ok", metavar="REASON", default=None,
                    help="judge a mirror file whose swap record is absent, off or unchecked; the reason is named in the verdict line and the report")
    a = ap.parse_args(argv)
    mj = json.load(open(a.mirror, encoding="utf-8")); mirror = mj["starts"]
    sym = a.symbol or mj.get("symbol")
    swap_problem = swap_record_problem(mj.get("swap"))
    if a.swap_ok is not None and not a.swap_ok.strip(): ap.error("--unchecked-swap-ok needs a reason")
    swap_rec = dict(record=mj.get("swap"), problem=swap_problem, override=a.swap_ok)
    if swap_problem and a.swap_ok is None:
        why = "%s; the mirror file is judged only when its swap receipt was checked against a fresh read (--swap-check), or with --unchecked-swap-ok \"<reason>\"" % swap_problem
        if a.out:
            with open(a.out, "xb") as fh: fh.write(json.dumps(dict(verdict="REFUSED", why=why, journal=a.journal, mirror=a.mirror, swap=swap_rec), indent=1).encode("utf-8"))
        print("REFUSED: " + why); return 3
    swap_line = ("swap checked" if not swap_problem else
                 "SWAP UNCHECKED (%s), judged under --unchecked-swap-ok \"%s\"" % (swap_problem, a.swap_ok))
    passes = parse_journal(a.journal)
    def stop(code, why):
        r = dict(verdict="CANNOT_JUDGE", why=why, journal=a.journal, mirror=a.mirror, passes=[{k: v for k, v in p.items() if k != "lines"} for p in passes],
                 swap=swap_rec)
        if a.out:
            with open(a.out, "xb") as fh: fh.write(json.dumps(r, indent=1).encode("utf-8"))
        print("CANNOT_JUDGE: " + why); return code
    if not passes: return stop(2, "no tester pass and no EA line in the journal")
    if a.pass_no is None and len(passes) > 1: return stop(2, "%d passes in the journal: name one with --pass" % len(passes))
    if a.pass_no is not None and not (1 <= a.pass_no <= len(passes)): return stop(2, "--pass %d: the journal has %d passes" % (a.pass_no, len(passes)))
    P = passes[(a.pass_no or 1) - 1]
    if P["symbol"] and sym and P["symbol"] != sym: return stop(2, "the pass is on %s, the mirror on %s" % (P["symbol"], sym))
    ev, started, fills, ended = ea_events(P["lines"])
    if sym: ev = [e for e in ev if e["symbol"] == sym]
    d0 = a.d0 or (P["from"][:10] if P["from"] else None); d1 = a.d1 or (P["to"][:10] if P["to"] else None)
    inwin = lambda x: (d0 is None or x["time"][:10] >= d0) and (d1 is None or x["time"][:10] < d1)
    mirror_w = [x for x in mirror if inwin(x)]; ev_w = [e for e in ev if inwin(e)]
    cmp_ = compare(mirror_w, ev_w, a.tolerance_minutes, a.keys_only)
    chk = internal_checks(ev_w, started, fills, a.once_per_day)
    internal_ok = not any(chk[k] for k in chk)
    if cmp_["match"] and internal_ok: verdict = "PASS"
    elif a.tolerance_minutes > 0 and cmp_["match_with_tolerance"] and internal_ok: verdict = "PASS_WITH_TOLERANCE"
    else: verdict = "FAIL"
    rep = dict(verdict=verdict, journal=a.journal, mirror=a.mirror, mirror_set=mj.get("set"), symbol=sym, pass_no=(a.pass_no or 1),
               pass_header={k: v for k, v in P.items() if k != "lines"}, window=[d0, d1], tolerance_minutes=a.tolerance_minutes,
               keys_only=a.keys_only, comparison=cmp_, internal_checks=chk, internal_ok=internal_ok, sequence_ended_reasons=dict(ended),
               swap=swap_rec)
    if a.out:
        with open(a.out, "xb") as fh: fh.write(json.dumps(rep, indent=1).encode("utf-8"))
    print("%s: mirror %d, EA %d, matched %d, mirror-only %d, EA-only %d, close/level differ %d, near %d; internal %s %s; %s" % (
        verdict, cmp_["mirror_starts"], cmp_["ea_starts"], cmp_["matched"], len(cmp_["mirror_only"]), len(cmp_["ea_only"]),
        len(cmp_["close_or_level_differ"]), len(cmp_["near_within_tolerance"]), "ok" if internal_ok else "FAILED",
        "" if internal_ok else {k: len(v) for k, v in chk.items() if v}, swap_line))
    return 0 if verdict == "PASS" else 1

if __name__ == "__main__":
    sys.exit(main())
