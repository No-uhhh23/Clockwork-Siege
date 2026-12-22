#pragma once
// KsTroops: the loops of scripts/units/units.gd that grow with the number of barracks troops (Units.separate, and solid_push
// for a Unit). Same maths, same order as the GDScript versions, which stay the reference and the fallback.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <vector>

namespace godot {

class KsTroops : public RefCounted {
	GDCLASS(KsTroops, RefCounted)
protected:
	static void _bind_methods();
	struct Solid { double x, z, r; };
	std::vector<Solid> solids;
	double wall_r = -1.0, outer_r = 0.0;

public:
	void separate(const Array &list, Object *cu, Object *units, bool cap_on, double cx, double cz, double cr);
	void set_solids(const PackedFloat64Array &a, double p_wall_r, double p_outer_r);
	bool push(Object *u, double r);
};

} // namespace godot
