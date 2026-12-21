// V6.2 BlackSun fire: a camera-facing corona of violet tongues licking out from the rim (premultiplied, additive-over)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x);
	float n = 0.5 + 0.5 * sin(a * 7.0 + TIME * 1.9 + sin(a * 3.0 - TIME * 1.3) * 2.1);
	float n2 = 0.5 + 0.5 * sin(a * 17.0 - TIME * 4.1 + sin(a * 5.0 + TIME) * 1.7);
	float h = 0.47 + 0.42 * pow(n, 2.2) + 0.08 * n2;
	float b = smoothstep(h, h - 0.05, r) * smoothstep(0.4, 0.43, r);
	float t = clamp((r - 0.43) / max(0.02, h - 0.43), 0.0, 1.0);
	vec3 c = mix(vec3(2.4, 1.5, 2.6), vec3(0.85, 0.14, 1.9), smoothstep(0.0, 0.2, t));
	c = mix(c, vec3(0.16, 0.0, 0.42), smoothstep(0.25, 0.95, t));
	ALBEDO = c * b; ALPHA = b * 0.85;
}
