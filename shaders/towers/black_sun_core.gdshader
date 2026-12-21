// V6.2 batch 47 BlackSun core: a disc of nothing with a burning violet rim (fresnel) and slow swirls
shader_type spatial;
render_mode unshaded, cull_back;
varying vec3 vp;
void vertex() { vp = VERTEX; }
void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float sw = sin(vp.y * 8.0 + TIME * 1.4 + sin(vp.x * 6.0 - TIME) * 1.6);
	vec3 c = vec3(0.004, 0.002, 0.009) + vec3(0.02, 0.004, 0.04) * smoothstep(0.4, 1.0, sw) * (1.0 - f);
	c += vec3(0.9, 0.25, 1.9) * pow(f, 3.0) * 1.6;
	ALBEDO = c;
}
