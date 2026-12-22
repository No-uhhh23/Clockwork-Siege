#include "ks_coins.h"
#include "ks_fx.h"
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

using namespace godot;

#define KS_BIND(C, T, N) \
	ClassDB::bind_method(D_METHOD("get_" #N), &C::get_##N); \
	ClassDB::bind_method(D_METHOD("set_" #N, "v"), &C::set_##N); \
	ADD_PROPERTY(PropertyInfo(T, #N), "set_" #N, "get_" #N)

void KsCoin::_bind_methods() {
	KS_BIND(KsCoin, Variant::FLOAT, x); KS_BIND(KsCoin, Variant::FLOAT, y); KS_BIND(KsCoin, Variant::FLOAT, z);
	KS_BIND(KsCoin, Variant::FLOAT, vx); KS_BIND(KsCoin, Variant::FLOAT, vy); KS_BIND(KsCoin, Variant::FLOAT, vz);
	KS_BIND(KsCoin, Variant::FLOAT, v); KS_BIND(KsCoin, Variant::FLOAT, t); KS_BIND(KsCoin, Variant::FLOAT, ph);
	KS_BIND(KsCoin, Variant::INT, st); KS_BIND(KsCoin, Variant::BOOL, half); KS_BIND(KsCoin, Variant::STRING, gem);
	ClassDB::bind_method(D_METHOD("get_tgt"), &KsCoin::get_tgt);
	ClassDB::bind_method(D_METHOD("set_tgt", "v"), &KsCoin::set_tgt);
	ADD_PROPERTY(PropertyInfo(Variant::NIL, "tgt", PROPERTY_HINT_NONE, "", PROPERTY_USAGE_NIL_IS_VARIANT), "set_tgt", "get_tgt");
}

void KsCoin::set_gem(const String &p) {
	gem = p;
	gem_i = p.is_empty() ? -1 : (p == "ruby" ? 0 : (p == "sapphire" ? 1 : (p == "emerald" ? 2 : 3)));   // Loot.GEMS
}

namespace {
struct SN {
	StringName x{ "x" }, y{ "y" }, z{ "z" }, bank{ "_bank" }, castle_y{ "_castle_y" }, nf{ "_nf" }, budget{ "budget" }, pri{ "pri" };
};
SN *sn = nullptr;
inline KsCoin *coin(const Variant &v) { return Object::cast_to<KsCoin>((Object *)v); }
} // namespace

// L = Loot.coins: only new ones are looked up (Loot appends; it calls forget() when it empties the list itself)
void KsCoins::sync(const Array &coins) {
	const int cn = coins.size(), k = L.size();
	if (k > cn || (k && coin(coins[k - 1]) != L[k - 1])) L.clear();
	for (int i = L.size(); i < cn; i++) L.push_back(coin(coins[i]));
}

void KsCoins::_bind_methods() {
	ClassDB::bind_method(D_METHOD("forget"), &KsCoins::forget);
	ClassDB::bind_method(D_METHOD("tick", "coins", "dt", "loot", "world", "mags", "owners", "cap"), &KsCoins::tick);
	ClassDB::bind_method(D_METHOD("nearest", "coins", "x", "z"), &KsCoins::nearest);
	ClassDB::bind_method(D_METHOD("draw", "coins", "T", "coin_mm", "gem_mm", "coin_cap", "gem_cap", "fx", "glow"), &KsCoins::draw);
}

// Loot._tick's coin loop: fly, bounce, rest, home on a magnet, bank. mags = [x, z, r squared, ...] of owners
void KsCoins::tick(Array coins, double dt, Object *loot, Object *world, const PackedFloat64Array &mags, const Array &owners, Object *cap) {
	if (!sn) sn = new SN();
	W.load(world);
	const double *M = mags.ptr();
	sync(coins);
	const int nm = owners.size(), cn = L.size();
	bool castle_known = false; double castle_y = 0.0;
	int n = 0;
	for (int i = 0; i < cn; i++) {
		KsCoin *c = L[i];
		c->t += dt;
		if (c->st == 0) {
			c->vy -= 20 * dt;
			c->x += c->vx * dt; c->y += c->vy * dt; c->z += c->vz * dt;
			const double gy = W.ground_y(c->x, c->z) + 0.28;
			if (c->y <= gy) {
				c->y = gy;
				if (c->vy < -2) { c->vy = -c->vy * 0.35; c->vx *= 0.6; c->vz *= 0.6; }
				else { c->st = 1; c->vx = 0.0; c->vz = 0.0; c->vy = 0.0; }
			}
		}
		if (c->st != 2 && c->t > 0.35) {
			for (int j = 0; j < nm; j++) {
				const double dx = M[j * 3] - c->x, dz = M[j * 3 + 1] - c->z;
				if (dx * dx + dz * dz < M[j * 3 + 2]) { c->st = 2; c->tgt = owners[j]; c->t = 0.0; break; }
			}
		}
		if (c->st == 2) {
			double tx = 0.0, ty = 3.0, tz = 0.0;
			if (c->tgt.get_type() == Variant::STRING) {   // the castle
				if (!castle_known) { castle_y = double(loot->call(sn->castle_y)); castle_known = true; }
				ty = castle_y + 3.0;
			} else if (Object *o = c->tgt.get_validated_object()) {
				tx = double(o->get(sn->x)); tz = double(o->get(sn->z));
				ty = double(o->get(sn->y)) + (o == cap ? 1.4 : 2.5);
			}
			const double dx = tx - c->x, dy = ty - c->y, dz = tz - c->z;
			double l = std::sqrt(dx * dx + dy * dy + dz * dz); if (l == 0) l = 1.0;
			const double sp = 6.0 + c->t * 30.0;
			if (l < 0.7 || c->t > 3) { loot->call(sn->bank, c); continue; }
			const double q = sp * dt / l, k = q < 1.0 ? q : 1.0;
			c->x += dx * k; c->y += dy * k + std::sin(c->t * 9) * 0.02; c->z += dz * k;
		}
		if (n != i) { coins[n] = coins[i]; L[n] = c; }
		n++;
	}
	if (n != cn) { coins.resize(n); L.resize(n); }
}

// drop_coins on a full field: the nearest of every third coin that is not on its way home yet
Object *KsCoins::nearest(const Array &coins, double x, double z) {
	sync(coins);
	KsCoin *best = nullptr; double bd = 1e9;
	for (int k = 0; k < (int)L.size(); k += 3) {
		KsCoin *c = L[k];
		const double dx = c->x - x, dz = c->z - z, dd = dx * dx + dz * dz;
		if (dd < bd && c->st != 2) { bd = dd; best = c; }
	}
	return best;
}

// Basis(UP, a) scaled by s, at (x, y, z), as one MultiMesh row
void KsCoins::put(float *b, double s, double a, double x, double y, double z) {
	const float ca = float(std::cos(a) * s), sa = float(std::sin(a) * s);
	b[0] = ca; b[1] = 0; b[2] = sa; b[3] = float(x);
	b[4] = 0; b[5] = float(s); b[6] = 0; b[7] = float(y);
	b[8] = -sa; b[9] = 0; b[10] = ca; b[11] = float(z);
}

// Loot.render: every coin into the coins' MultiMesh (sent whole, one call), the gems into theirs (they have no limit on the field
// and pile up in a long surge). A gem at rest glints while the frame's effect budget lasts (FX.spend); without KsFx (glow empty) those gems are returned
Array KsCoins::draw(const Array &coins, double T, const Ref<MultiMesh> &coin_mm, const Array &gem_mm, int coin_cap, int gem_cap, Object *fx, const Array &glow) {
	Array rest;
	if (!sn) sn = new SN();
	KsFx *nf = fx && glow.size() == 4 ? Object::cast_to<KsFx>((Object *)fx->get(sn->nf)) : nullptr;
	double budget = nf ? double(fx->get(sn->budget)) : 0.0; const bool pri = nf && fx->get(sn->pri).booleanize();
	Array col[4]; if (nf) for (int g = 0; g < 4; g++) col[g] = glow[g];
	float *gb[4];
	for (int g = 0; g < 4; g++) { if (gbuf[g].size() != gem_cap * 12) { gbuf[g] = PackedFloat32Array(); gbuf[g].resize(gem_cap * 12); gbuf[g].fill(0.0); } gb[g] = gbuf[g].ptrw(); }
	sync(coins);
	if (buf.size() != coin_cap * 12) { buf = PackedFloat32Array(); buf.resize(coin_cap * 12); buf.fill(0.0); }
	float *b = buf.ptrw();
	int n = 0, gn[4] = { 0, 0, 0, 0 };
	Ref<MultiMesh> gm[4];
	for (int g = 0; g < 4; g++) gm[g] = gem_mm[g];
	for (KsCoin *c : L) {
		const double fly = 1 - c->t * 0.5, shrink = fly > 0.4 ? fly : 0.4;
		if (c->gem_i >= 0) {
			const int g = c->gem_i;
			if (gn[g] >= gem_cap) continue;
			const double s = c->st == 2 ? shrink * 1.3 : 1.5, a = T * 2.2 + c->ph;
			const double by = c->y + 0.25 + (c->st == 1 ? std::sin(T * 2.6 + c->ph) * 0.12 : 0.0);
			put(gb[g] + 12 * gn[g]++, s, a, c->x, by, c->z);
			if (c->st != 1) continue;
			if (!nf) { rest.append(c); continue; }
			if (!pri) { if (budget < 0.2) continue; budget -= 0.2; }
			nf->imm_add(c->x, c->y + 0.4, c->z, 0.9, col[g], 0.6);
			continue;
		}
		if (n >= coin_cap) continue;
		put(b + n * 12, c->st == 2 ? shrink * 1.2 : 1.35, T * 3 + c->ph, c->x, c->y + (c->st == 1 ? std::sin(T * 2 + c->ph) * 0.06 : 0.0), c->z);
		n++;
	}
	if (n) coin_mm->set_buffer(buf);
	coin_mm->set_visible_instance_count(n);
	for (int g = 0; g < 4; g++) { if (gn[g]) gm[g]->set_buffer(gbuf[g]); gm[g]->set_visible_instance_count(gn[g]); }
	if (nf && !pri) fx->set(sn->budget, budget);
	return rest;
}
