const fs = require('fs'); const { open } = require('./lib');
(async () => { const { b, p } = await open(); const src = await p.evaluate(() => { const A = window.__ks.audio; return A.KSMusicEngine.toString() + '\n' + A.KS_PRESETS.toString() + '\n' + A.KS_SCORES.toString() + '\nmodule.exports = { KSMusicEngine, KS_PRESETS, KS_SCORES };\n'; });
  fs.writeFileSync(__dirname + '/ksmusic.js', src); console.log(src.length); await b.close(); })();
