"""Render the score: python3 bake.py <out dir> [id ...]   (ids: the realms, the bosses, "cues", "stings"; default all).
Writes float wavs of every stem; pack.py turns them into the game's Ogg files."""
import json, os, sys, time
from concurrent.futures import ProcessPoolExecutor
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
# how loud each layer sits (LUFS), so that calm < +drive < +war < +epic climbs about 11 dB
TARGET = {"calm": -25.0, "drive": -22.5, "war": -18.0, "epic": -17.0, "b0": -15.5, "b1": -18.5, "b2": -19.5}
EQ = {"calm": dict(hp=35, high=4, pres=1), "drive": dict(hp=36, low=-2, high=6, pres=5), "war": dict(hp=32, low=-3.5, high=7, pres=7),
      "epic": dict(hp=45, low=-2.0, high=8, pres=6), "b0": dict(hp=32, low=-3, high=7, pres=7), "b1": dict(hp=70, high=6, pres=4), "b2": dict(hp=40, low=-3, high=5, pres=4)}


def lufs(y):
    """Gated loudness (BS.1770) of a (2, n) signal."""
    sos1 = np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1.0, -1.69065929318241, 0.73248077421585]])
    sos2 = np.array([[1.0, -2.0, 1.0, 1.0, -1.99004745483398, 0.99007225036621]])
    k = signal.sosfilt(sos2, signal.sosfilt(sos1, y, axis=1), axis=1)
    h, w = int(.1 * SR), int(.4 * SR)
    c = np.concatenate([[0], np.cumsum((k ** 2).sum(0))])
    p = (c[w::h] - c[:-w:h][:len(c[w::h])]) / w
    p = p[p > 10 ** (-6.93)]
    if len(p) == 0: return -70.0
    g = p[p > p.mean() * .1]
    return -.691 + 10 * np.log10(g.mean())


def limit(y, ceil=.89):
    """Look-ahead peak limiter that wraps round the loop point."""
    n = y.shape[1]; w = int(.004 * SR); pad = SR // 2
    e = np.abs(np.concatenate([y[:, -pad:], y, y[:, :pad]], 1)).max(0)
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    g = np.minimum(1, ceil / np.maximum(maximum_filter1d(e, 2 * w + 1), 1e-9))
    r = signal.lfilter([1 - np.exp(-1 / (.08 * SR))], [1, -np.exp(-1 / (.08 * SR))], 1 - g)
    g = uniform_filter1d(np.minimum(g, 1 - np.clip(r, 0, 1)), 2 * w + 1)
    return (y * g[pad:pad + n]).astype(np.float32)


def master(y, name):
    y = y * 10 ** ((TARGET[name] - lufs(y)) / 20)
    if name != "calm":
        k = 1.6 if name in ("war", "b0") else 1.3
        y = np.tanh(y * k) / k                      # a little tape: thicker, and the peaks come down
    y = y * 10 ** ((TARGET[name] - lufs(y)) / 20)
    return limit(y)


def one(a):
    out, rid = a
    import score
    t = time.time()
    P, st = score.realm(rid) if rid in score.R else score.boss(rid)
    L = {}
    for k, s in st.items():
        y = master(s.render(**EQ[k]), k)
        sf.write(f"{out}/{rid}_{k}.wav", y.T, SR, subtype="FLOAT")
        L[k] = (round(lufs(y), 1), round(float(np.abs(y).max()), 2))
    return rid, dict(bpm=P.bpm, beat=P.beat, bars=P.bars, dur=P.len, root=P.root, sc=P.p["sc"]), L, round(time.time() - t, 1)


if __name__ == "__main__":
    import score
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    ids = sys.argv[2:] or list(score.R) + list(score.BOSS)
    mp = out + "/meta.json"
    with ProcessPoolExecutor(min(int(os.environ.get('JOBS', 4)), len(ids))) as ex:
        for rid, meta, L, dt in ex.map(one, [(out, i) for i in ids]):
            M = json.load(open(mp)) if os.path.exists(mp) else {}
            M[rid] = meta; json.dump(M, open(mp, "w"), indent=1)
            print(rid, L, dt, "s", flush=True)
