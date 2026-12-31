// The rings that ride a beam (scripts/fx/fx_beams.gd): one instance per ring, a thin band of light turned to the camera all the way round,
// its rim swaying as it goes. Same heart, body and glow as fx_ribbon.
// rows: 0 = (centre, radius)  1 = (the beam's direction, band width)  2 = (sway phase, sway amount, brightness, 0)   COLOR = rgb
// Mesh: a closed strip, UV.x = the way round (0..1), UV.y = side (-1 .. 1).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/fx/fx_rows.gdshaderinc"
varying vec3 v_c;
varying float v_s;

vec3 rim(float a, vec3 u, vec3 v, vec3 d, float r, float ph, float am) {
	return (u * cos(a) + v * sin(a)) * r * (1.0 + am * 0.045 * sin(3.0 * a + ph)) + d * r * am * 0.10 * sin(2.0 * a - ph * 1.3);
}

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	vec3 d = normalize(r1.xyz), u = normalize(cross(d, abs(d.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0))), v = cross(d, u);
	float a = UV.x * TAU;
	vec3 o = rim(a, u, v, d, r0.w, r2.x, r2.y), t = rim(a + 0.04, u, v, d, r0.w, r2.x, r2.y) - o, p = r0.xyz + o;
	vec3 cam = INV_VIEW_MATRIX[3].xyz, s = cross(t, cam - p);
	float w = max(r1.w, distance(cam, p) * 0.0011);   // (never thinner than a pixel or two)
	p += s / max(1e-6, length(s)) * UV.y * w * 2.8;
	v_c = COLOR.rgb * r2.z * (0.78 + 0.22 * sin(a * 2.0 + r2.x * 1.7)); v_s = UV.y * 2.8;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
}

void fragment() {
	float d = abs(v_s), m = max(v_c.r, max(v_c.g, v_c.b));
	float body = 1.0 - smoothstep(0.55, 1.05, d), core = 1.0 - smoothstep(0.0, 0.45, d), halo = max(0.0, 1.0 - d / 2.8); halo *= halo * 0.3;
	ALBEDO = v_c * (body * 0.85 + halo) + mix(v_c, vec3(m), 0.5) * core * 0.8;
	ALPHA = min(1.0, m) * (body * 0.7 + halo * 0.7);
}
