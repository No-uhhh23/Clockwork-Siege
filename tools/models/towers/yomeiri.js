// Vow of the Fox Wedding: V6.2's lanterns, gates and bridal umbrella; the umbrella is held higher, clear of the redesigned fox's face and ears.
(k, TW) => {
  const { VP, vAt } = window.__ksx; vAt(k.head, 0, 1.8, 0, () => { k.head.spin(0, 0, 0, 0, 1, 0, 0, 0.6); VP.lanterns(k.head, k.M, { n: 8, r: 2.4, s: 1.2 }); k.head.nospin(); });
  vAt(k.base, 0, 0.9, 0, () => VP.toriiRing(k.base, k.M, { n: 5, r: 3.0, s: 0.75 })); vAt(k.head, 0, 1.35, -0.25, () => VP.umbrella(k.head, k.M, { r: 1.5 })); void TW;
}
