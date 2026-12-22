#include "ks_interp.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <cmath>

using namespace godot;

namespace {
struct SN { StringName alive{ "alive" }, f[5] = { "x", "y", "z", "yaw", "dist" }; };
SN *sn = nullptr;
inline Variant rd(const Variant &o, const StringName &k) { bool ok; return o.get_named(k, ok); }
inline void put_to(Variant &o, const StringName &k, double v) { bool ok; o.set_named(k, v, ok); }
const int FIELDS[3] = { 5, 4, 3 };   // a foe, a warrior, a shot
} // namespace

void KsInterpN::_bind_methods() {
	ClassDB::bind_method(D_METHOD("capture", "foes", "units", "projs"), &KsInterpN::capture);
	ClassDB::bind_method(D_METHOD("apply", "a"), &KsInterpN::apply);
	ClassDB::bind_method(D_METHOD("restore"), &KsInterpN::restore);
	ClassDB::bind_method(D_METHOD("clear"), &KsInterpN::clear);
}

void KsInterpN::put(const Variant &o, int kind) {
	if (n >= R.size()) R.emplace_back();
	Row &r = R[n];
	r.o = o; r.kind = kind; r.live = false;
	r.p = kind == 2 ? Object::cast_to<KsProj>((Object *)o) : nullptr;
	if (r.p) { r.cap[0] = r.p->x; r.cap[1] = r.p->y; r.cap[2] = r.p->z; }
	else for (int i = 0; i < FIELDS[kind]; i++) r.cap[i] = rd(o, sn->f[i]);
	n++;
}

int KsInterpN::capture(const Array &foes, const Array &units, const Array &projs) {
	if (!sn) sn = new SN();
	n = 0;
	for (int i = 0; i < foes.size(); i++) if (rd(foes[i], sn->alive).booleanize()) put(foes[i], 0);
	for (int i = 0; i < units.size(); i++) put(units[i], 1);
	for (int i = 0; i < projs.size(); i++) if (rd(projs[i], sn->alive).booleanize()) put(projs[i], 2);
	for (size_t i = n; i < R.size() && R[i].o.get_type() != Variant::NIL; i++) { R[i].o = Variant(); R[i].p = nullptr; }   // don't keep dead objects alive
	return int(n);
}

void KsInterpN::apply(double a) {
	for (size_t i = 0; i < n; i++) {
		Row &r = R[i];
		r.live = false;
		if (r.p) {
			KsProj *p = r.p;
			if (!p->alive) continue;
			r.was[0] = p->x; r.was[1] = p->y; r.was[2] = p->z;
			p->x = r.rx = r.cap[0] + (p->x - r.cap[0]) * a; p->y = r.cap[1] + (p->y - r.cap[1]) * a; p->z = r.rz = r.cap[2] + (p->z - r.cap[2]) * a;
			r.live = true; continue;
		}
		if (!rd(r.o, sn->alive).booleanize()) continue;
		for (int k = 0; k < FIELDS[r.kind]; k++) {
			const double s = rd(r.o, sn->f[k]), c = r.cap[k];
			const double v = k == 3 ? c + UtilityFunctions::wrapf(s - c, -3.1415926535897932384626433833, 3.1415926535897932384626433833) * a : c + (s - c) * a;
			r.was[k] = s; put_to(r.o, sn->f[k], v);
			if (k == 0) r.rx = v; else if (k == 2) r.rz = v;
		}
		r.live = true;
	}
}

void KsInterpN::restore() {
	for (size_t i = 0; i < n; i++) {
		Row &r = R[i];
		if (!r.live) continue;
		if (r.p) {
			if (r.p->x != r.rx || r.p->z != r.rz) continue;
			r.p->x = r.was[0]; r.p->y = r.was[1]; r.p->z = r.was[2]; continue;
		}
		if (double(rd(r.o, sn->f[0])) != r.rx || double(rd(r.o, sn->f[2])) != r.rz) continue;   // moved by someone else after apply: keep it
		for (int k = 0; k < FIELDS[r.kind]; k++) put_to(r.o, sn->f[k], r.was[k]);
	}
}
