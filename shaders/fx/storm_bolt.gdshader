// Clockwork Siege: the lightning of Raijin's Twin Axes (StormBolts). One instance = one whole bolt: a trunk and four branches, bent here from its
// two ends, always turned to the eye. Strikes: a thin leader gropes down, the return stroke blazes up it, it flickers once and cools to a violet
// thread. Held arcs (kind 1) live as long as they are set and take a new shape some twenty times a second, sliding from one to the next.
// MODEL_MATRIX: origin = where it starts, first column = the way to its end. INSTANCE_CUSTOM = seed, age s, life s, strength. COLOR = width m, kind, branches, 1.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float calm = 0.0;   // 1 = "Reduce flashes": no second flicker, a softer stroke
varying vec4 v_a;           // side -1..1, along 0..1, heat, strength
varying float v_core;

float h1(float n) {   // whole numbers, no sin(): every card has the same bolt, and both sides of a corner agree
	uint x = uint(int(round(n * 64.0)) + 1048576); x = (x ^ (x >> 15u)) * 2246822519u; x = (x ^ (x >> 13u)) * 3266489917u; x ^= x >> 16u; return float(x & 65535u) / 65535.0;
}
float kink(float u, float n, float s) {   // straight runs with sharp corners
	float i = floor(u * n), f = u * n - i;
	return mix(h1(i + s * 17.0), h1(i + 1.0 + s * 17.0), f) * 2.0 - 1.0;
}
vec2 jag(float u, float s, float len) {
	float e = min(1.0, min(u, 1.0 - u) * 7.0);
	float a = 0.055 * len;
	return e * vec2(kink(u, 5.0, s) + 0.5 * kink(u, 13.0, s + 3.1) + 0.24 * kink(u, 31.0, s + 7.7),
		kink(u, 5.0, s + 11.3) + 0.5 * kink(u, 13.0, s + 14.9) + 0.24 * kink(u, 31.0, s + 19.1)) * a;
}
vec3 at(float u, float s, vec3 a, vec3 d, vec3 p, vec3 q, float len) { vec2 j = jag(u, s, len); return a + d * u + p * j.x + q * j.y; }
vec3 shape(float u, float b, float s, vec3 a, vec3 d, vec3 p, vec3 q, float len) {
	if (b < 0.5) return at(u, s, a, d, p, q, len);
	float u0 = 0.12 + 0.2 * b - 0.12 * h1(s + b * 5.0), an = 6.2832 * h1(s * 3.0 + b * 7.0), l = len * (0.14 + 0.2 * h1(s + b * 9.0));
	vec3 o = at(u0, s, a, d, p, q, len), way = (normalize(d) * 0.75 + (p * cos(an) + q * sin(an)) * 0.8) * l;
	vec2 j = jag(u * 0.5, s + b * 31.0, l) * 1.6;
	return o + way * u + p * j.x + q * j.y;
}

void vertex() {
	vec3 a = MODEL_MATRIX[3].xyz, d = MODEL_MATRIX[0].xyz;
	float len = max(0.01, length(d)), seed = INSTANCE_CUSTOM.x, age = INSTANCE_CUSTOM.y, life = INSTANCE_CUSTOM.z, k = INSTANCE_CUSTOM.w;
	float kind = COLOR.g, b = UV2.x, u = UV.y;
	vec3 n = d / len, p = normalize(cross(n, abs(n.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))), q = cross(n, p);
	float heat, w = COLOR.r, show = step(b, COLOR.b + 0.5), cool = 0.0;
	vec3 P, P2;
	float du = b < 0.5 ? 0.012 : 0.05;
	if (kind > 0.5) {
		float t = age * 21.0 + seed, i = floor(t), f = smoothstep(0.25, 1.0, t - i), s0 = h1(i) * 57.0 + seed, s1 = h1(i + 1.0) * 57.0 + seed;
		P = mix(shape(u, b, s0, a, d, p, q, len), shape(u, b, s1, a, d, p, q, len), f);
		P2 = mix(shape(u + du, b, s0, a, d, p, q, len), shape(u + du, b, s1, a, d, p, q, len), f);
		heat = (0.72 + 0.28 * h1(i + 0.5)) * k;
	} else {
		const float LEAD = 0.05;
		P = shape(u, b, seed, a, d, p, q, len); P2 = shape(u + du, b, seed, a, d, p, q, len);
		float whole = b < 0.5 ? u : 0.2 * b + 0.3 * u;
		if (age < LEAD) { heat = 0.5; show *= step(whole, age / LEAD); w *= 0.3; }
		else {
			float t = age - LEAD, f = clamp(t / max(0.05, life - LEAD), 0.0, 1.0);
			heat = mix(1.25, 0.9, calm) * exp(-t * 15.0) + (1.0 - calm) * 0.75 * exp(-abs(t - 0.1) * 34.0) + 0.5 * (1.0 - f) * (1.0 - f);
			cool = smoothstep(0.1, 0.9, f);
			w *= mix(1.0, 0.22, smoothstep(0.0, 0.75, f));
			P += (p * sin(u * 9.0 + seed) + q * cos(u * 7.0 + seed)) * f * len * 0.006;   // the last thread drifts as it goes
		}
		heat *= k;
	}
	if (b > 0.5) { w *= 0.5 * (1.0 - u); heat *= 0.75 * (1.0 - 0.6 * u); }
	else if (kind > 0.5) w *= 0.35 + 0.65 * min(1.0, min(u, 1.0 - u) * 8.0);
	vec3 V = (VIEW_MATRIX * vec4(P, 1.0)).xyz, T = (VIEW_MATRIX * vec4(P2, 1.0)).xyz - V;
	float px = -V.z * 0.0035;   // never thinner than a few pixels: it would break up into dots
	float ww = max(w, px) * show; heat *= mix(1.0, clamp(w / px, 0.35, 1.0), step(w, px));
	vec3 side = cross(T, V); float sl = length(side);
	V += (sl > 1e-5 ? side / sl : vec3(1.0, 0.0, 0.0)) * UV.x * ww;
	VERTEX = V; v_a = vec4(UV.x, u, heat, cool);
	POSITION = PROJECTION_MATRIX * vec4(V, 1.0);
}

void fragment() {
	float x = min(abs(v_a.x), 1.0), core = exp(-x * x * 90.0), glow = pow(1.0 - x, 2.6);
	vec3 halo = mix(vec3(0.28, 0.75, 2.6), vec3(0.5, 0.35, 1.7), v_a.w);
	ALBEDO = (vec3(3.6, 4.6, 6.0) * core + halo * glow) * v_a.z;
}
