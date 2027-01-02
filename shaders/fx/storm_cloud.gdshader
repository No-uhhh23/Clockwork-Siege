// Clockwork Siege: the storm he calls with Raijin's Twin Axes (CapStorm): a slow wheel of thundercloud over his head, lit from inside by its own
// lightning, thinning to nothing at its rim. One flat sheet, seen from below.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float k = 0.0;            // 0 = clear sky, 1 = all of it
uniform float now = 0.0;
uniform float heart = 0.0;        // how the eye of the storm glows
uniform vec4 flash[3];            // xz inside the sheet (m), strength, -
uniform float reach = 168.0;       // m from its middle to the rim
varying vec2 v_p;

float h(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3; a *= 0.5; } return s; }

void vertex() { v_p = VERTEX.xz; VERTEX.y += 7.0 * (1.0 - smoothstep(0.0, 26.0, length(v_p))); }   // (its middle is drawn up like a funnel)

void fragment() {
	float r = length(v_p), a = 5.0 / (1.0 + r * 0.05) + now * 0.22;
	mat2 R = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 q = R * v_p * 0.05;
	float n = fbm(q + vec2(0.0, now * 0.05)), m = fbm(q * 2.1 + n * 1.5 + 3.0);
	float body = smoothstep(0.24, 0.66, n * 0.65 + m * 0.45);
	float rim = 1.0 - smoothstep(0.55, 1.0, r / reach + (n - 0.5) * 0.3);
	vec3 c = mix(vec3(0.012, 0.016, 0.028), vec3(0.085, 0.105, 0.15), body * (0.55 + 0.45 * m));
	c += vec3(0.12, 0.42, 1.25) * heart * exp(-r * 0.045) * (0.35 + 0.9 * m);
	for (int i = 0; i < 3; i++) { vec2 d = v_p - flash[i].xy; c += vec3(0.42, 0.72, 1.5) * flash[i].z * exp(-dot(d, d) * 0.0022) * (0.2 + body); }
	ALBEDO = c; ALPHA = k * rim * (0.72 + 0.28 * body);
}
