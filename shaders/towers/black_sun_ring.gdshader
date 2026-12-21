// V6.2 BlackSun accretion ring: matter spiralling in (premultiplied); mesh is a flat ring in XY, radii 1.25..2.4
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled;
varying vec2 vp;
void vertex() { vp = VERTEX.xy; }
void fragment() {
	float r = length(vp), a = atan(vp.y, vp.x);
	float s = sin(a * 5.0 + log(r) * 11.0 + TIME * 7.0), q = sin(a * 11.0 + log(r) * 17.0 + TIME * 10.0);
	float b = smoothstep(-0.1, 0.5, s + q * 0.4) * smoothstep(1.28, 1.36, r) * (1.0 - smoothstep(1.7, 2.35, r + s * 0.1));
	vec3 c = mix(vec3(2.4, 1.6, 0.8), vec3(0.85, 0.2, 1.8), smoothstep(1.35, 1.95, r));
	ALBEDO = c * b; ALPHA = b * 0.75;
}
