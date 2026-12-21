// Clockwork Siege: the V6.2 "vertex-PBR" material (MAT in the three.js original, game.js 6786-7400), ported.
// Every exported model (assets/models/**.glb) carries its whole look in vertex data, no textures:
//   COLOR  = albedo, sRGB-encoded            UV  = (roughness, metalness)       UV2 = (emissive strength, part index)
//   CUSTOM0 = spinC (pivot xyz, k)           CUSTOM1 = spinA (axis xyz, rate)   (only on meshes that move parts)
// Spin modes (k = spinC.w), exactly as V6.2:  plain: angle = k*dist + rate*time;  1000+amp: swings with distance;
//   2000+amp: sways with time;  3000+L*10+amp: writhes (tentacles);  4000+thigh+amp: leg with a knee;
//   5000+amp: arm swing while walking;  6000+amp: weapon-arm blow.  (rate: +100 = half-cycle phase)
// Per-instance data (MultiMesh INSTANCE_CUSTOM, or the instance uniforms below for single meshes):
//   x = distance walked, y = phase (+ walk weight * 64 packed as floor(y/512)), z = hidden-part bits (+ blow 0..1 in the fraction),
//   w = spine bend (rad per metre along +z).
shader_type spatial;
render_mode skip_vertex_transform;

uniform float emit_gain = 1.0;          // uEmit
uniform vec3 charge_col : source_color = vec3(1.0, 0.8, 0.3);
uniform float charge = 0.0;             // uCharge (possession / tower charge glow)
uniform float heat = 0.0;               // uHeat (hot barrels)
uniform bool use_instance_custom = false;
uniform bool hero = false;              // KS_HERO: the captain's own cel light (CapRig sets it)
instance uniform vec4 ks_inst = vec4(0.0);   // same layout as INSTANCE_CUSTOM, for plain MeshInstance3D
instance uniform float ks_fpv = 0.0;        // 1 = the captain's first-person rig (CapFPV): its depth squeezed in front of the world

#include "res://shaders/ks_vertex_pbr.gdshaderinc"

void vertex() {
	vec4 I = use_instance_custom ? INSTANCE_CUSTOM : ks_inst;
	vec3 p = VERTEX, n = NORMAL;
	float hide = ks_deform(I, p, n, CUSTOM0, CUSTOM1, UV2.y, TIME);
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	if (hide > 0.5) VERTEX = vec3(0.0, 0.0, 1.0);   // a hidden part folds into one point (no discard: the depth and shadow passes need no fragment work)
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	// POSITION must be written on every path: once a shader writes it anywhere, Godot skips its own projection for all vertices
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (ks_fpv > 0.5) POSITION.z = mix(POSITION.w, POSITION.z, 0.1);   // V6.2 drew the FPV rig in its own depth pass: squeezed into the nearest tenth (reversed Z)
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	vec3 base = srgb_to_linear(COLOR.rgb);
	if (hero) { float hl = dot(base, vec3(0.2126, 0.7152, 0.0722)); base = mix(vec3(hl), base, 0.8) * 0.9; }   // MAT.heroGrade: the muted palette eased back before it is lit
	float e = UV.x >= 0.0 ? UV2.x : 0.0;
	ALBEDO = base * (1.0 - 0.6 * min(1.0, e));
	AO = COLOR.a;   // the hero's baked AO (capBakeAO; 1 on every other model)
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = clamp(UV.x, 0.04, 1.0);
	METALLIC = UV.y;
	EMISSION = base * e * emit_gain + charge_col * charge * (0.1 + min(e, 2.0) * 0.32) + vec3(1.0, 0.35, 0.08) * heat * smoothstep(0.0, 1.0, UV.y) * 0.6;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(hero) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
