// V6.2 Billboards (game.js section 11) on the GPU: the CPU writes one row per particle when it is born, the shader flies it.
// rows: 0 = (p0, birth) 1 = (v0, life) 2 = (s0, s1, grav/drag, misc)   COLOR = c0 (rgb, alpha)   CUSTOM = (c1 rgb, rot0)
// grav/drag = round(grav * 100) + 5000 + drag / 10;  misc = atlas cell + 4 fadeIn(0.01) + 256 stretch(0.001) + 32768 (rotV / 0.02 + 255)
#include "res://shaders/fx/fx_rows.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform float now = 0.0;
uniform int mode = 0;   // 1 = flat (lies on the ground), 2 = 2x2 atlas, 4 = smoke (alpha eats away from the rim)
varying vec4 v_col;
varying vec2 v_uv;

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	float age = now - r0.w, life = r1.w;
	if (age < 0.0 || age >= life || life <= 0.0) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		float t = age / life;
		float G = floor(r2.z), drag = (r2.z - G) * 10.0, grav = (G - 5000.0) / 100.0;
		float m = r2.w, rvq = floor(m / 32768.0); m -= rvq * 32768.0; float stq = floor(m / 256.0); m -= stq * 256.0; float fiq = floor(m / 4.0), cell = m - fiq * 4.0;
		float rotV = (rvq - 255.0) * 0.02, str = stq * 0.001, fin = fiq * 0.01;
		vec3 vel; vec3 p = fx_pos(r0.xyz, r1.xyz, grav, drag, age, vel);
		float a = COLOR.a * (1.0 - t * t);
		if (fin > 0.0) a *= min(1.0, t / fin);
		v_col = vec4(mix(COLOR.rgb, INSTANCE_CUSTOM.rgb, t), a);
		float size = mix(r2.x, r2.y, t), r = INSTANCE_CUSTOM.a + rotV * age;
		v_uv = UV;
		if ((mode & 2) != 0) v_uv = UV * 0.5 + vec2(mod(cell, 2.0), floor(cell * 0.5 + 0.01)) * 0.5;
		vec2 q = VERTEX.xy;
		q = vec2(q.x * cos(r) - q.y * sin(r), q.x * sin(r) + q.y * cos(r));
		if ((mode & 1) != 0) {
			POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p + vec3(q.x, 0.0, q.y) * size, 1.0));
		} else {
			vec4 mv = VIEW_MATRIX * vec4(p, 1.0);
			if (str > 0.0) {
				vec2 d = (VIEW_MATRIX * vec4(vel, 0.0)).xy; float l = length(d);
				if (l > 1e-4) { d /= l; vec2 n = vec2(-d.y, d.x); q = d * VERTEX.x * (1.0 + l * str) + n * VERTEX.y; }
			}
			mv.xy += q * size;
			float D = max(0.1, -mv.z);   // never let a particle smother the view
			v_col.a *= smoothstep(0.8, 3.5, D) * (1.0 - smoothstep(0.7, 1.6, size / D));
			POSITION = PROJECTION_MATRIX * mv;
		}
	}
}

float fx_alpha(vec4 t) {
	float a = v_col.a * t.a;
	if ((mode & 4) != 0) { float er = 0.05 + 0.58 * (1.0 - clamp(v_col.a * 2.3, 0.0, 1.0)); a = min(1.0, v_col.a * 0.95) * smoothstep(er, er + 0.28, t.a); }
	return a;
}
