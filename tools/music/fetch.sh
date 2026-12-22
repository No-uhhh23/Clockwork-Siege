#!/bin/sh
# Downloads the instrument recordings the score is played on (see SOURCES.md) into $1 (default ~/ks_samples).
# Needs: curl, ffmpeg, fluidsynth, Debian/Ubuntu's musescore-general-soundfont-lossless + fluid-soundfont-gm, and
# python3 with numpy scipy numba soundfile mido.
set -e
D="${1:-$HOME/ks_samples}"; mkdir -p "$D"
for p in @minicut/music-samples-1 @minicut/music-samples-2 tiny-orchestra; do
	d="$D/$(echo $p | tr -d '@' | tr '/' '_')"; [ -d "$d" ] && continue
	u=$(curl -sf "https://registry.npmjs.org/$p/latest" | python3 -I -c "import json,sys;print(json.load(sys.stdin)['dist']['tarball'])")
	mkdir -p "$d.tmp"; curl -sfL "$u" | tar xz -C "$d.tmp"; mv "$d.tmp" "$d"
done
[ -f "$D/florestan_choir.sf2" ] || curl -sfL -o "$D/florestan_choir.sf2" \
	https://huggingface.co/datasets/NicolaDiSalvatore/florestan-ahh-choir-soundfont/resolve/main/052_Florestan_Ahh_Choir.sf2
echo "samples in $D"
