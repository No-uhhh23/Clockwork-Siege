// A cut gem: light bends in through the facet you look at, runs into the facets behind and comes back bright or dark, so it glitters as it
// turns. No reflection probe, no transparency: one opaque draw.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform vec3 tint = vec3(1.0, 0.0, 0.05);
uniform vec3 deep = vec3(0.1, 0.0, 0.02);
varying vec3 o_n;
varying vec3 o_v;
varying vec3 o_p;
varying mat3 o_m;
float h1(vec2 p) { ivec2 i = ivec2(floor(p)); uint h = uint(i.x) * 0x9e3779b1u ^ uint(i.y) * 0x85ebca77u; h = (h ^ (h >> 15u)) * 0x2c1b3c6du; h ^= h >> 13u; return float(h & 0xffffu) / 65535.0; }
float bounce(vec3 r) {   // which back facet the ray ends on
	vec2 c = vec2((atan(r.z, r.x) / 6.2831853 + 0.5) * 14.0, r.y * 5.0); float a = h1(c), b = h1(c * 1.7 + 9.0);
	return pow(a, 2.2) * 1.15 + step(0.87, b) * 1.5;
}
void vertex() { o_n = NORMAL; o_p = VERTEX; o_m = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); o_v = transpose(o_m) * (CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec3 n = normalize(o_n), v = normalize(o_v); float nv = clamp(dot(n, v), 0.0, 1.0), fr = 0.05 + 0.95 * pow(1.0 - nv, 5.0);
	vec3 off = o_p * 1.6;   // (the ray's end moves across a facet, so one facet holds several flashes)
	vec3 fire = vec3(bounce(normalize(refract(-v, n, 0.60) + off)), bounce(normalize(refract(-v, n, 0.585) + off)), bounce(normalize(refract(-v, n, 0.57) + off)));
	vec3 inside = mix(deep, tint, clamp(fire * 0.85 + 0.16, 0.0, 1.0)) + tint * max(fire - 1.0, 0.0) * 0.9 + vec3(0.9) * max(min(fire.r, min(fire.g, fire.b)) - 1.5, 0.0);
	vec3 r = o_m * reflect(-v, n); vec3 sky = mix(vec3(0.10, 0.12, 0.10), vec3(0.75, 0.88, 1.0), smoothstep(-0.15, 0.5, r.y)) + vec3(2.2) * smoothstep(0.93, 0.99, dot(r, normalize(vec3(0.45, 0.75, -0.35))));
	ALBEDO = inside * (1.0 - fr) + sky * (fr + 0.07);
}
