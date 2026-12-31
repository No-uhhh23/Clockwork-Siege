#pragma once
// KsTroops: the loops of scripts/units/units.gd that grow with the number of barracks troops (Units.separate, and solid_push
// for a Unit, and _think: one warrior's step up to its blows). Same maths, same order as the GDScript versions, which stay the reference and the fallback.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include "ks_shots.h"
#include "ks_world.h"
#include <unordered_map>
#include <vector>

namespace godot {

class KsTroops : public RefCounted {
	GDCLASS(KsTroops, RefCounted)
protected:
	static void _bind_methods();
	struct Solid { double x, z, r; };
	std::vector<Solid> solids;
	double wall_r = -1.0, outer_r = 0.0;
	// one step's world (set_solids) and one squad's numbers (squad)
	struct River { double nx, nz, d, a1, f1, p1, a2, f2, p2, w; };
	struct Lake { double x, z, r; };
	struct Path { PackedFloat32Array x, z, tx, tz, cap; double L = 0, STEP = 0.25; int n = 2; };
	KsWorld W;
	std::vector<River> rivers;
	std::vector<Lake> lakes;
	std::unordered_map<Object *, Path> paths;
	Object *units = nullptr, *enemies = nullptr;
	struct Squad {
		double cx, cz, r0, rate, u_rate, reach, reach_in, aoe, standoff, spd_k, r_range, r_spin, medic, cap_x, cap_z;
		int block, lead;   // lead: whom the squad follows (0 nobody, 1 the captain, 2 his rally point, 3 a royal order)
		double lx, lz, lyaw, plot;   // that point, the captain's facing, the plot's number
		bool cap_near, ranged, volley_kind, volley, busy;
	} Q = {};
	// the squad's weapon: its tower, numbers, unit type, the tower's effects (weapon(); shots null: GDScript shoots and strikes)
	struct Arms { KsShots *shots = nullptr; Object *t = nullptr; Dictionary R, T, fx, spd; bool detect = false; double rate = 1; } A;
	bool wet(double x, double z) const;
	double reach_of(Object *e, double arm) const;

public:
	void separate(const Array &list, Object *cu, Object *units, bool cap_on, double cx, double cz, double cr);
	void set_solids(const PackedFloat64Array &a, double p_wall_r, double p_outer_r, Object *world, Object *p_units, Object *p_enemies);
	void squad(const PackedFloat64Array &a);
	void weapon(Object *shots, Object *t, const Variant &R, const Dictionary &T, const Dictionary &fx, bool detect, const Dictionary &spd);
	int think(Object *u, double dt);
	bool push(Object *u, double r);
};

} // namespace godot
