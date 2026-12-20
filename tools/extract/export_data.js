// Dumps every ALL-CAPS data table reachable from window.__ks into JSON (functions kept as source under "__fn").
const fs = require('fs'); const { open } = require('./lib');
const OUT = process.argv[2];
(async () => {
  const { b, p } = await open();
  const res = await p.evaluate(() => {
    const K = window.__ks, T = K.B30.THREE, tables = {};
    const visit = (o) => { for (const [k, v] of Object.entries(o)) {
      if (/^B\d+$/.test(k) && v && typeof v === 'object') visit(v);
      else if (/^[A-Z][A-Z0-9_]+$/.test(k) && k !== 'THREE' && v && typeof v === 'object' && !tables[k]) tables[k] = v; } };
    visit(K); visit(K.audio); visit(K.Cap);
    const ser = (v, d, seen) => {
      if (v === null || typeof v === 'number' || typeof v === 'string' || typeof v === 'boolean') return (typeof v === 'number' && !isFinite(v)) ? String(v) : v;
      if (v === undefined) return null;
      if (typeof v === 'function') return { __fn: v.toString() };
      if (d > 12 || seen.has(v)) return '__ref';
      if (v.isObject3D || v.isMaterial || v.isBufferGeometry || v.isTexture) return '__three:' + (v.type || '');
      if (v.isColor) return '#' + v.getHexString();
      if (v.isVector3) return [v.x, v.y, v.z];
      if (v.isVector2) return [v.x, v.y];
      if (ArrayBuffer.isView(v)) return Array.from(v.slice(0, 4096));
      seen.add(v);
      let out;
      if (Array.isArray(v)) out = v.map(x => ser(x, d + 1, seen));
      else if (v instanceof Map) out = Object.fromEntries([...v].map(([a, c]) => [String(a), ser(c, d + 1, seen)]));
      else if (v instanceof Set) out = [...v].map(x => ser(x, d + 1, seen));
      else { out = {}; for (const k of Object.keys(v)) out[k] = ser(v[k], d + 1, seen); }
      seen.delete(v); return out;
    };
    const r = {}; for (const k of Object.keys(tables).sort()) { try { r[k] = JSON.stringify(ser(tables[k], 0, new Set()), null, 1); } catch (e) { r[k] = JSON.stringify({ __error: String(e) }); } }
    return r;
  });
  fs.mkdirSync(OUT, { recursive: true });
  let tot = 0; for (const [k, s] of Object.entries(res)) { fs.writeFileSync(`${OUT}/${k.toLowerCase()}.json`, s); tot += s.length; }
  console.log(Object.keys(res).length, 'tables,', (tot / 1e6).toFixed(2), 'MB');
  await b.close();
})();
