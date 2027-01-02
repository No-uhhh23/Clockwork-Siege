// The Dragon Launchers (sling line, form 5; built by tools/models/dragon_launchers.gd): dragon skin, chased gold, lacquer with gold in it, dark steel.
//   COLOR = albedo (sRGB), baked shade in alpha   UV = (roughness, metalness)   UV2 = (glow, kind)
//   CUSTOM0 = (u in repeats, v across the band 0..1, band of dragon_engrave.png (below 0: plain), a number of its own 0..1)
// The other weapons use it too (ks_arms.tres: arms_engrave.png, 24 bands; kinds 10 oiled wood, 11 metal with dark cuts, 12 dull: stone, hide, feather, cord,
// 13 dark metal laid with silver, 14 dark with light in the cuts, UV2.x = how bright; 15 a ground blade: COLOR its body, the ink its hardened edge, UV2.x light on the edge;
// 16 a wheel that turns about x: CUSTOM0 = its hub (y, z), -1, its speed; 17 dark with light of its own COLOR in the cuts)
// Kinds: 1 dragon skin, 2 gold, 3 lacquer, 4 dark steel laid with gold, 5 silk, 6 light (band -2: an eye with a slit), 7 horn, 8 soot, 9 bright steel
shader_type spatial;
render_mode skip_vertex_transform;

uniform float charge = 0.0;
uniform float heat = 0.0;
uniform float rows = 8.0;   // bands in engrave_tex
uniform vec3 cut_light : source_color = vec3(0.25, 0.85, 1.0);
uniform float storm = 0.0;   // Raijin's Twin Axes (ks_arms_storm.tres): how much lightning runs in their cuts (CapStorm); 0: no such thing
instance uniform float ks_fpv = 0.0;
uniform sampler2D engrave_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;

varying vec4 eng;
varying flat float kind;
varying vec3 op;

void vertex() {
	eng = CUSTOM0; kind = UV2.y; op = VERTEX;
	if (kind > 15.5 && kind < 16.5) {
		float a = TIME * eng.w, c = cos(a), n = sin(a); mat2 R = mat2(vec2(c, n), vec2(-n, c));
		VERTEX.yz = eng.xy + R * (VERTEX.yz - eng.xy); NORMAL.yz = R * NORMAL.yz; eng = vec4(0.0, 0.0, -1.0, 0.3);
	}
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (ks_fpv > 0.5) POSITION.z = mix(POSITION.w, POSITION.z, 0.1);
}

#include "res://shaders/ks_cel.gdshaderinc"

vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }

// a workshop for polished things to mirror: dark floor, warm ceiling, a long bright window and a smaller cool one
vec3 studio(vec3 r, float rough) {
	float s = rough * 0.55, up = r.y;
	vec3 e = mix(vec3(0.12, 0.07, 0.05), vec3(0.72, 0.66, 0.62), smoothstep(-0.3 - s, 0.55 + s, up));
	e += vec3(1.9, 1.6, 1.25) * exp(-pow((up - 0.42) / (0.1 + s), 2.0)) * (1.0 - 0.75 * rough);
	e += vec3(0.5, 0.62, 0.85) * exp(-pow((up - 0.02 + 0.25 * r.x) / (0.05 + s), 2.0)) * 0.5 * (1.0 - rough);
	return e;
}

// what wet, polished scales mirror: almost nothing, and one hard bright window, so each dome carries its own glint
vec3 glint(vec3 r, float rough) {
	float s = rough * 0.22, up = r.y, a = atan(r.x, r.z);
	vec3 e = mix(vec3(0.10, 0.05, 0.05), vec3(0.42, 0.44, 0.56), smoothstep(-0.2, 0.9, up));
	e += vec3(4.6, 4.0, 3.3) * exp(-pow((up - 0.56) / (0.05 + s), 2.0)) * (0.55 + 0.45 * smoothstep(-0.2, 0.3, sin(a * 6.0)));
	e += vec3(0.9, 1.1, 1.7) * exp(-pow((up - 0.08) / (0.06 + s), 2.0));
	return e;
}

void fragment() {
	int k = int(kind + 0.5);
	vec3 base = to_linear(clamp(COLOR.rgb, 0.0, 1.0)), N0 = NORMAL;
	float ao = clamp(COLOR.a, 0.0, 1.0), rough = clamp(UV.x, 0.08, 1.0), met = clamp(UV.y, 0.0, 1.0), e = max(UV2.x, 0.0), ink = 0.0, laid = 0.0, g_ink = 0.0, hi = 0.5; vec3 glow = vec3(0.0);
	vec2 tx = vec2(eng.x * 2048.0, eng.y * 256.0);   // in texels, so that a slope is a slope both ways
	vec2 dx = dFdx(tx), dy = dFdy(tx);
	vec4 gr = texture(grain_tex, tx / 700.0 + eng.w * 7.0);
	if (eng.z > -0.5) {
		float v = eng.y, turn = 1.0;
		if (rows > 8.5) { v = mod(v + 1.0, 2.0) - 1.0; turn = v < 0.0 ? -1.0 : 1.0; v = abs(v); }   // past its edge a band runs back mirrored
		vec2 uv = vec2(eng.x, (floor(eng.z + 0.5) + clamp(v, 0.006, 0.994)) / rows);
		vec4 g = textureGrad(engrave_tex, uv, dx / 2048.0, dy / 2048.0);
		ink = g.b; hi = g.a; laid = smoothstep(0.25, 0.6, ink); g_ink = ink;
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX), r1 = cross(py, N0), r2 = cross(N0, px);
		vec3 T = r1 * dx.x + r2 * dy.x, B = r1 * dx.y + r2 * dy.y;
		float l = max(dot(T, T), dot(B, B));
		float near = 1.0 - smoothstep(1.2, 6.0, sqrt(length(dx) * length(dy)));   // cuts finer than a pixel lie flat and dull instead of sparkling
		if (l > 1e-20) { l = inversesqrt(l); NORMAL = normalize(N0 + (T * (g.r - 0.502) + B * (g.g - 0.502) * turn) * l * mix(0.3, 1.0, near) * (k == 1 ? 1.0 : k == 5 ? 1.2 : abs(eng.z) < 0.5 ? 1.6 : 2.3) * smoothstep(0.0, 0.3, dot(N0, VIEW))); }
		if (rows > 8.5) {   // from afar a fine pattern is a tint: no stain, no flecks
			laid = mix(ink * 0.8, laid, 1.0 - smoothstep(4.0, 11.0, sqrt(length(dx) * length(dy)))); ink *= mix(0.4, 1.0, near);
		}
		rough += (1.0 - near) * 0.1;
	}
	float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (k == 1) {   // scales: blued steel that runs to crimson and gold as it turns from the eye, each a little different
		float f = clamp(pow(1.0 - nv, 1.15) + (eng.w - 0.5) * 0.34 + (gr.b - 0.5) * 0.25, 0.0, 1.0);
		vec3 film = mix(vec3(0.058, 0.056, 0.088), vec3(0.30, 0.020, 0.032), smoothstep(0.34, 0.72, f));
		film = mix(film, vec3(0.85, 0.33, 0.06), smoothstep(0.70, 1.0, f));
		base = film * (0.45 + base * 2.6);
		float rim = smoothstep(0.80, 0.97, length(vec2(fract(eng.x * 8.0) * 2.0 - 1.0, eng.y)));
		base = mix(base, vec3(0.62, 0.27, 0.055), rim * 0.7);   // gilt along its edge
		base *= 1.0 - 0.5 * ink * (1.0 - rim * 0.6); rough = clamp(rough + ink * 0.25 + (gr.b - 0.5) * 0.2 - rim * 0.05, 0.12, 0.8);
	} else if (k == 2) { base *= (0.9 + 0.2 * gr.b) * (1.0 + (hi - 0.5) * 0.35); base = mix(base, vec3(0.10, 0.034, 0.014), ink * (abs(eng.z - 3.0) < 0.5 ? 0.5 : 0.72)); rough = clamp(rough + ink * 0.35 + (gr.b - 0.5) * 0.16 + gr.a * 0.1, 0.12, 0.85); }
	else if (k == 3 || k == 4) {
		if (k == 4) { base *= 0.8 + 0.4 * gr.b; rough = clamp(rough + (gr.b - 0.5) * 0.25, 0.15, 0.8); }
		float gold = laid; base = mix(base, vec3(0.78, 0.42, 0.11), gold); met = mix(met, 1.0, gold); rough = mix(rough, 0.28, gold);
	} else if (k == 5) { base = mix(base * (0.55 + hi * 0.9), vec3(0.62, 0.52, 0.36), ink * 0.8); rough = mix(0.62, 0.45, ink); }
	else if (k == 6 && eng.z < -1.5) { float slit = smoothstep(0.10, 0.20, abs(eng.x)); base *= mix(0.05, 1.0, slit); e *= slit; }
	else if (k == 10) { base *= (1.12 - 0.72 * ink) * (0.88 + 0.24 * gr.b); rough = clamp(rough + ink * 0.25, 0.2, 0.9); }
	else if (k == 11) { base *= (1.0 - 0.72 * ink) * (0.9 + 0.2 * gr.b); rough = clamp(rough + ink * 0.3 + (gr.b - 0.5) * 0.14, 0.12, 0.85); }
	else if (k == 12) { base *= (1.0 - 0.7 * ink) * (0.72 + 0.56 * gr.b) * (0.8 + 0.4 * hi); rough = clamp(rough + (gr.b - 0.5) * 0.2, 0.3, 1.0); }
	else if (k == 13) { float sil = laid; base = mix(base * (0.8 + 0.4 * gr.b), vec3(0.62, 0.66, 0.74), sil); met = mix(met, 1.0, sil); rough = mix(rough, 0.24, sil); }
	else if (k == 14) { float li = laid * smoothstep(0.35, 0.75, g_ink); base = mix(base * (0.8 + 0.4 * gr.b), vec3(0.0), li); glow = cut_light * li * e; e = 0.0; }
	else if (k == 15) {   // the hard edge is misty white, the body a dark mirror; grains of light lie where they meet
		float h = g_ink, lip = smoothstep(0.955, 0.99, eng.y); vec3 white = min(base * 2.4 + vec3(0.24, 0.26, 0.29), vec3(0.78));
		glow = (base * 1.5 + 0.12) * e * (h * 0.5 + lip); base = mix(base * (0.72 + 0.16 * gr.b), white, clamp(h * 0.95 + lip * 0.5, 0.0, 1.0)); rough = mix(rough, 0.34, h * (1.0 - lip)); e = 0.0;
	}
	else if (k == 17) { float li = smoothstep(0.12, 0.5, g_ink); glow = base * li * e; base = vec3(0.018, 0.018, 0.026) * (0.8 + 0.4 * gr.b); e = 0.0; }
	else if (k == 7) { base *= 0.75 + 0.5 * gr.b; base *= 1.0 - ink * 0.5; }
	if (storm > 0.0) {   // pulses of light run up from the grip to the edge, and it flickers the way a storm does
		float run = op.y * 1.3 + op.z * 1.8, p1 = 0.5 + 0.5 * sin(run * 7.0 - TIME * 9.0 + 3.0 * gr.b), p2 = 0.5 + 0.5 * sin(run * 17.0 - TIME * 23.0 + 5.0 * gr.a);
		float q = (0.30 + 1.25 * p1 * p1 * p1 + 0.45 * p2 * p2 * p2 * p2) * storm;
		glow *= q; if (k == 6) { e *= 0.55 + 0.45 * q; base = mix(base, vec3(0.75, 0.92, 1.0), 0.35 * clamp(q - 0.5, 0.0, 1.0)); }
	}
	base *= mix(vec3(0.5, 0.36, 0.32), vec3(1.0), smoothstep(0.05, 0.8, ao));
	ALBEDO = base * (1.0 - 0.6 * min(1.0, e));
	AO = ao; AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = rough; METALLIC = met;
	vec3 hot = vec3(1.0, 0.35, 0.08) * heat;
	if (rows > 8.5) { float a = smoothstep(0.22, 0.74, -op.z); hot = mix(vec3(1.0, 0.07, 0.01), vec3(1.0, 0.36, 0.06), a * a) * heat * a * 1.5; }   // a minigun's barrels: cool at the root, cherry red, orange at the muzzle
	EMISSION = glow + base * e + vec3(1.0, 0.8, 0.3) * charge * 0.1 + hot * met * 0.6;
	KS_AMBIENT
	if (k != 5 && k != 7 && k != 8 && k != 12) {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		if (k == 15 || (rows > 8.5 && k == 9)) r.y = abs(r.y) * 0.8 + 0.08;   // steel shows its light whichever way it turns
		RADIANCE = vec4((k == 1 ? glint(r, rough) * 1.45 : studio(r, rough) * 1.15) * dot(IRRADIANCE.rgb, vec3(0.3, 0.55, 0.15)), 0.94);
	}
}

void light() {
	int k = int(kind + 0.5);
	KS_CEL_LIGHT(true)
	if (rows > 8.5 && k != 2) {   // the captain's warm rim turns black lacquer and blued steel brown against the sun: most of it goes
		float ndl = dot(NORMAL, LIGHT), rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * smoothstep(-0.45, 0.45, ndl);
		SPECULAR_LIGHT -= LIGHT_COLOR * ATTENUATION * rim * vec3(0.11, 0.08, 0.04) * 0.85;
	}
	if (k == 3 || k == 1 || k == 10) {   // a clear coat over the lacquer, and a wet shine on the scales
		float vh, s = ks_ggx(NORMAL, VIEW, LIGHT, k == 3 ? 0.15 : k == 10 ? 0.34 : 0.24, vh);
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * (0.04 + 0.96 * pow(1.0 - vh, 5.0)) * s / (1.0 + s * 0.25) * max(dot(NORMAL, LIGHT), 0.0) * (k == 1 ? 0.55 : rows > 8.5 ? 0.5 : 0.9);
	}
}
