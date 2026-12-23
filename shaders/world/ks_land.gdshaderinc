// Clockwork Siege: what the land is made of. The ground and the meadow growing on it share these colours, so the grass melts into its field.
// land_tex (tools/world/ground_tex.py): r turf, g earth, b stones, a clouds. Colours are linear vectors (KsU.lin), set per region by World.LAND.
uniform sampler2D land_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D land_far : filter_linear_mipmap, repeat_enable;   // the same picture, read the cheap way: clouds, distance, relief
uniform vec3 land_lo = vec3(0.05, 0.14, 0.02);     // hollows and damp patches
uniform vec3 land_hi = vec3(0.2, 0.35, 0.06);      // sunny swells
uniform vec3 land_dry = vec3(0.45, 0.38, 0.1);     // dry drifts
uniform vec3 land_rock = vec3(0.25, 0.22, 0.19);   // what a steep slope lays bare
uniform float land_k = 0.72;                       // how much of the painted colour gives way
uniform float cloud_sh = 0.0;                      // how dark a cloud's shadow is

// clouds pass over the land: 1 in the sun .. 1 - cloud_sh under one (soft and wide: read once a corner)
float ks_cloud(vec2 p) { return 1.0 - cloud_sh * smoothstep(0.50, 0.66, textureLod(land_far, p * 0.0036 + vec2(TIME * 0.0038, TIME * 0.0017), 1.0).a); }

// the colour of the open land at p; painted = V6.2's colour of that spot (its lights and darks still count)
vec3 ks_land(vec3 painted, vec2 p) {
	float a = textureLod(land_far, p * 0.0071, 0.0).a, b = textureLod(land_far, p.yx * vec2(0.0213, -0.0213) + 0.37, 0.0).a;
	vec3 g = mix(land_lo, land_hi, smoothstep(0.22, 0.78, a * 0.6 + b * 0.4));
	g = mix(g, land_dry, smoothstep(0.56, 0.86, b * 0.65 + (1.0 - a) * 0.35) * 0.62);
	float l = dot(painted, vec3(0.3, 0.59, 0.11)), m = dot(mix(land_lo, land_hi, 0.5), vec3(0.3, 0.59, 0.11));
	return mix(painted, g * clamp(0.75 + 0.25 * l / max(m, 0.01), 0.7, 1.25), land_k);
}
