#pragma once
// KsShots: the shots of scripts/combat/combat.gd in C++: launching one (fire), a warrior's shot (Units.unit_shoot's bullets, arrows,
// orbs and rockets), every shot's step (step), the big-foe list (track_bigs) and drawing them (render). Same maths, same dice, same
// order as the GDScript, which stays the reference and the fallback. The rarer parts (rocks, tracers, wave rounds, bursts,
// hits, landing in the field) call back into Combat's GDScript. Without a KsFx (tests' stand-ins) homing, trails and big hulls do too.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include "ks_fx.h"
#include "ks_path.h"
#include "ks_proj.h"
#include "ks_rec.h"
#include <string>
#include <unordered_map>
#include <vector>

namespace godot {

class KsFoeStep;

class KsShots : public RefCounted {
	GDCLASS(KsShots, RefCounted)
	friend class KsTroops;
public:
	struct FV {   // a foe or a warrior (kept alive) with its own C++ fields within reach; r null: a test's stand-in, read by name
		Variant v; KsRec *r;
		FV(const Variant &p_v) : v(p_v), r(ks_rec(p_v)) {}
		operator const Variant &() const { return v; }
	};
private:
	Object *C = nullptr;          // Combat
	Object *Wn = nullptr;         // World
	KsWorld W;
	KsFoeStep *grid = nullptr;    // Enemies' C++ grid (null: Combat.near)
	KsFx *fx = nullptr;
	Variant foe_script;
	Array bigs, projs, pool;
	Dictionary ao;                // Combat._ao
	double big_r = 0.0;
	double hide_a = 1.0, hide_b = 1.0;   // what a ward, a mantlet or a shell leaves of the next blow (hurt -> land)
	std::vector<FV> big_v;        // bigs, looked up once (every shot asks where every one of them is)
	Object *E = nullptr, *Tw = nullptr;   // Enemies, Towers
	Variant tower_script;
	double now_s = 0, xp_mul = 1, xp_k = 1, vet_k = 1;   // the clock hits are throttled by; Tower.credit's shares, the same for a whole step
	struct PathC { Variant keep; KsPath p; };
	std::unordered_map<Object *, PathC> paths;
	struct Model { RID mm; int cap, n; };
	struct Kind { int model; bool glows; double gs; KsCol gc; };   // model -1: none, not drawn
	std::vector<Model> models;
	std::vector<Kind> kinds;
	std::unordered_map<std::string, int> model_of, kind_of;
	std::vector<int> ks;
	double gy(double x, double z) const { return W.ground_y(x, z); }
	Object *foe(const Variant &v) const;   // a real Foe, else null
	Dictionary hull(const FV &e);
	Vector3 hull_pt(const FV &e, double a, double l, double h);
	double center(const FV &e) const;
	Vector3 aim(const FV &e);
	Vector3 lead(const FV &e, double ox, double oy, double oz, double speed);
	KsProj *spawn(Ref<KsProj> &keep);
	void launch(KsProj *p, bool has_t, double tx, double ty, double tz, const Variant &dir, double tmin, double arc, double spread, const Variant &inherit, double life, double range);
	void home(KsProj *p, double dt);
	bool big_try(KsProj *p, const FV &e, double bx, double bz, double reach, double ox, double oy, double oz, double sy);
	void strike(KsProj *p, const FV &e, double hx, double hy, double hz);
	void credit(Object *t, const FV &e, double dealt);
	bool bare(const FV &e) const;
	double land(const FV &e, Object *t, const Variant &src, double amt, const String &dtype, double crit, double shred, bool dot, bool doom, Dictionary &opts, KsProj *p, double hx, double hy, double hz);
	void step(KsProj *p, double dt);

protected:
	static void _bind_methods();

public:
	void setup(Object *combat, const Array &projs, const Array &pool, const Dictionary &ao);
	void look(Object *world, Object *grid, const Variant &foe_script, Object *fx);
	void hits(Object *enemies, Object *towers, const Variant &tower_script, double now_s, double xp_mul, double xp_k, double vet_k);
	Variant hurt(const Variant &foe, double amt, const String &dtype, const Variant &src, const Dictionary &opts);
	void blows(const Array &foes, double dmg, const String &dtype, const Variant &src, const Variant &shred);
	int leap(const Dictionary &q);
	Array manuals() const;
	void splash_hurt(const Array &near, const Variant &direct, double x, double z, double r, double dmg, const String &dtype, const Variant &src, const Variant &shred, bool gnd);
	Array ray_hits(double ax, double ay, double az, double dx, double dz, double L, double w, double slope, const Array &bigs);
	void begin(Object *combat, Object *world, Object *grid, const Variant &foe_script, const Array &bigs, double big_r);
	Variant track(const Array &list, const Variant &foe_script, Object *combat);
	void step_one(Object *p, double dt);
	void run(double dt);
	Variant fire(const Dictionary &o);
	Vector3 aim_at(const Variant &e) { return aim(e); }
	int shoot(Object *u, Object *t, const Dictionary &R0, const Dictionary &T, const Dictionary &fxd, bool detect, const Dictionary &spd, Object *units);
	void draw();
};

} // namespace godot
