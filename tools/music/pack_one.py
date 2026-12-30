"""One wav into assets/music/stings/<name>.ogg, the way pack.py does it."""
import os, subprocess

IMPORT = """[remap]

importer="oggvorbisstr"
type="AudioStreamOggVorbis"

[deps]

source_file="res://%s"

[params]

loop=false
loop_offset=0
bpm=0
beat_count=0
bar_beats=4
"""


def sting(wav, root, name):
    ogg = f"{root}/assets/music/stings/{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    if not os.path.exists(ogg + ".import"): open(ogg + ".import", "w").write(IMPORT % os.path.relpath(ogg, root))
