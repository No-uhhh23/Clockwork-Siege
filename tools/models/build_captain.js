// Builds the captain (all 13 armour looks t0..t12) from tools/models/captain/*.js: V6.2's own builder gives the skeleton, the pivots and the
// look table, this gives him his body, clothes and armour. Notes: tools/models/captain/README.md
// usage: node tools/models/build_captain.js <outDir> [t0,t7,... | all] (also w3..w12, evo1..evo4, evo4t: his katanas, hammer0..4, axe0..4, arms0..arms12: his first-person arms) [--naked: only the body] [--head: only the head, quick] [--rays=24]
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], IDS = !process.argv[3] || process.argv[3] === 'all' ? [...Array(13).keys()].map(i => 't' + i) : process.argv[3].split(',');
const NAMES = ['MB', 'THREE', 'MOBS', 'mulberry32', 'lerp', 'clamp', 'TAU', 'mixHex', 'vividHex', 'swingD', 'swingT', 'swingW', 'buildCaptainModel', 'capBuildK', 'capLookSets', 'ARMOR_SETS', 'capMon', 'MELEE_ART', 'shade', 'tomoePts', 'CR', 'WART'];
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')} };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_captain_${process.pid}.html`; fs.writeFileSync(tmp, html); const { b, p } = await open({ html: tmp, exporter: true });
  p.on('console', m => { if (process.env.HERO_LOG && /^HERO/.test(m.text())) console.log(m.text()); });
  try {
    await p.addScriptTag({ path: path.join(__dirname, '../extract/conv.js') }); await p.addScriptTag({ path: path.join(__dirname, 'kit.js') });
    await p.addScriptTag({ content: fs.readFileSync(path.join(__dirname, '../extract/node_modules/meshoptimizer/meshopt_simplifier.js'), 'utf8').replace(/^export .*$/m, 'window.MeshoptSimplifier = MeshoptSimplifier;') }); await p.evaluate(() => MeshoptSimplifier.ready);
    await p.addScriptTag({ content: fs.readFileSync(path.join(__dirname, '../extract/node_modules/meshoptimizer/meshopt_encoder.js'), 'utf8').replace(/^export .*$/m, 'window.MeshoptEncoder = MeshoptEncoder;') }); await p.evaluate(() => MeshoptEncoder.ready);
    for (const f of ['engine', 'body', 'face', 'wear', 'head', 'drape', 'build', 'swords', 'melee', 'fpv']) { const q = path.join(__dirname, 'captain', f + '.js'); if (fs.existsSync(q)) await p.addScriptTag({ path: q }); }
    fs.mkdirSync(OUT, { recursive: true });
    for (const id of IDS) {
      const t0 = Date.now(); const r = await p.evaluate(async ([id, o]) => { const n = +id.replace(/\D/g, ''), m = id.startsWith('arms') ? HERO.arms(n, o) : /^(hammer|axe)/.test(id) ? HERO.melee(id, o) : id.startsWith('evo') ? HERO.sword(0, { ...o, evo: n }) : id[0] === 'w' ? HERO.sword(n, o) : HERO.build(n, o); return { glb: await KX.glb(m.obj), meta: m.meta, tris: m.tris, cut: m.cut }; }, [id, { meta: /^(evo|hammer|axe)/.test(id) ? JSON.parse(fs.readFileSync(path.join(__dirname, '../../assets/models/weapons', id + '.json'), 'utf8')) : null, err: +(process.argv.find(a => a.startsWith("--err=")) || "=" + (/^t([5-9]|1\d)/.test(id) ? 0.0008 : 0.00045)).split("=")[1], naked: process.argv.includes('--naked'), head: process.argv.includes('--head'), rays: +((process.argv.find(a => a.startsWith('--rays=')) || '').slice(7) || 24) }]);
      const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${id}.glb`, buf); fs.writeFileSync(`${OUT}/${id}.json`, JSON.stringify(r.meta));
      console.log(`${id}: ${r.tris} tris (${r.cut}), ${(buf.length / 1e6).toFixed(2)} MB, ${Date.now() - t0} ms`);
    }
  } finally { await b.close(); fs.unlinkSync(tmp); }
})().catch(e => { console.error(String(e).slice(0, 1500)); process.exit(1); });
