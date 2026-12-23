shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx_billboard.gdshaderinc"
void fragment() {
	vec4 t = texture(tex, v_uv); float a = v_col.a * t.a;
	if (a < 0.003) discard;
	ALBEDO = v_col.rgb * t.rgb;
	ALPHA = a;
}
