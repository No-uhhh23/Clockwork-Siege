// Builds the cast of the opening story (scripts/game/story.gd): Mochi the clockwork lamb and the people of the valley, with the captain's
// modelling engine (tools/models/captain/engine.js). usage: node tools/models/build_story.js <outDir> [lamb,suzu,mother,granny,farmer,boy,house]
// then copy the .glb + .json to assets/models/story/, godot --headless --import, models_pack.gd -- --cats=story
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], IDS = (process.argv[3] || 'lamb,suzu,mother,granny,farmer,boy,house').split(',');
const NAMES = ['MB', 'THREE', 'MOBS', 'mulberry32', 'lerp', 'clamp', 'TAU', 'mixHex', 'vividHex', 'swingD', 'swingT', 'swingW', 'buildCaptainModel', 'capBuildK', 'capLookSets', 'capMon', 'MELEE_ART', 'shade', 'tomoePts', 'CR', 'WART'];
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')} };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_story_${process.pid}.html`; fs.writeFileSync(tmp, html); const { b, p } = await open({ html: tmp, exporter: true });
  try {
    await p.addScriptTag({ path: path.join(__dirname, '../extract/conv.js') }); await p.addScriptTag({ path: path.join(__dirname, 'kit.js') });
    for (const [f, n] of [['simplifier', 'Simplifier'], ['encoder', 'Encoder']]) { await p.addScriptTag({ content: fs.readFileSync(path.join(__dirname, `../extract/node_modules/meshoptimizer/meshopt_${f}.js`), 'utf8').replace(/^export .*$/m, `window.Meshopt${n} = Meshopt${n};`) }); await p.evaluate(n => window['Meshopt' + n].ready, n); }
    for (const f of ['captain/engine', 'story/lamb', 'story/people', 'story/house']) await p.addScriptTag({ path: path.join(__dirname, f + '.js') });
    fs.mkdirSync(OUT, { recursive: true });
    for (const id of IDS) {
      const t0 = Date.now(), r = await p.evaluate(async (id) => { const u0 = HD.u, t = HD.tol; HD.u = 1; HD.tol = id === 'house' ? 0.006 : 0.0012; HD.enable(true); try { const m = HERO.STORY[id] ? HERO.STORY[id]() : HERO.STORY.person(id); return { glb: await KX.glb(m.obj), meta: m.meta, tris: m.tris }; } finally { HD.enable(false); HD.u = u0; HD.tol = t; } }, id);
      const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${id}.glb`, buf); fs.writeFileSync(`${OUT}/${id}.json`, JSON.stringify(r.meta));
      console.log(`${id}: ${r.tris} tris, ${(buf.length / 1e6).toFixed(2)} MB, ${Date.now() - t0} ms`);
    }
  } finally { await b.close(); fs.unlinkSync(tmp); }
})().catch(e => { console.error(String(e.stack || e).slice(0, 1500)); process.exit(1); });
