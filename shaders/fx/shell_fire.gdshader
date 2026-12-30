// The fire a cannon shell drags behind it: the second surface of the projectile meshes shell, bigshell and bomb (tools/models/smooth_shots.gd), so it flies,
// turns and is drawn with them and costs no script. Two cards: COLOR.a = 0 a tail along the flight, turned to the eye about it (UV2 = length, half width);
// COLOR.a = 1 the same fire seen from behind, as from the seat of the tower that fired: a burning core, and flames licking round the rim (UV2 = rim, radius).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/ks_noise.gdshaderinc"
#include "res://shaders/fx/ks_flame.gdshaderinc"

varying flat float v_disc; varying flat float v_seed; varying flat vec2 v_dim; varying float v_a;

void vertex() {
	vec3 o = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, ax = (MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz; float s = length(ax); ax /= s;
	vec3 eye = normalize(o); float end_on = dot(ax, -eye);   // 1 = looked at from right behind
	v_disc = COLOR.a; v_seed = fract(float(INSTANCE_ID) * 0.618 + 0.13); v_dim = UV2;
	if (v_disc > 0.5) {
		VERTEX = o + ax * 0.04 * s + vec3(UV, 0.0) * UV2.y * s;
		v_a = smoothstep(0.55, 0.93, end_on);
	} else {
		vec3 side = cross(ax, eye); float l = length(side); side = l > 0.02 ? side / l : vec3(1.0, 0.0, 0.0);
		VERTEX = o + ax * UV.y * UV2.x * s + side * UV.x * UV2.y * s;
		v_a = smoothstep(0.02, 0.3, l);
	}
	v_a *= smoothstep(0.7, 2.2, -VERTEX.z);   // never a sheet of fire over the eye
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float t = TIME * 2.6 + v_seed * 9.0, edge, heat, glow;
	if (v_disc > 0.5) {
		float r = length(UV), rim = v_dim.x; if (r > 1.0) discard;
		vec2 d = UV / max(r, 0.001);
		float n = ks_noise3(vec3(d * 2.6 + v_seed * 31.0, r * 2.2 - t * 1.5)), m = ks_noise3(vec3(d * 6.0 - v_seed * 17.0, r * 5.0 - t * 2.6));
		float reach = rim + (1.0 - rim) * clamp(0.1 + 1.15 * n * n + 0.45 * (m - 0.35), 0.0, 1.0);
		float lick = smoothstep(rim * 0.86, rim * 1.02, r) * (1.0 - smoothstep(reach - 0.12, reach, r)) * smoothstep(rim + 0.03, rim + 0.2, reach);   // (no thin ring where no flame stands)
		float core = 1.0 - smoothstep(rim * 0.12, rim * (0.5 + 0.22 * m), r);
		edge = max(lick, core); heat = max(core * 1.1, lick * clamp(1.05 - (r - rim) / max(0.05, reach - rim) * 0.9, 0.0, 1.0) * 0.85);
		glow = exp(-r * r * 5.0) * (1.0 - r);
	} else {
		vec2 f = ks_flame(vec2(UV.x, UV.y), v_dim.x / v_dim.y, v_seed, t); edge = f.x; heat = min(1.0, f.y * 1.25);
		vec2 g = vec2(UV.x * 1.7, UV.y * 1.6); glow = exp(-dot(g, g) * 1.8) * (1.0 - abs(UV.x)) * (1.0 - UV.y) * smoothstep(0.0, 0.06, UV.y);
	}
	ALBEDO = (ks_fire_ramp(heat) * edge + vec3(1.0, 0.3, 0.05) * glow * 0.22) * v_a;
	ALPHA = ks_fire_cover(edge, heat) * v_a;
	if (ALPHA + glow * v_a < 0.01) discard;
}
