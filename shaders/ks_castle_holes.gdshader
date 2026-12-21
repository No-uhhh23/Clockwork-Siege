// Clockwork Siege: the castle's copy of the vertex-PBR material (ks_vertex_pbr.gdshader) with V6.2's KS_HOLES (batch 37b): a
// breached wall sector is cut away (a little wider at the top, ragged edges; a gatehouse sector has its doorway smashed through).
// Walls.push() sets holes_a / holes_b (openness of sectors 0..3 / 4..7, +10 where a gatehouse stands) and hole_r (band inner,
// band outer, cut height or -1 = no holes). hole_o = the castle group's origin (world). Used by CastleView on the stage meshes.
shader_type spatial;
render_mode skip_vertex_transform;

uniform float emit_gain = 1.0;          // uEmit
uniform vec3 charge_col : source_color = vec3(1.0, 0.8, 0.3);
uniform float charge = 0.0;             // uCharge (possession / tower charge glow)
uniform float heat = 0.0;               // uHeat (hot barrels)
uniform bool use_instance_custom = false;
instance uniform vec4 ks_inst = vec4(0.0);   // same layout as INSTANCE_CUSTOM, for plain MeshInstance3D

varying float v_hide;
varying vec3 v_cp;
uniform vec4 holes_a = vec4(0.0);
uniform vec4 holes_b = vec4(0.0);
uniform vec3 hole_r = vec3(0.0, 0.0, -1.0);
uniform vec3 hole_o = vec3(0.0);

#include "res://shaders/ks_vertex_pbr.gdshaderinc"

void vertex() {
	vec4 I = use_instance_custom ? INSTANCE_CUSTOM : ks_inst;
	vec3 p = VERTEX, n = NORMAL;
	v_hide = ks_deform(I, p, n, CUSTOM0, CUSTOM1, UV2.y, TIME);
	v_cp = (MODEL_MATRIX * vec4(p, 1.0)).xyz - hole_o;
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	if (v_hide > 0.5) discard;
	float hr = length(v_cp.xz);
	if (hole_r.z > 0.0 && hr > hole_r.x && hr < hole_r.y + 1.8) {
		float ha = atan(v_cp.z, v_cp.x) / 0.78539816, hj = floor(ha + 0.5), hd = ha - hj, hi = mod(hj + 8.0, 8.0);
		float hv = dot(holes_a, vec4(equal(vec4(hi), vec4(0.0, 1.0, 2.0, 3.0)))) + dot(holes_b, vec4(equal(vec4(hi), vec4(4.0, 5.0, 6.0, 7.0))));
		float hg = step(5.0, hv), ho = hv - 10.0 * hg, htop = hole_r.z * mix(1.0, 0.78, hg);
		if (ho > 0.001 && v_cp.y < htop && hr < hole_r.y + 1.8 * hg) {
			float hy = clamp(v_cp.y / htop, 0.0, 1.0);
			float jag = 0.022 * sin(v_cp.y * 6.1 + hj * 3.1) + 0.016 * sin(v_cp.y * 15.0 + hr * 4.0);
			if (abs(hd) < ho * (mix(0.25 + 0.1 * hy, 0.13, hg) + jag)) discard;
		}
	}
	vec3 base = srgb_to_linear(COLOR.rgb);
	float e = UV.x >= 0.0 ? UV2.x : 0.0;
	ALBEDO = base * (1.0 - 0.6 * min(1.0, e));
	AO = COLOR.a;   // the hero's baked AO (capBakeAO; 1 on every other model)
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = clamp(UV.x, 0.04, 1.0);
	METALLIC = UV.y;
	EMISSION = base * e * emit_gain + charge_col * charge * (0.1 + min(e, 2.0) * 0.32) + vec3(1.0, 0.35, 0.08) * heat * smoothstep(0.0, 1.0, UV.y) * 0.6;
}
