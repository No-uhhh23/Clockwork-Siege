#pragma once
// KsShots: Combat.update's per-shot step (scripts/combat/combat.gd step) and its big-foe list (track_bigs) in C++. Same maths
// and order as the GDScript, which stays the reference and the fallback. The rarer parts (homing onto anything but a plain
// foe, rocks, trails, tracers, wave rounds, bursts, hits, big hulls, landing in the field) call back into Combat's GDScript.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>

namespace godot {

class KsFoeStep;

class KsShots : public RefCounted {
	GDCLASS(KsShots, RefCounted)
	Object *C = nullptr;          // Combat
	Object *Wn = nullptr;         // World
	struct KsWorld *Wd = nullptr;
	KsFoeStep *grid = nullptr;    // Enemies' C++ grid (null: Combat.near)
	Variant foe_script;
	Array bigs;
	double big_r = 0.0;
	double gy(double x, double z) const;

protected:
	static void _bind_methods();

public:
	~KsShots();
	void begin(Object *combat, Object *world, Object *grid, const Variant &foe_script, const Array &bigs, double big_r);
	Variant track(const Array &list, const Variant &foe_script, Object *combat);
	void step(Object *p, double dt);
};

} // namespace godot
