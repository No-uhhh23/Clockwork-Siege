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
	P_(Variant::FLOAT, now); P_(Variant::FLOAT, k); P_(Variant::INT, pri); P_(Variant::INT, lights_cap); P_(Variant::VECTOR3, eye);
	ClassDB::bind_method(D_METHOD("blast", "x", "y", "z", "r", "kind", "heap", "dust"), &KsFx::blast);
	ClassDB::bind_method(D_METHOD("pool", "rid", "cap", "thin"), &KsFx::pool);
	ClassDB::bind_method(D_METHOD("set_thin", "id", "on"), &KsFx::set_thin);
	ClassDB::bind_method(D_METHOD("live", "id"), &KsFx::live);
	ClassDB::bind_method(D_METHOD("flush", "id", "t"), &KsFx::flush);
	ClassDB::bind_method(D_METHOD("clear", "id"), &KsFx::clear);
	ClassDB::bind_method(D_METHOD("add", "id", "x", "y", "z", "vx", "vy", "vz", "life", "s0", "s1", "col", "a", "col2", "grav", "drag", "stretch", "rot", "rot_v", "fade_in", "vr"), &KsFx::add);
	ClassDB::bind_method(D_METHOD("seg", "id", "ax", "ay", "az", "bx", "by", "bz", "w0", "w1", "col", "life", "k0", "k1", "jitter", "seed", "j", "flags", "delay"), &KsFx::seg);
	ClassDB::bind_method(D_METHOD("line", "id", "pts", "width", "col", "life", "taper", "jitter", "tip", "mouth", "delay"), &KsFx::line);
	ClassDB::bind_method(D_METHOD("bolt", "ax", "ay", "az", "bx", "by", "bz", "col", "width", "life", "forks"), &KsFx::bolt);
	ClassDB::bind_method(D_METHOD("beam", "ax", "ay", "az", "bx", "by", "bz", "width", "col", "life", "fade", "fin", "tip"), &KsFx::beam);
	ClassDB::bind_method(D_METHOD("imm_start"), &KsFx::imm_start);
	ClassDB::bind_method(D_METHOD("imm_count"), &KsFx::imm_count);
	ClassDB::bind_method(D_METHOD("imm_add", "x", "y", "z", "size", "col", "a"), &KsFx::imm_add);
	ClassDB::bind_method(D_METHOD("light", "x", "y", "z", "r", "col", "life", "a"), &KsFx::light);
	ClassDB::bind_method(D_METHOD("lights_step", "dt"), &KsFx::lights_step);
	ClassDB::bind_method(D_METHOD("lights_clear"), &KsFx::lights_clear);
	ClassDB::bind_method(D_METHOD("lights_top", "cap", "cam"), &KsFx::lights_top);
	ClassDB::bind_method(D_METHOD("muzzle", "x", "y", "z", "dx", "dy", "dz", "size", "col"), &KsFx::muzzle);
	ClassDB::bind_method(D_METHOD("sparks", "x", "y", "z", "n", "speed", "col", "life", "size", "up"), &KsFx::sparks_n);
	ClassDB::bind_method(D_METHOD("smoke", "x", "y", "z", "n", "size", "col", "a", "life", "rise"), &KsFx::smoke_n);
	ClassDB::bind_method(D_METHOD("dir_sparks", "x", "y", "z", "nx", "ny", "nz", "n", "speed", "col", "life", "size"), &KsFx::dir_sparks);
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

// FxRibbons.beam_w / beam_b
static double beam_w(double s, double fade, double fin) {
	return (fin > 0 && s < fin ? 0.3 + 0.7 * s / fin : 1.0) * (fade > 0 && s > 1.0 - fade ? std::pow(std::max(0.0, (1.0 - s) / fade), 0.6) : 1.0);
}
static double beam_b(double s, double fade, double fin) {
	return (fin > 0 && s < fin ? 0.12 + 0.88 * s / fin : 1.0) * (fade > 0 && s > 1.0 - fade ? std::pow(std::max(0.0, (1.0 - s) / fade), 1.4) : 1.0);
}

// FxRibbons.add
void KsFx::strip(int id, const Pt *p, int m, double width, const KsCol &c, double life, int taper, double jitter, double tip, double mouth, double delay, const Fade *bm) {
	if (m < 2) return;
	const double seed = double(UtilityFunctions::randi() % 1000);
	auto len = [&](int j) { return double(v3(p[j + 1].x - p[j].x, p[j + 1].y - p[j].y, p[j + 1].z - p[j].z).length()); };
	double run = 0, whole = 0, gone = 0;
	if (tip > 0 && jitter <= 0) {
		for (int j = 0; j < m - 1; j++) whole += len(j);
		gone = std::max(0.0, tip - 1.0) * whole;
	}
	for (int j = 0; j < m - 1; j++) {
		const Pt &a = p[j], &b = p[j + 1];
		double f0 = 1, f1 = 1, k0 = 1, k1 = 1, fl = 0;
		if (bm) {
			f0 = beam_w(bm->S[j], bm->fade, bm->fin); f1 = beam_w(bm->S[j + 1], bm->fade, bm->fin);
			k0 = beam_b(bm->S[j], bm->fade, bm->fin); k1 = beam_b(bm->S[j + 1], bm->fade, bm->fin);
		} else if (taper == 2) {
			f0 = 0.08 + 0.92 * std::pow(std::sin((TAU_ * 0.5) * j / (m - 1)), 0.75); f1 = 0.08 + 0.92 * std::pow(std::max(0.0, std::sin((TAU_ * 0.5) * (j + 1) / (m - 1))), 0.75);
		} else if (taper) { f0 = 1.0 - double(j) / m * 0.6; f1 = 1.0 - double(j + 1) / m * 0.6; }
		if (jitter > 0) {
			if (j > 0) fl += 1;
			if (j + 1 < m - 1) fl += 2;
			if (mouth > 0 && run < mouth) {
				const double g0 = run / mouth; run += len(j); const double g1 = std::min(1.0, run / mouth);
				f0 *= g0; f1 *= g1; k0 *= std::sqrt(g0); k1 *= std::sqrt(g1);
			}
		} else if (whole > 0) {
			sega(id, a.x, a.y, a.z, b.x, b.y, b.z, width * f0, width * f1, c, life, k0, k1, 0, run - gone, j, whole, delay);
			run += len(j); continue;
		}
		sega(id, a.x, a.y, a.z, b.x, b.y, b.z, width * f0, width * f1, c, life, k0, k1, jitter, seed, j, fl, delay);
	}
}
void KsFx::line(int id, const Array &pts, double width, const Array &col, double life, int taper, double jitter, double tip, double mouth, double delay) {
	const int m = int(pts.size() / 3);
	std::vector<Pt> q(m);
	for (int i = 0; i < m; i++) q[i] = { double(pts[i * 3]), double(pts[i * 3 + 1]), double(pts[i * 3 + 2]) };
	strip(id, q.data(), m, width, col3(col), life, taper, jitter, tip, mouth, delay, nullptr);
}

// FX._jag
void KsFx::jag(const Pt &a0, const Pt &b0, int depth, double rough) {
	jg.clear(); jg.push_back(a0); jg.push_back(b0);
	for (int q = 0; q < depth; q++) {
		jq.clear(); jq.push_back(jg[0]);
		for (size_t i = 0; i + 1 < jg.size(); i++) {
			const Vector3 a = v3(jg[i].x, jg[i].y, jg[i].z), b = v3(jg[i + 1].x, jg[i + 1].y, jg[i + 1].z);
			const double amp = double((b - a).length()) * rough * (1.5 + 0.8 * q), t = rnd(), x = rnd(), y = rnd(), z = rnd();
			const Vector3 m = a.lerp(b, real_t(0.36 + t * 0.28)) + v3(x - 0.5, (y - 0.5) * 0.6, z - 0.5) * real_t(amp);
			jq.push_back({ double(m.x), double(m.y), double(m.z) }); jq.push_back({ double(b.x), double(b.y), double(b.z) });
		}
		jg.swap(jq);
	}
}

// FX.bolt: a surge with storm towers draws three thousand a second
void KsFx::bolt(double ax, double ay, double az, double bx, double by, double bz, const Array &col, double width, double life, int forks) { boltc(ax, ay, az, bx, by, bz, col3(col), width, life, forks); }
void KsFx::boltc(double ax, double ay, double az, double bx, double by, double bz, const KsCol &c, double width, double life, int forks) {
	const double d = double(v3(bx - ax, by - ay, bz - az).length()), dd = std::max(d, 1e-6);
	jag({ ax, ay, az }, { bx, by, bz }, d < 5 ? 3 : (d < 22 || k < 0.7) ? 4 : 5, 0.13);
	const int n = int(jg.size()) - 1;
	strip(RIB, jg.data(), n + 1, width * 0.5, { c.r * 1.3, c.g * 1.3, c.b * 1.3 }, life, 0, std::min(0.12, d * 0.008), 0, std::min(3.0, d * 0.25), 0, nullptr);
	lightc(bx, by, bz, 4 + std::min(6.0, d * 0.2), c, life, 0.9); lightc(ax, ay, az, 2.5, c, life, 0.6);
	if (forks <= 0) return;
	const std::vector<Pt> P0 = jg;
	for (int f = 0; f < forks; f++) {
		const Pt s = P0[1 + UtilityFunctions::randi() % std::max(1, n * 3 / 4)];
		const double fl = d * (0.15 + rnd() * 0.25), r0 = rnd(), r1 = rnd(), r2 = rnd();
		jag(s, { s.x + ((bx - ax) / dd + (r0 - 0.5) * 1.6) * fl * 0.7, s.y + (r1 - 0.6) * fl * 0.8, s.z + ((bz - az) / dd + (r2 - 0.5) * 1.6) * fl * 0.7 }, 3, 0.16);
		strip(RIB, jg.data(), int(jg.size()), width * 0.3, c, life * 0.85, 1, std::min(0.1, fl * 0.012), 0, 0, 0, nullptr);
	}
}

// FX.beam
void KsFx::beam(double ax, double ay, double az, double bx, double by, double bz, double width, const Array &col, double life, double fade, double fin, double tip) {
	double S[8]; int m = 0;
	S[m++] = 0;
	if (!(fade > 0) && !(fin > 0)) S[m++] = 1;
	else {
		if (fin > 0) { S[m++] = fin * 0.5; S[m++] = fin; }
		if (fade > 0) { const double s0 = std::max(fin, 1.0 - fade); for (int i = 0; i < 5; i++) S[m++] = s0 + (1.0 - s0) * i / 4.0; }
		else S[m++] = 1;
	}
	Pt p[8];
	for (int i = 0; i < m; i++) p[i] = { ax + (bx - ax) * S[i], ay + (by - ay) * S[i], az + (bz - az) * S[i] };
	const Fade F = { S, fade, fin };
	strip(RIB, p, m, width, col3(col), life, 0, 0, tip, 0, 0, fade > 0 || fin > 0 ? &F : nullptr);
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

// ---------- blasts (FX.explosion for "fire", "blast", "magic" and "void") ----------
// A blast drawn whole is FX.explosion's, puff for puff. One is worth its fifty particles; the racks of a Hornet Nest set off two hundred a second,
// and then they filled the smoke pool (4000 soft puffs, each blended over the last), hid each other and took the frame rate with them. So only
// FULL a second are drawn whole, MID more with a third of the particles, each larger, and the rest are a burst of fire and one puff of smoke.
// One tower's blasts, a cannon's, his own (pri) and the great ones (r >= 3) never notice.
void KsFx::puff(double x, double y, double z, double vx, double vy, double vz, double life, double s0, double s1, const KsCol &c, double a, const KsCol &c2, double grav, double drag, double turn, double fade_in) {
	const double r = rnd(), t = rnd();
	put(ALPHA, x, y, z, vx, vy, vz, life, s0, s1, c, a, c2, grav, drag, 0, r * 6, (t - 0.5) * turn, fade_in);
}
void KsFx::fireball(double x, double y, double z, double r, const KsCol &hot, const KsCol &cold, double n, double life, double big) {
	const int m = std::max<int>(1, int(roundi(n * std::max(0.5, k))));
	for (int i = 0; i < m; i++) {
		const double a = i * 2.4 + rnd(), d = std::sqrt((i + 0.3) / n) * r * 0.45, kk = (0.8 + rnd() * 0.4) * big, ca = std::cos(a), sa = std::sin(a), h = rnd(), v = rnd(), l = rnd();
		puff(x + ca * d, y + r * (0.1 + 0.25 * h), z + sa * d, ca * r * 1.1, r * (0.35 + v * 0.6) + 0.4, sa * r * 1.1, life * (0.75 + l * 0.4), r * 0.45 * kk, r * 1.05 * kk, hot, 0.72, cold, -0.5, 2.6, 1.4, 0.03);
	}
}
void KsFx::sparks(double x, double y, double z, int n, double speed, const KsCol &c, double life, double size, double up) {
	for (int i = 0; i < n; i++) {
		const double a = rnd() * TAU_, e = (rnd() - 0.2) * 1.4, sp = speed * (0.4 + rnd() * 0.8), l = rnd(), ce = std::cos(e);
		put(SPK, x, y, z, std::cos(a) * ce * sp, std::sin(e) * sp + up * speed, std::sin(a) * ce * sp, life * (0.6 + l * 0.6), size, size * 0.4, c, 1, c, 14, 1.2, 0.06);
	}
}
void KsFx::smoke(double x, double y, double z, int n, double size, const KsCol &c, double a, double life, double rise) {
	for (int i = 0; i < n; i++) {
		const double px = rnd(), py = rnd(), pz = rnd(), vx = rnd(), vy = rnd(), vz = rnd(), l = rnd(), g = rnd();
		puff(x + (px - 0.5) * size * 0.6, y + py * size * 0.3, z + (pz - 0.5) * size * 0.6, (vx - 0.5) * 1.2, rise * (0.5 + vy), (vz - 0.5) * 1.2, life * (0.7 + l * 0.6), size * 0.6, size * (1.4 + g), c, a * 0.72, c, -0.3, 1.2, 1.5, 0.12);
	}
}
void KsFx::sparks_n(double x, double y, double z, int n, double speed, const Array &col, double life, double size, double up) { sparks(x, y, z, n, speed, col3(col), life, size, up); }
void KsFx::smoke_n(double x, double y, double z, int n, double size, const Array &col, double a, double life, double rise) { smoke(x, y, z, n, size, col3(col), a, life, rise); }
void KsFx::dir_sparks(double x, double y, double z, double nx, double ny, double nz, int n, double speed, const Array &col, double life, double size) {
	const KsCol c = col3(col), c2 = { c.r * 0.8, c.g * 0.35, c.b * 0.1 };
	for (int i = 0; i < n; i++) {
		const double a = rnd(), b = rnd(), d = rnd(), rx = nx + (a - 0.5), ry = ny + b * 0.7, rz = nz + (d - 0.5);
		const double l = std::max(1e-6, double(v3(rx, ry, rz).length())), sp = speed * (0.55 + rnd() * 0.8), lf = rnd();
		put(SPK, x, y, z, rx / l * sp, ry / l * sp, rz / l * sp, life * (0.6 + lf * 0.6), size, size * 0.3, c, 1, c2, 16, 2.4, 0.09);
	}
	const double r = rnd();
	put(STAR, x, y, z, 0, 0, 0, 0.07, size * 3.4, size * 1.2, c, 0.8, c, 0, 0, 0, r * 1.57);
}
void KsFx::glow(double x, double y, double z, double size, const KsCol &c, double life, bool lit) {
	if (lit) lightc(x, y, z, 1.8 + size * 1.25, c, std::max(0.1, std::min(0.6, life)), 1);
	const double s = std::min(3.2, 0.35 + size * 0.34), r = rnd(), t = rnd();
	if (size > 0.3) put(STAR, x, y, z, 0, 0, 0, std::min(0.26, life), s, s * 0.25, c, 1, c, 0, 0, 0, r * 1.57, (t - 0.5) * 3);
}
void KsFx::ring(double x, double y, double z, double r, const KsCol &c, double life) { put(FLAT, x, y, z, 0, 0, 0, life, r * 0.3, r * 2.0, c, 0.7, c); }

int KsFx::blast(double x, double y, double z, double r, int kind, int heap, const Array &dust) {
	const double FULL = 14, FULL_MAX = 8, MID = 36, MID_MAX = 12;
	const double dt = std::max(0.0, now - tk_t); tk_t = now;
	tk_full = std::min(FULL_MAX, tk_full + dt * FULL); tk_mid = std::min(MID_MAX, tk_mid + dt * MID);
	const double dx = x - eye.x, dy = y - eye.y, dz = z - eye.z, d2 = dx * dx + dy * dy + dz * dz;
	int lv = 0;
	if (pri || (r >= 3.0 && tk_full > -4.0)) lv = 2;   // (a great one takes its turn from the small)
	else if (tk_full >= 1.0 && d2 < 110.0 * 110.0) lv = 2;
	else if (r >= 3.0 || (tk_mid >= 1.0 && d2 < 170.0 * 170.0)) lv = 1;
	if (!pri) { if (lv == 2) tk_full -= 1.0; else if (lv == 1) tk_mid = std::max(-4.0, tk_mid - 1.0); }
	const double share = lv == 2 ? 1.0 : lv == 1 ? 0.36 : 0.2, big = lv == 2 ? 1.0 : lv == 1 ? 1.3 : 1.4;
	auto few = [&](double n) { return std::max<int>(1, int(roundi(n * share))); };
	if (kind == 1) {
		const KsCol c = { 0.8, 2.0, 3.2 };
		glow(x, y + 0.3, z, r * 2, { 1.0, 2.4, 3.6 }, 0.18, lv > 0);
		fireball(x, y, z, r, { 0.9, 2.8, 5.0 }, { 0.10, 0.24, 0.42 }, few(std::min(6.0, 2 + r)), 0.7, big);
		sparks(x, y + 0.3, z, few(std::floor(std::min(30.0, 8 + r * 5))), 5 + r * 2, { 1.2, 2.6, 4 }, 0.5, 0.08);
		if (lv) ring(x, y + 0.15, z, r, c, 0.4);
		return lv;
	}
	if (kind == 2) {
		const int m = few(std::floor(std::min(16.0, 5 + r * 4)));
		for (int i = 0; i < m; i++) {
			const double a = rnd() * TAU_, rr = r * (0.7 + rnd() * 0.5), h = 0.2 + rnd() * 1.2, ca = std::cos(a), sa = std::sin(a);
			put(SPK, x + ca * rr, y + h, z + sa * rr, -ca * rr * 5, -h * 3, -sa * rr * 5, 0.19, 0.13, 0.04, { 1.7, 0.4, 3.2 }, 1, { 0.8, 0.1, 1.6 }, 0, 0, 0.06);
		}
		fireball(x, y, z, r * 0.8, { 2.4, 0.4, 4.4 }, { 0.07, 0.015, 0.13 }, few(std::min(6.0, 2 + r)), 0.7, big);
		if (lv) lightc(x, y + 0.6, z, r * 2 + 1, { 1.6, 0.4, 3 }, 0.16, 1);
		const KsCol c = { 1.7, 0.6, 3.2 };
		put(STAR, x, y + 0.6, z, 0, 0, 0, 0.14, 0.5 + r * 0.5, 0.1, c, 1, c);
		if (lv) ring(x, y + 0.12, z, r * 0.9, { 1.2, 0.25, 2.5 }, 0.28);
		return lv;
	}
	glow(x, y + 0.3, z, r * 1.3, { 2.6, 1.5, 0.6 }, 0.09, lv > 0);
	fireball(x, y, z, r, { 4.2, 1.35, 0.2 }, { 0.17, 0.15, 0.14 }, few(roundi(std::min(10.0, 4 + r * 1.6))), 0.95 + r * 0.06, big);
	// FX.fire(x, y + 0.2, z, n, r * 0.6, 0.6)
	int n = few(std::floor(std::min(12.0, 4 + r * 2)));
	if (P[FLAME].cap - live(FLAME) < 40) n = std::min(n, 1);
	const double fs = r * 0.6 * big;
	for (int i = 0; i < n; i++) {
		const double a = rnd(), b = rnd(), c = rnd(), d = rnd(), e = rnd();
		lick(x + (a - 0.5) * fs * 0.9, y + 0.2 + b * fs * 0.2, z + (c - 0.5) * fs * 0.9, fs * (0.8 + d * 0.55), 0.6 * (0.6 + e * 0.55), 1, 0, 0, 0);
	}
	if (lv == 2) {
		const double yy = y + 0.2;
		for (int i = 0; i < (n + 4) / 5; i++) {
			const double a = rnd(), b = rnd(), vx = rnd(), vy = rnd(), vz = rnd(), l = rnd();
			put(SPK, x + (a - 0.5) * fs, yy + fs * 0.3, z + (b - 0.5) * fs, (vx - 0.5) * 1.6, 1.6 + vy * 2.4, (vz - 0.5) * 1.6, 0.7 + l * 0.7, 0.07, 0.03, { 2.4, 1.0, 0.25 }, 1, { 1.2, 0.2, 0.03 }, -0.4, 0.9, 0.03);
		}
		for (int i = 0; i < (n + 5) / 6; i++) {
			const double a = rnd(), b = rnd(), c = rnd(), vx = rnd(), vy = rnd(), vz = rnd();
			puff(x + (a - 0.5) * fs * 0.6, yy + fs * (0.7 + b * 0.4), z + (c - 0.5) * fs * 0.6, (vx - 0.5) * 0.6, 0.9 + vy * 0.8, (vz - 0.5) * 0.6, 0.6 * 2.4 + 0.4, fs * 0.45, fs * 1.5, { 0.13, 0.115, 0.105 }, 0.32, { 0.2, 0.19, 0.18 }, -0.3, 0.9, 0.8, 0.35);
		}
	}
	sparks(x, y + 0.3, z, few(std::floor(std::min(40.0, 8 + r * 6))), 6 + r * 2, { 4, 2.2, 0.8 }, 0.6, 0.09);
	if (heap < 3 && lv) {   // the front it pushes over the ground: a low skirt of dust
		const KsCol G = col3(dust); const double m0 = std::min(12.0, 4 + r * 2); const int m = few(m0); const double w = lv == 2 ? 1.0 : 1.7;
		for (int q = 0; q < m; q++) {
			const double a = (q + rnd()) / m * TAU_, v = r * (2.2 + rnd()), ca = std::cos(a), sa = std::sin(a), vy = rnd(), l = rnd();
			puff(x + ca * r * 0.3, y + 0.15, z + sa * r * 0.3, ca * v, 0.5 + vy * 0.5, sa * v, 0.7 + l * 0.4, r * 0.2 * w, r * 0.55 * w, G, 0.34, G, -0.1, 3.2, 1.0, 0.05);
		}
	}
	smoke(x, y + 0.4, z, few(roundi(std::min(11.0, 3 + r * 1.6) / (1 + heap * 0.8))), r * 0.52 * big, { 0.27, 0.25, 0.24 }, 0.46 / (1 + 0.35 * heap), (1.25 + r * 0.1) / (1 + 0.1 * heap), 1.2);
	if (lv) ring(x, y + 0.15, z, r, { 3, 1.6, 0.6 }, 0.38);
	return lv;
}

// A rocket's or a smoking shell's tail costs two particles every step it flies. A few dozen rockets keep theirs whole; past MANY in the air those farther
// than NEAR leave a puff every second or third step, larger, and a streak of fire instead of a row of sparks (no gaps)
double KsFx::trail_gap(const String &kind, double x, double y, double z) const {
	const int64_t MANY = 40; const double NEAR2 = 26.0 * 26.0;
	if (flying <= MANY || (kind != "rocket" && kind != "smoke")) return 0.03;
	const double dx = x - eye.x, dy = y - eye.y, dz = z - eye.z, d2 = dx * dx + dy * dy + dz * dz;
	if (d2 < NEAR2 && flying < 160) return 0.03;
	return flying > 120 || d2 > 70.0 * 70.0 ? 0.095 : 0.062;
}

// Combat._trail. gap > 0.04: a thinned one (trail_gap), ttl = how long the shot has flown
bool KsFx::trail(const String &kind, double x, double y, double z, double vx, double vy, double vz, double scl, double ttl, double gap) {
	if (gap > 0.04 && (kind == "rocket" || kind == "smoke")) {
		const bool rk = kind == "rocket"; const double r = rnd(), w = gap > 0.08 ? 1.75 : 1.4;
		if (rk) { const double b = std::min(gap + 0.012, ttl), sp = std::sqrt(vx * vx + vy * vy + vz * vz); sega(RIB, x - vx * b, y - vy * b, z - vz * b, x - vx * 0.012, y - vy * 0.012, z - vz * 0.012, 0.075, 0.075, { 3.2, 1.2, 0.3 }, 0.16, 0.8, 0.8, 0, std::max(0.0, ttl - b) * sp, 0, -std::max(b, 1e-4), 0); }
		const KsCol c = rk ? KsCol{ 0.55, 0.53, 0.5 } : KsCol{ 0.5, 0.48, 0.46 };
		put(ALPHA, x, y, z, 0, 0.35, 0, 0.75, 0.14 * w, 0.55 * w, c, rk ? 0.3 : 0.35, c, 0, 1, 0, r * 6, 1);
		return true;
	}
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
