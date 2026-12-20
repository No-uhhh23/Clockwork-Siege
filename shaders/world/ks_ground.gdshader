// Clockwork Siege: the battlefield ground (V6.2 MAT 'ground' / 'static' on the terrain grids, World._gridGeometry).
// COLOR = painted ground colour (sRGB), UV.x = roughness, UV2.x = mud (0..1: trodden earth, camp grounds, shores).
// detail = 1 on the battlefield and the first far ring: fine world-space breakup, darker wetter mud with ruts.
// (V6.2's full ground texture, cel ramp and ink pass are the FX thread's.)
shader_type spatial;
uniform float detail = 1.0;
varying vec3 v_w;

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p), u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), u.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), u.x), u.y); }

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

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
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.3;
}
