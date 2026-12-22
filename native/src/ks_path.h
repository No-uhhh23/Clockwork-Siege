#pragma once
// GamePath (scripts/enemies/game_path.gd): its sampled arrays and at(), for the C++ steps. Read once a step per path.
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <algorithm>
#include "ks_world.h"

namespace godot {

struct KsPath {
	struct K { StringName L{ "L" }, STEP{ "STEP" }, n{ "n" }, ground{ "ground" }, x{ "x" }, z{ "z" }, y{ "y" }, tx{ "tx" }, tz{ "tz" }, cap{ "cap" }, lift{ "lift" }; };
	static K *k() { static K *p = nullptr; if (!p) p = new K(); return p; }
	static double clampd(double v, double a, double c) { return v < a ? a : (v > c ? c : v); }
	static double lerpd(double a, double b, double t) { return a + (b - a) * t; }
	double L = 0, STEP = 0.25; int n = 2; bool ground = false;
	PackedFloat32Array x, z, y, tx, tz, cap; PackedByteArray lift;
	void load(Object *p) {
		const K &S = *k();
		L = p->get(S.L); STEP = p->get(S.STEP); n = int(p->get(S.n)); ground = p->get(S.ground).booleanize();
		x = p->get(S.x); z = p->get(S.z); y = p->get(S.y); tx = p->get(S.tx); tz = p->get(S.tz); cap = p->get(S.cap); lift = p->get(S.lift);
	}
	struct Out { double x = 0, y = 0, z = 0, tx = 0, tz = 1; int lift = 0; };
	void at(double s, double lat, Out &o, const KsWorld &W) const {
		if (s > L) {
			at(L, lat, o, W);
			double d = s - L;
			o.x += o.tx * d; o.z += o.tz * d;
			o.y = W.height(o.x, o.z); o.lift = 0;
			return;
		}
		double ff = clampd(s, 0.0, L) / STEP;
		int i = std::min(n - 2, int(ff)); double t = ff - i;
		if (cap.size() == n) { double c = cap[i] + (double(cap[i + 1]) - cap[i]) * t; lat = clampd(lat, -c, c); }
		double ttx = lerpd(tx[i], tx[i + 1], t), ttz = lerpd(tz[i], tz[i + 1], t);
		o.x = lerpd(x[i], x[i + 1], t) - ttz * lat;
		o.z = lerpd(z[i], z[i + 1], t) + ttx * lat;
		int lifted = 0;
		if (lift.size() == n) lifted = lift[t < 0.5 ? i : i + 1];
		o.y = (ground && lifted == 0) ? W.height(o.x, o.z) : lerpd(y[i], y[i + 1], t);
		o.tx = ttx; o.tz = ttz; o.lift = lifted;
	}
};

} // namespace godot
