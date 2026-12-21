// node shot_v62.js <out.png> [map=0] [cx,cy,cz,lx,ly,lz] [WxH] [quality=high] : a V6.2 battle screenshot from a fixed camera (look comparisons
// with Godot shots, e.g. tests/look_shot.gd). cy/ly are heights ABOVE the ground under that point. HUD hidden, sim paused after load.
const { open } = require('./lib.js');
(async () => {
  const [out, map = '0', cam = '0,10,-64,0,1.5,-40', wh = '1280x720', q = 'high'] = process.argv.slice(2);
  const [W, H] = wh.split('x').map(Number);
  const { b, p } = await open();
  await p.setViewportSize({ width: W, height: H });
  await p.evaluate(([m, c, q]) => {
    const K = window.__ks, [cx, cy, cz, lx, ly, lz] = c.split(',').map(Number);
    K.R.setQuality(q);   // headless boots on 'auto', which the governor drops to lite
    K.Battle.start(+m);
    const set = () => { const C = K.R.camera, g = (x, z) => K.World.groundY(x, z);
      C.fov = 50; C.updateProjectionMatrix(); C.position.set(cx, g(cx, cz) + cy, cz); C.lookAt(lx, g(lx, lz) + ly, lz); };
    K.Cam.updateStrategic = set; K.Cam.applyShake = () => {}; K.Cam.updateShow = () => {};
    for (const el of document.querySelectorAll('body > *:not(canvas)')) if (!el.querySelector('canvas')) el.style.display = 'none';
    window.__shotSet = set;
  }, [map, cam, q]);
  await p.waitForTimeout(6000);
  await p.evaluate(() => window.__shotSet());
  await p.waitForTimeout(800);
  await p.screenshot({ path: out });
  console.log('V62 SHOT', out); await b.close();
})();
