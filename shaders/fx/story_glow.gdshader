// A lit paper lantern, a lit window or a clockwork beast's eye in the opening story: unlit, its colour and strength per node.
// glow.rgb = colour (linear), glow.a = strength: 0 = out (cold paper), 1 = burning. ribs = the bamboo hoops of a lantern per unit of v.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float ribs = 0.0;
uniform float eye = 0.0;   // 1: gold (alive) shows a big dark pupil with a glint; red (driven) is a blank light
instance uniform vec4 glow = vec4(1.0, 0.55, 0.18, 1.0);
varying vec3 v_p;
void vertex() { v_p = NORMAL; }
void fragment() {
	float nv = abs(dot(NORMAL, VIEW));
	float hoop = ribs > 0.0 ? 0.72 + 0.28 * smoothstep(0.05, 0.3, abs(fract(UV.y * ribs) - 0.5) * 2.0) : 1.0;
	vec3 lit = glow.rgb * (0.55 + 1.5 * nv * nv) + vec3(1.0, 0.8, 0.45) * pow(nv, 5.0) * 0.8 * step(0.5, ribs);
	vec3 cold = ribs > 0.0 ? vec3(0.10, 0.09, 0.085) : vec3(0.004);
	ALBEDO = mix(cold, lit, min(glow.a, 1.0)) * max(glow.a, 1.0) * hoop;
	if (eye > 0.5) {
		float alive = smoothstep(0.15, 0.4, glow.g) * step(0.0, v_p.z), d = length(v_p.xy), w = fwidth(d) + 0.02;
		ALBEDO = mix(ALBEDO, vec3(0.012, 0.008, 0.006), alive * (1.0 - smoothstep(0.66 - w, 0.66 + w, d)));
		ALBEDO = mix(ALBEDO, vec3(1.0, 0.95, 0.85) * (0.15 + 0.85 * min(glow.a, 1.0)), alive * (1.0 - smoothstep(0.2 - w, 0.2 + w, length(v_p.xy - vec2(0.22, 0.32)))));
	}
}
