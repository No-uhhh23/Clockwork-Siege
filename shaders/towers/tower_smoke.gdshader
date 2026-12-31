// Smoke and thunderclouds on towers (scripts/towers/tower_fire.gd smoke): one soft card a billow, always turned to the eye. Many together are one bank of smoke.
// INSTANCE_CUSTOM: seed, how high it climbs before it is gone (0 = it hangs there), lightning inside (0..1), squash. COLOR = its colour (linear).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, skip_vertex_transform;
#include "res://shaders/ks_noise.gdshaderinc"
#include "res://shaders/ks_cel.gdshaderinc"

uniform vec3 flash : source_color = vec3(0.62, 0.8, 1.0);
varying flat vec4 v_col; varying flat vec4 v_k;   // seed * 57, age 0..1, lightning now, how solid

void vertex() {
	vec4 q = INSTANCE_CUSTOM; float r = length((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz), s = q.x * 57.0;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float age = q.y > 0.0 ? fract(TIME * 0.21 + q.x) : 0.4, solid = q.y > 0.0 ? smoothstep(0.0, 0.12, age) * smoothstep(1.0, 0.35, age) : 1.0;
	r *= q.y > 0.0 ? 0.55 + 1.1 * age : 1.0 + 0.05 * sin(TIME * 0.7 + s);
	c += up * (q.y * age * (length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[1].xyz), 0.0001)) + sin(TIME * 0.5 + s) * r * 0.04);
	vec3 eye = normalize(c), side = normalize(cross(eye, up) + vec3(1e-4, 0.0, 0.0)), top = cross(side, eye);
	c -= eye * r * 0.35;   // a ball of smoke, not a disc: what stands in its middle is hidden
	VERTEX = c + side * VERTEX.x * r + top * VERTEX.y * r * mix(q.w, 1.0, clamp(abs(dot(eye, up)), 0.0, 1.0));
	NORMAL = -eye; TANGENT = side; BINORMAL = top;
	// lightning: now and then a short double flicker, each billow in its own time
	float beat = TIME * 0.55 + q.x * 7.0, on = ks_hash2(ivec2(int(floor(beat)), 3), uint(q.x * 977.0)), f = fract(beat);
	v_k = vec4(s, age, q.z * step(0.5, on) * (exp(-f * 16.0) + 0.7 * exp(-abs(f - 0.22) * 26.0)), solid); v_col = COLOR;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

// folded noise: round heads with soft creases between them, as smoke has
float fold(vec2 w, float s, float t) { float a = ks_noise2(w * 1.7 + vec2(s * 1.7, -t * 0.16)) * 2.0 - 1.0; return sqrt(a * a + 0.02); }

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0); float d = dot(p, p), t = TIME, s = v_k.x;
	if (d > 1.0) discard;
	vec2 w = p + 0.32 * vec2(ks_noise2(p * 1.5 + vec2(s, t * 0.13)) - 0.5, ks_noise2(p * 1.5 + vec2(t * 0.11, -s)) - 0.5);
	float big = fold(w, s, t), h = big * 0.72 + abs(ks_noise2(w * 4.0 + vec2(-s, t * 0.21)) * 2.0 - 1.0) * 0.28;
	float body = (1.0 - sqrt(d)) * 1.6 + (h - 0.45) * 0.95, a = smoothstep(0.0, 0.85, body) * smoothstep(1.0, 0.8, d);
	if (a * v_k.w < 0.01) discard;
	float hx = (fold(w + vec2(0.1, 0.0), s, t) - big) * 0.9, hy = (fold(w + vec2(0.0, 0.1), s, t) - big) * 0.9;
	vec3 n = normalize(vec3(p.x - hx * 1.7, p.y - hy * 1.7, sqrt(max(0.06, 1.0 - d))));
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z);
	vec3 wN = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	ALBEDO = v_col.rgb * 1.5 * mix(0.6, 1.25, h) * mix(0.62, 1.12, wN.y * 0.5 + 0.5);   // dark in its creases and under its belly
	ALPHA = a * v_k.w * v_col.a; ROUGHNESS = 1.0; METALLIC = 0.0;
	float core = exp(-d * 2.4);
	EMISSION = flash * v_k.z * core * (0.35 + 1.5 * h * h) * 1.6;
	KS_AMBIENT
}

void light() {   // light soaks into smoke: a long soft edge between day and shade
	float l = smoothstep(-0.75, 1.0, dot(NORMAL, LIGHT)); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * l * l / PI;
}
