// The warden's ruby heart: its own soft lamp, up on the left of the eye, so it looks round and glossy under any sun, a red one behind it too.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 deep = vec3(0.060, 0.0, 0.006);
uniform vec3 ruby = vec3(0.26, 0.0, 0.010);
uniform vec3 lit = vec3(0.78, 0.016, 0.040);
varying vec2 o_p;   // (no gleam in the crease)
void vertex() { o_p = VERTEX.xy; }
void fragment() {
	vec3 n = normalize(NORMAL), v = normalize(VIEW); vec3 f = normalize(vec3(n.xy * 1.5, max(n.z, 0.05)));   // (a little rounder than it is)
	vec3 l = normalize(vec3(-0.42, 0.66, 0.62)); float d = dot(f, l) * 0.5 + 0.5, fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	vec3 c = mix(deep, ruby, smoothstep(0.30, 0.90, d)); c = mix(c, lit, smoothstep(0.78, 1.0, d));
	c += lit * 0.10 * pow(clamp(dot(f.xy, normalize(vec2(0.45, -0.75))), 0.0, 1.0), 2.0) * (1.0 - fr) * smoothstep(0.25, 0.85, n.z);   // light that went through and gathers low on the far side
	float s = dot(reflect(-v, f), l); c += vec3(1.0, 0.80, 0.80) * smoothstep(0.02, 0.30, abs(o_p.x)) * (smoothstep(0.93, 0.99, s) * 0.35 + smoothstep(0.985, 0.997, s) * 0.5);
	ALBEDO = c + vec3(0.60, 0.04, 0.08) * fr * (0.25 + 0.5 * clamp(n.y * 0.5 + 0.5, 0.0, 1.0));
}
