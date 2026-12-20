// node render_realm.js <id> <outDir>: renders one realm score with the V6.2 engine into two stems (O = full mix, H = drum-less)
const fs = require('fs'); const { execFileSync } = require('child_process');
const M = require('./ksmusic.js'); const [id, OUT] = process.argv.slice(2);
const t0 = Date.now(); const E = M.KSMusicEngine(), r = E.render(M.KS_SCORES()[id], M.KS_PRESETS(), { sr: 44100 }), n = r.len;
for (let i = 0; i < n; i++) { r.PL[i] += r.HL[i]; r.PR[i] += r.HR[i]; }
const wav = (L, R, f) => { const b = Buffer.alloc(44 + n * 4); b.write('RIFF', 0); b.writeUInt32LE(36 + n * 4, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(2, 22); b.writeUInt32LE(r.sr, 24); b.writeUInt32LE(r.sr * 4, 28); b.writeUInt16LE(4, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 4, 40);
  for (let i = 0; i < n; i++) { b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(L[i] * 32767))), 44 + i * 4); b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(R[i] * 32767))), 46 + i * 4); } fs.writeFileSync(f, b); };
fs.mkdirSync(OUT, { recursive: true });
for (const [s, L, R] of [['O', r.PL, r.PR], ['H', r.HL, r.HR]]) { const w = `/tmp/${id}_${s}.wav`; wav(L, R, w); execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', w, '-c:a', 'libvorbis', '-q:a', '4', `${OUT}/${id}_${s}.ogg`]); fs.unlinkSync(w); }
fs.writeFileSync(`${OUT}/${id}.json`, JSON.stringify({ sr: r.sr, len: n, meta: r.meta }));
console.log(id, (n / r.sr).toFixed(1) + 's', ((Date.now() - t0) / 1000).toFixed(0) + 's');
