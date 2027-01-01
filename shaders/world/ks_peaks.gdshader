// Clockwork Siege: the mountains on the horizon and the fire mountain (tools/world/peaks.gd). Unlit: their own sun, air and snow, so one draw
// call paints a whole range. COLOR.r = shade in the folds, .g = lava, .b = how high (0..1 of the region's highest). UV2.x = metres / 100.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 c_low = vec3(0.1, 0.16, 0.08);
uniform vec3 c_high = vec3(0.3, 0.3, 0.33);
uniform vec3 c_cap = vec3(0.9, 0.94, 1.0);
uniform vec3 cap = vec3(0.6, 0.12, 0.34);  // where the snow (or ash) begins, how ragged, how flat a place must be to hold it
uniform float storm = 0.0;                 // bad weather: they stand behind rain or driving snow
uniform vec3 haze = vec3(0.4, 0.6, 0.8);   // the air between
uniform vec2 air = vec2(0.45, 0.35);       // how much of it lies over everything; how much more over the feet
uniform vec3 sun_col = vec3(1.0, 0.95, 0.85);
uniform vec3 sun_dir = vec3(0.45, 0.62, 0.35);
uniform vec3 amb = vec3(0.0);               // light of its own land: the fire realms glow from below
uniform vec3 tint = vec3(1.0);             // the opening story's hours
uniform float tint_k = 0.0;
uniform sampler2D land_far : repeat_enable, filter_linear_mipmap;
varying vec3 v_w;
varying vec3 v_n;

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_n = NORMAL; }

void fragment() {
	vec3 n = normalize(v_n), w = n * n; w /= w.x + w.y + w.z; float dist = length(v_w - CAMERA_POSITION_WORLD), s = 0.0035;
	vec4 a = texture(land_far, v_w.zy * s) * w.x + texture(land_far, v_w.xz * s) * w.y + texture(land_far, v_w.xy * s) * w.z, b = texture(land_far, v_w.xz * 0.0011);
	vec4 a2 = texture(land_far, v_w.zy * vec2(0.0125, 0.0032)) * w.x + texture(land_far, v_w.xz * 0.012) * w.y + texture(land_far, v_w.xy * vec2(0.0125, 0.0032)) * w.z;   // gullies and ribs: drawn out down the slope
	float rib = a2.g * 0.55 + a2.a * 0.45, g = a.g * 0.35 + a.a * 0.25 + rib * 0.4, h = COLOR.b;
	vec3 c = mix(c_low * mix(0.45, 1.5, a.r * 0.5 + a2.r * 0.5), c_high * mix(0.35, 1.55, smoothstep(0.25, 0.72, g)), smoothstep(0.15, 0.6, h + (1.0 - n.y) * 0.55 + (g - 0.5) * 0.4));
	float sn = smoothstep(cap.x - 0.04, cap.x + 0.08, h + (b.a - 0.5) * cap.y * 2.0 + (a.a - 0.5) * cap.y + (rib - 0.5) * 0.22) * smoothstep(cap.z, cap.z + 0.28, n.y + (g - 0.5) * 0.5);
	c = mix(c, c_cap, sn);
	n = normalize(n + vec3(a.g - 0.5, 0.0, a.b * 0.5 + a.a - 0.5) * 0.6 + vec3(a2.g - 0.5, 0.0, a2.a - 0.5) * mix(1.5, 0.7, sn));
	float l = clamp(dot(n, normalize(sun_dir)) * 1.15 + 0.1, 0.0, 1.0);
	c *= (sun_col * l * 1.35 + mix(haze, vec3(0.5), 0.4) * 0.55 + amb * (0.35 + 0.65 * exp(-max(v_w.y, 0.0) * 0.012))) * mix(0.45, 1.0, COLOR.r);
	float mist = clamp(air.x * smoothstep(300.0, 2600.0, dist) + air.y * exp(-max(v_w.y, 0.0) * 0.011), 0.0, 0.96);
	c = mix(c, haze, mix(mist, 1.0, storm));
	if (COLOR.g > 0.01) {
		vec4 f = texture(land_far, vec2((v_w.x + v_w.z) * 0.022, (v_w.y + TIME * 1.4) * 0.006)); float hot = COLOR.g * smoothstep(0.85, 0.3, f.g + (1.0 - COLOR.g) * 0.4);
		c += vec3(0.5, 0.09, 0.012) * COLOR.g;
		c = mix(c, mix(vec3(0.7, 0.05, 0.005), vec3(2.6, 0.75, 0.10), smoothstep(0.35, 0.95, hot)), smoothstep(0.12, 0.45, hot));
	}
	ALBEDO = mix(c, haze * tint, tint_k * 0.55) * mix(vec3(1.0), tint, tint_k);
}
