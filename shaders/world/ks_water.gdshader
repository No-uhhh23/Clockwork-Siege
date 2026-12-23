// Clockwork Siege: rivers, lakes, ice and lava (the surface is World._build_water's). mode 0 water, 1 ice, 2 lava.
// UV = metres along / across the flow (a pond: metres from its middle), UV2 = (how fast it runs 0..1, a pond's radius). water_tex: tools/world/water_tex.py.
// Water: clear in the shallows and deep in the middle (from the depth buffer, so posts, stones and legs get their foam too), ripples that travel
// with the current, a sky it mirrors more the flatter you look, glints under the sun. Ice: clear black ice with cracks at two depths under
// wind-blown snow. Lava: plates of crust riding on fire, split by glowing seams.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform vec3 water_col = vec3(0.07, 0.25, 0.37);
uniform int mode = 0;
uniform sampler2D water_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 bank_col = vec3(0.12, 0.2, 0.05);     // what stands round it, as the water mirrors it: hills and trees along the horizon
uniform float koi = 1.0;                           // carp in the ponds (0: a realm where nothing swims)
varying vec3 v_w;
varying float v_run;
varying float v_r;                                 // a pond's radius (0 on a river)

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_run = UV2.x; v_r = UV2.y; }

#include "res://shaders/ks_cel.gdshaderinc"

// the same picture drifting two ways at once, so no seam or loop shows
vec4 drift(vec2 p, vec2 v, float s, float t) { return 0.5 * (texture(water_tex, p * s + v * t) + texture(water_tex, vec2(-p.y, p.x) * s * 1.27 + vec2(-v.y, v.x) * t * 1.27 + 0.37)); }

vec2 w0(vec2 p, float t) { return (texture(water_tex, p * 0.017 + t * 0.002).rg - 0.5) * 0.035; }   // plates of all sizes, slowly shoved about

// what the water mirrors: the sky, and low down the dark shapes of hills and trees, torn by the ripples
vec3 mirror(vec3 r, float rag) { float e = r.y + (rag - 0.5) * 0.12; return mix(bank_col, ks_ambient(r) * 0.42, smoothstep(0.10, 0.26, e)); }

// five carp going round a pond, each on its own path, tails beating; rgb and how much of a fish is here
vec4 carp(vec2 p, float r, float t) {
	vec4 o = vec4(0.0);
	for (int i = 0; i < 5; i++) {
		float k = float(i), w = 0.16 + 0.03 * k, a = t * w * (i % 2 == 0 ? 1.0 : -1.0) + k * 1.9 + 0.5 * sin(t * 0.13 + k), q = r * (0.26 + 0.085 * k) + 0.5 * sin(a * 3.0 + k);
		vec2 c = vec2(cos(a), sin(a)) * q, d = vec2(-sin(a), cos(a)) * (i % 2 == 0 ? 1.0 : -1.0), l = p - c; float L = 0.62 + 0.08 * mod(k * 2.0, 3.0);
		if (dot(l, l) > L * L * 2.2) continue;
		float x = dot(l, d) / L, y = dot(l, vec2(-d.y, d.x)) / L; y += sin(x * 2.6 + t * 6.0 + k) * 0.09 * smoothstep(0.6, -1.0, x);
		float body = 0.24 * sqrt(max(0.0, 1.0 - pow(abs(x - 0.1) / 0.92, 2.2))), tail = x < -0.62 ? (-0.62 - x) * 0.75 * step(-1.12, x) : 0.0, fin = smoothstep(0.10, 0.0, abs(x - 0.32 + abs(y) * 0.6)) * step(abs(y), 0.42) * 0.42;
		float wd = max(body, max(tail, fin)), in_f = smoothstep(wd, wd - 0.07, abs(y)) * step(0.02, wd);
		vec3 red = i == 3 ? vec3(0.9, 0.55, 0.08) : vec3(0.86, 0.16, 0.03), f = mix(vec3(0.92, 0.88, 0.80), red, i == 1 || i == 3 ? 1.0 : smoothstep(-0.1, 0.1, sin(x * 5.5 + k * 2.1) + sin(y * 9.0 + k)));
		f *= mix(1.0, 0.55, smoothstep(0.35, 1.0, abs(y) / max(body, 0.05)));
		o = mix(o, vec4(f, 1.0), in_f * (abs(y) > body ? 0.55 : 1.0));
	}
	return o;
}

void fragment() {
	vec2 p = UV; float t = TIME, gd = length(v_w - CAMERA_POSITION_WORLD); vec3 V = normalize(CAMERA_POSITION_WORLD - v_w);
	// how much lies over the bed here, in metres
	float dz = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	dz = dz * 2.0 - 1.0;
#endif
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0); float bed = length(q.xyz / q.w), dep = max(0.0, (bed - gd) * max(V.y, 0.06));
	if (mode == 2) {
		// plates of black crust, large ones cracked into small, carried by the current; the fire shows in the gaps, white where they are widest
		vec2 f = vec2(-0.05 - 0.10 * v_run, 0.0) * t; vec4 w = texture(water_tex, p * 0.019 + f * 0.25 + 0.31);
		vec4 a = texture(water_tex, p * 0.040 + f * 0.45), b = texture(water_tex, p * 0.115 + f * 1.29 + 0.2), c3 = texture(water_tex, p * 0.43 + f * 4.8);
		float open = smoothstep(0.45, 0.85, w.a + 0.2 * v_run) * smoothstep(0.1, 0.8, dep), gap = mix(0.05, 0.24, open);      // out in the stream the gaps gape
		float e1 = a.b + (c3.b - 0.5) * 0.10, e2 = b.b + (c3.b - 0.5) * 0.12, crust = smoothstep(gap, gap + 0.09, e1) * smoothstep(gap * 0.55 - 0.06, gap * 0.55 + 0.06, e2);
		float rim = 1.0 - smoothstep(0.0, 0.30, min(e1 - gap, (e2 - gap * 0.55) * 0.8)), pulse = 0.75 + 0.25 * sin(t * 0.5 + w.a * 14.0);
		float heat = (1.0 - crust) * mix(0.55, 1.0, smoothstep(gap, 0.0, min(e1, e2 * 1.6)) * 0.8 + c3.a * 0.2) + crust * rim * rim * 0.42 * pulse;
		vec3 g = mix(vec3(0.42, 0.022, 0.003), vec3(1.5, 0.24, 0.015), smoothstep(0.1, 0.5, heat)); g = mix(g, vec3(2.6, 0.95, 0.15), smoothstep(0.66, 1.0, heat));
		EMISSION = g * smoothstep(0.03, 0.3, heat);
		ALBEDO = mix(vec3(0.016, 0.012, 0.012), vec3(0.075, 0.062, 0.058), b.a * 0.6 + c3.a * 0.4) * crust;
		vec2 n = ((c3.rg - 0.5) * 1.3 + (b.rg - 0.5) * 0.9) * crust; NORMAL = normalize((VIEW_MATRIX * vec4(n.x, 1.0, n.y, 0.0)).xyz);
		ROUGHNESS = 0.75; SPECULAR = 0.3;
	} else if (mode == 1) {
		vec4 w = texture(water_tex, v_w.xz * 0.035); vec2 px = -V.xz / max(V.y, 0.25);   // cracks at two depths slide past each other as you walk
		vec4 a = texture(water_tex, v_w.xz * 0.027), b = texture(water_tex, (v_w.xz + px * 0.45) * 0.071 + 0.4), c2 = texture(water_tex, (v_w.xz + px * 0.12) * 0.31);
		float snow = smoothstep(0.55, 0.62, w.a * 0.7 + a.a * 0.3 + (c2.a - 0.5) * 0.25 + (texture(water_tex, v_w.xz * 0.9).a - 0.5) * 0.12 + smoothstep(0.35, 0.0, dep) * 0.5);
		// a crack is a hair where it starts and a white blade where it has given way, with a pale sheet going down into the dark beside it; most stop short
		float k0 = smoothstep(0.30, 0.62, texture(water_tex, v_w.zx * 0.021 + 0.7).a), wd = 0.006 + 0.022 * k0 * k0 + gd * 0.0008, ck = (1.0 - smoothstep(wd * 0.4, wd, a.b)) * (0.25 + 0.75 * k0);
		float sheet = (1.0 - smoothstep(0.0, 0.16, a.b)) * k0 * 0.30 * step(0.5, fract(a.a * 7.0)), deep = (1.0 - smoothstep(0.0, 0.035, b.b)) * 0.22 * (1.0 - k0), bub = smoothstep(0.80, 0.95, c2.a) * 0.16;
		vec3 ice = mix(water_col * vec3(0.05, 0.10, 0.12), water_col * vec3(0.20, 0.36, 0.40), smoothstep(0.2, 0.8, w.a * 0.6 + b.a * 0.4));
		ice = mix(ice, vec3(0.66, 0.83, 0.90), max(max(ck, deep), max(bub, sheet)));
		vec2 n = (c2.rg - 0.5) * mix(0.10, 0.5, snow); vec3 wn = normalize(vec3(n.x, 1.0, n.y)); NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		float fr = 0.05 + 0.75 * pow(1.0 - clamp(dot(wn, V), 0.0, 1.0), 4.0);
		ALBEDO = mix(ice, vec3(0.80, 0.87, 0.95) * mix(0.9, 1.05, c2.a), snow);
		EMISSION = mirror(reflect(-V, wn), a.a) * (0.10 + fr) * (1.0 - snow) * (1.0 - ck);
		ROUGHNESS = mix(0.12, 0.8, snow);
	} else {
		// a bank is never a ruled line: spits of mud and little bays, where the bed lies shallow
		dep = max(0.0, dep - 0.42 * smoothstep(0.42, 0.72, texture(water_tex, v_w.xz * 0.043).a) * smoothstep(0.9, 0.2, dep));
		vec2 f = vec2(-(0.12 + 0.75 * v_run), 0.0); float far = smoothstep(20.0, 160.0, gd);
		vec4 a = drift(p, f * 0.10 + vec2(0.006, 0.010), 0.10, t), b = drift(p * vec2(mix(1.0, 0.55, v_run), 1.0), f * 0.28 + vec2(0.012, -0.017), 0.34, t);
		vec2 n = ((a.rg - 0.5) * 0.36 + (b.rg - 0.5) * 0.2) * mix(1.0, 0.25, far); vec3 wn = normalize(vec3(n.x, 1.0, n.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		float k = 1.0 - exp(-dep * 1.5), fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(wn, V), 0.0, 1.0), 4.5);
		// clear and green over the bed, dark in the middle
		vec3 wc = mix(water_col, vec3(dot(water_col, vec3(0.3, 0.59, 0.11))) * vec3(0.62, 1.12, 0.92), 0.55), c = mix(wc * vec3(0.62, 0.80, 0.60), wc * vec3(0.10, 0.20, 0.22), smoothstep(0.05, 0.9, dep));
		// a stream breaks white along whatever it touches and streaks where it runs fast; still water only laps: a thin bright lip, here and there
		float lace = smoothstep(0.34, 0.08, b.b), sh = smoothstep(0.34 + 0.10 * sin(t * 0.9 + a.a * 9.0), 0.0, dep), runs = v_r > 0.0 ? 0.0 : smoothstep(0.2, 0.6, v_run);
		float fo = smoothstep(0.55, 1.0, sh * 0.62 + lace * 0.5) * step(0.05, sh) * mix(0.10, 0.55, runs) * smoothstep(0.42, 0.62, texture(water_tex, p * 0.057 + 0.13).a);
		vec4 st = texture(water_tex, vec2(p.x * 0.045 + f.x * 0.055 * t, p.y * 0.30)); fo = max(fo, smoothstep(0.72, 0.9, st.a) * v_run * lace * 0.5 * (1.0 - far));
		float al = clamp(max(mix(0.16, 0.95, k), fr), 0.0, 1.0);
		if (v_r > 5.0 && koi > 0.0 && gd < 60.0) {   // carp just under the surface, bent by its ripples, and the shadow each throws on the deep
			vec2 q = p + n * 0.22; vec4 fi = carp(q, v_r, t); float s2 = carp(q + vec2(0.22, 0.30), v_r, t).a;
			float vis = smoothstep(0.12, 0.35, dep); c *= 1.0 - 0.45 * s2 * vis; c = mix(c, fi.rgb * vec3(0.72, 0.86, 0.74), fi.a * 0.86 * vis); al = max(al, fi.a * vis * 0.95);
		}
		ALBEDO = mix(c, vec3(0.80, 0.88, 0.88), fo);
		EMISSION = mirror(reflect(-V, wn), a.a) * fr * (1.0 - fo);
		ALPHA = clamp(max(al, fo) * smoothstep(0.0, 0.05, dep), 0.0, 1.0);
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
