// V6.2 Ribbons (beams, bolts, tracers, lightning) on the GPU: one instance per segment, faced to the camera in the shader.
// rows: 0 = (a, birth) 1 = (b, life) 2 = (w0, w1, k0, k1)   COLOR = (rgb, jitter)   CUSTOM = (seed, point index j, ends that jitter: 1 a, 2 b, 0)
// Mesh: 4 vertices, UV.x = end (0 a, 1 b), UV.y = side (-1 .. 1). Batch 47's cross-section: a hot core in its own colour, a clean soft edge.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/fx/fx_rows.gdshaderinc"
uniform float now = 0.0;
varying vec3 v_c;
varying float v_s;

vec3 jit(float seed, float j, float tick) {
	return vec3(fx_hash(vec3(seed, j, tick)), fx_hash(vec3(seed + 7.1, j, tick)), fx_hash(vec3(seed, j + 3.3, tick))) - 0.5;
}

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	float age = now - r0.w, life = r1.w;
	v_c = vec3(0.0); v_s = UV.y;
	if (age < 0.0 || age >= life || life <= 0.0) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		float k = 1.0 - age / life;
		vec3 A = r0.xyz, B = r1.xyz;
		if (COLOR.a > 0.0) {   // lightning crackles: the inner points jump every 45 ms
			float tick = floor(age / 0.045), f = INSTANCE_CUSTOM.z;
			if (mod(f, 2.0) > 0.5) A += jit(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, tick) * COLOR.a * 1.6;
			if (f > 1.5) B += jit(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y + 1.0, tick) * COLOR.a * 1.6;
		}
		vec3 cam = INV_VIEW_MATRIX[3].xyz;
		vec3 s = cross(B - A, cam - A); float l = length(s);
		if (l < 1e-6) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
		else {
			s /= l;
			bool e = UV.x > 0.5;
			float w = (e ? r2.y : r2.x) * (0.4 + 0.6 * k);
			vec3 p = (e ? B : A) + s * UV.y * w;
			v_c = COLOR.rgb * min(1.0, k * 1.6) * (e ? r2.w : r2.z);
			POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
		}
	}
}

void fragment() {
	float d = abs(v_s), m = max(v_c.r, max(v_c.g, v_c.b));
	ALBEDO = v_c * (1.0 - smoothstep(0.5, 1.0, d)) + mix(v_c, vec3(m), 0.55) * (1.0 - smoothstep(0.0, 0.45, d)) * 0.75;
}
