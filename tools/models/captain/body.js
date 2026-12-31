// The captain himself: one sculpted body from the neck to the feet that grows with his armour (M: 0 the skinny farmer .. 1.55 the demon
// shogun), a head with a real face, and fists closed round a grip. Notes: tools/models/captain/README.md
(() => {
  const H = window.HERO, { THREE, lerp, clamp, mulberry32, TAU, mixHex, shade } = window.__ksx, ss = HD.smooth, V = HD.V, K = H.K, sg = (x) => x < 0 ? -1 : 1;

  // the build of a man of muscle M, and the frames his parts are sculpted in
  H.man = (L, bones, bk) => {
    const M = bk.M, sk = bk.sk, o = { M, sk, bk: bk.bk, m: bk.m, b: bones, L }, Sx = bones['armL.up'][0], Sy = bones['armL.up'][1]; o.S = [Sx, Sy, 0]; o.LX = bones['legL.thigh'][0]; o.N = bones.neck; o.y0 = bones.spine[1];
    o.NR = 0.043 + 0.019 * o.m + 0.01 * o.bk;
    o.arm = new THREE.Matrix4().makeTranslation(Sx, Sy, 0).multiply(new THREE.Matrix4().makeRotationZ(H.TH));   // the left arm's own space, shoulder at 0, hand at -y, palm side +z (front)
    o.head = new THREE.Matrix4().makeTranslation(...o.N);
    o.skin = mixHex('#a06a46', '#87563a', clamp(bk.m * 0.55 + bk.bk * 0.45, 0, 1));   // (near enough alike that a head sits on any other tier's neck)
    return o;
  };

  const torso = (f, o) => {
    const { M, sk, y0, S, NR } = o; f.km = 1.7; const Y = y => y0 + y, d = 0.35 + 0.65 * o.m, kb = 0.014;   // d: how far the muscles stand out; kb: how tightly they are cut
    f.ell([0, Y(0.25), 0.002], [0.116 + 0.046 * M, 0.185, 0.083 + 0.032 * M], { k: 0.04 });
    f.ell([0, Y(0.355), -0.008], [0.128 + 0.052 * M, 0.085, 0.066 + 0.024 * M], { k: 0.04 });
    f.ell([0, Y(0.07), 0.004], [0.098 + 0.026 * M - 0.006 * sk, 0.17, 0.073 + 0.02 * M - 0.008 * sk], { k: 0.045 });
    f.ell([0, Y(-0.1), 0.004], [0.14 + 0.018 * M, 0.1, 0.09 + 0.012 * M], { k: 0.05 });
    f.ell([0.07, Y(-0.165), -0.04 - 0.004 * M], [0.078 + 0.008 * M, 0.088, 0.07 + 0.01 * M], { k: 0.03 });
    // the neck, the traps, the collarbones
    f.cap([0, Y(0.39), -0.02], [0, Y(0.57), 0.004], NR * 1.12, NR, { k: 0.03 });
    f.cap([0.018, Y(0.5 + 0.022 * o.m), -0.028], [S[0] - 0.04, Y(0.425 + 0.012 * M), -0.014], 0.021 + 0.012 * M, 0.02 + 0.013 * M, { k: 0.034 });
    if (o.bk > 0.1) f.ell([0.055, Y(0.485), -0.028], [0.05, 0.036, 0.034], [0, 0, -0.7], { k: 0.03 });
    f.cap([0.022, Y(0.434), 0.046 + 0.018 * M], [S[0] - 0.045, Y(0.442), 0.016 + 0.008 * M], 0.0085, 0.009, { k: 0.017 });
    f.ell([0, Y(0.43), 0.078 + 0.022 * M], [0.012, 0.012, 0.012], { k: 0.016, cut: true });
    // the sternomastoids, from behind the ear to the notch
    f.cap([0.05 + 0.012 * M, Y(0.575), -0.006], [0.012, Y(0.442), 0.05 + 0.016 * M], 0.01 + 0.004 * M, 0.006 + 0.002 * M, { k: 0.016 });
    if (sk > 0.3) f.ell([0, Y(0.52), NR * 0.98], [0.009, 0.013, 0.01], { k: 0.012 });
    // chest: two plates with a hard lower edge, fanning into the arm
    const pz = 0.056 + 0.034 * M, pr = 0.016 + 0.022 * M * d;
    f.ell([0.066 + 0.022 * M, Y(0.312), pz], [0.06 + 0.024 * M, 0.054 + 0.012 * M, pr], [0.18, 0.32, -0.3], { k: kb });
    f.cap([0.1 + 0.02 * M, Y(0.335), pz - 0.004], [S[0] - 0.018, Y(0.4), 0.026 + 0.012 * M], 0.018 + 0.014 * M, 0.018 + 0.016 * M, { k: 0.03 });
    f.cap([0.04, Y(0.375), pz - 0.004], [S[0] - 0.05, Y(0.402), 0.034 + 0.02 * M], 0.013 + 0.012 * M, 0.014 + 0.012 * M, { k: 0.024 });
    if (M > 0.25) f.ell([0.102 + 0.03 * M, Y(0.283), pz + pr * 0.72], [0.0065, 0.0058, 0.0048], { k: 0.005 }); else f.ell([0.078, Y(0.3), pz + pr * 0.86], [0.0055, 0.005, 0.005], { k: 0.004 });
    // the belly's blocks between grooves, the V over the hips
    const az = 0.074 + 0.024 * M;
    if (M > 0.2) { for (let r = 0; r < 4; r++) { const y = 0.196 - r * 0.062, w = 0.029 + 0.005 * M; f.ell([0.032 + 0.003 * M, Y(y), az - (r === 3 ? 0.006 : 0) - r * 0.0015 + (r === 0 ? -0.006 : 0)], [w, r === 3 ? 0.046 : 0.0285, 0.008 + 0.0075 * M * d], [0, 0.22, r === 0 ? 0.25 : 0], { k: 0.0055 + 0.004 * (1 - d) }); }
      f.ell([0.098 + 0.02 * M, Y(0.045), 0.03 + 0.006 * M], [0.03 + 0.008 * M, 0.075, 0.045 + 0.01 * M], [0, 0, 0.12], { k: 0.012 });
      f.cap([0.13 + 0.016 * M, Y(-0.055), 0.045], [0.045, Y(-0.155), 0.082 + 0.008 * M], 0.013, 0.008, { k: 0.02 });
      for (let i = 0; i < 4; i++) f.ell([0.114 + 0.034 * M - i * 0.004, Y(0.255 - i * 0.037), 0.04 + 0.014 * M + i * 0.005], [0.012 + 0.003 * M, 0.0145, 0.026 + 0.006 * M], [0.55, 0.25, -0.35], { k: 0.008 }); }
    else { for (let i = 0; i < 5; i++) { const y = 0.24 - i * 0.031; f.cap([0.028 + i * 0.008, Y(y + 0.004), 0.081 - i * 0.003], [0.106 - i * 0.002, Y(y + 0.03), 0.026], 0.0052, 0.005, { k: 0.009 }); } }
    f.ell([0, Y(0.034), az + 0.014 + 0.004 * M], [0.0065, 0.009, 0.013], { k: 0.008, cut: true });   // navel
    // the back: lats in a V, shoulder blades with the muscle over them, the two columns by the spine
    f.ell([0.104 + 0.044 * M, Y(0.235), -0.026 - 0.004 * M], [0.034 + 0.02 * M, 0.14, 0.036 + 0.018 * M], [0.1, 0, -0.24], { k: 0.03 });
    f.ell([0.086 + 0.026 * M, Y(0.345), -0.05 - 0.02 * M], [0.046 + 0.014 * M, 0.05, 0.02 + 0.012 * M], [-0.12, 0.35, 0.3], { k: 0.014 });
    f.ell([0.07 + 0.024 * M, Y(0.292), -0.052 - 0.022 * M], [0.05 + 0.016 * M, 0.026, 0.018 + 0.012 * M], [0, 0.3, 0.42], { k: 0.012 });
    f.cap([0.028 + 0.004 * M, Y(-0.05), -0.062 - 0.006 * M], [0.026 + 0.004 * M, Y(0.24), -0.066 - 0.02 * M], 0.02 + 0.008 * M, 0.015 + 0.007 * M, { k: 0.018 });
    f.cap([0.022, Y(0.41), -0.052 - 0.014 * M], [0.02, Y(0.2), -0.07 - 0.026 * M], 0.024 + 0.012 * M, 0.008, { k: 0.018 });
    f.cap([0, Y(-0.06), -0.112 - 0.018 * M], [0, Y(0.4), -0.1 - 0.033 * M], 0.02, 0.018, { k: 0.022, cut: true });
  };
  const arm = (f, o) => {
    const { M } = o, d = 0.3 + 0.7 * o.m, U = 0.28; f.km = 1.9; f.frame(o.arm);
    f.cap([0, 0, 0], [0, -U, 0], 0.035 + 0.017 * M, 0.029 + 0.011 * M, { k: 0.034 });
    const kd = 0.012 + 0.012 * (1 - d);   // the shoulder's three heads, the outer one coming down to a point between biceps and triceps
    f.ell([0.012 + 0.012 * M, -0.03, 0], [0.036 + 0.024 * M, 0.074 + 0.02 * M, 0.036 + 0.024 * M], { k: 0.03 });
    f.ell([0.004 + 0.004 * M, -0.042, 0.022 + 0.02 * M], [0.024 + 0.018 * M, 0.066 + 0.018 * M, 0.02 + 0.014 * M], [0.12, 0, 0.12], { k: kd });
    f.ell([0.002 + 0.004 * M, -0.042, -0.024 - 0.02 * M], [0.024 + 0.018 * M, 0.062 + 0.016 * M, 0.018 + 0.014 * M], [-0.12, 0, 0.12], { k: kd });
    f.cap([0.024 + 0.024 * M, -0.05, 0], [0.024 + 0.011 * M, -0.142, 0.001], 0.018 + 0.01 * M, 0.006, { k: 0.014 });
    f.ell([-0.002, -0.166, 0.017 + 0.015 * M], [0.022 + 0.018 * M, 0.074 + 0.004 * M, 0.017 + 0.023 * M * d], [0.06, 0, 0], { k: 0.01 });
    f.ell([-0.01 - 0.004 * M, -0.125, -0.018 - 0.014 * M], [0.02 + 0.018 * M, 0.085, 0.017 + 0.018 * M * d], { k: 0.012 });
    f.ell([0.017 + 0.008 * M, -0.118, -0.012 - 0.01 * M], [0.014 + 0.014 * M, 0.062, 0.016 + 0.014 * M * d], [0, 0, 0.08], { k: 0.009 });
    f.ell([0.02 + 0.008 * M, -0.212, 0.004], [0.011 + 0.008 * M, 0.045, 0.014 + 0.007 * M], { k: 0.012 });
    f.ell([0, -U - 0.002, -0.02 - 0.006 * M], [0.017 + 0.004 * M, 0.024, 0.015 + 0.004 * M], { k: 0.014 });   // the point of the elbow
    f.cap([0, -U + 0.01, 0], [0, -0.53, 0], 0.03 + 0.011 * M, 0.021 + 0.005 * M, { k: 0.02 });
    f.ell([0.013 + 0.007 * M, -0.328, 0.01 + 0.006 * M], [0.018 + 0.013 * M * d, 0.078, 0.018 + 0.012 * M], [0.08, 0, 0.1], { k: 0.011 });   // brachioradialis
    f.ell([-0.012 - 0.006 * M, -0.352, 0.006 + 0.004 * M], [0.018 + 0.012 * M * d, 0.09, 0.02 + 0.012 * M], [0, 0, -0.05], { k: 0.012 });     // flexors
    f.ell([0.008, -0.35, -0.014 - 0.008 * M], [0.018 + 0.012 * M, 0.085, 0.014 + 0.01 * M * d], { k: 0.011 });                                // extensors
    f.ell([0.018 + 0.003 * M, -0.52, -0.006], [0.008, 0.012, 0.008], { k: 0.012 });                                                       // the wrist bone
    f.frame(null);
  };
  const leg = (f, o) => {
    const { M, LX } = o, d = 0.3 + 0.7 * o.m, y = 0.9, x = LX, kn = 0.47; f.km = 2;
    f.cap([x * 0.98, y, 0], [x, kn, 0.002], 0.074 + 0.024 * M, 0.043 + 0.012 * M, { k: 0.034 });
    f.ell([x, 0.7, 0.026 + 0.01 * M], [0.036 + 0.016 * M, 0.155, 0.034 + 0.02 * M * d], { k: 0.014 });
    f.ell([x + 0.03 + 0.012 * M, 0.68, 0.01], [0.03 + 0.014 * M, 0.145, 0.034 + 0.016 * M * d], [0, 0, -0.06], { k: 0.013 });
    f.ell([x - 0.024 - 0.008 * M, 0.565, 0.02 + 0.006 * M], [0.022 + 0.012 * M, 0.056, 0.022 + 0.013 * M], [0, 0, 0.2], { k: 0.012 });
    f.ell([x, 0.69, -0.028 - 0.01 * M], [0.036 + 0.016 * M, 0.15, 0.03 + 0.017 * M], { k: 0.016 });
    f.ell([x, kn + 0.004, 0.035 + 0.008 * M], [0.024 + 0.004 * M, 0.029, 0.014], { k: 0.012 });
    f.cap([x, kn, 0], [x, 0.075, -0.004], 0.039 + 0.011 * M, 0.0265 + 0.005 * M, { k: 0.02 });
    f.cap([x - 0.004, kn - 0.06, 0.026 + 0.008 * M], [x - 0.002, 0.13, 0.018 + 0.003 * M], 0.012 + 0.004 * M, 0.009, { k: 0.018 });
    f.ell([x - 0.014 - 0.005 * M, 0.35, -0.024 - 0.011 * M], [0.026 + 0.01 * M, 0.1, 0.026 + 0.012 * M * d], [0.06, 0, 0.05], { k: 0.01 });
    f.ell([x + 0.016 + 0.006 * M, 0.365, -0.02 - 0.01 * M], [0.023 + 0.01 * M, 0.095, 0.023 + 0.011 * M * d], [0.06, 0, -0.05], { k: 0.01 });
    f.ell([x + 0.022 + 0.008 * M, 0.33, 0.004], [0.014 + 0.006 * M, 0.11, 0.017 + 0.005 * M], { k: 0.012 });
    f.cap([x, 0.22, -0.022], [x, 0.05, -0.034], 0.012, 0.0095, { k: 0.014 });
    f.ell([x - 0.026, 0.068, 0], [0.011, 0.014, 0.013], { k: 0.012 }); f.ell([x + 0.026, 0.06, -0.006], [0.01, 0.014, 0.012], { k: 0.012 });
  };
  // the foot in the model's space, sole at 0 (toes: five, or a cleft shape for tabi)
  H.foot = (f, o, g = 0, k) => {
    const x = o.LX, w = 1.05 + 0.1 * clamp(o.M / 1.55, 0, 1), kk = { k: k ?? 0.014 };
    f.ell([x, 0.034, -0.032], [0.031 * w + g, 0.034 + g, 0.036 + g], kk); f.cap([x, 0.066, -0.004], [x, 0.03, 0.075], 0.031 * w + g, 0.021 * w + g, { k: 0.03 });
    f.ell([x - 0.012, 0.024, 0.098], [0.032 * w + g, 0.021 + g, 0.038 + g], kk); f.ell([x + 0.022 * w, 0.021, 0.07], [0.022 * w + g, 0.018 + g, 0.055 + g], kk);
    return f;
  };
  const toes = (f, o) => { const x = o.LX, w = 1.05 + 0.1 * clamp(o.M / 1.55, 0, 1), T = [[-0.03, 0.132, 0.0135, 0.036], [-0.0075, 0.138, 0.0092, 0.03], [0.0095, 0.133, 0.0088, 0.028], [0.0245, 0.124, 0.0084, 0.026], [0.038, 0.112, 0.0082, 0.022]]; for (const [dx, z, r, l] of T) { f.cap([x + dx * w, 0.021, z - l], [x + dx * w, r + 0.001, z], r * 0.95, r, { k: 0.008 }); f.ell([x + dx * w, r + 0.004, z + 0.003], [r * 1.02, r * 0.92, r * 1.05], { k: 0.005 }); } };

  // ------------------------------------------------------------------------------------------------ the head, in the neck bone's space
  const EYE = [0.0330, 0.1395, 0.0742], ER = 0.0170;
  const mouthUp = (o) => lerp(1, -0.6, ss(0.15, 0.7, o.m));
  const head = (f, o) => {
    const { M, sk } = o, J = clamp(M, 0, 1.4), hw = 1 + 0.03 * M; f.km = 1; f.frame(o.head); const kk = (k) => ({ k });
    f.ell([0, 0.19, -0.014], [0.0745 * hw, 0.079, 0.094], kk(0.02));
    f.ell([0, 0.152, 0.018], [0.0675 * hw, 0.062, 0.074], kk(0.024));
    f.ell([0, 0.105, 0.034], [(0.0535 - 0.003 * J) * hw, 0.055, 0.055], kk(0.026));
    f.cap([0.0455 * hw + 0.007 * J, 0.095, 0.002], [0.012 + 0.009 * J, 0.0485 - 0.003 * J, 0.066], 0.0155 + 0.002 * J, 0.0138 + 0.0027 * J, kk(0.03));   // the jaw's line
    f.cap([0.0535 * hw + 0.002 * J, 0.138, -0.002], [0.0465 * hw + 0.006 * J, 0.094, 0.004], 0.014, 0.0145 + 0.002 * J, kk(0.028));
    f.ell([0.0035 + 0.0067 * J, 0.0480 - 0.0035 * J, 0.0825], [0.0125 + 0.005 * J, 0.0128 + 0.0017 * J, 0.0118], kk(0.014));                                       // the chin
    // carved like a wooden figure, not like a real man: a few big clean planes, no pores, nostrils or full lips (Noah: the first face was too realistic)
    f.ell([0.0395 * hw, 0.1120 + 0.0045 * J, 0.0530], [0.0235, 0.0185 - 0.005 * J, 0.0172], [0.2, 0.75, 0.32], kk(0.026));                                        // cheekbone: one clear plane
    f.cap([0.008, 0.1635, 0.0905], [0.055 * hw, 0.1705, 0.0625], 0.0082 + 0.0034 * J, 0.0066 + 0.0022 * J, kk(0.014));                   // the brow, one bar
    f.ell([EYE[0] + 0.001, EYE[1] + 0.003, 0.1045], [0.0245, 0.0150, 0.0172], [0, 0.18, 0.06], { k: 0.016, cut: true });                       // the socket
    f.cap([0, 0.156, 0.0895], [0, 0.1125, 0.1075 + 0.003 * J], 0.0054 + 0.0010 * J, 0.0080 + 0.0018 * J, kk(0.010)); f.ell([0.0058 + 0.001 * J, 0.1085, 0.1015 + 0.002 * J], [0.0070 + 0.0012 * J, 0.0058 + 0.0008 * J, 0.0088], [0, 0.3, 0], kk(0.008));   // the nose: a plain wedge
    f.ell([0, 0.082, 0.0815], [0.0285, 0.0235, 0.0165], kk(0.02));                                                                     // round the mouth
    { const u = mouthUp(o); f.cap([0, 0.0808, 0.1025], [0.0165, 0.0808 + 0.0012 * u, 0.0955], 0.0016, 0.0013, { k: 0.0035, cut: true }); f.cap([0.0165, 0.0808 + 0.0012 * u, 0.0955], [0.0235, 0.0805 + 0.0038 * u, 0.0895], 0.0011, 0.0004, { k: 0.002, cut: true }); }   // the mouth: one line, up at the ends while he is young, firm later
    f.cap([0, 0.0738, 0.0938], [0.011, 0.0748, 0.0908], 0.0052, 0.003, kk(0.007));                                                     // the lower lip, only a hint
    // eyelids: a shell over the eyeball with a wide, simple slit drawn up at the outer corner
    f.ell(EYE, [ER + 0.0024, ER + 0.0022, ER + 0.0024], kk(0.006));
    f.ell([EYE[0], EYE[1] - 0.0010, EYE[2] + 0.0160], [0.0178, 0.0082 - 0.0016 * J, 0.0150], [0, 0.12, 0.10], { k: 0.0016, cut: true });
    // the ear
    f.ell([0.0762 * hw, 0.1385, -0.012], [0.0075, 0.0305, 0.0185], [0.18, -0.32, -0.1], kk(0.005)); f.ell([0.0835 * hw, 0.143, -0.0075], [0.0062, 0.0195, 0.0112], [0.18, -0.32, -0.1], { k: 0.005, cut: true });
    f.ell([0.0798 * hw, 0.133, -0.005], [0.0042, 0.0085, 0.006], kk(0.004)); f.ell([0.0765 * hw, 0.1165, -0.0035], [0.0056, 0.0078, 0.0075], kk(0.009));
    f.ell([0, 0.17, -0.093], [0.045, 0.045, 0.02], kk(0.03));
    f.frame(null);
  };

  // where the arm takes over from the chest: how much deeper a point is in the arm than in the body
  H.weigh = (o) => {
    const fT = new H.Field(0.03), fA = new H.Field(0.03); torso(fT, o); arm(fA, o); const b = o.b, inv = o.arm.clone().invert(), v = V(), yS = b.spine[1], yN = b.neck[1];
    return (p, head = 0) => {
      const s = sg(p[0]), side = s > 0 ? 'L' : 'R', ax = Math.abs(p[0]), w = [], y = p[1]; let a = 0;
      if (ax > 0.08 && y > yS + 0.02) { const dT = fT.at(ax, y, p[2]), dA = fA.at(ax, y, p[2]); a = ss(-0.035, 0.03, dT - dA); }
      if (a > 0.002) {
        v.set(ax, y, p[2]).applyMatrix4(inv); const l = v.y, A = 'arm' + side, e = 1 - ss(-0.055, 0.055, l + 0.28), h = 0.6 * (1 - ss(-0.012, 0.03, l + 0.54)), u = 1 - ss(-0.17, -0.02, l);   // u: the shoulder's cap swings with the arm but doesn't twist with it
        w.push([A + '.sho', a * (1 - u)], [A + '.up', a * u * (1 - e)], [A + '.fore', a * u * e * (1 - h)], [A + '.hand', a * u * e * h]);
      }
      const t = 1 - a; if (t > 0.002) {
        if (y < b.hips[1] - 0.02 && !(ax > 0.3)) {
          const G = 'leg' + side, k = 1 - ss(-0.06, 0.06, y - 0.47), q = 0.5 * (1 - ss(-0.01, 0.04, y - 0.06)), th = (1 - ss(-0.15, 0.0, y - 0.93)) * (0.35 + 0.65 * ss(0.0, 0.035, ax)), hip = 1 - th;
          w.push(['hips', t * hip], [G + '.thigh', t * th * (1 - k)], [G + '.shin', t * th * k * (1 - q)], [G + '.foot', t * th * k * q]);
          if (hip > 0 && ax < 0.035) w.push(['leg' + (s > 0 ? 'R' : 'L') + '.thigh', 0]);
        } else {
          const sp = ss(-0.09, 0.13, y - yS), nk = y > yN - 0.08 ? ss(-0.06, 0.045, y - yN) * (1 - ss(0.075, 0.13, Math.hypot(ax, p[2]))) : 0, n = head ? Math.max(nk, ss(0.02, 0.05, y - yN)) : nk;
          w.push(['neck', t * n], ['spine', t * sp * (1 - n)], ['hips', t * (1 - sp) * (1 - n)]);
        }
      }
      return w;
    };
  };

  // the same man without his cuts and cords, for clothes and armour to lie on (g: how far off him)
  H.under = (o, g = 0, parts = 'ta') => { const { M, S, y0 } = o, f = new H.Field(0.04), Y = y => y0 + y; if (parts.includes('t')) {
      f.ell([0, Y(0.25), 0.002], [0.122 + 0.056 * M + g, 0.19 + g, 0.09 + 0.042 * M + g]).ell([0, Y(0.355), -0.006], [0.13 + 0.058 * M + g, 0.09 + g, 0.072 + 0.034 * M + g]).ell([0, Y(0.07), 0.004], [0.102 + 0.03 * M + g, 0.17, 0.08 + 0.022 * M + g]).ell([0, Y(-0.1), 0.0], [0.145 + 0.02 * M + g, 0.11, 0.1 + 0.014 * M + g]);
      f.cap([0, Y(0.41), -0.018], [0, Y(0.52), 0], o.NR * 1.14 + g, o.NR + g).cap([0.018, Y(0.5 + 0.01 * M), -0.026], [S[0] - 0.02, Y(0.43 + 0.01 * M), -0.01], 0.024 + 0.014 * M + g, 0.026 + 0.018 * M + g); f.ell([0.066 + 0.022 * M, Y(0.315), 0.05 + 0.034 * M], [0.066 + 0.026 * M + g, 0.06 + 0.014 * M + g, 0.022 + 0.022 * M + g], [0.18, 0.3, -0.3]); }
    if (parts.includes('a')) { f.frame(o.arm); f.ell([0.01 + 0.012 * M, -0.03, 0], [0.042 + 0.028 * M + g, 0.085 + 0.02 * M + g, 0.044 + 0.038 * M + g]); f.cap([0, -0.02, 0], [0, -0.28, 0], 0.042 + 0.032 * M + g, 0.036 + 0.02 * M + g); f.cap([0, -0.28, 0], [0, -0.36, 0], 0.036 + 0.02 * M + g, 0.036 + 0.02 * M + g).cap([0, -0.36, 0], [0, -0.53, 0], 0.036 + 0.02 * M + g, 0.0235 + 0.006 * M + g); f.frame(null); }
    return f; };

  // the whole man as one solid
  H.solid = (o, parts = 'tahl') => { const f = new H.Field(0.02); if (parts.includes('t')) torso(f, o); if (parts.includes('a')) arm(f, o); if (parts.includes('l')) leg(f, o); if (parts.includes('f')) { H.foot(f, o); toes(f, o); } if (parts.includes('h')) head(f, o); return f; };

  H.paintSkin = (o, face) => {
    const c0 = H.hex(o.skin), red = H.hex('#a8482f'), pale = H.hex(shade(o.skin, 1.13)), dark = H.hex('#4a2c1f'), hairC = H.hex(o.bk > 0.5 ? '#2b1310' : '#1d1613'), N = o.N, cache = [];
    return (p, n) => {
      let c = c0.slice(); const q = H.noise(p[0] * 26 + 7, p[1] * 26, p[2] * 26), q2 = H.noise(p[0] * 90, p[1] * 90 + 3, p[2] * 90); c = H.mix(c, q > 0.5 ? pale : red, Math.abs(q - 0.5) * 0.2); c = c.map(v => v * (0.965 + 0.07 * q2)); let r = 0.6;
      if (face) {
        const x = Math.abs(p[0] - N[0]), y = p[1] - N[1], z = p[2] - N[2], g = (cx, cy, cz, s) => Math.exp(-((x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2) / (s * s));
        c = H.mix(c0, pale, 0.25 * (q - 0.3)); r = 0.68;   // one even tone, a warm touch on cheeks, nose and ears, a dark line for the mouth: painted, not photographed
        c = H.mix(c, red, 0.16 * g(0, 0.108, 0.115, 0.016) + 0.2 * g(0.042, 0.108, 0.075, 0.02) + 0.3 * g(0.08, 0.135, -0.01, 0.024));
        c = H.mix(c, dark, (0.8 - 0.4 * ss(0.012, 0.022, x)) * ss(0.0030, 0.0012, Math.abs(y - (x < 0.0165 ? 0.0808 + x * 0.073 * mouthUp(o) : 0.0808 + (0.0012 + (x - 0.0165) * 0.37) * mouthUp(o)))) * ss(0.0250, 0.0215, x) * ss(0.07, 0.08, z));
        c = H.mix(c, dark, 0.14 * o.m * ss(0.1, 0.07, y) * ss(-0.02, 0.02, z) * ss(0.02, 0.035, y));   // the old warrior's jaw, a shade darker
        const scalp = Math.max(ss(0.203, 0.222, y - 0.25 * Math.max(0, x - 0.045) + 0.28 * Math.min(0, z - 0.055)), ss(0.02, 0.0, z) * ss(0.105, 0.125, y) * (1 - ss(0.4, 0.8, g(0.08, 0.135, -0.01, 0.026)))); c = H.mix(c, hairC, 0.9 * scalp); if (scalp > 0.5) r = 0.6;
      } else if (o.M > 0.25) { const x = Math.abs(p[0]), y = p[1] - o.y0, d = Math.hypot(x - (0.102 + 0.03 * o.M), y - 0.283); if (p[2] > 0.05 && d < 0.02) c = H.mix(c, H.hex('#7d3f2c'), 0.7 * ss(0.0135, 0.0095, d)); }
      else { const x = Math.abs(p[0]), y = p[1] - o.y0, d = Math.hypot(x - 0.078, y - 0.3); if (p[2] > 0.05 && d < 0.02) c = H.mix(c, H.hex('#8a4a35'), 0.65 * ss(0.011, 0.008, d)); }
      return [c, r, 0, 0, K.skin];
    };
  };

  // his skin: chest, arms (to the wrist), legs as far as they show, neck and head. show: { torso, arms, legs, feet, head }
  H.addBody = (S, o, show, w) => {
    const f = H.solid(o, 'tahl' + (show.feet ? 'f' : '')), yN = o.N[1], cut = yN + 0.01 + 0.008 * o.m, pB = H.paintSkin(o, false), pH = H.paintSkin(o, true), nearHead = (p) => p[1] > yN - 0.01 ? pH(p) : pB(p);
    const lo = [-0.72, show.feet ? -0.01 : show.legs ? 0.03 : 0.82, -0.2 - 0.03 * o.M], hi = [0.72, yN + 0.08, 0.2 + 0.03 * o.M];
    S.sculpt(f.mesh(show.fine || 0.0072, lo, hi, (x, y, z) => y < cut + 0.006 && (show.torso || Math.abs(x) > o.S[0] - 0.03 || y > o.y0 + 0.26 || y < 0.55) && (y < 0.55 || y > 0.945) && (show.arms !== false || Math.abs(x) < o.S[0] + 0.1)), w, nearHead); S.tag(0, c => c[1] < 0.86 ? 'legs' : 'body');
    { const B = H.mb(), c = H.paintSkin(o, true)([0, cut, 0.05], [0, 0, 1])[0], r = o.NR * 0.97; B.use([c, 0.68, 0, 0, K.skin]); B.push().t(0, cut - yN - 0.004, 0.001); B.revolve([[r, 0], [r * 0.96, 0.012], [r * 0.7, 0.022], [0, 0.026]], 24, { open: true }); B.pop(); S.kit(B, 'neck'); S.tag('body'); }   // his neck goes on inside the head: a helmet of another tier leaves no hole
    if (show.head !== false) S.sculpt(f.mesh(0.0031, [-0.125, cut - 0.02, -0.13], [0.125, yN + 0.29, 0.14], (x, y) => y > cut - 0.004 && (!show.helm || y < yN + 0.205)), p => p[1] > yN + 0.055 ? [['neck', 1]] : w(p, 1), pH, { hide: true }); S.tag('head');
  };

  // eyeballs, brows and lashes (strands), a scar on the old warrior
  H.addFace = (S, o) => {
    const B = H.mb(), rnd = mulberry32(5), bk = o.bk, iris = bk > 0.5 ? '#8a3a14' : '#4f3016';
    for (const s of [-1, 1]) {
      const e = [s * EYE[0], EYE[1], EYE[2]], rows = [], n = 20, look = [s * -0.035, -0.02]; for (let j = 0; j <= 20; j++) { const a = j / 20 * 1.75, r = []; for (let i = 0; i < n; i++) { const t = i / n * TAU, bulge = a < 0.42 ? 0.0007 * (1 - a / 0.42) : 0, R = ER + bulge; r.push([e[0] + Math.sin(a) * Math.cos(t) * R + 0, e[1] + Math.sin(a) * Math.sin(t) * R, e[2] + Math.cos(a) * R]); } rows.push(r); }
      const ring = (i) => { const j = Math.floor(i / n), a = j / 20 * 1.75; return a < 0.29 ? H.mat.eye('#050303') : a < 0.53 ? H.mat.eye(iris) : a < 0.62 ? H.mat.eye('#1c0f0a') : H.mat.eye(a < 0.9 ? '#e2d8c8' : '#e2d8c8'); };
      B.push().t(...e).ry(look[0] * s).rx(-look[1]).t(-e[0], -e[1], -e[2]); B.use(H.mat.eye('#e2d8c8')); B.push(); B.use(H.mat.eye('#fffaf0')); B.t(e[0] - s * 0 - 0.0042, e[1] + 0.0048, e[2] + ER * 0.945); B.s(1, 1, 0.4); B.sphere(0.0023, 1); B.pop(); B.use(H.mat.eye('#e2d8c8')); B.surf(rows, { close: true, open: true, angle: 90, wear: 0, col: (i) => { const m = ring(i); if (!m._c) { const c = B.cur, p = B.part; B.use(m); m._c = B.cur; B.cur = c; B.part = p; } return m._c; } }); B.pop();
      // the brow: one bold brush stroke, thick at the nose, swept up to a point
      B.use(H.mat.hair(bk > 0.5 ? '#24100c' : '#191210'));
      { const f = H.solid(o, 'h'), rows = [], n = 18, on = (x, y) => { let z = 0.13; for (; z > 0.03; z -= 0.0006) if (f.at(x, y + o.N[1], z + o.N[2]) < 0) break; return z; };
        for (let i = 0; i <= n; i++) { const t = i / n, x = 0.0095 + 0.05 * t, yo = ss(0.7, 0.15, o.m), y = lerp(0.1595 + 0.0125 * Math.sin(t * 2.1) + 0.0015 * o.m * (t - 0.4) * 4, 0.1672 + 0.0080 * Math.sin(t * 2.45), yo), h = lerp(0.0062, 0.0048, yo) * Math.pow(Math.sin(Math.min(1, t * 5 + 0.55) * TAU / 4), 0.8) * Math.pow(1 - t, 0.55) + 0.0003, r = []; for (let q = 0; q < 8; q++) { const a = q / 8 * TAU, yy = y + Math.sin(a) * h; r.push([s * x, yy, on(x, yy) + Math.cos(a) * Math.min(0.0026, h * 0.6) + 0.0004]); } rows.push(s > 0 ? r : r.reverse()); }
        B.surf(rows, { close: true, open: false, angle: 60, wear: 0 }); }
      // the upper lid's line
      B.use(H.mat.hair('#120b09')); { const p = []; for (let i = 0; i <= 12; i++) { const t = i / 12, a = lerp(-1, 1.12, t), w = 0.0166; p.push([e[0] + s * a * w, e[1] + lerp(0.0072, 0.0058, ss(0.15, 0.7, o.m)) * (1 - a * a) + 0.0014 * a, e[2] + Math.sqrt(Math.max(0, 0.0196 ** 2 - (a * w) ** 2)) - 0.0008]); } B.sweep(p, [0.0007, 0.0014, 0.0018, 0.0015, 0.0005], { n: 6, sub: 1, wear: 0 }); }
    }
    S.kit(B, 'neck');
  };

  // a fist closed round a grip that runs along the hand's X, 5 cm past the wrist (the hand bone's space). gl: glove material or null
  H.addHands = (S, o, gl) => {
    const k = 1 + 0.17 * o.M, G = -0.05, c0 = H.hex(o.skin), red = H.hex('#a8482f');
    for (const s of [-1, 1]) {
      const f = new H.Field(0.008), q = (x, y, z) => [x * k, G + (y - G) * k, z * k], cap = (a, b, ra, rb, kk = 0.005) => f.cap(q(...a), q(...b), ra * k, rb * k, { k: kk, asym: true }), ell = (c, r, rot, kk = 0.008) => f.ell(q(...c), r.map(v => v * k), rot, { k: kk, asym: true });
      cap([0, 0.004, 0], [0, -0.004, -0.004], gl ? 0.0265 : 0.0222, gl ? 0.0235 : 0.0225, 0.012);   // the wrist is a ball about the joint, never cut away or shaded dark, so a bent wrist shows no gap
       ell([0.002, -0.026, -0.0205], [0.036, 0.034, 0.0125], [0.12, 0, 0], 0.014); ell([0.004, -0.045, -0.0275], [0.036, 0.017, 0.0095], [0.2, 0, 0], 0.01);
      ell([0.023, -0.022, -0.003], [0.0145, 0.024, 0.0165], [0.35, 0, -0.35], 0.012); ell([-0.021, -0.026, -0.006], [0.013, 0.026, 0.014], null, 0.012);
      const FN = [[0.0285, 1.0, 0.0098], [0.0098, 1.06, 0.0103], [-0.0092, 1.0, 0.0099], [-0.0272, 0.88, 0.0088]];
      for (const [x, l, r] of FN) { const a = [x * 1.02, -0.054, -0.0315], b = [x * 0.98, -0.054 - 0.0335 * l, -0.0215], c = [x * 0.95, -0.0545 - 0.0285 * l, 0.0155], d = [x * 0.93, -0.0555, 0.0268];
        ell(a, [r * 1.06, r * 1.08, r * 1.06], null, 0.004); cap(a, b, r * 1.0, r * 0.95, 0.0035); ell(b, [r * 1.02, r * 1.0, r * 1.04], null, 0.0035); cap(b, c, r * 0.95, r * 0.88, 0.003); ell(c, [r * 0.93, r * 0.94, r * 0.94], null, 0.003); cap(c, d, r * 0.86, r * 0.8, 0.003); }
      cap([0.028, -0.014, 0.004], [0.0365, -0.036, 0.024], 0.0135, 0.0112, 0.008); ell([0.0365, -0.0365, 0.0245], [0.0112, 0.0112, 0.0112], null, 0.004); cap([0.0365, -0.0365, 0.0245], [0.021, -0.057, 0.0372], 0.0104, 0.0098, 0.004); cap([0.021, -0.057, 0.0372], [0.0065, -0.066, 0.0382], 0.0098, 0.0086, 0.004);
      const M = f.mesh(0.0034, [-0.062, -0.13, -0.066], [0.062, 0.045, 0.068]), at = S.b['arm' + (s > 0 ? 'L' : 'R') + '.hand'], bn = 'arm' + (s > 0 ? 'L' : 'R');
      // the thumb always lies toward the blade, so the right hand is the left one turned over (z), not mirrored across: its palm looks the other way
      const zs = s; if (zs < 0) { for (const p of M.P) p[2] *= -1; for (const n of M.N) n[2] *= -1; for (const t of M.F) { const x = t[1]; t[1] = t[2]; t[2] = x; } }
      const base = S.P.length; M.P.forEach((p, i) => { let c = c0; const z = H.noise(p[0] * 120 + 9, p[1] * 120, p[2] * 120), kn = p[2] * zs < -0.01 && p[1] < -0.045 ? 1 : 0; c = H.mix(c, red, 0.1 + 0.22 * kn * z + 0.12 * z); S.vert([p[0] + at[0], p[1] + at[1], p[2] + at[2]], M.N[i], gl ? gl : [c, 0.5, 0, 0, K.skin], [[bn + '.hand', 1]], 0); if (p[1] > -0.032) (S.bare ||= new Set()).add(base + i); });
      for (const t of M.F) { S.F.push([base + t[0], base + t[1], base + t[2]]); S.FL.push(0); }
      // nails
      if (!gl) { const B = H.mb(); B.use([shade(o.skin, 1.25), 0.3, 0, 0, K.plain]); for (const [x, l, r] of FN) { B.push().t(...q(x * 0.93, -0.0515, 0.0345 * zs)).rx(-0.15 * zs).s(1, 1, 0.35); B.sphere(r * 0.6 * k, 1); B.pop(); } S.kit(B, bn + '.hand'); }
    }
  };
  H.EYE = EYE; H.ER = ER;
})();
