#!/usr/bin/env python3
"""The opening story's score and sounds, made from nothing but numpy. Run: python3 tools/audio/story_sound.py [names...]
Writes assets/sfx/story/*.ogg (needs ffmpeg). Played by scripts/game/story.gd, which cues the score in five pieces, because the two
holds are as long as the player makes them:
  dawn, crickets, hush   the air of a morning, a night, and a night when nothing sings any more
  box_00..13  the winding: one note of the main theme per click of the key
  morning     from the moment he wakes: the theme on a music box, the valley opens round it, the key runs down (27.1 s to the stop)
  fall        from the key turning backwards: drone, drums, the drop to nine lanterns, the walk to your door (23.1 s)
  bell        Suzu and his bell, then the mist (17 s and a drone that waits for you)
  stand       your lantern: the theme's second half, the title on its highest note (4.14 s), home on D minor
The theme is the game's own (scripts/audio/music.gd): D minor, 4/4."""
import os, subprocess, sys, wave
import numpy as np
SR = 44100; TAU = 2 * np.pi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx/story")
rng = np.random.default_rng(41)
A = [(62, 3), (69, 1), (70, 1.5), (69, .5), (67, 2), (69, 3), (65, 1), (67, 1), (65, 1), (64, 2), (62, 3), (69, 1), (74, 2), (72, 1), (70, 1), (69, 4)]
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)
T = lambda s: np.arange(int(s * SR)) / SR

def fft_filter(x, gain):
    n = 1 << int(np.ceil(np.log2(len(x) + SR // 4))); X = np.fft.rfft(x, n); f = np.fft.rfftfreq(n, 1 / SR)
    return np.fft.irfft(X * gain(f), n)[:len(x)]
lowpass = lambda x, c, o=2: fft_filter(x, lambda f: 1 / np.sqrt(1 + (f / c) ** (2 * o)))
band = lambda x, c, q: fft_filter(x, lambda f: np.exp(-0.5 * (np.log2(np.maximum(f, 1) / c) * q) ** 2))
noise = lambda s: rng.standard_normal(int(s * SR))
def env(n, a, r):
    e = np.ones(n); a = min(n, int(a * SR)); r = min(n, int(r * SR))
    if a: e[:a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    if r: e[-r:] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(r) / r)
    return e

class Mix:
    def __init__(s, sec): s.dry = np.zeros((int(sec * SR), 2)); s.wet = np.zeros((int(sec * SR), 2))
    def add(s, x, at, g=1.0, pan=0.0, wet=0.3):
        i = int(at * SR); n = min(len(x), len(s.dry) - i)
        if n <= 0: return
        p = (pan + 1) * np.pi / 4; st = np.stack([x[:n] * np.cos(p), x[:n] * np.sin(p)], 1) * g
        s.dry[i:i + n] += st; s.wet[i:i + n] += st * wet
    def out(s, room=2.4, bright=4200):
        n = int(room * SR); t = np.arange(n) / SR; m = 1 << int(np.ceil(np.log2(len(s.dry) + n))); r = np.zeros_like(s.dry)
        for c in range(2):
            ir = lowpass(rng.standard_normal(n) * np.exp(-t * 6.0 / room) * np.minimum(1, t / 0.012), bright, 1); ir /= np.sqrt(np.sum(ir ** 2))
            r[:, c] = np.fft.irfft(np.fft.rfft(s.wet[:, c], m) * np.fft.rfft(ir, m), m)[:len(r)]
        return s.dry + r

# ---------------------------------------------------------------- instruments
def box(m, dur=3.0, bend=None):
    """a comb tooth of a music box"""
    t = T(dur); f = hz(m); ph = TAU * (f * t if bend is None else np.cumsum(bend(t)) / SR); y = 0
    for k, a, d in [(1, 1, 2.2), (2.003, .16, 3.4), (3.01, .10, 5), (5.42, .13, 9), (8.93, .05, 16)]:
        if f * k < 16000: y = y + a * np.sin(ph * k) * np.exp(-t * d * (f / 700) ** 0.35)
    tick = band(noise(0.02), 5200, 1.2) * np.exp(-T(0.02) * 300) * 0.25; y[:len(tick)] += tick
    return y * np.minimum(1, t / 0.002)
def koto(m, dur=2.6):
    t = T(dur); f = hz(m); y = 0
    for k in range(1, 13):
        if f * k < 12000: y = y + np.sin(TAU * f * k * np.sqrt(1 + 0.0003 * k * k) * t + k) * abs(np.sin(np.pi * k * 0.13)) / k ** 0.9 * np.exp(-t * (1.3 + 0.75 * k))
    return y * np.minimum(1, t / 0.0015)
def strings(m, dur, a=0.5, r=0.7, bright=1.0, trem=0.0):
    t = T(dur); f = hz(m); y = np.zeros(len(t))
    for v in range(5):
        det = 2 ** ((v - 2) * 4.5 / 1200); vb = 0.0035 * np.sin(TAU * (4.7 + 0.35 * v) * t + v * 1.7) * np.clip(t / 0.6, 0, 1); ph = np.cumsum(f * det * (1 + vb)) / SR * TAU + rng.uniform(0, TAU)
        for k in range(1, 15):
            if f * k > 9000: break
            y += np.sin(ph * k + v) / k * np.exp(-f * k / (1500 * bright))
    if trem: y *= 1 - trem * (0.5 + 0.5 * np.sin(TAU * 11 * t))
    return y * env(len(t), a, r) * 0.25
def brass(m, dur, a=0.09, r=0.3):
    t = T(dur); f = hz(m); e = env(len(t), a, r); sw = 0.45 + 0.55 * np.clip(t / (dur * 0.5), 0, 1); y = 0
    for d in (0.997, 1.0, 1.0035):
        for k in range(1, 18): y = y + np.sin(TAU * f * d * k * t + k * d) / k ** 0.6 * np.exp(-f * k / (220 + 900 * sw * e))
    return y * e * 0.14
def flute(m, dur, a=0.12, r=0.35):
    t = T(dur); f = hz(m); vb = np.cumsum(f * (1 + 0.007 * np.sin(TAU * 5.1 * t) * np.clip((t - 0.35) / 0.5, 0, 1) - 0.03 * np.exp(-t * 14))) / SR * TAU
    return (np.sin(vb) + 0.22 * np.sin(2 * vb) + 0.1 * np.sin(3 * vb) + 0.16 * band(noise(dur), f * 2, 2.5)[:len(t)]) * env(len(t), a, r) * 0.5
def taiko(g=1.0, f0=58, dur=1.3):
    t = T(dur); y = np.sin(TAU * np.cumsum(f0 * (1 + 1.3 * np.exp(-t * 26))) / SR) * np.exp(-t * 4.2) + 0.4 * np.sin(TAU * f0 * 1.63 * t) * np.exp(-t * 9)
    return (y + lowpass(noise(dur), 900) * np.exp(-t * 38) * 1.3) * g
def boom(dur=3.2):
    t = T(dur); return np.tanh((np.sin(TAU * np.cumsum(34 + 60 * np.exp(-t * 9)) / SR) * np.exp(-t * 1.6) + lowpass(noise(dur), 420) * np.exp(-t * 7) * 1.4) * 1.6) * 0.8
def drone(dur, m=26, rough=0.5):
    t = T(dur); y = 0
    for k, d in [(1, 1), (1, 1.006), (2, .999), (3, 1.002), (2 ** (1 / 12), 1)]:   # the last: a half step up, grinding against it
        y = y + np.sin(TAU * hz(m) * k * d * t + k) / k * (rough if k != int(k) else 1)
    return y * 0.35 + lowpass(noise(dur), 130) * 0.5 * (0.6 + 0.4 * np.sin(TAU * 0.23 * t))

# ---------------------------------------------------------------- the score
def morning():
    """bar = 3.333 s (72 BPM). wake 0, meadow 3.4, valley 9.4, night 18.9, the key slows 20.5, stops 23.1"""
    M = Mix(27.0); b = 60 / 72; at = 0.12
    for m, d in A: 
        if at < 20.0: M.add(box(m + 12, 3.2), at, 0.30, 0.1, 0.35); M.add(box(m + 24, 2.0), at, 0.05, 0.25, 0.5)
        at += d * b
        if m == 69 and d == 4: break
    # under it: broken chords on the box, then koto from the meadow, then strings as the valley opens
    CH = [(50, 57, 62, 65), (46, 53, 58, 62), (53, 57, 60, 65), (48, 55, 60, 64), (50, 57, 62, 65), (45, 52, 57, 61)]
    for i, c in enumerate(CH):
        t0 = 0.12 + i * 4 * b
        for k in range(8):
            n = c[[0, 1, 2, 3, 2, 1, 2, 3][k]]; tt = t0 + k * b / 2
            M.add(box(n + 12, 2.0), tt, 0.075, -0.3, 0.4)
            if tt > 4.3 and tt < 18.9: M.add(koto(n, 2.2), tt, 0.17 * min(1, (tt - 3) / 5), -0.45 + 0.3 * (k % 3), 0.3)
        if i >= 1: M.add(strings(c[0], 4 * b + 0.5, 0.7, 0.8, 0.7), t0, 0.22 * min(1, i / 3) * (0.5 if i == 5 else 1), -0.2, 0.4)
        if i >= 3:
            for n, p in ((c[1], -0.5), (c[2], 0.1), (c[3] + (12 if i < 4 else 0), 0.5)): M.add(strings(n, 4 * b + 0.5, 0.9, 0.9, 0.8), t0, 0.15 * (0.4 if i == 5 else 1), p, 0.5)
    for i, (m, d) in enumerate([(69, 3), (65, 1), (67, 1), (65, 1), (64, 2), (62, 3), (69, 1), (74, 2), (72, 1), (70, 1)]):   # the flute takes the tune over the valley
        at = 0.12 + 8 * b + sum(x[1] for x in [(69, 3), (65, 1), (67, 1), (65, 1), (64, 2), (62, 3), (69, 1), (74, 2), (72, 1), (70, 1)][:i]) * b
        if at > 9.5: M.add(flute(m + 12, d * b + 0.12), at, 0.105, 0.3, 0.7)
    # night: he plays on by himself, slower and lower, and the last note does not come
    x = 20.2; gap = 0.5
    for i, m in enumerate([62, 69, 70, 69, 67]):
        if x > 22.95: break
        dr = 1 - 0.012 * i ** 1.6; M.add(box(m + 12, 2.4, lambda t, f=hz(m + 12), dr=dr, i=i: f * dr * (1 - 0.02 * i * np.clip(t, 0, 1))), x, 0.26, 0.05, 0.45); x += gap; gap *= 1.38
    return M.out(2.6)

def fall():
    """he turns backwards 0, his eyes 1.6, he stands 2.2, the bell drops 2.6; the valley 7.1, the last of the thirty-two 14.5; the climb 16.1..23.1"""
    M = Mix(26.0); t = T(8.0)
    M.add(drone(16.6, 26) * env(int(16.6 * SR), 2.0, 1.4), 0.0, 0.33, 0, 0.3)
    for i, m in enumerate([69, 65, 69, 67, 69, 70, 69, 62]):   # the tune the wrong way round, each tooth sounding from its end
        y = box(m + 11, 0.62)[::-1] * env(int(0.62 * SR), 0.02, 0.01); M.add(y, 0.3 + i * 0.66, 0.17 * (1 - i * 0.06), (-1) ** i * 0.35, 0.6)
    M.add(band(noise(3.4), 300, 1.1) * np.linspace(0, 1, int(3.4 * SR)) ** 2.5, 3.7, 0.5, 0, 0.4)
    for n in (62, 63, 68): M.add(strings(n + 12, 3.0, 2.7, 0.1, 1.3, 0.7), 4.1, 0.11, (n - 64) * 0.12, 0.5)
    v = 7.1; b = 60 / 116
    M.add(boom(), v, 0.85, 0, 0.35); M.add(boom(), v + 1.5, 0.6, 0.1, 0.35)
    for i in range(int((14.5 - v) / (b / 2))):
        q = v + i * b / 2; k = i % 8; g = [1, 0, .45, .3, .8, 0, .55, .4][k]
        if g: M.add(taiko(g, 58 if k in (0, 4) else 82), q, 0.42 * (0.7 + 0.3 * i / 28), (-0.3, 0.3)[i % 2] * (k not in (0, 4)), 0.3)
        M.add(strings([38, 38, 45, 38, 46, 38, 45, 41][k], b / 2 * 0.95, 0.02, 0.06, 1.5), q, 0.26, -0.25, 0.25)
    for i, (m, d) in enumerate([(62, 3), (69, 1), (70, 2), (69, 2), (65, 2), (64, 2), (62, 2)]):
        q = v + sum(x[1] for x in [(62, 3), (69, 1), (70, 2), (69, 2), (65, 2), (64, 2), (62, 2)][:i]) * b
        if q < 14.4: M.add(brass(m - 12, d * b), q, 0.36, 0.2, 0.4); M.add(brass(m - 24, d * b), q, 0.36, -0.2, 0.3); M.add(strings(m + 12, d * b + 0.1, 0.05, 0.1, 1.4, 0.5), q, 0.17, 0.4, 0.5)
    M.add(boom(4.0), 14.6, 0.75, 0, 0.6)
    # nine lanterns: one cello, close
    for m, a, d in [(50, 16.4, 1.7), (57, 18.0, 0.7), (58, 18.6, 1.1), (57, 19.6, 0.5), (55, 20.0, 1.6), (57, 21.5, 2.6)]: M.add(strings(m, d + 0.25, 0.22, 0.4, 0.75), a, 0.42, -0.1, 0.55)
    M.add(strings(38, 7.0, 1.2, 1.6, 0.5), 16.4, 0.3, 0.2, 0.4)
    return M.out(3.0, 3600)

def bell():
    """his bell 0..8 (the box alone, a tooth missing); the mist 8..17; then a low hum that waits"""
    M = Mix(27.0); 
    for m, a, g in [(62, 0.5, 1), (69, 2.6, .8), (70, 3.5, .85), (69, 4.6, .7), (67, 5.1, .8), (69, 6.9, .55)]: M.add(box(m + 12, 3.4), a, 0.25 * g, 0.1, 0.6)
    M.add(strings(50, 7.4, 1.5, 1.8, 0.45), 1.4, 0.13, -0.3, 0.6); M.add(strings(57, 5.6, 1.5, 1.8, 0.45), 3.0, 0.09, 0.3, 0.6)
    d = drone(18.6, 26, 0.35) * env(int(18.6 * SR), 3.0, 5.0); M.add(d, 8.2, 0.24, 0, 0.3)
    M.add(strings(74, 6.5, 3.0, 2.0, 0.6), 9.0, 0.045, 0.4, 0.8); M.add(strings(75, 4.6, 3.0, 1.6, 0.6), 11.2, 0.035, -0.4, 0.8)
    f = hz(74)
    for m, a in [(62, 11.7), (65, 14.9)]: M.add(box(m + 12, 3.0, lambda t, f=hz(m + 12): f * 0.985 * (1 - 0.018 * np.clip(t, 0, 2))), a, 0.17, 0, 0.8)   # his own tune, gone flat
    return M.out(3.2, 3400)

def stand():
    """your lantern 0; bars of 2.069 s (116 BPM); the title on bar 3 (4.14 s); D minor from 8.28"""
    M = Mix(15.0); b = 60 / 116; bar = 4 * b
    M.add(taiko(1.0, 52, 1.8), 0, 0.6, 0, 0.5); M.add(boom(2.6), 0, 0.3, 0, 0.5)
    mel = [(74, 2), (74, 1), (76, 1), (76, 2), (72, 1), (76, 1), (77, 2), (76, 1), (74, 1), (69, 4), (74, 8)]; ch = [(46, 53, 58, 62), (48, 55, 60, 64), (50, 57, 62, 65), (50, 57, 60, 65), (38, 50, 57, 62)]
    at = 0.0
    for i, (m, d) in enumerate(mel):
        big = at >= 2 * bar - 0.01; L = d * b
        M.add(strings(m, L + 0.18, 0.09 if i else 0.4, 0.2, 1.3), at, 0.30 if big else 0.2, -0.25, 0.5); M.add(strings(m + 12, L + 0.18, 0.09, 0.2, 1.3), at, 0.16 if big else 0.05, 0.3, 0.6)
        if big: M.add(brass(m - 12, L + 0.1, 0.05, 0.4), at, 0.26, 0.2, 0.45)
        M.add(box(m + 12, 3.0), at, 0.16, 0.1, 0.4); at += L
    for i, c in enumerate(ch):
        q = i * bar; L = bar if i < 4 else 5.2
        for n, p in zip(c, (-0.4, -0.1, 0.2, 0.5)): M.add(strings(n, L + 0.3, 0.35 if i == 0 else 0.12, 0.4 if i < 4 else 3.0, 0.9 + 0.1 * i), q, 0.16 + 0.03 * min(i, 3), p, 0.45)
        M.add(strings(c[0] - 12 if c[0] > 40 else c[0], L + 0.2, 0.1, 0.3 if i < 4 else 3.0, 0.9), q, 0.3, 0, 0.3)
        if i < 4:
            for k in range(8): M.add(koto(c[[0, 1, 2, 3, 2, 3, 1, 2][k]] + 12, 1.6), q + k * b / 2, 0.15, -0.5 + k * 0.14, 0.35)
            for k, g in [(0, 1), (2, .5), (3, .35)] if i < 2 else [(0, 1), (1.5, .5), (2, .8), (3, .5), (3.5, .6)]: M.add(taiko(g, 56 if k in (0, 2) else 80), q + k * b, 0.24 + 0.09 * i, (-0.3, 0.3)[int(k) % 2], 0.35)
    M.add(boom(3.6), 2 * bar, 0.6, 0, 0.5); M.add(taiko(1, 50, 2), 4 * bar, 0.6, 0, 0.6); M.add(boom(3.6), 4 * bar, 0.4, 0, 0.6)
    y = M.out(3.0, 5200); n = len(y); y[-int(3 * SR):] *= np.linspace(1, 0, int(3 * SR))[:, None]
    return y

# ---------------------------------------------------------------- sounds
def one(y, wet=0.15, room=0.8, tail=0.5):
    M = Mix(len(y) / SR + tail); M.add(y, 0, 1, 0, wet); return M.out(room, 5000)
def crotal(f=2350, dur=0.9):
    y = np.zeros(int(dur * SR))
    for at, g in [(0, 1), (0.055, .55), (0.13, .35), (0.21, .2)]:
        t = T(dur - at); z = sum(a * np.sin(TAU * f * k * t + k) * np.exp(-t * d) for k, a, d in [(1, 1, 9), (1.52, .6, 12), (2.31, .4, 17), (3.17, .22, 26)]); y[int(at * SR):][:len(z)] += z * g
    return y
def bleat(dur=0.75, f0=470):
    t = T(dur); f = f0 * (1 + 0.10 * np.sin(np.pi * np.clip(t / dur, 0, 1)) - 0.16 * (t / dur) ** 2) * (1 + 0.035 * np.sin(TAU * 8.6 * t)); ph = np.cumsum(f) / SR * TAU; y = 0
    for k in range(1, 16):
        w = sum(a * np.exp(-0.5 * ((f0 * k - c) / q) ** 2) for c, q, a in [(620, 190, 1), (1750, 260, .75), (2700, 380, .4)]) + 0.03; y = y + np.sin(ph * k) * w
    am = 0.72 + 0.28 * np.sin(TAU * 8.6 * t + 0.6); y = y * am * env(len(t), 0.05, 0.2)
    return y + 0.05 * np.sin(TAU * f0 * 5.4 * t) * np.exp(-t * 6)   # a little brass in the throat
def lampon():
    t = T(0.6); return band(noise(0.6), 620, 1.4) * np.exp(-((t - 0.09) / 0.07) ** 2) * 2.2 + 0.22 * np.sin(TAU * 880 * t) * np.exp(-t * 8) * np.minimum(1, t / 0.02) + 0.1 * np.sin(TAU * 1318 * t) * np.exp(-t * 11) * np.minimum(1, t / 0.03)
def snuff():
    t = T(0.45); return lowpass(noise(0.45), 1500) * np.exp(-t * 16) * np.minimum(1, t / 0.008) * 1.4 + 0.5 * np.sin(TAU * (150 * t - 90 * t * t)) * np.exp(-t * 15)
def grind():
    y = np.zeros(int(0.5 * SR))
    for i in range(7):
        t = T(0.12); z = sum(np.sin(TAU * f * (1 + 0.04 * rng.standard_normal()) * t) * np.exp(-t * d) * a for f, d, a in [(310, 40, 1), (742, 55, .8), (1930, 80, .5), (3300, 120, .25)]) + band(noise(0.12), 2400, 1) * np.exp(-t * 60)
        i0 = int((0.02 + 0.045 * i + 0.004 * i * i) * SR); y[i0:i0 + len(z)] += z[:len(y) - i0] * (0.5 + 0.5 * i / 6)
    return y + band(noise(0.5), 480, 2.5) * env(len(y), 0.05, 0.25) * 0.9
def step(): t = T(0.3); return lowpass(noise(0.3), 420) * np.exp(-t * 26) * 1.6 + band(noise(0.3), 1700, 1) * np.exp(-((t - 0.045) / 0.03) ** 2) * 0.5
def hoof(): t = T(0.3); return np.sin(TAU * np.cumsum(120 + 170 * np.exp(-t * 60)) / SR) * np.exp(-t * 26) + 0.35 * np.sin(TAU * 2100 * t) * np.exp(-t * 90) + 0.25 * np.sin(TAU * 3470 * t) * np.exp(-t * 70)
def tread():
    M = Mix(16.0); n = 16.0; t = T(n); e = np.clip(t / 7.0, 0, 1) ** 1.5 * np.clip((n - t) / 6.0, 0, 1)
    M.add(lowpass(noise(n), 85, 3) * (0.6 + 0.4 * np.sin(TAU * 3.1 * t) ** 2) * e * 3.0, 0, 1, 0, 0.2)
    for i in range(110):
        at = rng.uniform(0.4, 14.5); f = rng.choice([380, 520, 610, 890]); z = T(0.22); M.add((np.sin(TAU * f * z) + 0.6 * np.sin(TAU * f * 2.76 * z)) * np.exp(-z * 34), at, 0.10 * min(1, at / 6) * min(1, (16 - at) / 6), rng.uniform(-0.9, 0.9), 0.9)
    return M.out(1.8, 1400)

def breeze(n, c=420, lo=0.35):
    t = T(n); g = lo + (1 - lo) * np.interp(t, np.linspace(0, n, max(4, int(n / 1.7))), rng.uniform(0, 1, max(4, int(n / 1.7)))); return band(noise(n), c, 0.9) * g
def chirp(kind):
    """one call of a small bird"""
    if kind == 0:   # a bush warbler: one long pure note, then a flourish
        a = T(0.85); b = T(0.3); y = np.sin(TAU * 1720 * a) * env(len(a), 0.35, 0.03); f = 2300 + 1500 * np.sin(np.pi * b / 0.3) * np.where(b < 0.12, 1, 0.45); return np.concatenate([y * 0.7, np.sin(TAU * np.cumsum(f) / SR) * env(len(b), 0.02, 0.08)])
    out = []; k = rng.integers(3, 7); f0 = rng.uniform(3300, 4700)
    for i in range(k): d = rng.uniform(0.045, 0.08); t = T(d); out += [np.sin(TAU * np.cumsum(f0 * (1 + rng.uniform(-0.22, 0.22) * t / d)) / SR) * env(len(t), d / 3, d / 2), np.zeros(int(rng.uniform(0.03, 0.07) * SR))]
    return np.concatenate(out)
def dawn():
    n = 26.0; M = Mix(n); e = env(int(n * SR), 0.8, 5.0); M.add(breeze(n) * e, 0, 0.5, -0.2, 0); M.add(breeze(n, 900) * e, 0, 0.25, 0.4, 0)
    for at, k, p, g in [(1.0, 0, 0.45, 0.9), (2.9, 1, -0.6, 0.45), (4.3, 1, 0.2, 0.3), (5.6, 0, -0.35, 0.6), (7.6, 1, 0.7, 0.4)] + [(rng.uniform(9, 23), 1, rng.uniform(-0.8, 0.8), rng.uniform(0.15, 0.4)) for _ in range(9)] + [(14.0, 0, 0.5, 0.4)]: M.add(chirp(k), at, 0.5 * g, p, 1.1)
    return M.out(1.6, 5200)
def crickets():
    n = 14.0; M = Mix(n)
    for f, r, p, g, ph in [(4350, 2.6, -0.5, 1, 0), (4620, 2.9, 0.6, 0.7, 1.3), (3900, 2.2, 0.1, 0.45, 2.0)]:
        t = T(n); trill = np.clip(np.sin(TAU * 27 * t), 0, 1) ** 1.5; call = np.clip(np.sin(TAU * r / 2 * t + ph) * 3 - 0.6, 0, 1); M.add(np.sin(TAU * f * t) * trill * call * env(len(t), 0.7, 0.4), 0, 0.3 * g, p, 0.5)
    M.add(breeze(n, 300) * env(int(n * SR), 0.5, 0.4), 0, 0.25, 0, 0); return M.out(1.2, 5000)
def hush():
    n = 16.0; M = Mix(n); e = env(int(n * SR), 0.5, 4.0); M.add(breeze(n, 260, 0.5) * e, 0, 0.8, 0, 0.2); M.add(breeze(n, 640, 0.1) * e, 0, 0.35, -0.3, 0.3); return M.out(1.5, 2400)

SCORE = {"dawn": (dawn, -33), "crickets": (crickets, -35), "hush": (hush, -36), "morning": (morning, -21), "fall": (fall, -19), "bell": (bell, -26), "stand": (stand, -18)}
SOUNDS = {"bell_ring": lambda: one(crotal(), 0.25), "bleat": lambda: one(bleat(), 0.2), "lamp": lambda: one(lampon(), 0.3), "snuff": lambda: one(snuff(), 0.2), "grind": lambda: one(grind(), 0.3),
          "step": lambda: one(step(), 0.1), "hoof": lambda: one(hoof(), 0.35), "tread": tread}
notes = [m for m, _ in A[:14]]
for i, m in enumerate(notes): SOUNDS["box_%02d" % i] = lambda m=m: one(box(m + 12, 2.6), 0.4, 1.6, 0.8)

def save(name, y, lufs=None, peak=0.5):
    raw = "/tmp/story_%s.wav" % name; k = peak / max(1e-9, np.abs(y).max()); w = wave.open(raw, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(y * k * (1.9 if lufs else 1), -1, 1) * 32000).astype("<i2").tobytes()); w.close(); g = 0.0
    if lufs is not None:
        r = subprocess.run(["ffmpeg", "-hide_banner", "-i", raw, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
        i = float(r.rsplit("I:", 1)[1].split("LUFS")[0]); g = lufs - i
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw, "-af", "volume=%.2fdB,alimiter=limit=0.89:level=false" % g, "-c:a", "libvorbis", "-q:a", "4" if lufs else "3", os.path.join(OUT, name + ".ogg")], check=True); os.remove(raw)
    print(name, "%.1f s" % (len(y) / SR), "gain %.1f dB" % g)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True); want = sys.argv[1:]
    for n, (f, l) in SCORE.items():
        if not want or n in want: save(n, f(), l)
    for n, f in SOUNDS.items():
        if not want or n in want or ("box" in want and n.startswith("box")): save(n, f())
