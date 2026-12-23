#pragma once
#include "ks_proj.h"
#include "ks_rec.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <vector>

namespace godot {

// KsInterp's three loops (scripts/game/interp.gd): foes, troops and shots drawn between their last two steps
class KsInterpN : public RefCounted {
	GDCLASS(KsInterpN, RefCounted)
	struct Row { Variant o; KsProj *p; KsRec *rec = nullptr; int kind; bool live; double cap[5], was[5], rx, rz; };   // cap: x, y, z, yaw, dist before the last step; was: the sim's own, while drawn
	std::vector<Row> R;
	size_t n = 0;
	void put(const Variant &o, int kind);

protected:
	static void _bind_methods();

public:
	int capture(const Array &foes, const Array &units, const Array &projs);
	void apply(double a);
	void restore();
	void clear() { R.clear(); n = 0; }
};

} // namespace godot
