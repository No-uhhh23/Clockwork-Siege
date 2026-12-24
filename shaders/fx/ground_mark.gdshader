// V6.2 Ground marks (batch 47, game.js 13791-14030): one instanced draw of small grids lying on the heightfield, each wearing a cell
// of the drawn atlas (assets/fx/ground_atlas.png: r = burnt, g = where it glows while hot, b = thrown-up earth / ice). It ages here.
// rows: 0 = (x, y, z, size) 1 = (rot, cell, birth, life) 2 = (tint rgb, stretch along its x)   COLOR = (glow rgb, seconds hot)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;
#include "res://shaders/fx/fx_rows.gdshaderinc"
#include "res://shaders/ks_noise.gdshaderinc"
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
global uniform sampler2D ks_height;   // World.H (225 x 225 from -112, 1 m), set by Ground
uniform float now = 0.0;
uniform float has_h = 0.0;
uniform float grows = 1.0;   // 0 on the ash realms' dark ground, where nothing grows and nothing burns paler than it was: plain char there
varying vec2 v_uv;
varying vec2 v_w;
varying vec4 v_c;
varying vec3 v_g;

float m_ht(vec2 g) { ivec2 i = ivec2(floor(g)); vec2 f = g - vec2(i);
	float a = texelFetch(ks_height, i, 0).r, b = texelFetch(ks_height, i + ivec2(1, 0), 0).r, c = texelFetch(ks_height, i + ivec2(0, 1), 0).r, d = texelFetch(ks_height, i + ivec2(1, 1), 0).r;
	return f.x >= f.y ? a + (b - a) * f.x + (d - b) * f.y : a + (d - c) * f.x + (c - a) * f.y; }

void vertex() {
	vec4 A = fx_row(MODEL_MATRIX, 0), B = fx_row(MODEL_MATRIX, 1), Cc = fx_row(MODEL_MATRIX, 2);
	float age = now - B.z, u = age / max(0.01, B.w);
	v_uv = vec2(0.0); v_w = vec2(0.0); v_c = vec4(0.0); v_g = vec3(0.0);
	if (u >= 1.0 || A.w <= 0.0 || age < 0.0) { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }
	else {
		vec2 q = vec2(VERTEX.x * Cc.w, VERTEX.z) * A.w * (0.72 + 0.28 * min(1.0, age * 16.0)); float c = cos(B.x), s = sin(B.x);
		vec2 w = A.xz + vec2(q.x * c - q.y * s, q.x * s + q.y * c), g = w + 112.0; float h = A.y;
		if (has_h > 0.5 && all(greaterThan(g, vec2(1.0))) && all(lessThan(g, vec2(222.0)))) { float t = m_ht(g); if (abs(t - A.y) < 1.2 + A.w * 0.7) h = t; }
		vec4 mv = VIEW_MATRIX * vec4(w.x, h + 0.03, w.y, 1.0); mv.xyz *= 0.9978;
		POSITION = PROJECTION_MATRIX * mv;
		float cell = floor(B.y + 0.5); v_uv = (vec2(mod(cell, 4.0), floor(cell / 4.0)) + clamp(UV, 0.004, 0.996)) * 0.25; v_w = w;
		v_c = vec4(Cc.rgb, min(1.0, age * 20.0) * (1.0 - smoothstep(0.62, 1.0, u)));
		float hk = COLOR.a > 0.0 ? max(0.0, 1.0 - age / COLOR.a) : 0.0; v_g = COLOR.rgb * hk * hk;
	}
}

void fragment() {
	vec3 t = texture(atlas, v_uv).rgb; float n = ks_noise2(v_w * 19.0);
	float a = min(1.0, t.r * (0.86 + 0.28 * n)) * v_c.a, d = t.b * v_c.a; vec3 tint = v_c.rgb;
	float soot = grows * (1.0 - smoothstep(0.045, 0.08, tint.r));   // burnt ground is no black hole: bare earth shows through in patches, straw at the rim, pale ash where it burnt out
	if (soot > 0.0) {
		float m = ks_noise2(v_w * 1.7 + 5.0) * 0.55 + ks_noise2(v_w * 5.3) * 0.45, k = smoothstep(0.1, 0.75, t.r);
		vec3 burnt = mix(vec3(0.17, 0.125, 0.06), mix(vec3(0.062, 0.046, 0.036), vec3(0.15, 0.135, 0.118), smoothstep(0.54, 0.8, m)), k);
		tint = mix(tint, burnt, soot); a *= 1.0 - soot * (0.12 + 0.5 * smoothstep(0.52, 0.3, m)) * (1.0 - 0.45 * k);
	}
	vec3 col = mix(tint * (0.75 + 0.5 * n), v_c.r > 0.4 ? vec3(0.8, 0.92, 1.0) : vec3(0.26, 0.2, 0.135) * (0.75 + 0.5 * n), clamp(d - a * 0.35, 0.0, 1.0));
	float cov = max(a * 0.88, d * 0.8); vec3 gl = v_g * t.g * (0.72 + 0.28 * sin(now * 8.0 + v_w.x * 3.1 + v_w.y * 2.3));
	if (cov < 0.006 && gl.r + gl.g + gl.b < 0.006) discard;
	ALBEDO = col * cov + gl;
	ALPHA = cov;
}
