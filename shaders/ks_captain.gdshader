// The captain's own material (his HD body, tools/models/captain): the vertex-PBR layout every model has, plus what each surface is made of,
// so skin, silk, lacquer, iron and gold each catch the light their own way. No textures of his own but two small tiling ones.
//   COLOR = albedo (sRGB), baked shade in alpha   UV = (roughness, metalness)   UV2 = (glow, kind: HERO.K in tools/models/captain/engine.js)
//   CUSTOM0 = the point in his rest pose (xyz: the grain stays on him as he moves), w = how far it ripples in the wind (banner, sash ends)
shader_type spatial;
render_mode skip_vertex_transform;

uniform float emit_gain = 1.0;
uniform vec3 charge_col : source_color = vec3(1.0, 0.8, 0.3);
uniform float charge = 0.0;
uniform float heat = 0.0;
uniform bool hero = true;
instance uniform float ks_fpv = 0.0;
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;
uniform sampler2D weave_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;

varying vec3 rp;
varying vec3 rn;
varying flat float kind;
varying vec3 vT;
varying vec3 vB;

void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	rp = CUSTOM0.xyz; kind = UV2.y;
	float w = CUSTOM0.w;
	if (kind > 13.5 && kind < 14.5) {   // a wheel on a weapon: CUSTOM0 is its hub and its speed; it turns about x
		float a = TIME * w, c = cos(a), s = sin(a);
		p.yz = rp.yz + mat2(vec2(c, s), vec2(-s, c)) * (p.yz - rp.yz); n.yz = mat2(vec2(c, s), vec2(-s, c)) * n.yz; rp = p;
	} else if (w != 0.0) {   // both faces of a flag share the ripple: w is negative on its back
		float a = TIME * 5.2, m = abs(w), p1 = a - rp.y * 7.0 - m * 40.0, p2 = a * 1.7 + rp.y * 11.0 - m * 27.0;
		p += n * w * (sin(p1) * 0.6 + sin(p2) * 0.28);
		vec3 fly = normalize(cross(vec3(0.0, 1.0, 0.0), n) * sign(w) + 1e-5);
		n = normalize(n - fly * sign(w) * (cos(p1) * -24.0 * m + cos(p2) * -7.5 * m) * 0.17 - vec3(0.0, w, 0.0) * (cos(p1) * -4.2 + cos(p2) * 3.0));
	}
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (ks_fpv > 0.5) POSITION.z = mix(POSITION.w, POSITION.z, 0.1);
}

#include "res://shaders/ks_cel.gdshaderinc"

vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }

void fragment() {
	int k = int(kind + 0.5); if (k == 14) k = 13;
	vec3 base = to_linear(clamp(COLOR.rgb, 0.0, 1.0));   // (clamped: MSAA reads past a triangle's edge, and one wild value sparkles)
	float hl = dot(base, vec3(0.2126, 0.7152, 0.0722)); base = mix(vec3(hl), base, 0.92) * 0.95;
	float ao = clamp(COLOR.a, 0.0, 1.0), rough = clamp(UV.x, 0.08, 1.0), met = clamp(UV.y, 0.0, 1.0), e = max(UV2.x, 0.0), bump = 0.0;
	// the rest-pose frame, rebuilt from the screen: which way the surface faces there, and how its axes lie now
	vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX), drx = dFdx(rp), dry = dFdy(rp);
	vec3 on = cross(drx, dry); on /= max(length(on), 1e-12);
	vec3 w3 = on * on; w3 *= w3; w3 /= max(w3.x + w3.y + w3.z, 1e-6);
	float f = k == 1 ? 9.0 : k == 7 ? 7.0 : k == 2 ? 11.0 : k == 3 ? 13.0 : k == 9 || k == 11 ? 16.0 : 5.0;
	bool woven = k == 2 || k == 3 || k == 9 || k == 11;
	vec4 g;
	vec3 q = rp * f;
	if (woven) g = texture(weave_tex, q.zy) * w3.x + texture(weave_tex, q.xz) * w3.y + texture(weave_tex, q.xy) * w3.z;
	else g = texture(grain_tex, q.zy) * w3.x + texture(grain_tex, q.xz) * w3.y + texture(grain_tex, q.xy) * w3.z;
	vec4 soft = texture(grain_tex, rp.zy * 1.7) * w3.x + texture(grain_tex, rp.xz * 1.7) * w3.y + texture(grain_tex, rp.xy * 1.7) * w3.z;
	float amt = k == 1 ? 0.04 : k == 7 ? 0.55 : k == 2 ? 0.6 : k == 3 ? 0.3 : k == 9 || k == 11 ? 0.7 : k == 5 ? 0.18 : k == 15 ? 0.8 : k == 12 ? 0.25 : 0.0;
	if (k == 1) { base *= 0.97 + 0.06 * soft.b; rough = clamp(rough + 0.2, 0.6, 0.88); }
	else if (k == 2) { base *= 0.8 + 0.28 * g.a; base *= 0.88 + 0.24 * soft.b; }
	else if (k == 3) { float pat = g.b; base = mix(base, base * 1.45 + 0.012, pat * 0.55); rough = mix(rough, 0.4, pat * 0.6); base *= 0.9 + 0.16 * g.a; }
	else if (k == 4) { rough = mix(rough, 0.55, smoothstep(0.62, 0.95, soft.b) * 0.5); base = mix(base, base * 1.3 + 0.02, g.a * 0.35); rough += g.a * 0.2; base *= 0.93 + 0.14 * soft.b; }
	else if (k == 5) { base *= 0.72 + 0.5 * soft.b; rough = clamp(rough + (soft.b - 0.5) * 0.35 + g.a * 0.12, 0.2, 0.8); base += g.a * 0.05; }
	else if (k == 6) { base *= 0.86 + 0.26 * soft.b; rough = clamp(rough + (soft.b - 0.45) * 0.3 + g.a * 0.12, 0.16, 0.6); }
	else if (k == 7) { base *= 0.78 + 0.42 * soft.b; rough = clamp(rough + (soft.b - 0.5) * 0.3, 0.4, 0.9); }
	else if (k == 12) { float gr = texture(grain_tex, vec2((rp.x + rp.z * 0.7) * 9.0, rp.y * 0.8)).b; base *= 0.62 + 0.7 * gr; rough = clamp(rough + (gr - 0.5) * 0.25, 0.35, 0.9); }   // the grain runs along the haft
	else if (k == 15) { base *= (0.66 + 0.62 * soft.b) * (0.86 + 0.3 * g.b); rough = 0.93; }
	else if (k == 9 || k == 11) base *= 0.72 + 0.42 * g.a;
	// grime settles in the hollows, edges stay clean
	base *= mix(vec3(0.62, 0.52, 0.46), vec3(1.0), smoothstep(0.05, 0.75, ao));
	if (amt > 0.0) {
		vec2 b2 = (g.rg - 0.5) * amt;
		// the texture's u and v along the surface, as view-space directions (from how rest and view positions change across the pixel)
		vec3 au = w3.x > w3.y && w3.x > w3.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0), av = w3.y > w3.x && w3.y > w3.z ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
		vec3 r1 = cross(dry, on), r2 = cross(on, drx); float det = dot(drx, r1);
		if (abs(det) > 1e-14) { vec3 dir = au * b2.x + av * b2.y; vec3 vd = (dpx * dot(dir, r1) + dpy * dot(dir, r2)) / det; float l = length(vd); vd *= min(1.0, 1.2 / max(l, 1e-6)) * smoothstep(0.02, 0.35, dot(NORMAL, VIEW)); NORMAL = normalize(NORMAL + vd); }
	}
	ALBEDO = base * (1.0 - 0.6 * min(1.0, e));
	AO = ao; AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = clamp(rough, 0.05, 1.0); METALLIC = met;
	EMISSION = base * e * emit_gain + charge_col * charge * (0.1 + min(e, 2.0) * 0.32) + vec3(1.0, 0.35, 0.08) * heat * met * 0.6;
	if (k == 8) SPECULAR = 0.18;
	KS_AMBIENT
	if (k == 1) IRRADIANCE.rgb *= vec3(1.12, 0.95, 0.82);
	if (k == 4 || k == 5 || k == 6 || k == 13) {   // what polished things mirror: a warm studio, not the blue sky (gold under a blue sky turns olive)
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float up = r.y;
		vec3 env = mix(vec3(0.2, 0.13, 0.09), vec3(1.0, 0.93, 0.84), smoothstep(-0.25 - rough * 0.4, 0.3 + rough * 0.5, up)) + vec3(1.0, 0.88, 0.7) * exp(-pow((up - 0.32) / (0.12 + rough * 0.5), 2.0)) * 0.7 * (1.0 - rough);
		RADIANCE = vec4(env * dot(IRRADIANCE.rgb, vec3(0.3, 0.55, 0.15)) * 1.15, k == 6 || k == 13 ? 0.92 : k == 5 ? 0.6 : 0.5);
	}
}

void light() {
	int k = int(kind + 0.5); if (k == 14) k = 13;
	if (k == 8) {   // black hair stays black under a warm sun: a fraction of the shine, and cool
		vec3 hd, hs; ks_cel(true, NORMAL, VIEW, LIGHT, LIGHT_COLOR * ATTENUATION, ALBEDO, ROUGHNESS, METALLIC, vec3(0.0), hd, hs); DIFFUSE_LIGHT += hd; SPECULAR_LIGHT += hs * vec3(0.24, 0.28, 0.36);
	} else KS_CEL_LIGHT(k != 1)
	vec3 c = LIGHT_COLOR * ATTENUATION; float ndl = dot(NORMAL, LIGHT), nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0), vh;
	if (k == 1) {   // light soaks through skin: a red glow where it turns away, a soft second shine
		DIFFUSE_LIGHT += c * vec3(0.045, 0.014, 0.006) * smoothstep(-0.45, 0.1, ndl) * (1.0 - smoothstep(0.1, 0.65, ndl));
		SPECULAR_LIGHT += c * 0.012 * ks_ggx(NORMAL, VIEW, LIGHT, 0.36, vh) * max(ndl, 0.0);
	} else if (k == 4) {   // lacquer: a thin clear coat over the colour
		float s = ks_ggx(NORMAL, VIEW, LIGHT, 0.15, vh); SPECULAR_LIGHT += c * (0.04 + 0.96 * pow(1.0 - vh, 5.0)) * s / (1.0 + s * 0.25) * max(ndl, 0.0) * 0.9;
	} else if (k == 2 || k == 3 || k == 11) SPECULAR_LIGHT += c * ALBEDO * pow(1.0 - nv, 3.0) * smoothstep(-0.2, 0.6, ndl) * (k == 2 ? 0.2 : 0.35);   // nap and silk catch light at the edges
	else if (k == 8) {   // hair: one band of light across the locks (along the strand = up, laid on the surface)
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; vec3 st = normalize(up - NORMAL * dot(up, NORMAL) + vec3(1e-5)); float h = dot(normalize(LIGHT + VIEW), st);
		SPECULAR_LIGHT += c * vec3(0.013, 0.0105, 0.010) * pow(max(0.0, sqrt(max(0.0, 1.0 - h * h))), 60.0) * smoothstep(-0.1, 0.5, ndl);
	}
}
