#include "ks_crowd.h"
#include "ks_rec.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <algorithm>
#include <cmath>
#include <limits>
#include <unordered_map>

using namespace godot;

namespace {
const double SMOOTH = 0.25, STEP_MAX = 4.5, STEP_R = 0.12, K = 0.6, WIDTH = 0.62, MIN_R = 0.32;
const double HELD_MASS = 3.0, WALL_MASS = 4.0, SEP_MAX = 3.2, FOLLOW_R = 1.2, FOLLOW_K = 0.96, SOFT = 0.06, HERD = 1.5;
const double INF_ = std::numeric_limits<double>::infinity();
const double TAU_ = 6.28318530717958647692;

struct SN {
	KsKey alive, kite, path, spawn_t, age, def, scale, _cdef, _under, _crad, _center, size, yaw, x, y, z, tx, tz,
			at_wall, blocker, boss, follow_v, herd_v, v, v_want, press_t, stun_t, stagger_t, uid, cdx, cdz, s, sep, lane,
			cap, L, STEP, n, rad, z0, z1, _cache_def, dead, leap_t, held, r;
	SN() :
			alive("alive"), kite("kite"), path("path"), spawn_t("spawn_t"), age("age"), def("def"), scale("scale"), _cdef("_cdef"),
			_under("_under"), _crad("_crad"), _center("_center"), size("size"), yaw("yaw"), x("x"), y("y"), z("z"), tx("tx"), tz("tz"),
			at_wall("at_wall"), blocker("blocker"), boss("boss"), follow_v("follow_v"), herd_v("herd_v"), v("v"), v_want("v_want"),
			press_t("press_t"), stun_t("stun_t"), stagger_t("stagger_t"), uid("uid"), cdx("cdx"), cdz("cdz"), s("s"), sep("sep"),
			lane("lane"), cap("cap"), L("L"), STEP("STEP"), n("n"), rad("rad"), z0("z0"), z1("z1"), _cache_def("_cache_def"),
			dead("dead"), leap_t("leap_t"), held("held"), r("r") {}
};
SN *sn = nullptr;
inline double f(Object *o, const KsKey &k) { return ks_f(o, k); }
inline bool b(Object *o, const KsKey &k) { return ks_b(o, k); }
template <class V> inline void st(Object *o, const KsKey &k, const V &v) { ks_set(o, k, v); }
inline double clampd(double v, double a, double c) { return v < a ? a : (v > c ? c : v); }
inline double smooth(double e0, double e1, double x) { double t = clampd((x - e0) / (e1 - e0), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }

struct PathInfo { PackedFloat32Array cap; double L = 0, STEP = 0.25; int n = 2; };
} // namespace

void KsCrowd::_bind_methods() {
	ClassDB::bind_method(D_METHOD("step_foes", "list", "dt", "enemies"), &KsCrowd::step_foes);
	ClassDB::bind_method(D_METHOD("step_troops", "list", "cu"), &KsCrowd::step_troops);
	ClassDB::bind_method(D_METHOD("state"), &KsCrowd::state);
	ClassDB::bind_method(D_METHOD("get_pairs"), &KsCrowd::get_pairs);
}

void KsCrowd::body(int i, Object *e) {
	Variant d = ks_v(e, sn->def);
	if (!UtilityFunctions::is_same(ks_v(e, sn->_cdef), d) && enemies) enemies->call(sn->_cache_def, e);
	double sc = f(e, sn->scale);
	Variant U = ks_v(e, sn->_under);
	double rr = std::max(MIN_R, f(e, sn->_crad) * WIDTH * sc);
	bool hasU = U.get_type() == Variant::DICTIONARY;
	double q0 = -rr, q1 = rr;
	if (hasU) { Dictionary Ud = U; q0 = double(Ud[String("z0")]) * sc; q1 = double(Ud[String("z1")]) * sc; }
	if (String(ks_v(e, sn->size)) == "XS") rr *= 0.85;
	q0 = std::min(0.0, q0 + rr * 0.85); q1 = std::max(0.0, q1 - rr * 0.85);
	double yaw = f(e, sn->yaw);
	double sy = std::sin(yaw), cy = std::cos(yaw);
	double ex = f(e, sn->x), ez = f(e, sn->z), ey = f(e, sn->y);
	E[i] = e;
	bool bl;
	{ Variant bv = ks_v(e, sn->blocker); bl = bv.get_type() == Variant::OBJECT && (Object *)bv != nullptr; }
	ax[i] = float(ex + sy * q0); az[i] = float(ez + cy * q0); bx[i] = float(ex + sy * q1); bz[i] = float(ez + cy * q1); r[i] = float(rr);
	bool aw = b(e, sn->at_wall), bs = b(e, sn->boss);
	m[i] = float(rr * rr * (1.0 + (q1 - q0) / (2.0 * rr)) * (aw ? WALL_MASS : 1.0) * (bl ? HELD_MASS : 1.0) * (bs ? 1e6 : 1.0));
	x0[i] = float(std::min(double(ax[i]), double(bx[i])) - rr); x1[i] = float(std::max(double(ax[i]), double(bx[i])) + rr);
	z0[i] = float(std::min(double(az[i]), double(bz[i])) - rr); z1[i] = float(std::max(double(az[i]), double(bz[i])) + rr);
	top[i] = float(ey + std::max(0.6, f(e, sn->_center) * 2.0 * sc));
	pdx[i] = 0.0f; pdz[i] = 0.0f; by[i] = -1;
	follow_v[i] = INF_; herd_v[i] = 0.0;
	// snapshot for the pair loop
	fy[i] = ey;
	double tx = f(e, sn->tx), tz = f(e, sn->tz);
	// _tan() returns a Vector2: float32, like GDScript
	if (std::isnan(tx)) { tanx[i] = float(sy); tanz[i] = float(cy); } else { tanx[i] = float(tx); tanz[i] = float(tz); }
	boss[i] = bs; at_wall[i] = aw; blocked[i] = bl;
	v[i] = f(e, sn->v); v_want[i] = f(e, sn->v_want); press_t[i] = f(e, sn->press_t);
	stun_t[i] = f(e, sn->stun_t); stagger_t[i] = f(e, sn->stagger_t);
	uid[i] = int64_t(ks_v(e, sn->uid));
}

// batch 32 CAR-FOLLOWING: F follows L; (nx, nz) = F to L. Writes the follow_v / herd_v snapshots (sent to the foes at the end).
// The GDScript version reads tan/v/... from the foes as they are: nothing in the pair loop changes them, so the snapshot matches.
void KsCrowd::follow(int F, int L, double nx, double nz, double dd, double mm) {
	if (boss[F] || at_wall[L] || press_t[L] > 0 || at_wall[F]) return;
	double Tx = tanx[F], Tz = tanz[F];
	double ahead = nx * Tx + nz * Tz;
	if (ahead < 0.35) return;
	double LTx = tanx[L], LTz = tanz[L];
	bool stop = at_wall[L] || blocked[L] || stun_t[L] > 0 || stagger_t[L] > 0;
	double vL = stop ? 0.0 : std::max(0.0, v[L] * (LTx * Tx + LTz * Tz));
	double k = clampd((mm * FOLLOW_R - dd) / (mm * (FOLLOW_R - 1.0)), 0, 1) * smooth(0.35, 0.75, ahead);
	if (k <= 0) return;
	double cap = vL * FOLLOW_K + (1.0 - k) * 6.0;
	if (cap < follow_v[F]) follow_v[F] = cap;
	double vF = v_want[F];
	if (vF > vL && k > 0.3 && !stop && !boss[L]) {
		double hv = vL + (vF - vL) * (double(m[F]) / (double(m[F]) + double(m[L]))) * HERD * k;
		if (hv > herd_v[L]) herd_v[L] = hv;
	}
}

void KsCrowd::shove(Object *e, double dx, double dz, int held_by, int bi) {
	if ((dx == 0.0 && dz == 0.0) || b(e, sn->boss)) return;
	double tx = f(e, sn->tx), tz = f(e, sn->tz);
	if (std::isnan(tx)) { double yaw = f(e, sn->yaw); tx = std::sin(yaw); tz = std::cos(yaw); }
	tx = float(tx); tz = float(tz);   // _tan() is a Vector2 (float32)
	double al = dx * tx + dz * tz, lat = -dx * tz + dz * tx;
	Variant pv = ks_v(e, sn->path);
	Object *P = pv.get_type() == Variant::OBJECT ? (Object *)pv : nullptr;
	if (held_by >= 0 && at_wall[held_by] && al < 0 && !b(e, sn->kite) && P) st(e, sn->press_t, 0.45);
	double s0 = f(e, sn->s), sep0 = f(e, sn->sep), s = s0;
	bool aw = b(e, sn->at_wall);
	if (!aw || al < 0) { s = std::max(0.0, s0 + al); st(e, sn->s, s); }
	double sep = sep0 + lat;
	Dictionary d = ks_v(e, sn->def);
	double lim = SEP_MAX + double(d.get(String("rad"), 1.0));
	double lane = f(e, sn->lane);
	sep = clampd(sep, -lim - std::max(0.0, -lane), lim + std::max(0.0, lane));
	double c = INF_;
	if (P) {
		PackedFloat32Array cap = P->get(sn->cap);
		if (cap.size() > 1) {
			double PL = f(P, sn->L), PS = f(P, sn->STEP); int Pn = int(P->get(sn->n));
			double ff = clampd(s, 0.0, PL) / PS; int i = std::min(Pn - 2, int(ff)); double t = ff - i;
			c = double(cap[i]) + (double(cap[i + 1]) - double(cap[i])) * t;
			sep = clampd(sep, -c - lane, c - lane);
		}
	}
	double real = clampd(lane + sep, -c, c) - clampd(lane + sep0, -c, c), alR = s - s0;
	st(e, sn->sep, sep);
	double mx = tx * alR - tz * real, mz = tz * alR + tx * real;
	st(e, sn->x, f(e, sn->x) + mx); st(e, sn->z, f(e, sn->z) + mz);
	if (bi >= 0) { ax[bi] = float(ax[bi] + mx); bx[bi] = float(bx[bi] + mx); az[bi] = float(az[bi] + mz); bz[bi] = float(bz[bi] + mz); }
}

int KsCrowd::step_foes(const Array &list, double dt, Object *p_enemies) {
	if (!sn) sn = new SN();
	enemies = p_enemies;
	int cap = list.size() + 1;
	if ((int)E.size() < cap) {
		for (auto *vec : { &ax, &az, &bx, &bz, &r, &m, &top, &x0, &x1, &z0, &z1, &pdx, &pdz }) vec->resize(cap);
		for (auto *vec : { &fy, &tanx, &tanz, &v, &v_want, &press_t, &stun_t, &stagger_t }) vec->resize(cap);
		follow_v.resize(cap); herd_v.resize(cap);
		E.resize(cap); by.resize(cap); boss.resize(cap); at_wall.resize(cap); blocked.resize(cap); uid.resize(cap);
	}
	n = 0;
	order.clear();
	for (int li = 0; li < list.size(); li++) {
		Object *e = list[li];
		if (!e || !b(e, sn->alive) || b(e, sn->kite) || ks_v(e, sn->path).get_type() != Variant::OBJECT) continue;
		if (f(e, sn->spawn_t) < 1.0 && f(e, sn->age) < 0.3) continue;
		body(n, e);
		order.emplace_back(x0[n], n);
		n++;
	}
	std::sort(order.begin(), order.end());   // = sorting Vector2(x0, i): by x0, then index
	pairs = 0;
	for (int ii = 0; ii < n; ii++) {
		int A = order[ii].second;
		for (int jj = ii + 1; jj < n; jj++) {
			int B = order[jj].second;
			if (x0[B] > x1[A]) break;
			if (z0[B] > z1[A] || z1[B] < z0[A]) continue;
			if (boss[A] && boss[B]) continue;
			if (fy[B] > top[A] || fy[A] > top[B]) continue;
			// closest points between segments A and B (Crowd.seg2; GDScript keeps them as float32 in _o)
			double a_x = ax[A], a_z = az[A], b_x = bx[A], b_z = bz[A], c_x = ax[B], c_z = az[B], d_x = bx[B], d_z = bz[B];
			double ux = b_x - a_x, uz = b_z - a_z, vx = d_x - c_x, vz = d_z - c_z, wx = a_x - c_x, wz = a_z - c_z;
			double a = ux * ux + uz * uz, bb = ux * vx + uz * vz, c = vx * vx + vz * vz, d = ux * wx + uz * wz, ff = vx * wx + vz * wz;
			double s = 0.0, t = 0.0;
			if (a < 1e-8 && c < 1e-8) {
			} else if (a < 1e-8) t = clampd(ff / c, 0, 1);
			else if (c < 1e-8) s = clampd(-d / a, 0, 1);
			else {
				double den = a * c - bb * bb;
				s = den > 1e-8 ? clampd((bb * ff - c * d) / den, 0, 1) : 0.0;
				t = (bb * s + ff) / c;
				if (t < 0) { t = 0; s = clampd(-d / a, 0, 1); }
				else if (t > 1) { t = 1; s = clampd((bb - d) / a, 0, 1); }
			}
			float o0 = float(a_x + ux * s), o1 = float(a_z + uz * s), o2 = float(c_x + vx * t), o3 = float(c_z + vz * t);
			double nx = double(o2) - double(o0), nz = double(o3) - double(o1);
			double mm = double(r[A]) + double(r[B]), d2 = nx * nx + nz * nz, mf = mm * FOLLOW_R;
			if (d2 >= mf * mf) continue;
			pairs++;
			double dd = std::sqrt(d2);
			if (dd < 1e-4) {
				double g = std::fmod(double(uid[A] ? uid[A] : ii) * 7.3 + double(uid[B] ? uid[B] : jj) * 3.1, TAU_);
				nx = std::sin(g); nz = std::cos(g); dd = 0.0;
			} else { nx /= dd; nz /= dd; }
			follow(A, B, nx, nz, dd, mm); follow(B, A, -nx, -nz, dd, mm);
			if (dd >= mm) continue;
			double ov = mm - dd, pen = ov * ov / (ov + SOFT * mm) * K;
			double wa = double(m[B]) / (double(m[A]) + double(m[B])), wb = 1.0 - wa;
			pdx[A] = float(pdx[A] - nx * pen * wa); pdz[A] = float(pdz[A] - nz * pen * wa);
			pdx[B] = float(pdx[B] + nx * pen * wb); pdz[B] = float(pdz[B] + nz * pen * wb);
			if (at_wall[B] && !at_wall[A]) by[A] = B;
			if (at_wall[A] && !at_wall[B]) by[B] = A;
		}
	}
	for (int i = 0; i < n; i++) {
		st(E[i], sn->follow_v, follow_v[i]);
		st(E[i], sn->herd_v, herd_v[i]);
	}
	// the summed pushes, smoothed (batch 31: all pairs measured from the same positions, then applied together)
	for (int i = 0; i < n; i++) {
		Object *e = E[i];
		double cdx = f(e, sn->cdx), cdz = f(e, sn->cdz);
		double dx = double(pdx[i]) + cdx * (1.0 - SMOOTH), dz = double(pdz[i]) + cdz * (1.0 - SMOOTH);
		double l = std::sqrt(dx * dx + dz * dz), mx = STEP_MAX * dt + double(r[i]) * STEP_R;
		double qx = dx * SMOOTH, qz = dz * SMOOTH, al = std::sqrt(qx * qx + qz * qz);
		if (al > mx) { qx *= mx / al; qz *= mx / al; }
		cdx = l > 1e-5 ? dx - qx : 0.0; cdz = l > 1e-5 ? dz - qz : 0.0;
		if (std::abs(cdx) + std::abs(cdz) < 1e-4) { cdx = 0.0; cdz = 0.0; }
		st(e, sn->cdx, cdx); st(e, sn->cdz, cdz);
		if (al > 1e-6) shove(e, qx, qz, by[i], i);
	}
	return n;
}

// Crowd.update's troop half: barracks troops and automatons against the bodies of the last step_foes; they mostly step aside.
// cu = the automaton the captain drives (left out)
void KsCrowd::step_troops(const Array &list, Object *cu) {
	if (!sn || n == 0) return;
	std::vector<int> hit;
	for (int li = 0; li < list.size(); li++) {
		Object *u = list[li];
		if (b(u, sn->dead) || f(u, sn->leap_t) > 0 || (u == cu && cu)) continue;
		double ur = f(u, sn->r);
		if (!(ur > 0)) ur = 0.4;
		const double ux0 = f(u, sn->x), uz0 = f(u, sn->z);
		double ux = ux0, uz = uz0;
		// Crowd.near: every body whose box meets the troop's, by x0 (20 = the longest body's half box)
		hit.clear();
		const double qx0 = ux - ur, qx1 = ux + ur, qz0 = uz - ur, qz1 = uz + ur;
		auto it = std::lower_bound(order.begin(), order.end(), std::make_pair(float(qx0 - 20.0), -1));
		for (; it != order.end(); ++it) {
			const int B = it->second;
			if (x0[B] > qx1) break;
			if (x1[B] < qx0 || z0[B] > qz1 || z1[B] < qz0) continue;
			hit.push_back(B);
		}
		if (hit.empty()) continue;
		const double give = Array(ks_v(u, sn->held)).size() ? 0.45 : 0.72;
		for (int B : hit) {
			// Crowd.seg2 from a point (float32 results, like _o)
			const double c_x = ax[B], c_z = az[B], vx = double(bx[B]) - c_x, vz = double(bz[B]) - c_z, wx = ux - c_x, wz = uz - c_z;
			const double c = vx * vx + vz * vz;
			const double t = c < 1e-8 ? 0.0 : clampd((vx * wx + vz * wz) / c, 0, 1);
			double nx = double(float(c_x + vx * t)) - double(float(ux)), nz = double(float(c_z + vz * t)) - double(float(uz));
			const double mm = ur + double(r[B]), d2 = nx * nx + nz * nz;
			if (d2 >= mm * mm) continue;
			Object *e = E[B];
			double dd = std::sqrt(d2);
			if (dd < 1e-4) { const double yw = f(e, sn->yaw) + 1.57; nx = std::sin(yw); nz = std::cos(yw); dd = 0.0; }
			else { nx /= dd; nz /= dd; }
			const double pen = (mm - dd) * K, gu = b(e, sn->boss) ? 1.0 : give;
			ux -= nx * pen * gu; uz -= nz * pen * gu;
			shove(e, nx * pen * (1.0 - gu), nz * pen * (1.0 - gu), -1, B);
		}
		if (ux != ux0) st(u, sn->x, ux);
		if (uz != uz0) st(u, sn->z, uz);
	}
}

static PackedFloat32Array pack(const std::vector<float> &v, int n) {
	PackedFloat32Array p; p.resize(n);
	if (n) memcpy(p.ptrw(), v.data(), sizeof(float) * n);
	return p;
}

// [E, ax, az, bx, bz, r, m, top, x0, x1, z0, z1, order] for crowd.gd's troop / captain sections and near()
Array KsCrowd::state() const {
	Array out;
	Array ea; ea.resize(n);
	for (int i = 0; i < n; i++) ea[i] = E[i];
	out.append(ea);
	for (auto *vec : { &ax, &az, &bx, &bz, &r, &m, &top, &x0, &x1, &z0, &z1 }) out.append(pack(*vec, n));
	Array ord; ord.resize(n);
	for (int i = 0; i < n; i++) ord[i] = Vector2(order[i].first, order[i].second);
	out.append(ord);
	return out;
}
