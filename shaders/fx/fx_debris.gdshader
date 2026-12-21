// V6.2 Debris (loose shards, gears, wind-up keys, armour plates) flown in closed form: thrown, two bounces, rest, shrink away.
// rows: 0 = (p0, birth) 1 = (v0, life) 2 = (size, height above its floor, spin, seed)   COLOR = (rgb linear, bounce)   CUSTOM = (spin axis, 0)
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled;
#include "res://shaders/fx/fx_rows.gdshaderinc"
uniform float now = 0.0;
varying vec3 v_col;

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	float age = now - r0.w, life = r1.w;
	v_col = COLOR.rgb;
	if (age < 0.0 || age >= life || life <= 0.0) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		float g = 22.0, b = COLOR.a, vy = r1.y, y0 = max(0.0, r2.y), t = 0.0, h = 0.0, q = 0.0, hk = 1.0, wk = 1.0, y = 0.0, rem = age;
		// flight to the floor, then hops while the hit is hard enough (V6.2: |vy| >= 2.2 bounces at bounce * vy, speed x0.55, spin x0.6)
		float tf = (vy + sqrt(vy * vy + 2.0 * g * y0)) / g;
		if (rem < tf) { y = y0 + vy * rem - 0.5 * g * rem * rem; h = rem; q = rem; rem = 0.0; }
		else {
			h = tf; q = tf; rem -= tf; float u = (g * tf - vy) * b; bool hit = (g * tf - vy) >= 2.2;
			hk = 0.55; wk = 0.6;
			for (int i = 0; i < 3; i++) {
				if (!hit || rem <= 0.0) break;
				float tb = 2.0 * u / g;
				if (rem < tb) { y = u * rem - 0.5 * g * rem * rem; h += rem * hk; q += rem * wk; rem = 0.0; break; }
				h += tb * hk; q += tb * wk; rem -= tb; hit = u >= 2.2; u *= b; hk *= 0.55; wk *= 0.6;
			}
		}
		vec3 p = vec3(r0.x + r1.x * h, r0.y - y0 + y, r0.z + r1.z * h);
		float sd = r2.w;
		mat3 R0 = fx_rot(vec3(fx_hash(vec3(sd, 1.0, 2.0)), fx_hash(vec3(sd, 3.0, 4.0)), fx_hash(vec3(sd, 5.0, 6.0))) - 0.5 + 0.001, fx_hash(vec3(sd)) * 6.28);
		mat3 R = fx_rot(INSTANCE_CUSTOM.xyz + vec3(0.001), r2.z * q) * R0;
		float s = r2.x * min(1.0, (life - age) / 0.45);
		vec3 w = p + R * (VERTEX * s);
		VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
		NORMAL = normalize((VIEW_MATRIX * vec4(R * NORMAL, 0.0)).xyz);
	}
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	ALBEDO = v_col;
	METALLIC = 0.75;
	ROUGHNESS = 0.4;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
