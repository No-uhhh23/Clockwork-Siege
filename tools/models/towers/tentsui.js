// Vow of Heaven's Fall: a burning star jammed in the toad's jaws, another chained on the deck behind.
(k, TW) => {
  const { M, head: B, gun: G } = k, U = TW.files._guns(TW), { at, VP } = U, K = U.kit(B, k), L = U.kit(G, k), H2 = Math.PI / 2, TAU = Math.PI * 2;
  U.meteor(G, M.glow, [0, 0, 1.0], 0.7, 1.3, 34); for (let i = 0; i < 11; i++) { const a = i / 11 * TAU, x = Math.sin(a), y = Math.cos(a); L.flame([x * 0.56, y * 0.56, 0.82], [x * 0.75, y * 0.75 + 0.35, -0.75], 0.42 + 0.1 * (i % 3), 0.085, i % 2 ? L.fire : L.ember, i % 2 ? L.fire : L.ember); }
  at(B, 0, 0.4, 0, () => VP.spikeRing(B, M, { n: 10, r: 1.3, len: 0.8, tilt: 0.5 }));
  { const c = [-1.2, 0.8, -0.8]; U.meteor(B, M.glow, c, 0.5, 4.1, 26); B.push().t(...c); B.mat(K.iron); for (const [a, b] of [[0.3, 0], [H2 + 0.2, 0.4]]) { B.push().rx(a).rz(b); B.revolve([[0.52, -0.05], [0.56, -0.045], [0.56, 0.045], [0.52, 0.05]], 28, { open: true, angle: 40 }); B.mat(K.brass); for (let i = 0; i < 8; i++) { const q = i / 8 * TAU; B.rivet([Math.cos(q) * 0.56, 0, Math.sin(q) * 0.56], [Math.cos(q), 0, Math.sin(q)], 0.028); } B.mat(K.iron); B.pop(); } B.pop(); B.mat(K.steel); K.chain([-0.75, 0.72, -0.6], [-0.35, 0.5, -0.35], 4, 0.03); B.mat(K.dark); B.sweep([[-1.2, 0.3, -0.8], [-1.1, 0.12, -0.7], [-0.85, 0.12, -0.55]], [0.1, 0.09, 0.12], { sub: 3, n: 8 }); }
}
