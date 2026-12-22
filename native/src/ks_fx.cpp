#include "ks_fx.h"
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

namespace {
const double TAU_ = 6.283185307179586476925286766559;
inline double rnd() { return UtilityFunctions::randf(); }
inline double clampd(double v, double a, double c) { return v < a ? a : (v > c ? c : v); }
inline int64_t clampi(int64_t v, int64_t a, int64_t c) { return v < a ? a : (v > c ? c : v); }
inline int64_t roundi(double v) { return int64_t(std::round(v)); }
inline double posmod(double a, double b) { double v = std::fmod(a, b); if ((v < 0 && b > 0) || (v > 0 && b < 0)) v += b; return v + 0.0; }
inline KsCol col3(const Array &c) { return { double(c[0]), double(c[1]), double(c[2]) }; }
inline Vector3 v3(double x, double y, double z) { return Vector3(real_t(x), real_t(y), real_t(z)); }
} // namespace

void KsFx::_bind_methods() {
#define P_(T, N) \
	ClassDB::bind_method(D_METHOD("get_" #N), &KsFx::get_##N); \
	ClassDB::bind_method(D_METHOD("set_" #N, "v"), &KsFx::set_##N); \
	ADD_PROPERTY(PropertyInfo(T, #N), "set_" #N, "get_" #N)
	P_(Variant::FLOAT, now); P_(Variant::FLOAT, k); P_(Variant::INT, pri); P_(Variant::INT, lights_cap);
	ClassDB::bind_method(D_METHOD("pool", "rid", "cap", "thin"), &KsFx::pool);
	ClassDB::bind_method(D_METHOD("set_thin", "id", "on"), &KsFx::set_thin);
	ClassDB::bind_method(D_METHOD("live", "id"), &KsFx::live);
	ClassDB::bind_method(D_METHOD("flush", "id", "t"), &KsFx::flush);
	ClassDB::bind_method(D_METHOD("clear", "id"), &KsFx::clear);
	ClassDB::bind_method(D_METHOD("add", "id", "x", "y", "z", "vx", "vy", "vz", "life", "s0", "s1", "col", "a", "col2", "grav", "drag", "stretch", "rot", "rot_v", "fade_in", "vr"), &KsFx::add);
	ClassDB::bind_method(D_METHOD("seg", "id", "ax", "ay", "az", "bx", "by", "bz", "w0", "w1", "col", "life", "k0", "k1", "jitter", "seed", "j", "flags", "delay"), &KsFx::seg);
	ClassDB::bind_method(D_METHOD("imm_start"), &KsFx::imm_start);
	ClassDB::bind_method(D_METHOD("imm_count"), &KsFx::imm_count);
	ClassDB::bind_method(D_METHOD("imm_add", "x", "y", "z", "size", "col", "a"), &KsFx::imm_add);
	ClassDB::bind_method(D_METHOD("light", "x", "y", "z", "r", "col", "life", "a"), &KsFx::light);
	ClassDB::bind_method(D_METHOD("lights_step", "dt"), &KsFx::lights_step);
	ClassDB::bind_method(D_METHOD("lights_clear"), &KsFx::lights_clear);
	ClassDB::bind_method(D_METHOD("lights_top", "cap", "cam"), &KsFx::lights_top);
	ClassDB::bind_method(D_METHOD("muzzle", "x", "y", "z", "dx", "dy", "dz", "size", "col"), &KsFx::muzzle);
	ClassDB::bind_method(D_METHOD("mark_slot", "buf", "n", "x", "z", "size", "t"), &KsFx::mark_slot);
}

int KsFx::pool(const RID &rid, int cap, bool thin) {
	Pool p; p.rid = rid; p.cap = cap; p.thin = thin; p.ends.assign(cap, 0.0f);
	P.push_back(p);
	return int(P.size()) - 1;
}

int KsFx::flush(int id, double t) {
	Pool &p = P[id];
	if (p.n == 0) return -1;
	if (t >= p.last_end && !p.dirty) { p.n = 0; p.q = 0; return 0; }
	p.dirty = false;
	return p.n;
}

void KsFx::clear(int id) {
	Pool &p = P[id];
	p.n = 0; p.q = 0; p.last_end = 0; p.dirty = false;
	std::fill(p.ends.begin(), p.ends.end(), 0.0f);
}

// FxPool.add
void KsFx::put(int id, double x, double y, double z, double vx, double vy, double vz, double life, double s0, double s1, const KsCol &c, double a, const KsCol &c2,
		double grav, double drag, double stretch, double rot, double rot_v, double fade_in, double vr) {
	Pool &p = P[id];
	const int i = p.q;
	if (double(p.ends[i]) > now) { if (!pri) return; }
	else if (p.thin && k < 1.0 && !pri && rnd() > k) return;
	p.q = (p.q + 1) % p.cap;
	if (i + 1 > p.n) p.n = i + 1;
	const double gd = double(roundi(grav * 100.0) + 5000) + clampd(drag, 0.0, 9.99) * 0.1;
	const double bits = double(clampi(int64_t(vr), 0, 3) + 4 * clampi(roundi(fade_in * 100.0), 0, 63) + 256 * clampi(roundi(stretch * 1000.0), 0, 127) + 32768 * clampi(roundi(rot_v / 0.02) + 255, 0, 511));
	RenderingServer *R = RenderingServer::get_singleton();
	R->multimesh_instance_set_transform(p.rid, i, Transform3D(Basis(v3(x, vx, s0), v3(y, vy, s1), v3(z, vz, gd)), v3(now, life > 0.001 ? life : 0.001, bits)));
	R->multimesh_instance_set_color(p.rid, i, Color(float(c.r), float(c.g), float(c.b), float(a)));
	R->multimesh_instance_set_custom_data(p.rid, i, Color(float(c2.r), float(c2.g), float(c2.b), float(posmod(rot, TAU_))));
	p.ends[i] = float(now + life);
	if (now + life > p.last_end) p.last_end = now + life;
	p.dirty = true;
}

void KsFx::add(int id, double x, double y, double z, double vx, double vy, double vz, double life, double s0, double s1, const Array &col, double a, const Variant &col2,
		double grav, double drag, double stretch, double rot, double rot_v, double fade_in, double vr) {
	const KsCol c = col3(col);
	put(id, x, y, z, vx, vy, vz, life, s0, s1, c, a, col2.get_type() == Variant::ARRAY ? col3(col2) : c, grav, drag, stretch, rot, rot_v, fade_in, vr);
}

// FxRibbons.seg
void KsFx::sega(int id, double ax, double ay, double az, double bx, double by, double bz, double w0, double w1, const KsCol &c, double life,
		double k0, double k1, double jitter, double seed, int j, double flags, double delay) {
	Pool &p = P[id];
	const int i = p.q;
	if (double(p.ends[i]) > now && !pri) return;
	p.q = (p.q + 1) % p.cap;
	if (i + 1 > p.n) p.n = i + 1;
	const double t0 = now + delay;
	RenderingServer *R = RenderingServer::get_singleton();
	R->multimesh_instance_set_transform(p.rid, i, Transform3D(Basis(v3(ax, bx, w0), v3(ay, by, w1), v3(az, bz, k0)), v3(t0, life > 0.001 ? life : 0.001, k1)));
	R->multimesh_instance_set_color(p.rid, i, Color(float(c.r), float(c.g), float(c.b), float(jitter)));
	R->multimesh_instance_set_custom_data(p.rid, i, Color(float(seed), float(j), float(flags), 0.0f));
	p.ends[i] = float(t0 + life);
	if (t0 + life > p.last_end) p.last_end = t0 + life;
	p.dirty = true;
}

void KsFx::seg(int id, double ax, double ay, double az, double bx, double by, double bz, double w0, double w1, const Array &col, double life,
		double k0, double k1, double jitter, double seed, int j, double flags, double delay) {
	sega(id, ax, ay, az, bx, by, bz, w0, w1, col3(col), life, k0, k1, jitter, seed, j, flags, delay);
}

// FX.imm_add + FxPool.imm_put
void KsFx::immc(double x, double y, double z, double size, const KsCol &c, double a) {
	const Pool &p = P[IMM];
	if (imm_n >= p.cap) return;
	const int i = imm_n; const double s = size * 0.62;
	RenderingServer *R = RenderingServer::get_singleton();
	R->multimesh_instance_set_transform(p.rid, i, Transform3D(Basis(v3(x, 0, s), v3(y, 0, s), v3(z, 0, 5000.0)), v3(now - 0.0001, 1e6, 32768.0 * 255)));
	R->multimesh_instance_set_color(p.rid, i, Color(float(c.r), float(c.g), float(c.b), float(a)));
	R->multimesh_instance_set_custom_data(p.rid, i, Color(float(c.r), float(c.g), float(c.b), float(posmod(now * 0.9 + i * 1.7, TAU_))));
	imm_n++;
}
void KsFx::imm_add(double x, double y, double z, double size, const Array &col, double a) { immc(x, y, z, size, col3(col), a); }

// FX.light
void KsFx::lightc(double x, double y, double z, double r, const KsCol &c, double life, double a) {
	if (lights_cap <= 0 || !(r > 0)) return;
	const double mx = std::max(std::max(c.r, c.g), std::max(c.b, 0.001)), kk = std::min(1.5, 0.35 + mx * 0.22) * a;
	Light *o = nullptr;
	for (Light &q : lights) {
		const double dx = q.x - x, dy = q.y - y, dz = q.z - z;
		if (dx * dx + dy * dy + dz * dz < 2.2) { o = &q; break; }   // a rapid gun keeps ONE light going
	}
	if (o) { if (kk * life < o->k * o->life * 0.5) return; }
	else if (lights.size() < 28) { lights.push_back(Light()); o = &lights.back(); }
	else {
		double lo = 1e9;
		for (Light &q : lights) { const double w = q.k * q.life / q.max; if (w < lo) { lo = w; o = &q; } }
		if (lo > kk) return;
	}
	*o = { x, y, z, std::min(16.0, r), c.r / mx, c.g / mx, c.b / mx, kk, life, life };
}
void KsFx::light(double x, double y, double z, double r, const Array &col, double life, double a) { lightc(x, y, z, r, col3(col), life, a); }

void KsFx::lights_step(double dt) {
	size_t n = 0;
	for (size_t i = 0; i < lights.size(); i++) { lights[i].life -= dt; if (lights[i].life > 0) lights[n++] = lights[i]; }
	lights.resize(n);
}

// FX.lights_out's choice: the strongest cap of them near the camera, 8 numbers each (x, y, z, reach, r, g, b, energy)
PackedFloat32Array KsFx::lights_top(int cap, const Vector3 &cam) const {
	std::vector<std::pair<double, const Light *>> O;
	for (const Light &q : lights) {
		const double d = Vector3(real_t(q.x), real_t(q.y), real_t(q.z)).distance_to(cam);
		if (d > 90.0 + q.r) continue;
		O.emplace_back(-(q.k * q.life / q.max * q.r / (6.0 + d)), &q);
	}
	const int m = std::min(cap, int(O.size()));
	std::partial_sort(O.begin(), O.begin() + m, O.end(), [](const std::pair<double, const Light *> &p, const std::pair<double, const Light *> &q) { return p.first < q.first; });
	PackedFloat32Array out;
	for (int i = 0; i < m; i++) {
		const Light &q = *O[i].second; const double f = q.life / q.max, kk = q.k * (f < 0.75 ? f / 0.75 : 1.0) * 2.1;
		for (double v : { q.x, q.y, q.z, q.r, q.cr, q.cg, q.cb, kk * 1.4 }) out.append(float(v));
	}
	return out;
}

// FX.muzzle
void KsFx::muzzle(double x, double y, double z, double dx, double dy, double dz, double size, const Array &col) {
	const KsCol c = col3(col);
	lightc(x, y, z, 2.2 + 1.5 * size, c, 0.08, 0.9);
	const double r0 = rnd();
	put(BURST, x + dx * 0.22 * size, y + dy * 0.22 * size, z + dz * 0.22 * size, dx * 2, dy * 2, dz * 2, 0.055, 0.75 * size, 1.05 * size, c, 1, c, 0, 0, 0, r0 * TAU_, 0);
	const double seed = double(UtilityFunctions::randi() % 1000), w = 0.13 * size;
	sega(RIB, x, y, z, x + dx * 0.95 * size, y + dy * 0.95 * size, z + dz * 0.95 * size, w * 1.0, w * (1.0 - 1.0 / 2 * 0.6), c, 0.05, 1, 1, 0, seed, 0, 0, 0);
	for (int i = 0; i < 5; i++) {
		const double sp = 10 + rnd() * 12;
		const double a = rnd(), b = rnd(), d = rnd();
		put(SPK, x, y, z, dx * sp + (a - 0.5) * 3, dy * sp + (b - 0.5) * 3, dz * sp + (d - 0.5) * 3, 0.12, 0.12 * size, 0.04, c, 1, c, 0, 2, 0.04);
	}
	const KsCol g = { 0.7, 0.68, 0.65 };
	const double r1 = rnd();
	put(ALPHA, x + dx * 0.4, y + dy * 0.4, z + dz * 0.4, dx * 2, dy * 2 + 0.5, dz * 2, 0.6, 0.3 * size, 1.4 * size, g, 0.3, g, -0.4, 2, 0, r1 * 6, 0.5);
}

// FX.lick
void KsFx::lick(double x, double y, double z, double s, double life, double kk, double vx, double vy, double vz) {
	const double a = rnd(), b = rnd(), c = rnd(), d = rnd(), e = rnd();
	const int64_t t = UtilityFunctions::randi() % 4;
	put(FLAME, x, y, z, vx + (a - 0.5) * 0.7, vy + 0.7 + b * 1.1 * (0.7 > s ? 0.7 : s), vz + (c - 0.5) * 0.7, life, s * 1.05, s * 0.35,
			{ 1.25 * kk, 0.92 * kk, 0.62 * kk }, 0.72, { 0.85 * kk, 0.26 * kk, 0.07 * kk }, -2.4, 1.3, 0, (d - 0.5) * 0.3, (e - 0.5) * 0.7, 0.14, double(t));
}

// Combat._trail
bool KsFx::trail(const String &kind, double x, double y, double z, double vx, double vy, double vz, double scl) {
	auto mote = [&](double ax, double ay, double az, double life, double s0, double s1, KsCol c, double a) { put(ADD, x, y, z, ax, ay, az, life, s0, s1, c, a, c); };
	if (kind == "fire") {
		const double sz = 0.5 * scl, l = 0.22 + rnd() * 0.1;
		lick(x, y - sz * 0.3, z, sz, l, 1, -vx * 0.15, -0.6, -vz * 0.15);
		if (rnd() < 0.5) lick(x, y - sz * 0.3, z, sz * 0.7, 0.3, 0.8, -vx * 0.3, -0.6, -vz * 0.3);
	} else if (kind == "smoke") {
		const KsCol c = { 0.5, 0.48, 0.46 }; const double r = rnd();
		put(ALPHA, x, y, z, 0, 0.4, 0, 0.8, 0.15, 0.6, c, 0.35, c, 0, 1, 0, r * 6, 1);
	} else if (kind == "rocket") {
		mote(0, 0, 0, 0.18, 0.35, 0.05, { 4, 1.6, 0.4 }, 0.9);
		const KsCol c = { 0.55, 0.53, 0.5 }; const double r = rnd();
		put(ALPHA, x, y, z, 0, 0.3, 0, 0.7, 0.12, 0.5, c, 0.3, c, 0, 1, 0, r * 6, 1);
	} else if (kind == "spirit") mote(0, 0, 0, 0.3, 0.3, 0.05, { 0.5, 1.8, 1.5 }, 0.7);
	else if (kind == "paper") mote(0, 0, 0, 0.25, 0.18, 0.04, { 2, 0.5, 0.3 }, 0.6);
	else if (kind == "void") {
		const double a = rnd(), b = rnd(), c = rnd();
		mote((a - 0.5) * 0.6, (b - 0.5) * 0.6, (c - 0.5) * 0.6, 0.35, 0.34, 0.04, { 1.6, 0.35, 3 }, 0.7);
	} else if (kind == "blood") mote(0, -1.2, 0, 0.4, 0.16, 0.04, { 3, 0.12, 0.15 }, 0.8);
	else if (kind == "zap") mote(0, 0, 0, 0.2, 0.25, 0.05, { 1, 2, 4 }, 0.8);
	else return false;
	return true;
}

// Ground.mark's search: when two or more fresh marks of about this size lie on the spot, the oldest one's row; else -1
int KsFx::mark_slot(const PackedFloat32Array &buf, int n, double x, double z, double size, double t) const {
	const float *b = buf.ptr();
	const double R2 = size * size * 0.1; int m = 0, o1 = -1; double t1 = 1e9;
	for (int j = 0; j < n; j++, b += 16) {
		const double s2 = b[3];
		if (s2 < size * 0.55 || s2 > size * 1.9) continue;
		const double dx = double(b[0]) - x, dz = double(b[2]) - z;
		if (dx * dx + dz * dz > R2 || t - double(b[6]) > double(b[7]) * 0.8) continue;
		m++;
		if (double(b[6]) < t1) { t1 = b[6]; o1 = j; }
	}
	return m >= 2 ? o1 : -1;
}
