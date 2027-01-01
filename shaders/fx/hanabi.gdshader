// A firework over the won castle (scripts/fx/hanabi.gd): one mesh of stars, each a hair-thin ribbon that runs from the burning head back along the way it has
// flown and closes to a point. Everything is worked out here from the shell's age, so a shell costs the processor three numbers a frame.
// The mesh: NORMAL = the star's direction, UV = (along the trail 0 head .. 1 end, side -1 .. 1), UV2 = (chance 0..1, index; index -1 = the flash).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
instance uniform vec4 shell = vec4(0.0, 18.0, 0.0, 0.0);   // age (s), how far its stars fly (m), kind, chance
instance uniform vec3 c_in : source_color = vec3(1.0, 0.8, 0.4);    // the colour they burst in ..
instance uniform vec3 c_out : source_color = vec3(1.0, 0.2, 0.1);   // .. and burn out in
varying vec3 v_c;
varying float v_side;
varying flat float v_flash;

// kind 0 kiku (chrysanthemum: long trails), 1 botan (peony: dots that change colour), 2 yanagi (willow: gold rain), 3 a ring round a heart, 4 the shell on its way up
vec3 dir_of(vec3 d, float r, float kind) {
	if (kind < 2.5 || kind > 3.5) return d * (0.92 + 0.08 * r);
	if (r > 0.72) return d * 0.42;                                     // its heart
	float a = atan(d.z, d.x), t = 0.45 + shell.w * 0.5; vec3 q = vec3(cos(a), 0.06 * (r - 0.36), sin(a));
	return vec3(q.x, q.y * cos(t) - q.z * sin(t), q.y * sin(t) + q.z * cos(t));
}
vec3 at(vec3 d, float r, float kind, float t) {
	if (kind > 3.5) return vec3(sin(t * 9.0 + r * 40.0) * 0.10 * t, shell.y * (1.0 - (1.0 - t) * (1.0 - t)), cos(t * 8.0 + r * 30.0) * 0.10 * t);   // t runs 0..1 to the top
	float k = kind > 1.5 && kind < 2.5 ? 1.15 : 1.9, g = kind > 1.5 && kind < 2.5 ? 3.4 : 2.6, e = exp(-k * t);
	return d * shell.y * (1.0 - e) + vec3(0.35 * t, -g * (t / k - (1.0 - e) / (k * k)), 0.0);
}

void vertex() {
	float age = shell.x, kind = shell.z, r = UV2.x; vec3 o = MODEL_MATRIX[3].xyz; v_side = UV.y; v_flash = 0.0;
	if (UV2.y < 0.0) {   // the flash: a soft ball of light, gone in a moment, and the glow that hangs after it
		v_flash = 1.0; float s = kind > 3.5 ? 0.0 : shell.y * (0.55 + 0.5 * min(age, 1.0));
		vec3 v = (VIEW_MATRIX * vec4(o, 1.0)).xyz + vec3(UV * s, 0.0);
		v_c = mix(vec3(1.0, 0.92, 0.8), c_in, smoothstep(0.0, 0.08, age)) * (0.55 * exp(-age * 9.0) + 0.10 * exp(-age * 1.3));
		VERTEX = v; NORMAL = vec3(0.0, 0.0, 1.0); POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
	} else {
		float up = step(3.5, kind), tail = up > 0.5 ? 0.16 + 0.22 * r : kind < 0.5 ? 0.75 + 0.35 * r : kind < 1.5 ? 0.13 : kind < 2.5 ? 1.5 + 0.7 * r : 0.40;
		float life = up > 0.5 ? 1.02 : kind < 0.5 ? 2.3 + 0.6 * r : kind < 1.5 ? 1.9 + 0.5 * r : kind < 2.5 ? 3.5 + 0.9 * r : 2.0 + 0.3 * r;
		vec3 d = dir_of(NORMAL, r, kind); float t0 = min(age, life), ta = max(0.0, t0 - UV.x * tail * smoothstep(0.0, 0.5, age + up)), tb = max(0.0, ta - 0.03);
		vec3 p = o + at(d, r, kind, ta), q = o + at(d, r, kind, tb);
		vec3 a = (VIEW_MATRIX * vec4(p, 1.0)).xyz, b = (VIEW_MATRIX * vec4(q, 1.0)).xyz, run = a - b;
		vec2 along = length(run.xy) > 1e-5 ? normalize(run.xy) : vec2(0.0, 1.0);
		float px = 2.0 * max(0.1, -a.z) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y), w = (kind > 0.5 && kind < 1.5 ? 0.15 : 0.06) * (1.0 - 0.9 * UV.x), least = 0.75 * px;
		float dimmer = min(1.0, w / least); w = max(w, least);   // never under a pixel and a half: thinner than that it pales instead of breaking up
		if (UV.x == 0.0) a.xy += along * w * 2.0;
		a.xy += vec2(-along.y, along.x) * UV.y * w;
		float burn = 1.0 - smoothstep(life - 0.9, life, age + r * 0.3), heat = exp(-age * 2.6);
		float spark = mix(1.0, 0.35 + 1.3 * step(0.45, fract(sin(floor(age * 22.0 + r * 90.0) * 12.9898 + r * 78.233) * 43758.5453)), smoothstep(life * 0.45, life * 0.8, age));   // they flicker as they burn out
		float along_k = pow(max(0.0, 1.0 - UV.x), kind > 1.5 && kind < 2.5 ? 1.2 : 1.8);
		vec3 c = mix(mix(c_in, c_out, smoothstep(0.45, 1.25, age + 0.25 * r)), vec3(1.0, 0.95, 0.86), 0.75 * heat + 0.25 * step(UV.x, 0.01) * (1.0 - up));
		v_c = c * along_k * burn * spark * dimmer * (2.6 + 1.9 * heat);
		if (up > 0.5) v_c = vec3(1.0, 0.72, 0.36) * along_k * dimmer * 1.3 * step(UV2.y, 9.5) * (1.0 - smoothstep(0.9, 1.02, age)) * (0.6 + 0.8 * fract(r * 37.0 + age * 31.0));
		VERTEX = a; NORMAL = vec3(0.0, 0.0, 1.0); POSITION = PROJECTION_MATRIX * vec4(a, 1.0);
	}
	if (age <= 0.0) POSITION = vec4(0.0, 0.0, -9.0, 1.0);
}

void fragment() {
	float s = v_flash > 0.5 ? 0.0 : 1.0 - abs(v_side);
	if (v_flash > 0.5) { vec2 p = UV; float d = max(0.0, 1.0 - dot(p, p)); s = d * d * d; }
	vec3 c = max(vec3(0.0), v_c * s); ALBEDO = c; ALPHA = min(1.0, max(c.r, max(c.g, c.b))) * (v_flash > 0.5 ? 0.35 : 0.8);   // (it covers some of what is behind it, or red stars turn pink on a blue night)
}
