"""Turn bake.py's and cues.py's wavs into the game's files: python3 pack.py <baked dir> <project dir>
  assets/music/score/<id>_<layer>.ogg   seamless loops, sample-locked within one piece
  assets/music/score/score.json         tempo, bars, root and scale of every piece
  assets/music/stings/<name>.ogg + stings.json"""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

src, root = sys.argv[1], sys.argv[2]
sc, st = root + "/assets/music/score", root + "/assets/music/stings"
os.makedirs(sc, exist_ok=True); os.makedirs(st, exist_ok=True)
Q = {"calm": 2, "drive": 1, "war": 2, "epic": 3, "b0": 3, "b1": 2, "b2": 1}
IMPORT = """[remap]

importer="oggvorbisstr"
type="AudioStreamOggVorbis"

[deps]

source_file="res://%s"

[params]

loop=%s
loop_offset=0
bpm=0
beat_count=0
bar_beats=4
"""


def enc(a):
    wav, ogg, q, loop = a
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(q), ogg], check=True)
    if not os.path.exists(ogg + ".import"):     # Godot fills in the rest; the loop flag is what matters here
        open(ogg + ".import", "w").write(IMPORT % (os.path.relpath(ogg, root), "true" if loop else "false"))


jobs = []
meta = json.load(open(src + "/meta.json"))
for rid, m in meta.items():
    m["layers"] = [k for k in Q if os.path.exists(f"{src}/{rid}_{k}.wav")]
    m["beat"] = round(m["beat"], 8); m["dur"] = round(m["dur"], 6)
    jobs += [(f"{src}/{rid}_{k}.wav", f"{sc}/{rid}_{k}.ogg", Q[k], True) for k in m["layers"]]
json.dump(meta, open(sc + "/score.json", "w"), indent=1)
sm = json.load(open(src + "/stings/meta.json"))
jobs += [(f"{src}/stings/{n}.wav", f"{st}/{n}.ogg", 4, False) for n in sm]
json.dump(sm, open(st + "/stings.json", "w"), indent=1)
with ThreadPoolExecutor(4) as ex: list(ex.map(enc, jobs))
