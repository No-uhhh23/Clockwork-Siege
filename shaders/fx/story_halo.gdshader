// The soft light round a lantern or an eye in the opening story: a quad that always faces the camera. glow as in story_glow.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
instance uniform vec4 glow = vec4(1.0, 0.55, 0.18, 1.0);
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xyz += normalize(-c.xyz) * s * 0.25;   // in front of what it hangs on
	POSITION = PROJECTION_MATRIX * (c + vec4(VERTEX.xy * s, 0.0, 0.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0, f = max(0.0, 1.0 - d);
	ALBEDO = glow.rgb * (f * f * f * 0.55 + pow(f, 9.0) * 0.6) * glow.a;
}
