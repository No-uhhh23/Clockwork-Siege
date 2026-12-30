// The one look of fire in the game: tower flames (towers/tower_fire.gdshader) and whatever else burns. Include ks_noise.gdshaderinc first.

// heat 0..1 -> light: dark red, red-orange, orange, yellow
vec3 ks_fire_ramp(float heat) {
	vec3 c = mix(vec3(0.34, 0.018, 0.0), vec3(1.05, 0.13, 0.006), smoothstep(0.0, 0.24, heat));
	c = mix(c, vec3(1.45, 0.42, 0.02), smoothstep(0.22, 0.5, heat)); return mix(c, vec3(1.7, 1.05, 0.28), smoothstep(0.5, 0.92, heat));
}
// the same fire burning in another colour (its brightest channel at 1): spirit fire, frost, venom
vec3 ks_fire_tint(float heat, vec3 col) {
	vec3 c = mix(col * 0.28, col * 1.2, smoothstep(0.05, 0.45, heat)); return mix(c, 1.5 * mix(col, vec3(1.0), 0.65), smoothstep(0.5, 0.95, heat));
}
// how much a flame hides what is behind it, from its shape's edge a (0..1) and its heat. Use with blend_premul_alpha: ALBEDO = light * a
float ks_fire_cover(float a, float heat) { return a * (0.55 + 0.4 * smoothstep(0.0, 0.4, heat)); }

// a standing flame in p: x -1..1 across, y 0..1 from root to tip; len = its height over its half width, seed 0..1, t seconds. Gives (edge 0..1, heat 0..1)
vec2 ks_flame(vec2 p, float len, float seed, float t) {
	float s = seed * 57.0, y = p.y, v = y * len, n1 = ks_noise2(vec2(p.x * 1.3 + s, v * 0.5 - t * 1.9)), n2 = ks_noise2(vec2(p.x * 3.1 - s, v - t * 3.3)), n3 = ks_noise2(vec2(p.x * 6.5 + s * 2.0, v * 1.9 - t * 5.0));
	// the whole tongue sways, more towards its tip, and leaps and sinks
	float x = p.x * 1.5 + (n1 - 0.5) * 1.9 * y + (n2 - 0.5) * 0.7 * sqrt(y) + sin(t * 1.7 + s) * 0.14 * y;
	float top = 0.86 + 0.12 * sin(t * 2.3 + s * 2.0) * sin(t * 1.1 + s), u = y / top;
	float w = 0.95 * sqrt(clamp(u * 6.0, 0.0, 1.0)) * (1.0 - u) * (1.0 + 1.1 * u) + 0.0001;   // wide and round at the foot, a point at the tip
	// noise bites into it from the edges and tears its top into separate licks
	float body = u > 1.0 ? -1.0 : 1.0 - abs(x) / w - (n1 * 0.55 + n2 * 0.75 + n3 * 0.5 - 0.72) * (0.35 + 1.9 * u);
	return vec2(smoothstep(0.0, 0.13, body), clamp(body * 0.95 - 0.30 * u + (n3 - 0.5) * 0.30, 0.0, 1.0));
}
// sparks torn off its top, 0..1
float ks_flame_sparks(vec2 p, float len, float seed, float t) {
	vec2 q = vec2(p.x * 4.0 + sin(p.y * 5.0 + seed * 57.0) * 0.7, p.y * len * 1.3 - t * 2.4), c = floor(q), f = q - c - 0.5; float k = ks_hash2(ivec2(c), uint(seed * 977.0));
	return step(0.86, k) * smoothstep(0.14, 0.04, length(f - vec2(k * 3.0 - 2.8, 0.0))) * smoothstep(0.35, 0.6, p.y) * (1.0 - smoothstep(0.8, 1.0, p.y)) * (1.0 - abs(p.x));
}
