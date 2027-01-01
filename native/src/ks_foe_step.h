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
#include <unordered_map>
#include <vector>
#include "ks_rec.h"
#include "ks_world.h"

namespace godot {

class KsFoeStep : public RefCounted {
	GDCLASS(KsFoeStep, RefCounted)
	// the grid (Enemies.GRID_*): entries in insert order, each cell a list of entry indices
	static constexpr double GCS = 4.0, GX0 = -172.0, GZ0 = -172.0;
	static constexpr int GW = 86, GH = 86;
	std::vector<Variant> g_var;           // the same, as Variants
	std::vector<double> g_drad, g_dctr;   // def.rad and def.center, looked up when a shot first comes near
	Array g_keep;                         // the foes inserted (kept referenced while in the grid)
	std::vector<Object *> g_obj;
	std::vector<KsRec *> g_rec;           // their C++ halves (null: a stand-in without one)
	std::unordered_map<Object *, double> g_road;
	double road(int k);
	double kf(int k, const KsKey &n) const;
	bool kb(int k, const KsKey &n) const;
	KsWorld gw; PackedFloat64Array lay;   // the land of the last step, the asking tower's mount (find)
	bool lays(int k, const double *L);
	std::vector<double> g_rad;
	std::vector<std::vector<int>> g_cell;
	std::vector<int> g_used;
	void cand(double x, double z, double r, std::vector<int> &out);
protected:
	static void _bind_methods();
	Object *dots = nullptr;               // KsShots while its blows count (Enemies._hurt): a tower's burning, venom and bleeding goes straight there

public:
	int best(double x, double z, double rng, int md, bool detect, bool ground_only, const Variant &exclude, double min_r, bool inner, Object *aim);
	// for KsShots: the foes round a shot's step, with where they stand
	struct Near { int k; double x, z; };
	void near(double x, double z, double r, std::vector<Near> &out);
	const Variant &at(int k) const { return g_var[k]; }
	double def_rad(int k);
	double def_ctr(int k);
	Variant find_plain(double x, double z, double rng, int md, bool detect, const Variant &exclude);   // md: 0 first, 1 last, 2 strong, 3 close
	static int mode_of(const String &mode);
	PackedInt32Array pass1(const Array &list, double dt, double sim_t, bool freeze, Object *enemies, Object *castle, const Dictionary &csnap,
			Object *bosses, Object *cap, Array mv);
	void pass2(const Array &mv, double dt, Object *ctx, Object *world);
	Array pt();
	// Enemies' spatial grid and its queries (Enemies.in_radius / find): same cells, same insert order, same tests.
	void set_dots(Object *o) { dots = o; }
	void grid_build(const Array &mv);
	Array siege_due(const Array &mv, double dt, bool towers);
	Array in_radius(double x, double z, double r);
	Array firsts(double x, double z, double rng, int k, bool detect, const Dictionary &exclude);
	Array nearest_n(double x, double z, double r, int n, const Variant &exclude, bool detect);
	Variant find(double x, double z, double rng, const String &mode, const Dictionary &opts);
	void render_units(const Array &list, const Dictionary &kinds, Object *view, double lod_k, bool cam_on, bool held, double now, Object *cap_unit, double sword_sc, const Dictionary &gait, Object *units);
	void render(const Array &list, const Dictionary &kinds, Object *view, double lod_k, bool cam_on, bool bosses_draw, Object *enemies);
};

} // namespace godot
