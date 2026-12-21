#pragma once
// KsFoeStep: Enemies.update's pass 1 (statuses, damage over time, speed, blockers, sounds, the wall; calls back into GDScript
// for damage, FX, sounds, bosses, blockers and battering) and pass 2 (scripts/enemies/enemies.gd _pass2) in C++: lane weave + the captain hunt, the road
// position (GamePath.at), heading, body pose, attack moves, the long-body ground lift and a split child's hop. Same maths and
// order as the GDScript (which stays as the reference and the fallback). Reads World's height grids itself; calls
// World.ground_y only where water or a bridge could change the answer. render() = Enemies.render's per-foe loop (KsHordeMesh slots).
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/dictionary.hpp>

namespace godot {

class KsFoeStep : public RefCounted {
	GDCLASS(KsFoeStep, RefCounted)
protected:
	static void _bind_methods();

public:
	PackedInt32Array pass1(const Array &list, double dt, double sim_t, bool freeze, Object *enemies, Object *castle, const Dictionary &csnap,
			Object *bosses, Object *cap, Array mv);
	void pass2(const Array &mv, double dt, Object *ctx, Object *world);
	Array pt();
	void render(const Array &list, const Dictionary &kinds, Object *view, double lod_k, bool cam_on, bool bosses_draw, Object *enemies);
};

} // namespace godot
