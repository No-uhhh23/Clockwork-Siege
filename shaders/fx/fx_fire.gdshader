// Fire: sixteen frames of a real flame (assets/fx/flame.png, tools/fx/fx_tex.py), each colour band drawn. It covers what is behind it, so it is
// as orange at noon as at night. A tint bluer than it is red makes the same flame in that colour (spirit fire, frost, venom).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#define FX_FIRE
#include "res://shaders/fx/fx_billboard.gdshaderinc"
void fragment() {
	float f = min(14.99, v_t * 15.0), i = floor(f); vec2 u = clamp(v_uv, 0.01, 0.99);
	vec4 A = texture(tex, (u + vec2(mod(i, 4.0), floor(i * 0.25))) * 0.25), B = texture(tex, (u + vec2(mod(i + 1.0, 4.0), floor((i + 1.0) * 0.25))) * 0.25), t = mix(A, B, f - i);
	float a = t.a * clamp(v_col.a * 1.5, 0.0, 1.0);
	if (a < 0.01) discard;
	a *= fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX);
	float m = max(v_col.r, max(v_col.g, v_col.b)), lum = dot(t.rgb, vec3(0.3, 0.6, 0.1)), own = smoothstep(1.0, 1.25, max(v_col.g, v_col.b) / max(0.01, v_col.r));
	vec3 c = mix(t.rgb * mix(vec3(m), v_col.rgb, 0.35) * vec3(1.15, 0.92, 0.75), mix(v_col.rgb * (0.25 + lum), vec3(m), smoothstep(0.7, 1.0, lum) * 0.6), own);
	ALBEDO = c * a;
	ALPHA = a * 0.9;
}
