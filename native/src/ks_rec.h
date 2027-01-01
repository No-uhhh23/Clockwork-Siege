#pragma once
// KsFoe / KsUnit: the fields of Foe (scripts/enemies/foe.gd) and Unit (scripts/units/unit.gd) that the C++ steps read, kept in C++.
// The GDScript classes extend these, so GDScript uses them as before (a little slower: ~45 ns a read instead of ~18), and the C++
// reads them straight from memory (~1 ns instead of ~35), which is where most of a surge's step used to go.
// KsKey: a field's name that also knows its place in both classes. ks_f / ks_b / ks_v / ks_set take any object: a foe's or warrior's
// own field directly, everything else (paths, towers, a test's stand-in) through Object::get / set.
// A new field that C++ should read: add it here (with its starting value) instead of in the .gd.
#include <typeinfo>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/string.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <godot_cpp/variant/vector3.hpp>
#include <cmath>
#include <cstdint>
#include <type_traits>

namespace godot {

inline PackedFloat32Array ks_zeros(int n) { PackedFloat32Array a; a.resize(n); a.fill(0.0f); return a; }
#define KS_ARR3 Array::make(0.0, 0.0, 0.0)

#define KS_FOE_FIELDS(X) \
	X(int64_t, uid, INT, 0) X(String, id, STRING, String()) X(Dictionary, def, DICTIONARY, Dictionary()) X(String, size, STRING, "M") X(Variant, path, NIL, Variant()) \
	X(double, s, FLOAT, 0.0) X(double, lane, FLOAT, 0.0) X(double, lane0, FLOAT, 0.0) X(bool, alive, BOOL, true) X(bool, boss, BOOL, false) \
	X(bool, warlord, BOOL, false) X(bool, brute, BOOL, false) X(int64_t, heart_boss, INT, 0) X(double, scale, FLOAT, 1.0) X(double, hp, FLOAT, 1.0) \
	X(double, max_hp, FLOAT, 1.0) X(double, hp_mul, FLOAT, 1.0) X(double, spd_mul, FLOAT, 1.0) X(double, plates, FLOAT, 0.0) X(double, plate_max, FLOAT, 0.0) \
	X(int64_t, hide, INT, 0) X(double, dmg_taken_mul, FLOAT, 1.0) X(double, hurt_t, FLOAT, -99.0) X(double, last_hit_t, FLOAT, 0.0) \
	X(Variant, last_src, NIL, Variant()) X(String, die_type, STRING, String()) X(bool, untargetable, BOOL, false) X(double, slow_t, FLOAT, 0.0) \
	X(double, slow_mul, FLOAT, 1.0) X(double, stun_t, FLOAT, 0.0) X(double, stagger_t, FLOAT, 0.0) X(double, burn_t, FLOAT, 0.0) X(double, burn_dps, FLOAT, 0.0) \
	X(Variant, burn_src, NIL, Variant()) X(double, mark_t, FLOAT, 0.0) X(double, mark_amt, FLOAT, 0.0) X(double, poison_t, FLOAT, 0.0) \
	X(double, poison_dps, FLOAT, 0.0) X(Variant, poison_src, NIL, Variant()) X(double, bleed_n, FLOAT, 0.0) X(double, bleed_t, FLOAT, 0.0) \
	X(double, bleed_per, FLOAT, 0.0) X(Variant, bleed_src, NIL, Variant()) X(double, bleed_hemo, FLOAT, 0.0) X(double, rot_n, FLOAT, 0.0) X(double, rot_t, FLOAT, 0.0) \
	X(double, rot_per, FLOAT, 0.0) X(Variant, rot_src, NIL, Variant()) X(double, doom_t, FLOAT, 0.0) X(double, doom_acc, FLOAT, 0.0) X(double, doom_frac, FLOAT, 0.5) \
	X(Variant, doom_src, NIL, Variant()) X(Array, t_ast, ARRAY, Array()) X(double, kb_v, FLOAT, 0.0) X(double, kb_heat, FLOAT, 0.0) X(double, reveal_t, FLOAT, 0.0) \
	X(double, charm_t, FLOAT, 0.0) X(double, charm_tick, FLOAT, 0.0) X(double, haste_t, FLOAT, 0.0) X(bool, smoke, BOOL, false) X(double, smoke_until, FLOAT, 0.0) \
	X(double, unwind, FLOAT, 0.0) X(bool, frenzy, BOOL, false) X(bool, kite, BOOL, false) X(bool, train, BOOL, false) X(bool, flanker, BOOL, false) \
	X(int64_t, big, INT, 0) X(double, tuck_t, FLOAT, 0.0) X(double, tuck_cd, FLOAT, 0.0) X(double, tuck, FLOAT, 0.0) X(double, mech_t, FLOAT, 1.0) \
	X(double, hop_t, FLOAT, 0.0) X(double, hop_cd, FLOAT, 1.0) X(double, burst_t, FLOAT, 0.0) X(double, burst_cd, FLOAT, 2.0) X(double, dive_t, FLOAT, 0.0) \
	X(double, dive_cd, FLOAT, 0.0) X(Dictionary, bombed, DICTIONARY, Dictionary()) X(Variant, blocker, NIL, Variant()) X(double, block_t, FLOAT, 0.0) \
	X(double, u_atk_t, FLOAT, 0.0) X(bool, at_wall, BOOL, false) X(double, wall_t, FLOAT, 0.0) X(double, wall_off, FLOAT, 0.5) X(double, thrust_t, FLOAT, 0.0) \
	X(bool, past_outer, BOOL, false) X(Variant, outer_sec, NIL, Variant()) X(bool, in_hole, BOOL, false) X(double, hole_k, FLOAT, 0.0) X(double, press_t, FLOAT, 0.0) \
	X(double, x, FLOAT, 0.0) X(double, y, FLOAT, 0.0) X(double, z, FLOAT, 0.0) X(double, yaw, FLOAT, 0.0) X(double, pitch, FLOAT, 0.0) X(double, roll, FLOAT, 0.0) \
	X(double, dist, FLOAT, 0.0) X(double, phase, FLOAT, 0.0) X(double, age, FLOAT, 0.0) X(double, spawn_t, FLOAT, 0.0) X(double, flash, FLOAT, 0.0) \
	X(double, v, FLOAT, 0.0) X(double, v_prev, FLOAT, 0.0) X(double, v_want, FLOAT, 0.0) X(Dictionary, gait, DICTIONARY, Dictionary()) X(double, flank, FLOAT, 0.0) \
	X(double, w_ph, FLOAT, 0.0) X(double, w_hz, FLOAT, 0.2) X(double, g_ph, FLOAT, 0.0) X(double, lean, FLOAT, 0.0) X(double, bend, FLOAT, 0.0) \
	X(double, bend_k, FLOAT, 0.15) X(double, pitch_a, FLOAT, 0.0) X(double, recoil, FLOAT, 0.0) X(double, lunge_t, FLOAT, 0.0) X(double, lunge_cd, FLOAT, 1.0) \
	X(double, hunt_r, FLOAT, 0.0) X(double, hmx, FLOAT, NAN) X(double, hmz, FLOAT, NAN) X(double, vxs, FLOAT, 0.0) X(double, vzs, FLOAT, 0.0) X(double, tx, FLOAT, NAN) \
	X(double, tz, FLOAT, NAN) X(double, sep, FLOAT, 0.0) X(double, cdx, FLOAT, 0.0) X(double, cdz, FLOAT, 0.0) X(double, follow_v, FLOAT, INFINITY) \
	X(double, herd_v, FLOAT, 0.0) X(bool, crowd_v, BOOL, false) X(double, tw_t, FLOAT, 0.0) X(double, tw, FLOAT, 0.0) X(double, tw_dir, FLOAT, 1.0) \
	X(double, tw_y, FLOAT, 0.0) X(double, atk_y, FLOAT, 0.0) X(String, atk_m, STRING, String()) X(double, atk_t, FLOAT, 1.0) X(double, atk_dir, FLOAT, 1.0) \
	X(bool, tele_w, BOOL, false) X(double, rear_t, FLOAT, 0.0) X(double, flinch, FLOAT, 0.0) X(double, flinch_dir, FLOAT, 1.0) X(double, step_acc, FLOAT, 0.0) \
	X(double, voice_t, FLOAT, 3.0) X(double, em_x, FLOAT, 0.0) X(double, em_y, FLOAT, 0.0) X(double, em_z, FLOAT, 0.0) X(double, em_t, FLOAT, 1.0) \
	X(double, em_d, FLOAT, 0.0) X(double, em_h, FLOAT, 0.0) X(double, fl_t, FLOAT, 0.0) X(int64_t, lod, INT, 0) X(Dictionary, _hull, DICTIONARY, Dictionary()) \
	X(Variant, _hdef, NIL, Variant()) X(double, _hsc, FLOAT, -1.0) X(bool, _hboss, BOOL, false) X(bool, _hbig, BOOL, false) X(Variant, _cdef, NIL, Variant()) \
	X(Dictionary, _tr, DICTIONARY, Dictionary()) X(double, _rad, FLOAT, 1.0) X(double, _center, FLOAT, 0.6) X(double, _crad, FLOAT, 0.8) X(double, _len, FLOAT, 2.0) \
	X(String, _len_sz, STRING, String()) X(double, _spd, FLOAT, 0.0) X(bool, _shell, BOOL, false) X(String, _fam, STRING, String()) X(bool, _regen, BOOL, false) \
	X(int64_t, _mech, INT, 0) X(bool, _burst, BOOL, false) X(bool, _hopper, BOOL, false) X(bool, _charger, BOOL, false) X(Array, _atk_style, ARRAY, KS_ARR3) \
	X(Variant, _under, NIL, Variant()) X(double, _under_len, FLOAT, 0.0) X(double, _sp, FLOAT, 0.0) X(PackedFloat32Array, _lg, PACKED_FLOAT32_ARRAY, ks_zeros(8)) \
	X(double, _lx, FLOAT, INFINITY) X(double, _lz, FLOAT, INFINITY) X(double, _lyaw, FLOAT, 0.0) X(double, _lsc, FLOAT, 0.0) \
	X(double, fx_fl, FLOAT, 0.0) X(double, fx_t, FLOAT, -9.0) X(double, siege_t, FLOAT, 2.0) X(bool, _siege, BOOL, false)

#define KS_UNIT_FIELDS(X) \
	X(String, type, STRING, String()) X(int64_t, slot, INT, 0) X(double, x, FLOAT, 0.0) X(double, y, FLOAT, 0.0) X(double, z, FLOAT, 0.0) X(double, yaw, FLOAT, 0.0) \
	X(bool, alive, BOOL, true) X(double, hp, FLOAT, 1.0) X(double, max_hp, FLOAT, 1.0) X(Array, held, ARRAY, Array()) X(double, atk_cd, FLOAT, 0.0) \
	X(double, lunge_t, FLOAT, 0.0) X(double, hurt_t, FLOAT, 0.0) X(double, stand_t, FLOAT, 0.0) X(Variant, target, NIL, Variant()) X(double, home_x, FLOAT, 0.0) \
	X(double, home_z, FLOAT, 0.0) X(Variant, home_yaw, NIL, Variant()) X(double, spawn_t, FLOAT, 0.0) X(int64_t, attacks, INT, 0) X(double, leap_t, FLOAT, 0.0) \
	X(double, bob, FLOAT, 0.0) X(double, knock_t, FLOAT, 0.0) X(double, ranged_cd, FLOAT, 0.0) X(bool, dead, BOOL, false) X(double, death_t, FLOAT, 0.0) \
	X(bool, cap, BOOL, false) X(Vector3, tint, VECTOR3, Vector3(1, 1, 1)) X(double, vx, FLOAT, 0.0) X(double, vz, FLOAT, 0.0) X(double, pace, FLOAT, -1.0) \
	X(double, pat_t, FLOAT, 0.0) X(double, pat_x, FLOAT, NAN) X(double, pat_z, FLOAT, NAN) X(double, vault_y, FLOAT, 0.0) X(bool, vaulting, BOOL, false) \
	X(double, spin_k, FLOAT, 0.0) X(double, fire_t, FLOAT, 0.0) X(int64_t, hand_n, INT, 0) X(int64_t, sfx_n, INT, 0) X(double, r, FLOAT, 0.0) \
	X(double, t_spd, FLOAT, 0.0) X(double, t_scl, FLOAT, 1.0) X(bool, t_arms, BOOL, false) X(double, dir, FLOAT, 1.0) X(double, arc, FLOAT, 0.0) \
	X(double, gv, FLOAT, 0.0) X(double, gw, FLOAT, 0.0) X(double, gd, FLOAT, 0.0) X(double, ph, FLOAT, -1.0) X(int64_t, lod, INT, 0) X(double, _gt, FLOAT, NAN) \
	X(double, _gx, FLOAT, NAN) X(double, _gz, FLOAT, NAN) X(double, _lx, FLOAT, NAN) X(double, _lz, FLOAT, NAN)

enum KsTy : uint8_t { KT_NONE, KT_DBL, KT_BOOL, KT_INT, KT_STR, KT_VAR, KT_DICT, KT_ARR, KT_VEC3, KT_PF32 };

class KsRec : public RefCounted {
	GDCLASS(KsRec, RefCounted)
protected:
	static void _bind_methods() {}

public:
	int ks_kind = -1;   // 0 a foe, 1 a warrior: which place of a KsKey is its own
};

#define KS_REC_FIELD(T, N, V, D) \
	T N = D; \
	T get_##N() const { return N; } \
	void set_##N(const T &p_v) { N = p_v; }

class KsFoe : public KsRec {
	GDCLASS(KsFoe, KsRec)
protected:
	static void _bind_methods();

public:
	KsFoe() { ks_kind = 0; }
	KS_FOE_FIELDS(KS_REC_FIELD)
};

class KsUnit : public KsRec {
	GDCLASS(KsUnit, KsRec)
protected:
	static void _bind_methods();

public:
	KsUnit() { ks_kind = 1; }
	KS_UNIT_FIELDS(KS_REC_FIELD)
};
#undef KS_REC_FIELD

struct KsKey {
	StringName n;
	int32_t at[2] = { -1, -1 };
	KsTy ty[2] = { KT_NONE, KT_NONE };
	KsKey(const char *name);
	operator const StringName &() const { return n; }
};

// nearly every object asked about is exactly a foe or a warrior: told by its type, ten times cheaper than a dynamic_cast (which was a quarter of a foe's cost)
inline KsRec *ks_rec(Object *o) {
	if (!o) return nullptr;
	const std::type_info *t = &typeid(*o);
	return t == &typeid(KsFoe) || t == &typeid(KsUnit) ? static_cast<KsRec *>(o) : dynamic_cast<KsRec *>(o);
}
inline KsRec *ks_rec(const Variant &v) { return v.get_type() == Variant::OBJECT ? ks_rec((Object *)v) : nullptr; }

template <class T> inline T &ks_at(KsRec *r, int32_t at) { return *reinterpret_cast<T *>(reinterpret_cast<char *>(r) + at); }

Variant ks_get_var(KsRec *r, const KsKey &k);                      // any field as a Variant
void ks_set_var(KsRec *r, const KsKey &k, const Variant &v);
inline bool ks_own(KsRec *r, const KsKey &k) { return r && k.at[r->ks_kind] >= 0; }

// the field as a number / a truth value
inline double ks_f(KsRec *r, const KsKey &k) {
	const int32_t at = k.at[r->ks_kind];
	switch (k.ty[r->ks_kind]) {
		case KT_DBL: return ks_at<double>(r, at);
		case KT_BOOL: return ks_at<bool>(r, at) ? 1.0 : 0.0;
		case KT_INT: return double(ks_at<int64_t>(r, at));
		default: return double(ks_get_var(r, k));
	}
}
inline bool ks_b(KsRec *r, const KsKey &k) {
	const int32_t at = k.at[r->ks_kind];
	switch (k.ty[r->ks_kind]) {
		case KT_BOOL: return ks_at<bool>(r, at);
		case KT_DBL: return ks_at<double>(r, at) != 0.0;
		case KT_INT: return ks_at<int64_t>(r, at) != 0;
		default: return ks_get_var(r, k).booleanize();
	}
}
template <class V> inline void ks_put(KsRec *r, const KsKey &k, const V &v) {
	if constexpr (std::is_arithmetic_v<V>) {
		const int32_t at = k.at[r->ks_kind];
		switch (k.ty[r->ks_kind]) {
			case KT_DBL: ks_at<double>(r, at) = double(v); return;
			case KT_BOOL: ks_at<bool>(r, at) = v != V(0); return;
			case KT_INT: ks_at<int64_t>(r, at) = int64_t(v); return;
			default: break;
		}
	}
	ks_set_var(r, k, Variant(v));
}

inline double ks_f(Object *o, const KsKey &k) { KsRec *r = ks_rec(o); return ks_own(r, k) ? ks_f(r, k) : double(o->get(k.n)); }
inline bool ks_b(Object *o, const KsKey &k) { KsRec *r = ks_rec(o); return ks_own(r, k) ? ks_b(r, k) : o->get(k.n).booleanize(); }
inline Variant ks_v(Object *o, const KsKey &k) { KsRec *r = ks_rec(o); return ks_own(r, k) ? ks_get_var(r, k) : o->get(k.n); }
template <class V> inline void ks_set(Object *o, const KsKey &k, const V &v) {
	KsRec *r = ks_rec(o);
	if (ks_own(r, k)) ks_put(r, k, v); else o->set(k.n, v);
}

} // namespace godot
