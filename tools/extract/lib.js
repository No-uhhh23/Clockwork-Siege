const { chromium } = require('playwright');
exports.open = async (opts = {}) => {
  const b = await chromium.launch({ args: ['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--autoplay-policy=no-user-gesture-required','--js-flags=--max-old-space-size=8192'] });
  const p = await b.newPage({ viewport: { width: 640, height: 360 } });
  p.on('pageerror', e => console.error('PAGEERR', String(e).slice(0, 300)));
  await p.goto('file://' + (opts.html || process.env.KS_HTML || '/home/user/Clockwork-Siege/Clockwork_SiegeV6.2.html'), { timeout: 180000 });
  await p.waitForFunction(() => window.__ks && window.__ks.Game, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (opts.exporter) await p.addScriptTag({ path: __dirname + '/gltfexp.js' });
  return { b, p };
};
