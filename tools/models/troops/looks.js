// The colours of every barracks line: HD.troopLook(name, o) -> the materials parts.js and arms.js paint with ([colour, roughness, metal, glow]).
// Warriors and the automaton of one line share a look. o.grade 0-3 (automatons): cloth and dull iron first, lacquer, then brass and gold.
HD.troopLook = (name, o = {}) => {
  const L = { // lacquer, second lacquer, cloth, second cloth, metal trim, cord, crest colour
    spear: ['#2f4a8c', '#22366c', '#27345c', '#8fa3c8', '#b39a5e', '#e2dcc8', '#6f97e8'], pike: ['#4f6b33', '#3a5226', '#3a4a2c', '#a9ad7a', '#b39a5e', '#dcd6b4', '#a8c860'],
    gun: ['#7d4a24', '#5f3618', '#4a3526', '#b98d58', '#c07c42', '#e0c08c', '#e8843a'], sword: ['#9c231a', '#74150f', '#33252a', '#7a3a34', '#c49a4c', '#ead9b0', '#e04434'],
    nodachi: ['#2b2529', '#1d181b', '#2a1a1c', '#7c1d18', '#d8a94e', '#c23326', '#d83a2a'], iai: ['#4c5564', '#39404c', '#4d586b', '#2c323e', '#9a9a94', '#8c1f18', '#c0362a'],
    mage: ['#23706c', '#195450', '#1f6460', '#c9e6d8', '#b6bfc4', '#e9f4ea', '#6fe8c4'], pyro: ['#8c2412', '#64170b', '#7c2012', '#e8a040', '#d89a3c', '#f0c060', '#ff8a2a'],
    storm: ['#3a4c78', '#2a3858', '#35466f', '#e0cf86', '#d8c474', '#f0e6b8', '#9ad0ff'], voidm: ['#45245c', '#321a44', '#3b2050', '#a07ac4', '#9a80bc', '#cbb0e4', '#c878ff'],
    bow: ['#3f6b3a', '#2e5029', '#3a5232', '#c2b47c', '#b8955a', '#e6dcb4', '#a6d468'], minigun: ['#565a64', '#41444d', '#36363c', '#a33a22', '#c4923e', '#d8a850', '#e85a30'],
    rocket: ['#6a6a34', '#505026', '#454428', '#c9a050', '#bb9444', '#e8c860', '#f0b830'], sniper: ['#48523c', '#363f2d', '#424c36', '#6d7856', '#8c8a74', '#a8a888', '#96b068'],
    rail: ['#3c5876', '#2c4259', '#2c3c4e', '#7fb0cc', '#b4c4d2', '#a8e4ff', '#7ae0ff'], club: ['#a8642a', '#7f481c', '#4a3626', '#c08a4c', '#d8a84a', '#e8c888', '#f0803a'],
    ninja: ['#34323c', '#26252d', '#25242d', '#6a1814', '#8a7650', '#8c1f1a', '#c02a22'], golem: ['#8f2f1c', '#5f3a28', '#3a2a22', '#6a4a34', '#c4923e', '#d0b078', '#e87a30'],
  }[name];
  const [lac, lac2, cloth, cloth2, trim, cord, mon] = L, g = o.grade ?? 3, mix = window.__ksx.mixHex, dull = (c, k, t = '#4a4640') => mix(c, t, k), F = o.auto && g < 2;
  const M = {
    lac: [F && g === 0 ? dull(mix(cloth, cloth2, 0.18), 0.25) : F ? dull(lac, 0.42) : lac, F ? (g ? 0.52 : 0.9) : 0.3, F ? 0.1 : 0.12, 0], lac2: [F && g === 0 ? dull(cloth, 0.35) : F ? dull(lac2, 0.42) : lac2, F ? (g ? 0.56 : 0.92) : 0.34, 0.12, 0],
    cloth: [cloth, 0.93, 0, 0], cloth2: [F ? dull(cloth2, 0.3) : cloth2, 0.92, 0, 0], trim: F ? ['#6e6355', 0.5, 0.75, 0] : [trim, 0.34, 1, 0], gold: F ? ['#7d6f5a', 0.48, 0.8, 0] : g === 2 ? ['#c49a48', 0.32, 1, 0] : ['#e2b14e', 0.27, 1, 0], cord: [cord, 0.85, 0, 0], mon: [mon, 0.7, 0, 0.18],
    iron: ['#57524f', 0.46, 0.85, 0], dark: ['#2b2726', 0.5, 0.75, 0], under: ['#241f22', 0.8, 0.15, 0], glove: ['#3b3230', 0.6, 0.4, 0], boot: ['#2e2624', 0.62, 0.35, 0], bowl: [mix(lac2, '#2a2627', 0.55), 0.34, 0.6, 0], hat: [mix(lac2, '#29282c', 0.35), 0.36, 0.35, 0],
    leather: ['#6b4426', 0.8, 0, 0], wood: ['#5c3a22', 0.62, 0, 0], rope: ['#c8ae78', 0.95, 0, 0], bone: ['#dccfae', 0.5, 0, 0], spike: ['#9a938a', 0.32, 1, 0], steel: ['#aab2ba', 0.22, 1, 0], steelD: ['#7d858e', 0.24, 1, 0], edge: ['#e8eef2', 0.16, 0.9, 0.06],
    gun: ['#4b4c52', 0.36, 0.95, 0], black: ['#0a0809', 0.9, 0, 0], copper: ['#b8693c', 0.34, 1, 0], olive: ['#5c6034', 0.6, 0.2, 0], warhead: ['#e0a02c', 0.45, 0.2, 0.1], lens: ['#8ad0ff', 0.15, 0, 1.4], scab: [mix(lac2, '#161214', 0.55), 0.25, 0.1, 0], wrap: [mix(cloth2, '#201a1c', 0.55), 0.85, 0, 0], hair: [mon, 0.9, 0, 0.06],
    bow: ['#241a18', 0.3, 0.05, 0], rattan: ['#d2b67c', 0.75, 0, 0], skin: ['#e9dcc0', 0.7, 0, 0], mask: ['#4c1a18', 0.38, 0.25, 0], menpo: ['#6a1a16', 0.36, 0.25, 0], eye: ['#ff5a20', 0.4, 0, 4.2], fire: ['#ff8428', 0.5, 0, 3.4], glow: [mon, 0.4, 0, 2.6], glowHot: [mix(mon, '#ffffff', 0.55), 0.4, 0, 3.2],
    flag: [mix(lac2, '#1a1719', 0.45), 0.92, 0, 0], flag2: [cloth2, 0.92, 0, 0], collar: [cloth2, 0.9, 0, 0], collar2: [mix(cloth2, cloth, 0.5), 0.9, 0, 0], sash: [cord, 0.88, 0, 0], sash2: [trim, 0.5, 0.6, 0],
  };
  if (o.auto) { M.mask = g === 0 ? ['#7a7268', 0.6, 0.4, 0] : g === 1 ? ['#94897a', 0.5, 0.4, 0] : ['#d9c9a4', 0.42, 0.25, 0]; M.menpo = [F ? dull(lac, 0.4) : mix(lac, '#7a1712', 0.35), 0.36, 0.2, 0]; M.eye = g === 0 ? ['#c87a3a', 0.5, 0, 0.7] : g === 1 ? ['#e89448', 0.5, 0, 1.6] : ['#ffb04a', 0.45, 0, 3.6]; if (g < 3) M.fire = ['#e8702a', 0.5, 0, 1.6]; }
  return Object.assign(M, o.over || {});
};
