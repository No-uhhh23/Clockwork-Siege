// Clockwork Siege: rivers, lakes, ice and lava (the surface is World._build_water's). mode 0 water, 1 ice, 2 lava.
// UV = metres along / across the flow (a lake: its own x, z), UV2 = (how fast it runs 0..1, 0). water_tex: tools/world/water_tex.py.
// Water: clear in the shallows and deep in the middle (from the depth buffer, so posts, stones and legs get their foam too), ripples that travel
// with the current, a sky it mirrors more the flatter you look, glints under the sun. Ice: clear black ice with cracks at two depths under
// wind-blown snow. Lava: plates of crust riding on fire, split by glowing seams.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec3 water_col = vec3(0.07, 0.25, 0.37);
uniform int mode = 0;
uniform sampler2D water_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 v_w;
varying float v_run;

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_run = UV2.x; }

#include "res://shaders/ks_cel.gdshaderinc"

// the same picture drifting two ways at once, so no seam or loop shows
vec4 drift(vec2 p, vec2 v, float s, float t) { return 0.5 * (texture(water_tex, p * s + v * t) + texture(water_tex, vec2(-p.y, p.x) * s * 1.27 + vec2(-v.y, v.x) * t * 1.27 + 0.37)); }

vec2 w0(vec2 p, float t) { return (texture(water_tex, p * 0.017 + t * 0.002).rg - 0.5) * 0.035; }   // plates of all sizes, slowly shoved about

void fragment() {
	vec2 p = UV; float t = TIME, gd = length(v_w - CAMERA_POSITION_WORLD); vec3 V = normalize(CAMERA_POSITION_WORLD - v_w);
	// how much lies over the bed here, in metres
	float dz = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	dz = dz * 2.0 - 1.0;
#endif
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0); float bed = length(q.xyz / q.w), dep = max(0.0, (bed - gd) * max(V.y, 0.06));
	if (mode == 2) {
		vec2 f = vec2(-0.05 - 0.10 * v_run, 0.0) * t; vec4 a = texture(water_tex, p * 0.036 + w0(p, t) + f * 0.6), w = texture(water_tex, p * 0.021 - f.yx * 0.3 + 0.31);
		vec4 b = texture(water_tex, p * 0.14 + (a.rg - 0.5) * 0.25 + f * 1.4);
		float warm = 0.5 + 0.5 * sin(t * 0.5 + w.a * 14.0), crust = smoothstep(0.10, 0.42, a.b + (b.b - 0.5) * 0.22) * smoothstep(0.26, 0.5, w.a + a.a * 0.35 + smoothstep(0.7, 0.0, dep) * 0.5);
		float seam = 1.0 - smoothstep(0.0, 0.16, b.b), heat = (1.0 - crust) * mix(0.62, 1.0, b.a) + crust * seam * (0.18 + 0.4 * warm * (1.0 - smoothstep(0.3, 0.8, a.b)));
		vec3 g = mix(vec3(0.55, 0.035, 0.004), vec3(1.6, 0.30, 0.02), smoothstep(0.1, 0.5, heat)); g = mix(g, vec3(2.5, 0.95, 0.15), smoothstep(0.62, 1.0, heat));
		EMISSION = g * smoothstep(0.03, 0.3, heat);
		ALBEDO = mix(vec3(0.02, 0.014, 0.013), vec3(0.07, 0.055, 0.05), b.a) * crust;
		vec2 n = (b.rg - 0.5) * 1.2 * crust + (a.rg - 0.5) * 0.5; NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
		ROUGHNESS = 0.75; SPECULAR = 0.3;
	} else if (mode == 1) {
		vec4 w = texture(water_tex, v_w.xz * 0.035); vec2 px = -V.xz / max(V.y, 0.25);   // cracks at two depths slide past each other as you walk
		vec4 a = texture(water_tex, v_w.xz * 0.031 + w.rg * 0.12), b = texture(water_tex, (v_w.xz + px * 0.35) * 0.083 + 0.4), c2 = texture(water_tex, (v_w.xz + px * 0.12) * 0.31);
		float snow = smoothstep(0.52, 0.66, w.a * 0.7 + a.a * 0.3 + (c2.a - 0.5) * 0.25 + smoothstep(0.45, 0.0, dep) * 0.6);
		float ck = (1.0 - smoothstep(0.0, 0.018 + gd * 0.0012, a.b)) * 0.85, deep = (1.0 - smoothstep(0.0, 0.10, b.b)) * 0.35, bub = smoothstep(0.80, 0.95, c2.a) * 0.25;
		vec3 ice = mix(water_col * vec3(0.16, 0.23, 0.29), water_col * vec3(0.42, 0.55, 0.62), smoothstep(0.2, 0.8, w.a * 0.6 + b.a * 0.4));
		ice = mix(ice, vec3(0.62, 0.82, 0.92), max(max(ck, deep), bub));
		vec2 n = (c2.rg - 0.5) * mix(0.10, 0.5, snow); vec3 wn = normalize(vec3(n.x, 1.0, n.y)); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		float fr = 0.05 + 0.75 * pow(1.0 - clamp(dot(wn, V), 0.0, 1.0), 4.0);
		ALBEDO = mix(ice, vec3(0.80, 0.87, 0.95) * mix(0.9, 1.05, c2.a), snow);
		EMISSION = ks_ambient(reflect(-V, wn)) * 0.24 * fr * (1.0 - snow);
		ROUGHNESS = mix(0.12, 0.8, snow);
	} else {
		vec2 f = vec2(-(0.12 + 0.75 * v_run), 0.0); float far = smoothstep(20.0, 160.0, gd);
		vec4 a = drift(p, f * 0.10 + vec2(0.006, 0.010), 0.10, t), b = drift(p * vec2(mix(1.0, 0.55, v_run), 1.0), f * 0.28 + vec2(0.012, -0.017), 0.34, t);
		vec2 n = ((a.rg - 0.5) * 0.36 + (b.rg - 0.5) * 0.2) * mix(1.0, 0.25, far); vec3 wn = normalize(vec3(n.x, 1.0, n.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		float k = 1.0 - exp(-dep * 1.5), fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(wn, V), 0.0, 1.0), 4.5);
		vec3 c = mix(water_col * vec3(0.95, 1.25, 1.05), water_col * vec3(0.16, 0.34, 0.46), smoothstep(0.1, 1.1, dep));
		// foam: a lace that comes and goes along whatever the water touches, and streaks where it runs fast
		float lace = smoothstep(0.34, 0.08, b.b), sh = smoothstep(0.34 + 0.10 * sin(t * 0.9 + a.a * 9.0), 0.0, dep), fo = max(smoothstep(0.80, 0.95, sh), smoothstep(0.62, 1.0, sh * 0.75 + lace * 0.5) * step(0.05, sh)) * 0.62;
		vec4 st = texture(water_tex, vec2(p.x * 0.045 + f.x * 0.055 * t, p.y * 0.30)); fo = max(fo, smoothstep(0.72, 0.9, st.a) * v_run * lace * 0.5 * (1.0 - far));
		vec3 sky = ks_ambient(reflect(-V, wn)) * 0.34;
		ALBEDO = mix(c, vec3(0.86, 0.93, 0.95), fo);
		EMISSION = sky * fr * (1.0 - fo);
		ALPHA = clamp(max(max(mix(0.30, 0.94, k), fr), fo) * smoothstep(0.0, 0.07, dep), 0.0, 1.0);
		ROUGHNESS = mix(0.14, 0.7, fo); SPECULAR = 0.5;
	}
	METALLIC = 0.0;
	KS_AMBIENT
}

uniform float glint = 1.0;
void light() {
	KS_CEL_LIGHT(false)
	if (mode < 2) {   // sun and moon break up into sparks on the ripples
		float s = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), 900.0); SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.25, 0.6, s) * (0.9 - ROUGHNESS) * 1.6 * glint;
	}
}
