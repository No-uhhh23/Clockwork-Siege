// Clockwork Siege: the foes' material (V6.2 MAT 'mob' + KS_INST, game.js ~7130-7360), drawn by Enemies as one MultiMesh per kind.
// Same vertex animation as ks_vertex_pbr (shared include), plus V6.2's foe-only looks:
//   menace (realm 1 painted tin toys .. realm 12 soot-black iron with burning red eyes; bosses / warlords / brutes always 1),
//   battle-worn iron detail (plate seams, rivets, rust, grime, oil runs), worn bright edges, and the status RIMS:
//   a warm-white flash on every hit, charred while burning, a cool rim while slowed / stunned, a pulsing red rim while marked.
// INSTANCE_CUSTOM: x = distance walked, y = floor(phase * 64) + 1024 * fx bits, z = hide bits + tuck, w = spine bend.
// fx bits: 0-3 hit flash (/15), 4 burning, 5 slowed/stunned, 6-9 marked (/15), 10 full menace, 11 keeps its own glow colour.
shader_type spatial;
render_mode skip_vertex_transform;

uniform float emit_gain = 1.0;
uniform float menace : hint_range(0.0, 1.0) = 0.5;   // MAT.menace (Enemies.set_menace)
uniform bool detail = true;                           // uDetail (off on the lowest perf tiers)

varying vec4 v_fx;      // hit, burn, slow, mark
varying vec2 v_flag;    // full menace, own glow
varying vec3 v_obj;     // model-space position (the detail rides with the body)

#include "res://shaders/ks_vertex_pbr.gdshaderinc"

float mH(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float mN(vec3 p) {
	vec3 i = floor(p), f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(mH(i), mH(i + vec3(1.0, 0.0, 0.0)), u.x), mix(mH(i + vec3(0.0, 1.0, 0.0)), mH(i + vec3(1.0, 1.0, 0.0)), u.x), u.y),
	           mix(mix(mH(i + vec3(0.0, 0.0, 1.0)), mH(i + vec3(1.0, 0.0, 1.0)), u.x), mix(mH(i + vec3(0.0, 1.0, 1.0)), mH(i + vec3(1.0, 1.0, 1.0)), u.x), u.y), u.z);
}
float mF(vec3 p) { return mN(p) * 0.5 + mN(p * 2.03 + 7.1) * 0.3 + mN(p * 4.1 - 3.3) * 0.2; }

void vertex() {
	vec4 I = INSTANCE_CUSTOM;
	float code = floor(I.y / 1024.0);
	float phase = (I.y - code * 1024.0) / 64.0;
	float b0 = mod(code, 16.0), b4 = mod(floor(code / 16.0), 2.0), b5 = mod(floor(code / 32.0), 2.0);
	float b6 = mod(floor(code / 64.0), 16.0), b10 = mod(floor(code / 1024.0), 2.0), b11 = mod(floor(code / 2048.0), 2.0);
	v_fx = vec4(b0 / 15.0, b4, b5, b6 / 15.0);
	v_flag = vec2(b10, b11);
	v_obj = VERTEX;
	vec3 p = VERTEX, n = NORMAL;
	float hide = ks_deform(vec4(I.x, phase, I.z, I.w), p, n, CUSTOM0, CUSTOM1, UV2.y, TIME);
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	if (hide > 0.5) VERTEX = vec3(0.0, 0.0, 1.0);   // a hidden part folds into one point (no discard: the depth and shadow passes need no fragment work)
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	vec3 c = srgb_to_linear(COLOR.rgb);
	float glow = UV.x >= 0.0 ? UV2.x : 0.0, metal = UV.y;
	float men = max(menace, v_flag.x), ms = smoothstep(0.0, 1.0, men);
	vec3 P = v_obj;
	if (!detail) c *= 0.92 * mix(0.62, 1.0, smoothstep(-0.1, 0.9, P.y));
	else {
		vec3 q = P * 2.6, fq = abs(fract(q) - 0.5);
		float met = smoothstep(0.3, 0.7, metal) * (1.0 - step(0.25, glow));
		float seam = smoothstep(0.462, 0.492, max(max(fq.x, fq.y), fq.z));
		float riv = smoothstep(0.15, 0.07, length(fract(q * 2.0) - 0.5)) * smoothstep(0.4, 0.47, max(max(fq.x, fq.y), fq.z));
		// the noise is the dear part of this shader: each layer is worked out only where it shows (same picture)
		float gr = mF(P * 1.2 + 4.0);
		vec3 k = c * mix(0.94 + 0.12 * gr, 0.74 + 0.4 * gr, ms);
		if (met > 0.0) {
			float rust = smoothstep(0.5, 0.78, mF(P * 2.1 + 1.3)) * mix(0.2, 1.0, ms);
			k = mix(k, k * vec3(1.35, 0.72, 0.42) + vec3(0.06, 0.02, 0.004), rust * met * 0.7);
		}
		k *= 1.0 - seam * 0.6 * met;
		k = mix(k, k * 1.7 + vec3(0.035, 0.03, 0.025), riv * met);
		if (ms > 0.0) k *= 1.0 - 0.3 * smoothstep(0.58, 0.86, mN(vec3(P.x * 10.0, P.y * 0.9, P.z * 10.0))) * ms;
		k *= mix(mix(0.9, 0.58, ms), 1.0, smoothstep(-0.1, 0.9, P.y));
		c = k;
	}
	{	// the paint: menace 0 = bright painted tin toys, 1 = soot-black iron with a dried-blood cast (glowing parts keep their colour)
		float gl = step(0.25, glow), lm = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 toy = mix(vec3(lm), c, 1.35) * 1.4 + 0.02, grim = mix(vec3(lm), c, 0.55) * vec3(0.5, 0.43, 0.41);
		c = mix(c, mix(toy, grim, ms), 1.0 - gl);
	}
	float lmE = max(0.15, dot(c, vec3(0.3, 0.5, 0.2)));
	vec3 calm = mix(c, vec3(1.0, 0.82, 0.5) * lmE * 1.5, 0.85) * 0.5;
	vec3 rage = mix(c, vec3(1.0, 0.08, 0.02) * lmE * 2.6, 0.7 * (1.0 - v_flag.y)) * (1.4 + 0.4 * sin(TIME * 5.0 + P.x * 1.7 + P.z * 1.3));
	vec3 em = mix(calm, rage, men * men) * glow * emit_gain;
	// status rims (a thin rim of light on the silhouette, no body tint)
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), r3 = rim * rim * rim;
	em += vec3(1.0, 0.86, 0.66) * v_fx.x * (0.05 + r3 * 1.3);
	c *= 1.0 - 0.35 * v_fx.y;
	em += vec3(0.35, 0.65, 1.0) * v_fx.z * r3 * 0.6;
	em += vec3(1.0, 0.15, 0.25) * v_fx.w * r3 * (0.6 + 0.2 * sin(TIME * 4.0));
	em += vec3(0.5, 0.05, 0.015) * r3 * 0.3 * smoothstep(0.6, 1.0, men);
	if (detail) {	// worn bright edges and a soft sky rim, so a body reads round against the field
		float edge = clamp(length(fwidth(normalize(NORMAL))) * 2.4 - 0.2, 0.0, 1.0) * (1.0 - step(0.25, glow));
		em += (c * 0.55 + vec3(0.05, 0.045, 0.04)) * edge * (0.25 + 0.35 * metal);
		em += (vec3(0.5, 0.58, 0.72) * 0.05 + c * 0.09) * r3 * (1.0 - step(0.25, glow));
	}
	ALBEDO = c;
	ROUGHNESS = clamp(UV.x, 0.04, 1.0);
	METALLIC = metal;
	EMISSION = em;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
