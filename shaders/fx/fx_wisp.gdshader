// The smoke a bullet leaves along its line (scripts/fx/fx_wisps.gd): ONE strip a shot, so it has no joints. It grows out behind the round,
// swells, wanders sideways, rises and wears through. Drawn from inside a tower he looks almost along it, so the end by his eye, the end at
// the target and a strip seen end-on are all kept thin: the smoke never covers what he aims at.
// rows: 0 = (a, birth) 1 = (b, life) 2 = (half width, speed of the round, seed, strength)   COLOR = rgb   mesh: UV.x = along, UV.y = side (-1 .. 1)
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/fx/fx_rows.gdshaderinc"
#include "res://shaders/ks_noise.gdshaderinc"
uniform float now = 0.0;
varying vec4 v_c;
varying vec2 v_p;   // (metres along + seed, side -1 .. 1)
varying float v_t;  // 0 fresh .. 1 gone

float wn(float x, float k) { return ks_noise2(vec2(x + 400.0, k)) - 0.5; }
vec3 spine(vec3 A, vec3 d, vec3 side, vec3 up, float m, float la, float seed) {   // the middle of the wisp, m metres along
	float g = la * (0.55 + 0.45 * la);
	return A + d * m + side * (wn(m * 0.16 + seed, 3.0) * 1.5 + wn(m * 0.55 + seed, 9.0) * 0.5) * g + up * ((wn(m * 0.21 + seed, 17.0) * 0.9 + 0.32) * g);
}

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	float age = now - r0.w; vec3 A = r0.xyz, d = r1.xyz - A; float L = length(d);
	v_c = vec4(0.0); v_p = vec2(0.0); v_t = 1.0;
	if (age < 0.0 || r1.w <= 0.0 || L < 0.1 || age > r1.w + L / r2.y) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		d /= L;
		float m = min(UV.x * L, age * r2.y), la = max(0.0, age - m / r2.y), t = clamp(la / r1.w, 0.0, 1.0), seed = r2.z;   // (it ends at the round while that still flies)
		vec3 up = abs(d.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), side = normalize(cross(d, up));
		vec3 p = spine(A, d, side, up, m, la, seed), q = spine(A, d, side, up, m + 0.25, la, seed);
		vec3 eye = INV_VIEW_MATRIX[3].xyz - p; float dist = length(eye); eye /= max(dist, 1e-4);
		vec3 s = cross(q - p, eye); float sl = length(s); s = sl > 1e-5 ? s / sl : side;
		float w = r2.x * (0.45 + 2.6 * sqrt(t)) * (0.75 + 0.9 * (wn(m * 0.35 + seed, 31.0) + 0.5) * t);
		float tip = smoothstep(0.0, 4.0 + 0.35 * L * t, m - 0.5 * L * t * t);   // the end he shot from: a fine point that wears away toward the target
		p += s * UV.y * w * tip;
		float on = smoothstep(0.02, 0.3, length(cross(d, eye)));   // seen end-on: nothing
		float ends = min(1.0, tip * 2.0) * (1.0 - smoothstep(L - 3.5, L - 0.8, m)) * smoothstep(3.0, 11.0, dist);
		v_c = vec4(COLOR.rgb, r2.w * ends * mix(0.35, 1.0, on) * (1.0 - t) * (1.0 - t));
		v_p = vec2(m + seed * 7.0, UV.y); v_t = t;
		POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
	}
}

void fragment() {
	float n = ks_noise2(vec2(v_p.x * 0.7 + 90.0, v_p.y * 1.3 + 5.0)) * 0.65 + ks_noise2(vec2(v_p.x * 2.3 + 40.0, v_p.y * 2.9 + 50.0)) * 0.35;
	float e = 1.0 - v_p.y * v_p.y, a = e * e * smoothstep(0.75 * v_t - 0.15, 0.75 * v_t + 0.35, n);
	ALBEDO = v_c.rgb * (0.86 + 0.28 * n);
	ALPHA = v_c.a * a;
}
