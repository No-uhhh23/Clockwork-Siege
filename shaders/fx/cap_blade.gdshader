// A line of light cut by a blade (scripts/captain/cap_blade.gd): a razor-thin white-hot edge in a fine rim of the blade's colour, with a few
// hairlines peeling off it on the inside, all of them closing to needle points at both ends. Used for the swing's own line (CapTipLine) and for the cuts
// that fly out from it (CapWaves). The mesh only says where on which line a point is: UV = (along 0 .. 1, side -1 .. 1), UV2.x = the line, 0 the edge, 1.. a hairline.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/ks_noise.gdshaderinc"
const int N = 32;
uniform vec3 pts[32];                  // the path, evenly spaced
uniform vec3 ins[32];                  // the way inward at each point (to the hilt, or back along its flight)
uniform vec4 gnd[32];                  // a flying cut: how much the field rises under each point, at each quarter of its way out
uniform float len = 1.0;               // m from end to end
uniform vec4 open = vec4(0.0, 1.0, 1.0, 1.0);   // m along: where it starts and ends now, and how long each end takes to close to its point
uniform float width = 0.04;            // m, half the rim's width at its fullest
uniform float power = 1.0;
uniform float peel = 0.2;              // m the last hairline runs beside the edge
uniform float lead = 0.0;              // 1 = the far end is a blade still cutting: hottest there
uniform float fly = 0.0;               // a flying cut: m flown, each point the other way from its `ins` ...
uniform float far = 0.0;               // ... and the share of its way (0 = not one that flies)
uniform float seed = 0.0;
uniform vec3 heart : source_color = vec3(1.0);
uniform vec3 body : source_color = vec3(1.0, 0.3, 0.16);
uniform vec3 deep : source_color = vec3(0.4, 0.01, 0.03);   // the rim's outer edge: dark and solid, so the line also stands out on snow
varying vec3 v_l;                      // side, strength, metres along
varying flat float v_hair;
varying float v_fine;                  // 1 = wide enough on the screen to show a white heart in its rim

vec3 at(int i) {
	i = clamp(i, 0, N - 1);
	vec3 p = pts[i];
	if (far > 0.0) {
		p.xz -= ins[i].xz * fly;
		float q = min(far, 1.0) * 4.0; int j = min(int(q), 3);
		p.y += mix(j == 0 ? 0.0 : gnd[i][j - 1], gnd[i][j], q - float(j));
	}
	return p;
}
vec3 curve(vec3 a, vec3 b, vec3 c, vec3 d, float t) {
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}
float ends(float s, float from, float to, vec2 close) {   // 0 at both ends, 1 between: straight to the point, so it ends like a needle
	float a = clamp((s - from) / max(0.01, close.x), 0.0, 1.0), b = clamp((to - s) / max(0.01, close.y), 0.0, 1.0);
	return a * (1.5 - 0.5 * a) * b * (1.5 - 0.5 * b);
}
vec3 place(float u, float hair) {
	float f = clamp(u, 0.0, 1.0) * float(N - 1); int i = min(int(f), N - 2); float t = f - float(i);
	vec3 p = curve(at(i - 1), at(i), at(i + 1), at(i + 2), t);
	if (hair > 0.5) {   // a hairline leaves the edge and comes back to it
		float s = u * len, e = ends(s, open.x, open.y, vec2((open.y - open.x) * 0.5));
		float w = 0.75 + 0.5 * ks_noise2(vec2(s * 0.55 + seed + 20.0, hair * 7.0 + 30.0));
		p += mix(ins[i], ins[i + 1], t) * peel * vec4(0.16, 0.30, 0.62, 1.0)[int(hair) - 1] * e * w;
	}
	return p;
}

void vertex() {
	float u = mix(open.x, open.y, UV.x) / max(0.01, len), hair = UV2.x;   // (every point of the mesh lies on what is left of the line)
	float s = u * len;
	vec3 eye = INV_VIEW_MATRIX[3].xyz, p = place(u, hair);
	float h = 0.25 / float(N - 1);
	vec3 along = place(u + h, hair) - place(u - h, hair), side = cross(along, eye - p);
	side /= max(1e-6, length(side));
	float d = distance(eye, p), thick = width, k = power;
	float a = open.x, b = open.y; vec2 close = open.zw;
	if (hair > 0.5) {
		float span = b - a, r = ks_noise2(vec2(hair * 13.0 + seed, 9.0));
		a += span * (0.03 + 0.30 * r); b -= span * (0.02 + 0.28 * (1.0 - r)); close = vec2((b - a) * 0.5);
		thick *= 0.55 - 0.08 * hair; k *= 0.95 - 0.13 * hair;
	}
	thick = min(thick, d * 0.0105) * ends(s, a, b, close);   // right before his eyes it stays a line
	float px = d * 2.0 / (PROJECTION_MATRIX[1][1] * -1.0) / VIEWPORT_SIZE.y;
	px = abs(px) * 0.9;                                       // thinner than a pixel: it pales instead of breaking up
	float w = max(thick, px);
	k *= clamp(thick / w * 1.15, 0.0, 1.0);
	k *= 1.0 + lead * 0.9 * smoothstep(1.6, 0.0, open.y - s);
	v_fine = smoothstep(1.3, 2.6, w / px);
	v_l = vec3(UV.y, k, s); v_hair = step(0.5, hair);
	p += side * UV.y * w;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
	vec4 near = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p + (eye - p) * min(0.5, 0.9 / max(0.1, d)), 1.0));
	POSITION.z = near.z / near.w * POSITION.w;                // 0.9 m nearer for the depth test only: blades of grass don't chop it into dashes
}

void fragment() {
	float d = abs(v_l.x), k = v_l.y;
	float core = 1.0 - smoothstep(0.10, 0.30, d), rim = 1.0 - smoothstep(0.62, 1.0, d), edge = smoothstep(0.42, 0.78, d);
	core *= mix(1.0, 0.45, v_hair) * mix(0.25, 1.0, v_fine);
	ALBEDO = mix(mix(body * body * 1.7, deep, edge) * rim, heart * 2.2, core) * k;
	ALPHA = clamp(core + rim * mix(0.95, 0.75, edge), 0.0, 1.0) * min(1.0, k);
}
