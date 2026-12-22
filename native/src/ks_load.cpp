#include "ks_load.h"
#include "ks_world.h"
#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/color.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <algorithm>
#include <cmath>
#include <limits>
#include <vector>

using namespace godot;

namespace {

// ------------------------------------------------------------------------------------------------ KsMath (ks_math.gd)

struct Mulberry {
	uint32_t st;
	explicit Mulberry(int64_t seed) : st(uint32_t(seed)) {}
	double next() {
		st += 0x6d2b79f5u;
		uint32_t t = st;
		t = (t ^ (t >> 15)) * (t | 1u);
		t ^= t + (t ^ (t >> 7)) * (t | 61u);
		return double(t ^ (t >> 14)) / 4294967296.0;
	}
};

struct Noise2 {
	int perm[512];
	float val[256];
	explicit Noise2(int64_t seed) {
		Mulberry r(seed);
		for (int i = 0; i < 256; i++) { perm[i] = i; val[i] = float(r.next()); }
		for (int i = 255; i > 0; i--) { int j = int(r.next() * (i + 1)); std::swap(perm[i], perm[j]); }
		for (int i = 0; i < 256; i++) perm[256 + i] = perm[i];
	}
	double h(int64_t x, int64_t y) const { return val[perm[(perm[x & 255] + y) & 255]]; }
	static double lerp(double a, double b, double t) { return a + (b - a) * t; }
	double at(double x, double y) const {
		int64_t xi = int64_t(std::floor(x)), yi = int64_t(std::floor(y));
		double xf = x - xi, yf = y - yi;
		double u = xf * xf * (3.0 - 2.0 * xf), v = yf * yf * (3.0 - 2.0 * yf);
		double a = h(xi, yi), b = h(xi + 1, yi), c = h(xi, yi + 1), d = h(xi + 1, yi + 1);
		return lerp(lerp(a, b, u), lerp(c, d, u), v);
	}
	double fbm(double x, double y, int oct) const {
		double s = 0.0, amp = 0.5, f = 1.0, norm = 0.0;
		for (int i = 0; i < oct; i++) {
			s += at(x * f + i * 17.3, y * f - i * 9.1) * amp;
			norm += amp; amp *= 0.5; f *= 2.03;
		}
		return s / norm;
	}
};

double sstep(double a, double b, double v) {
	double t = KsWorld::clampd((v - a) / (b - a), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}

// ------------------------------------------------------------------------------------------------ rivers and lakes (world.gd)

struct Water {
	struct River { double nx, nz, d, a1, f1, p1, a2, f2, p2, w; };
	struct Lake { double x, z, r; };
	std::vector<River> rv;
	std::vector<Lake> lk;
	explicit Water(Object *world) {
		Array rs = world->get("rivers"), ls = world->get("lakes");
		for (int i = 0; i < rs.size(); i++) {
			Dictionary r = rs[i]; Array n = r["n"];
			rv.push_back({ double(n[0]), double(n[1]), double(r["d"]), double(r["a1"]), double(r["f1"]), double(r["p1"]), double(r["a2"]), double(r["f2"]), double(r["p2"]), double(r["w"]) });
		}
		for (int i = 0; i < ls.size(); i++) { Array l = ls[i]; lk.push_back({ double(l[0]), double(l[1]), double(l[2]) }); }
	}
	static double river_dist(const River &r, double x, double z) {
		double t = -r.nz * x + r.nx * z;
		double off = r.d + r.a1 * std::sin(r.f1 * t + r.p1) + r.a2 * std::sin(r.f2 * t + r.p2);
		return std::abs(r.nx * x + r.nz * z - off);
	}
	static double lake_dist(const Lake &l, double x, double z) {
		double dx = x - l.x, dz = z - l.z, a = std::atan2(dz, dx);
		return std::sqrt(dx * dx + dz * dz) - l.r * (1.0 + 0.1 * std::sin(a * 3.0 + l.x) + 0.06 * std::sin(a * 5.0 - l.z));
	}
	bool wet(double x, double z, double river_m, double lake_m) const {
		for (const River &r : rv) if (river_dist(r, x, z) < r.w + river_m) return true;
		for (const Lake &l : lk) if (lake_dist(l, x, z) < lake_m) return true;
		return false;
	}
};

// Vector2(dx, dz).length() as GDScript has it: single precision
double len2(double dx, double dz) { return Vector2(real_t(dx), real_t(dz)).length(); }

// ------------------------------------------------------------------------------------------------ KsLook._grade (look.gd)

double aces(double x) { return KsWorld::clampd((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0); }
double srgb(double c) {
	c = KsWorld::clampd(c, 0.0, 1.0);
	return c < 0.0031308 ? c * 12.92 : 1.055 * std::pow(c, 1.0 / 2.4) - 0.055;
}
double toe(double v) { const double t = 0.03; return v > t ? v : t * std::exp((v - t) / t); }   // KsLook._toe
uint8_t to8(double c) { return uint8_t(Math::clamp(Math::round(float(c) * 255.0f), 0.0f, 255.0f)); }

} // namespace

Array KsLoad::lut(const PackedFloat32Array &lin, double sat, double con, const Vector3 &tint, const Vector3 &lift) {
	const int N = lin.size();
	const Vector3 lum(0.2126f, 0.7152f, 0.0722f), half(0.5f, 0.5f, 0.5f);
	std::vector<real_t> tone(N);
	for (int i = 0; i < N; i++) tone[i] = real_t(aces(lin[i]));
	Array out;
	for (int b = 0; b < N; b++) {
		PackedByteArray data; data.resize(N * N * 4);
		uint8_t *w = data.ptrw();
		for (int g = 0; g < N; g++) {
			for (int r = 0; r < N; r++) {
				Vector3 col(tone[r], tone[g], tone[b]);
				double l = col.dot(lum);
				col = Vector3(l, l, l).lerp(col, sat);
				double mx = std::max(col.x, std::max(col.y, col.z)), mn = std::min(col.x, std::min(col.y, col.z));
				double vib = KsWorld::clampd(1.0 - (mx - mn) * 2.2, 0.0, 1.0);
				double l2 = col.dot(lum);
				col = Vector3(l2, l2, l2).lerp(col, 1.0 + 0.22 * vib);
				col += Vector3(-0.006, 0.002, 0.022) * real_t(1.0 - Math::smoothstep(0.0, 0.35, l2)) + Vector3(0.018, 0.010, -0.012) * real_t(Math::smoothstep(0.35, 0.9, l2));
				col = (col - half) * real_t(con) + half;
				col = Vector3(toe(col.x), toe(col.y), toe(col.z));
				col = col * tint + lift;
				*w++ = to8(srgb(col.x)); *w++ = to8(srgb(col.y)); *w++ = to8(srgb(col.z)); *w++ = 255;
			}
		}
		out.append(data);
	}
	return out;
}

// ------------------------------------------------------------------------------------------------ the ground

Array KsLoad::grid(const PackedFloat32Array &H, const PackedByteArray &C, int n, double x0, double S, double ein, double far_r, double rough) {
	const float *h = H.ptr();
	const uint8_t *c = C.ptr();
	auto at = [&](int i, int j) -> double { return h[std::clamp(j, 0, n - 1) * n + std::clamp(i, 0, n - 1)]; };
	std::vector<int> vid(n * n, -1), order;
	PackedInt32Array I; I.resize((n - 1) * (n - 1) * 6);
	int32_t *ix = I.ptrw(); int ni = 0;
	for (int j = 0; j < n - 1; j++) {
		for (int i = 0; i < n - 1; i++) {
			double x = x0 + i * S, z = x0 + j * S;
			if (ein > 0.0 && x >= -ein + S && x + S <= ein - S && z >= -ein + S && z + S <= ein - S) continue;
			if (far_r > 0.0 && len2(x + S / 2, z + S / 2) > far_r) continue;
			const int q[4] = { j * n + i, j * n + i + 1, (j + 1) * n + i, (j + 1) * n + i + 1 };
			if (h[q[0]] < -1e8 || h[q[1]] < -1e8 || h[q[2]] < -1e8 || h[q[3]] < -1e8) continue;
			int id[4];
			for (int k = 0; k < 4; k++) {
				if (vid[q[k]] < 0) { vid[q[k]] = int(order.size()); order.push_back(q[k]); }
				id[k] = vid[q[k]];
			}
			const int t[6] = { id[0], id[1], id[3], id[0], id[3], id[2] };
			for (int k = 0; k < 6; k++) ix[ni++] = t[k];
		}
	}
	I.resize(ni);
	const int m = int(order.size());
	PackedVector3Array P, N; PackedColorArray col; PackedVector2Array uv, uv2;
	P.resize(m); N.resize(m); col.resize(m); uv.resize(m); uv2.resize(m);
	Vector3 *p = P.ptrw(), *nn = N.ptrw(); Color *co = col.ptrw(); Vector2 *u = uv.ptrw(), *u2 = uv2.ptrw();
	for (int v = 0; v < m; v++) {
		int k = order[v], ii = k % n, jj = k / n;
		p[v] = Vector3(x0 + ii * S, h[k], x0 + jj * S);
		nn[v] = Vector3(at(ii - 1, jj) - at(ii + 1, jj), 2.0 * S, at(ii, jj - 1) - at(ii, jj + 1)).normalized();
		co[v] = Color(c[k * 4] / 255.0, c[k * 4 + 1] / 255.0, c[k * 4 + 2] / 255.0, 1.0);
		u[v] = Vector2(rough, 0.0);
		u2[v] = Vector2(c[k * 4 + 3] / 255.0, -1.0);
	}
	Array a; a.resize(Mesh::ARRAY_MAX);
	a[Mesh::ARRAY_VERTEX] = P; a[Mesh::ARRAY_NORMAL] = N; a[Mesh::ARRAY_COLOR] = col;
	a[Mesh::ARRAY_TEX_UV] = uv; a[Mesh::ARRAY_TEX_UV2] = uv2; a[Mesh::ARRAY_INDEX] = I;
	return a;
}

PackedFloat32Array KsLoad::grid_ny(const PackedFloat32Array &H, int n, double S) {
	const float *h = H.ptr();
	auto at = [&](int i, int j) -> double { return h[std::clamp(j, 0, n - 1) * n + std::clamp(i, 0, n - 1)]; };
	PackedFloat32Array out; out.resize(n * n);
	float *w = out.ptrw();
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			Vector3 v(at(i - 1, j) - at(i + 1, j), 2.0 * S, at(i, j - 1) - at(i, j + 1));
			w[j * n + i] = float(double(v.y) / double(v.length()));
		}
	}
	return out;
}

// ------------------------------------------------------------------------------------------------ the navigation grid

Array KsLoad::nav(Object *world, const Dictionary &map, double r_lim, double wall, int64_t map_seed) {
	const int N = 161, NN = N * N;
	const double X0 = -80.0, Z0 = -80.0, R2 = std::sqrt(2.0);
	KsWorld W; W.load(world);
	Water wa(world);
	struct Disc { double x, z, r; };
	std::vector<Disc> solid;
	auto discs = [&](const char *key, double add, bool own_r) {
		Array l = map.get(key, Array());
		for (int i = 0; i < l.size(); i++) { Array g = l[i]; solid.push_back({ double(g[0]), double(g[1]), (own_r ? double(g[2]) : 0.0) + add }); }
	};
	discs("groves", 0.4, true); discs("rocks", 0.5, true); discs("plots", 3.7, false);

	PackedByteArray Bp; Bp.resize(NN); uint8_t *B = Bp.ptrw();
	for (int j = 0; j < N; j++) {
		for (int i = 0; i < N; i++) {
			double x = X0 + i, z = Z0 + j;
			uint8_t &b = B[j * N + i];
			b = 0;
			if (std::sqrt(x * x + z * z) > r_lim) { b = 1; continue; }
			bool deck = false;
			for (const KsWorld::Br &r : W.br) {   // World.on_bridge
				double dx = x - r.x, dz = z - r.z;
				if (std::abs(dx * r.ax + dz * r.az) <= r.half + 0.6 && std::abs(-dx * r.az + dz * r.ax) <= r.hw + 0.6) { deck = true; break; }
			}
			if (deck) continue;
			if (wa.wet(x, z, 1.3, 1.2)) { b = 1; continue; }
			for (const Disc &d : solid) if (len2(x - d.x, z - d.z) < d.r) { b = 1; break; }
		}
	}

	PackedFloat32Array Cp; Cp.resize(NN); float *C = Cp.ptrw();
	for (int k = 0; k < NN; k++) C[k] = B[k] ? 0.0f : 1e6f;
	for (int j = 0; j < N; j++) {
		for (int i = 0; i < N; i++) {
			int k = j * N + i; double v = C[k];
			if (i > 0) v = std::min(v, C[k - 1] + 1.0);
			if (j > 0) {
				v = std::min(v, C[k - N] + 1.0);
				if (i > 0) v = std::min(v, C[k - N - 1] + R2);
				if (i < N - 1) v = std::min(v, C[k - N + 1] + R2);
			}
			C[k] = float(v);
		}
	}
	for (int j = N - 1; j >= 0; j--) {
		for (int i = N - 1; i >= 0; i--) {
			int k = j * N + i; double v = C[k];
			if (i < N - 1) v = std::min(v, C[k + 1] + 1.0);
			if (j < N - 1) {
				v = std::min(v, C[k + N] + 1.0);
				if (i < N - 1) v = std::min(v, C[k + N + 1] + R2);
				if (i > 0) v = std::min(v, C[k + N - 1] + R2);
			}
			C[k] = float(v);
		}
	}

	// Nav._dijkstra, three terrain moods. The heap's exact order decides ties, so it is the GDScript's own.
	Array fields;
	std::vector<float> cost(NN), hd;
	std::vector<int> hk;
	static const int DI[8] = { 1, -1, 0, 0, 1, 1, -1, -1 }, DJ[8] = { 0, 0, 1, -1, 1, -1, 1, -1 };
	for (int variant = 0; variant < 3; variant++) {
		Noise2 noise(map_seed * 31 + variant * 977 + 5);
		const double fq = variant == 2 ? 0.07 : 0.04, amp = variant == 0 ? 0.5 : 2.6;
		for (int j = 0; j < N; j++) {
			for (int i = 0; i < N; i++) {
				int k = j * N + i;
				if (B[k]) { cost[k] = 1e9f; continue; }
				double x = X0 + i, z = Z0 + j, c = C[k];
				double q = 1.0 + (c < 5.0 ? (5.0 - c) * (5.0 - c) * 0.22 : 0.0);
				double hx = W.height(x + 1, z) - W.height(x - 1, z), hz = W.height(x, z + 1) - W.height(x, z - 1);
				q += std::sqrt(hx * hx + hz * hz) * 1.5;
				q += noise.fbm(x * fq, z * fq, 2) * amp;
				cost[k] = float(q);
			}
		}
		PackedFloat32Array Dp; Dp.resize(NN); float *D = Dp.ptrw();
		std::fill(D, D + NN, std::numeric_limits<float>::infinity());
		hk.clear(); hd.clear();
		auto push = [&](int k, float d) {
			size_t p = hk.size(); hk.push_back(k); hd.push_back(d);
			while (p > 0) {
				size_t pp = (p - 1) >> 1;
				if (hd[pp] <= hd[p]) break;
				std::swap(hk[pp], hk[p]); std::swap(hd[pp], hd[p]); p = pp;
			}
		};
		for (int j = 0; j < N; j++) {
			for (int i = 0; i < N; i++) {
				double x = X0 + i, z = Z0 + j;
				if (std::sqrt(x * x + z * z) <= wall) { D[j * N + i] = 0.0f; push(j * N + i, 0.0f); }
			}
		}
		while (!hk.empty()) {
			int k = hk[0]; double d = hd[0];
			hk[0] = hk.back(); hd[0] = hd.back(); hk.pop_back(); hd.pop_back();
			size_t p = 0, hn = hk.size();
			while (true) {
				size_t l = p * 2 + 1, r = l + 1, m = p;
				if (l < hn && hd[l] < hd[m]) m = l;
				if (r < hn && hd[r] < hd[m]) m = r;
				if (m == p) break;
				std::swap(hk[m], hk[p]); std::swap(hd[m], hd[p]); p = m;
			}
			if (d > D[k]) continue;
			int i = k % N, j = k / N;
			for (int q = 0; q < 8; q++) {
				int ii = i + DI[q], jj = j + DJ[q];
				if (ii < 0 || jj < 0 || ii >= N || jj >= N) continue;
				int k2 = jj * N + ii;
				if (B[k2]) continue;
				if (DI[q] && DJ[q] && (B[j * N + ii] || B[jj * N + i])) continue;
				double nd = d + (double(cost[k]) + double(cost[k2])) * 0.5 * (q < 4 ? 1.0 : R2);
				if (nd < D[k2]) { D[k2] = float(nd); push(k2, float(nd)); }
			}
		}
		fields.append(Dp);
	}
	return Array::make(Bp, Cp, fields);
}

// ------------------------------------------------------------------------------------------------ the grass

PackedByteArray KsLoad::meadow(Object *world, const PackedByteArray &Cb, const PackedFloat32Array &ny, int n, double k_grow, int64_t seed, double r_castle) {
	Noise2 noise(seed);
	Water wa(world);
	struct Pt { double x, z; };
	std::vector<Pt> plots;
	Array pl = world->get("plots");
	for (int i = 0; i < pl.size(); i++) { Dictionary p = pl[i]; plots.push_back({ double(p["x"]), double(p["z"]) }); }
	uint8_t tone[256];   // 255 * sqrt(linear colour)
	for (int i = 0; i < 256; i++) {
		double s = i / 255.0, lin = s <= 0.04045 ? s / 12.92 : std::pow((s + 0.055) / 1.055, 2.4);
		tone[i] = uint8_t(int(255.0 * std::sqrt(lin)));
	}
	const uint8_t *c = Cb.ptr(); const float *nyp = ny.ptr();
	PackedByteArray Ap; Ap.resize(n * n * 4); uint8_t *A = Ap.ptrw();
	for (int j = 0; j < n; j++) {
		for (int i = 0; i < n; i++) {
			int k = j * n + i; double x = -112.0 + i, z = -112.0 + j, r = std::sqrt(x * x + z * z);
			double d = k_grow * (1.0 - sstep(0.1, 0.42, c[k * 4 + 3] / 255.0)) * sstep(0.8, 0.92, nyp[k]) * (0.35 + 0.65 * sstep(0.36, 0.6, noise.fbm(x * 0.06 + 9, z * 0.06 - 4, 2)));
			if (r < r_castle || wa.wet(x, z, 1.2, 1.2)) d = 0.0;
			if (d > 0.0) {
				for (const Pt &p : plots) {
					double q = len2(p.x - x, p.z - z);
					if (q < 5.0) d *= sstep(3.3, 5.0, q);
				}
			}
			for (int ch = 0; ch < 3; ch++) A[k * 4 + ch] = tone[c[k * 4 + ch]];
			A[k * 4 + 3] = uint8_t(int(255.0 * KsWorld::clampd(d, 0.0, 1.0)));
		}
	}
	return Ap;
}

PackedFloat32Array KsLoad::scatter(int64_t seed, int skip, int n, double tile) {
	Mulberry r(seed);
	for (int i = 0; i < skip; i++) r.next();
	PackedFloat32Array out; out.resize(n * 16);
	float *w = out.ptrw();
	for (int i = 0; i < n; i++, w += 16) {
		for (int k = 0; k < 12; k++) w[k] = (k % 5) == 0 ? 1.0f : 0.0f;
		w[12] = float(std::fmod(i * 0.7548776662466927, 1.0) * tile);
		w[13] = float(std::fmod(i * 0.5698402909980532, 1.0) * tile);
		w[14] = float(r.next() * 6.283185307179586);
		w[15] = float(r.next());
	}
	return out;
}

void KsLoad::_bind_methods() {
	ClassDB::bind_method(D_METHOD("lut", "lin", "sat", "con", "tint", "lift"), &KsLoad::lut);
	ClassDB::bind_method(D_METHOD("grid", "h", "c", "n", "x0", "s", "ein", "far_r", "rough"), &KsLoad::grid);
	ClassDB::bind_method(D_METHOD("grid_ny", "h", "n", "s"), &KsLoad::grid_ny);
	ClassDB::bind_method(D_METHOD("nav", "world", "map", "r_lim", "wall", "map_seed"), &KsLoad::nav);
	ClassDB::bind_method(D_METHOD("meadow", "world", "c", "ny", "n", "k", "seed", "r_castle"), &KsLoad::meadow);
	ClassDB::bind_method(D_METHOD("scatter", "seed", "skip", "n", "tile"), &KsLoad::scatter);
}
