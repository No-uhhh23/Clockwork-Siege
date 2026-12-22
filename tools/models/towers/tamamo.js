// Vow of Tamamo-no-Mae: V6.2's great tails and bells; her second mask is a pair of small ones hung on the gate, so the redesigned fox keeps her face.
(k, TW) => {
  const { VP, vAt } = window.__ksx; vAt(k.head, 0, 0.9, -0.3, () => VP.tails(k.head, k.M, { n: 9, len: 3.0 })); for (const x of [-1, 1]) vAt(k.head, x * 0.6, 0.86, 0.46, () => VP.mask(k.head, k.M, { kind: 'fox', s: 0.36 })); vAt(k.base, 0, 3.4, 0, () => VP.bells(k.base, k.M, { n: 8, r: 2.15 })); void TW;
}
