// V6.2 Billboards (game.js section 11) on the GPU: the CPU writes one row per particle when it is born, the shader flies it.
// rows: 0 = (p0, birth) 1 = (v0, life) 2 = (s0, s1, grav/drag, misc)   COLOR = c0 (rgb, alpha)   CUSTOM = (c1 rgb, rot0)
// grav/drag = round(grav * 100) + 5000 + drag / 10;  misc = atlas cell + 4 fadeIn(0.01) + 256 stretch(0.001) + 32768 (rotV / 0.02 + 255)
//   smoke (FX_SMOKE) picks one of four billows by its turn and keeps both colours for the pixel; fire (FX_FIRE) plays 16 frames through its life
#include "res://shaders/fx/fx_rows.gdshaderinc"
#if defined(FX_SMOKE) || defined(FX_FIRE)
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float soft = 1.0;   // how softly it meets the ground and walls (0 = cut hard: Lite)
varying float v_z;
varying float v_s;
varying float v_t;
#endif
#ifdef FX_SMOKE
uniform vec3 sun_dir = vec3(0.4, 0.8, 0.3);   // toward the sun
varying vec3 v_c0;
varying vec3 v_c1;
varying vec3 v_sun;   // toward the sun, turned the way the billow is turned
#endif
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform float now = 0.0;
uniform float most = 100.0;   // no wider than this share of its distance: a mote close by stays a point of light
uniform int mode = 0;   // 1 = flat (lies on the ground), 2 = fire, 4 = smoke (each has its own shader)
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
#ifdef FX_FIRE
		size = mix(r2.x, r2.y, t * 0.45) * 1.45; if (sin(r * 91.0) > 0.0) v_uv.x = 1.0 - v_uv.x;   // (it burns out by its frames, it need not shrink)
#endif
#ifdef FX_SMOKE
		cell = mod(floor(INSTANCE_CUSTOM.a * 37.0), 4.0); v_uv = clamp(UV, 0.004, 0.996) * 0.5 + vec2(mod(cell, 2.0), floor(cell * 0.5 + 0.01)) * 0.5;
		size *= 1.0 + 0.25 * (1.0 - t) * smoothstep(0.0, 0.15, t);
		v_c0 = COLOR.rgb; v_c1 = INSTANCE_CUSTOM.rgb; vec3 sv = (VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz; v_sun = vec3(sv.x * cos(r) + sv.y * sin(r), -sv.x * sin(r) + sv.y * cos(r), sv.z);
#endif
		vec2 q = VERTEX.xy;
		q = vec2(q.x * cos(r) - q.y * sin(r), q.x * sin(r) + q.y * cos(r));
#ifdef FX_FIRE
		bool scrap = false;
		if (str == 0.0 && length(r1.xz) > 1.8) { str = 0.0005; size *= 0.55; scrap = true; }   // a flame off a flying fireball streams back along its way, a scrap of it; it doesn't stand upright like a candle
#endif
		if ((mode & 1) != 0) {
			POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p + vec3(q.x, 0.0, q.y) * size, 1.0));
		} else {
			vec4 mv = VIEW_MATRIX * vec4(p, 1.0);
			if (str > 0.0) {
				vec2 d = (VIEW_MATRIX * vec4(vel, 0.0)).xy; float l = length(d);
				if (l > 1e-4) { d /= l; vec2 n = vec2(-d.y, d.x); 
#ifdef FX_FIRE
					q = d * VERTEX.y * (1.0 + l * str) + n * VERTEX.x;   // (a tongue of flame points the way it is thrown)
#else
					q = d * VERTEX.x * (1.0 + l * str) + n * VERTEX.y;
#endif
				}
			}
			if (size > most * -mv.z) size = most * max(0.1, -mv.z);
			mv.xy += q * size;
			float D = max(0.1, -mv.z);   // never let a particle smother the view
			v_col.a *= smoothstep(0.8, 3.5, D) * (1.0 - smoothstep(0.7, 1.6, size / D));
#if defined(FX_SMOKE) || defined(FX_FIRE)
			v_z = -mv.z; v_s = size; v_t = t;
#ifdef FX_FIRE
			if (scrap) v_t = 0.66 + 0.2 * t;   // only the flame's last, torn frames: the young ones are round at the foot
#endif
#endif
			POSITION = PROJECTION_MATRIX * mv;
		}
	}
}

#if defined(FX_SMOKE) || defined(FX_FIRE)
// 1 in the open, 0 where the picture's own surface cuts through it
float fx_soft(vec2 suv, mat4 inv_p) {
	if (soft < 0.5) return 1.0;
	vec4 p = inv_p * vec4(suv * 2.0 - 1.0, textureLod(depth_tex, suv, 0.0).r, 1.0);
	return smoothstep(0.0, 1.0, (-p.z / p.w - v_z) / (0.06 + v_s * 0.28));
}
#endif
