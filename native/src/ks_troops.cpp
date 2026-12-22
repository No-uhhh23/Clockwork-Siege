#include "ks_troops.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

using namespace godot;

namespace {
struct SN {
	StringName x{ "x" }, z{ "z" }, yaw{ "yaw" }, r{ "r" }, dead{ "dead" }, leap_t{ "leap_t" }, cap{ "cap" }, held{ "held" }, vaulting{ "vaulting" }, rad{ "rad" };
};
SN *sn = nullptr;   // (made on first use: a global StringName would be built before godot-cpp is ready)
inline double f(Object *o, const StringName &k) { return double(o->get(k)); }
inline bool b(Object *o, const StringName &k) { return bool(o->get(k)); }
inline double hyp(double x, double z) { return std::sqrt(x * x + z * z); }
const double PI_ = 3.14159265358979323846;
} // namespace

void KsTroops::_bind_methods() {
	ClassDB::bind_method(D_METHOD("separate", "list", "cu", "units", "cap_on", "cx", "cz", "cr"), &KsTroops::separate);
	ClassDB::bind_method(D_METHOD("set_solids", "xzr", "wall_r", "outer_r"), &KsTroops::set_solids);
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
		L.push_back({ u, f(u, sn->x), f(u, sn->z), r, Array(u->get(sn->held)).size() > 0, false });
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
		if (a.moved) { a.u->set(sn->x, a.x); a.u->set(sn->z, a.z); }
	}
}

// towers, rocks and groves as [x, z, radius, ...] in Units.solid_push's order; wall_r < 0: no castle
void KsTroops::set_solids(const PackedFloat64Array &a, double p_wall_r, double p_outer_r) {
	solids.clear();
	for (int i = 0; i + 2 < a.size(); i += 3) solids.push_back({ a[i], a[i + 1], a[i + 2] });
	wall_r = p_wall_r; outer_r = p_outer_r;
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
	if (x != x0) u->set(sn->x, x);
	if (z != z0) u->set(sn->z, z);
	return ring;
}
