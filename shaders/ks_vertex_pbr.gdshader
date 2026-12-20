// Clockwork Siege: the V6.2 "vertex-PBR" material (MAT in the three.js original, game.js 6786-7400), ported.
// Every exported model (assets/models/**.glb) carries its whole look in vertex data, no textures:
//   COLOR  = albedo, sRGB-encoded            UV  = (roughness, metalness)       UV2 = (emissive strength, part index)
//   CUSTOM0 = spinC (pivot xyz, k)           CUSTOM1 = spinA (axis xyz, rate)   (only on meshes that move parts)
// Spin modes (k = spinC.w), exactly as V6.2:  plain: angle = k*dist + rate*time;  1000+amp: swings with distance;
//   2000+amp: sways with time;  3000+L*10+amp: writhes (tentacles);  4000+thigh+amp: leg with a knee;
//   5000+amp: arm swing while walking;  6000+amp: weapon-arm blow.  (rate: +100 = half-cycle phase)
// Per-instance data (MultiMesh INSTANCE_CUSTOM, or the instance uniforms below for single meshes):
//   x = distance walked, y = phase (+ walk weight * 64 packed as floor(y/512)), z = hidden-part bits (+ blow 0..1 in the fraction),
//   w = spine bend (rad per metre along +z).
shader_type spatial;
render_mode skip_vertex_transform;

uniform float emit_gain = 1.0;          // uEmit
uniform vec3 charge_col : source_color = vec3(1.0, 0.8, 0.3);
uniform float charge = 0.0;             // uCharge (possession / tower charge glow)
uniform float heat = 0.0;               // uHeat (hot barrels)
uniform bool use_instance_custom = false;
instance uniform vec4 ks_inst = vec4(0.0);   // same layout as INSTANCE_CUSTOM, for plain MeshInstance3D

varying float v_hide;

mat3 ks_rot(vec3 a, float ang) {
	float s = sin(ang), c = cos(ang), oc = 1.0 - c;
	return mat3(vec3(oc*a.x*a.x+c, oc*a.x*a.y+a.z*s, oc*a.z*a.x-a.y*s),
	            vec3(oc*a.x*a.y-a.z*s, oc*a.y*a.y+c, oc*a.y*a.z+a.x*s),
	            vec3(oc*a.z*a.x+a.y*s, oc*a.y*a.z-a.x*s, oc*a.z*a.z+c));
}

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	vec4 I = use_instance_custom ? INSTANCE_CUSTOM : ks_inst;
	float wq = floor(I.y / 512.0);
	float dist = I.x, phase = I.y - wq * 512.0, walk = wq / 64.0, strike = fract(I.z);
	vec4 spinC = CUSTOM0, spinA = CUSTOM1;
	mat3 R = mat3(1.0); vec3 T = vec3(0.0); bool spin = false;
	float ang = spinC.w * dist + spinA.w * (TIME + phase);
	if (spinC.w > 3999.5) {
		float pf = floor(spinA.w / 100.0), om = spinA.w - pf * 100.0, ph = om * dist + pf * 3.14159;
		vec3 gA = normalize(spinA.xyz);
		if (spinC.w > 5999.5) { R = ks_rot(gA, (spinC.w - 6000.0) * strike); }
		else if (spinC.w > 4999.5) { R = ks_rot(gA, (spinC.w - 5000.0) * walk * sin(ph)); }
		else {
			float lv = spinC.w - 4000.0, lq = floor(lv + 0.001), la = lv - lq, lL = lq * 0.01, w = walk;
			float hip = la * min(w, 1.25) * sin(ph);
			float kn = la * w * (0.85 + 0.35 * w) * (2.15 * pow(max(0.0, sin(ph - 1.4137)), 1.4) + 0.4 * max(0.0, -sin(2.0 * ph)) * step(0.0, cos(ph)));
			float ky = spinC.y - lL, kf = 1.0 - smoothstep(ky - 0.035, ky + 0.035, VERTEX.y);
			mat3 Rh = ks_rot(gA, hip), Rk = ks_rot(gA, kn * kf); vec3 kd = vec3(0.0, -lL, 0.0);
			R = Rh * Rk; T = Rh * (kd - Rk * kd);
		}
		spin = true; ang = 0.0;
	} else if (spinC.w > 2999.5) {
		float pf = floor(spinA.w / 100.0), om = spinA.w - pf * 100.0;
		float wv = spinC.w - 3000.0, wqq = floor(wv), wa = wv - wqq, wL = max(0.05, wqq * 0.1);
		vec3 wRel = VERTEX - spinC.xyz; float wd = length(wRel), wf = wd / wL;
		float wt = om * (TIME + phase) + pf * 3.14159 + dist * 0.9;
		float w1 = wa * wf * sin(wt - wf * 2.8), w2 = wa * 0.75 * wf * (0.65 * sin(wt * 0.71 - wf * 2.2 + 1.3) - 0.35);
		vec3 wA = normalize(spinA.xyz), wB = cross(wA, wRel / max(wd, 1e-4)); float wBl = length(wB);
		R = ks_rot(wA, w1); if (wBl > 0.05) R = ks_rot(wB / wBl, w2) * R;
		spin = true; ang = 0.0;
	} else if (spinC.w > 999.0) {
		float pf = floor(spinA.w / 100.0), om = spinA.w - pf * 100.0;
		if (spinC.w > 1999.0) ang = (spinC.w - 2000.0) * sin(om * (TIME + phase) + pf * 3.14159);
		else ang = (spinC.w - 1000.0) * sin(om * dist + pf * 3.14159);
	}
	if (ang != 0.0 && length(spinA.xyz) > 0.0) { R = ks_rot(normalize(spinA.xyz), ang); spin = true; }
	vec3 p = VERTEX, n = NORMAL;
	if (spin) { p = R * (p - spinC.xyz) + spinC.xyz + T; n = R * n; }
	// shell-backs pull their heads in (part = 40 + reach*10, tuck = fract(hide))
	float part = UV2.y;
	if (part > 39.5) { float tk = fract(I.z) * (part - 40.0) * 0.1; p.z -= tk; p.y -= tk * 0.22; }
	// living rams bend their spine into a turn
	float bk = I.w * p.z, bc = cos(bk), bs = sin(bk);
	p.xz = vec2(bc * p.x + bs * p.z, -bs * p.x + bc * p.z);
	n.xz = vec2(bc * n.x + bs * n.z, -bs * n.x + bc * n.z);
	// hidden parts (broken off / spent): bit `part` of floor(hide)
	v_hide = (part >= 0.0 && part < 24.0) ? mod(floor(floor(I.z) / exp2(part)), 2.0) : 0.0;
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	if (v_hide > 0.5) discard;
	vec3 base = srgb_to_linear(COLOR.rgb);
	float e = UV.x >= 0.0 ? UV2.x : 0.0;
	ALBEDO = base * (1.0 - 0.6 * min(1.0, e));
	AO = COLOR.a;   // the hero's baked AO (capBakeAO; 1 on every other model)
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = clamp(UV.x, 0.04, 1.0);
	METALLIC = UV.y;
	EMISSION = base * e * emit_gain + charge_col * charge * (0.1 + min(e, 2.0) * 0.32) + vec3(1.0, 0.35, 0.08) * heat * smoothstep(0.0, 1.0, UV.y) * 0.6;
}
