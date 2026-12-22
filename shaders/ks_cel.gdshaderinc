// Clockwork Siege: V6.2's soft cel lighting (CEL_PARS, game.js 6698-6735), the light() half of every lit V6.2 material.
// A gentle two-tone ramp with a little light wrapping into the shade (which never drops to black: a cool illustrative fill),
// rolled-off highlights, and a warm rim on silhouettes (not on ground seen at a glancing angle). The captain (hero) gets
// a softer terminator with a real fall-off, a cool shade, a warm band where light rolls into shadow, and a stronger rim.
// Units: V6.2 ran three r149 with legacy lights, so three's directLight.color == Godot's LIGHT_COLOR * ATTENUATION (both carry the
// PI), and a diffuse term of irradiance * albedo / PI matches DIFFUSE_LIGHT += irradiance / PI (Godot multiplies the albedo in).
// Use: #include this, then  void light() { KS_CEL_LIGHT(false) }   (or a bool uniform for the hero switch)

float ks_ggx(vec3 N, vec3 V, vec3 L, float rough, out float vdh) {
	vec3 H = normalize(L + V + vec3(1e-5));
	float nl = clamp(dot(N, L), 0.0, 1.0), nv = clamp(dot(N, V), 0.12, 1.0), nh = clamp(dot(N, H), 0.0, 1.0);
	vdh = clamp(dot(V, H), 0.0, 1.0);
	float a = rough * rough, a2 = a * a;
	float gv = nl * sqrt(a2 + (1.0 - a2) * nv * nv), gl = nv * sqrt(a2 + (1.0 - a2) * nl * nl);
	float vis = 0.5 / max(gv + gl, 1e-6);
	float dn = nh * nh * (a2 - 1.0) + 1.0;
	return vis * a2 / (3.14159265 * dn * dn);
}

// dif / spe: what to add to DIFFUSE_LIGHT / SPECULAR_LIGHT. wN = world-space normal (for the rim's ground test).
void ks_cel(bool hr, vec3 N, vec3 V, vec3 L, vec3 c, vec3 alb, float rough, float metal, vec3 wN, out vec3 dif, out vec3 spe) {
	float ndl = dot(N, L), nl = clamp(ndl, 0.0, 1.0);
	float ramp; vec3 irr;
	if (hr) {
		ramp = mix(smoothstep(-0.16, 0.5, ndl) * 0.92, nl, 0.5);
		irr = ramp * c + (1.0 - ramp) * c * vec3(0.12, 0.13, 0.17);
		irr += c * vec3(0.15, 0.055, 0.02) * smoothstep(-0.32, 0.04, ndl) * (1.0 - smoothstep(0.04, 0.42, ndl));
	} else {
		ramp = mix(smoothstep(-0.06, 0.3, ndl) * 0.86, nl, 0.3);
		irr = ramp * c + (1.0 - ramp) * c * vec3(0.16, 0.18, 0.22);
	}
	float vdh;
	float g = ks_ggx(N, V, L, max(rough, 0.22), vdh);
	vec3 f0 = mix(vec3(0.04), alb, metal);
	vec3 s = (f0 + (1.0 - f0) * pow(1.0 - vdh, 5.0)) * g;
	spe = irr * s / (1.0 + s * 0.55) * 0.8;
	dif = irr / 3.14159265;
	float nv = clamp(dot(N, V), 0.0, 1.0), rim;
	if (hr) {
		rim = pow(1.0 - nv, 2.5) * smoothstep(-0.45, 0.45, ndl);
		dif += c * rim * 0.55; spe += c * rim * vec3(0.11, 0.08, 0.04);
	} else {
		rim = pow(1.0 - nv, 3.0) * smoothstep(-0.35, 0.5, ndl) * (1.0 - smoothstep(0.5, 0.9, wN.y));
		dif += c * rim * 0.35; spe += c * rim * vec3(0.07, 0.05, 0.025);
	}
}

#define KS_CEL_LIGHT(HERO) { vec3 ksD, ksS; ks_cel(HERO, NORMAL, VIEW, LIGHT, LIGHT_COLOR * ATTENUATION, ALBEDO, ROUGHNESS, METALLIC, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, ksD, ksS); DIFFUSE_LIGHT += ksD; SPECULAR_LIGHT += ksS; }

// V6.2's ambient (hemi light + env map diffuse), from KsLook.ambient's globals. wN = world normal. Use at the end of fragment():
//   KS_AMBIENT   (writes IRRADIANCE; its alpha ks_amb_on mixes it over Godot's ambient)
global uniform vec3 ks_sh0; global uniform vec3 ks_sh1; global uniform vec3 ks_sh2; global uniform vec3 ks_sh3; global uniform vec3 ks_sh4;
global uniform vec3 ks_sh5; global uniform vec3 ks_sh6; global uniform vec3 ks_sh7; global uniform vec3 ks_sh8;
global uniform vec3 ks_hemi_sky; global uniform vec3 ks_hemi_gnd; global uniform float ks_amb_on;
vec3 ks_ambient(vec3 n) {
	vec3 e = ks_sh0 * 0.282095 + ks_sh1 * (0.488603 * n.y) + ks_sh2 * (0.488603 * n.z) + ks_sh3 * (0.488603 * n.x)
		+ ks_sh4 * (1.092548 * n.x * n.y) + ks_sh5 * (1.092548 * n.y * n.z) + ks_sh6 * (0.315392 * (3.0 * n.z * n.z - 1.0))
		+ ks_sh7 * (1.092548 * n.x * n.z) + ks_sh8 * (0.546274 * (n.x * n.x - n.y * n.y));
	return max(e, vec3(0.0)) + mix(ks_hemi_gnd, ks_hemi_sky, n.y * 0.5 + 0.5);
}
#define KS_AMBIENT { IRRADIANCE = vec4(ks_ambient(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)), ks_amb_on); }
