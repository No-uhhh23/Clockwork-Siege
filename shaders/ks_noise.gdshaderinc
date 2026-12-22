// Clockwork Siege: value noise that no graphics card can break into squares.
// V6.2's hash was fract(sin(dot(cell, k)) * 43758.5): it blows the last bit of a float up to a whole new value. Each cell works out its
// corners as "cell + 1", and the shader compiler is free to round that sum differently from the neighbour cell's own corner (Noah's
// RTX 3060 Ti under D3D12 does, the cloud's software renderer doesn't), so the corners stop agreeing and the ground shows hard-edged
// squares. Whole numbers have no rounding: neighbours always agree. Never go back to a sin hash for noise that blends between cells.

float ks_hash_end(uint h) { h = (h ^ (h >> 15u)) * 0x2c1b3c6du; h = (h ^ (h >> 13u)) * 0x297a2d39u; return float(h >> 8u) * (1.0 / 16777216.0); }
// 0..1 for a whole-numbered cell (k = which of several values for the same cell)
float ks_hash2(ivec2 c, uint k) { return ks_hash_end((uint(c.x) * 0x9e3779b1u) ^ (uint(c.y) * 0x85ebca77u) ^ (k * 0xc2b2ae3du)); }

float ks_noise2(vec2 p) {
	vec2 fl = floor(p), f = p - fl, u = f * f * (3.0 - 2.0 * f); ivec2 i = ivec2(fl);
	uint x0 = uint(i.x) * 0x9e3779b1u, x1 = x0 + 0x9e3779b1u, y0 = uint(i.y) * 0x85ebca77u, y1 = y0 + 0x85ebca77u;
	return mix(mix(ks_hash_end(x0 ^ y0), ks_hash_end(x1 ^ y0), u.x), mix(ks_hash_end(x0 ^ y1), ks_hash_end(x1 ^ y1), u.x), u.y);
}

float ks_noise3(vec3 p) {
	vec3 fl = floor(p), f = p - fl, u = f * f * (3.0 - 2.0 * f); ivec3 i = ivec3(fl);
	uint x0 = uint(i.x) * 0x9e3779b1u, x1 = x0 + 0x9e3779b1u, y0 = uint(i.y) * 0x85ebca77u, y1 = y0 + 0x85ebca77u;
	uint z0 = uint(i.z) * 0xc2b2ae3du, z1 = z0 + 0xc2b2ae3du;
	return mix(mix(mix(ks_hash_end(x0 ^ y0 ^ z0), ks_hash_end(x1 ^ y0 ^ z0), u.x), mix(ks_hash_end(x0 ^ y1 ^ z0), ks_hash_end(x1 ^ y1 ^ z0), u.x), u.y),
	           mix(mix(ks_hash_end(x0 ^ y0 ^ z1), ks_hash_end(x1 ^ y0 ^ z1), u.x), mix(ks_hash_end(x0 ^ y1 ^ z1), ks_hash_end(x1 ^ y1 ^ z1), u.x), u.y), u.z);
}
