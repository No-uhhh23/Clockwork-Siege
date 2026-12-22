"""Clockwork Siege's battle score: one piece per realm in four layers, three boss pieces in three, and the cues.
Melodies are scale degrees: "5:2" = the 5th for two beats, ' / , = octave up / down, # / b = a semitone, r = rest, | = bar.
Every realm's third part (C) quotes the main theme, which the last realm finally plays in full."""
import re
import numpy as np
from sampler import Stem, SR

AEO, DOR, PHR = [0, 2, 3, 5, 7, 8, 10], [0, 2, 3, 5, 7, 9, 10], [0, 1, 3, 5, 7, 8, 10]
CH = {"i": (0, "m"), "I": (0, "M"), "bII": (1, "M"), "ii": (2, "m"), "III": (3, "M"), "iv": (5, "m"), "IV": (5, "M"), "v": (7, "m"), "V": (7, "M"),
      "VI": (8, "M"), "VII": (10, "M"), "vii": (10, "m"), "Vs": (7, "s"), "i5": (0, "5")}
QU = {"m": (0, 3, 7), "M": (0, 4, 7), "s": (0, 5, 7), "5": (0, 7, 12)}

THEME = "1:3 5:1 | 6:1.5 5:.5 4:2 | 5:3 3:1 | 4:1 3:1 2:2 | 1:3 5:1 | 1':2 7:1 6:1 | 5:4 | r:4"
THEME_CH = "i VI III VII i VI v V"
THEME2 = "1':2 1':1 2':1 | 2':2 7:1 2':1 | 3':2 2':1 1':1 | 5:4 | 1':2 3':2 | 2':2 4':1 3':1 | 2':4 | #7:4"
THEME2_CH = "VI VII i i VI VII V V"

# the shaken/brushed top of the kit
TOP = {16: "6.4.5.4.6.4.5.45", 12: "6.45.46.45.4"}

# drum lines: one character a step (16 straight, 12 in triplet time), 1-9 = how hard
D16 = {
    "march": dict(O="9.......6..7....8.......7..7..8.", t="9..6..6.8..6.6..9..6..6.8..6.767", h="....6...7...6.7.....6...7..77.77", k="..5...5...5...5...5...5...5.5.55"),
    "push": dict(O="9.....8.....8...9.....8...8.8...", t="9..7..7.9..7..7.9..7..7.9.779.78", h="..6..6....6..6....6..6....6.6.66", k="....7.......7.......7.......7.7."),
    "gallop": dict(O="9.......8.......9.......8...8.8.", t="9.669.669.669.669.669.669.669999", h="....8.......8.......8.......8.88", k="..4...4...4...4...4...4...4.4.4."),
    "heavy": dict(O="9.........8.....9.......8...8...", t="....7.....6.7.......7...6.6.7.78", h="........7...............7.....66", k="......5.......5.......5.....5.5."),
    "storm": dict(O="9...7...8...7...9...7...8.8.9.9.", t="9.768.769.768.769.768.7698979899", h="..7...7...7...7...7...7...7.7788", k="5.5.5.5.5.5.5.5.5.5.5.5.5.5.5555"),
    "clock": dict(O="9.......8.......9.......8.....8.", t="9..79..79..7.7.79..79..79.7.7799", h="..6...6...6...6...6...6...6..666", k="6.4.6.4.6.4.6.4.6.4.6.4.6.4.6444"),
}
D12 = {
    "march": dict(O="9.....8.....9.....8..8..", t="9.69.68.69.69.69.68.6999", h="...6.....6.....6.....667", k="..5..5..5..5..5..5..5555"),
    "gallop": dict(O="9.....8..8..9.....8..8..", t="9.79.79.79.79.79.79.7999", h="...7..7..7.....7..7..777", k="5.45.45.45.45.45.45.4555"),
    "storm": dict(O="9..7..8..7..9..7..8..999", t="976976876976976976876999", h="..7..7..7..7..7..7..7778", k="5.55.55.55.55.55.55.5555"),
    "heavy": dict(O="9........8..9.....8..8..", t="...7.....6.6...7..6..789", h="......7...........7..667", k="..4..4..4..4..4..4..4444"),
}

R = {   # root = the bass root (midi), S = steps a bar, ost = the low strings' figure (chord ladder: 0 root 1 fifth 2 octave 3 tenth 4 twelfth)
    "kofu": dict(root=38, bpm=112, S=16, sc=AEO, a="1:1 3:1 5:2 | 6:1 5:1 3:2 | 5:1 7:1 3':2 | 7:3 5:1 | 1':1 7:1 5:2 | 6:1 5:1 4:1 3:1 | 4:2 2:2 | 4:3 5:1",
        ac="i VI III VII i VI VII VII", b="3':2 1':2 | 2':2 4':2 | 3':1.5 2':.5 1':2 | 5:4 | 1':2 6:1 1':1 | 2':3 4':1 | 3':2 5':2 | #7:4", bc="VI VII i i VI VII III V",
        ost="0.10201.0.102012", dr=("march", "push", "storm"), lead="shaku", arp="koto"),
    "ford": dict(root=40, bpm=104, S=16, sc=DOR, a="5:1.5 4:.5 3:2 | 4:1 3:1 2:2 | 1:1.5 4:.5 6:2 | 5:4 | 5:1 7:1 1':2 | 2':1 1':1 7:2 | 6:1 1':1 4':2 | 1':4",
        ac="i VII IV i i VII IV IV", b="5':2 3':2 | 4':1 3':1 2':2 | 3':1 2':1 1':2 | 6:3 4:1 | 5:2 7:2 | 2':2 4':2 | 2':1 7:1 5:2 | 1':4", bc="III VII i IV III VII v i",
        ost="0..1.2..0.1.2.1.", dr=("push", "march", "storm"), lead="flute", arp="harp"),
    "jinju": dict(root=36, bpm=96, S=12, sc=AEO, a="1:2 5:1 1':1 | 7:1 5:3 | 6:2 1':1 3':1 | 2':4 | 3':2 2':1 1':1 | 5:4 | 4:1 6:1 1':2 | #7:4",
        ac="i i VI VII i i iv V", b="1':3 6:1 | 7:2 5:2 | 1':2 6:1 4:1 | 5:4 | 3':3 1':1 | 5':2 3':2 | 4':2 2':2 | 2':2 #7:2", bc="VI III iv i VI III VII V",
        ost="0.10.20.1012", dr=("march", "heavy", "gallop"), lead="oboe", arp="koto"),
    "pass": dict(root=35, bpm=100, S=16, sc=AEO, a="5:3 3':1 | 2':4 | 1':2 6:1 1':1 | 7:4 | 1':2 6:1 4:1 | 5:4 | 6:2 3:2 | 5:2 #7:2",
        ac="i v VI III iv i VI V", b="5':3 4':1 | 3':2 1':2 | 7:2 3':2 | 2':4 | 5':2 3':2 | 6':3 5':1 | 5':2 3':2 | 4':2 2':2", bc="i VI III VII i iv III VII",
        ost="0.0.1.0.2.0.1.0.", dr=("heavy", "march", "push"), lead="shaku", arp="glock"),
    "twin": dict(root=37, bpm=120, S=16, sc=AEO, a="1:.5 3:.5 4:1 5:2 | 7:1 5:1 4:2 | 3:1 1:1 6,:2 | 7,:1 1:1 2:2 | 1:.5 3:.5 5:1 1':2 | 2':1 1':1 7:2 | 1':1 7:1 6:2 | 5:2 #7:2",
        ac="i VII VI VII i VII VI V", b="1':2 4':2 | 3':2 1':2 | 2':1 1':1 7:2 | 5:2 3':2 | 6':2 4':2 | 5':3 3':1 | 2':2 5':2 | #7:4", bc="iv i VII III iv i V V",
        ost="01.201.201.20121", dr=("push", "gallop", "storm"), lead="shaku", arp="koto", canon=True),
    "clock": dict(root=33, bpm=126, S=16, sc=AEO, a="1:1 2:1 3:2 | 5:3 3:1 | 6:1 5:1 3:2 | 1':4 | 4':2 1':2 | 6:2 4:2 | 5:2 #7:1 1':1 | 2':2 #7:2",
        ac="i i VI VI iv iv V V", b="3':1 1':1 6:2 | 2':1 7:1 4:2 | 5:1 7:1 2':2 | 1':4 | 4':1 1':1 6:2 | 4':1 2':1 7:2 | 5':3 3':1 | 2':2 #7:2", bc="VI VII v i iv VII III V",
        ost="0121012101210121", dr=("clock", "push", "storm"), lead="clar", arp="marimba", tick=True),
    "lake": dict(root=31, bpm=92, S=16, sc=PHR, a="5:3 6:1 | 6:2 4:2 | 5:2 3:1 1:1 | 2:4 | 4:2 6:2 | 6:2 2':1 1':1 | 5:4 | 5:2 1':2",
        ac="i bII i bII iv bII i i", b="1':2 3':2 | 4':2 1':2 | 2':3 4':1 | 3':2 1':2 | 6:2 1':2 | 6:1 4:1 1':2 | 2':2 6:2 | 1':4", bc="VI iv bII i VI iv bII i",
        ost="0..2..1.0.2.1.0.", dr=("heavy", "push", "gallop"), lead="shaku", arp="harp"),
    "gorge": dict(root=29, bpm=104, S=12, sc=AEO, a="5:2 1':2 | 5:1 7:1 3':2 | 2':3 7:1 | 1':2 6:2 | 5:2 3':2 | 1':3 6:1 | 2':2 4':2 | 3':4",
        ac="i III VII iv i VI VII i", b="3':2 1':2 | 5':3 3':1 | 4':2 2':2 | 1':4 | 6:2 3':2 | 5':2 7:2 | 4':2 1':2 | 2':2 #7:2", bc="VI i VII iv VI III iv V",
        ost="012012012121", dr=("gallop", "march", "storm"), lead="oboe", arp="glock"),
    "citadel": dict(root=39, bpm=84, S=16, sc=AEO, a="5:3 1':1 | 3':2 1':2 | 4':2 1':1 6:1 | 5:4 | 5:2 3':2 | 6':2 3':2 | 5':2 3':1 7:1 | 2':2 #7:2",
        ac="i VI iv V i VI III V", b="6:2 4':2 | 2':2 7:2 | 3':2 5':2 | 1':4 | 4':3 6':1 | 5':2 3':2 | 2':3 #7:1 | 1':4", bc="iv VII III VI iv i V i",
        ost="0.1012.10.101213", dr=("heavy", "push", "storm"), lead="cello", arp="harp"),
    "bridges": dict(root=40, bpm=138, S=16, sc=AEO, a="1:.5 1:.5 3:.5 4:.5 5:2 | 7:.5 5:.5 4:.5 3:.5 1:2 | 4:.5 4:.5 5:.5 7:.5 2':2 | 1':.5 7:.5 5:.5 4:.5 7:2 | 1':1 3':1 1':2 | 6:.5 5:.5 3:1 6:2 | 5:1 5:1 2':2 | #7:4",
        ac="i i VII VII VI VI V V", b="1':2 3':2 | 4':2 2':2 | 5':3 4':1 | 3':2 1':2 | 4':1 3':1 1':2 | 7:2 3':2 | 2':2 4':2 | 1':4", bc="VI VII i i iv III VII i",
        ost="0.100.100.10201.", dr=("gallop", "push", "storm"), lead="shami", arp="koto"),
    "ash": dict(root=36, bpm=124, S=16, sc=PHR, a="1:3 2:.5 1:.5 | 5:4 | 6:2 4:1 2:1 | 1:4 | 1':3 2':.5 1':.5 | 6:3 4:1 | 7:2 2':2 | 1':4",
        ac="i i bII i i bII vii i", b="3':2 1':2 | 2':2 4':2 | 5':2 3':2 | 1':4 | 4':2 6:2 | 2':3 4':1 | 4':1 2':1 7:2 | 1':4", bc="VI vii i i iv bII vii i",
        ost="00.00.0.00.0.121", dr=("push", "heavy", "storm"), lead="cello", arp="shami"),
    "last": dict(root=38, bpm=116, S=16, sc=AEO, a=THEME.replace("r:4", "#7:2 2':2"), ac=THEME_CH, b=THEME2, bc=THEME2_CH,
        ost="0.10201.0.102012", dr=("march", "push", "storm"), lead="shaku", arp="koto"),
}

BOSS = {
    "oni": dict(root=38, bpm=132, S=16, sc=PHR, riff="1.11.12.1.1131b.", ch="i bII bII i | i i bII vii | iv iv bII i | VI bII V V", dr="push",
        mel="1':4 | 2':3 1':1 | 6:4 | 5:4 | 1':2 3':2 | 5':4 | 4':2 2':2 | 4':4 | 1':2 4':2 | 6':3 5':1 | 4':2 2':2 | 1':4 | 3':2 1':2 | 2':2 6:2 | #7:4 | 5':4"),
    "ryu": dict(root=36, bpm=108, S=12, sc=AEO, riff="1.11.13.12.1", ch="i i VI V | i III iv V | VI VII i i | iv bII V V", dr="gallop",
        mel="1:2 5:2 | 1':4 | 3':2 1':2 | #7:4 | 1':2 5':2 | 3':2 5':2 | 6':2 4':2 | 5':4 | 3':3 1':1 | 4':3 2':1 | 5':4 | 3':4 | 4':2 1':2 | b2':3 4':1 | 2':4 | #7:4"),
    "shogun": dict(root=38, bpm=140, S=16, sc=AEO, riff="1.1.11.13.1.45b.", ch="i VI III VII | i VI v V | VI VII i i | VI VII V V", dr="storm",
        mel=THEME.replace("r:4", "#7:2 2':2") + " | " + THEME2),
}


def parse(s):
    bars = []
    for bar in s.split("|"):
        ev = []
        for tok in bar.split():
            d, b = tok.split(":")
            ev.append((d, float(b)))
        bars.append(ev)
    return bars


def chords(s):
    return [CH[c] for c in s.replace("|", " ").split()]


class Piece:
    def __init__(s, p, sections, bars):
        s.p, s.bpm, s.S = p, p["bpm"], p["S"]
        s.beat = 60 / s.bpm
        s.bar = 4 * s.beat
        s.root = p["root"]
        s.bars = bars
        s.len = bars * s.bar

    def t(s, bar, step=0.0):
        return bar * s.bar + step * s.bar / s.S

    def deg(s, d, base, sc=None):
        m = re.match(r"([#b]?)(\d)([',]*)$", d)
        a = {"#": 1, "b": -1, "": 0}[m[1]]
        sc = sc or s.p["sc"]
        if d.startswith("#7"):      # the leading tone, whatever the mode
            v = 11
        elif d.startswith("b2"):
            v = 1
        else:
            v = sc[int(m[2]) - 1] + a
        return base + v + 12 * (m[3].count("'") - m[3].count(","))

    def line(s, mel, bar0, base, sc=None):
        """(time, beats, midi) of a melody that starts at bar0."""
        out = []
        for i, bar in enumerate(parse(mel)):
            b = 0.0
            for d, n in bar:
                if d != "r":
                    out.append((s.t(bar0 + i) + b * s.beat, n, s.deg(d, base, sc)))
                b += n
            assert abs(b - 4) < 1e-6, (mel, i)
        return out


def tones(root, ch, lo, hi):
    return [m for m in range(lo, hi + 1) if (m - root - ch[0]) % 12 in [q % 12 for q in QU[ch[1]]]]


def voice(root, chs, center, n, spread=24):
    """Close voicings that move as little as they can from chord to chord."""
    from itertools import combinations
    prev = None
    out = []
    for c in chs:
        ts = tones(root, c, center - spread // 2, center + spread // 2)
        pcs = {(root + c[0] + q) % 12 for q in QU[c[1]]}
        best = None
        for v in combinations(ts, n):
            if min(np.diff(v)) < 3 or v[-1] - v[0] > 19 or (n >= 3 and {x % 12 for x in v} != pcs):
                continue
            cost = sum(abs(a - b) for a, b in zip(v, prev)) if prev else abs(np.mean(v) - center) * n
            cost += .35 * abs(np.mean(v) - center) * n
            if best is None or cost < best[0]:
                best = (cost, v)
        prev = best[1]
        out.append(prev)
    return out


def ladder(root, ch, lo):
    """Chord ladder for the ostinati: root, fifth, octave, tenth, twelfth, from the root at or above lo."""
    r = root + ch[0]
    while r < lo: r += 12
    while r >= lo + 12: r -= 12
    q = QU[ch[1]]
    return [r, r + q[2], r + 12, r + 12 + q[1], r + 12 + q[2]]


def drums(st, P, bar0, n, pat, gain=1.0, seed=0, fill=True, only=None):
    G = {"O": 1.0, "t": .62, "h": .42, "k": .2, "s": .2, "o": .9}
    for k, line in pat.items():
        if only and k not in only: continue
        L = len(line) // P.S
        for b in range(n):
            # the busy second half of a two-bar line is kept for the ends of phrases
            seg = (1 if L == 2 and b % 4 == 3 else 0) * P.S
            for i in range(P.S):
                c = line[seg + i]
                if c != ".":
                    st.hit(k, P.t(bar0 + b, i), int(c) / 9, G[k] * gain, pan={"h": .25, "k": -.3, "s": .3}.get(k, 0))


def low(m, lo=26, hi=38):
    while m < lo: m += 12
    while m >= hi: m -= 12
    return m


def fit(notes, hi, lo=0):
    """Shift a whole line by octaves until it lies under hi."""
    k = 0
    while max(m for _, _, m in notes) + k > hi: k -= 12
    while min(m for _, _, m in notes) + k < lo: k += 12
    return [(t, n, m + k) for t, n, m in notes]


def sing(st, P, inst, notes, vel, gain, n=2, width=.4, pan=0, att=.03, rel=.25, wet=.4, swell=(.85, 1.1), leg=1.02, harmony=None, **k):
    for i, (t, b, m) in enumerate(notes):
        d = b * P.beat * leg
        v = min(1, vel * (1.06 if b >= 2 else .97))
        sw = swell if b >= 1.5 else (1, 1)
        st.sec_note(inst, m, t, d, n=n, width=width, vel=v, gain=gain, pan=pan, att=min(att, d * .3), rel=rel, wet=wet, swell=sw, **k)
        if harmony is not None and b >= 1:
            c = harmony[min(len(harmony) - 1, int((t + .02) / P.bar))]
            below = [x for x in tones(P.root, c, m - 9, m - 3)]
            if below:
                st.sec_note(inst, below[-1], t, d, n=n, width=width, vel=v * .9, gain=gain * .62, pan=-pan, att=min(att, d * .3), rel=rel, wet=wet, swell=sw, **k)


def realm(rid):
    """Four stems of 48 bars: A A' B B' C D. calm (always there), drive, war, epic."""
    p = R[rid]
    P = Piece(p, None, 48)
    tri = p["S"] == 12
    DD = D12 if tri else D16
    A, B, C = chords(p["ac"]), chords(p["bc"]), chords(THEME2_CH if rid == "last" else THEME_CH)
    prog = A + A + B + B + C + A
    melC = THEME2 if rid == "last" else THEME.replace("r:4", "5:2 #7:2")
    mel_hi = P.root + (24 if P.root >= 34 else 36)       # melodies sit around C4-D5
    lines = [(0, p["a"], None), (8, p["a"], None), (16, p["b"], None), (24, p["b"], None), (32, melC, AEO), (40, p["a"], None)]
    seed = sorted(R).index(rid) * 10 + 1
    calm, drive, war, epic = (Stem(P.len, seed=seed + i) for i in range(4))
    pad = voice(P.root, prog, 62, 4)
    hi = voice(P.root, prog, 76, 2, 20)
    ev = 3 if tri else 4                              # steps a beat
    # ------------------------------------------------------------------ calm: strings, plucks, one voice alone
    for b, c in enumerate(prog):
        sec = b // 8
        same = b % 8 and prog[b - 1] == c
        d = P.bar * 1.04
        up = b % 2 == 0
        for i, m in enumerate(pad[b]):
            calm.sec_note("vln" if m > 60 else "vla" if m > 54 else "vc", m, P.t(b) - .06, d, n=2, width=.55, vel=.35, gain=.24, att=.45 if not same else .3, rel=.7,
                          swell=(.7, 1) if up else (1, .72), wet=.6, bright=.62)
        r = low(P.root + c[0], 33, 45)
        calm.note("cb", r, P.t(b), d, vel=.4, gain=.5, att=.25, rel=.6, wet=.3, bright=.5)
        if sec in (1, 3):
            for m in pad[b][1:3]:
                calm.sec_note("ooh", m, P.t(b), d, n=2, width=.6, vel=.4, gain=.2, att=.5, rel=.8, wet=.8, bright=.6)
        # plucked figure, thinner in A, fuller later
        L = ladder(P.root, c, 57 if p["arp"] in ("koto", "harp", "shami", "marimba") else 81)
        fig = ([0, None, 1, 2, None, 3, None, 1], [0, 1, 2, 3, 4, 3, 2, 1], [0, 2, 1, 3, 2, 4, 3, 1], [2, None, 3, None, 4, None, 3, 1], [0, None, None, 2, None, None, 4, None], [0, 1, 2, 4, 3, 2, 1, 2])[sec]
        for i, x in enumerate(fig):
            if x is None or (b % 8 == 7 and i > 5): continue
            st = i * (P.S / 8) if not tri else i * 1.5
            if tri: st = [0, 2, 3, 5, 6, 8, 9, 11][i]
            calm.note(p["arp"], L[x], P.t(b, st), 1.2, vel=.42 + .16 * (i % 4 == 0), gain=.68 if p["arp"] != "glock" else .24, pan=.35 * (-1) ** i, rel=.8, wet=.55, bright=.8)
        if b % 2 == 0: calm.hit("o", P.t(b), .42, .55, wet=.6)
        if p.get("tick"):
            for i in range(0, 16, 4): calm.hit("W", P.t(b, i), .4 if i % 8 == 0 else .25, .3, pan=.5 if i % 8 else -.5, wet=.5, human=0)
    lead = {"cello": "vc"}.get(p["lead"], p["lead"])
    for bar0, mel, sc in (lines[0], lines[2], lines[4]):    # alone in A, B and C; the answers (A', B') leave it room
        nt = fit(P.line(mel, bar0, mel_hi, sc), {"vc": 72, "shami": 84}.get(lead, 86), {"shaku": 60, "flute": 62}.get(lead, 48))
        if lead == "shami":
            for t, n, m in nt: calm.note("shami", m, t, n * P.beat, vel=.6, gain=.75, rel=.4, wet=.5)
        else:
            sing(calm, P, lead, nt, .55, .8, n=1, width=0, pan=.12, att=.07, rel=.35, wet=.75, swell=(.8, 1.05), bright=.75)
    # ------------------------------------------------------------------ drive: low strings' figure, light drums
    ost = p["ost"]
    for b, c in enumerate(prog):
        sec = b // 8
        L = ladder(P.root, c, 36)
        for i, x in enumerate(ost):
            if x == ".": continue
            acc = i % ev == 0 or (i in (0, 3, 6, 8, 11, 14) and not tri)
            v = .85 if i == 0 else .72 if acc else .5
            t = P.t(b, i)
            drive.sec_note("spic", L[int(x)], t, .32, n=2, width=.45, vel=v, gain=.62, rel=.12, wet=.28)
            if sec in (2, 3, 5): drive.sec_note("spic", L[int(x)] + 12, t, .3, n=2, width=.7, vel=v, gain=.42, rel=.12, wet=.3)
            if acc: drive.note("pizz", low(L[0], 36, 48), t, .4, vel=v, gain=.4, wet=.2)
        r = low(P.root + c[0], 28, 40)
        drive.note("cb", r, P.t(b), P.bar, vel=.7, gain=.5, att=.03, rel=.2, wet=.2)
        s16 = ("6.3.5.3.6.3.5.33" if sec % 2 == 0 else "6.335.336.335.33") if not tri else "6.35.36.35.3"
        for i, x in enumerate(s16):
            if x != ".": drive.hit("s", P.t(b, i), int(x) / 9, .3, pan=.25)
        for i, x in enumerate("7.....5.....5..." if not tri else "7.....5..4.."):
            if x != ".": drive.hit("t", P.t(b, i), int(x) / 9 * .8, .42)
        drive.hit("O", P.t(b), .5, .4)
        for i, x in enumerate(TOP[P.S]):
            if x != "." and sec: war.hit("x", P.t(b, i), int(x) / 9, .085, pan=-.35, wet=.2, rate=1.5)
        if p.get("tick"):
            for i in range(0, 16, 2): drive.hit("W", P.t(b, i), .55 if i % 4 == 0 else .3, .35, pan=.45 if i % 4 else -.45, wet=.3, human=0)
        if b % 8 >= 6 and not tri:   # violas climb into the next part
            for i in range(0, 16, 2): drive.note("trem", L[2] + 12 + (0, 0, 7, 7, 12, 12, 7, 12)[i // 2] - 0, P.t(b, i), P.beat * .5, vel=.6, gain=.14, wet=.4)
    # ------------------------------------------------------------------ war: the drum corps, low brass, high spiccato
    for sec, d in ((0, 0), (1, 0), (2, 1), (3, 1), (5, 2)):
        drums(war, P, sec * 8, 8, DD[p["dr"][d]])
    hv = DD["heavy"]
    drums(war, P, 32, 4, hv, .95)
    drums(war, P, 36, 3, DD[p["dr"][0]], .9)
    for i in range(P.S):   # the bar before D: everyone, louder and louder
        v = .45 + .5 * i / P.S
        war.hit("t", P.t(39, i), v, .62); war.hit("h", P.t(39, i), v * .9, .4)
        if i % ev == 0: war.hit("O", P.t(39, i), v, 1)
    for b, c in enumerate(prog):
        sec, r = b // 8, low(P.root + c[0], 29, 41)
        st = {16: ([0, 6, 12], [0, 3, 6, 10, 12], [0, 8, 11, 14])[(b // 8) % 3], 12: ([0, 6, 9], [0, 3, 8, 9], [0, 5, 6, 11])[(b // 8) % 3]}[P.S]
        if sec == 4: st = [0]
        for j, i in enumerate(st):
            ln = P.bar * (.95 if sec == 4 else .16 if j else .3)
            war.sec_note("tbn", r + 12, P.t(b, i), ln, n=2, width=.5, vel=.9, gain=.5, att=.012, rel=.16, wet=.35, swell=(1.1, .8))
            war.sec_note("tbn", r + 19, P.t(b, i), ln, n=2, width=.6, vel=.8, gain=.34, att=.012, rel=.16, wet=.35, swell=(1.1, .8))
            war.note("tuba", r if r >= 29 else r + 12, P.t(b, i), ln, vel=.9, gain=.55, att=.012, rel=.16, wet=.3)
            war.note("timp", low(P.root + c[0], 41, 53), P.t(b, i), 1.2, vel=.8, gain=.4, rel=.4, wet=.4)
        if sec in (1, 2, 3, 5):
            L = ladder(P.root, c, 60)
            for i, x in enumerate(ost):
                if x != "." : war.sec_note("spic", L[int(x)], P.t(b, i), .22, n=2, width=.8, vel=.8 if i % ev == 0 else .6, gain=.34, rel=.1, wet=.35)
    for b in range(0, 48, 8):
        war.hit("c", P.t(b), .85, .5 if b else .42, pan=.2, wet=.4)
        war.hit("w", P.t(b + 8) - 1.9 if b + 8 < 48 else P.len - 1.9, .7, .3, wet=.4)
        war.hit("O", P.t(b), 1, .9)
    # ------------------------------------------------------------------ epic: the tune, the choir, the whole orchestra
    for sec, (bar0, mel, sc) in enumerate(lines):
        nt = P.line(mel, bar0, mel_hi, sc)
        hn = fit(nt, 74, 50)
        tp = fit([(t, n, m + 12) for t, n, m in hn], 86)
        vl = fit([(t, n, m + 12) for t, n, m in hn], 91)
        sing(epic, P, "horn", hn, .95, .6, n=3, width=.5, pan=-.15, att=.03, rel=.22, wet=.45, harmony=prog if sec in (1, 3, 5) else None)
        if sec in (0, 4): sing(epic, P, "tbn", [(t, n, m - 12 if m > 60 else m) for t, n, m in hn], .9, .42, n=2, width=.4, pan=.2, rel=.2)
        if sec in (1, 3, 5): sing(epic, P, "tpt", tp, .95, .42, n=2, width=.35, pan=.25, att=.02, rel=.18, wet=.4)
        if sec in (2, 3, 5):
            sing(epic, P, "vln", vl, .95, .62, n=3, width=.7, att=.05, rel=.25, wet=.45)
            sing(epic, P, "fvln", vl, .9, .42, n=2, width=.8, att=.04, rel=.25, wet=.45)
        if p.get("canon") and sec in (1, 5):   # Twin Roads: the second army answers half a bar later
            sing(epic, P, "vc", [(t + 2 * P.beat, n, m) for t, n, m in fit(nt, 70) if t + 2 * P.beat < P.t(bar0 + 8) - .1], .95, .5, n=2, width=.4, pan=.4)
    ch4 = voice(P.root, prog, 64, 4, 26)
    for b, c in enumerate(prog):
        sec = b // 8
        g = (.75, .9, 1, 1, .85, 1.15)[sec]
        parts = [(0, 1.0)] if sec in (0, 1, 4) else [(0, .5), (.5, .5)] if sec in (2, 3) else [(0, .375), (.375, .375), (.75, .25)]
        for off, ln in parts:
            t = P.t(b) + off * P.bar
            for i, m in enumerate(ch4[b]):
                for nm, gg in (("choir", .3), ("choirf", .26)):
                    epic.sec_note(nm, m, t - .03, ln * P.bar * 1.0, n=2, width=.75, vel=.95, gain=gg * g, att=.06, rel=.4, wet=.6, swell=(.85, 1.1))
            r = low(P.root + c[0], 41, 53)
            for nm in ("choir", "choirf"): epic.sec_note(nm, r, t, ln * P.bar, n=2, width=.5, vel=1, gain=.3 * g, att=.05, rel=.35, wet=.5)
        rr = low(P.root + c[0], 29, 41)
        epic.sec_note("tbn", rr + 12, P.t(b), P.bar * .97, n=2, width=.5, vel=.85, gain=.3, att=.04, rel=.25, swell=(.9, 1.1))
        epic.note("tuba", rr, P.t(b), P.bar * .97, vel=.85, gain=.4, att=.04, rel=.25)
        epic.sec_note("vc", rr + 12, P.t(b), P.bar, n=2, width=.4, vel=.9, gain=.3, att=.04, rel=.25)
        if sec in (0, 1, 4):   # high strings shiver over the tune
            for m in hi[b]: epic.sec_note("trem", m, P.t(b), P.bar, n=2, width=.8, vel=.8, gain=.26, att=.1, rel=.3, wet=.5, swell=(.7, 1.1))
        if sec == 4 or (sec == 5 and b % 2 == 0): epic.note("bells", low(P.root + c[0], 60, 72), P.t(b), 3, vel=.8, gain=.3, wet=.6, pan=-.3)
        if b % 4 == 3 and sec != 4:   # a run up into the next phrase
            nx = prog[(b + 1) % 48]
            top = tones(P.root, nx, 74, 86)[-1]
            sc = [x for x in range(top - 14, top) if (x - P.root) % 12 in p["sc"]][-ev * 2:]
            for i, m in enumerate(sc):
                epic.sec_note("fvln", m, P.t(b, P.S / 2 + i), P.beat / ev * 1.1, n=2, width=.8, vel=.6 + .3 * i / len(sc), gain=.3, att=.01, rel=.1, wet=.4)
    for b in range(0, 48, 4):
        epic.hit("c", P.t(b), .8 if b % 8 else 1, .42, pan=-.25, wet=.5)
        epic.hit("O", P.t(b), 1, .7)
        if b % 8 == 0: epic.hit("g", P.t(b), .8, .22, wet=.4)
    for b, k in ((15, 3), (31, 2), (39, 3)):   # the orchestra breathes in: a dead stop, then the blow
        for s in (drive, war, epic): s.cut(P.t(b) + k * P.beat, P.t(b + 1) - .02)
        war.hit("w", P.t(b + 1) - 1.6, .8, .4, wet=.5)
    return P, dict(calm=calm, drive=drive, war=war, epic=epic)


def boss(bid):
    """Three stems of 32 bars (16 played twice, the second time fuller): b0 the beast, b1 wounded, b2 near death."""
    p = BOSS[bid]
    P = Piece(p, None, 32)
    tri = p["S"] == 12
    DD = D12 if tri else D16
    pr = chords(p["ch"]); prog = pr + pr
    ev = 3 if tri else 4
    b0, b1, b2 = (Stem(P.len, seed=300 + i + 7 * sorted(BOSS).index(bid)) for i in range(3))
    drums(b0, P, 0, 16, DD[p["dr"]]); drums(b0, P, 16, 16, DD["storm"])
    ch4 = voice(P.root, prog, 62, 4, 26)
    for b, c in enumerate(prog):
        two = b >= 16
        base = low(P.root + c[0], 29, 41)
        for i, x in enumerate(p["riff"]):
            if x == ".": continue
            iv = {"1": 0, "2": 1, "3": 3, "4": 5, "5": 7, "b": 6}[x]
            t = P.t(b, i); acc = i % ev == 0
            for o, g in ((0, .5), (12, .62), (24, .4)):
                if base + iv + o >= 36: b0.sec_note("spic", base + iv + o, t, .25, n=2, width=.5, vel=.95 if acc else .75, gain=g, rel=.1, wet=.25)
            b0.sec_note("tbn", base + 12 + iv, t, .13 if not acc else .2, n=2, width=.5, vel=1, gain=.42, att=.008, rel=.12, wet=.3)
            if acc: b0.note("tuba", base + iv, t, .22, vel=1, gain=.5, att=.008, rel=.12)
        # a low brass growl under every other bar, with its semitone neighbour rubbing against it
        if b % 2 == 0:
            for m, g in ((base, .5), (base + 12, .5), (base + 13, .2)):
                b0.sec_note("tbn" if m >= 36 else "tuba", m, P.t(b), P.bar * 1.6, n=2, width=.7, vel=1, gain=g, att=.05, rel=.5, swell=(.7, 1.25), wet=.4)
            b0.hit("g", P.t(b), .8, .2, wet=.4)
        # the men's chant: short, on the beat
        hits = ([0, 6, 8, 14] if two else [0, 6, 12]) if not tri else ([0, 3, 6, 9] if two else [0, 6])
        for i in hits:
            for nm in ("choir", "choirf"):
                for m in (low(P.root + c[0], 43, 55), low(P.root + c[0] + 7, 48, 60)):
                    b0.sec_note(nm, m, P.t(b, i), P.beat * .42, n=3, width=.7, vel=1, gain=.42, att=.015, rel=.14, wet=.5)
        # wounded: women's choir and high strings
        for m in ch4[b]:
            for nm in ("choir", "choirf"): b1.sec_note(nm, m + (12 if m < 58 else 0), P.t(b), P.bar, n=2, width=.8, vel=1, gain=.3, att=.05, rel=.35, wet=.6, swell=(.8, 1.15))
        L = ladder(P.root, c, 72)
        for i in range(P.S):
            b1.sec_note("spic", L[(0, 1, 2, 1, 3, 1, 2, 1)[i % 8]], P.t(b, i), .15, n=2, width=.8, vel=.85 if i % ev == 0 else .6, gain=.24, rel=.08, wet=.35)
        # near death: everything at once
        for i in range(P.S):
            b2.hit("s", P.t(b, i), .9 if i % ev == 0 else .55, .3, pan=.3)
            b2.hit("h", P.t(b, i), .85 if i % ev == 0 else .5 if i % 2 else .62, .4, pan=-.2)
        for i in range(4): b2.hit("O", P.t(b, i * ev), .9, .7)
        for m in (L[1], L[2]): b2.sec_note("trem", m + (12 if m < 80 else 0), P.t(b), P.bar, n=2, width=.9, vel=1, gain=.24, att=.05, rel=.3, swell=(.7, 1.25), wet=.5)
        if b % 2 == 0: b2.note("bells", low(P.root + c[0], 60, 72), P.t(b), 3, vel=1, gain=.42, wet=.5)
        for i, x in enumerate(TOP[P.S]):
            if x != ".": b0.hit("x", P.t(b, i), int(x) / 9, .1, pan=-.35, wet=.2, rate=1.5)
        b2.sec_note("tpt", tones(P.root, c, 70, 82)[-1], P.t(b), P.beat * .4, n=2, width=.5, vel=1, gain=.32, att=.008, rel=.14, wet=.45)
    for bar0 in (0, 16):
        nt = P.line(p["mel"], bar0, P.root + 24)
        hn = fit(nt, 75, 48)
        sing(b0, P, "horn", hn, 1, .62, n=3, width=.5, att=.03, rel=.2, harmony=prog if bar0 else None)
        sing(b1, P, "tpt", fit([(t, n, m + 12) for t, n, m in hn], 86), 1, .36, n=2, width=.4, pan=.2, att=.02, rel=.2)
        sing(b1, P, "vln", fit([(t, n, m + 12) for t, n, m in hn], 91), 1, .46, n=3, width=.8, att=.04)
    for b in range(0, 32, 4):
        b0.hit("c", P.t(b), .95, .5, pan=.2, wet=.4); b0.hit("O", P.t(b), 1, .9)
        b2.hit("c", P.t(b + 2), .8, .35, pan=-.3, wet=.4)
        if b % 8 == 4: b0.hit("w", P.t(b + 4) - 1.9, .8, .35)
    for b in (15, 31):
        for s in (b0, b1, b2): s.cut(P.t(b) + 3 * P.beat, P.t(b + 1) - .02)
    return P, dict(b0=b0, b1=b1, b2=b2)
