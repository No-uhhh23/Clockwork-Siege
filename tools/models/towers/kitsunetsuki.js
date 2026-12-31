// Vow of Fox Possession: V6.2's rope and braziers, a caged fire hanging in the shrine gate.
(k, TW) => {
  const { VP, vAt, TAU } = window.__ksx; vAt(k.base, 0, 2.6, 0, () => VP.shimenawa(k.base, k.M, { r: 2.0, n: 8 })); vAt(k.head, 0, 0.62, 0.62, () => VP.eye(k.head, k.M, { r: 0.36 })); vAt(k.base, 0, 0.9, 0, () => VP.braziers(k.base, k.M, { n: 4, r: 2.7, off: 0.4 })); 
  // six wisps wheeling round
  const H = k.head, F = TW.files.spirit(TW, H, {}); H.spin(0, 0, 0, 0, 1, 0, 0, 0.9); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; H.push().t(Math.cos(a) * 2.3, -0.5 + Math.sin(a * 2) * 0.2, Math.sin(a) * 2.3); F.blaze(0.55, 0.17, 3, F.FIRE.slice(0, 3), { seed: i + 2, w: 0.6 }); H.pop(); } H.nospin();
}
