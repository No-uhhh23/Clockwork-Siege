// Vow of Ash: a field of blackened swords, burning veins, a caged fire under the bird's breast.
(k, TW) => {
  const { VP, VOW_PLUS, vAt } = window.__ksx; vAt(k.base, 0, 0.9, 0, () => VP.shards(k.base, k.M, { n: 12, r: 2.6, mat: ['#0e0c0b', 0.9, 0, 0] })); vAt(k.base, 0, 0.8, 0, () => VP.veins(k.base, k.M, { n: 16, r: 2.25, h: 3.0, y0: 0.8, seed: 9 })); vAt(k.gun, 0, -0.32, 0.16, () => VP.eye(k.gun, k.M, { r: 0.24 })); if (VOW_PLUS.kaijin) VOW_PLUS.kaijin(k); void TW;
}
