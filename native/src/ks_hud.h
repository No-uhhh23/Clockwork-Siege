#pragma once
// KsHud: the three loops over every foe that the screen and the music need (the radar's scan and its dots, which foes get a life bar, the horde's
// weight for the score). Same results as the GDScript beside each call, which stays as the reference and for a list holding a stand-in.
#include <godot_cpp/classes/canvas_item.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>

namespace godot {

class KsHud : public RefCounted {
	GDCLASS(KsHud, RefCounted)
protected:
	static void _bind_methods();

public:
	static Array scan(const Array &list, const PackedFloat64Array &view, const Dictionary &weights, double wb, double ww, int parts, double cell, int least, bool detect, bool hunting);
	static void dots(CanvasItem *on, const Array &foes, const PackedFloat64Array &view, double R0, bool detect);
	static Array bars(const Array &list, const PackedFloat64Array &eye, double far2, double hurt, double ref, int most);
	static Array weigh(const Array &list, double edge2, const Dictionary &weights);
};

} // namespace godot
