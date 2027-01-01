// Clockwork Siege: the smoke of the castle's forge: a thin column of soft puffs that climbs, swells, bends with the wind and is gone.
// One MultiMesh; INSTANCE_CUSTOM = (where in its climb 0..1, a random, a random, size).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 smoke = vec3(0.42, 0.42, 0.46);
uniform vec3 lit = vec3(0.86, 0.84, 0.82);
uniform vec3 day = vec3(1.0);   // the hour (scripts/world/daylight.gd)
varying flat vec4 v_k;
varying flat float v_t;

void vertex() {
	vec4 k = INSTANCE_CUSTOM; float t = fract(k.x + TIME * 0.055), r = k.w * mix(0.35, 2.3, pow(t, 0.8)), a = k.y * 6.28 + TIME * (k.z - 0.5) * 0.3;
	float sway = sin(TIME * 0.4 + t * 5.0) * 0.35 * t;
	vec3 o = vec3(t * t * 5.5 + (k.y - 0.5) * t * 1.2 + sway, pow(t, 0.85) * 9.5, -t * t * 2.0 + (k.z - 0.5) * t * 1.2);
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * r;
	VERTEX = o + (mat3(INV_VIEW_MATRIX) * vec3(q, 0.0)); v_k = k; v_t = t;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p);
	float n = texture(clouds, UV * 0.3 + v_k.yz * 5.0).r - 0.5;
	ALBEDO = mix(smoke, lit, clamp(0.5 - p.y * 0.35 + n, 0.0, 1.0)) * day;
	ALPHA = smoothstep(0.1, 0.9, (1.0 - d * d) * 0.95 + n * 0.8) * smoothstep(0.0, 0.12, v_t) * smoothstep(1.0, 0.25, v_t) * 0.42 * smoothstep(1.0, 0.75, d);
}
