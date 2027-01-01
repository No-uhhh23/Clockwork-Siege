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
uniform vec2 near_far = vec2(30.0, 220.0);

void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }

float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = p - i; f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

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
	// storm: slow rags of cloud over the realm's own sky
	vec2 q = (SCREEN_UV - 0.5) * asp * vec2(2.2, 4.2) + vec2(TIME * 0.035, 0.0);
	float rag = vn(q) * 0.55 + vn(q * 2.3 + 3.1) * 0.3 + vn(q * 5.1 + 7.7) * 0.15;
	vec3 storm = mix(vec3(0.016, 0.018, 0.026), vec3(0.07, 0.075, 0.095), rag) * (0.9 + 0.2 * min(1.0, y));
	storm += glow * (halo * (0.35 + 0.65 * rag) * 0.34);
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
	ALBEDO = mix(c, o, k);
}
