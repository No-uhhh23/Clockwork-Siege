// Light: motes, stars, bursts, sparks, blast fronts. Pure addition vanishes over sunlit grass, so what burns also covers a share of what is behind it.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx_billboard.gdshaderinc"
uniform float cover = 0.55;
void fragment() {
	vec4 t = texture(tex, v_uv); float a = v_col.a * t.a;
	if (a < 0.003) discard;
	ALBEDO = v_col.rgb * t.rgb * a;
	ALPHA = min(1.0, a) * cover;
}
