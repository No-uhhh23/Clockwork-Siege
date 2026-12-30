#!/usr/bin/env python3
"""The tower and vow symbols that once showed a face, an eye, a skull or a crystal (Noah, Dec 30, 2026: none of those on towers), drawn as blades,
claws, fire and iris shutters instead. usage: python3 tools/ui/faceless_icons.py   (writes assets/ui/icons/<name>.svg; then run Godot's --import)"""
import math, os
OUT = os.path.join(os.path.dirname(__file__), '../../assets/ui/icons')
R = math.radians
f = lambda v: ('%.2f' % v).rstrip('0').rstrip('.')
def P(d, tr='', op='', w=2): return f'<path d="{d}" fill="#fff" fill-rule="evenodd" stroke="#fff" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"{" opacity=" + chr(34) + op + chr(34) if op else ""}{" transform=" + chr(34) + tr + chr(34) if tr else ""}/>'
def L(d, w=6, tr='', op=''): return f'<path d="{d}" fill="none" stroke="#fff" stroke-width="{f(w)}" stroke-linejoin="round" stroke-linecap="round"{" opacity=" + chr(34) + op + chr(34) if op else ""}{" transform=" + chr(34) + tr + chr(34) if tr else ""}/>'
def ring(r, w=6, x=0, y=0, op=''): return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="none" stroke="#fff" stroke-width="{f(w)}"{" opacity=" + chr(34) + op + chr(34) if op else ""}/>'
def dot(r, x=0, y=0): return f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="#fff"/>'
def cut(under, over, w=8):   # `over` lies on `under` with a clear gap round it
    k = over.replace('#fff', '#000')
    for a in ('stroke-width="2"',): k = k.replace(a, f'stroke-width="{w + 2}"')
    return f'<mask id="m" maskUnits="userSpaceOnUse" x="-50" y="-50" width="100" height="100"><path d="M-50 -50H50V50H-50Z" fill="#fff"/>{k}</mask><g mask="url(#m)">{under}</g>{over}'
def arc(r, a, b): return f'M{f(r * math.cos(R(a)))} {f(r * math.sin(R(a)))}A{f(r)} {f(r)} 0 {int(abs(b - a) > 180)} {int(b > a)} {f(r * math.cos(R(b)))} {f(r * math.sin(R(b)))}'
def scythe(r0, r1, a, w, bend=55):   # a hooked blade out from the middle, its point trailing round
    p = lambda r, d: (r * math.cos(R(a + d)), r * math.sin(R(a + d))); q = lambda t: f'{f(t[0])} {f(t[1])}'
    return f'M{q(p(r0, -w))}Q{q(p(r1 * 0.86, -w * 0.4))} {q(p(r1, bend))}Q{q(p(r1 * 0.62, bend * 0.62))} {q(p(r0, w))}Z'
FLAME = 'M2 -45C18 -26 29 -9 29 12C29 32 16 44 0 44C-16 44 -29 32 -29 13C-29 1 -22 -7 -18 -19C-12 -14 -9 -9 -7 -4C-3 -17 -5 -31 2 -45Z'
FLAME_IN = FLAME + 'M1 6C8 14 12 20 12 27C12 34 7 38 0 38C-7 38 -12 34 -12 27C-12 20 -5 16 1 6Z'
CLAW = 'M7 -44C-3 -20 -7 8 -13 44C2 18 11 -12 7 -44Z'       # one torn slash
def claws(tr=''): return ''.join(P(CLAW, f'{tr} translate({x} {y}) scale({s})') for x, y, s in ((-27, 5, 0.82), (3, 0, 1), (31, 5, 0.82)))
HORN = 'M8 22C24 18 40 2 38 -40C30 -14 20 -6 6 -2Z'
MOON = 'M12 -42A42 42 0 1 0 42 14A34 34 0 1 1 12 -42Z'
wheel = lambda n, r0, r1, w, bend=55, a0=0: ''.join(P(scythe(r0, r1, a0 + i * 360 / n, w, bend)) for i in range(n))
def iris(r, n=6, x=0, y=0, w=6):
    s = ring(r, w, x, y); o = r * 0.36
    for i in range(n):
        a = i * 360 / n; s += L(f'M{f(x + r * math.cos(R(a)))} {f(y + r * math.sin(R(a)))}L{f(x + o * math.cos(R(a + 82)))} {f(y + o * math.sin(R(a + 82)))}', w * 0.75)
    return s
spear = 'M0 -46L13 -20L5 -10H-5L-13 -20Z'
feather = lambda s, y, l, a: P(f'M0 0C{l * 0.4} -9 {l * 0.8} -9 {l} -14C{l * 0.85} 0 {l * 0.4} 8 0 7Z', f'scale({s} 1) translate(8 {y}) rotate({a})')
I = {
  's_kitsunebi': P(FLAME_IN, 'translate(0 8) scale(.6)') + ''.join(P(FLAME, f'rotate({a}) translate(0 -37) scale(.24)') for a in (-100, -60, -20, 20, 60, 100)),
  's_tamamo': ''.join(P('M0 0C-9 -14 -6 -30 0 -44C6 -30 9 -14 0 0Z', f'translate(0 26) rotate({a}) translate(0 -13) scale({.8 if k % 2 else .74} {.98 if k % 2 else .8})') for k, a in enumerate(range(-88, 89, 22))) + dot(8, 0, 26),
  's_kitsunetsuki': L(arc(40, -60, 215), 6) + P('M-6 -14L10 0L-10 6Z', 'translate(-32 -27) rotate(-60)') + P(FLAME, 'translate(0 2) scale(.55)'),
  's_hoo': P(spear) + L('M0 -10V44', 8) + ''.join(feather(s, y, l, a) for s in (-1, 1) for y, l, a in ((4, 40, -38), (16, 36, -20), (28, 28, -2))),
  's_tensei': ''.join(P(spear, f'translate(0 34) rotate({a}) translate(0 -32) scale(.72)') + L('M0 -10V-40', 6, f'translate(0 40) rotate({a})') for a in (-38, 0, 38)) + P(FLAME, 'translate(0 32) scale(.34)'),
  's_fujin': wheel(5, 13, 45, 20) + ring(8, 6),
  'fujin': wheel(3, 12, 42, 24, 75, -90) + dot(6),
  's_tatsumaki': ''.join(P('M-4 4C-6 -20 8 -42 40 -40C20 -30 10 -16 8 6Z', f'rotate({a})') + L('M0 2L-14 24', 7, f'rotate({a})') for a in (0, 180)),
  's_kagami': iris(42), 'kagami': iris(40, 5),
  's_sanshu': iris(20, 5, 0, -26, 4.5) + iris(20, 5, -25, 19, 4.5) + iris(20, 5, 25, 19, 4.5),
  's_tamakui': P(FLAME, 'translate(0 2) scale(.4)') + ''.join(P('M-14 -20C-24 -26 -26 -38 -12 -47C-12 -36 0 -30 16 -30C6 -20 -4 -17 -14 -20Z', f'rotate({a})') for a in (0, 120, 240)),
  's_ryuga': ''.join(P('M-9 -20C-10 4 -4 24 6 42C10 20 12 0 9 -20Z', f'translate({x} {y}) scale({s})') for x, y, s in ((-31, -4, .8), (-10, 0, 1), (12, 0, 1), (33, -4, .8))) + L('M-42 -34H42', 9),
  's_ichigeki': ring(31, 6) + ''.join(L('M0 -46V-26', 6, f'rotate({a})') for a in (0, 90, 180, 270)) + P('M0 -20C8 -12 8 -4 8 4V16H-8V4C-8 -4 -8 -12 0 -20Z'),
  's_takanome': ring(22, 6, 14, 0) + dot(6, 14, 0) + ''.join(P('M0 0C-14 -10 -28 -10 -40 -20C-34 -2 -18 8 0 8Z', f'translate(-10 {y}) rotate({a}) scale({s})') for y, a, s in ((-14, 22, .9), (2, 0, .95), (18, -22, .9))),
  's_maou': P(HORN) + P(HORN, 'scale(-1 1)') + L('M-16 33H16', 9) + P(FLAME, 'translate(0 -14) scale(.4)'),
  's_onikiri': cut(P(HORN, 'translate(0 8)') + P(HORN, 'translate(0 8) scale(-1 1)') + P('M-16 34H16L0 48Z'), P('M0 -48L6 -38V22H-6V-38Z') + P('M-15 22H15V28H-15Z')),
  's_hanzo': cut(P(MOON, 'translate(2 2)', '.6'), P('M0 -44L11 -8L4 4H-4L-11 -8Z', 'translate(6 -2) rotate(28)') + L('M0 4V26', 6, 'translate(6 -2) rotate(28)') + ring(6, 5, -11, 28)),
  's_tsuchigumo': ''.join(L('M0 0V-46', 4, f'rotate({a})') for a in range(0, 360, 45)) + ''.join(L(''.join(f'{"M" if i == 0 else "Q" + f(r * .74 * math.cos(R(i * 45 - 22.5))) + " " + f(r * .74 * math.sin(R(i * 45 - 22.5))) + " "}{f(r * math.cos(R(i * 45)))} {f(r * math.sin(R(i * 45)))}' for i in range(9)), 4) for r in (15, 28, 41)),
  's_gunrou': claws(), 's_okuriinu': cut(P(MOON, '', '.6'), claws('translate(12 8) scale(.62)')), 's_jigokuken': cut(P(FLAME, '', '.6'), claws('translate(0 12) scale(.5)')),
  's_kobo': P('M-6 -46H6L8 -35L16 -31L26 -38L35 -28L29 -19L32 -10L44 -7V7L32 10L29 19L35 28L26 38L16 31L8 35L6 46H-6L-8 35L-16 31L-26 38L-35 28L-29 19L-32 10L-44 7V-7L-32 -10L-29 -19L-35 -28L-26 -38L-16 -31L-8 -35Z' + 'M0 -19A19 19 0 1 0 0 19A19 19 0 1 0 0 -19Z') + dot(9),
  's_tokiyomi': wheel(6, 12, 45, 12, 80) + ring(5, 5),
  's_makimodoshi': L(arc(38, -50, 200), 7) + P('M-14 -4L10 -10L4 14Z', 'translate(-32 -16) rotate(20)') + wheel(3, 5, 24, 26, 80, -90),
  's_ougon': P('M0 -47L12 -22L6 -10H-6L-12 -22Z') + L('M0 -10V45', 7) + ''.join(L(d, 5) for d in ('M-20 -26L-38 -34', 'M-19 -10H-40', 'M-20 6L-38 14', 'M20 -26L38 -34', 'M19 -10H40', 'M20 6L38 14')),
}
I['okarakuri'] = I['s_kobo']
for n, body in I.items():
    s = 128 if not n.startswith('s_') else 512
    open(os.path.join(OUT, n + '.svg'), 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{s}" height="{s}" viewBox="-50 -50 100 100">{body}</svg>')
print(len(I), 'symbols')
