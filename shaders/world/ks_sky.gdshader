// Clockwork Siege: V6.2's sky dome (World._buildSky, game.js ~8648), ported to a Godot sky shader: exponential gradient with a
// horizon glow, the sun, domain-warped fbm clouds on a high deck lit from the sun's side, stars and a red underglow at night.
shader_type sky;
uniform vec3 c_top;
uniform vec3 c_hor;
uniform vec3 c_env_hor = vec3(0.5);   // sky.horizon (linear): R.buildEnv's horizon; the visible dome uses the fog colour (c_hor)
uniform vec3 c_sun;
uniform vec3 c_bot = vec3(0.11, 0.19, 0.09);   // sky.ground (linear): the lower half of V6.2's reflection map
uniform vec3 sun_dir = vec3(0.45, 0.62, 0.35);
uniform float night = 0.0;   // 0 day .. 1 night: the opening story fades between them, realms are one or the other
uniform float ember = 1.0;   // the burning country's red glow along a night's horizon
uniform float detail = 2.0;

float h1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
vec2 g2(vec2 i) { float a = h1(vec3(i, 7.0)) * 6.2831853; return vec2(cos(a), sin(a)); }
float gn(vec2 p) {
	vec2 i = floor(p), f = fract(p), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(g2(i), f), b = dot(g2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(g2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)), d = dot(g2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 1.35 + 0.5;
}
float fbm(vec2 p, float oct) { float s = 0.0, a = 0.5, n = 0.0; mat2 RT = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	for (int i = 0; i < 5; i++) { if (float(i) >= oct) break; s += a * gn(p); n += a; p = RT * p * 2.03 + 17.1; a *= 0.5; }
	return s / n; }

void sky() {
	vec3 d = EYEDIR; float y = d.y, yp = max(y, 0.0);
	if (AT_CUBEMAP_PASS) {	// what metal and lacquer reflect (and the sky light): V6.2's procedural studio sky (R.buildEnv, game.js 6318)
		vec3 e = y > 0.0 ? mix(c_env_hor, c_top, pow(y, 0.6)) : mix(c_env_hor, c_bot, pow(-y, 0.4));
		float se = max(dot(d, normalize(sun_dir)), 0.0);
		e += c_sun * (pow(se, 64.0) * 6.0 + pow(se, 6.0) * 0.6);
		e += vec3(0.8) * smoothstep(0.92, 0.99, 1.0 - abs(d.x)) * smoothstep(0.1, 0.4, y);
		COLOR = e;   // (no night dimming: V6.2's env map has none)
	} else {
	vec3 c = mix(c_hor, c_top, 1.0 - exp(-yp * 3.6));
	c += c_hor * 0.10 * exp(-yp * 16.0);
	if (y < 0.0) c = mix(c, c_hor, smoothstep(0.0, -0.06, y));
	float sd = max(dot(d, normalize(sun_dir)), 0.0);
	c += c_sun * (pow(sd, 900.0) * 18.0 + pow(sd, 24.0) * 0.36 + pow(sd, 4.0) * 0.12) * (1.0 - night * 0.6);
	if (night > 0.01) {
		vec3 q = d * 150.0, qi = floor(q), qf = fract(q) - 0.5; float r = h1(qi);
		vec3 off = vec3(h1(qi + 1.3), h1(qi + 2.7), h1(qi + 4.1)) - 0.5;
		float st = step(0.982, r) * smoothstep(0.16, 0.02, length(qf - off * 0.6)) * smoothstep(0.05, 0.4, y) * night * night;
		c += vec3(st) * (0.6 + 0.4 * sin(TIME * 2.0 + r * 40.0));
		c += vec3(0.9, 0.25, 0.05) * pow(1.0 - clamp(y * 3.0, 0.0, 1.0), 3.0) * 0.35 * ember * night;
	}
	if (y > -0.02 && !AT_CUBEMAP_PASS) {
		float oct = 3.0 + detail;
		vec2 cp = d.xz / (y + 0.2) * 2.1 + vec2(TIME * 0.012, TIME * 0.005);
		vec2 w = vec2(gn(cp * 0.4 + 3.1), gn(cp * 0.4 - 5.7)) - 0.5;
		vec2 cq = cp + w * 0.7;
		float dens = fbm(cq, oct);
		float cov = smoothstep(0.5, 0.64, dens) * smoothstep(-0.01, 0.13, y);
		vec2 sv = sun_dir.xz; float sl = length(sv); sv = sl > 0.001 ? sv / sl : vec2(0.0);
		float shade = clamp(0.62 + (dens - fbm(cq + sv * 0.22, 3.0)) * 3.2 + (dens - 0.5) * 0.5, 0.25, 1.2);
		vec3 lit = mix(c_hor * 1.05 + 0.04, vec3(1.0, 0.98, 0.95), 0.6), dark = mix(c_top, c_hor, 0.6) * 0.78;
		if (night > 0.01) { lit = mix(lit, mix(c_hor * 1.3, vec3(0.75, 0.26, 0.09), 0.45 * ember) * 0.4, night); dark = mix(dark, mix(c_top, c_hor, 0.3) * 0.45, night); }
		vec3 cc = mix(dark, lit, shade);
		cc += c_sun * pow(sd, 7.0) * 0.45 * (1.0 - smoothstep(0.5, 0.75, dens));
		cc = mix(cc, c, (1.0 - smoothstep(0.0, 0.22, y)) * 0.4);
		c = mix(c, cc, cov * 0.9);
	}
	COLOR = max(c, vec3(0.0));
}
}
