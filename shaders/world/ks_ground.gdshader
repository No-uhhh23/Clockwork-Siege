// Clockwork Siege: the battlefield ground (V6.2 MAT 'ground' / 'static' on the terrain grids, World._gridGeometry).
// COLOR = painted ground colour (sRGB), UV.x = roughness, UV2.x = mud (0..1: trodden earth, camp grounds, shores).
// detail = 1 on the battlefield and the first far ring: fine world-space breakup, darker wetter mud with ruts.
// (V6.2's full ground texture, cel ramp and ink pass are the FX thread's.)
shader_type spatial;
uniform float detail = 1.0;
global uniform sampler2D ks_scorch : filter_linear;   // Ground.burn: char, heat (448 x 448 over -112..112)
varying vec3 v_w;

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), u.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), u.x), u.y); }

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	vec3 c = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	float mud = UV2.x, rough = UV.x;
	if (detail > 0.5) {
		vec2 p = v_w.xz;
		float n = vn(p * 0.9) * 0.5 + vn(p * 2.7) * 0.3 + vn(p * 7.1) * 0.2;
		float fade = 1.0 - smoothstep(60.0, 160.0, length(v_w - CAMERA_POSITION_WORLD));
		c *= mix(1.0, 0.86 + 0.28 * n, fade);
		float rut = smoothstep(0.55, 0.8, vn(p * vec2(0.35, 1.6)));
		c = mix(c, c * vec3(0.9, 0.84, 0.78), mud * (0.3 + 0.3 * rut));
		rough = mix(rough, 0.55, mud * smoothstep(0.6, 0.9, vn(p * 0.5 + 9.0)));
	}
	float emb = 0.0;
	vec2 gp = v_w.xz;
	if (abs(gp.x) < 111.5 && abs(gp.y) < 111.5) {   // batch 47: scorched earth, a ragged black burn with grey ash and embers while hot
		vec2 sc = texture(ks_scorch, gp / 224.0 + 0.5).rg;
		if (sc.r > 0.012) {
			float nb = vn(gp * 1.9 + 7.0), nf = vn(gp * 11.0);
			float ch = smoothstep(0.26, 0.6, sc.r * 1.2 + (nb - 0.5) * 0.6 + (nf - 0.5) * 0.16) * smoothstep(0.0, 0.16, sc.r);
			vec3 ash = mix(vec3(0.04, 0.032, 0.026) * (0.6 + 0.7 * nb), vec3(0.12, 0.108, 0.095), smoothstep(0.5, 0.85, vn(gp * 5.3 + 2.0)) * 0.42) * (0.82 + 0.36 * nf);
			c = mix(c, ash, ch * 0.86); rough = mix(rough, 1.0, ch);
			float rg = 1.0 - abs(vn(gp * 3.1 + nb * 1.4) * 2.0 - 1.0), rf = 1.0 - abs(vn(gp * 7.3 - 3.0) * 2.0 - 1.0);   // embers run in the cracks
			emb = sc.g * ch * (smoothstep(0.9, 0.99, rg) + 0.6 * smoothstep(0.93, 1.0, rf)) * (0.65 + 0.35 * sin(TIME * 3.0 + nb * 20.0));
		}
	}
	EMISSION = vec3(2.2, 0.55, 0.08) * emb;
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.3;
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
