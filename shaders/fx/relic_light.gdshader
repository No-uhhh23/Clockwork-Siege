// The calm light round a relic (scripts/meta/relic_carry.gd): a soft halo behind it, a thin turning ring of rays and a few motes that circle it.
// A quad that always faces the eye, a little behind the relic. Premultiplied, so it shows on a bright sky as well. No noise and no blinking: it breathes slowly.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 glow = vec3(1.0, 0.76, 0.3);
uniform float now = 0.0;
uniform float power = 1.0;
uniform float fpv = 0.0;     // 1: carried in front of his own eyes, drawn before the world like his hands (ks_vertex_pbr)
varying vec2 v_p;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xyz += normalize(c.xyz) * s * 0.36;
	v_p = VERTEX.xy * 2.0;
	POSITION = PROJECTION_MATRIX * (c + vec4(VERTEX.xy * s, 0.0, 0.0));
	if (fpv > 0.5) POSITION.z = mix(POSITION.w, POSITION.z, 0.1);
}
void fragment() {
	float d = length(v_p), f = max(0.0, 1.0 - d), a = atan(v_p.y, v_p.x);
	float breath = 0.92 + 0.08 * sin(now * 1.4);
	float halo = f * f * 0.62 * breath;
	float rays = pow(0.5 + 0.5 * cos(a * 8.0 + now * 0.22), 5.0) * 0.6 + pow(0.5 + 0.5 * cos(a * 5.0 - now * 0.15), 7.0) * 0.4;
	rays *= f * f * smoothstep(0.2, 0.5, d) * 0.7;
	float w = fwidth(d) + 0.002, ring = (1.0 - smoothstep(w, w * 2.2, abs(d - 0.7))) * (0.3 + 0.3 * cos(a - now * 0.5)) * 0.75;
	float mote = 0.0;
	for (int i = 0; i < 5; i++) {
		float k = float(i), t = now * (0.32 + 0.05 * k) + k * 1.2566;
		vec2 q = vec2(cos(t), sin(t)) * (0.6 + 0.12 * sin(now * 0.4 + k * 2.1));
		float m = max(0.0, 1.0 - length(v_p - q) / 0.075);
		mote += m * m;
	}
	float l = (halo + rays + ring + mote * 1.3) * power;
	vec3 white = vec3(1.0, 0.97, 0.88);
	ALBEDO = mix(glow, white, clamp(f * f * 0.5 + mote, 0.0, 0.85)) * l * 1.15;
	ALPHA = min(1.0, l) * 0.55;
}
