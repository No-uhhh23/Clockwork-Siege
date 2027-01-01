shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Rain, driving snow or falling ash (KsWeather): every instance is one drop in a box that goes along with the camera; where it is follows from the clock alone.
// A drop is never thinner than a pixel, it pales instead, so nothing flickers far off.
uniform int kind = 0;            // 0 rain, 1 snow, 2 ash and embers
uniform float amount = 1.0;
uniform float clock = 0.0;       // s: stands still with the battle
varying flat vec4 v_c;

void vertex() {
	vec3 box = kind == 0 ? vec3(30.0, 19.0, 30.0) : (kind == 1 ? vec3(18.0, 10.0, 18.0) : vec3(26.0, 15.0, 26.0));
	vec3 go = kind == 0 ? vec3(3.4, -21.0, 1.6) : (kind == 1 ? vec3(11.5, -4.0, 4.4) : vec3(1.6, -1.5, 0.8));
	go *= 0.85 + 0.3 * INSTANCE_CUSTOM.w;
	vec3 eye = CAMERA_POSITION_WORLD, p = INSTANCE_CUSTOM.xyz * box + mod(go * clock, box);
	if (kind != 0) p += vec3(sin(clock * 1.3 + INSTANCE_CUSTOM.w * 40.0), 0.6 * sin(clock * 1.7 + INSTANCE_CUSTOM.x * 50.0), cos(clock * 1.1 + INSTANCE_CUSTOM.y * 30.0)) * (kind == 1 ? 0.5 : 0.8);
	p = eye + mod(p - eye, box) - box * 0.5;
	float d = length(p - eye), px = d * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);   // a pixel, in metres
	float size = kind == 0 ? 0.014 : (kind == 1 ? 0.05 + 0.05 * INSTANCE_CUSTOM.w : 0.035 + 0.045 * INSTANCE_CUSTOM.w);
	float w = max(size, px * 1.1), a = size / w;
	vec3 dir = normalize(go), to = normalize(p - eye), side = normalize(cross(dir, to));
	float lng = kind == 0 ? 0.62 + 0.4 * INSTANCE_CUSTOM.w : (kind == 1 ? w * 2.6 : w);
	if (kind == 2) { side = INV_VIEW_MATRIX[0].xyz; dir = INV_VIEW_MATRIX[1].xyz; float r = clock * (1.0 + INSTANCE_CUSTOM.w * 2.0) + INSTANCE_CUSTOM.y * 20.0; vec3 s = side * cos(r) + dir * sin(r); dir = (dir * cos(r) - side * sin(r)) * (0.35 + 0.65 * abs(sin(r * 1.3))); side = s; }
	vec3 v = p + side * VERTEX.x * w + dir * VERTEX.y * lng;
	float fade = smoothstep(1.2, 4.5, d) * (1.0 - smoothstep(box.x * 0.34, box.x * 0.5, d));
	v_c = kind == 0 ? vec4(0.74, 0.83, 0.94, 0.62) : (kind == 1 ? vec4(0.96, 0.98, 1.0, 0.85) : (INSTANCE_CUSTOM.w > 0.86 ? vec4(3.2, 0.95, 0.18, 0.9) : vec4(0.20, 0.17, 0.17, 0.75)));
	v_c.a *= fade * a * amount;
	VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
	if (v_c.a < 0.01) VERTEX = vec3(0.0, 0.0, 10.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float s = kind == 0 ? (1.0 - q.x * q.x) * (1.0 - q.y * q.y) : 1.0 - smoothstep(0.45, 1.0, length(q));
	ALBEDO = v_c.rgb; ALPHA = v_c.a * s;
}
