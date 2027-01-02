// The long blue trails of the Great Warhammer's four exhausts (scripts/captain/ham_jets.gd): four tubes bent along the way the gas has flown, so in a swing they
// sweep round behind the hammer. Tubes and not flat strips: where a trail turns towards the eye a strip folds into sharp sheets, a tube stays round.
// ham_jet.gdshader draws the hard jets at their roots.   VERTEX = (round about, ring, trail)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/ks_noise.gdshaderinc"
const int RINGS = 48;
uniform vec4 path[192];     // the four trails, newest gas first: where it is, 1000 x how burnt out it is (whole) + how hard its engine burned (rest)
uniform vec3 square[4];     // square to the plane each trail bends in
uniform float size = 0.15;  // m
uniform float now = 0.0;    // s, the game's own clock: it stands still in a hit pause
varying vec3 out_n;
varying vec3 along;
varying vec3 to_eye;
varying vec3 burn;   // burnt out 0..1, strength, seed

// heat 0..1 -> light: deep blue, blue, cyan, white-hot
vec3 ramp(float h) {
	vec3 c = mix(vec3(0.006, 0.02, 0.3), vec3(0.01, 0.13, 1.15), smoothstep(0.0, 0.26, h));
	c = mix(c, vec3(0.05, 0.55, 1.9), smoothstep(0.24, 0.55, h)); return mix(c, vec3(0.75, 1.7, 2.4), smoothstep(0.55, 0.98, h));
}

void vertex() {
	int i = int(VERTEX.y + 0.5), j = int(VERTEX.z + 0.5), o = j * RINGS;
	vec4 q = path[o + i]; vec3 t = path[o + max(i - 1, 0)].xyz - path[o + min(i + 1, RINGS - 1)].xyz; t = length(t) > 1e-5 ? normalize(t) : vec3(0.0, 0.0, 1.0);
	vec3 s = square[j] - t * dot(square[j], t); s = length(s) > 1e-3 ? normalize(s) : normalize(cross(t, vec3(0.31, 0.9, 0.2)));
	vec3 n = s * cos(VERTEX.x) + cross(t, s) * sin(VERTEX.x);
	float u = floor(q.w) * 0.001, k = fract(q.w) / 0.99;
	vec3 w = q.xyz + n * size * (0.55 + 1.5 * smoothstep(0.0, 0.6, u)) * (0.02 + 0.98 * smoothstep(0.0, 0.7, k));
	out_n = n; along = t; to_eye = CAMERA_POSITION_WORLD - w; burn = vec3(u, k, 0.13 + float(j) * 0.21);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; NORMAL = mat3(VIEW_MATRIX) * n;
}

void fragment() {
	// how far across the trail this is, as the eye sees it: -1 .. 1
	vec3 t = normalize(along), e = normalize(to_eye), c0 = cross(t, e); float turned = length(c0);
	float x = dot(normalize(out_n), c0 / max(turned, 1e-3)), v = clamp(burn.x, 0.0, 1.0), k = burn.y, s = burn.z * 37.0;
	x = mix(sqrt(max(0.0, 1.0 - pow(dot(normalize(out_n), e), 2.0))), x, smoothstep(0.1, 0.45, turned));   // (seen end on: round)
	float n1 = ks_noise2(vec2(x * 1.6 + s + 20.0, v * 5.0 - now * 13.0 + 400.0)), n2 = ks_noise2(vec2(x * 3.6 - s + 90.0, v * 11.0 - now * 21.0 + 700.0));
	float n3 = ks_noise2(vec2(x * 11.0 + s * 3.0 + 50.0, v * 9.0 - now * 24.0 + 900.0));   // fine threads along the flow
	float wob = (n1 - 0.5) * 0.9 * v, w = mix(0.62, 1.0, smoothstep(0.0, 0.3, v)) * (1.0 - 0.45 * v);
	float body = 1.0 - abs(x + wob) / w - (n1 * 0.6 + n2 * 0.6 - 0.35) * (0.25 + 1.9 * v) - (n3 - 0.5) * 0.5 * v - max(0.0, v - 0.62) * 1.6;
	float edge = smoothstep(0.0, 0.14, body) * smoothstep(0.0, 0.25, k), line = exp(-pow((x + wob) / w * 3.4, 2.0)) * (1.0 - v);
	float heat = clamp(body * 0.8 + 0.34 * (1.0 - v) - 0.34 * v + (n3 - 0.5) * 0.5 + line * 0.3, 0.0, 1.0) * (0.55 + 0.45 * k);
	vec3 c = ramp(heat) * edge * 1.25; float a = edge * (0.45 + 0.4 * smoothstep(0.0, 0.4, heat));
	c += vec3(0.04, 0.3, 1.0) * exp(-x * x * 3.0) * (1.0 - abs(x)) * (1.0 - v) * (1.0 - v) * 0.35 * k;
	if (a + c.b < 0.004) discard;
	ALBEDO = c; ALPHA = a;
}
