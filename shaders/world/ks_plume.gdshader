// Clockwork Siege: the fire mountain's smoke: soft billows that turn to the camera, rise, swell, lean away with the wind and thin out.
// INSTANCE_CUSTOM = (where it is in its climb 0..1, a random, a random, size).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 smoke = vec3(0.05, 0.043, 0.045);
uniform vec3 lit = vec3(0.17, 0.13, 0.13);
uniform vec3 fire = vec3(1.4, 0.32, 0.05);
uniform float high = 330.0;
varying flat vec4 v_k;
varying flat float v_t;

void vertex() {
	vec4 k = INSTANCE_CUSTOM; float t = fract(k.x + TIME * 0.011), r = k.w * mix(20.0, 92.0, pow(t, 0.75)), a = (k.y - 0.5) * 2.0 + TIME * (k.z - 0.5) * 0.06;
	vec3 o = vec3(t * t * 210.0 + (k.y - 0.5) * (16.0 + t * 70.0), pow(t, 0.8) * high, -t * t * 70.0 + (k.z - 0.5) * (16.0 + t * 70.0));
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * r;
	VERTEX = o + (mat3(INV_VIEW_MATRIX) * vec3(q, 0.0)); v_k = k; v_t = t;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); vec4 a = texture(clouds, UV * 0.24 + v_k.yz * 7.0), b = texture(clouds, UV * 0.62 + v_k.zy * 3.0 + TIME * 0.003);
	float th = (1.0 - d * d) * 0.95 + (a.r - 0.5) * 0.9 + (b.g - 0.5) * 0.35;
	float up = clamp(0.45 - p.y * 0.4 + (a.r - 0.5) * 1.1 + (b.g - 0.5) * 0.5, 0.0, 1.0);
	ALBEDO = mix(smoke, lit, up) + fire * pow(1.0 - v_t, 9.0) * (1.0 - up) * 0.9;
	ALPHA = smoothstep(0.18, 0.62, th) * smoothstep(0.0, 0.05, v_t) * smoothstep(1.0, 0.45, v_t) * 0.88 * smoothstep(1.0, 0.8, d);
}
