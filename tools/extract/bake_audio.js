// node bake_audio.js <projectRoot> [parts...]: bakes every sound V6.2 synthesizes at runtime into files Godot plays.
// It runs V6.2's own Web Audio code (the SFX synths, the KSFoley engine, the koto string, the stinger slicer, the gun
// roars, the ambience) inside the headless page on OfflineAudioContexts, through V6.2's own hall reverb, so the files are
// exactly what the browser game played. Parts (default: all): synth foley koto stings loops amb
//   assets/sfx/<key>.<take>.ogg + assets/sfx/sfx.json      one entry per sound key: takes, level, limits, flags
//   assets/sfx/koto/<midi>.ogg                             the koto string (stinger arpeggios and the kill ladder, in key)
//   assets/sfx/loops/*.wav                                  the minigun and the rapid-fire roars (seamless 1 s loops)
//   assets/music/stings/<track>_<name>.ogg + stings.json   the stingers cut from each track (record + 12 realms)
// Needs ffmpeg. The page is a copy of V6.2 that exposes the audio module's internals on window.__ksA.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const { open } = require('./lib');
const ROOT = process.argv[2] || path.resolve(__dirname, '../..');
const PARTS = new Set(process.argv.slice(3).length ? process.argv.slice(3) : ['synth', 'foley', 'koto', 'loops', 'amb']);   // not 'stings': the score's own (tools/music/cues.py) replaced them Dec 22
const SRC = '/home/user/Clockwork-Siege/Clockwork_SiegeV6.2.html', PATCHED = '/tmp/v62_audio.html';
const EXPOSE = 'Foley, FOLEY_OF, FOLEY_TAKES, FOLEY_LV, FOLEY_DUCK, MiniRoar, keyNote, koto, kotoKS, taiko, metal, noiseHit, tone, SFX_SYNTH, Rip, RIP_KIND, RIP_VOICE, killSound, out, D, BAKE_DUR, BAKE_LIM, BAKE_DUCK, SFX_KEEP, SFX_BIG, SFX_UI, SKIPPABLE, mtof, KSFoley, Sfx, SFX, AU, Score, Music, Ambience, STING_SEQ, SCORE_KEY, CENTER';
const SFX_DIR = path.join(ROOT, 'assets/sfx'), STING_DIR = path.join(ROOT, 'assets/music/stings');
for (const d of [SFX_DIR, SFX_DIR + '/koto', SFX_DIR + '/loops', STING_DIR]) fs.mkdirSync(d, { recursive: true });

// variants of the synth sounds whose `o` changes the sound itself (level-only options are applied at play time)
const VARS = {
  splash: [['k05', { k: 0.5 }], ['k1', { k: 1 }], ['k2', { k: 2 }]],
  gemPick: [['diamond', { gem: 'diamond' }], ['emerald', { gem: 'emerald' }], ['sapphire', { gem: 'sapphire' }], ['other', {}]],
  pwLayer: ['', 'embers', 'lightning', 'wind', 'ghost', 'blood', 'gold', 'smoke'].map(a => [a || 'plain', { aura: a || undefined, pw: 8 }]),
  storyToll: [['plain', {}], ['bend', { bend: true }]],
  clockTick: [0, 1, 2, 3, 4].flatMap(i => [['k' + i, { k: i / 4 }], ['k' + i + 't', { k: i / 4, tock: 1 }]]),
  clockWind: [['plain', { dur: 3.2 }]],
  kageWind: [1, 2, 3].map(s => ['s' + s, { size: s }]), kageSlam: [1, 2, 3].map(s => ['s' + s, { size: s }]),
  thunder: [['plain', { size: 1 }], ['big', { size: 2 }]],
  collapse: [['plain', {}], ['big', { big: true }]],
  leap: [['plain', {}], ['soft', { soft: true }]],
  lock: [0, 1, 2, 3, 4, 5, 6].map(n => ['n' + n, { n }]),
  upgrade: [2, 3, 4].map(l => ['l' + l, { level: l }]),
  gearDrop: [['plain', {}], ['epic', { rarity: 'epic' }], ['legend', { rarity: 'legend' }]],
  gearGet: [['plain', {}], ['legend', { rarity: 'legend' }]],
};
const LONG = { gateBreak: 9, bossDie: 10, storyToll: 7, defeatSting: 8, heartSting: 7, timeStop: 7, bossRoar: 7, bossHorn: 7, bossBell: 7, vowOpen: 7, ascend: 7, godMode: 7, capDown: 7 };

const wavBuf = (chs, sr) => {   // 16-bit PCM WAV from Float32 channels
  const n = chs[0].length, C = chs.length, b = Buffer.alloc(44 + n * 2 * C);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2 * C, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(C, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 2 * C, 28); b.writeUInt16LE(2 * C, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2 * C, 40);
  for (let i = 0; i < n; i++) for (let c = 0; c < C; c++) b.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(chs[c][i] * 32767))), 44 + (i * C + c) * 2);
  return b;
};
const f32 = s => { const u = Buffer.from(s, 'base64'); return new Float32Array(u.buffer, u.byteOffset, u.length / 4); };
const writeAudio = (file, r, q = 3) => {   // r = { L, R (base64 Float32), sr }
  const chs = r.R ? [f32(r.L), f32(r.R)] : [f32(r.L)];
  if (file.endsWith('.wav')) { fs.writeFileSync(file, wavBuf(chs, r.sr)); return; }
  const tmp = '/tmp/_bake.wav'; fs.writeFileSync(tmp, wavBuf(chs, r.sr));
  execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', String(q), file]);
};
const safe = k => k.replace(/\|/g, '__');

(async () => {
  if (!fs.existsSync(PATCHED) || fs.statSync(PATCHED).mtimeMs < fs.statSync(SRC).mtimeMs) {
    const h = fs.readFileSync(SRC, 'utf8'), at = 'window.__ks = { B53: {';
    if (!h.includes(at)) throw new Error('V6.2 hook not found');
    fs.writeFileSync(PATCHED, h.replace(at, `window.__ksA = { ${EXPOSE} }; ${at}`));
  }
  const { b, p } = await open({ html: PATCHED });
  p.setDefaultTimeout(600000);
  await p.evaluate(async () => {
    const A = window.__ksA, AU = A.AU;
    A.Sfx.resume(); await new Promise(r => setTimeout(r, 300)); await A.Score.load();
    const enc = a => { const u = new Uint8Array(a.buffer, a.byteOffset, a.byteLength); let s = ''; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000)); return btoa(s); };
    // render `fn(t, oc, dry, revIn)` into stereo through V6.2's hall (revIn -> 0.32 -> HP 180 -> convolver), trim, normalise
    window.KB = {
      enc,
      async render(fn, dur, o = {}) {
        const sr = 44100, oc = new OfflineAudioContext(2, Math.ceil(sr * dur), sr);
        const dry = oc.createGain(); dry.connect(oc.destination);
        const revIn = oc.createGain(); revIn.gain.value = 0.32;
        const hp = oc.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = 180;
        const cv = oc.createConvolver(); cv.normalize = false; cv.buffer = AU.rev.buffer;
        revIn.connect(hp); hp.connect(cv); cv.connect(oc.destination);
        const keep = { ctx: AU.ctx, sfx: AU.sfx, revIn: AU.revIn, amb: AU.amb }, duck0 = A.Sfx.duck; let duck = null;
        A.Sfx.duck = (s, d = 0.55) => { duck = duck ? [Math.max(duck[0], s), Math.min(duck[1], d)] : [s, d]; };
        AU.baking = !o.live; AU.bakeRev = -1; AU.bakeGain = -1;
        try { AU.ctx = oc; AU.sfx = dry; AU.revIn = revIn; AU.amb = dry; fn(0.01, oc, dry, revIn); }
        finally { Object.assign(AU, keep); AU.baking = false; A.Sfx.duck = duck0; }
        const gain = AU.bakeGain, buf = await oc.startRendering(), L = buf.getChannelData(0), R = buf.getChannelData(1);
        let last = L.length - 1; while (last > 0 && Math.abs(L[last]) < 0.0003 && Math.abs(R[last]) < 0.0003) last--;
        const n = o.full ? L.length : Math.min(L.length, last + Math.ceil(sr * 0.03));
        let pk = 0; for (let i = 0; i < n; i++) pk = Math.max(pk, Math.abs(L[i]), Math.abs(R[i]));
        if (pk < 1e-6) return { silent: true };
        const k = o.raw ? 1 : 0.98 / pk, l = new Float32Array(n), r = new Float32Array(n);
        for (let i = 0; i < n; i++) { l[i] = L[i] * k; r[i] = R[i] * k; }
        const fo = Math.min(n, Math.ceil(sr * 0.01)); if (!o.full) for (let i = 0; i < fo; i++) { const w = i / fo; l[n - 1 - i] *= w; r[n - 1 - i] *= w; }
        return { L: enc(l), R: enc(r), sr, g: o.raw ? 1 : pk / 0.98, dur: n / sr, duck, gain };
      },
      // the D() level a synth uses for its possessed version vs its normal one (V6.2's Bake.pk)
      async pk(name, o) {
        const f = A.SFX_SYNTH[name] || A.SFX[name], gainOf = oo => { const oc = new OfflineAudioContext(1, 128, 44100), keep = { ctx: AU.ctx, sfx: AU.sfx, revIn: AU.revIn };
          AU.baking = true; AU.bakeGain = -1; try { AU.ctx = oc; AU.sfx = oc.createGain(); AU.revIn = oc.createGain(); f(0.01, oo, { pan: 0, g: 1 }); } catch (e) { /* ignore */ } finally { Object.assign(AU, keep); AU.baking = false; } return AU.bakeGain; };
        const gN = gainOf(Object.assign({}, o)), gP = gainOf(Object.assign({}, o, { possessed: true }));
        return gN > 0 && gP > 0 ? gP / gN : 1;
      },
    };
  });
  const manifest = fs.existsSync(SFX_DIR + '/sfx.json') ? JSON.parse(fs.readFileSync(SFX_DIR + '/sfx.json', 'utf8')) : {};
  const put = async (key, n, job, extra = {}) => {   // n takes of one sound key
    const e = Object.assign({ n: 0, g: [], dur: [] }, extra);
    for (let i = 0; i < n; i++) {
      const r = await job(i); if (!r || r.silent) continue;
      writeAudio(`${SFX_DIR}/${safe(key)}.${e.n}.ogg`, r); e.g.push(+r.g.toFixed(5)); e.dur.push(+r.dur.toFixed(3)); e.n++;
      if (r.duck) e.duck = r.duck;
    }
    if (e.n) manifest[key] = e; else console.warn('silent:', key);
  };

  if (PARTS.has('synth')) {
    // every synth sound that the foley engine does not cover (V6.2 played those from KSFoley once its takes were ready)
    const info = await p.evaluate(() => { const A = window.__ksA, out = {};
      for (const name of Object.keys(A.SFX)) {
        const f = A.SFX_SYNTH[name] || A.SFX[name], s = f.toString();
        const lim = /allow\('([^']+)', ([^,]+), ([^)]+)\)/.exec(s);
        const ev = (x, pos) => { try { return Function('o', 'return (' + x + ')')({ possessed: pos }); } catch (e) { return null; } };
        out[name] = { foley: !!A.FOLEY_OF[name], sting: !!A.STING_SEQ[name], rnd: /vary\(|Math\.random/.test(s) || /taiko|metal|noiseHit/.test(s),
          center: /D\((o|\{\}|\{ possessed: true \}), CENTER/.test(s), nofall: /\{ pan: sp\.pan, g: (1|Math\.max)/.test(s), keep: A.SFX_KEEP.has(name), ui: A.SFX_UI.has(name), big: A.SFX_BIG.has(name), skip: A.SKIPPABLE.has(name),
          lim: lim ? [lim[1], ev(lim[2], false), ev(lim[2], true), ev(lim[3], false)] : null, bakeLim: A.BAKE_LIM[name] || null, bakeDur: A.BAKE_DUR[name] || null };
      }
      return out; });
    let done = 0;
    for (const name of Object.keys(info)) {
      const I = info[name];
      if (I.foley) continue;
      const vars = VARS[name] || [[null, {}]];
      const takes = I.rnd ? 3 : 1, dur = LONG[name] || Math.max(4.5, (I.bakeDur || 0) + 3);
      const pk = await p.evaluate(([n, o]) => KB.pk(n, o), [name, vars[0][1]]);
      for (const [suf, o] of vars) {
        const key = suf ? name + '|' + suf : name;
        await put(key, takes, () => p.evaluate(async ([n, o, d]) => { const A = window.__ksA, f = A.SFX_SYNTH[n] || A.SFX[n];
          A.Sfx.streak = 0; return KB.render(t => f(t, Object.assign({}, o), { pan: 0, g: 1 }), d); }, [name, o, dur]),
          { src: 'synth', pk: +pk.toFixed(3), lim: I.lim, center: I.center, nofall: I.nofall, keep: I.keep || I.ui, big: I.big, skip: I.skip });
      }
      if (VARS[name]) manifest[name] = { alias: vars.map(v => v[0]) };
      if (++done % 20 === 0) console.log('synth', done);
    }
    // the parts that the Godot side plays around live sounds: Rip's spin-up and casings, the minigun's casings, the kill ladder's drum
    const EXTRA = {
      ripIn: 'const d = A.out(AU.sfx, 0, 0.25); d.gain.value = 1; A.noiseHit(t, { type: "bandpass", freq: 300, fEnd: 2600, q: 0.8, a: 0.12, dur: 0.18, gain: 0.12, dest: d }); A.tone(t, { f: 55, fEnd: 110, slide: 0.3, dur: 0.35, gain: 0.12, wave: "sawtooth", lp: 400, dest: d });',
      casings: 'const d = A.out(AU.sfx, 0, 0.05); d.gain.value = 1; for (let i = 0; i < 5; i++) A.metal(t + 0.12 + i * 0.07 + Math.random() * 0.05, { f: 2600 + Math.random() * 1400, n: 2, dur: 0.07, gain: 0.012, dest: d });',
      miniCasings: 'const d = A.out(AU.sfx, 0.15, 0.05); d.gain.value = 0.8; for (let i = 0; i < 7; i++) A.metal(t + 0.08 + i * 0.06 + Math.random() * 0.05, { f: 3200 + Math.random() * 1800, n: 2, dur: 0.06, gain: 0.014, dest: d }); A.noiseHit(t + 0.02, { type: "bandpass", freq: 900, q: 1.2, dur: 0.08, gain: 0.05, dest: d });',
      kcTaiko: 'const d = A.out(AU.sfx, 0, 0.12); d.gain.value = 0.8; A.taiko(t, { f: 110, gain: 0.06, dur: 0.2, dest: d });',
    };
    for (const [key, code] of Object.entries(EXTRA))
      await put(key, 3, () => p.evaluate(async ([code]) => { const A = window.__ksA, AU = A.AU; return KB.render(Function('A', 'AU', 't', code).bind(null, A, AU), 3); }, [code]), { src: 'synth', center: true });
    console.log('synth done');
  }

  if (PARTS.has('foley')) {
    // the foley engine's takes, through the level and hall send V6.2 gave each (FOLEY_LV)
    const keys = await p.evaluate(() => { const A = window.__ksA; return Object.entries(A.FOLEY_TAKES); });
    for (const [key, n] of keys) {
      await put(key, n, i => p.evaluate(async ([k, i]) => { const A = window.__ksA, AU = A.AU, L = A.FOLEY_LV[k] || A.FOLEY_LV._, x = A.KSFoley().render(k, i, 44100);
        return KB.render((t, oc, dry, revIn) => { const b = oc.createBuffer(1, x.length, 44100); b.copyToChannel(x, 0);
          const s = oc.createBufferSource(); s.buffer = b; const g = oc.createGain(); g.gain.value = L[0]; s.connect(g); g.connect(dry);
          if (L[1] > 0) { const r = oc.createGain(); r.gain.value = L[1]; g.connect(r); r.connect(revIn); } s.start(t); }, x.length / 44100 + 3.2); }, [key, i]),
      { src: 'foley' });
    }
    console.log('foley done', keys.length);
  }

  if (PARTS.has('koto')) {
    // the koto string, one note per midi number, as the stinger arpeggios play it (gain 1, 1.3 s, hall 0.22)
    for (let m = 30; m <= 100; m++) {
      const r = await p.evaluate(async m => { const A = window.__ksA, AU = A.AU;
        return KB.render(() => { const d = A.out(AU.sfx, 0, 0.22); d.gain.value = 1; A.kotoKS(0.01, { f: A.mtof(m), dur: 1.3, gain: 1, dest: d }); }, 4.5, { live: true }); }, m);
      writeAudio(`${SFX_DIR}/koto/${m}.ogg`, r); manifest['koto:' + m] = { n: 1, g: [+r.g.toFixed(5)], dur: [+r.dur.toFixed(3)], src: 'koto' };
    }
    console.log('koto done');
  }

  if (PARTS.has('amb')) {
    // ambience: each region's frequent and rare events (the looping wind bed is silent since batch 46)
    for (const reg of ['spring', 'autumn', 'winter', 'ash'])
      for (const [kind, n] of [['ev', 6], ['rare', 3]])
        await put(`amb_${reg}_${kind}`, n, () => p.evaluate(async ([reg, kind]) => { const A = window.__ksA; A.Ambience.cur = reg;
          return KB.render(t => kind === 'ev' ? A.Ambience.event(t) : A.Ambience.rareEvent(t), 7, { live: true }); }, [reg, kind]), { src: 'amb' });
    console.log('amb done');
  }

  if (PARTS.has('loops')) {
    // the captain's minigun: MiniRoar's two seamless 1 s loops, exactly as V6.2 builds them
    const mr = await p.evaluate(() => { const A = window.__ksA; A.MiniRoar.build(); const B = A.MiniRoar.bufs, e = KB.enc;
      return ['fire', 'mot'].map(k => ({ k, L: e(B[k].getChannelData(0)), R: e(B[k].getChannelData(1)), sr: B[k].sampleRate })); });
    for (const r of mr) writeAudio(`${SFX_DIR}/loops/mini_${r.k}.wav`, r);
    // Rip, the rapid-fire roar: V6.2 builds it live (a pulse LFO at the summed fire rate over band noise, a body saw, a crack);
    // here each voice kind is rendered as a seamless 1 s loop at a ladder of fire rates, and Godot crossfades between rungs
    const RATES = [4, 7, 11, 16, 24, 36, 54];
    const kinds = await p.evaluate(() => Object.keys(window.__ksA.RIP_VOICE));
    for (const kind of kinds) for (const rate of RATES) {
      const r = await p.evaluate(async ([kind, rate]) => { const A = window.__ksA, AU = A.AU, V = A.RIP_VOICE[kind], heat = Math.min(1, Math.max(0.45, rate / 18));
        const res = await KB.render((t, c, dry, revIn) => {
          const outG = c.createGain(); outG.gain.value = 1; outG.connect(dry);
          const rv = c.createGain(); rv.gain.value = kind === 'drum' ? 0.35 : 0.2; outG.connect(rv); rv.connect(revIn);
          const am = c.createGain(); am.gain.value = 0.5; am.connect(outG);
          const lfo = c.createOscillator(); lfo.type = 'sawtooth'; lfo.frequency.value = rate;
          const depth = c.createGain(); depth.gain.value = -0.5; lfo.connect(depth); depth.connect(am.gain);
          const n = c.createBufferSource(); n.buffer = AU.noiseBuf; n.loop = true;
          const bp = c.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = V.band * (0.85 + heat * 0.3); bp.Q.value = V.q;
          n.connect(bp); bp.connect(am);
          const ck = c.createBiquadFilter(); ck.type = 'highpass'; ck.frequency.value = V.crack; const cg = c.createGain(); cg.gain.value = 0.55; n.connect(ck); ck.connect(cg); cg.connect(am);
          n.start(0); lfo.start(0);
          if (V.body) { const bo = c.createOscillator(); bo.type = 'sawtooth'; bo.frequency.value = V.body; const lp = c.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = V.lp; lp.Q.value = 1.2;
            const bg = c.createGain(); bg.gain.value = kind === 'drum' ? 1.3 : 0.75; bo.connect(lp); lp.connect(bg); bg.connect(am); bo.start(0); }
        }, 4, { live: true, full: true, raw: true });
        // keep 1 s from the steady part (whole LFO and body cycles), folding the second before it over the seam
        const sr = 44100, L = new Float32Array(Uint8Array.from(atob(res.L), ch => ch.charCodeAt(0)).buffer), R = new Float32Array(Uint8Array.from(atob(res.R), ch => ch.charCodeAt(0)).buffer);
        const a = 2 * sr, F = Math.round(0.03 * sr), cut = ch => { const o = ch.slice(a, a + sr); for (let i = 0; i < F; i++) { const w = i / F; o[i] = o[i] * w + ch[a + sr + i] * (1 - w); } return o; };
        const l = cut(L), r = cut(R); let pk = 0; for (let i = 0; i < sr; i++) pk = Math.max(pk, Math.abs(l[i]), Math.abs(r[i]));
        for (let i = 0; i < sr; i++) { l[i] *= 0.98 / pk; r[i] *= 0.98 / pk; }
        return { L: KB.enc(l), R: KB.enc(r), sr, g: pk / 0.98 }; }, [kind, rate]);
      writeAudio(`${SFX_DIR}/loops/rip_${kind}_${rate}.wav`, r);
      manifest[`rip:${kind}:${rate}`] = { n: 1, g: [+r.g.toFixed(5)], src: 'loop' };
    }
    manifest['rip:rates'] = { rates: RATES };
    console.log('loops done');
  }

  if (PARTS.has('stings')) {
    // the stingers: V6.2's Score.slice cuts each one from the playing track (O, or the drums alone O - H for 'P' slices),
    // low-passed / reversed / re-pitched as STING_SEQ says. The '~arp' koto figures stay live in Godot (they follow the beat).
    const tracks = ['record'].concat(fs.readdirSync(path.join(ROOT, 'assets/music')).filter(f => f.endsWith('.json')).map(f => f.slice(0, -5)));
    const SM = {};
    for (const id of tracks) {
      if (id !== 'record') {
        const meta = JSON.parse(fs.readFileSync(path.join(ROOT, 'assets/music', id + '.json'), 'utf8')).meta;
        const O = fs.readFileSync(path.join(ROOT, 'assets/music', id + '_O.ogg')).toString('base64'), H = fs.readFileSync(path.join(ROOT, 'assets/music', id + '_H.ogg')).toString('base64');
        await p.evaluate(async ([meta, O, H]) => { const A = window.__ksA, dec = async s => { const u = Uint8Array.from(atob(s), c => c.charCodeAt(0)); return await new OfflineAudioContext(2, 1, 44100).decodeAudioData(u.buffer); };
          window._T = { id: meta.id, O: await dec(O), H: await dec(H), hLag: 0, cues: meta.cues, lines: meta.lines, grids: meta.grids, sting: meta.sting, key: meta.key, victoryAt: meta.victoryAt }; }, [meta, O, H]);
      } else await p.evaluate(() => { window._T = window.__ksA.Score.REC; });
      const seqs = await p.evaluate(() => { const S = Object.assign({}, window.__ksA.STING_SEQ);
        S._victory = { parts: [['taiko', 0, 0.7]] }; S._defeat = { parts: [['ring', 2.6, 0.75, { rate: 0.71, lp: 1800 }], ['taiko', 2.6, 0.6, { rate: 0.71 }]] }; return S; });
      for (const [name, Q] of Object.entries(seqs)) {
        const parts = Q.parts.filter(q => q[0] !== '~arp'); if (!parts.length) continue;
        const r = await p.evaluate(async ([parts]) => { const A = window.__ksA, Sc = A.Score, T = window._T;
          let len = 0; for (const [nm, dl, , o] of parts) { const s = T.sting[nm]; if (s) len = Math.max(len, dl + Math.min(s[2], (o && o.len) || s[2]) / ((o && o.rate) || 1)); }
          return KB.render((t, oc, dry) => { const keep = { T: Sc.T, cur: Sc.cur, st: Sc.stBus }; const st = oc.createGain(); st.gain.value = 0.62; st.connect(dry);
            try { Sc.T = T; Sc.cur = null; Sc.stBus = st; for (const [nm, dl, gn, o] of parts) Sc.slice(nm, t + dl, gn, o || {}); } finally { Sc.T = keep.T; Sc.cur = keep.cur; Sc.stBus = keep.st; } }, len + 0.4, { live: true }); }, [parts]);
        if (!r || r.silent) continue;
        writeAudio(`${STING_DIR}/${id}_${name}.ogg`, r, 5);
        (SM[id] = SM[id] || {})[name] = { g: +r.g.toFixed(5), dur: +r.dur.toFixed(3) };
      }
      console.log('stings', id);
    }
    fs.writeFileSync(STING_DIR + '/stings.json', JSON.stringify(SM));
  }
  fs.writeFileSync(SFX_DIR + '/sfx.json', JSON.stringify(manifest));
  console.log('keys', Object.keys(manifest).length);
  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
