#pragma once
// KsCrowd: the foe-against-foe half of Crowd.update (scripts/units/crowd.gd, V6.2 batch 30-32) in C++.
// Same maths, same order, same float32 storage as the GDScript version; crowd.gd calls step_foes() when the
// extension is loaded and then runs its own troop / captain sections on the arrays from state().
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <vector>

namespace godot {

class KsCrowd : public RefCounted {
	GDCLASS(KsCrowd, RefCounted)
protected:
	static void _bind_methods();

public:
	int n = 0;
	int pairs = 0;
	Object *enemies = nullptr;   // for _cache_def on a foe whose def changed
	std::vector<Object *> E;
	std::vector<float> ax, az, bx, bz, r, m, top, x0, x1, z0, z1, pdx, pdz;
	std::vector<int> by;
	// per-body snapshot of the foe fields the pair loop reads
	std::vector<double> fy, tanx, tanz, v, v_want, press_t, stun_t, stagger_t;   // read as GDScript reads them (doubles)
	std::vector<double> follow_v, herd_v;   // doubles on the foe (GDScript floats)
	std::vector<uint8_t> boss, at_wall, blocked;
	std::vector<int64_t> uid;
	std::vector<std::pair<float, int>> order;

	int step_foes(const Array &list, double dt, Object *p_enemies);
	void step_troops(const Array &list, Object *cu);
	Array state() const;
	int get_pairs() const { return pairs; }

	void body(int i, Object *e);
	void follow(int F, int L, double nx, double nz, double dd, double mm);
	void shove(Object *e, double dx, double dz, int held_by, int bi);
};

} // namespace godot
