// Balance baseline: run V6.2's own headless sim (window.__ks.simulate, the Bot) for some realms and seeds.
// Usage: KS_HTML=/path/Clockwork_SiegeV6.2.html node sim_v62.js --maps=0,1,2 --seeds=1,2 [--plan=random] [--max=1800] [--out=v62_sims.json]
// Prints one line per run and writes all results as JSON (compare with tests/sim_test.gd / tests/balance_test.gd).
const { open } = require('./lib.js');
const fs = require('fs');
const arg = (k, d) => { const a = process.argv.find(s => s.startsWith('--' + k + '=')); return a ? a.split('=')[1] : d; };
(async () => {
  const maps = arg('maps', '0').split(',').map(Number), seeds = arg('seeds', '1').split(',').map(Number);
  const plan = arg('plan', 'random'), maxTime = +arg('max', 1800), out = arg('out', 'v62_sims.json');
  const { b, p } = await open();
  // the title's attract battle would keep running between sims: stop it
  await p.evaluate(() => { window.__ks.Game.state = 'sim'; });
  const all = [];
  for (const map of maps) for (const seed of seeds) {
    const r = await p.evaluate(o => {
      const res = window.__ks.simulate(o);
      return { map: res.map, seed: o.seed, state: res.state, wave: res.wave, gate: Math.round(res.gate), gateMax: res.gateMax, minGate: res.minGate,
        kills: res.kills, leaks: res.leaks, log: res.log, simTime: res.simTime, wall: res.wall, maxEnemies: res.maxEnemies, stage: res.stage, towers: res.towers };
    }, { map, seed, plan, maxTime, wall: 1800000 });
    all.push(r);
    console.log(`V62 map ${r.map} seed ${r.seed}: ${r.state} at wave ${r.wave}, castle ${r.gate}/${r.gateMax} (low ${Math.round(r.minGate * 100)}%), ${r.kills} kills, ${r.leaks} leaks, peak ${r.maxEnemies}, ${r.simTime}s game in ${Math.round(r.wall / 1000)}s`);
    fs.writeFileSync(out, JSON.stringify(all, null, 1));
  }
  await b.close();
})();
