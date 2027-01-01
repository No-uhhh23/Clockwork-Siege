// Clockwork Siege: V6.2 batch 47-52 BREAKING APART (FRAC_PARS / FRAC_NORMAL / FRAC_VERT / FRAC_CUT / FRAC_COLOR / FRAC_GLOW, game.js
// 14099-14240), ported onto the foes' material (ks_mob's look). A dead foe is drawn from a second copy of its model cut into pieces
// (Frac / FracGen: CUSTOM2 = the piece's centre, w = its size + 64 on an edge where it meets another piece + 128 = clockwork inside).
// The GPU flies every piece in closed form from the moment of death: cracks of hot metal open along the joints, the pieces burst
// apart, bounce twice, roll to rest, cool from orange to black iron and crumble away in embers. Before that the legs give out: the body
// drops on its belly, or falls over if it is tall and narrow (frPose). The captain's blades cut small foes clean through. One row of numbers per death in
// fr_tex (10 texels: see Frac.add); the row index rides in the instance colour's alpha (row / 256).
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
varying flat float v_in;   // 1: the eye is inside this piece (a giant's are as big as a house): it is not drawn
#include "res://shaders/ks_see_past.gdshaderinc"

#include "res://shaders/ks_vertex_pbr.gdshaderinc"

vec3 frFly(float t, vec3 v, float y0, out float q) {
	float g = 17.0; y0 = max(y0, 0.0); float t1 = (v.y + sqrt(v.y * v.y + 2.0 * g * y0)) / g, u1 = max(0.0, g * t1 - v.y) * 0.3, t2 = 2.0 * u1 / g, u2 = u1 * 0.3, t3 = 2.0 * u2 / g, y, h;
	if (t < t1) { y = y0 + v.y * t - 0.5 * g * t * t; h = t; q = t; }
	else if (t < t1 + t2) { float k = t - t1; y = u1 * k - 0.5 * g * k * k; h = t1 + k * 0.5; q = t1 + k * 0.55; }
	else if (t < t1 + t2 + t3) { float k = t - t1 - t2; y = u2 * k - 0.5 * g * k * k; h = t1 + t2 * 0.5 + k * 0.22; q = t1 + t2 * 0.55 + k * 0.2; }
	else { y = 0.0; h = t1 + t2 * 0.5 + t3 * 0.22; q = t1 + t2 * 0.55 + t3 * 0.2; }
	return vec3(v.x * h, y - y0, v.z * h);
}

// How a body goes down before it breaks open (numbers per kind: data/frac_fall.json). Nothing is ever squashed: the body is a solid thing
// that drops, and its legs turn on their own hips. "sink": the legs slide out from under it and it lands on its belly. "over" (the tall and
// narrow): the knees buckle, then it falls over, as far as the ground and no further.
struct FrPose { mat3 P; vec3 o; float low; float hip; float d0; float d1; float t; float tf; float lag; float legs; float a; float b; float k; float flop; float dist; };

float frDrop(FrPose F, float z) {   // how far the body has dropped at z (one end a moment before the other)
	float t = F.t - abs(F.lag) * clamp(0.5 + z * sign(F.lag), 0.0, 1.0), x = clamp(t / F.tf, 0.0, 1.0), e = max(0.0, t - F.tf) / F.tf;
	return max(0.0, F.d0 + F.d1 * z) * x * x * (1.0 - 0.07 * abs(sin(e * 5.0)) * exp(-e * 3.0));
}
vec3 frRigid(FrPose F, vec3 p, float z, float zl) {
	p.y -= F.legs > 0.5 ? F.d0 : F.d1 != 0.0 ? frDrop(F, z) : frDrop(F, z / zl);
	return F.P * (p - F.o) + F.o;
}
// a point p of the piece whose centre is fc (radius R), turning on c0 (ks_deform's layout), n = what its normal turns by.
// c0.w = 1000 exactly: a boss's arm or head, c1.xyz = its far end as seen from its pivot
vec3 frPose(FrPose F, vec3 p, vec3 fc, float R, vec4 c0, vec4 c1, float zl, out mat3 n) {
	n = F.P; vec3 piv = c0.xyz; float w = c0.w;
	if (w > 999.0) {
		bool own = w < 1000.005, leg = !own && (w < 1999.5 || w > 2999.5) && piv.y <= F.hip + 0.02;
		vec3 q = p - piv;
		if (leg && F.legs > 0.5) {   // knees: the thigh swings forward, the shin back
			float h = max(0.05, F.hip - F.low); float pf = floor(c1.w / 100.0);
			if (w < 1999.5) q = ks_rot(normalize(c1.xyz), -clamp(F.t / F.tf, 0.0, 1.0) * (w - 1000.0) * sin((c1.w - pf * 100.0) * F.dist + pf * 3.14159)) * q;   // out of its stride
			vec3 kn = vec3(0.0, -0.5 * h, 0.0), X = vec3(1.0, 0.0, 0.0);
			mat3 T = ks_rot(X, -F.a), S = ks_rot(X, F.b); float s = smoothstep(0.4, 0.6, -q.y / h);
			q = mix(T * q, T * kn + S * (q - kn), s); n = F.P * (s < 0.5 ? T : S);
			return frRigid(F, piv + q, piv.z, zl);
		}
		vec3 P1 = frRigid(F, piv, piv.z, zl), f = own ? c1.xyz : leg ? vec3((fc.xz - piv.xz) * F.k, F.low - piv.y).xzy : 2.0 * (fc - piv);
		f = F.P * f; q = F.P * q; float L = length(f), y = F.low - P1.y;   // y: where the ground is, seen from the hip
		bool under = f.y < y;
		if (L > 0.01 && (under || F.flop > 0.0)) {   // its far end would go into the ground: the limb turns up and out until it lies on it. One left in the air by a fall drops limp
			float s = under ? clamp((y - f.y) / (0.25 * L), 0.0, 1.0) : 0.0, ty = clamp((under ? min(y, 0.0) : mix(f.y, max(min(y, 0.0), f.y - 1.2 * L), F.flop)) / L, -0.999, 0.999);
			vec2 ou = F.P[0].xz * (own ? piv.x : fc.x) + F.P[2].xz * (own ? piv.z : fc.z) * 0.5; ou /= max(length(ou), 0.01);
			vec2 d = f.xz / L + ou * 0.5 * s; d /= max(length(d), 0.001);
			vec3 a = f / L, b = vec3(d * sqrt(1.0 - ty * ty), ty).xzy, ax = cross(a, b); float sn = length(ax);
			if (sn > 0.001) { mat3 M = ks_rot(ax / sn, atan(sn, dot(a, b))); q = M * q; n = M * F.P; }
		}
		return P1 + q;
	}
	if (w != 0.0 && abs(c1.x) > 0.9 && R > 0.0) {   // a wheel stays on the ground; those down the sides break off their axles and lie down
		vec3 P1 = frRigid(F, piv, piv.z, zl), q = F.P * (p - piv); float up = F.low + R - P1.y;
		if (up > 0.0 && piv.y < F.low + R * 1.3) {
			if (abs(piv.x) < 0.3 * R) P1.y += up;
			else { float c = clamp((P1.y - F.low) / R, 0.15, 1.0); mat3 M = ks_rot(vec3(0.0, 0.0, 1.0), -sign(piv.x) * acos(c)); q = M * q; n = M * F.P; P1.y = max(P1.y, F.low + 0.15 * R); }
		} else if (up > 0.0) P1.y += min(up, max(0.0, piv.y - P1.y));
		return P1 + q;
	}
	return frRigid(F, p, p.z, zl);
}

global uniform sampler2D ks_height;   // World.H (225 x 225 from -112, 1 m), set by Ground
uniform float has_h = 0.0;
// the ground at w (world x, z). fix: a water's face or a bridge's deck under it; past the core the slope it died on (pl = plane)
float frGround(vec2 w, float fix, float pl) {
	if (fix > -9000.0) return fix;
	vec2 g = w + 112.0;
	if (has_h < 0.5 || min(g.x, g.y) < 0.0 || max(g.x, g.y) >= 223.99) return pl;
	ivec2 i = ivec2(floor(g)); vec2 f = g - vec2(i);
	float a = texelFetch(ks_height, i, 0).r, b = texelFetch(ks_height, i + ivec2(1, 0), 0).r, c = texelFetch(ks_height, i + ivec2(0, 1), 0).r, d = texelFetch(ks_height, i + ivec2(1, 1), 0).r;
	return f.x >= f.y ? a + (b - a) * f.x + (d - b) * f.y : a + (d - c) * f.x + (c - a) * f.y;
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
	vec4 f8 = texelFetch(fr_tex, ivec2(8, frR), 0), f9 = texelFetch(fr_tex, ivec2(9, frR), 0);
	vec4 fC = CUSTOM2;
	float fGut = step(127.5, fC.w), fW = fC.w - 128.0 * fGut, fa = max(0.0, fr_t - f0.x), fEdge = step(63.5, fW), fRad = fW - 64.0 * fEdge;
	bool fCut = f2.x > 0.5 && f2.x < 1.5;
	float fTb = fCut ? 0.62 : max(0.08, f4.y), ft = min(fa, fTb);
	mat3 fI = mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz); float fs = length(fI[0]); mat3 fIi = transpose(fI) / (fs * fs);
	vec3 fO = MODEL_MATRIX[3].xyz;
	vec3 fc = fC.xyz, fcn = vec3(0.0, 1.0, 0.0);
	ks_deform(I, fc, fcn, CUSTOM0, CUSTOM1, -1.0, TIME);   // the piece's centre turns and bends with its part
	mat3 fP = mat3(1.0); vec3 fPo = vec3(0.0), fPd = vec3(0.0), fMid = vec3(0.0, f1.w, 0.0);
	FrPose F; F.P = fP; F.o = vec3(0.0, f8.w, 0.0); F.low = f8.w; F.hip = f8.z; F.d0 = f8.x; F.d1 = f8.y; F.t = ft; F.tf = max(0.05, f4.x); F.lag = 0.0; F.legs = 0.0; F.a = 0.0; F.b = 0.0; F.k = f6.w; F.flop = 0.0; F.dist = I.x;
	float fZl = max(0.2, f6.y - f6.z);
	if (!fCut && f2.y > 0.5) {
		float air = f2.y < 2.5 && f0.w > 0.25 ? sqrt(f0.w / 8.5) : 0.0;   // struck in the air: it comes down first
		if (air > 0.0) { fPd = fIi * vec3(0.0, -min(f0.w, 8.5 * ft * ft), 0.0); ft = max(0.0, ft - air); F.t = ft; }
		if (f2.y < 1.5) {   // sink: a lurch to one side as the legs go
			F.lag = f9.y; float u = clamp(ft / (F.tf * 1.15), 0.0, 1.0), l = sin(3.14159 * u) * (1.0 - 0.35 * u) * f9.x;
			F.P = ks_rot(vec3(0.0, 0.0, 1.0), -l) * ks_rot(vec3(1.0, 0.0, 0.0), 0.4 * abs(l)); F.o = vec3(sign(f9.x) * f6.x * 0.85, f8.w, f6.y * 0.5);
		} else if (f2.y < 2.5) {   // over: it buckles, then tips like a falling tree, f9.y at most, and settles
			float tl = f3.w, u = clamp(ft / F.tf, 0.0, 1.0), w = clamp((ft - F.tf * 0.7) / max(0.05, tl - F.tf * 0.7), 0.0, 1.0), e = max(0.0, ft - tl);
			float A = f9.y * (0.05 * u * u * (1.0 - w) + pow(w, 2.5) - 0.035 * abs(sin(e * 11.0)) * exp(-e * 7.0)), h = max(0.0, f8.z - f8.w), k = u * u * (3.0 - 2.0 * u);
			F.P = ks_rot(vec3(f4.w, 0.0, -f4.z), A); F.o = vec3(f4.z * f9.x, f8.w, f4.w * f9.x); F.legs = f9.z; F.flop = w * w * w;
			if (f9.z > 1.5) { F.a = 0.3 * k * (1.0 - w); F.b = min(1.5 * k, max(0.06, 1.5708 - A)); }
			else if (f9.z > 0.5) { F.a = 1.0 * k * (1.0 - w * w); F.b = F.a; }
			if (f9.z > 0.5) F.d0 = h - 0.5 * h * (cos(F.a) + cos(F.b));
			if (f7.w != 0.0) F.P = ks_rot(vec3(0.0, 1.0, 0.0), f7.w * w) * F.P;
		} else {   // a flyer: the lift goes out of it
			float e = ft * ft / (fTb * fTb); F.d0 = 0.0; F.P = ks_rot(vec3(0.0, 0.0, 1.0), -f4.z * 0.5 * e) * ks_rot(vec3(1.0, 0.0, 0.0), 0.4 * e);
			fPd = fIi * vec3(0.0, -min(f0.w * 0.5, 6.0 * ft * ft), 0.0);
		}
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
	vec3 fc1, fMd, fDo = vec3(0.0); mat3 fM = mat3(1.0), fN = fP;
	bool fPs = !fCut && f2.y > 0.5;
	if (fPs) { fc1 = frPose(F, fc, fc, fRad, CUSTOM0, CUSTOM1, fZl, fN) + fPd; fMd = frRigid(F, fMid, 0.0, fZl) + fPd; }
	else { fc1 = fP * (fc - fPo) + fPo + fPd; fMd = fP * (fMid - fPo) + fPo + fPd; }
	{
		float h1 = frH(fC.xyz + f0.y), h2 = fract(h1 * 57.31), h3 = fract(h1 * 113.7);
		vec3 cw = fI * fc1, mw = fI * fMd, ou = cw - mw; float ol = length(ou); ou = ol > 0.001 ? ou / ol : vec3(0.0, 1.0, 0.0);
		if (fa < fTb) { if (f2.x < 0.5) fDo = fIi * (ou * f1.z * 0.055 * smoothstep(0.0, fTb, fa)); }
		else {
			float tb = fa - fTb, q, pw = f0.z * (f2.x > 0.5 && f2.x < 1.5 ? 0.5 : 1.0);
			vec3 v = ou * vec3(1.0, 0.55, 1.0) * (1.5 + 2.7 * h1) * pw + vec3(f1.x, 0.0, f1.y) * (0.35 + 0.9 * h2) + fSlW * exp(-fTb / 0.4) * (0.4 + 0.5 * h1) + vec3(0.0, (1.6 + 3.4 * h3) * pw, 0.0);
			float g0 = frGround(fO.xz + cw.xz, f9.w, fO.y - f0.w + dot(cw.xz, f3.xy * (fCut ? 0.0 : 1.0))) - fO.y;
			vec3 d = frFly(tb, v, cw.y - g0 - fRad * fs * 0.5, q); vec2 at = cw.xz + d.xz;
			d.y += frGround(fO.xz + at, f9.w, fO.y - f0.w + dot(at, f3.xy * (fCut ? 0.0 : 1.0))) - fO.y - g0;   // it lands on the ground that is there
			if (f2.x < 0.5) d += ou * f1.z * 0.055;
			fDo = fIi * d; vec3 ax = normalize(vec3(h1 - 0.5, (h2 - 0.5) * 0.5, h3 - 0.5) + 0.001);
			fM = ks_rot(ax, q * (2.5 + 8.0 * h2) / (0.6 + 0.25 * f1.z));
			fDo.y -= smoothstep(f2.z, f2.z + 1.1, fa) * fRad * 0.35;
		}
	}
	if (fCut && fa < fTb) fEdge = 0.0;
	v_fr = vec4(f2.x > 0.5 && f2.x < 1.5 ? (fa < fTb ? -0.92 : fa - fTb + 0.8) : fa < fTb ? fa / fTb - 1.0 : fa - fTb, fEdge, clamp((fa - f2.z) / 0.9, 0.0, 1.0) * 1.02, 1.0);
	v_frh = f5.rgb;
	v_obj = VERTEX;
	vec3 p = VERTEX, nr = NORMAL;
	v_hide = ks_deform(I, p, nr, CUSTOM0, CUSTOM1, UV2.y, TIME);
	if (v_hide < 0.5) {
		if (f2.x > 0.5 && f2.x < 1.5) v_fr.w = (dot(p, f3.xyz) - f3.w) * f2.w;
		if (fGut > 0.5) p = fc + (p - fc) * smoothstep(0.0, 0.14, fa - fTb);   // the clockwork inside shows only when it breaks open
		vec3 fp; mat3 nn = fP;
		if (fPs) fp = frPose(F, p, fc, fRad, CUSTOM0, CUSTOM1, fZl, nn) + fPd; else fp = fP * (p - fPo) + fPo + fPd;
		p = fM * (fp - fc1) + fc1 + fDo;
		nr = fM * (nn * nr);
		if (fa > 0.0 && fa < fTb) {   // whole still: no part of it may go under the ground
			vec3 w = fI * p; float g = frGround(fO.xz + w.xz, f9.w, fO.y - f0.w + dot(w.xz, f3.xy * (fCut ? 0.0 : 1.0))) - fO.y + 0.015;
			if (w.y < g) p += fIi * vec3(0.0, (g - w.y) * smoothstep(0.0, 0.12, fa), 0.0);
		}
	}
	{ float R = fRad * fs; v_in = 1.0 - smoothstep(R + 0.45, R + 0.75, length((MODELVIEW_MATRIX * vec4(fc1 + fDo, 1.0)).xyz)); }
	v_cap = (VIEW_MATRIX * vec4(clear_at.xyz, 1.0)).xyz;
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(nr, 0.0)).xyz);
}

#include "res://shaders/ks_noise.gdshaderinc"
float frN(vec3 p) { return ks_noise3(p); }

#include "res://shaders/ks_cel.gdshaderinc"
#include "res://shaders/ks_mob_iron.gdshaderinc"

void fragment() {
	if (v_hide > 0.5 || v_fr.w < 0.0) discard;
	if (!IN_SHADOW_PASS && v_in + clear_at.w > 0.0 && ks_dither(FRAGCOORD.xy) < max(v_in, ks_see_past(VERTEX, -2.0, 0.85))) discard;
	float frD = 1.0;
	if (v_fr.z > 0.0) { frD = frN(v_obj * 4.0) * 0.6 + frN(v_obj * 11.0) * 0.4 - v_fr.z; if (frD < 0.0) discard; }
	vec3 c = srgb_to_linear(COLOR.rgb);
	float glow = UV.x >= 0.0 ? UV2.x : 0.0, metal = UV.y, rough = UV.x;
	float men = max(menace, v_flag), ms = smoothstep(0.0, 1.0, men);
	vec3 P = v_obj;
	if (!detail) c *= 0.92 * mix(0.62, 1.0, smoothstep(-0.1, 0.9, P.y));
	else {   // ks_mob's battle-worn iron (the baked hollows are folded into the colours by FracGen.mesh_tris)
		vec3 on = normalize(cross(dFdx(P), dFdy(P)));
		ks_iron(P, on, 1.0, smoothstep(0.3, 0.7, metal) * (1.0 - step(0.25, glow)), ms, c, rough, metal);
	}
	{
		float gl = step(0.25, glow), lm = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 toy = mix(vec3(lm), c, 1.35) * 1.4 + 0.02, grim = mix(vec3(lm), c, 0.55) * vec3(0.5, 0.43, 0.41);
		c = mix(c, mix(toy, grim, ms), 1.0 - gl);
	}
	float lmE = max(0.15, dot(c, vec3(0.3, 0.5, 0.2)));
	vec3 calm = mix(c, vec3(1.0, 0.42, 0.07) * lmE * 1.7, 0.85) * 0.5;
	vec3 rage = mix(c, vec3(1.0, 0.08, 0.02) * lmE * 2.6, 0.7) * 1.4;
	vec3 em = mix(calm, rage, men * men) * glow * emit_gain;
	{	vec3 R = (INV_VIEW_MATRIX * vec4(reflect(-normalize(VIEW), NORMAL), 0.0)).xyz; em += ks_ambient(R) * mix(vec3(0.03), c, metal) * (0.45 + 1.5 * (1.0 - clamp(rough, 0.0, 1.0))) * (0.75 + 0.75 * smoothstep(0.1, 0.7, R.y)) * (FRONT_FACING ? 1.0 : 0.0); }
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
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	METALLIC = metal * 0.62;
	EMISSION = em;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
