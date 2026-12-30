// Vow of Iron Rain: a battle-scarred iron gun shield round the drum, a spiked war crest over it, spikes all round.
(k, TW) => {
  HD.tol *= 1.3;
  const { M, head: B, gun: G } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k), H2 = Math.PI / 2, TAU = Math.PI * 2;
  // the shield: a bent plate with a round port, a raised rim, straps and bolts
  { const N = 40, z = 0.9, rnd = (t) => { const c = Math.cos(t), s = Math.sin(t), p = 0.34; return [Math.sign(c) * Math.pow(Math.abs(c), p) * 0.8, 0.06 + Math.sign(s) * Math.pow(Math.abs(s), p) * (s > 0 ? 0.58 : 0.5)]; }, ring = (f, dz) => Array.from({ length: N }, (_, i) => { const t = i / N * TAU, o = rnd(t), q = [Math.cos(t) * 0.385, Math.sin(t) * 0.385], x = q[0] + (o[0] - q[0]) * f, y = q[1] + (o[1] - q[1]) * f; return [x, y, z - x * x * 0.26 - y * y * 0.1 + dz]; });
    G.mat(L.iron); G.surf([ring(0, -0.05), ring(0, 0.06), ring(0.08, 0.075), ring(0.14, 0.03), ring(0.84, 0.03), ring(0.9, 0.065), ring(1, 0.055), ring(1, -0.05), ring(0, -0.05)], { close: true, open: true, angle: 34, wear: 1 });
    G.mat(L.brass); const R = ring(0.95, 0.06); for (let i = 0; i < N; i += 2) G.rivet(R[i], U.add(R[i], [0, 0, 1]), 0.026); G.mat(L.rust); for (const s of [-1, 1]) for (const y of [-0.26, 0.3]) { G.sweep([[s * 0.43, y * 0.8, z + 0.0], [s * 0.58, y, z - 0.05], [s * 0.72, y, z - 0.1]], 0.04, { sub: 2, n: 6, flat: [0.8, 1.2] }); } G.mat(U.black); for (const [x, y] of [[0.6, 0.02], [-0.55, 0.12], [-0.62, -0.2]]) { G.push().t(x, y, z - x * x * 0.26 + 0.032).rx(H2); G.revolve([[0.034, 0.004], [0.02, -0.012], [0, -0.016]], 9, { open: true }); G.pop(); } }
  G.push().t(0, 0.6, 0.98); VP.mask(G, M, { kind: 'oni', s: 0.5 }); G.pop();
  at(G, 0, 0.06, 0.86, () => VP.spikeRing(G, M, { n: 10, r: 0.6, len: 0.4, tilt: H2 })); at(B, 0, 0, 0, () => VP.spikeRing(B, M, { n: 14, r: 1.0, len: 0.5, tilt: 0.3 }));
}
