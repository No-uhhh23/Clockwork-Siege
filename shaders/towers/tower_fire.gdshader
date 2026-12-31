// Live fire on towers (scripts/towers/tower_fire.gd): one card a flame, turned to the eye about the way it burns. The flame itself: fx/ks_flame.gdshaderinc.
// It covers what is behind it (premultiplied), so it is as orange at noon as at night. COLOR.a = 1: burns in COLOR.rgb instead (spirit fire).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/ks_noise.gdshaderinc"
#include "res://shaders/fx/ks_flame.gdshaderinc"

varying flat vec4 v_col; varying flat float v_seed; varying flat float v_fast; varying float v_len;

void vertex() {
	vec3 root = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, axis = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float h = length(axis), r = length((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz), y = UV.y;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * h;
	// hot air rises: whichever way it was blown, its tip turns up
	vec3 at = root + axis * y + (up - axis) * y * y * INSTANCE_CUSTOM.y, way = normalize(axis + (up - axis) * 2.0 * y * INSTANCE_CUSTOM.y);
	vec3 eye = normalize(root + axis * 0.4), side = cross(way, eye); float sl = length(side);
	side = sl > 0.05 ? side / sl : vec3(1.0, 0.0, 0.0);
	// seen from right above it is a round fire, not a line
	at += cross(eye, side) * (y - 0.35) * r * 1.6 * (1.0 - smoothstep(0.0, 0.8, sl)) * sign(dot(cross(eye, side), way) + 0.001);
	VERTEX = at + side * UV.x * r * 1.5;
	v_seed = INSTANCE_CUSTOM.x; v_col = COLOR; v_len = h / max(r, 0.001); v_fast = 1.0 / sqrt(max(0.12, h));   // small flames flicker faster
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x, UV.y), g = vec2(p.x * 2.0, (p.y - 0.3) * 2.6); float t = TIME * (0.8 + 0.4 * v_seed) * v_fast;
	vec2 f = ks_flame(p, v_len, v_seed, t); float spark = ks_flame_sparks(p, v_len, v_seed, t) * (1.0 - f.x);
	float halo = exp(-dot(g, g) * 1.6) * (1.0 - abs(p.x)) * smoothstep(0.0, 0.12, p.y) * smoothstep(1.0, 0.8, p.y);   // the air it lights
	vec3 fire = v_col.a > 0.5 ? ks_fire_tint(f.y, v_col.rgb) : ks_fire_ramp(f.y), warm = v_col.a > 0.5 ? v_col.rgb : vec3(1.0, 0.28, 0.04);
	ALBEDO = fire * f.x + warm * (halo * 0.16 + spark * 1.8);
	ALPHA = ks_fire_cover(f.x, f.y);
	if (ALPHA + halo + spark < 0.01) discard;
}
