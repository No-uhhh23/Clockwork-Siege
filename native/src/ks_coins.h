#pragma once
// KsCoin: one coin or gem on the field (Loot.Coin's fields, kept in C++), and KsCoins: Loot's loops over all of them
// (scripts/meta/loot.gd _tick, render, drop_coins' search). They lie there all wave, up to Loot.COIN_CAP of them, so the cost
// grows with the length of a battle. Same maths and order as the GDScript, which stays the reference and the fallback.
#include <godot_cpp/classes/multi_mesh.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include "ks_world.h"
#include <vector>

namespace godot {

#define KS_PROP(T, N) \
	T get_##N() const { return N; } \
	void set_##N(T p_v) { N = p_v; }

class KsCoin : public RefCounted {
	GDCLASS(KsCoin, RefCounted)
protected:
	static void _bind_methods();

public:
	double x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, v = 0, t = 0, ph = 0;
	int64_t st = 0;
	bool half = false;
	int gem_i = -1;   // its place in Loot.GEMS (-1: a coin)
	Variant tgt;
	String gem;
	KS_PROP(double, x) KS_PROP(double, y) KS_PROP(double, z) KS_PROP(double, vx) KS_PROP(double, vy) KS_PROP(double, vz)
	KS_PROP(double, v) KS_PROP(double, t) KS_PROP(double, ph) KS_PROP(int64_t, st) KS_PROP(bool, half) KS_PROP(Variant, tgt)
	String get_gem() const { return gem; }
	void set_gem(const String &p);
};

class KsCoins : public RefCounted {
	GDCLASS(KsCoins, RefCounted)
	KsWorld W;
	PackedFloat32Array buf, gbuf[4];
	std::vector<KsCoin *> L;   // the coins of Loot.coins, in its order (reading an Array element back into its object costs more than the coin's step)
	void sync(const Array &coins);
	void put(float *b, double s, double a, double x, double y, double z);

protected:
	static void _bind_methods();

public:
	void forget() { L.clear(); }
	void tick(Array coins, double dt, Object *loot, Object *world, const PackedFloat64Array &mags, const Array &owners, Object *cap);
	Object *nearest(const Array &coins, double x, double z);
	Array draw(const Array &coins, double T, const Ref<MultiMesh> &coin_mm, const Array &gem_mm, int coin_cap, int gem_cap, Object *fx, const Array &glow);
};

} // namespace godot
