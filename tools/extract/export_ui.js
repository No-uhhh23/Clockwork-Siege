// UI thread export: tables that live inside V6.2's closure (not on window.__ks), every ICO icon as an SVG, and the
// embedded "Clockwork Serif" fonts. Usage: node export_ui.js <project root>
// Writes data/<name>.json, assets/ui/icons/<id>.svg (currentColor -> white, tint with modulate), assets/ui/fonts/*.woff.
const fs = require('fs'), path = require('path'), { chromium } = require('playwright');
const ROOT = process.argv[2] || path.resolve(__dirname, '../..');
const SRC = process.env.V62 || '/home/user/Clockwork-Siege/Clockwork_SiegeV6.2.html';
const NAMES = ['RELICS', 'RANK_TITLES', 'MASTERY_T', 'CHARM_ICO', 'REGION_UI', 'DEFAULT_SETTINGS', 'SETTINGS_REV', 'HORDE_LOAD',
  'NGP', 'COMPASS', 'RARITY', 'RAR_ORDER', 'GEAR_SLOTS', 'GEAR_ICO', 'GEAR_MAX', 'GEAR_PER', 'GEAR_W', 'GEAR_STAT_NAME', 'TEMPER',
  'CASTLE_LV', 'STAGE_MAX', 'CAP_LV_STEP', 'CAP_XP', 'BRANCH_EN', 'ROMAN6', 'ROLE2', 'XP_LEVEL', 'KILL_LEVEL', 'SIEGE_T', 'LEAN',
  'COIN_CAP', 'START_GOLD', 'GEM_VALUE', 'GEM_NAME', 'PERF_AUD', 'BRANCH', 'TIER_AT', 'PALETTE', 'ARMOR_SET_NAME', 'GEM_GLOW', 'ENG_LOOT_R', 'CHARMS', 'ART_KEYS', 'LESSON_COVERS', 'CAP_HEARTS'];
(async () => {
  let html = fs.readFileSync(SRC, 'utf8');
  // fonts (no browser needed)
  const fdir = path.join(ROOT, 'assets/ui/fonts'); fs.mkdirSync(fdir, { recursive: true });
  let fi = 0;
  for (const m of html.matchAll(/@font-face\{font-family:"Clockwork Serif";font-style:(\w+);font-weight:(\d+);[^}]*?base64,([A-Za-z0-9+/=]+)\)/g)) {
    fs.writeFileSync(path.join(fdir, `clockwork_serif_${m[1]}_${m[2]}.woff`), Buffer.from(m[3], 'base64')); fi++;
  }
  // inject a probe into the closure, just before window.__ks is set
  const grab = NAMES.map(n => `${JSON.stringify(n)}: (() => { try { return ${n}; } catch (e) { return undefined; } })()`).join(',');
  const icoSrc = html.slice(html.indexOf('const ICO = (() => {'), html.indexOf('const CHARM_ICO'));
  const ids = [...new Set([...icoSrc.matchAll(/^\s+([a-z_0-9]+): `/gm)].map(m => m[1]))];
  const more = [...new Set([...html.matchAll(/uiIco\('([a-z_0-9]+)'/g), ...html.matchAll(/iconSvg\('([a-z_0-9]+)'/g)].map(m => m[1]))];
  const all = [...new Set([...ids, ...more])];
  const probe = `window.__ksx = { T: {${grab}}, Q: (() => { try { return R.QUALITY; } catch (e) { return null; } })(), ico: Object.fromEntries(${JSON.stringify(all)}.map(i => [i, ICO(i)])), orb: ICO('__none__') };\n`;
  html = html.replace('window.__ks = {', probe + 'window.__ks = {');
  const tmp = '/tmp/v62_ui_probe.html'; fs.writeFileSync(tmp, html);
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 640, height: 360 } });
  p.on('pageerror', e => console.error('PAGEERR', String(e).slice(0, 200)));
  await p.goto('file://' + tmp);
  await p.waitForFunction(() => window.__ksx, null, { timeout: 120000 });
  const X = await p.evaluate(() => JSON.parse(JSON.stringify(window.__ksx, (k, v) => typeof v === 'function' ? { __fn: v.toString() } : v instanceof Set ? [...v] : v)));
  await b.close();
  const ddir = path.join(ROOT, 'data');
  for (const [k, v] of Object.entries(X.T)) if (v !== undefined && v !== null) fs.writeFileSync(path.join(ddir, k.toLowerCase() + '.json'), JSON.stringify(v, null, 1));
  if (X.Q) fs.writeFileSync(path.join(ddir, 'quality.json'), JSON.stringify(X.Q, null, 1));
  const idir = path.join(ROOT, 'assets/ui/icons'); fs.mkdirSync(idir, { recursive: true });
  let n = 0, miss = [];
  for (const [id, inner] of Object.entries(X.ico)) {
    if (inner === X.orb && id !== 'orb') { miss.push(id); continue; }
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-50 -50 100 100" color="#ffffff">${inner.replace(/currentColor/g, '#ffffff')}</svg>`;
    fs.writeFileSync(path.join(idir, id + '.svg'), svg); n++;
  }
  fs.writeFileSync(path.join(idir, 'orb.svg'), `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="-50 -50 100 100" color="#ffffff">${X.orb.replace(/currentColor/g, '#ffffff')}</svg>`);   // ICO's own fallback (Kit uses it for ids with no picture)
  console.log('tables', Object.keys(X.T).filter(k => X.T[k] != null).length, '/', NAMES.length, 'missing:', NAMES.filter(k => X.T[k] == null).join(' '));
  console.log('icons', n, 'fallback-only:', miss.join(' '), '| fonts', fi);
})();
