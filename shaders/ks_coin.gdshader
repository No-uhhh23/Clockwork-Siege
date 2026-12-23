// A gold coin: warm metal with its cog and characters in relief (relief: RG = slope, B = height, A = worn to a shine), dark where hands never reach.
shader_type spatial;
render_mode cull_back;
#include "res://shaders/ks_cel.gdshaderinc"
uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
varying vec3 o_x;
varying vec3 o_y;
void vertex() { o_x = (MODELVIEW_MATRIX * vec4(sign(NORMAL.z + 0.001), 0.0, 0.0, 0.0)).xyz; o_y = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; }
void fragment() {
	vec3 gold = vec3(0.92, 0.50, 0.075); float up = 0.75; vec3 n = normalize(NORMAL);
	if (UV.x >= 0.0) { vec4 t = texture(relief, UV); vec2 s = t.rg * 2.0 - 1.0; n = normalize(n - normalize(o_x) * s.x * 1.5 + normalize(o_y) * s.y * 1.5); up = t.b; }
	NORMAL = n; float f = clamp(dot(n, VIEW), 0.0, 1.0);
	ALBEDO = mix(vec3(0.34, 0.115, 0.012), gold, smoothstep(0.0, 0.7, up)); ROUGHNESS = mix(0.6, 0.28, up); METALLIC = 0.45; SPECULAR = 0.6;
	EMISSION = vec3(1.0, 0.66, 0.18) * (pow(1.0 - f, 3.0) * 0.35 + 0.05 * up);   // it catches the eye in grass
	KS_AMBIENT
}
void light() { KS_CEL_LIGHT(false) }
