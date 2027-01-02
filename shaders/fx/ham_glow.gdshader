// The blue glow round the Great Warhammer's four exhausts (scripts/captain/ham_jets.gd): one soft disc, always turned to the eye.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float power = 0.0;
void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 1.24, -0.46, 1.0)).xyz; float s = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * vec4(c + vec3(VERTEX.xy * 0.62 * s, 0.12 * s), 1.0);
}
void fragment() {
	float g = max(0.0, 1.0 - length(UV * 2.0 - 1.0));
	ALBEDO = vec3(0.05, 0.26, 1.0) * g * g * (0.25 + g) * 0.75 * power;
}
