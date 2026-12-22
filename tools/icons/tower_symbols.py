#!/usr/bin/env python3
"""Flat symbols for the tower cards (evolve + vow choices): python3 tools/icons/tower_symbols.py [out_dir] [id ...]
Writes assets/ui/icons/s_<form or vow id>.svg, white on nothing, 512 px; the card tints them. Canvas is -50..50 both ways, y down.
A symbol is a list of layers, back to front; each layer cuts a clear gap out of the ones behind it, so it reads on any colour.
s_barracks / s_magic / s_arsenal (the three tower types) are drawn by hand and not made here."""
import math, os, sys

GAP = 7.0

class Sh:
    """A shape: [path, fill opacity or None, stroke width, stroke opacity, transform, scale]"""
    def __init__(s, els=None): s.e = els or []
    def __add__(s, o): return Sh(s.e + o.e)
    def at(s, x=0, y=0, k=1, r=0, flip=False):
        t = f'translate({x:g} {y:g}) rotate({r:g}) scale({-k if flip else k:g} {k:g})'
        return Sh([[d, f, w, so, (t + ' ' + t0).strip(), sc * k] for d, f, w, so, t0, sc in s.e])
    def dim(s, a=.45): return Sh([[d, None if f is None else f * a, w, so * a, t, sc] for d, f, w, so, t, sc in s.e])
    def svg(s, cut=None):
        out = ''
        for d, f, w, so, t, sc in s.e:
            tr = f' transform="{t}"' if t else ''
            if cut is None:
                fl = 'fill="none"' if f is None else 'fill="#fff" fill-rule="evenodd"' + (f' fill-opacity="{f:.2f}"' if f < 1 else '')
                st = f' stroke="#fff" stroke-width="{w:g}"' + (f' stroke-opacity="{so:.2f}"' if so < 1 else '') + ' stroke-linecap="round" stroke-linejoin="round"' if w else ''
            else:
                fl = 'fill="none"' if f is None else 'fill="#000"'
                st = f' stroke="#000" stroke-width="{w + cut / sc:.2f}" stroke-linecap="round" stroke-linejoin="round"'
            out += f'<path d="{d}" {fl}{st}{tr}/>'
        return out

def F(d, a=1, w=0): return Sh([[d, a, w, 1, '', 1]])                 # filled
def L(d, w=5, a=1): return Sh([[d, None, w, a, '', 1]])               # line
def O(d, w=5, a=.22): return Sh([[d, a, w, 1, '', 1]])                # outline with a faint fill
def poly(*p): return 'M' + 'L'.join(f'{x:g} {y:g}' for x, y in p) + 'Z'
def circ(r, x=0, y=0): return f'M{x-r:g} {y:g}A{r:g} {r:g} 0 1 1 {x+r:g} {y:g}A{r:g} {r:g} 0 1 1 {x-r:g} {y:g}Z'
def P(r, a): return r * math.cos(math.radians(a)), r * math.sin(math.radians(a))
def arc(r, a0, a1, x=0, y=0):
    (x0, y0), (x1, y1) = P(r, a0), P(r, a1)
    return f'M{x+x0:.2f} {y+y0:.2f}A{r:g} {r:g} 0 {int(a1-a0 > 180)} 1 {x+x1:.2f} {y+y1:.2f}'
def rcirc(r, x=0, y=0): return f'M{x-r:g} {y:g}A{r:g} {r:g} 0 1 0 {x+r:g} {y:g}A{r:g} {r:g} 0 1 0 {x-r:g} {y:g}Z'  # reversed: a hole
def ring_of(s, n, r, a0=-90, turn=True):
    out = Sh()
    for i in range(n):
        a = a0 + i * 360 / n; x, y = P(r, a); out += s.at(x, y, 1, a + 90 if turn else 0)
    return out
def fan(s, n, spread, y=0, pivot=40):
    out = Sh()
    for i in range(n):
        a = (i - (n - 1) / 2) * spread / max(1, n - 1)
        x, yy = P(pivot, a - 90); out += s.at(x, yy + pivot + y, 1, a)
    return out
def star(R, n=4, k=.4, a0=-90):
    return poly(*[P(R if i % 2 == 0 else R * k, a0 + i * 180 / n) for i in range(2 * n)])
def spark(R, k=.16):
    q = k * R
    return f'M0 {-R}Q{q} {-q} {R} 0Q{q} {q} 0 {R}Q{-q} {q} {-R} 0Q{-q} {-q} 0 {-R}Z'
def spiral(r0, r1, turns, a0=0, n=110):
    return 'M' + 'L'.join('%.2f %.2f' % P(r0 + (r1 - r0) * i / n, a0 + turns * 360 * i / n) for i in range(n + 1))

# ---------------------------------------------------------------- motifs (about -40..40, pointing up)
def spear(l=86): return L(f'M0 {l/2:g}V{-l/2+16:g}', 4.5) + F(f'M0 {-l/2-4:g}L7.5 {-l/2+11:g}L0 {-l/2+20:g}L-7.5 {-l/2+11:g}Z')
def arrow(l=80, w=5):
    h = l / 2
    return L(f'M0 {h-6:g}V{-h+12:g}', w) + F(f'M0 {-h:g}L10 {-h+17:g}L0 {-h+13:g}L-10 {-h+17:g}Z', 1, 2) + L(f'M-8 {h:g}L0 {h-9:g}L8 {h:g}M-8 {h-10:g}L0 {h-19:g}L8 {h-10:g}', 4)
KATANA = F('M-3 20C-4 -4 -2 -26 8 -45C10 -26 7 0 4 20Z', 1, 1) + L('M-9 22H10', 5) + L('M0 27L-1 42', 6)
SWORD = F('M0 -46L7 -36V14H-7V-36Z', 1, 1) + L('M-15 17H15', 6) + L('M0 22V38', 6)
FLAME = 'M4 -46C8 -30 30 -18 30 10C30 30 16 42 0 42C-16 42 -30 30 -30 12C-30 0 -24 -8 -18 -14C-17 -6 -14 -3 -10 -2C-12 -20 -6 -36 4 -46Z'
INFL = 'M2 2C5 12 14 14 14 25C14 34 8 38 0 38C-8 38 -14 33 -14 25C-14 16 -3 14 2 2Z'
BOLT = 'M10 -46L-22 6H-3L-11 46L23 -12H4Z'
DROP = 'M0 -44C10 -24 27 -8 27 13A27 27 0 0 1 -27 13C-27 -8 -10 -24 0 -44Z'
SHIELD = 'M0 -40C11 -32 22 -29 33 -29V0C33 21 17 34 0 43C-17 34 -33 21 -33 0V-29C-22 -29 -11 -32 0 -40Z'
HEART = 'M0 38C-28 16 -40 2 -40 -14C-40 -40 -9 -42 0 -18C9 -42 40 -40 40 -14C40 2 28 16 0 38Z'
MOON = 'M12 -42A42 42 0 1 0 38 20A34 34 0 1 1 12 -42Z'
EYE = 'M-44 0Q0 -44 44 0Q0 44 -44 0Z'
CLOUD = 'M-26 18A17 17 0 0 1 -28 -15A21 21 0 0 1 9 -26A19 19 0 0 1 34 -10A15 15 0 0 1 28 18Z'
BULLET = F('M-10 12V-10C-10 -24 -5 -34 0 -40C5 -34 10 -24 10 -10V12Z', 1, 2) + F('M-10 21H10V34H-10Z', 1, 4)
def bullet(k=1): return BULLET.at(0, 0, k)
ROCKET = F('M-10 18V-14C-10 -28 -5 -37 0 -43C5 -37 10 -28 10 -14V18Z', 1, 2) + F('M-14 4L-24 24L-14 20ZM14 4L24 24L14 20Z', 1, 2) + F('M-7 25H7L0 44Z', 1, 2)
BOMB = F(circ(27, -4, 10)) + F('M8 -20L18 -10L23 -15L13 -25Z', 1, 2) + L('M20 -20Q26 -34 36 -30', 4) + F(spark(10)).at(38, -33)
def drum(): return O(circ(27), 6) + F(circ(12))
def waves(rs=(36, 45), sp=32): 
    s = Sh()
    for r in rs: s += L(arc(r, -sp, sp), 4.5) + L(arc(r, 180 - sp, 180 + sp), 4.5)
    return s
def cog(R=40, n=8, h=14):
    p = []
    for i in range(n):
        a = i * 360 / n
        for da, r in ((-.27, R - 9), (-.17, R), (.17, R), (.27, R - 9)): p.append(P(r, a + da * 360 / n))
    return poly(*p) + rcirc(h)
SHURIKEN = 'M0 -44L10 -10L44 0L10 10L0 44L-10 10L-44 0L-10 -10Z' + rcirc(6)
BARRELS = O(circ(40), 5, .15) + ring_of(F(circ(8.5)), 6, 24, turn=False) + F(circ(5))
SKULL = 'M0 -38C-22 -38 -34 -24 -34 -6C-34 6 -28 12 -20 16V32H20V16C28 12 34 6 34 -6C34 -24 22 -38 0 -38Z'
SKULLF = F(SKULL + rcirc(9, -14, -4) + rcirc(9, 14, -4) + 'M0 6L-5 15H5Z', 1, 2) + F('M-11 36H-4V42H-11ZM-3 36H3V42H-3ZM4 36H11V42H4Z')
FOX = 'M-38 -42L-14 -22H14L38 -42C42 -14 34 6 18 20L0 42L-18 20C-34 6 -42 -14 -38 -42Z'
FOXF = F(FOX + 'M-22 -4L-6 6L-10 9C-16 9 -21 4 -22 -4ZM22 -4C21 4 16 9 10 9L6 6Z', 1, 2)
WOLF = 'M-30 -44L-14 -26H14L30 -44L34 -12L42 4L26 10L16 34L0 44L-16 34L-26 10L-42 4L-34 -12Z'
WOLFF = F(WOLF + 'M-22 -6L-7 4L-9 8L-18 4ZM22 -6L18 4L9 8L7 4ZM-6 28L0 36L6 28Z', 1, 2)
ONI = 'M-24 -18C-40 -20 -42 -34 -36 -46C-32 -36 -26 -32 -14 -30Q0 -34 14 -30C26 -32 32 -36 36 -46C42 -34 40 -20 24 -18C32 4 26 28 0 42C-26 28 -32 4 -24 -18Z'
ONIF = F(ONI + 'M-20 -8L-5 0L-8 6C-14 6 -19 0 -20 -8ZM20 -8C19 0 14 6 8 6L5 0ZM-13 18L-9 29L-5 21H5L9 29L13 18Z', 1, 2)
PAW = F('M0 -4C14 -4 28 14 24 28C21 38 10 34 0 34C-10 34 -21 38 -24 28C-28 14 -14 -4 0 -4Z') + F(circ(9, 0, 0)).at(-12, -26, 1.05) + F(circ(9)).at(12, -26, 1.05) + F(circ(8)).at(-32, -8) + F(circ(8)).at(32, -8)
CALTROP = F(poly((0, -44), (8, -2), (42, 30), (0, 16), (-42, 30), (-8, -2)), 1, 2) + F(poly((-5, 22), (5, 22), (0, 44)), 1, 1)
def burst(R=42, n=10, k=.55, a0=-90): return star(R, n, k, a0)
CASTLE = 'M-38 40V-6H-28V4H-18V-6H-6V4H6V-6H18V4H28V-6H38V40Z'
CRYST = lambda w, h: F(poly((0, -h), (w, -h * .55), (w * .75, h), (0, h * 1.12)), 1, 1) + F(poly((0, -h), (-w, -h * .4), (-w * .8, h), (0, h * 1.12)), .5, 1)
STAR5 = star(42, 5, .42)
BIRD = F('M0 -44C6 -40 8 -34 6 -27C10 -20 12 -16 12 -10C24 -14 38 -26 42 -40C48 -14 34 10 14 14L22 42L8 28L0 46L-8 28L-22 42L-14 14C-34 10 -48 -14 -42 -40C-38 -26 -24 -14 -12 -10C-12 -16 -10 -20 -6 -27C-8 -34 -6 -40 0 -44Z')
BARREL = F('M-42 2C-44 -10 -34 -15 -24 -15L26 -11V-17H36V13H26V7L-24 13C-34 13 -42 10 -42 2Z', 1, 2).at(0, -6, 1, -20)
WHEEL = O(circ(16, -8, 22), 5.5, .12) + F(circ(5, -8, 22))
def cannon(x=0, y=0, k=1): return [BARREL.at(x, y, k), WHEEL.at(x, y, k)]
CROSSH = L(circ(29), 5) + L('M0 -46V-20M0 46V20M-46 0H-20M46 0H20', 5)
def cup(): return F('M-34 14C-30 36 -14 44 0 44C14 44 30 36 34 14C24 28 12 31 0 31C-12 31 -24 28 -34 14Z', 1, 3)
def hand(): return (L('M-15 8V-22', 8.5) + L('M-5 4V-32', 8.5) + L('M5 4V-31', 8.5) + L('M15 8V-22', 8.5) + F('M-19 4H19V20C19 34 10 42 0 42C-10 42 -16 36 -19 26Z') + L('M-17 26L-32 6', 8.5))
def chev(n=2, w=15, y=0, g=13): return L(''.join(f'M{-w} {y+i*g+w*.7:g}L0 {y+i*g:g}L{w} {y+i*g+w*.7:g}' for i in range(n)), 6)
CROWN = F('M-34 22L-38 -20L-18 0L0 -32L18 0L38 -20L34 22Z', 1, 3) + L('M-32 33H32', 6)
RIFT = 'M4 -46C-4 -28 -16 -16 -12 0C-9 14 -10 28 -4 46C4 28 16 16 12 0C9 -14 10 -28 4 -46Z'
ECL = F(circ(42) + rcirc(30, 5, -5))
def rays(n, r0, r1, w=5, a0=-90): return L(''.join('M%.2f %.2fL%.2f %.2f' % (*P(r0, a0 + i * 360 / n), *P(r1, a0 + i * 360 / n)) for i in range(n)), w)
HEX = poly(*[P(17, 30 + 60 * i) for i in range(6)])
PETAL = 'M0 4C-16 -8 -16 -30 -6 -40L0 -33L6 -40C16 -30 16 -8 0 4Z'
WAVE = lambda y, a=1: L(f'M-42 {y}Q-31.5 {y-14} -21 {y}T0 {y}T21 {y}T42 {y}', 6, a)
SCYTHE = L('M18 44L-12 -34', 6) + F('M-18 -36C6 -48 34 -36 42 -6C28 -22 10 -26 -10 -22Z', 1, 3)
HOOK = L('M0 -40V18A16 16 0 0 1 -32 18', 6) + F('M-40 20L-32 4L-24 20Z', 1, 2)
BLADE = F('M0 -10C10 -34 -4 -44 -24 -44C-6 -36 -10 -20 -10 -4Z', 1, 2)
HOURG = L('M-26 -40H26M-26 40H26', 7) + O('M-19 -36C-19 -14 -4 -8 -4 0C-4 8 -19 14 -19 36H19C19 14 4 8 4 0C4 -8 19 -14 19 -36Z', 5, .15) + F('M-13 32C-10 20 0 18 0 14C0 18 10 20 13 32Z') + F('M-11 -20H11L0 -6Z')
def bars(*xs, h=17): return L(''.join(f'M{x} {-h}V{h}' for x in xs), 6, .55)      # the foes a shot goes through
def dart(l=40): return L(f'M0 {l/2}V{-l/2+8}', 6) + F(f'M0 {-l/2-5}L11 {-l/2+13}H-11Z', 1, 2)

def S(*layers): return list(layers)
def rung(*pts, r=9): 
    s = Sh()
    for x, y in pts: s += L(circ(r, x, y), 5)
    return s
ground = lambda y=42, w=34: L(f'M{-w} {y}H{w}', 5)

SYM = {
 # ---- A: barracks
 'yari': S(rung((-15, 15), (14, -14), r=12).dim(.6), spear(104).at(0, 0, 1, 45)),
 'bushi': S(spear(88).at(0, 0, 1, -38), KATANA.at(0, 0, 1.02, 38)),
 'mahou': S(hand().at(0, 10, .92), F(spark(13)).at(29, -30) + F(spark(8)).at(-30, -30)),
 'kyuba': S(L('M-18 -42C26 -30 26 30 -18 42', 6) + L('M-18 -42L-18 42', 2.5, .6), arrow(84).at(2, 0, 1, 90)),
 'kobo': S(F(cog(45, 8, .1)), O('M-17 -14H17V4C17 14 9 20 0 20C-9 20 -17 14 -17 4Z', 4, 0) + F(circ(5, -8, -2)) + F(circ(5, 8, -2))),
 'nagae': S(spear(88).at(-30, 0) + spear(88).at(-10, 0) + spear(88).at(10, 0) + spear(88).at(30, 0), F('M-42 8H42V20H-42Z', 1, 3)),
 'tetsugaki': S(spear(84).at(-24, 0, 1, -18) + spear(84).at(24, 0, 1, 18), spear(92), F(DROP).at(-20, 30, .3) + F(DROP).at(20, 30, .3)),
 'benkei': S(O(SHIELD).at(0, 0, 1.06), F(HEART).at(0, 0, .5)),
 'kushizashi': S(L('M-30 -26L-16 0L-30 26M-12 -26L2 0L-12 26M6 -26L20 0L6 26', 5, .55), spear(92).at(0, 0, 1.02, 90)),
 'teppo': S(*[bullet(.86).at(x, y) for x, y in ((-28, 7), (0, -4), (28, 7))]),
 'nagashino': S(*[bullet(.36).at(x, y) for y in (-30, 0, 30) for x in (-26, 0, 26)]),
 'maou': S(ONIF),
 'senhinawa': S(fan(bullet(.4), 5, 120, 2, 36), F(FLAME).at(0, 28, .4)),
 'jindaiko': S(waves(), drum()),
 'raiko': S(O(circ(40), 6), F(BOLT).at(0, 0, .74)),
 'gunzei': S(L('M-26 -44V44', 6) + F('M-20 -40H36L24 -18L36 4H-20Z', 1, 3), chev(2, 13, 14, 13).at(16, 0)),
 'chibyoshi': S(F(HEART), L('M-46 0H-18L-9 -16L6 18L14 0H46', 5)),
 'odachi': S(L(arc(40, -200, 60), 6, .55), SWORD.at(0, 0, 1.06, 40)),
 'senpu': S(*[BLADE.at(*P(6, a), 1, a) for a in (0, 90, 180, 270)]),
 'onikiri': S(ONIF.at(0, 0, .95), L('M-44 34L44 -34', 6)),
 'muramasa': S(O(DROP, 5, .15).at(0, 4, 1.02), SWORD.at(0, 5, .78, 180)),
 'shinobi': S(F(SHURIKEN).at(0, 0, 1, 20)),
 'iga': S(F(SHURIKEN).at(-18, -18, .52, 10) + F(SHURIKEN).at(24, -4, .44, 30) + F(SHURIKEN).at(-6, 28, .38, 50)),
 'koga': S(BOMB.at(-2, 5, 1), F(SHURIKEN).at(-6, 15, .42)),
 'hanzo': S(F('M0 -44C-28 -44 -38 -22 -36 2C-34 26 -18 38 0 44C18 38 34 26 36 2C38 -22 28 -44 0 -44Z' + 'M-28 -12Q0 -2 28 -12V4Q0 12 -28 4Z'), F('M-19 -7L-6 -1L-9 3C-14 3 -18 0 -19 -7ZM19 -7C18 0 14 3 9 3L6 -1Z')),
 'iai': S(O(circ(32), 5, .15), KATANA.at(0, 0, 1.12, 48)),
 'issen': S(L('M-44 -16H10M-36 18H22M-44 30H-6', 5, .55), KATANA.at(0, 0, 1.05, 82)),
 'niten': S(KATANA.at(0, 0, 1.04, -40, True), KATANA.at(0, 0, 1.04, 40)),
 'kougetsu': S(F(MOON), F(DROP).at(14, -6, .5)),
 'okarakuri': S(O(SHIELD).at(0, 0, 1.08), F(cog(24, 8, 8)).at(0, -1)),
 'fudo': S(ring_of(F(FLAME).at(0, 0, .26), 10, 38), F(SHIELD).at(0, 0, .56)),
 'jouki': S(F(cog(28, 8, 10)).at(0, 20), L('M-20 -14Q-28 -22 -20 -30T-20 -46M0 -16Q-8 -24 0 -32T0 -47M20 -14Q12 -22 20 -30T20 -46', 5)),
 'nio': S(O(SHIELD).at(-19, -4, .72), F(SHIELD).at(17, 6, .76)),
 'tetsubishi': S(CALTROP),
 'tetsugen': S(CALTROP.at(0, -22, .48), CALTROP.at(-25, 20, .48), CALTROP.at(25, 20, .48)),
 'jirai': S(rays(8, 18, 34, 7) + ring_of(F(circ(6)), 8, 37, turn=False), F(circ(23) + rcirc(8))),
 'tsuchigumo': S(L('M-10 -4L-28 -20L-30 -40M10 -4L28 -20L30 -40M-10 2L-34 -4L-44 -18M10 2L34 -4L44 -18M-10 8L-34 14L-42 32M10 8L34 14L42 32M-8 14L-24 28L-22 44M8 14L24 28L22 44', 4.5), F('M0 0C16 0 18 34 0 38C-18 34 -16 0 0 0Z') + F(circ(9, 0, -8))),
 'inugami': S(PAW.at(0, 2, 1.05)),
 'gunrou': S(WOLFF.at(-22, -16, .5) + WOLFF.at(22, -16, .5), WOLFF.at(0, 12, .7)),
 'okuriinu': S(F(MOON).at(-2, 0, 1.06), WOLFF.at(12, 2, .56)),
 'jigokuken': S(F(FLAME, .4).at(0, -2, 1.08), WOLFF.at(0, 12, .66)),
 'enjutsu': S(cup(), F(FLAME).at(0, -14, .7)),
 'raijutsu': S(cup(), F(BOLT).at(0, -14, .68)),
 'anjutsu': S(cup(), L(spiral(2, 27, 2.1, 90), 5.5).at(0, -16)),
 'gouen': S(F(FLAME).at(0, -12, .74), WAVE(30) + WAVE(43, .5)),
 'hiryu': S(F(FLAME).at(-25, 2, .5, -38) + F(FLAME).at(25, 2, .5, 38), F(FLAME).at(0, -8, .84), F('M-16 38H16L10 47H-10Z', 1, 2)),
 'tenka': S(L('M8 -20L34 -46M24 -6L46 -28M-10 -32L10 -46', 5, .6), F(STAR5).at(-8, 12, .74, 14)),
 'shiden': S(F(BOLT).at(-26, 4, .56, 14) + F(BOLT).at(26, 4, .56, -14), F(BOLT).at(0, 0, .98)),
 'kyurai': S(ring_of(F(BOLT).at(0, 0, .3), 4, 36, -45), F(circ(17))),
 'tenrai': S(F(CLOUD).at(0, -10, .96), F(BOLT).at(-20, 27, .36) + F(BOLT).at(2, 29, .38) + F(BOLT).at(23, 27, .36)),
 'chishio': S(F(DROP), spear(100).at(0, 0, .98, 52)),
 'kokuu': S(ECL.at(0, 0, .66), rays(12, 36, 45, 5)),
 'tamakui': S(SKULLF),
 'kikanju': S(BARRELS),
 'namari': S(*[bullet(.44).at(x, y, 1, 180) for x, y in ((-28, -22), (0, -28), (28, -22), (-15, 18), (15, 18))]),
 'shakunetsu': S(F(FLAME, .4).at(0, 0, 1.08), bullet(.7).at(0, 8)),
 'tekko': S(O('M-34 -30H34V8L22 18L10 6L0 18L-12 6L-22 18L-34 8Z', 5).at(0, -6), bullet(.86).at(0, 4)),
 'hiyatai': S(ROCKET.at(0, 0, 1.1, 40)),
 'renka': S(F(burst(20, 8)).at(-24, 22) + F(burst(20, 8)).at(24, 22), F(burst(28, 9)).at(0, -14)),
 'ryuga': S(F('M-42 -40C-20 -30 20 -30 42 -40C42 -24 34 -16 28 -14L20 14L10 -14H-10L-20 14L-28 -14C-34 -16 -42 -24 -42 -40Z', 1, 2), F('M-36 42C-20 34 20 34 36 42L28 24L14 28L6 6L0 27L-6 6L-14 28L-28 24Z', 1, 2)),
 'hinoumi': S(F(FLAME).at(-26, 2, .4) + F(FLAME).at(26, 2, .4), F(FLAME).at(0, -12, .62), WAVE(32) + WAVE(44, .5)),
 'sogeki': S(CROSSH + F(circ(5))),
 'ichigeki': S(CROSSH.at(0, 0, 1.04), SKULLF.at(0, 0, .48)),
 'kantsu': S(bars(-26, -8, 10), bullet(.46).at(30, 0, 1, 90), L('M-46 0H12', 5)),
 'takanome': S(O(EYE, 6, .15).at(0, 10, .95), F(circ(12, 0, 10)), L('M-44 -16L-6 -14L8 -20L40 -38', 7)),
 'denjiho': S(bars(-22, 0, 22, h=20), L('M-46 0H46', 8)),
 'kaminari': S(F(BOLT).at(-20, -24, .38, 20) + F(BOLT).at(14, -24, .38, 20) + F(BOLT).at(-6, 24, .38, 20) + F(BOLT).at(28, 24, .38, 20), L('M-46 0H46', 7)),
 'ougon': S(L('M-30 -34L-12 -14M30 -34L12 -14M-38 0H-16M38 0H16M-30 34L-12 14M30 34L12 14', 4.5, .6), F('M0 -48L12 -24L7 44H-7L-12 -24Z', 1, 1)),
 'choden': S(F(BOLT).at(0, -8, .82), F(circ(5.5, -28, 40)) + F(circ(5.5, 0, 42)) + F(circ(5.5, 28, 40))),
 # ---- B: shrine
 'kaen': S(F(FLAME).at(0, 0, 1.04), F(INFL).at(0, 0, .95)),
 'raiden': S(F(BOLT).at(0, 0, 1.02)),
 'shiki': S(ECL, F(circ(9, 5, -5)) + F(circ(5, 20, -19)).dim(.7)),
 'kagutsuchi': S(L('M-44 30C-44 48 44 48 44 30', 5), F(FLAME).at(-25, 8, .5) + F(FLAME).at(25, 8, .5), F(FLAME).at(0, -6, .84)),
 'kazan': S(F('M-46 42L-16 -6L-8 2L0 -6L8 2L16 -6L46 42Z', 1, 3), L('M0 -18V-42M-14 -20Q-18 -34 -30 -36M14 -20Q18 -34 30 -36', 5.5)),
 'gouka': S(L('M0 -4L-26 24M0 -4L26 24', 4.5, .5), F(FLAME).at(0, -20, .56), F(FLAME).at(-27, 22, .42) + F(FLAME).at(27, 22, .42)),
 'dabi': S(L('M-34 26L34 44M34 26L-34 44', 8), F(FLAME).at(0, -13, .74)),
 'kitsunebi': S(FOXF),
 'tamamo': S(fan(F('M0 -24C10 -10 8 10 0 24C-8 10 -10 -10 0 -24Z'), 9, 220, 6, 26), FOXF.at(0, 16, .56)),
 'yomeiri': S(L('M0 -46V-34', 4) + F('M-14 -34H14V-28H-14ZM-14 30H14V36H-14Z', 1, 2) + O('M-14 -22C-36 -14 -36 16 -14 24H14C36 16 36 -14 14 -22Z', 5), F(FLAME).at(0, 1, .4)),
 'kitsunetsuki': S(L(arc(42, -60, 215), 5.5) + F(poly((-46, -32), (-22, -30), (-38, -12))), FOXF.at(2, 2, .6)),
 'hoo': S(BIRD),
 'tensei': S(BIRD.at(0, 16, .62), F(spark(13)).at(0, -32) + F(spark(11)).at(-31, -24) + F(spark(11)).at(31, -24)),
 'amaterasu': S(ring_of(F(poly((-6, 5), (6, 5), (0, -10))), 12, 36), F(circ(23))),
 'kaijin': S(F(burst(38, 9)).at(0, -8), F(FLAME).at(0, -7, .34), F(circ(4, -34, 38)) + F(circ(5, -16, 42)) + F(circ(4, 2, 38)) + F(circ(5, 20, 42)) + F(circ(4, 36, 36))),
 'raijin': S(ring_of(F(circ(8)), 8, 37), F(BOLT).at(0, 0, .52)),
 'arashi': S(CROWN.at(0, -24, .56), F(BOLT).at(0, 20, .6) + F(BOLT).at(-29, 20, .42) + F(BOLT).at(29, 20, .42)),
 'raijuu': S(sum([F('M8 -44L-8 -10L2 -8L-14 40L16 -16L5 -18L16 -42Z', 1, 1).at(x, y, .88, 14) for x, y in ((-27, 2), (0, 0), (27, -2))], Sh())),
 'kaden': S(F('M-44 24H-32V42H-44ZM-26 12H-14V42H-26ZM-8 0H4V42H-8Z', .6, 2), F(BOLT).at(18, -6, .86)),
 'fujin': S(CRYST(9, 24).at(-24, 14, 1, -26) + CRYST(9, 24).at(24, 14, 1, 26), CRYST(14, 41).at(0, 0)),
 'kamikaze': S(ring_of(L('M0 0V-42M-9 -36L0 -27L9 -36M-8 -22L0 -14L8 -22', 4.5), 6, 0)),
 'tatsumaki': S(F(poly((0, -46), (20, 0), (12, 34), (0, 46), (0, -46))) + F(poly((0, -46), (-20, 0), (-12, 34), (0, 46)), .5), L('M-38 -20L-28 14M38 -20L28 14', 5)),
 'kamaitachi': S(rays(5, 24, 45, 5, -54), F(STAR5).at(0, 0, .84)),
 'ikazuchi': S(L('M0 -46V-36', 8) + F('M-30 -36H30V-14H-30Z', 1, 5), F(BOLT).at(0, 18, .62)),
 'takemikazuchi': S(F(BOLT).at(-31, 6, .5, 16) + F(BOLT).at(31, 6, .5, -16), SWORD.at(0, 0, 1, 180)),
 'kokurai': S(F(CLOUD).at(0, -8, 1.02), L('M-24 18L-32 30H-24L-32 44M0 18L-8 30H0L-8 44M24 18L16 30H24L16 44', 4.5)),
 'tenbatsu': S(L('M0 -42V38M-34 -28H34M-18 42H18', 5.5) + L('M-34 -28L-44 4M-34 -28L-24 4M34 -28L24 4M34 -28L44 4', 3) + F('M-47 6H-21C-22 20 -46 20 -47 6ZM21 6H47C46 20 22 20 21 6Z', 1, 1)),
 'ofuda': S(F(DROP), F(spark(14)).at(0, 13)),
 'daifuin': S(F(DROP).at(0, -18, .56), WAVE(20) + WAVE(33, .7) + WAVE(45, .4)),
 'juso': S(F(DROP).at(0, -22, .46), F(DROP).at(-23, 20, .46), F(DROP).at(23, 20, .46)),
 'taima': S(O(circ(41), 6, .15), F(DROP).at(0, 0, .6)),
 'tokiyomi': S(L('M-46 -14L-30 0L-46 14M46 -14L30 0L46 14', 5), F(RIFT).at(0, 0, 1)),
 'mannen': S(*[F('M0 -26C10 -30 10 -40 2 -46C20 -44 26 -30 16 -20Z', 1, 1).at(0, 0, 1, a) for a in range(0, 360, 60)], F(circ(19))),
 'makimodoshi': S(F(RIFT).at(-28, 12, .56) + F(RIFT).at(28, 12, .56), F(RIFT).at(0, -4, .9)),
 'shuuen': S(F(arc(40, 60, 235) + 'L0 0Z'), *[F(f'M{x-s} {y-s}H{x+s}V{y+s}H{x-s}Z') for x, y, s in ((4, -30, 6), (18, -14, 7), (30, -32, 4.5), (38, -8, 4.5), (24, 8, 5), (40, -44, 3), (12, -45, 3), (45, 10, 3), (38, 24, 3))]),
 'kagami': S(O(EYE, 6, .15), F(circ(13))),
 'sanshu': S(*[(O(EYE, 9, .15) + F(circ(13))).at(x, y, .5) for x, y in ((0, -25), (-25, 17), (25, 17))]),
 'shokou': S(HOURG),
 'kokukyou': S(L('M-34 -44H34M-34 44H34', 7), L('M-44 -10L-22 -34L4 34L26 -34L44 8', 5)),
 # ---- C: arsenal
 'tane': S(L('M-44 -15H-24M-46 0H-28M-44 15H-24', 5, .55), BULLET.at(9, 0, .92, 90)),
 'ozutsu': S(BOMB.at(-2, 5, 1)),
 'oyumi': S(L('M-44 6C-34 -24 34 -24 44 6', 6.5) + L('M-44 6L0 26L44 6', 3, .6), arrow(92, 5.5).at(0, 0)),
 'rensha': S(L(arc(43, -150, -30), 5) + L(arc(43, 30, 150), 5) + F(poly((44, -34), (42, -12), (26, -26))) + F(poly((-44, 34), (-42, 12), (-26, 26))), ring_of(F(circ(8)), 6, 20, turn=False)),
 'hyakutou': S(BARRELS.at(-18, -16, .62), BARRELS.at(18, 16, .62)),
 'ryusoku': S(ring_of(F(FLAME).at(0, 0, .3), 6, 34), ring_of(F(circ(5)), 6, 13, turn=False)),
 'tetsuu': S(L('M-40 -40L-4 26L26 -16', 5), F(poly((38, -34), (36, -8), (14, -23)), 1, 2), L('M-28 38H22', 6)),
 'odeppo': S(L(arc(40, -60, 60), 5) + L(arc(40, 120, 240), 5), BULLET.at(0, 2, 1.08)),
 'ippatsu': S(bars(-16, 4, 24).at(0, 0, 1, 90), L('M0 46V-10', 5), bullet(.56).at(0, -28)),
 'zenjubo': S(CROSSH.at(0, 4, .98), CROWN.at(0, 2, .42)),
 'raihou': S(F(BOLT).at(-29, 4, .5, 16) + F(BOLT).at(29, 4, .5, -16), BULLET.at(0, 2, 1.06)),
 'sanpatsu': S(F('M-10 44L-15 22H15L10 44Z', 1, 3), sum([F(circ(5.5, *P(r, a))).at(0, 34) for r, a in ((32, -112), (32, -90), (32, -68), (50, -122), (50, -101), (50, -79), (50, -58), (70, -108), (70, -90), (70, -72))], Sh())),
 'arare': S(sum([F(circ(r, x, y)) for x, y, r in ((0, 38, 5), (-12, 22, 5), (12, 22, 5), (-24, 5, 5.5), (0, 6, 5.5), (24, 5, 5.5), (-36, -14, 6), (-13, -13, 6), (13, -13, 6), (36, -14, 6), (-40, -36, 6), (-20, -35, 6), (0, -36, 6), (20, -35, 6), (40, -36, 6))], Sh())),
 'raimei': S(L(arc(30, -140, -40), 5.5).at(0, 26) + L(arc(48, -140, -40), 5.5).at(0, 26) + L(arc(66, -135, -45), 5.5).at(0, 26), F(BOLT).at(0, 14, .64)),
 'sange': S(ring_of(F(PETAL), 5, 3), F(circ(5))),
 'kunikuzushi': S(*cannon(3, 2, 1.06)),
 'boukoku': S(F('M-38 42V0H-28V10H-18V0H-8L0 12L-8 22L2 32L-2 42ZM10 42L14 32L6 22L14 12L12 0H18V10H28V0H38V42Z', 1, 2), F(FLAME).at(0, -24, .46)),
 'otomo': S(*cannon(-6, -20, .64), *cannon(8, 18, .64)),
 'namazu': S(L(arc(22, -170, -10), 5).at(0, 14) + L(arc(38, -165, -15), 5, .6).at(0, 14), L('M-46 22H-20L-12 34L0 20L10 36L20 22H46', 6)),
 'tetsuhau': S(L('M-40 38C-34 -30 14 -52 32 -4', 4.5, .55), BOMB.at(20, 14, .72)),
 'kouan': S(L('M0 -10L-26 18M0 -10V20M0 -10L26 18', 4.5, .55), F(circ(17, 0, -24)), F(circ(11, -29, 26)) + F(circ(11, 0, 32)) + F(circ(11, 29, 26))),
 'kokuen': S(F(CLOUD, .45).at(4, -12, .88), F(CLOUD).at(-2, 20, 1), F(circ(4.5, -18, 45)) + F(circ(4.5, 2, 45)) + F(circ(4.5, 22, 45))),
 'tentsui': S(L('M10 -14L38 -44M-8 -20L10 -44M22 4L46 -18', 6, .6), F(circ(23, -12, 14)) + L('M-46 42H26', 5)),
 'bohiya': S(ROCKET.at(-27, 10, .68) + ROCKET.at(27, 10, .68), ROCKET.at(0, -6, .86)),
 'karyu': S(F(FLAME, .4).at(0, 6, 1), ROCKET.at(0, -4, .92)),
 'hachinosu': S(*[O(HEX, 4.5, f).at(x, y, .92) for x, y, f in ((0, 0, 1), (0, -30, .2), (0, 30, .2), (26, -15, .2), (26, 15, 1), (-26, -15, 1), (-26, 15, .2))]),
 'shouten': S(L('M-36 20C-36 -52 26 -56 26 0', 5.5, .7), F(poly((10, -6), (42, -6), (26, 20)), 1, 2), WAVE(38)),
 'renki': S(fan(dart(58), 3, 70, 4, 60).at(0, 0, .84)),
 'yaarashi': S(ring_of(dart(26), 5, 30), F(circ(9))),
 'dokuya': S(arrow(92).at(-6, -6, 1, 45), F(DROP).at(22, 25, .42) + F(circ(4.5, 4, 38)) + F(circ(5.5, 38, 4))),
 'tetsuya': S(O('M-32 -6H32V18C28 32 12 40 0 44C-12 40 -28 32 -32 18Z', 5), arrow(92, 6)),
 'oishiyumi': S(bars(-20, 0, 20).at(0, 2, 1, 90), arrow(96, 5.5)),
 'ryusou': S(F(BOLT).at(-26, 2, .54) + F(BOLT).at(26, 2, .54), spear(94)),
 'haritsuke': S(L(circ(22), 6).at(0, 4), spear(90).at(0, -2, 1, 180), ground(45, 30)),
 'tametomo': S(F(burst(27, 9)).at(12, -14), arrow(84, 5.5).at(-6, 6, 1, 42)),
 'kusarigama': S(F(star(44, 12, .74) + rcirc(16)), F(circ(6))),
 'shinigami': S(SCYTHE),
 'kraken': S(ring_of(L('M0 0V-26C0 -44 22 -44 20 -28', 6), 4, 4), F(circ(9))),
 'hikishio': S(L(spiral(4, 41, 2.3, 0), 6), F(poly((52, -2), (30, -2), (41, 16)), 1, 1).at(-2, 0)),
}

def render(layers):
    acc, defs = '', 0
    for i, l in enumerate(layers):
        if acc:
            defs += 1
            acc = (f'<mask id="m{defs}" maskUnits="userSpaceOnUse" x="-50" y="-50" width="100" height="100"><path d="M-50 -50H50V50H-50Z" fill="#fff"/>{l.svg(GAP)}</mask>'
                   f'<g mask="url(#m{defs})">{acc}</g>')
        acc += l.svg()
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="-50 -50 100 100">{acc}</svg>\n'

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/ui/icons')
    for k in (sys.argv[2:] or SYM): open(os.path.join(out, f's_{k}.svg'), 'w').write(render(SYM[k]))
    print(len(SYM), 'symbols')
