// The long blue trails of the Great Warhammer's four exhausts (scripts/captain/ham_jets.gd). The mesh is laid in the world every frame, turned to the eye already:
// a strip along the way the gas has flown, so in a swing it bends round behind the hammer. ham_jet.gdshader draws the hard jets at their roots.
// UV = (across -1 .. 1, along 0 the nozzle .. 1 burnt out)   UV2.x = the engine's own seed   COLOR.a = how hard it burned as the gas left it
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ks_noise.gdshaderinc"
uniform float now = 0.0;   // s, the game's own clock: it stands still in a hit pause

// heat 0..1 -> light: deep blue, blue, cyan, white-hot
vec3 ramp(float h) {
	vec3 c = mix(vec3(0.006, 0.02, 0.3), vec3(0.01, 0.13, 1.15), smoothstep(0.0, 0.26, h));
	c = mix(c, vec3(0.05, 0.55, 1.9), smoothstep(0.24, 0.55, h)); return mix(c, vec3(0.75, 1.7, 2.4), smoothstep(0.55, 0.98, h));
}

void fragment() {
	float x = UV.x, v = clamp(UV.y, 0.0, 1.0), k = COLOR.a, s = UV2.x * 37.0;
	float n1 = ks_noise2(vec2(x * 1.6 + s + 20.0, v * 5.0 - now * 13.0 + 400.0)), n2 = ks_noise2(vec2(x * 3.6 - s + 90.0, v * 11.0 - now * 21.0 + 700.0));
	float n3 = ks_noise2(vec2(x * 11.0 + s * 3.0 + 50.0, v * 9.0 - now * 24.0 + 900.0));   // fine threads along the flow
	float wob = (n1 - 0.5) * 0.9 * v, w = mix(0.62, 1.0, smoothstep(0.0, 0.3, v)) * (1.0 - 0.45 * v);
	float body = 1.0 - abs(x + wob) / w - (n1 * 0.6 + n2 * 0.6 - 0.35) * (0.25 + 1.9 * v) - (n3 - 0.5) * 0.5 * v - max(0.0, v - 0.62) * 1.6;
	float edge = smoothstep(0.0, 0.14, body) * smoothstep(0.0, 0.12, k), line = exp(-pow((x + wob) / w * 3.4, 2.0)) * (1.0 - v);
	float heat = clamp(body * 0.8 + 0.34 * (1.0 - v) - 0.34 * v + (n3 - 0.5) * 0.5 + line * 0.3, 0.0, 1.0) * (0.55 + 0.45 * k);
	vec3 c = ramp(heat) * edge * 1.25; float a = edge * (0.45 + 0.4 * smoothstep(0.0, 0.4, heat));
	c += vec3(0.04, 0.3, 1.0) * exp(-x * x * 3.0) * (1.0 - abs(x)) * (1.0 - v) * (1.0 - v) * 0.35 * k;
	if (a + c.b < 0.004) discard;
	ALBEDO = c; ALPHA = a;
}
