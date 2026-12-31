#include "ks_troops.h"
#include "ks_foe_step.h"
#include "ks_rec.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

namespace {
struct SN {
	KsKey y{ "y" }, bob{ "bob" }, hurt_t{ "hurt_t" }, lunge_t{ "lunge_t" }, knock_t{ "knock_t" }, spawn_t{ "spawn_t" }, stand_t{ "stand_t" }, hp{ "hp" }, max_hp{ "max_hp" },
			atk_cd{ "atk_cd" }, ranged_cd{ "ranged_cd" }, alive{ "alive" }, blocker{ "blocker" }, block_t{ "block_t" }, home_x{ "home_x" }, home_z{ "home_z" }, home_yaw{ "home_yaw" },
			pat_t{ "pat_t" }, pat_x{ "pat_x" }, pat_z{ "pat_z" }, target{ "target" }, kite{ "kite" }, hop_t{ "hop_t" }, boss{ "boss" }, charm_t{ "charm_t" }, smoke{ "smoke" }, big{ "big" }, def{ "def" },
			scale{ "scale" }, path{ "path" }, s{ "s" }, lane{ "lane" }, slot{ "slot" }, vx{ "vx" }, vz{ "vz" }, pace{ "pace" }, vault_y{ "vault_y" }, spin_k{ "spin_k" }, fire_t{ "fire_t" },
			t_spd{ "t_spd" }, t_scl{ "t_scl" }, t_arms{ "t_arms" }, tx{ "tx" }, tz{ "tz" }, cap_w{ "cap" }, L{ "L" }, STEP{ "STEP" }, n{ "n" }, rivers{ "rivers" }, lakes{ "lakes" },
			_new_patrol{ "_new_patrol" }, _reach{ "_reach" }, _hold_more{ "_hold_more" }, _big_spot{ "_big_spot" }, _outer_push{ "_outer_push_u" }, follow_spot{ "follow_spot" };
	String rad_s{ "rad" };
	KsKey x{ "x" }, z{ "z" }, yaw{ "yaw" }, r{ "r" }, dead{ "dead" }, leap_t{ "leap_t" }, cap{ "cap" }, held{ "held" }, vaulting{ "vaulting" }, rad{ "rad" };
};
SN *sn = nullptr;   // (made on first use: a global StringName would be built before godot-cpp is ready)
inline double f(Object *o, const KsKey &k) { return ks_f(o, k); }
inline bool b(Object *o, const KsKey &k) { return ks_b(o, k); }
template <class V> inline void st(Object *o, const KsKey &k, const V &v) { ks_set(o, k, v); }
inline double hyp(double x, double z) { return std::sqrt(x * x + z * z); }
const double PI_ = 3.14159265358979323846;
} // namespace

void KsTroops::_bind_methods() {
	ClassDB::bind_method(D_METHOD("separate", "list", "cu", "units", "cap_on", "cx", "cz", "cr"), &KsTroops::separate);
	ClassDB::bind_method(D_METHOD("set_solids", "xzr", "wall_r", "outer_r", "world", "units", "enemies"), &KsTroops::set_solids);
	ClassDB::bind_method(D_METHOD("squad", "numbers"), &KsTroops::squad);
	ClassDB::bind_method(D_METHOD("weapon", "shots", "t", "R", "T", "fx", "detect", "spd"), &KsTroops::weapon);
	ClassDB::bind_method(D_METHOD("think", "u", "dt"), &KsTroops::think);
	ClassDB::bind_method(D_METHOD("push", "u", "r"), &KsTroops::push);
}

// Units.separate: no two troops in the same place, then they step round the captain (cap_on, radius cr). cu = the automaton he drives
void KsTroops::separate(const Array &list, Object *cu, Object *units, bool cap_on, double cx, double cz, double cr) {
	if (!sn) sn = new SN();
	struct T { Object *u; double x, z, r; bool held, moved; };
	std::vector<T> L;
	L.reserve(list.size());
	for (int i = 0; i < list.size(); i++) {
		Object *u = list[i];
		if (b(u, sn->dead) || f(u, sn->leap_t) > 0 || (u == cu && b(u, sn->cap))) continue;
		double r = f(u, sn->r);
		if (r <= 0.0) r = double(units->call(sn->rad, u));
		L.push_back({ u, f(u, sn->x), f(u, sn->z), r, Array(ks_v(u, sn->held)).size() > 0, false });
	}
	const int n = L.size();
	for (int i = 0; i < n; i++) {
		T &a = L[i];
		for (int k = i + 1; k < n; k++) {
			T &c = L[k];
			double m = a.r + c.r, dx = c.x - a.x, dz = c.z - a.z;
			if (dx > m || dx < -m || dz > m || dz < -m) continue;
			double d = hyp(dx, dz);
			if (d >= m) continue;
			double nx, nz;
			if (d < 1e-3) { double g = double((i * 7 + k * 13) % 628) / 100.0; nx = std::sin(g); nz = std::cos(g); d = 0.0; }
			else { nx = dx / d; nz = dz / d; }
			double wa = a.held ? 0.15 : 1.0, wb = c.held ? 0.15 : 1.0, push = (m - d) / (wa + wb);
			a.x -= nx * push * wa; a.z -= nz * push * wa; c.x += nx * push * wb; c.z += nz * push * wb;
			a.moved = c.moved = true;
		}
	}
	for (T &a : L) {
		if (cap_on) {
			double m = cr + a.r, dx = a.x - cx, dz = a.z - cz;
			if (!(dx > m || dx < -m || dz > m || dz < -m)) {
				double d = hyp(dx, dz);
				if (d < m) {
					double nx, nz;
					if (d > 1e-3) { nx = dx / d; nz = dz / d; } else { double w = f(a.u, sn->yaw); nx = std::sin(w); nz = std::cos(w); }
					a.x = cx + nx * m; a.z = cz + nz * m; a.moved = true;
				}
			}
		}
		if (a.moved) { st(a.u, sn->x, a.x); st(a.u, sn->z, a.z); }
	}
}

// towers, rocks and groves as [x, z, radius, ...] in Units.solid_push's order; wall_r < 0: no castle
void KsTroops::set_solids(const PackedFloat64Array &a, double p_wall_r, double p_outer_r, Object *world, Object *p_units, Object *p_enemies) {
	if (!sn) sn = new SN();
	solids.clear();
	for (int i = 0; i + 2 < a.size(); i += 3) solids.push_back({ a[i], a[i + 1], a[i + 2] });
	wall_r = p_wall_r; outer_r = p_outer_r;
	units = p_units; enemies = p_enemies;
	paths.clear(); rivers.clear(); lakes.clear();
	W.load(world);
	if (!world) return;
	Array rs = world->get(sn->rivers), ls = world->get(sn->lakes);
	for (int i = 0; i < rs.size(); i++) {
		Dictionary v = rs[i];
		Array nn = v[String("n")];
		auto g = [&](const char *k) { return double(v[String(k)]); };
		rivers.push_back({ double(nn[0]), double(nn[1]), g("d"), g("a1"), g("f1"), g("p1"), g("a2"), g("f2"), g("p2"), g("w") });
	}
	for (int i = 0; i < ls.size(); i++) { Array v = ls[i]; lakes.push_back({ double(v[0]), double(v[1]), double(v[2]) }); }
}

// Units.solid_push for a Unit, up to the outer wall's sections: true = it is at that ring (or still vaulting), Units._outer_push does the rest
bool KsTroops::push(Object *u, double r) {
	if (!sn) sn = new SN();
	const double x0 = f(u, sn->x), z0 = f(u, sn->z);
	double x = x0, z = z0;
	for (const Solid &s : solids) {
		const double R = s.r + r, dx = x - s.x, dz = z - s.z;
		if (dx > R || dx < -R || dz > R || dz < -R) continue;
		const double d = hyp(dx, dz);
		if (d >= R) continue;
		if (d < 0.01) { const double a = f(u, sn->yaw) + PI_; x = s.x + std::sin(a) * R; z = s.z + std::cos(a) * R; continue; }
		x = s.x + dx / d * R; z = s.z + dz / d * R;
	}
	bool ring = false;
	if (wall_r >= 0.0) {
		const double rr = hyp(x, z), wr = wall_r + 0.5 + r;
		if (rr < wr) { const double k = wr / (rr != 0.0 ? rr : 0.01); x = (rr != 0.0 ? x : 0.01) * k; z *= k; }
		else ring = std::abs(rr - outer_r) < 0.7 + r || b(u, sn->vaulting);
	}
	if (x != x0) st(u, sn->x, x);
	if (z != z0) st(u, sn->z, z);
	return ring;
}

// Units._wet: World.wet_at(x, z, 0.3) and not World.on_bridge(x, z)
bool KsTroops::wet(double x, double z) const {
	bool w = false;
	for (const River &v : rivers) {
		const double t = -v.nz * x + v.nx * z;
		const double off = v.d + v.a1 * std::sin(v.f1 * t + v.p1) + v.a2 * std::sin(v.f2 * t + v.p2);
		if (std::abs(v.nx * x + v.nz * z - off) < v.w + 0.3) { w = true; break; }
	}
	if (!w) for (const Lake &l : lakes) {
		const double dx = x - l.x, dz = z - l.z, a = std::atan2(dz, dx);
		if (std::sqrt(dx * dx + dz * dz) - l.r * (1.0 + 0.1 * std::sin(a * 3.0 + l.x) + 0.06 * std::sin(a * 5.0 - l.z)) < 0.3) { w = true; break; }
	}
	if (!w) return false;
	for (const KsWorld::Br &b : W.br) {
		const double dx = x - b.x, dz = z - b.z;
		if (std::abs(dx * b.ax + dz * b.az) <= b.half + 0.6 && std::abs(-dx * b.az + dz * b.ax) <= b.hw + 0.6) return false;
	}
	return true;
}

// Units._reach: the arm's reach and the foe's own body (a big foe's hull is Combat's)
double KsTroops::reach_of(Object *e, double arm) const {
	if (b(e, sn->big)) return double(units->call(sn->_reach, arm, e));
	Dictionary d = ks_v(e, sn->def);
	return arm + double(d.get(sn->rad_s, 0.8)) * 0.5 * f(e, sn->scale);
}

// the numbers one squad shares this step, in the order Units._squad_nat packs them
void KsTroops::squad(const PackedFloat64Array &a) {
	int i = 0;
	auto g = [&]() { return a[i++]; };
	Q.cx = g(); Q.cz = g(); Q.r0 = g(); Q.rate = g(); Q.u_rate = g(); Q.reach = g(); Q.reach_in = g(); Q.aoe = g(); Q.standoff = g(); Q.spd_k = g();
	Q.block = int(g()); Q.ranged = g() != 0; Q.volley_kind = g() != 0; Q.volley = g() != 0; Q.r_range = g(); Q.r_spin = g(); Q.busy = g() != 0;
	Q.cap_near = g() != 0; Q.medic = g(); Q.cap_x = g(); Q.cap_z = g();
	Q.lead = int(g()); Q.lx = g(); Q.lz = g(); Q.lyaw = g(); Q.plot = g();
}

static inline Object *obj(const Variant &v) { return v.get_type() == Variant::OBJECT ? (Object *)v : nullptr; }

// Units._think for a living warrior or automaton: timers, holding foes, where to go, walking, facing.
// -1: not one of those, nothing touched, the GDScript does it. Else bits: 1 it may shoot or strike now (Units._act), 2 near the captain
// with squad(): what its warriors shoot with. R: the ranged numbers, or null
void KsTroops::weapon(Object *shots, Object *t, const Variant &R, const Dictionary &T, const Dictionary &fx, bool detect, const Dictionary &spd) {
	A.shots = shots ? Object::cast_to<KsShots>(shots) : nullptr;
	if (A.shots && !A.shots->grid) A.shots = nullptr;
	A.t = t; A.R = R.get_type() == Variant::DICTIONARY ? Dictionary(R) : Dictionary(); A.T = T; A.fx = fx; A.detect = detect; A.spd = spd;
	A.rate = A.R.is_empty() ? 1.0 : double(A.R[String("rate")]);
}

int KsTroops::think(Object *u, double dt) {
	const SN &S = *sn;
	const double t_spd = f(u, S.t_spd);
	if (t_spd <= 0.0 || b(u, S.dead) || f(u, S.stand_t) > 0) return -1;
	const bool cap = b(u, S.cap);
	const double scl = f(u, S.t_scl);
	double x = f(u, S.x), z = f(u, S.z), v;
	st(u, S.bob, f(u, S.bob) + dt * 6);
	if ((v = f(u, S.hurt_t)) > 0) st(u, S.hurt_t, v - dt);
	if ((v = f(u, S.lunge_t)) > 0) st(u, S.lunge_t, std::max(0.0, v - dt * 4));
	double knock_t = f(u, S.knock_t);
	if (knock_t > 0) { knock_t -= dt; st(u, S.knock_t, knock_t); }
	if ((v = f(u, S.spawn_t)) < 1) st(u, S.spawn_t, std::min(1.0, v + dt * 3));
	const bool near_cap = Q.cap_near && std::abs(x - Q.cap_x) + std::abs(z - Q.cap_z) < 20;
	Array held = ks_v(u, S.held);
	const double hp = f(u, S.hp), mh = f(u, S.max_hp);
	if (hp < mh && held.size() == 0) st(u, S.hp, std::min(mh, hp + mh * 0.06 * dt * (near_cap ? Q.medic : 1.0)));
	const double atk_cd = f(u, S.atk_cd) - dt * (Q.u_rate * Q.rate), ranged_cd = f(u, S.ranged_cd) - dt * Q.rate;
	st(u, S.atk_cd, atk_cd); st(u, S.ranged_cd, ranged_cd);
	// blockers: go out and meet the foe nearest the castle
	for (int i = held.size() - 1; i >= 0; i--) {
		Object *e = held[i];
		if (!b(e, S.alive) || obj(ks_v(e, S.blocker)) != u) held.remove_at(i);
	}
	const int block_cap = cap ? 2 : Q.block;
	const bool led = Q.lead == 1, roam = !cap && Q.lead == 0;
	double hx, hz;   // where it stands when there is nobody to fight
	if (led) { Vector2 p = units->call(S.follow_spot, u, A.t); hx = p.x; hz = p.y; }
	else if (Q.lead == 2) { hx = Q.lx; hz = Q.lz; }
	else if (Q.lead == 3) { const double ra = double(int(ks_v(u, S.slot))) * 2.4 + Q.plot * 1.3; hx = Q.lx + std::cos(ra) * 2.4; hz = Q.lz + std::sin(ra) * 2.4; }
	else { hx = f(u, S.home_x); hz = f(u, S.home_z); }
	const double pat_t = f(u, S.pat_t) - dt;
	st(u, S.pat_t, pat_t);
	double pat_x = f(u, S.pat_x);
	if (pat_t <= 0 || std::isnan(pat_x)) { units->call(S._new_patrol, u); pat_x = f(u, S.pat_x); }
	double gx = roam ? pat_x : hx, gz = roam ? f(u, S.pat_z) : hz;
	Variant tv;   // (keeps the foe alive while this runs)
	if (held.size()) tv = held[0];
	else { tv = ks_v(u, S.target); Object *q = obj(tv); if (!q || !b(q, S.alive)) tv = Variant(); }
	Object *tgt = obj(tv);
	double ex = 0, ez = 0;
	if (tgt) { ex = f(tgt, S.x); ez = f(tgt, S.z); }
	if (tgt && held.size() == 0 && hyp(ex - Q.cx, ez - Q.cz) > Q.r0 + 2) { tgt = nullptr; st(u, S.target, Variant()); }
	const double arm = Q.reach != 0.0 ? Q.reach : 1.6;
	const bool arms = !cap || b(u, S.t_arms), shoots = Q.ranged && arms;
	if (tgt && block_cap > 0 && held.size() < block_cap) {
		if (hyp(ex - x, ez - z) < reach_of(tgt, arm) + 0.8 && !obj(ks_v(tgt, S.blocker)) && !b(tgt, S.kite) && f(tgt, S.hop_t) <= 0 && !b(tgt, S.boss) && f(tgt, S.charm_t) <= 0) {
			st(tgt, S.blocker, u); st(tgt, S.block_t, 0.0); held.append(tgt);
		}
		if (held.size() && held.size() < block_cap) units->call(S._hold_more, u, block_cap);
	}
	const bool holds = held.size() > 0;
	// movement: intercept the target a little ahead of where it walks, else back to the post
	if (tgt) {
		double ax = ex, az = ez;
		Object *P = obj(ks_v(tgt, S.path));
		if (P && !obj(ks_v(tgt, S.blocker))) {   // GamePath.at_flat
			auto it = paths.find(P);
			if (it == paths.end()) {
				it = paths.emplace(P, Path()).first;
				Path &q = it->second;
				q.x = P->get(S.x); q.z = P->get(S.z); q.tx = P->get(S.tx); q.tz = P->get(S.tz); q.cap = P->get(S.cap_w);
				q.L = f(P, S.L); q.STEP = f(P, S.STEP); q.n = int(P->get(S.n));
			}
			const Path &q = it->second;
			const double s = f(tgt, S.s) + std::min(3.0, hyp(ex - x, ez - z) * 0.35);
			double lat = f(tgt, S.lane);
			const double ff = KsWorld::clampd(s, 0.0, q.L) / q.STEP;
			const int i = std::min(q.n - 2, int(ff));
			const double t = ff - i;
			auto lerp = [&](const PackedFloat32Array &p) { const double a = p[i], c = p[i + 1]; return a + (c - a) * t; };
			if (q.cap.size() == q.n) { const double c = lerp(q.cap); lat = KsWorld::clampd(lat, -c, c); }
			const double tx = lerp(q.tx), tz = lerp(q.tz);
			ax = lerp(q.x) - tz * lat; az = lerp(q.z) + tx * lat;
			if (s > q.L) { ax += tx * (s - q.L); az += tz * (s - q.L); }
		}
		const double dx = ax - x, dz = az - z;
		double l = hyp(dx, dz);
		if (l == 0) l = 1.0;
		Dictionary d = ks_v(tgt, S.def);
		const double trad = double(d.get(S.rad_s, 0.8));
		double want;
		if (Q.standoff != 0.0 && shoots) want = std::min(Q.standoff + trad * 0.5, Q.r_range * 0.8);
		else want = std::max(0.4, std::min(reach_of(tgt, arm) * 0.75, Q.aoe != 0.0 ? Q.aoe * 0.75 + trad * 0.35 : 99.0));
		const double fan = double((int(ks_v(u, S.slot)) % 5) - 2) * 0.45, ca = std::cos(fan), sa = std::sin(fan), ux = dx / l, uz = dz / l;
		gx = ax - (ux * ca - uz * sa) * want; gz = az - (ux * sa + uz * ca) * want;
		if (!shoots && b(tgt, S.big)) { PackedFloat64Array p = units->call(S._big_spot, u, tgt, ax, az, Q.reach); gx = p[0]; gz = p[1]; }
		if (shoots && !holds) {   // batch 36: a shooter fires the moment its target is in range
			const double dT = hyp(ex - x, ez - z), rg = Q.r_range;
			if (dT <= rg * 0.92) { gx = x; gz = z; }
			else { const double k = (dT - rg * 0.82) / dT; gx = x + (ex - x) * k; gz = z + (ez - z) * k; }
		}
	}
	const double sp = t_spd * Q.spd_k * (tgt && !holds ? (led ? 1.45 : 1.15) : 1.0) * (led && !tgt && hyp(gx - x, gz - z) > 4 ? 1.7 : 1.0) * (roam && !tgt ? 0.7 : 1.0);
	double vel = 0.0, vx = 0.0, vz = 0.0;
	if (knock_t <= 0) {   // Units.steer
		const double stop_r = tgt ? 0.08 : (led ? 0.55 : 0.15), dx = gx - x, dz = gz - z, d = hyp(dx, dz);
		double pace = f(u, S.pace);
		if (pace < 0) { pace = 0.9 + UtilityFunctions::randf() * 0.2; st(u, S.pace, pace); }
		double wx = 0.0, wz = 0.0;
		if (d > stop_r) { const double q = sp * pace * std::min(1.0, (d - stop_r) / 1.4 + 0.15); wx = dx / d * q; wz = dz / d * q; }
		const double k = std::min(1.0, dt * (d > stop_r ? 7.0 : 9.0));
		vx = f(u, S.vx); vz = f(u, S.vz);
		vx += (wx - vx) * k; vz += (wz - vz) * k;
		const double nx = x + vx * dt, nz = z + vz * dt;
		if ((rivers.empty() && lakes.empty()) || !wet(nx, nz) || wet(x, z)) { x = nx; z = nz; }
		else if (!wet(nx, z)) { x = nx; vz = 0.0; }
		else if (!wet(x, nz)) { z = nz; vx = 0.0; }
		else { vx = 0.0; vz = 0.0; }
		st(u, S.vx, vx); st(u, S.vz, vz); st(u, S.x, x); st(u, S.z, z);
		vel = hyp(vx, vz);
	}
	const double br = cap ? 1.15 : 0.4 * scl;
	if (push(u, br)) units->call(S._outer_push, u, br, gx, gz);
	x = f(u, S.x); z = f(u, S.z);
	const double yaw = f(u, S.yaw);
	double face;
	if (tgt) face = std::atan2(ex - x, ez - z);
	else if (vel > 0.6) face = std::atan2(vx, vz);
	else if (led) face = Q.lyaw;
	else { Variant hy = ks_v(u, S.home_yaw); face = hy.get_type() == Variant::NIL ? yaw : double(hy); }
	const double step = dt * 10, dd = UtilityFunctions::wrapf(face - yaw, -PI_, PI_);   // KsU.ang_approach
	st(u, S.yaw, std::abs(dd) <= step ? face : yaw + (dd > 0 ? 1.0 : (dd < 0 ? -1.0 : 0.0)) * step);
	double y = W.ground_y(x, z);
	const double vy = f(u, S.vault_y);
	if (vy != 0.0) { y += vy; st(u, S.vault_y, 0.0); }
	st(u, S.y, y);
	// batch 31: the minigun's spin
	const bool own = Q.ranged && !Q.volley_kind && !cap;
	if (own) {
		const double fire_t = f(u, S.fire_t);
		if (Q.r_spin != 0.0) st(u, S.spin_k, KsWorld::clampd(f(u, S.spin_k) + dt * (fire_t > 0 ? 1.0 / Q.r_spin : -0.8), 0, 1));
		if (fire_t > 0) st(u, S.fire_t, fire_t - dt);
	}
	const int near = near_cap ? 2 : 0;
	auto blow = [&]() -> int {   // is anything near enough to strike?
		if (atk_cd > 0) return near;
		Variant v2 = held.size() ? Variant(held[0]) : ks_v(u, S.target);
		Object *q = obj(v2);
		if (q && !held.size() && !b(q, S.alive)) q = nullptr;
		if (q && (b(q, S.big) || hyp(f(q, S.x) - x, f(q, S.z) - z) <= reach_of(q, arm) + 1.0)) return 4 | near;
		if (A.shots->grid->best(x, z, arm + 0.6, 3, A.detect, true, Variant(), 0.0, false, nullptr) >= 0) return 4 | near;
		st(u, S.atk_cd, 0.1);
		return near;
	};
	if (A.shots && !cap && !Q.busy && !(Q.ranged && Q.volley)) {   // Units._act for a common warrior: its shot, then whether anything is near enough to strike
		if (own && ranged_cd <= 0) {
			const double k = Q.r_spin != 0.0 ? 0.18 + 0.82 * f(u, S.spin_k) : 1.0;
			const int r = A.shots->shoot(u, A.t, A.R, A.T, A.fx, A.detect, A.spd, units);
			if (r < 0) return 1 | near;
			if (r) { st(u, S.ranged_cd, 1.0 / (A.rate * k)); st(u, S.fire_t, 0.6); }
			else st(u, S.ranged_cd, 0.2);
		}
		return blow();
	}
	if (A.shots && cap && !Q.busy) {   // ... and for an automaton: only a foe in reach of its weapon needs the GDScript
		if (shoots && ranged_cd <= 0) {
			if (A.shots->grid->find_plain(x, z, Q.r_range, KsFoeStep::mode_of(A.R.get("target", "first")), A.detect, Variant()).get_type() != Variant::NIL) return 1 | near;
			st(u, S.ranged_cd, 0.25);
		}
		return blow();
	}
	const bool act = atk_cd <= 0 || Q.busy || (Q.ranged && Q.volley) || (ranged_cd <= 0 && (own || (cap && shoots)));
	return (act ? 1 : 0) | near;
}
