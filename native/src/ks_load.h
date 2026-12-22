#pragma once
// KsLoad: the heavy maths behind a map's load in C++ (World._build_grid, Nav.build, Meadow.build, KsLook.lut). Same maths and
// order as the GDScript, which stays the reference and the fallback; tests/load_test.gd compares both on every realm, bit for bit.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/vector3.hpp>

namespace godot {

class KsLoad : public RefCounted {
	GDCLASS(KsLoad, RefCounted)

protected:
	static void _bind_methods();

public:
	// KsLook.lut: one RGBA8 slice (N x N) per blue step
	Array lut(const PackedFloat32Array &lin, double sat, double con, const Vector3 &tint, const Vector3 &lift);
	// World._build_grid: the mesh arrays (Mesh.ARRAY_MAX long); far_r > 0 cuts the last ring to a circle
	Array grid(const PackedFloat32Array &H, const PackedByteArray &C, int n, double x0, double S, double ein, double far_r, double rough);
	// World._build_grid: normal.y of every terrain point
	PackedFloat32Array grid_ny(const PackedFloat32Array &H, int n, double S);
	// Nav.build: [blocked, clr, [three distance fields]]
	Array nav(Object *world, const Dictionary &map, double r_lim, double wall, int64_t map_seed);
	// Meadow.build: colour + growth of every terrain point (RGBA8)
	PackedByteArray meadow(Object *world, const PackedByteArray &C, const PackedFloat32Array &ny, int n, double k, int64_t seed, double r_castle);
	// Meadow._clumps: n clumps as a MultiMesh buffer (identity transform + custom data); skip = numbers already drawn
	PackedFloat32Array scatter(int64_t seed, int skip, int n, double tile);
};

} // namespace godot
