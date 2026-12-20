// Clockwork Siege: rivers and lakes (V6.2 World._waterMat, game.js ~8768). mode 0 water, 1 ice (a frozen river), 2 lava.
// Water: a height field of three swells at odd angles + domain-warped gradient-noise ripples; its slope is the normal,
// ripples calm with distance, slow light/dark patches drift. Lava: V6.2's flowing glow, unlit.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec3 water_col = vec3(0.07, 0.25, 0.37);
uniform int mode = 0;
varying vec3 v_w;

float wq1(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 wq2(vec2 i) { float a = wq1(i) * 6.2831853; return vec2(cos(a), sin(a)); }
float wqn(vec2 p) { vec2 i = floor(p), f = fract(p), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(dot(wq2(i), f), dot(wq2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
	           mix(dot(wq2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)), dot(wq2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x), u.y); }
float wqH(vec2 p, float t) {
	float h = 0.34 * sin(dot(p, vec2(0.83, 0.56)) * 0.83 + t * 1.07) + 0.21 * sin(dot(p, vec2(-0.41, 0.91)) * 1.61 - t * 1.43)
	        + 0.12 * sin(dot(p, vec2(0.97, -0.24)) * 2.77 + t * 1.91);
	vec2 q = p * 0.62 + vec2(wqn(p * 0.11 + t * 0.045), wqn(p * 0.11 + vec2(5.2, -3.1) - t * 0.038)) * 2.4;
	mat2 RT = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * wqn(q + vec2(t * 0.31, -t * 0.23) * (1.0 + float(i) * 0.6)); q = RT * q * 2.07 + 11.3; a *= 0.5; }
	return h + s * 1.05;
}
float icn(vec2 p) { vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(wq1(i), wq1(i + vec2(1.0, 0.0)), u.x), mix(wq1(i + vec2(0.0, 1.0)), wq1(i + vec2(1.0, 1.0)), u.x), u.y); }

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = v_w.xz;
	if (mode == 2) {
		float t = TIME * 0.22; vec2 lp = p * 0.32;
		vec2 q = lp + vec2(sin(lp.y * 0.8 + t) * 0.7, cos(lp.x * 0.7 - t * 0.9) * 0.7);
		float v = sin(q.x * 1.1) * cos(q.y * 0.9) + 0.5 * sin(q.x * 2.3 + q.y * 1.7 + t * 1.3) + 0.25 * cos(q.y * 4.1 - q.x * 3.3 - t);
		vec3 c = mix(vec3(0.07, 0.012, 0.004), vec3(0.85, 0.12, 0.01), smoothstep(-0.55, 0.0, v));
		c = mix(c, vec3(3.0, 1.0, 0.15), smoothstep(0.35, 1.2, v));
		c = mix(c, vec3(0.7, 0.12, 0.03), smoothstep(150.0, 900.0, length(p)));
		ALBEDO = vec3(0.0); EMISSION = c; ROUGHNESS = 1.0;
	} else if (mode == 1) {
		float a = icn(p * 0.16) * 0.55 + icn(p * 0.47 + 7.0) * 0.3 + icn(p * 1.4 - 3.0) * 0.15, icF = smoothstep(0.42, 0.66, a);
		float r1 = abs(icn(p * 0.23 + 4.0) * 0.7 + icn(p * 0.8) * 0.3 - 0.5);
		float ln = 1.0 - smoothstep(0.0, 0.006 + fwidth(r1), r1);
		vec3 c = mix(water_col * (0.82 + 0.3 * a), vec3(0.86, 0.92, 0.96), icF * 0.85);
		ALBEDO = mix(c, vec3(0.93, 0.97, 1.0), ln * 0.6 * (1.0 - icF));
		ROUGHNESS = mix(0.25, 0.8, icF); METALLIC = 0.1;
	} else {
		float t = TIME, d = length(v_w - CAMERA_POSITION_WORLD), calm = 1.0 - smoothstep(30.0, 220.0, d) * 0.85;
		float e = 0.15, h0 = wqH(p, t), hx = wqH(p + vec2(e, 0.0), t), hz = wqH(p + vec2(0.0, e), t);
		vec3 n = normalize(vec3(-(hx - h0) / e * 0.06 * calm, 1.0, -(hz - h0) / e * 0.06 * calm));
		NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
		float pa = wqn(p * 0.025 + t * 0.012) + 0.5 * wqn(p * 0.07 - t * 0.02);
		ALBEDO = water_col * (0.86 + 0.3 * smoothstep(-0.45, 0.45, pa));
		ROUGHNESS = 0.08; METALLIC = 0.3; ALPHA = 0.84;
	}
}
