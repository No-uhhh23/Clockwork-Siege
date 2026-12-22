// V6.2's plain barrel along +z from 0 to len
(TW, B, M, r, len, mat) => { TW.shapes(B).barrel(r, 0, len, { mat: mat || M.iron, band: M.metal, bands: [0.15, 0.55], flare: 1.25, knob: false }); }
