// The blue fire of the Great Warhammer's four exhausts (scripts/captain/ham_jets.gd). Each jet has a hull; the eye's ray is followed through the gas inside it, so
// the flame is round from every side and as sharp as the screen: a white-hot core with the standing knots of a rocket's exhaust, a clear cyan cone round it,
// and a skin of deep blue that tears at its end.   UV = the jet's axis on the hammer, UV2 = (its seed, 0 at the nozzle .. 1 at the tip)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/ks_noise.gdshaderinc"
uniform float now = 0.0;   // s, the game's own clock: it stands still in a hit pause
uniform float power = 0.0;
uniform float kick = 0.0;
uniform float len = 0.6;
uniform vec2 lean = vec2(0.0);
const float NZ = -0.32, RAD = 0.115, MOUTH = 0.05;
const int STEPS = 18;
varying vec3 at;
varying vec3 eye;

void vertex() {
	float u = UV2.y;
	VERTEX.z = NZ - u * len; VERTEX.xy += lean * u;   // (a straight hull round a slightly bent jet: it bends by lean * u * u)
	VERTEX.xy += normalize(VERTEX.xy - UV - lean * u + vec2(1e-6)) * length(lean) * 0.25;
	at = VERTEX - vec3(UV, NZ); eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - vec3(UV, NZ);
}

void fragment() {
	vec3 d = normalize(at - eye), o = at; float s = UV2.x * 91.0;
	// how far the ray runs inside the hull: a cylinder leaning with the jet
	vec2 sl = lean / len; vec2 dv = d.xy + sl * d.z, ov = o.xy + sl * o.z; float rr = RAD + length(lean) * 0.25;
	float A = max(dot(dv, dv), 1e-5), B = dot(ov, dv), C = dot(ov, ov) - rr * rr, D = sqrt(max(B * B - A * C, 0.0));
	float t1 = (-B + D) / A, t0 = max(0.0, (-B - D) / A);
	float ze = d.z > 0.0 ? -o.z / max(d.z, 1e-5) : (-len - o.z) / min(d.z, -1e-5);
	t1 = min(t1, ze); if (t1 <= t0) discard;
	float h = (t1 - t0) / float(STEPS), flick = 0.94 + 0.06 * sin(now * 131.0 + s);
	vec3 light = vec3(0.0); float cover = 0.0;
	for (int i = 0; i < STEPS; i++) {
		vec3 p = o + d * (t0 + (float(i) + 0.5) * h); float u = clamp(-p.z / (len * flick), 0.0, 1.0);
		p.xy -= lean * u * u; float r = length(p.xy);
		float n = ks_noise3(vec3(p.xy * 34.0 + s, -p.z * 11.0 - now * 31.0 + 2000.0)), m = ks_noise3(vec3(p.xy * 75.0 - s + 50.0, -p.z * 20.0 - now * 47.0 + 3000.0));
		float tear = (n - 0.5) * 0.9 + (m - 0.5) * 0.5;
		// the skin: swells out of the mouth, narrows to a torn point
		float w = MOUTH * (0.92 + 1.0 * smoothstep(0.0, 0.22, u)) * pow(max(1.0 - u, 0.0), 0.62) * (1.0 + tear * (0.25 + 1.5 * u));
		float q = r / max(w, 1e-4), skin = smoothstep(1.0, 0.72, q) * (0.35 + 0.65 * smoothstep(0.35, 0.95, q)) * (1.0 - 0.75 * u);
		// the clear cone inside it
		float wc = MOUTH * 0.95 * pow(max(1.0 - u * 1.25, 0.0), 0.8) * (1.0 + tear * 0.5 * u), cone = smoothstep(1.0, 0.55, r / max(wc, 1e-4)) * step(u, 0.8);
		// the knots: pinched, blinding, a little closer together each time
		float ph = pow(u, 0.9) * 4.6 - 0.15, kn = pow(0.5 + 0.5 * cos(ph * 6.2832), 2.0);
		float wk = MOUTH * (0.2 + 0.46 * kn) * max(1.0 - u * 1.12, 0.0), core = smoothstep(1.0, 0.25, r / max(wk, 1e-4)) * (0.35 + 1.1 * kn);
		light += (vec3(0.03, 0.2, 1.35) * skin * (0.75 + 0.9 * n) * 15.0 + vec3(0.08, 0.72, 2.2) * cone * 20.0 * (1.0 - 0.6 * u) + vec3(1.5, 2.1, 2.7) * core * 62.0) * h * (1.0 - cover * 0.5);
		cover += (skin * 9.0 + cone * 14.0 + core * 30.0) * h * (1.0 - cover);
	}
	float k = smoothstep(0.0, 0.25, power) * (0.55 + 0.45 * power) * (1.0 + 0.7 * kick);
	light *= k; cover = clamp(cover, 0.0, 1.0) * 0.8 * min(k, 1.0);
	if (cover + light.b < 0.004) discard;
	ALBEDO = light; ALPHA = cover;
}
