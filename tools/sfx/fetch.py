#!/usr/bin/env python3
"""Download the CC0 recordings that sounds*.py builds on (sources.json: OpenGameArt pages, all CC0) into $KS_SFX_SRC (default /tmp/src).
python3 fetch.py [folder ...]   needs curl, unzip and `pip install py7zr`. The firearm library is ~200 MB; skip it unless you rebuild the guns."""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); SRC = os.environ.get("KS_SFX_SRC", "/tmp/src")

def get(r):
    d = os.path.join(SRC, r["dir"]); os.makedirs(d, exist_ok=True)
    for u in r["files"]:
        f = os.path.join(d, re.sub(r"%..", "_", u.split("/")[-1]))
        if subprocess.run(["curl", "-sSfL", "--retry", "3", "-A", "Mozilla/5.0", "-o", f, u]).returncode: return r["dir"] + " FAILED " + u
        if f.endswith(".zip"):   # (flat; .7z keep their folders, as the recipes name them)
            subprocess.run(["unzip", "-qoj", f, "-d", d], check=True); os.remove(f)
        elif f.endswith(".7z"):
            import py7zr
            with py7zr.SevenZipFile(f) as z: z.extractall(d)
            os.remove(f)
    return "%s: %d files" % (r["dir"], len(os.listdir(d)))

if __name__ == "__main__":
    L = [r for r in json.load(open(os.path.join(HERE, "sources.json"))) if (r["dir"] in sys.argv[1:] if sys.argv[1:] else True)]
    with ThreadPoolExecutor(6) as e:
        for s in e.map(get, L): print(s)
