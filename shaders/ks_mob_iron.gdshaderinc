// Clockwork Siege: battle-worn iron for foes, from one tiling texture (tools/models/detail_tex.py: RG = hammered normal, B = rust patches,
// A = grain) laid on from three sides in the model's own space, so it rides with the body. Used by ks_mob and fx/ks_frac.
uniform sampler2D detail_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_black;

// P = model-space position, on = model-space normal, met = how metallic, ms = menace; changes colour, roughness, metal; returns the bump (model space)
vec3 ks_iron(vec3 P, vec3 on, float ao, float met, float ms, inout vec3 c, inout float rough, inout float metal) {
	vec3 w = on * on; w *= w; w /= w.x + w.y + w.z;
	vec3 q = P * 0.85;
	vec4 tx = texture(detail_tex, q.zy), ty = texture(detail_tex, q.xz + 0.37), tz = texture(detail_tex, q.xy + 0.71);
	vec4 d = tx * w.x + ty * w.y + tz * w.z;
	// rust gathers where rain and grease sit (the baked hollows); open faces stay cleaner
	float rust = smoothstep(0.62, 0.9, d.z + (1.0 - ao) * 0.4) * mix(0.35, 1.0, ms) * met;
	c *= mix(0.82, 1.14, d.w * 0.6 + d.z * 0.4);
	c = mix(c, c * vec3(1.25, 0.66, 0.38) + vec3(0.05, 0.017, 0.004), rust * 0.75);
	rough = mix(rough + (d.w - 0.5) * 0.22, 0.85, rust * 0.8); metal *= 1.0 - rust * 0.7;
	c *= mix(mix(0.94, 0.7, ms), 1.0, smoothstep(-0.1, 0.8, P.y));
	return (vec3(0.0, tx.y - 0.5, tx.x - 0.5) * w.x + vec3(ty.x - 0.5, 0.0, ty.y - 0.5) * w.y + vec3(tz.xy - 0.5, 0.0) * w.z) * mix(0.25, 1.0, met) * 0.5;
}
