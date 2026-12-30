// Builds the HD towers. A tower is put together from pieces, so 150 towers stay small on disk and a better piece improves all that wear it:
//   body      towers/body_<A|B|C>.js   one mesh for each branch and tier (assets/models/towers/body_A1..C4.glb), painted by the game in the tower's colours
//   base      towers/bases_*.js       the base of one form (base_<form>.glb), worn by it and its vows; body_* only where a form has none
//   head/gun  towers/<form>.js         the form's own top (V6.2's, smoothed, where there is no file); its vows wear the same meshes
//   vow       towers/<vow>.js          what a vow adds (V6.2's VOW_VIS + VOW_PLUS, smoothed, where there is no file)
//   mount     towers/mount.js          the yoke / drum / claws that carry the gun, solved by V6.2 for each tower
// Notes: tools/models/README.md, "Towers".
// usage: node tools/models/towers.js <outDir> [form / vow ids, body_A..C, dress, or `all`] [--tol=0.007] [--stats] [--clear: does the swinging gun touch its head?]
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], IDS = (process.argv[3] || 'all').split(',');
const TOL = +((process.argv.find(a => a.startsWith('--tol=')) || '').slice(6) || 0.007);
const NAMES = ['MB', 'THREE', 'KitB', 'TOWERS', 'VOWS', 'PALETTE', 'pm', 'HEADS_T', 'HEADS_T1', 'VOW_VIS', 'VOW_PLUS', 'TART', 'VP', 'GART', 'TP', 'HUMBLE', 'MOUNT', 'MOUNT_FIT', 'applyMount', 'mountRange', 'dressAt', 'gunDress', 'hangBanner',
  'TOWER_SCALE', 'TIER_SCALE', 'HEAD_K', 'buildTowerModel', 'softOn', 'mobKey', 'mobKit', 'mulberry32', 'angDiff', 'lerp', 'clamp', 'TAU', 'lin', 'mixHex', 'shade', 'vividHex', 'swingD', 'swingT', 'swingW', 'FIN', 'epicCannon', 'vAt'];
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')} };\nwindow.__ks = {`);
  // every tower kit and colour table made while HD.tw is on hands out named colours (slots), so the game can repaint them for a vow
  html = html.replace('function towerKit(B, M, vow) {', 'function towerKit(B, M, vow) { const K = towerKit0(B, M, vow); return window.HD && HD.tw ? HD.towerKit(B, M, vow, K) : K; }\nfunction towerKit0(B, M, vow) {');
  html = html.replace('    kit, relief, fins, win,', '    kit, relief, fins: (M, br, vow) => { const F = fins(M, br, vow); return window.HD && HD.tw ? HD.towerFins(F) : F; }, win,');
  for (const s of ['towerKit0', 'HD.towerFins']) if (!html.includes(s)) throw new Error(s + ' not placed in the V6.2 page');
  const tmp = `/tmp/v62_towers_${process.pid}.html`; fs.writeFileSync(tmp, html);
  const { b, p } = await open({ html: tmp, exporter: true });
  try {
    await p.evaluate(() => { window.requestAnimationFrame = () => 0; });   // the game behind the builder stands still: several times faster
    await p.addScriptTag({ path: path.join(__dirname, '../extract/conv.js') }); await p.addScriptTag({ path: path.join(__dirname, 'kit.js') }); await p.addScriptTag({ path: path.join(__dirname, 'tower_kit.js') });
    const dir = path.join(__dirname, 'towers'), have = fs.readdirSync(dir).filter(f => f.endsWith('.js')).map(f => f.slice(0, -3));
    for (const f of have) await p.evaluate(([n, src]) => { HD.TW.files[n] = eval(src); }, [f, fs.readFileSync(path.join(dir, f + '.js'), 'utf8')]);
    await p.evaluate(() => HD.TW.ready());
    const all = await p.evaluate(() => [Object.keys(__ksx.TOWERS), Object.keys(__ksx.VOWS)]);
    const bodies = ['A', 'B', 'C'].flatMap(b => [1, 2, 3, 4].map(t => 'body_' + b + t)), any = IDS.includes('all');
    const jobs = [...bodies.filter(x => any || IDS.includes(x) || IDS.includes(x.slice(0, 6))).map(x => ['body', x]), ...(await p.evaluate(() => Object.keys(HD.TW.bases()))).filter(x => any || IDS.includes('bases') || IDS.includes('base_' + x)).map(x => ['base', x]), ...(any || IDS.includes('dress') ? [['dress', 'dress']] : []), ...all[0].filter(x => any || IDS.includes(x)).map(x => ['tower', x]), ...all[1].filter(x => any || IDS.includes(x)).map(x => ['vow', x])];
    const lost = IDS.filter(i => i !== 'all' && i !== 'bases' && !jobs.some(j => j[1] === i || 'base_' + j[1] === i || j[1].slice(0, 6) === i)); if (lost.length) throw new Error('no tower, vow or body called ' + lost);
    for (const d of ['towers', 'vows']) fs.mkdirSync(`${OUT}/${d}`, { recursive: true });
    let bad = 0;
    for (const [kind, id] of jobs) {
      const t0 = Date.now();
      try {
        const r = await p.evaluate(([kind, id, o]) => HD.TW.build(kind, id, o), [kind, id, { tol: TOL, clear: process.argv.includes('--clear') }]);
        const f = `${OUT}/${kind === 'vow' ? 'vows' : 'towers'}/${kind === 'base' ? 'base_' : ''}${id}`, buf = Buffer.from(r.glb, 'base64');
        fs.writeFileSync(f + '.glb', buf); if (r.meta) fs.writeFileSync(f + '.json', JSON.stringify(r.meta));
        if (process.argv.includes('--stats')) console.log('  ' + Object.entries(r.stats).sort((a, b) => b[1][1] - a[1][1]).map(([k, v]) => `${k} x${v[0]}: ${v[1]}`).join(', '));
        console.log(`${kind === 'base' ? 'base_' : ''}${id}${have.includes(id) || kind === 'base' || kind === 'body' || kind === 'dress' ? '' : ' (V6.2 shape)'}: ${Object.values(r.tris).reduce((a, b) => a + b, 0)} tris ${JSON.stringify(r.tris)}, ${(buf.length / 1e6).toFixed(2)} MB, ${Date.now() - t0} ms${r.note ? '\n  ' + r.note : ''}`);
      } catch (e) { bad++; console.log('FAIL', id, String(e.stack || e).split('\n').slice(0, 4).join(' | ').slice(0, 600)); }
    }
    process.exitCode = bad ? 1 : 0;
  } finally { await b.close(); fs.unlinkSync(tmp); }
})();
