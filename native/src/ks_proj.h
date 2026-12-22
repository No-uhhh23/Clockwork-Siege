#pragma once
// KsProj: one shot in flight, the fields of Combat.Proj (scripts/combat/combat.gd) kept in C++. GDScript reads and writes them as
// properties of the same names; KsShots reads them directly (every shot's step used to spend most of its time fetching fields).
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/callable.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/vector3.hpp>

namespace godot {

#define KS_PROJ_FIELDS(X) \
	X(bool, alive, BOOL, false) \
	X(double, x, FLOAT, 0) X(double, y, FLOAT, 0) X(double, z, FLOAT, 0) X(double, vx, FLOAT, 0) X(double, vy, FLOAT, 0) X(double, vz, FLOAT, 0) \
	X(double, tx, FLOAT, 0) X(double, ty, FLOAT, 0) X(double, tz, FLOAT, 0) X(double, T, FLOAT, 0) \
	X(Variant, src, NIL, Variant()) X(Variant, target, NIL, Variant()) \
	X(double, dmg, FLOAT, 0) X(String, dtype, STRING, "pierce") X(double, speed, FLOAT, 40) X(int64_t, pierce, INT, 1) X(double, homing, FLOAT, 0) \
	X(double, splash, FLOAT, 0) X(double, splash_frac, FLOAT, 1) X(Dictionary, fx, DICTIONARY, Dictionary()) X(Dictionary, st, DICTIONARY, Dictionary()) \
	X(double, life, FLOAT, 3) X(double, ttl, FLOAT, 0) X(double, grav, FLOAT, 0) X(double, hs, FLOAT, 1) X(Dictionary, hit, DICTIONARY, Dictionary()) \
	X(bool, shell, BOOL, false) X(bool, ground, BOOL, false) X(Variant, crit, NIL, Variant()) X(bool, manual, BOOL, false) X(bool, weak, BOOL, false) \
	X(Variant, trail, NIL, Variant()) X(Variant, tracer, NIL, Variant()) X(double, spin_a, FLOAT, 0) X(double, spin_v, FLOAT, 0) X(double, trail_t, FLOAT, 0) \
	X(double, radius, FLOAT, 0.25) X(Variant, cluster, NIL, Variant()) X(bool, is_child, BOOL, false) X(Variant, end_blast, NIL, Variant()) X(Variant, line_zap, NIL, Variant()) \
	X(bool, top_attack, BOOL, false) X(int64_t, dive, INT, 0) X(double, wob, FLOAT, 0) X(double, scl, FLOAT, 1) X(double, hug, FLOAT, 0) \
	X(double, stuck_t, FLOAT, 0) X(int64_t, bounce, INT, 0) X(Variant, land, NIL, Variant()) X(bool, pinned, BOOL, false) \
	X(bool, tumble, BOOL, false) X(Vector3, tax, VECTOR3, Vector3(0, 1, 0)) X(Variant, ao_e, NIL, Variant()) X(Vector3, ao, VECTOR3, Vector3()) \
	X(Callable, on_burst, CALLABLE, Callable()) X(Variant, wave, NIL, Variant()) X(Dictionary, wave_hit, DICTIONARY, Dictionary())

class KsProj : public RefCounted {
	GDCLASS(KsProj, RefCounted)
protected:
	static void _bind_methods();

public:
#define X(T, N, V, D) \
	T N = D; \
	T get_##N() const { return N; } \
	void set_##N(const T &p_v) { N = p_v; }
	KS_PROJ_FIELDS(X)
#undef X
	String kind, look;
	String get_kind() const { return kind; }
	void set_kind(const String &p_v) { kind = p_v; mk = -1; }
	String get_look() const { return look; }
	void set_look(const String &p_v) { look = p_v; mk = -1; }
	int plain = -1;   // KsShots::strike: 1 = nothing special happens where it hits, 2 = ... but its effects are to be laid on; 0 = Combat.hit_enemy's
	int mk = -1;   // KsShots' number for its model (kind or look), found at the first draw
};

} // namespace godot
