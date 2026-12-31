// The body of ks_troop.gdshader and ks_troop_big.gdshader (what it is: see there).
uniform float emit_gain = 1.0;
uniform bool use_instance_custom = false;
uniform float detail = 1.0;                  // off on the lowest perf tiers
instance uniform vec4 ks_inst = vec4(0.0);   // same layout as INSTANCE_CUSTOM, for plain MeshInstance3D

varying vec3 v_obj;     // model-space position (the wear rides with the body)
varying vec3 v_ax;      // the model's x and y axes in view space
varying vec3 v_ay;

#include "res://shaders/ks_vertex_pbr.gdshaderinc"
#include "res://shaders/ks_mob_iron.gdshaderinc"

#ifdef KS_SEE_PAST
uniform vec4 clear_line = vec4(0.0);         // the eye's x and z, the captain's x and z (all 0: nothing to clear)
varying flat float v_gone;                   // 1: this body stands between the two
#endif

void vertex() {
#ifdef KS_SEE_PAST
	{
		vec2 e = clear_line.xy, to = clear_line.zw - e, b = MODEL_MATRIX[3].xz - e;
		float far = length(to), t = clamp(dot(b, to) / max(0.01, far * far), 0.0, 1.0);
		v_gone = far < 0.5 ? 0.0 : (1.0 - smoothstep(1.3, 2.1, distance(b, to * t))) * smoothstep(0.6, 1.4, far - t * far);
	}
#endif
	vec4 I = use_instance_custom ? INSTANCE_CUSTOM : ks_inst;
	v_obj = VERTEX;
	v_ax = normalize(MODELVIEW_MATRIX[0].xyz); v_ay = normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 p = VERTEX, n = NORMAL;
	float hide = ks_deform(I, p, n, CUSTOM0, CUSTOM1, UV2.y, TIME);
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	if (hide > 0.5) VERTEX = vec3(0.0, 0.0, 1.0);   // a hidden part folds into one point
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
#ifdef KS_SEE_PAST
	if (!IN_SHADOW_PASS && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < v_gone) discard;   // (his shadow stays)
#endif
	vec3 c = srgb_to_linear(COLOR.rgb);
	float glow = UV.x >= 0.0 ? UV2.x : 0.0, metal = UV.y, rough = UV.x, ao = COLOR.a;
	float lit = step(0.25, glow), met = smoothstep(0.3, 0.7, metal) * (1.0 - lit);
	if (detail > 0.0) {
		mat3 mv = mat3(v_ax, v_ay, cross(v_ax, v_ay));
		vec3 c0 = c; float r0 = rough, m0 = metal;
		vec3 bump = ks_iron(v_obj + vec3(0.0, 1.0, 0.0), NORMAL * mv, ao, met, 0.25, c, rough, metal);   // (raised a metre: no mud on the parts of a rig, whose origins are its joints)
		NORMAL = normalize(NORMAL + mv * bump * 0.6 * detail);
		c = mix(c0, c, detail * (1.0 - lit)); rough = mix(r0, rough, detail); metal = mix(m0, metal, detail);
	}
	c *= mix(vec3(0.4, 0.35, 0.36), vec3(1.0), ao);
	vec3 V = normalize(VIEW); { float nv = dot(NORMAL, V); if (nv < 0.08) NORMAL = normalize(NORMAL + V * (0.08 - nv)); }
	vec3 em = c * glow * emit_gain;
	if (detail > 0.0) { float r = 1.0 - clamp(dot(NORMAL, V), 0.0, 1.0); em += (vec3(0.5, 0.58, 0.72) * 0.05 + c * 0.12) * detail * r * r * r * ao * (1.0 - lit); }   // a soft sky rim: the body reads round
	{	// polished lacquer, iron and brass mirror the sky and the field
		vec3 R = (INV_VIEW_MATRIX * vec4(reflect(-V, NORMAL), 0.0)).xyz;
		em += ks_ambient(R) * mix(vec3(0.04), c, metal) * (0.45 + 1.5 * (1.0 - clamp(rough, 0.0, 1.0))) * ao * (0.75 + 0.75 * smoothstep(0.1, 0.7, R.y)) * (1.0 - lit);
	}
	ALBEDO = c * (1.0 - 0.6 * min(1.0, glow));
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	METALLIC = metal * 0.62;
	AO = mix(0.35, 1.0, ao);
	EMISSION = em;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }
