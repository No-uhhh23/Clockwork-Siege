// V6.2 Ribbons (beams, bolts, tracers, lightning) on the GPU: one instance per segment, faced to the camera in the shader.
// rows: 0 = (a, birth) 1 = (b, life) 2 = (w0, w1, k0, k1)   COLOR = (rgb, jitter)   CUSTOM = (seed, point index j, ends that jitter: 1 a, 2 b, 0)
// A shot's own line (no jitter) closes to a point at the shooter's end and wears away from there. CUSTOM.z says how:
//   > 0 a flash: z = the whole line's length, x = metres from the mouth to a. The point starts at the mouth and runs after the shot.
//   < 0 one step of a flying round's trail: a is -z seconds older than b, x = metres from the mouth to a. Pieces laid end to end make ONE tail.
// Mesh: 4 vertices, UV.x = end (0 a, 1 b), UV.y = side (-1 .. 1). The strip is WIDE times as
// wide as asked for: a hot heart, a body in its own colour, and a glow round it. A beam's body surges along it; lightning flickers.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/fx/fx_rows.gdshaderinc"
#include "res://shaders/ks_noise.gdshaderinc"
uniform float now = 0.0;
varying vec3 v_c;
varying float v_s;
varying float v_l;    // metres along it
varying vec2 v_k;     // (1 = lightning, how much it surges along its length)
varying vec3 v_tip;   // how open the line is here by its age and by its distance from the mouth (0 = the point, 1 = full), metres from the mouth

vec3 jit(float seed, float j, float tick) {
	return vec3(fx_hash(vec3(seed, j, tick)), fx_hash(vec3(seed + 7.1, j, tick)), fx_hash(vec3(seed, j + 3.3, tick))) - 0.5;
}

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	float age = now - r0.w, life = r1.w;
	v_c = vec3(0.0); v_s = UV.y * 2.8; v_l = 0.0; v_k = vec2(0.0); v_tip = vec3(1.0, 1.0, 0.0);
	float tip = COLOR.a > 0.0 ? 0.0 : INSTANCE_CUSTOM.z;
	if ((age < 0.0 && tip >= 0.0) || age >= life || life <= 0.0) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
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
			if (tip != 0.0) {
				float m = INSTANCE_CUSTOM.x + (e ? distance(A, B) : 0.0); v_tip.z = m;
				if (tip > 0.0) { float u = age / life; v_tip.x = (m - tip * 0.1 * u * sqrt(u)) / (min(1.1, tip * 0.3) + tip * 0.14 * u); }   // (FxRibbons.open_at is this for the rings)
				else { v_tip.x = 1.0 - (age - (e ? 0.0 : tip)) / life; v_tip.y = m / 1.5; k = 1.0; }
			}
			float w = (e ? r2.y : r2.x) * (0.4 + 0.6 * k); v_k = vec2(COLOR.a > 0.0 ? 1.0 : 0.0, COLOR.a > 0.0 ? 0.0 : smoothstep(0.05, 0.14, max(r2.x, r2.y)));
			vec3 p = (e ? B : A) + s * UV.y * w * 2.8; v_l = dot(p, normalize(B - A)) / max(0.05, max(r2.x, r2.y));
			v_c = COLOR.rgb * min(1.0, k * 1.6) * (e ? r2.w : r2.z);
			if (COLOR.a > 0.0) v_c *= 0.55 + 0.75 * fx_hash(vec3(INSTANCE_CUSTOM.x, 3.0, floor(age / 0.045)));
			POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
		}
	}
}

void fragment() {
	float d = abs(v_s), m = max(v_c.r, max(v_c.g, v_c.b));
	float open = min(1.0, min(v_tip.x, v_tip.y)), lit = 1.0;
	if (open < 1.0) {   // toward the point: thinner, dimmer, worn through like smoke
		open -= (1.0 - open) * 0.3 * ks_noise2(vec2(v_tip.z * 1.7 + 30.0, sign(v_s) * 2.0 - now * 3.0));
		if (open <= 0.0) discard;
		d /= sqrt(open) * (0.35 + 0.65 * open); lit = smoothstep(0.0, 0.45, open);
	}
	if (v_k.y > 0.0) d *= 1.0 + v_k.y * 0.75 * (ks_noise2(vec2(v_l * 0.35 - now * 22.0, 3.0 * sign(v_s))) + 0.5 * ks_noise2(vec2(v_l * 1.1 - now * 41.0, 7.0)) - 0.75);
	float body = 1.0 - smoothstep(0.55, 1.05, d), core = 1.0 - smoothstep(0.0, 0.45, d), halo = max(0.0, 1.0 - d / 2.8); halo *= halo * mix(0.20, 0.42, v_k.x);
	body *= lit; core *= lit; halo *= lit;
	ALBEDO = v_c * (body * 0.85 + halo) + mix(v_c, vec3(m), mix(0.55, 0.9, v_k.x)) * core * 0.8;
	ALPHA = min(1.0, m) * (body * 0.6 + halo * 0.7);
}
