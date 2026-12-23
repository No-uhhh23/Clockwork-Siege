"""Adds the long vowels of Japanese names (ā ī ō ū ē and capitals) to the three Clockwork Serif files, built from the font's own
letters and its own macron: without them Jūmonji and Ōzutsu were half drawn in a system font.  python3 tools/ui/font_macrons.py"""
import glob
from fontTools.ttLib import TTFont
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.transformPen import TransformPen

for path in sorted(glob.glob("assets/ui/fonts/*.woff")):
    font = TTFont(path)
    cmap = font.getBestCmap()
    glyphs = font.getGlyphSet()
    top = font["CFF "].cff.topDictIndex[0]
    slant = 0.17 if "italic" in path else 0.0

    def box(name):
        pen = BoundsPen(glyphs)
        glyphs[name].draw(pen)
        return pen.bounds

    mac = cmap[0xAF]
    mb = box(mac)
    order = font.getGlyphOrder()
    for letter, code in zip("aeiouAEIOU", (0x101, 0x113, 0x12B, 0x14D, 0x16B, 0x100, 0x112, 0x12A, 0x14C, 0x16A)):
        if code in cmap:
            continue
        base = cmap[ord(letter)] if letter != "i" else cmap.get(0x131, cmap[ord("i")])
        bb = box(base)
        x_height = box(cmap[ord("x")])[3]
        lift = (bb[3] - box(cmap[ord("o")])[3]) if letter.isupper() else 0
        gap_y = lift if letter.isupper() else 0
        width = font["hmtx"][base][0]
        dx = (bb[0] + bb[2]) / 2 - (mb[0] + mb[2]) / 2 + (slant * (mb[1] + gap_y - (bb[1] + bb[3]) / 2))
        k = 0.8 if letter == "i" else 1.0
        cx = (mb[0] + mb[2]) / 2
        pen = T2CharStringPen(width, glyphs)
        rec = DecomposingRecordingPen(glyphs)
        glyphs[base].draw(rec)
        glyphs[mac].draw(TransformPen(rec, (k, 0, 0, 1, dx + cx * (1 - k), gap_y)))
        rec.replay(pen)
        private = top.Private
        cs = pen.getCharString(private=private, globalSubrs=top.GlobalSubrs)
        name = "uni%04X" % code
        top.CharStrings.charStringsIndex.append(cs)
        top.CharStrings.charStrings[name] = len(top.CharStrings.charStringsIndex) - 1
        top.charset.append(name) if name not in top.charset else None
        font["hmtx"].metrics[name] = (width, int(bb[0]))
        for table in font["cmap"].tables:
            if table.isUnicode():
                table.cmap[code] = name
    font.setGlyphOrder(list(top.charset))
    font["maxp"].numGlyphs = len(top.charset)
    font.save(path)
    print(path, len(TTFont(path).getBestCmap()))
