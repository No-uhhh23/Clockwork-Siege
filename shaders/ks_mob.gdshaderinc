// Clockwork Siege: the foes' material (V6.2 MAT 'mob' + KS_INST, game.js ~7130-7360), drawn by Enemies as one MultiMesh per kind.
// Same vertex animation as ks_vertex_pbr (shared include), plus V6.2's foe-only looks:
//   menace (realm 1 painted tin toys .. realm 12 soot-black iron with burning red eyes; bosses / warlords / brutes always 1),
//   battle-worn iron detail (hammered plate, rust, grime: ks_mob_iron), a mirror of the sky on polished metal, and the status RIMS:
//   a warm-white flash on every hit, charred while burning, a cool rim while slowed / stunned, a pulsing red rim while marked.
// INSTANCE_CUSTOM: x = distance walked, y = floor(phase * 64) + 1024 * fx bits, z = hide bits + tuck, w = spine bend.
// fx bits: 0-3 hit flash (/15), 4 burning, 5 slowed/stunned, 6-9 marked (/15), 10 full menace, 11 keeps its own glow colour.
uniform float emit_gain = 1.0;
global uniform vec3 ks_storm;                         // bad weather's light on wet iron (KsDaylight, from KsWeather): 0 = fair
uniform float menace : hint_range(0.0, 1.0) = 0.5;   // MAT.menace (Enemies.set_menace)
uniform float gold = 0.0;                             // 1: gilded (the golden ram)
uniform float detail = 1.0;                           // uDetail (off on the lowest perf tiers)

uniform bool own_glow = false;                        // fx bit 11 for meshes without instance data (a boss's turning parts)

varying vec4 v_fx;      // hit, burn, slow, mark
varying vec2 v_flag;    // full menace, own glow
varying vec3 v_obj;     // model-space position (the detail rides with the body)

#include "res://shaders/ks_vertex_pbr.gdshaderinc"

#include "res://shaders/ks_mob_iron.gdshaderinc"
varying vec3 v_ax;      // the model's x and y axes in view space (z = their cross product): turns the detail's bumps with the body
varying vec3 v_ay;
#ifdef KS_SEE_PAST
#include "res://shaders/ks_see_past.gdshaderinc"
varying flat float v_room;   // clear_at.w over 1 (his rescue, KsSeePast._part_horde): foes who stand on the spot are gone altogether, shadow and all
#endif

void vertex() {
#ifdef KS_SEE_PAST
	v_cap = (VIEW_MATRIX * vec4(clear_at.xyz, 1.0)).xyz;
	v_room = clamp(clear_at.w - 1.0, 0.0, 1.0) * (1.0 - smoothstep(3.0, 4.6, distance(MODEL_MATRIX[3].xz, clear_at.xz)));
#endif
	vec4 I = INSTANCE_CUSTOM;
	float code = floor(I.y / 1024.0);
	float phase = (I.y - code * 1024.0) / 64.0;
	float b0 = mod(code, 16.0), b4 = mod(floor(code / 16.0), 2.0), b5 = mod(floor(code / 32.0), 2.0);
	float b6 = mod(floor(code / 64.0), 16.0), b10 = mod(floor(code / 1024.0), 2.0), b11 = mod(floor(code / 2048.0), 2.0);
	v_fx = vec4(b0 / 15.0, b4, b5, b6 / 15.0);
	v_flag = vec2(b10, own_glow ? 1.0 : b11);
	v_obj = VERTEX;
	v_ax = normalize(MODELVIEW_MATRIX[0].xyz); v_ay = normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 p = VERTEX, n = NORMAL;
	float hide = ks_deform(vec4(I.x, phase, I.z, I.w), p, n, CUSTOM0, CUSTOM1, UV2.y, TIME);
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	if (hide > 0.5) VERTEX = vec3(0.0, 0.0, 1.0);   // a hidden part folds into one point (no discard: the depth and shadow passes need no fragment work)
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
#ifdef KS_SEE_PAST
	if (clear_at.w > 0.0 && ks_dither(FRAGCOORD.xy) < max(v_room, IN_SHADOW_PASS ? 0.0 : ks_see_past(VERTEX, 0.7, 0.65))) discard;
#endif
	vec3 c = srgb_to_linear(COLOR.rgb);
	float glow = UV.x >= 0.0 ? UV2.x : 0.0, metal = UV.y, rough = UV.x, ao = COLOR.a;   // ao: baked by tools/models/kit.js
	float men = max(menace, v_flag.x), ms = smoothstep(0.0, 1.0, men);
	vec3 P = v_obj;
	float met = smoothstep(0.3, 0.7, metal) * (1.0 - step(0.25, glow));
	vec3 c_far = c * mix(0.72, 1.0, smoothstep(-0.1, 0.9, P.y));
	if (detail > 0.0) {
		mat3 mv = mat3(v_ax, v_ay, cross(v_ax, v_ay)); float r0 = rough, m0 = metal;
		NORMAL = normalize(NORMAL + mv * ks_iron(P, NORMAL * mv, ao, met, ms, c, rough, metal) * detail);
		c = mix(c_far, c, detail); rough = mix(r0, rough, detail); metal = mix(m0, metal, detail);
	} else c = c_far;
	c *= mix(vec3(0.42, 0.36, 0.34), vec3(1.0), ao);
	{	// the paint: menace 0 = bright painted tin toys, 1 = soot-black iron with a dried-blood cast (glowing parts keep their colour)
		float gl = step(0.25, glow), lm = dot(c, vec3(0.2126, 0.7152, 0.0722));
		vec3 toy = mix(vec3(lm), c, 1.35) * 1.4 + 0.02, grim = mix(vec3(lm), c, 0.55) * vec3(0.5, 0.43, 0.41);
		c = mix(c, mix(toy, grim, ms), 1.0 - gl);
	}
	if (gold > 0.0 && glow < 0.25) {	// gilded all over; the old paint only shades it
		float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
		c = mix(c, mix(vec3(0.16, 0.05, 0.0), vec3(0.74, 0.34, 0.03), smoothstep(0.0, 0.3, l) * (0.25 + 0.75 * ao * ao)), gold); metal = mix(metal, 0.8, gold); rough = mix(rough, 0.2, gold);
	}
	// rounded shapes: a smoothed normal may lean past the silhouette, where the highlight maths blows up; tip it back to the eye
	vec3 V = normalize(VIEW); { float nv = dot(NORMAL, V); if (nv < 0.08) NORMAL = normalize(NORMAL + V * (0.08 - nv)); }
	float lmE = max(0.15, dot(c, vec3(0.3, 0.5, 0.2)));
	vec3 calm = mix(c, vec3(1.0, 0.42, 0.07) * lmE * 1.7, 0.85) * 0.5;   // lamplight: amber, so eyes and furnaces read as fire
	vec3 rage = mix(c, vec3(1.0, 0.08, 0.02) * lmE * 2.6, 0.7 * (1.0 - v_flag.y)) * (1.4 + 0.4 * sin(TIME * 5.0 + P.x * 1.7 + P.z * 1.3));
	vec3 em = mix(calm, rage, men * men) * glow * emit_gain;
	// status rims (a thin rim of light on the silhouette, no body tint)
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), r3 = rim * rim * rim;
	em += vec3(1.0, 0.86, 0.66) * v_fx.x * (0.05 + r3 * 1.3);
	em += vec3(1.0, 0.8, 0.42) * gold * r3 * 1.1;   // a bright edge parts it from golden grass
	c *= 1.0 - 0.35 * v_fx.y;
	em += vec3(0.35, 0.65, 1.0) * v_fx.z * r3 * 0.6;
	em += vec3(1.0, 0.15, 0.25) * v_fx.w * r3 * (0.6 + 0.2 * sin(TIME * 4.0));
	em += vec3(0.5, 0.05, 0.015) * r3 * 0.3 * smoothstep(0.6, 1.0, men);
	em += detail * (vec3(0.5, 0.58, 0.72) * 0.05 + c * 0.09) * r3 * ao * (1.0 - step(0.25, glow));   // a soft sky rim: the body reads round
	em += ks_storm * (r3 * 1.6 + 0.09 * smoothstep(0.3, 1.0, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y)) * (1.0 - step(0.25, glow));   // wet, in a storm: a cold edge and shine from above part them from the dark land
	{	// polished iron and brass mirror the sky and the field (V6.2's env map, from the look's own ambient globals)
		vec3 R = (INV_VIEW_MATRIX * vec4(reflect(-V, NORMAL), 0.0)).xyz;
		float gl = 1.0 - clamp(rough, 0.0, 1.0);
		em += ks_ambient(R) * mix(vec3(0.03), c, metal) * (0.45 + 1.5 * gl) * ao * (0.75 + 0.75 * smoothstep(0.1, 0.7, R.y));
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	METALLIC = metal * 0.62;   // a little body colour stays in the shade: pure metal goes black without a mirror of the world
	AO = mix(0.35, 1.0, ao);
	EMISSION = em;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
