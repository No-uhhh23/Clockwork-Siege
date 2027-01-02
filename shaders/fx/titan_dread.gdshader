// Clockwork Siege: the sky goes dark for a titan's entrance (TitanFilm). One full-screen quad after the solid things, before the effects: the land
// falls into shade, haze in the titan's own colour rises behind the ridge so that it stands as a black shape, the sky turns to storm; whatever
// burns of itself (eyes, fire, furnaces: brighter than the sun makes anything) keeps its light.
shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float k = 0.0;                 // 0 = not there, 1 = full dread
uniform vec3 glow = vec3(1.0, 0.3, 0.1);   // the light behind the ridge (linear)
uniform vec2 from = vec2(0.5, 0.6);    // where on the screen it comes from
uniform float lit = 0.0;               // a flash that shows it (lightning, its own fire)
uniform float hot_from = 0.0;          // m: nothing nearer keeps its light
uniform float hot_r = 9.0;             // screen heights round `from`: nothing farther off keeps it either (a yellow tree beside the titan)
uniform float edge = 0.0;              // the light behind it catches its outline and every spike that stands free (the close-up)
uniform float reach = 90.0;            // m: what stands farther off than the titan gets no such outline
uniform vec2 near_far = vec2(30.0, 220.0);
uniform sampler2D cloud_deck : repeat_enable, filter_linear_mipmap;   // the game's own clouds seen from below (ks_sky); never noise hashed with sin() here: Noah's card breaks it into blocks

void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }

float far_at(vec2 uv, mat4 ip) {   // m to what stands there
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) return 0.0;
	float r = textureLod(depth_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	if (r > 0.99999) return 1e4;
	vec4 v = ip * vec4(uv * 2.0 - 1.0, r * 2.0 - 1.0, 1.0);
#else
	if (r < 0.00001) return 1e4;
	vec4 v = ip * vec4(uv * 2.0 - 1.0, r, 1.0);
#endif
	return length(v.xyz / v.w);
}

void fragment() {
	vec3 c = textureLod(scene, SCREEN_UV, 0.0).rgb;
	float raw = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float ndc = raw * 2.0 - 1.0; bool sky = raw > 0.99999;
#else
	float ndc = raw; bool sky = raw < 0.00001;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, ndc, 1.0);
	float d = sky ? 1e5 : length(v.xyz / v.w);
	float y = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec2 asp = vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float g = length((SCREEN_UV - from) * asp * vec2(0.75, 1.0));
	float halo = exp(-g * 3.2);
	// storm: the game's own clouds, heavy and low, rolling over the ridge in two layers (they hang in the world: a turning camera looks along them)
	vec3 ray = normalize((INV_VIEW_MATRIX * vec4(v.xyz / v.w, 0.0)).xyz); float up = max(ray.y, 0.0), rag = 0.0; vec3 storm = vec3(0.0);
	if (sky) {
		vec2 dm = ray.xz / (up + 0.34), wind = TIME * vec2(0.010, 0.004); float sp = 1.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]) * 0.5 * (up + 0.34)) * 2048.0;
		vec4 a = textureLod(cloud_deck, dm * 0.21 + wind * 0.5, max(log2(sp * 0.21) + 0.7, 0.0)), b = textureLod(cloud_deck, dm * 0.38 + 0.43 + wind, max(log2(sp * 0.38) + 0.4, 0.0));
		vec2 fwd = normalize(-INV_VIEW_MATRIX[2].xz + vec2(1e-4));   // the light stands beyond the ridge: every billow is bright on its far side
		float la = a.b * 0.45 + dot(a.rg - 0.5, fwd) * 0.9, lb = b.b * 0.50 + dot(b.rg - 0.5, fwd) * 1.1;
		rag = mix(0.34, 0.20 + 0.75 * la, smoothstep(0.05, 0.60, a.a) * 0.9); rag = clamp(mix(rag, 0.13 + 0.95 * lb, smoothstep(0.05, 0.60, b.a) * 0.9), 0.0, 1.0);   // pale edges, dark bellies
		rag = mix(rag, 0.45, 0.75 * exp(-up * 9.0));                                                  // rain hangs before the lowest of it
		storm = mix(vec3(0.010, 0.011, 0.017), vec3(0.085, 0.090, 0.115), rag) * (0.9 + 0.2 * min(1.0, y));
	}
	storm += glow * (halo * (0.16 + 0.95 * rag) * 0.34);
	vec3 land = mix(vec3(y), c, 0.34) * vec3(0.33, 0.36, 0.48);
	float hot = smoothstep(2.1, 3.4, max(c.r, max(c.g, c.b)));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float mx = max(c.r, max(c.g, c.b)); hot = smoothstep(0.8, 1.0, mx) * smoothstep(0.35, 0.6, (mx - min(c.r, min(c.g, c.b))) / mx);   // (no light above 1 there)
#endif
	hot *= step(d, 110.0) * smoothstep(hot_from * 0.9, hot_from + 0.01, d);   // (what burns far off, or a bright flower before the ridge, is no part of it)
	hot *= 1.0 - smoothstep(hot_r, hot_r * 1.25, g);
	land /= 1.0 + 1.6 * y;   // (snow is no lamp)
	land = mix(land, c, hot);
	vec3 air = vec3(0.022, 0.024, 0.034) + glow * (0.02 + 0.2 * halo);
	float fog = (1.0 - exp(-max(0.0, d - near_far.x) / near_far.y)) * (1.0 - hot);
	vec3 o = sky ? storm : mix(land, air, fog);
	o += mix(vec3(y), c, 0.55) * lit * mix(0.25, 1.0, exp(-max(0.0, g - 0.25) * 5.0)) * (sky ? 0.04 : 0.8 * (1.0 - fog) * exp(-max(0.0, d - 45.0) / 40.0));
	if (edge > 0.0 && !sky && d < reach) {
		float e = 0.0; vec2 px = vec2(0.0013) / asp;
		for (int i = 1; i <= 5; i++) {   // up and to both sides: near the outline bright, fading inwards
			float w = (6.0 - float(i)) / 15.0, r = float(i) * 1.5;
			e += w * (smoothstep(1.2, 3.0, far_at(SCREEN_UV + vec2(0.0, -r) * px, INV_PROJECTION_MATRIX) - d)
				+ 0.7 * smoothstep(1.2, 3.0, far_at(SCREEN_UV + vec2(r, -r * 0.4) * px, INV_PROJECTION_MATRIX) - d)
				+ 0.7 * smoothstep(1.2, 3.0, far_at(SCREEN_UV + vec2(-r, -r * 0.4) * px, INV_PROJECTION_MATRIX) - d));
		}
		o += (glow * 0.55 + vec3(0.10)) * e * edge * (1.0 - hot) * (0.25 + 1.3 * halo);
	}
	ALBEDO = mix(c, o, k);
}
