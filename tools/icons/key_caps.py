#!/usr/bin/env python3
"""The key caps and mouse buttons the prompts show: python3 tools/icons/key_caps.py   (needs: pip install fonttools brotli)
Writes assets/ui/keys/<id>.svg (Kit.key_id gives a key's id), 144 px high so they stay sharp at 4K. Ivory caps with dark letters: they
read on grass, sky and dark panels alike. Letters are outlines of the game's own serif, so no font is needed to draw them.
After a change run godot --headless --import."""
import os
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = os.path.join(ROOT, 'assets', 'ui', 'keys')
FONT = TTFont(os.path.join(ROOT, 'assets', 'ui', 'fonts', 'clockwork_serif_normal_700.woff'))
GS, CMAP, UPM = FONT.getGlyphSet(), FONT.getBestCmap(), FONT['head'].unitsPerEm
CAPH = 0.70   # a capital's height in ems, near enough; every word is centred on it
H = 144

FACE, SIDE, EDGE, INK, LIT = '#f6ead0', '#a98a55', '#2a1a0e', '#24160c', '#e0452f'

def words(t, size):
    """an outline of t, its left end at x 0 and its baseline at y 0, and its width"""
    k = size / UPM; x = 0; d = ''
    for ch in t:
        g = GS[CMAP[ord(ch)]]; p = SVGPathPen(GS, ntos=lambda v: f'{v:.1f}'.rstrip('0').rstrip('.'))
        g.draw(TransformPen(p, (k, 0, 0, -k, x, 0))); d += p.getCommands(); x += g.width * k
    return d, x

def svg(w, body): return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:g}" height="{H}" viewBox="0 0 {w:g} {H}">{body}</svg>\n'

def cap(w):
    return (f'<rect x="4" y="4" width="{w-8:g}" height="136" rx="26" fill="{EDGE}"/>'
            f'<rect x="11" y="11" width="{w-22:g}" height="122" rx="20" fill="{SIDE}"/>'
            f'<rect x="11" y="11" width="{w-22:g}" height="106" rx="20" fill="{FACE}"/>')

def key(t, size=None):
    size = size or (104 if len(t) == 1 else 74)
    d, tw = words(t, size)
    w = max(H, round(tw + 62))
    b = BoundsPen(GS)
    for ch in t: GS[CMAP[ord(ch)]].draw(b)
    mid = 64 + (CAPH * size / 2 if len(t) > 1 else (b.bounds[1] + b.bounds[3]) / 2 * size / UPM)
    return svg(w, cap(w) + f'<path transform="translate({(w - tw) / 2:.1f} {mid:.1f})" fill="{INK}" d="{d}"/>')

def arrow(deg):
    return svg(H, cap(H) + f'<path transform="translate(72 64) rotate({deg})" fill="{INK}" d="M0 -36L32 2H11V34H-11V2H-32Z"/>')

def mouse(lit):
    """a mouse from above: the button to press is red ("l", "r"), or the wheel ("w"); "" for moving it: arrows both ways"""
    x = 34 if lit == '' else 0
    w = 108 + 2 * x
    o = f'M{x+54} 6C{x+84} 6 {x+100} 28 {x+100} 58V86C{x+100} 118 {x+82} 138 {x+54} 138C{x+26} 138 {x+8} 118 {x+8} 86V58C{x+8} 28 {x+24} 6 {x+54} 6Z'
    s = f'<path d="{o}" fill="{FACE}" stroke="{EDGE}" stroke-width="9"/>'
    if lit == 'l': s += f'<path d="M{x+50} 11C{x+25} 12 {x+13} 32 {x+13} 58V62H{x+50}Z" fill="{LIT}"/>'
    if lit == 'r': s += f'<path d="M{x+58} 11C{x+83} 12 {x+95} 32 {x+95} 58V62H{x+58}Z" fill="{LIT}"/>'
    s += f'<path d="M{x+54} 8V66M{x+10} 66H{x+98}" stroke="{EDGE}" stroke-width="7" fill="none"/>'
    s += f'<rect x="{x+44}" y="24" width="20" height="34" rx="10" fill="{LIT if lit == "w" else FACE}" stroke="{EDGE}" stroke-width="7"/>'
    if lit == '':
        s += ''.join(f'<path d="{d}" fill="{FACE}" stroke="{EDGE}" stroke-width="6" stroke-linejoin="round"/>' for d in ('M4 74L28 54V94Z', f'M{w-4} 74L{w-28} 54V94Z'))
    return svg(w, s)

def main():
    os.makedirs(OUT, exist_ok=True)
    out = {c.lower(): key(c) for c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'}
    for t in ('Enter', 'Space', 'Shift', 'Tab', 'Esc', 'Ctrl', 'Alt', 'Backspace'): out[t.lower()] = key(t)
    out['1-0'] = key('1–0', 84); out['backquote'] = key('`')
    for i, n in enumerate(('up', 'right', 'down', 'left')): out[n] = arrow(90 * i)
    out.update(lmb=mouse('l'), rmb=mouse('r'), wheel=mouse('w'), mouse=mouse(''))
    for n, s in out.items():
        with open(os.path.join(OUT, n + '.svg'), 'w') as f: f.write(s)
    print(len(out), 'caps')

main()
