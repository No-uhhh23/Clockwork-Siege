// Clockwork Siege: V6.2 batch 47-52 BREAKING APART (FRAC_PARS / FRAC_NORMAL / FRAC_VERT / FRAC_CUT / FRAC_COLOR / FRAC_GLOW, game.js
// 14099-14240), ported onto the foes' material (ks_mob's look). A dead foe is drawn from a second copy of its model cut into pieces
// (Frac / FracGen: CUSTOM2 = the piece's centre, w = its size + 64 on an edge where it meets another piece + 128 = clockwork inside).
// The GPU flies every piece in closed form from the moment of death: cracks of hot metal open along the joints, the pieces burst
// apart, bounce twice, roll to rest, cool from orange to black iron and crumble away in embers. Giants sink to their knees and fall
// their own way (style), small foes get a last moment, the captain's blades cut them clean through. One row of numbers per death in
// fr_tex (8 texels: see Frac.add); the row index rides in the instance colour's alpha (row / 256).
// INSTANCE_CUSTOM = (dist, floor(phase) + 1024 * full menace, hide bits, spine bend) at the moment of death.
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;

uniform sampler2D fr_tex : filter_nearest;
uniform float fr_t = 0.0;
uniform float emit_gain = 1.0;
uniform float menace : hint_range(0.0, 1.0) = 0.5;
uniform bool detail = true;

varying float v_hide;
varying vec3 v_obj;
varying float v_flag;
varying vec4 v_fr;
varying vec3 v_frh;

#include "res://shaders/ks_vertex_pbr.gdshaderinc"

vec3 frFly(float t, vec3 v, float y0, out float q) {
	float g = 17.0; y0 = max(y0, 0.0); float t1 = (v.y + sqrt(v.y * v.y + 2.0 * g * y0)) / g, u1 = max(0.0, g * t1 - v.y) * 0.3, t2 = 2.0 * u1 / g, u2 = u1 * 0.3, t3 = 2.0 * u2 / g, y, h;
	if (t < t1) { y = y0 + v.y * t - 0.5 * g * t * t; h = t; q = t; }
	else if (t < t1 + t2) { float k = t - t1; y = u1 * k - 0.5 * g * k * k; h = t1 + k * 0.5; q = t1 + k * 0.55; }
	else if (t < t1 + t2 + t3) { float k = t - t1 - t2; y = u2 * k - 0.5 * g * k * k; h = t1 + t2 * 0.5 + k * 0.22; q = t1 + t2 * 0.55 + k * 0.2; }
	else { y = 0.0; h = t1 + t2 * 0.5 + t3 * 0.22; q = t1 + t2 * 0.55 + t3 * 0.2; }
	return vec3(v.x * h, y - y0, v.z * h);
}

vec3 frBend(vec3 p, float s, float k, float c, float H, vec4 g, vec2 tw) {
	float hk = 0.32 * H, y = p.y, W = max(0.05, g.x), L = max(0.2, g.y - g.z), zm = 0.5 * (g.y + g.z), lk = clamp(1.0 - y / hk, 0.0, 1.0);
	if (s > 4.5 && s < 5.5) { float hw = 0.3 * H; p.y = y < hw ? y * (1.0 - 0.4 * c) : y - hw * 0.4 * c; return p; }
	if (s > 3.5 && s < 4.5) {
		float sx = p.x / (abs(p.x) + 0.12 * W), dz = p.z - zm, sz = dz / (abs(dz) + 0.1 * L);
		p.x += sx * lk * c * W * 0.8; p.z += sz * lk * c * L * 0.12;
		p.y = y < hk ? y * mix(1.0, 0.1, k) : y - hk * 0.9 * k;
		float fl = smoothstep(zm + 0.2 * L, g.y, p.z) * 0.55 + smoothstep(zm - 0.25 * L, g.z, p.z) * 0.4;
		p.y -= fl * c * max(0.0, p.y - 0.1 * H); return p; }
	if (s > 2.5 && s < 3.5) {
		p.y = y < hk ? y * mix(1.0, 0.55, k) : y - hk * 0.45 * k;
		float Th = c * g.w; if (Th < 0.01) return p;
		float Rk = L / Th, yb = 0.45 * H, dy = p.y - yb, th = (p.z - zm) / Rk, s2 = sin(0.5 * th);
		p.y = yb - 2.0 * Rk * s2 * s2 + dy * cos(th); p.z = zm + (Rk + dy) * sin(th); return p; }
	if (s > 1.5 && s < 2.5) {
		float hl = 0.46 * H, lq = clamp(1.0 - y / hl, 0.0, 1.0), q = lq * min(k, 1.0), ox = abs(p.x) / W; lk = lq;
		p.x *= 1.0 - 0.74 * q; p.z = zm + (p.z - zm) * (1.0 - 0.42 * q);
		p.y = y < hl ? y * mix(1.0, 0.36, k) : y - hl * 0.64 * k;
		p.y += q * clamp(ox, 0.0, 1.0) * hl * 0.22 * min(k, 1.0);
		p.xz += lk * tw.x * W * 0.09 * vec2(sin(tw.y * 21.0 + p.z * 6.0 + sign(p.x) * 2.1), cos(tw.y * 17.0 + p.z * 4.0 + p.x * 3.0));
		return p; }
	p.y = y < hk ? y * mix(1.0, 0.36, k) : y - hk * 0.64 * k; p.z += k * 0.15 * H * sin(clamp(y / hk, 0.0, 1.0) * 3.14159); return p;
}

float frH(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
mat3 kr(vec3 a, float r) { return ks_rot(normalize(a), r); }

void vertex() {
	int frR = int(floor(COLOR.a * 256.0 + 0.5));
	COLOR.a = 1.0;
	vec4 I = INSTANCE_CUSTOM;
	float fl = floor(I.y / 1024.0); v_flag = fl; I.y -= fl * 1024.0;
	vec4 f0 = texelFetch(fr_tex, ivec2(0, frR), 0), f1 = texelFetch(fr_tex, ivec2(1, frR), 0), f2 = texelFetch(fr_tex, ivec2(2, frR), 0), f3 = texelFetch(fr_tex, ivec2(3, frR), 0);
	vec4 f4 = texelFetch(fr_tex, ivec2(4, frR), 0), f5 = texelFetch(fr_tex, ivec2(5, frR), 0), f6 = texelFetch(fr_tex, ivec2(6, frR), 0), f7 = texelFetch(fr_tex, ivec2(7, frR), 0);
	vec4 fC = CUSTOM2;
	float fGut = step(127.5, fC.w), fW = fC.w - 128.0 * fGut, fa = max(0.0, fr_t - f0.x), fEdge = step(63.5, fW), fRad = fW - 64.0 * fEdge;
	float fTb = f2.x < 0.5 ? (f4.y > 0.1 ? f4.y : 0.08) : f2.x < 1.5 ? 0.62 : f4.y, ft = min(fa, fTb);
	mat3 fI = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz); float fs = length(fI[0]); mat3 fIi = transpose(fI) / (fs * fs);
	vec3 fc = fC.xyz, fcn = vec3(0.0, 1.0, 0.0);
	ks_deform(I, fc, fcn, CUSTOM0, CUSTOM1, -1.0, TIME);   // the piece's centre turns and bends with its part
	mat3 fP = mat3(1.0); vec3 fPo = vec3(0.0), fPd = vec3(0.0); float fKn = 0.0, fH = f3.z, fSt = f2.y, fCu = 0.0; vec2 fTw = vec2(0.0); vec3 fMid = vec3(0.0, f1.w, 0.0);
	if (f2.x > 1.5) {   // a giant: down on its knees with a jolt, then over its own way (f2.y = style)
		float u = clamp(ft / (f4.x * 0.5), 0.0, 1.0); fKn = u < 1.0 ? u * u : 1.0 + 0.05 * sin((ft - f4.x * 0.5) * 16.0) * exp(-(ft - f4.x * 0.5) * 6.0);
		float w = clamp((ft - f4.x) / max(0.01, f4.y - f4.x), 0.0, 1.0), sd = f4.z;
		if (fSt < 0.5 || fSt > 5.5) {
			float A = 0.09 * fKn + 1.46 * pow(w, 2.3), bk = fSt > 5.5 && fSt < 6.5 ? -1.0 : 1.0;
			if (sd == 0.0) { fP = kr(vec3(1.0, 0.0, 0.0), bk * A); fPo = vec3(0.0, 0.0, bk * f4.w); } else { fP = kr(vec3(0.0, 0.0, 1.0), -sd * A); fPo = vec3(sd * f4.w, 0.0, 0.0); }
		} else if (fSt > 1.5 && fSt < 2.5) {
			float k0 = f4.x * 0.5, v = clamp((ft - k0) / max(0.01, f4.y - k0), 0.0, 1.0), tl = max(0.0, ft - k0);
			fKn = clamp(ft / max(0.01, f4.x * 0.9), 0.0, 1.0); fKn = fKn * fKn * (3.0 - 2.0 * fKn);
			fPd = vec3(0.0, -0.05 * fH * smoothstep(0.0, 0.6, v) + 0.028 * fH * sin(tl * 15.0) * exp(-tl * 5.5), 0.0);
			fP = kr(vec3(1.0, 0.0, 0.0), 0.05 * sin(3.14159 * min(1.0, v * 1.6)));
			fTw = vec2(smoothstep(0.05, 0.4, v) * (1.0 - smoothstep(0.65, 1.0, v)), ft);
		} else if (fSt > 2.5 && fSt < 3.5) {
			float v = clamp(ft / max(0.01, f4.y * 0.7), 0.0, 1.0), e = v * v * v * (v * (v * 6.0 - 15.0) + 10.0);
			fP = kr(vec3(0.0, 0.0, 1.0), -sd * 1.5708 * e); fPo = vec3(sd * f4.w, 0.0, 0.0);
			fCu = smoothstep(0.1, 1.0, clamp(ft / max(0.01, f4.y * 0.88), 0.0, 1.0)); fKn = min(fKn, 0.8);
		} else if (fSt > 3.5 && fSt < 4.5) {
			float v = clamp(ft / max(0.01, f4.x), 0.0, 1.0); fKn = v < 1.0 ? v * v : 1.0 + 0.08 * sin((ft - f4.x) * 18.0) * exp(-(ft - f4.x) * 5.0);
			fCu = smoothstep(0.0, 1.0, clamp(ft / max(0.01, f4.x * 1.5), 0.0, 1.0));
			fP = kr(vec3(0.0, 0.0, 1.0), -sd * 0.1 * sin(3.14159 * v));
		} else if (fSt > 4.5 && fSt < 5.5) {
			float v = clamp(ft / max(0.01, f4.y * 0.55), 0.0, 1.0), e = 1.0 - (1.0 - v) * (1.0 - v); fKn = 0.0;
			fCu = e + 0.1 * sin(v * 11.0) * (1.0 - v);
			fP = kr(vec3(0.0, 0.0, 1.0), -sd * 0.18 * fCu) * kr(vec3(1.0, 0.0, 0.0), 0.14 * fCu); fPo = vec3(sd * f6.x * 0.8, 0.0, f6.y * 0.8);
		}
		if (f7.w != 0.0) fP = kr(vec3(0.0, 1.0, 0.0), f7.w * smoothstep(0.0, f4.y, ft)) * fP;
	} else if (f2.x < 0.5 && f4.y > 0.1) {   // a small foe's last moment before it bursts (FRAC.vars)
		float u = clamp(ft / f4.y, 0.0, 1.0), e2 = u * u, V = f7.z, sd = f4.z;
		if (V < 1.5) { fKn = 0.75 * u; fP = kr(vec3(1.0, 0.0, 0.0), 0.6 * e2) * kr(vec3(0.0, 0.0, 1.0), -sd * 0.12 * u); fPo = vec3(0.0, 0.0, max(0.05, f6.y * 0.6)); }
		else if (V < 2.5) { float q = 1.0 - (1.0 - u) * (1.0 - u); fP = kr(vec3(0.0, 1.0, 0.0), sd * 1.2 * q) * kr(vec3(0.0, 0.0, 1.0), -sd * 0.45 * e2); fPo = vec3(sd * f6.x * 0.7, 0.0, 0.0); fKn = 0.3 * u; }
		else if (V < 3.5) { fKn = 0.4 + 0.6 * u; fPd = vec3(0.0, -0.1 * fH * e2 + 0.03 * fH * sin(u * 20.0) * (1.0 - u), 0.0); fP = kr(vec3(1.0, 0.0, 0.0), 0.08 * sin(u * 9.0)); }
		else { fPd = vec3(0.0, fH * 0.8 * sin(1.5708 * u), 0.0); fP = kr(vec3(1.0, 0.0, 0.0), -1.3 * e2 * sd) * kr(vec3(0.0, 0.0, 1.0), 0.4 * u * sd); }
	} else if (f2.x > 0.5) {   // cut through: the upper half slides off along the cut, the lower sags the other way
		vec3 n = f3.xyz, nw = normalize(fI * n); float sd = f2.w; vec3 dn = nw * nw.y - vec3(0.0, 1.0, 0.0); vec3 sl = vec3(dn.x, 0.0, dn.z) * 1.5 + vec3(f1.x, 0.0, f1.y) * 0.55; float q;
		vec3 ch = fMid + n * sd * 0.2 * f1.z / fs, vw = sd > 0.0 ? sl + vec3(0.0, 0.7, 0.0) : -sl * 0.14;
		fPo = sd > 0.0 ? ch : vec3(0.0); vec3 ax = cross(vec3(0.0, 1.0, 0.0), length(sl) > 0.05 ? normalize(sl) : vec3(1.0, 0.0, 0.0));
		if (sd > 0.0) { vec3 d = frFly(max(0.0, ft - 0.03), vw, (fI * ch).y * 0.72, q); fPd = fIi * d; fP = kr(fIi * ax, 1.9 * q); }
		else { fPd = fIi * (vw * ft); fP = kr(fIi * ax, -0.55 * ft * ft * 2.0); }
		fMid = ch;
	}
	float fSlT = min(fa, fTb); vec3 fSlW = vec3(f7.x, 0.0, f7.y), fSl = fIi * (fSlW * (f2.x > 1.5 ? 0.5 : 0.28) * (1.0 - exp(-fSlT / (f2.x > 1.5 ? 0.5 : 0.28))));
	fPd += fSl;
	vec3 fc1 = fP * (frBend(fc, fSt, fKn, fCu, fH, f6, fTw) - fPo) + fPo + fPd, fDo = vec3(0.0); mat3 fM = mat3(1.0);
	{
		float h1 = frH(fC.xyz + f0.y), h2 = fract(h1 * 57.31), h3 = fract(h1 * 113.7);
		vec3 cw = fI * fc1, mw = fI * (fP * (frBend(fMid, fSt, fKn, fCu, fH, f6, fTw) - fPo) + fPo + fPd), ou = cw - mw; float ol = length(ou); ou = ol > 0.001 ? ou / ol : vec3(0.0, 1.0, 0.0);
		if (fa < fTb) { if (f2.x < 0.5) fDo = fIi * (ou * f1.z * 0.055 * smoothstep(0.0, fTb, fa)); }
		else {
			float tb = fa - fTb, q, pw = f0.z * (f2.x > 0.5 && f2.x < 1.5 ? 0.5 : 1.0);
			vec3 v = ou * vec3(1.0, 0.55, 1.0) * (1.5 + 2.7 * h1) * pw + vec3(f1.x, 0.0, f1.y) * (0.35 + 0.9 * h2) + fSlW * exp(-fTb / 0.4) * (0.4 + 0.5 * h1) + vec3(0.0, (1.6 + 3.4 * h3) * pw, 0.0);
			vec3 d = frFly(tb, v, cw.y + f0.w - fRad * fs * 0.5, q); if (f2.x < 0.5 || f2.x > 1.5) d.y += dot(cw.xz + d.xz, f3.xy) * smoothstep(0.0, 0.5, tb);
			if (f2.x < 0.5) d += ou * f1.z * 0.055;
			fDo = fIi * d; vec3 ax = normalize(vec3(h1 - 0.5, (h2 - 0.5) * 0.5, h3 - 0.5) + 0.001);
			fM = ks_rot(ax, q * (2.5 + 8.0 * h2) / (0.6 + 0.25 * f1.z));
			fDo.y -= smoothstep(f2.z, f2.z + 1.1, fa) * fRad * 0.35;
		}
	}
	if (f2.x > 0.5 && f2.x < 1.5 && fa < fTb) fEdge = 0.0;
	v_fr = vec4(f2.x > 0.5 && f2.x < 1.5 ? (fa < fTb ? -0.92 : fa - fTb + 0.8) : fa < fTb ? fa / fTb - 1.0 : fa - fTb, fEdge, clamp((fa - f2.z) / 0.9, 0.0, 1.0) * 1.02, 1.0);
	v_frh = f5.rgb;
	v_obj = VERTEX;
	vec3 p = VERTEX, nr = NORMAL;
	v_hide = ks_deform(I, p, nr, CUSTOM0, CUSTOM1, UV2.y, TIME);
	if (v_hide < 0.5) {
		if (f2.x > 0.5 && f2.x < 1.5) v_fr.w = (dot(p, f3.xyz) - f3.w) * f2.w;
		if (fGut > 0.5) p = fc + (p - fc) * smoothstep(0.0, 0.14, fa - fTb);   // the clockwork inside shows only when it breaks open
		vec3 fp = fP * (frBend(p, fSt, fKn, fCu, fH, f6, fTw) - fPo) + fPo + fPd;
		p = fM * (fp - fc1) + fc1 + fDo;
		nr = fM * (fP * nr);
	}
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(nr, 0.0)).xyz);
}

float frHh(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float frN(vec3 p) { vec3 i = floor(p), f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(frHh(i), frHh(i + vec3(1.0, 0.0, 0.0)), u.x), mix(frHh(i + vec3(0.0, 1.0, 0.0)), frHh(i + vec3(1.0, 1.0, 0.0)), u.x), u.y),
	           mix(mix(frHh(i + vec3(0.0, 0.0, 1.0)), frHh(i + vec3(1.0, 0.0, 1.0)), u.x), mix(frHh(i + vec3(0.0, 1.0, 1.0)), frHh(i + vec3(1.0, 1.0, 1.0)), u.x), u.y), u.z); }
float mF(vec3 p) { return frN(p) * 0.5 + frN(p * 2.03 + 7.1) * 0.3 + frN(p * 4.1 - 3.3) * 0.2; }

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	if (v_hide > 0.5 || v_fr.w < 0.0) discard;
	float frD = 1.0;
	if (v_fr.z > 0.0) { frD = frN(v_obj * 4.0) * 0.6 + frN(v_obj * 11.0) * 0.4 - v_fr.z; if (frD < 0.0) discard; }
	vec3 c = srgb_to_linear(COLOR.rgb);
	float glow = UV.x >= 0.0 ? UV2.x : 0.0, metal = UV.y;
	float men = max(menace, v_flag), ms = smoothstep(0.0, 1.0, men);
	vec3 P = v_obj;
	if (!detail) c *= 0.92 * mix(0.62, 1.0, smoothstep(-0.1, 0.9, P.y));
	else {   // ks_mob's battle-worn iron
		vec3 q = P * 2.6, fq = abs(fract(q) - 0.5);
		float met = smoothstep(0.3, 0.7, metal) * (1.0 - step(0.25, glow));
		float seam = smoothstep(0.462, 0.492, max(max(fq.x, fq.y), fq.z));
		float rust = smoothstep(0.5, 0.78, mF(P * 2.1 + 1.3)) * mix(0.2, 1.0, ms);
		float gr = mF(P * 1.2 + 4.0);
		vec3 k = c * mix(0.94 + 0.12 * gr, 0.74 + 0.4 * gr, ms);
		k = mix(k, k * vec3(1.35, 0.72, 0.42) + vec3(0.06, 0.02, 0.004), rust * met * 0.7);
		k *= 1.0 - seam * 0.6 * met;
		k *= mix(mix(0.9, 0.58, ms), 1.0, smoothstep(-0.1, 0.9, P.y));
		c = k;
	}
	{
		float gl = step(0.25, glow), lm = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 toy = mix(vec3(lm), c, 1.35) * 1.4 + 0.02, grim = mix(vec3(lm), c, 0.55) * vec3(0.5, 0.43, 0.41);
		c = mix(c, mix(toy, grim, ms), 1.0 - gl);
	}
	float lmE = max(0.15, dot(c, vec3(0.3, 0.5, 0.2)));
	vec3 calm = mix(c, vec3(1.0, 0.82, 0.5) * lmE * 1.5, 0.85) * 0.5;
	vec3 rage = mix(c, vec3(1.0, 0.08, 0.02) * lmE * 2.6, 0.7) * 1.4;
	vec3 em = mix(calm, rage, men * men) * glow * emit_gain;
	// FRAC_COLOR: the insides are dark raw iron, soot as it cools
	float frIn = FRONT_FACING ? 0.0 : 1.0;
	c = mix(c, vec3(0.045, 0.038, 0.034), frIn * 0.9);
	c *= 1.0 - 0.22 * smoothstep(0.1, 1.6, v_fr.x);
	// FRAC_GLOW: the light in its eyes goes out; hot cracks along the joints and inside; the cut; embers as it crumbles
	float frC = v_fr.x < 0.0 ? mix(1.0, 0.12, v_fr.x * v_fr.x) : exp(-v_fr.x * 1.35), frE = v_fr.y * v_fr.y;
	em *= 0.2 + 0.8 * (v_fr.x < 0.0 ? 1.0 : frC);
	em += v_frh * (frE * frE * frE * frC * 0.7 + frIn * frC * (0.1 + 0.6 * smoothstep(0.35, 0.8, frN(v_obj * 5.0))));
	if (v_fr.w < 0.999) em += v_frh * exp(-v_fr.w * 30.0) * (v_fr.x < 0.0 ? 1.0 : frC) * 1.4;
	if (v_fr.z > 0.0) em += v_frh * smoothstep(0.09, 0.0, frD) * 1.3;
	ALBEDO = c;
	ROUGHNESS = clamp(UV.x, 0.04, 1.0);
	METALLIC = metal;
	EMISSION = em;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
