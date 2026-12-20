// FX instance rows. Every FX MultiMesh packs its own data into the 12 transform floats (always 32-bit, also in the
// Compatibility renderer, where colour and custom are half floats). Buffer row r of an instance = (f[4r], f[4r+1], f[4r+2], f[4r+3]).
vec4 fx_row(mat4 M, int r) { return vec4(M[0][r], M[1][r], M[2][r], M[3][r]); }
// V6.2 Billboards.update in closed form: v *= (1 - drag dt); vy -= grav dt; p += v dt  ->  linear drag k and gravity g
vec3 fx_pos(vec3 p0, vec3 v0, float g, float k, float t, out vec3 v) {
	if (k < 1e-3) { v = v0 - vec3(0.0, g * t, 0.0); return p0 + v0 * t - vec3(0.0, 0.5 * g * t * t, 0.0); }
	float e = exp(-k * t); vec3 a = v0 + vec3(0.0, g / k, 0.0);
	v = a * e - vec3(0.0, g / k, 0.0);
	return p0 + a * (1.0 - e) / k - vec3(0.0, g / k * t, 0.0);
}
mat3 fx_rot(vec3 a, float r) { float c = cos(r), s = sin(r), t = 1.0 - c; a = normalize(a);
	return mat3(vec3(t * a.x * a.x + c, t * a.x * a.y + s * a.z, t * a.x * a.z - s * a.y), vec3(t * a.x * a.y - s * a.z, t * a.y * a.y + c, t * a.y * a.z + s * a.x), vec3(t * a.x * a.z + s * a.y, t * a.y * a.z - s * a.x, t * a.z * a.z + c)); }
float fx_hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
