// The fire of the Great Warhammer's four exhausts (scripts/captain/ham_jets.gd): each a mini rocket engine. The mesh is laid in the world every frame,
// turned to the eye already: a plume is a strip along the way its gas has flown, so in a swing it bends round behind the hammer.
// UV = (across -1 .. 1, along 0 the nozzle .. 1 burnt out)   UV2 = (kind: 0 plume, 1 the jet's hard core, 2 a round glow; the engine's own seed)   COLOR.a = its power
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ks_noise.gdshaderinc"
#include "res://shaders/fx/ks_flame.gdshaderinc"
uniform float now = 0.0;   // s, the game's own clock: it stands still in a hit pause

void fragment() {
	float x = UV.x, v = clamp(UV.y, 0.0, 1.0), k = COLOR.a, s = UV2.y * 37.0;
	vec3 c = vec3(0.0); float a = 0.0;
	if (UV2.x < 0.5) {   // the plume: full and hot at the nozzle, torn into tongues as it cools
		float n1 = ks_noise2(vec2(x * 1.6 + s + 20.0, v * 5.0 - now * 13.0 + 400.0)), n2 = ks_noise2(vec2(x * 3.6 - s + 90.0, v * 11.0 - now * 21.0 + 700.0));
		float wob = (n1 - 0.5) * 0.9 * v, w = mix(0.62, 1.0, smoothstep(0.0, 0.3, v)) * (1.0 - 0.45 * v);
		float body = 1.0 - abs(x + wob) / w - (n1 * 0.6 + n2 * 0.6 - 0.35) * (0.25 + 1.9 * v) - max(0.0, v - 0.62) * 1.6;
		float edge = smoothstep(0.0, 0.2, body) * smoothstep(0.0, 0.12, k), heat = clamp(body * 1.05 + 0.5 * (1.0 - v) - 0.38 * v, 0.0, 1.0) * (0.55 + 0.45 * k);
		c = ks_fire_ramp(heat) * edge * 1.25; a = ks_fire_cover(edge, heat);
		float halo = exp(-x * x * 3.0) * (1.0 - abs(x)) * (1.0 - v) * (1.0 - v);
		c += vec3(1.0, 0.32, 0.06) * halo * 0.35 * k;
	} else if (UV2.x < 1.5) {   // the core: white to blue at the mouth, with the bright knots of a jet
		float knot = 0.5 + 0.5 * cos(v * 20.0 - 0.6), w = (1.0 - v * 0.85) * (0.62 + 0.3 * knot * (1.0 - v)), e = smoothstep(1.0, 0.35, abs(x) / max(w, 0.01)) * (1.0 - smoothstep(0.55, 1.0, v));
		vec3 cc = mix(vec3(0.55, 0.85, 1.9), vec3(2.3, 2.05, 1.55), clamp(knot * 0.75 + 0.25 - v * 0.4, 0.0, 1.0));
		c = cc * e * k; a = e * 0.55 * k;
	} else {
		float r = length(vec2(x, UV.y * 2.0 - 1.0)), g = max(0.0, 1.0 - r);
		c = vec3(1.0, 0.42, 0.12) * g * g * g * 0.8 * k;
	}
	if (a + c.r < 0.004) discard;
	ALBEDO = c; ALPHA = a;
}
