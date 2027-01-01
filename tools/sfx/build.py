#!/usr/bin/env python3
"""Render the redesigned sounds: python3 build.py [key-prefix ...]   (all when none given)
Writes assets/sfx/world/<key>.<take>.ogg and assets/sfx/sfx_world.json. Needs numpy scipy soundfile, ffmpeg and the sources (fetch.py)."""
import json, os, subprocess, sys, tempfile, zlib
from multiprocessing import Pool
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import soundfile as sf
import dsp, sounds
for m in ("sounds_foes", "sounds_home", "sounds_hits", "sounds_fest"):
    if os.path.exists(os.path.join(HERE, m + ".py")): __import__(m)
ROOT = os.path.join(HERE, "../../assets/sfx"); OUT = os.path.join(ROOT, "world"); MAN = os.path.join(ROOT, "sfx_world.json")
BASE = json.load(open(os.path.join(ROOT, "sfx.json")))
FLAGS = ("lim", "pk", "duck", "center", "nofall")

def take(a):
    try: return _take(a)
    except Exception as e: return a[0], a[1], None, repr(e)

def _take(a):
    key, i = a; s = sounds.SOUNDS[key]
    dsp.seed(zlib.crc32(("%s.%d" % (key, i)).encode()))
    x = dsp.finish(s["fn"](i), s["dur"], s["drive"], fade=s["tail"], bass=s["bass"], top=s["top"])
    g = 10 ** ((s["ld"] - dsp.loud(x)) / 20)
    p = os.path.join(OUT, "%s.%d.ogg" % (key.replace("|", "__"), i))
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        sf.write(t.name, x, dsp.SR, subtype="FLOAT")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", str(s["q"]), p], check=True)
    return key, i, round(g, 5), round(len(x) / dsp.SR, 3)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    keys = [k for k in sounds.SOUNDS if not sys.argv[1:] or any(k.startswith(p) for p in sys.argv[1:])]
    man = json.load(open(MAN)) if os.path.exists(MAN) else {}
    with Pool(min(4, os.cpu_count())) as p: R = p.map(take, [(k, i) for k in keys for i in range(sounds.SOUNDS[k]["takes"])], 2)
    bad = [x for x in R if x[2] is None]
    for x in bad: print('FAILED', *x)
    keys = [k for k in keys if not any(x[0] == k for x in bad)]
    for k in keys:
        s = sounds.SOUNDS[k]; r = sorted(x for x in R if x[0] == k)
        e = {"n": len(r), "g": [x[2] for x in r], "dur": [x[3] for x in r], "dir": "world"}
        e.update({f: BASE[k][f] for f in FLAGS if k in BASE and BASE[k].get(f) is not None}); e.update(s["o"])
        man[k] = e
    man = {k: man[k] for k in sorted(man) if k in sounds.SOUNDS or k.startswith(("rip:", "horde:", "crowd:"))}
    open(MAN, "w").write("{\n" + ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in man.items()) + "\n}\n")
    print("rendered %d sounds, %d takes" % (len(keys), len(R)))
