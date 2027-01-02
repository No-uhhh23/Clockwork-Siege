#include "ks_shots.h"
#include <algorithm>
#include "ks_foe_step.h"
#include <godot_cpp/classes/geometry3d.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/variant/vector3.hpp>
#include <cmath>

using namespace godot;

namespace {
inline double clampd(double v, double a, double c) { return v < a ? a : (v > c ? c : v); }
inline double lerpd(double a, double b, double t) { return a + (b - a) * t; }
inline double maxd(double a, double b) { return a > b ? a : b; }   // Math::max(a, b) = a > b ? a : b
inline double mind(double a, double b) { return a < b ? a : b; }
inline double hyp(double x, double z) { return std::sqrt(x * x + z * z); }
inline double rnd() { return UtilityFunctions::randf(); }

#define SNL(X) X{ #X }
struct SN {
	KsKey SNL(alive), SNL(scale), SNL(boss), SNL(def), SNL(_hsc), SNL(_hboss), SNL(_hdef), SNL(_hbig), SNL(_hull), SNL(big), SNL(_hull_foe), SNL(em_t), SNL(em_d), SNL(at_wall), SNL(lead),
			SNL(x), SNL(y), SNL(z), SNL(yaw), SNL(untargetable), SNL(smoke), SNL(reveal_t), SNL(detonate), SNL(end_blast), SNL(_home), SNL(wave_step), SNL(_rock_step),
			SNL(_trail), SNL(_tracer), SNL(hit_enemy), SNL(_big_try), SNL(in_ground), SNL(near), SNL(_model_info), SNL(path), SNL(blocker), SNL(stun_t), SNL(s), SNL(lane),
			SNL(spd_mul), SNL(slow_mul), SNL(burst_t), SNL(kite), SNL(hp), SNL(max_hp), SNL(dmg_mul), SNL(hand_n), SNL(sfx_n), SNL(lunge_t), SNL(_shot_sfx), SNL(_shot_glow),
			SNL(warlord), SNL(brute), SNL(dmg_taken_mul), SNL(mark_amt), SNL(bleed_hemo), SNL(bleed_n), SNL(plates), SNL(plate_max), SNL(hide), SNL(hurt_t), SNL(age), SNL(flash), SNL(last_hit_t),
			SNL(recoil), SNL(doom_t), SNL(doom_acc), SNL(last_src), SNL(die_type), SNL(kill), SNL(break_plates), SNL(_fx), SNL(fx_t), SNL(possessed), SNL(over_t), SNL(level), SNL(max_level), SNL(xp),
			SNL(t_ast), SNL(share_pool), SNL(dmg_total), SNL(res), SNL(res_per_hit), SNL(check_stars), SNL(credit), SNL(apply_effects), SNL(_hit_look), SNL(tuck_t), SNL(tuck_cd), splash_m{ "splash" };
	String center{ "center" }, rad{ "rad" }, detect{ "detect" }, z0{ "z0" }, z1{ "z1" }, y1{ "y1" }, r{ "r" }, ext{ "ext" }, e{ "e" }, a{ "a" }, l{ "l" }, h{ "h" }, speed_s{ "speed" };
	String q_x{ "x" }, q_y{ "y" }, q_z{ "z" }, q_k{ "k" }, q_d{ "d" }, q_hit{ "hit" }, q_src{ "src" }, q_fall{ "fall" }, q_dtype{ "dtype" };   // an arc of chain lightning (Combat.chain)
	// Combat.fire's options, then a barracks weapon's numbers and its tower's effects
	String o_kind{ "kind" }, o_x{ "x" }, o_y{ "y" }, o_z{ "z" }, src{ "src" }, dmg{ "dmg" }, dtype{ "dtype" }, pierce{ "pierce" }, homing{ "homing" }, target{ "target" }, splash{ "splash" },
			splash_frac{ "splash_frac" }, fx{ "fx" }, st{ "st" }, life{ "life" }, shell{ "shell" }, ground{ "ground" }, crit{ "crit" }, manual{ "manual" }, weak{ "weak" }, trail{ "trail" },
			tracer{ "tracer" }, spin_v{ "spin_v" }, radius{ "radius" }, cluster{ "cluster" }, is_child{ "is_child" }, end_blast_s{ "end_blast" }, line_zap{ "line_zap" }, wave{ "wave" },
			top_attack{ "top_attack" }, wob{ "wob" }, scl{ "scl" }, hug{ "hug" }, look{ "look" }, tx{ "tx" }, ty{ "ty" }, tz{ "tz" }, dir{ "dir" }, tmin{ "tmin" }, arc{ "arc" }, grav{ "grav" },
			spread{ "spread" }, inherit{ "inherit" }, range{ "range" };
	String hands{ "hands" }, muzzle{ "muzzle" }, glow{ "glow" }, proj{ "proj" }, bullet{ "bullet" }, chain{ "chain" }, rail{ "rail" }, multi{ "multi" }, splashFrac{ "splashFrac" }, burn{ "burn" }, rot{ "rot" },
			shred{ "shred" }, mark{ "mark" }, bleed{ "bleed" }, slow{ "slow" }, rate{ "rate" }, volley{ "volley" }, sfx{ "sfx" }, frac{ "frac" }, u_exec{ "unitExecute" }, u_cone{ "unitShotCone" }, u_flame{ "unitFlame" },
			u_mark{ "unitMark" }, u_blood{ "unitBlood" }, u_burn{ "unitShotBurn" }, u_expl{ "unitShotExplode" }, u_field{ "unitFireField" }, u_boom{ "unitBigBoom" }, u_slow{ "unitShotSlow" }, u_sun{ "unitSun" },
			f_burn{ "burn" }, f_expl{ "explodeHit" }, f_field{ "fireField" }, f_boom{ "rocketBoom" };
	String shell_s{ "shell" }, traits{ "traits" }, warded{ "warded" }, mantlet{ "mantlet" }, knock{ "knock" }, at{ "at" }, dot{ "dot" }, doom{ "doom" }, fx_dir{ "fx_dir" }, burnBonus{ "burnBonus" }, shredHit{ "shredHit" }, exorcise{ "exorcise" };
	// what a hit leaves to Combat.hit_enemy, and what apply_effects would find
	String odd[7] = { "burnBonus", "lodge", "ricochet", "chainOnHit", "fragment", "pin", "knockOnHit" }, laid[4] = { "burn", "poison", "exorcise", "charm" };
	String impact{ "impact" }, plate_chip{ "plate_chip" }, magic{ "magic" }, fire{ "fire" };
	String pierce_v{ "pierce" }, blast{ "blast" }, first{ "first" }, empty;
};
const double SHELL_K = 0.35;   // Enemies.SHELL.k
SN *sn = nullptr;
inline Variant g(const Variant &o, const KsKey &k) { bool ok; return o.get_named(k.n, ok); }
inline double gf(const Variant &o, const KsKey &k) { return double(g(o, k)); }
inline bool gb(const Variant &o, const KsKey &k) { return g(o, k).booleanize(); }
// a foe or a warrior with its own fields within reach (FV), for the functions that read many of them; a stand-in goes by name
typedef KsShots::FV FV;
template <class V> inline void gs(const FV &o, const KsKey &k, const V &v) { if (ks_own(o.r, k)) ks_put(o.r, k, v); else ((Object *)o.v)->set(k.n, v); }
inline Variant g(const FV &o, const KsKey &k) { return ks_own(o.r, k) ? ks_get_var(o.r, k) : g(o.v, k); }
inline double gf(const FV &o, const KsKey &k) { return ks_own(o.r, k) ? ks_f(o.r, k) : gf(o.v, k); }
inline bool gb(const FV &o, const KsKey &k) { return ks_own(o.r, k) ? ks_b(o.r, k) : gb(o.v, k); }
inline bool same(const Variant &a, const Variant &b) { return UtilityFunctions::is_same(a, b); }
// o.get(k, d): the value, or d when the key is not there
inline Variant dg(const Dictionary &o, const String &k) { return o.get(k, Variant()); }
inline double df(const Dictionary &o, const String &k, double d) { return double(o.get(k, d)); }
inline bool db(const Dictionary &o, const String &k) { return o.get(k, false).booleanize(); }
inline double dtrue(const Dictionary &o, const String &k, double d) { Variant v = o.get(k, Variant()); return v.booleanize() ? double(v) : d; }   // V6.2's "x || d"
inline Vector3 v3(double x, double y, double z) { return Vector3(real_t(x), real_t(y), real_t(z)); }
} // namespace

void KsShots::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "combat", "projs", "pool", "ao"), &KsShots::setup);
	ClassDB::bind_method(D_METHOD("look", "world", "grid", "foe_script", "fx"), &KsShots::look);
	ClassDB::bind_method(D_METHOD("hits", "enemies", "towers", "tower_script", "now_s", "xp_mul", "xp_k", "vet_k"), &KsShots::hits);
	ClassDB::bind_method(D_METHOD("hurt", "foe", "amount", "dtype", "src", "opts"), &KsShots::hurt);
	ClassDB::bind_method(D_METHOD("manuals"), &KsShots::manuals);
	ClassDB::bind_method(D_METHOD("splash_hurt", "near", "direct", "x", "z", "r", "dmg", "dtype", "src", "shred", "gnd"), &KsShots::splash_hurt);
	ClassDB::bind_method(D_METHOD("ray_hits", "ax", "ay", "az", "dx", "dz", "length", "width", "slope", "bigs"), &KsShots::ray_hits);
	ClassDB::bind_method(D_METHOD("blows", "foes", "dmg", "dtype", "src", "shred"), &KsShots::blows);
	ClassDB::bind_method(D_METHOD("leap", "q"), &KsShots::leap);
	ClassDB::bind_method(D_METHOD("begin", "combat", "world", "grid", "foe_script", "bigs", "big_r"), &KsShots::begin);
	ClassDB::bind_method(D_METHOD("track", "list", "foe_script", "combat"), &KsShots::track);
	ClassDB::bind_method(D_METHOD("step", "p", "dt"), &KsShots::step_one);
	ClassDB::bind_method(D_METHOD("run", "dt"), &KsShots::run);
	ClassDB::bind_method(D_METHOD("fire", "o"), &KsShots::fire);
	ClassDB::bind_method(D_METHOD("aim_at", "e"), &KsShots::aim_at);
	ClassDB::bind_method(D_METHOD("shoot", "u", "t", "R0", "T", "fx", "detect", "spd", "units"), &KsShots::shoot);
	ClassDB::bind_method(D_METHOD("draw"), &KsShots::draw);
}

// once, by the Combat that owns it: its lists of shots (kept as the same arrays) and its _ao
void KsShots::setup(Object *combat, const Array &p, const Array &q, const Dictionary &a) { if (!sn) sn = new SN(); C = combat; projs = p; pool = q; ao = a; }

// once a step: the world, the foe grid, the effects
void KsShots::look(Object *world, Object *grid_obj, const Variant &fs, Object *fx_obj) {
	if (!sn) sn = new SN();
	Wn = world; foe_script = fs; W.load(world); paths.clear();
	grid = grid_obj ? Object::cast_to<KsFoeStep>(grid_obj) : nullptr;
	fx = fx_obj ? Object::cast_to<KsFx>(fx_obj) : nullptr;
}

// once a step: what a tower's hit needs. enemies null: Combat.hit_enemy does every hit
void KsShots::hits(Object *en, Object *tw, const Variant &ts, double now, double xm, double xk, double vk) { E = en; Tw = tw; tower_script = ts; now_s = now; xp_mul = xm; xp_k = xk; vet_k = vk; }

void KsShots::begin(Object *combat, Object *world, Object *grid_obj, const Variant &fs, const Array &bg, double br) {
	C = combat; bigs = bg; big_r = br;
	big_v.clear(); big_v.reserve(bigs.size());
	for (int i = 0; i < bigs.size(); i++) big_v.emplace_back(bigs[i]);
	look(world, grid_obj, fs, fx);
}

// Combat.track_bigs for a list of Foes: [bigs, big_r], or null when the list holds anything else (the GDScript does those)
Variant KsShots::track(const Array &list, const Variant &fs, Object *combat) {
	if (!sn) sn = new SN();
	foe_script = fs; C = combat;
	Array out; double br = 0.0;
	for (int i = 0; i < list.size(); i++) {
		const FV ev = Variant(list[i]);
		if (!foe(ev.v)) return Variant();
		if (!gb(ev, sn->alive)) continue;
		// Combat._hull_foe: refresh the hull when scale, boss or def changed
		if (!(gf(ev, sn->_hsc) == gf(ev, sn->scale)) || gb(ev, sn->_hboss) != gb(ev, sn->boss) || !UtilityFunctions::is_same(g(ev, sn->_hdef), g(ev, sn->def)))
			C->call(sn->_hull_foe, ev);
		bool b = gb(ev, sn->_hbig);
		gs(ev, sn->big, b ? 1 : 0);
		if (b) {
			out.append(ev);
			Dictionary Hd = g(ev, sn->_hull);
			double z0 = Hd[sn->z0], z1 = Hd[sn->z1], r = Hd[sn->r];
			br = maxd(br, maxd(-z0, z1) + r);
		}
	}
	Array res; res.append(out); res.append(br);
	return res;
}


Object *KsShots::foe(const Variant &v) const {
	if (v.get_type() != Variant::OBJECT) return nullptr;
	Object *o = v;
	if (KsRec *r = ks_rec(o)) return r->ks_kind == 0 ? o : nullptr;   // (only Foe extends KsFoe)
	return o && o->get_script() == foe_script ? o : nullptr;
}

double KsShots::center(const FV &e) const { Dictionary d = g(e, sn->def); return double(d.get(sn->center, 0.6)) * gf(e, sn->scale); }

// Combat.hull for a Foe
Dictionary KsShots::hull(const FV &e) {
	if (!(gf(e, sn->_hsc) == gf(e, sn->scale)) || gb(e, sn->_hboss) != gb(e, sn->boss) || !same(g(e, sn->_hdef), g(e, sn->def))) C->call(sn->_hull_foe, e);
	return g(e, sn->_hull);
}

Vector3 KsShots::hull_pt(const FV &e, double a, double l, double h) {
	Dictionary H = hull(e);
	const double yw = gf(e, sn->yaw), sy = std::sin(yw), cy = std::cos(yw), z0 = H[sn->z0], z1 = H[sn->z1], r = H[sn->r], y1 = H[sn->y1];
	const double al = z0 + (z1 - z0) * a, la = l * r;
	return v3(gf(e, sn->x) + sy * al + cy * la, gf(e, sn->y) + y1 * h, gf(e, sn->z) + cy * al - sy * la);
}

// Combat.aim_at for a Foe
Vector3 KsShots::aim(const FV &e) {
	if (!gb(e, sn->big)) return v3(gf(e, sn->x), gf(e, sn->y) + center(e), gf(e, sn->z));
	const double a = 0.08 + rnd() * 0.84, l = (rnd() - 0.5) * 1.1, h = 0.28 + rnd() * 0.56;
	ao[sn->e] = e; ao[sn->a] = a; ao[sn->l] = l; ao[sn->h] = h;
	return hull_pt(e, a, l, h);
}

// Combat.lead for a Foe on a road
Vector3 KsShots::lead(const FV &e, double ox, double oy, double oz, double speed) {
	if (gf(e, sn->em_t) < gf(e, sn->em_d)) return C->call(sn->lead, e, ox, oy, oz, speed);   // off the road: where it is (a hunter: ahead of its run)
	if (gb(e, sn->at_wall)) return aim(e);   // held by the wall: it stands where it stands
	const double qx = gf(e, sn->x), qz = gf(e, sn->z), qy = gf(e, sn->y);
	double tt = std::sqrt((qx - ox) * (qx - ox) + (qz - oz) * (qz - oz)) / speed;
	Variant bl = g(e, sn->blocker);
	if (bl.booleanize() || gf(e, sn->stun_t) > 0) tt = 0;
	Object *P = g(e, sn->path);
	auto it = paths.find(P);
	if (it == paths.end()) { it = paths.emplace(P, PathC()).first; it->second.keep = Variant(P); it->second.p.load(P); }
	KsPath::Out o;
	Dictionary d = g(e, sn->def);
	it->second.p.at(gf(e, sn->s) + df(d, sn->speed_s, 0.0) * gf(e, sn->spd_mul) * gf(e, sn->slow_mul) * (gf(e, sn->burst_t) > 0 ? 2.6 : 1.0) * tt * 0.95, gf(e, sn->lane), o, W);
	Vector3 v = v3(o.x, o.y, o.z);
	const double h = gb(e, sn->kite) ? qy : double(v.y);
	v.y = real_t(h + center(e));
	if (gb(e, sn->big)) {
		Vector3 A = aim(e);
		v.x = real_t(double(v.x) + (double(A.x) - qx)); v.z = real_t(double(v.z) + (double(A.z) - qz)); v.y = real_t(h + (double(A.y) - qy));
	}
	return v;
}

// a shot from the pool, its fields as Combat.fire leaves the ones its caller doesn't name
KsProj *KsShots::spawn(Ref<KsProj> &keep) {
	if (pool.size()) keep = pool.pop_back();
	if (keep.is_null()) keep.instantiate();
	KsProj *p = keep.ptr();
	p->mk = p->plain = -1; p->look = String(); p->src = Variant(); p->target = Variant();
	p->dmg = 0; p->dtype = sn->pierce_v; p->speed = 40; p->pierce = 1; p->homing = 0; p->splash = 0; p->splash_frac = 1; p->fx = Dictionary(); p->st = Dictionary();
	p->life = 3; p->grav = 0; p->hit.clear();
	p->shell = p->ground = p->manual = p->weak = p->is_child = p->top_attack = p->pinned = p->tumble = false; p->crit = Variant();
	p->trail = Variant(); p->trail_t = 0; p->tracer = Variant(); p->spin_a = 0; p->spin_v = 0; p->alive = true;
	p->radius = 0.25; p->ttl = 0; p->cluster = Variant(); p->end_blast = Variant(); p->line_zap = Variant(); p->on_burst = Callable();
	p->wave = Variant(); p->wave_hit.clear();
	p->dive = 0; p->wob = 0; p->scl = 1; p->hug = 0; p->stuck_t = 0; p->bounce = 0; p->land = Variant(); p->hs = 1; p->T = 0; p->ao_e = Variant();
	return p;
}

// Combat.fire from the aim on: its own point on a big foe, then the way it flies (a shell's arc, or straight on)
void KsShots::launch(KsProj *p, bool has_t, double tx, double ty, double tz, const Variant &dir, double tmin, double arc, double spread, const Variant &inherit, double life, double range) {
	const bool tg = p->target.get_type() != Variant::NIL;
	if (tg && !p->manual && gb(p->target, sn->big)) {
		if (same(ao[sn->e], p->target)) { p->ao = v3(ao[sn->a], ao[sn->l], ao[sn->h]); ao[sn->e] = Variant(); }
		else { const double a = 0.08 + rnd() * 0.84, l = (rnd() - 0.5) * 1.1, h = 0.28 + rnd() * 0.56; p->ao = v3(a, l, h); }
		p->ao_e = p->target;
		if (!has_t) { Vector3 P = hull_pt(p->target, p->ao.x, p->ao.y, p->ao.z); tx = P.x; ty = P.y; tz = P.z; has_t = true; }
	}
	if (tg && !has_t) { tx = gf(p->target, sn->x); ty = gf(p->target, sn->y) + center(p->target); tz = gf(p->target, sn->z); has_t = true; }
	if (!has_t) { tx = p->x; ty = p->y; tz = p->z + 1; }
	const bool hd = dir.get_type() == Variant::VECTOR3; const Vector3 D = hd ? Vector3(dir) : Vector3();
	double dx = tx - p->x, dy = ty - p->y, dz = tz - p->z;
	if (p->shell) {
		const double G = 18.0;   // Combat.G_SHELL
		double T = maxd(tmin, hyp(dx, dz) / p->speed) * arc;
		p->grav = G;
		p->vx = dx / T; p->vz = dz / T; p->vy = (ty - p->y + 0.5 * G * T * T) / T;
		if (hd) {
			const double hl = hyp(D.x, D.z);
			if (hl > 1e-3) {
				const double d = dx * D.x / hl + dz * D.z / hl, q = p->y + d * D.y / hl - ty;
				if (d > 0.05 && q > 0) {
					T = std::sqrt(2 * q / G); const double hs = d / T;
					p->vx = D.x / hl * hs; p->vz = D.z / hl * hs; p->vy = D.y / hl * hs; tx = p->x + D.x / hl * d; tz = p->z + D.z / hl * d;
				}
			}
		}
		p->life = T + 0.5; p->tx = tx; p->ty = ty; p->tz = tz; p->T = T;
	} else {
		double l = std::sqrt(dx * dx + dy * dy + dz * dz); if (l == 0) l = 1;
		if (hd) { p->vx = D.x * p->speed; p->vy = D.y * p->speed; p->vz = D.z * p->speed; }
		else { p->vx = dx / l * p->speed; p->vy = dy / l * p->speed; p->vz = dz / l * p->speed; }
		if (spread != 0.0) {
			const double a = rnd(), b = rnd(), c = rnd();
			p->vx += (a - 0.5) * spread * p->speed; p->vy += (b - 0.5) * spread * p->speed * 0.4; p->vz += (c - 0.5) * spread * p->speed;
		}
		if (inherit.booleanize()) { Array I = inherit; p->vx += double(I[0]); p->vz += double(I[1]); }
		p->life = std::isnan(life) ? mind(3.0, range / p->speed + 0.15) : life;
	}
}

// Combat.fire. null: one of the rarer kinds (a gravity arc, a missile that climbs first, a tumbling stone, the .50's torn air) or a
// test's stand-in for a foe: the GDScript fires those
Variant KsShots::fire(const Dictionary &o) {
	const SN &S = *sn;
	const Variant target = dg(o, S.target);
	const bool tg = target.get_type() != Variant::NIL;
	if ((tg && !foe(target)) || db(o, S.grav) || db(o, S.top_attack) || dg(o, S.wave).get_type() != Variant::NIL) return Variant();
	const String kind = o.get(S.o_kind, S.bullet), lookv = o.get(S.look, S.empty);
	if (kind == "stone" || kind == "boulder" || lookv == "stone") return Variant();
	Ref<KsProj> keep; KsProj *p = spawn(keep);
	p->kind = kind; p->look = lookv; p->x = o[S.o_x]; p->y = o[S.o_y]; p->z = o[S.o_z];
	p->src = dg(o, S.src); p->target = target; p->dmg = df(o, S.dmg, 0.0);
	Variant v = dg(o, S.dtype); if (v.booleanize()) p->dtype = v;
	p->speed = df(o, S.speed_s, 40.0); p->pierce = int64_t(dtrue(o, S.pierce, 1)); p->homing = dtrue(o, S.homing, 0); p->splash = dtrue(o, S.splash, 0); p->splash_frac = df(o, S.splash_frac, 1.0);
	v = dg(o, S.fx); if (v.get_type() == Variant::DICTIONARY) p->fx = v;
	v = dg(o, S.st); if (v.get_type() == Variant::DICTIONARY) p->st = v;
	p->shell = db(o, S.shell); p->ground = db(o, S.ground); p->crit = dg(o, S.crit); p->manual = db(o, S.manual); p->weak = db(o, S.weak);
	p->trail = dg(o, S.trail); p->tracer = dg(o, S.tracer); p->spin_v = df(o, S.spin_v, 0.0); p->radius = df(o, S.radius, 0.25); p->cluster = dg(o, S.cluster); p->is_child = db(o, S.is_child);
	p->end_blast = dg(o, S.end_blast_s); p->line_zap = dg(o, S.line_zap); p->wob = df(o, S.wob, 0.0); p->scl = df(o, S.scl, 1.0); p->hug = df(o, S.hug, 0.0);
	const Variant tx = dg(o, S.tx); const bool ht = tx.get_type() != Variant::NIL;
	launch(p, ht, ht ? double(tx) : 0.0, ht ? double(o[S.ty]) : 0.0, ht ? double(o[S.tz]) : 0.0, dg(o, S.dir), df(o, S.tmin, 0.35), df(o, S.arc, 1.0), dtrue(o, S.spread, 0.0), dg(o, S.inherit),
			o.has(S.life) ? double(o[S.life]) : NAN, df(o, S.range, 30.0));
	projs.append(keep);
	return keep;
}

// Units.unit_shoot for the weapons that send a shot (guns, bows, orbs, rockets). -1: another kind of weapon, the GDScript does it; 0: no foe
// in reach; 1: fired
int KsShots::shoot(Object *u, Object *t, const Dictionary &R0, const Dictionary &T, const Dictionary &tfx, bool detect, const Dictionary &spd, Object *units) {
	const SN &S = *sn;
	if (!grid || !fx) return -1;
	bool own = db(tfx, S.u_cone) || db(tfx, S.u_flame);   // a cone, a chain, a rail: the GDScript's, once there is a foe to shoot at
	const Variant kindv = dg(R0, S.o_kind);
	if (kindv.booleanize()) { const String k = kindv; own = own || k == S.chain || k == S.rail; }
	const FV uv = Variant(u);
	const double ux = gf(uv, S.x), uz = gf(uv, S.z), uy = gf(uv, S.y), range = R0[S.range];
	const FV tg = grid->find_plain(ux, uz, range, KsFoeStep::mode_of(R0.get(S.target, S.first)), detect, Variant());
	if (tg.v.get_type() == Variant::NIL) return 0;
	if (own) return -1;
	double d = double(R0[S.dmg]) * double(t->call(S.dmg_mul));
	const double yaw = std::atan2(gf(tg, S.x) - ux, gf(tg, S.z) - uz);
	gs(uv, S.yaw, yaw);
	const double sy = std::sin(yaw), cy = std::cos(yaw), sc = T[S.scale.n];
	const bool hands = db(R0, S.hands);
	double lx = 0.0, ly = 1.15, lz = 0.7;
	if (hands) { const int64_t hn = int64_t(g(uv, S.hand_n)) + 1; gs(uv, S.hand_n, hn); lx = (hn % 2 ? 0.34 : -0.34) * sc; ly = 1.02 * sc; lz = 0.5 * sc; }
	else { Variant m = dg(T, S.muzzle); if (m.get_type() == Variant::ARRAY) { Array M = m; lx = double(M[0]) * sc; ly = double(M[1]) * sc; lz = double(M[2]) * sc; } }
	const double mx = ux + cy * lx + sy * lz, my = uy + ly, mz = uz - sy * lx + cy * lz;
	aim(tg);   // (its dice; only a railgun uses the point)
	const Variant ex = dg(tfx, S.u_exec);
	if (ex.booleanize() && !gb(tg, S.boss) && gf(tg, S.hp) < gf(tg, S.max_hp) * double(ex)) d = maxd(d, gf(tg, S.hp) + 1);
	const Variant blood = dg(tfx, S.u_blood), expl = dg(tfx, S.u_expl), slow = dg(tfx, S.u_slow), dtv = dg(R0, S.dtype);
	const String proj = blood.booleanize() ? String("blood") : String(R0.get(S.proj, S.bullet));
	const double speed = R0.has(S.speed_s) && db(R0, S.speed_s) ? double(R0[S.speed_s]) : double(spd.get(proj, 90));
	Variant trail;
	if (proj == "fireball") trail = "fire"; else if (proj == "orb") trail = "spirit"; else if (proj == "void") trail = "void"; else if (proj == "blood") trail = "blood"; else if (proj == "rocket") trail = "rocket";
	Dictionary pst;
	for (const String &k : { S.burn, S.rot, S.shred }) { Variant v = dg(R0, k); if (v.booleanize()) pst[k] = v; }
	Variant v = dg(tfx, S.u_mark); if (v.booleanize()) pst[S.mark] = v;
	if (blood.booleanize()) pst[S.bleed] = blood;
	const int n = int(R0.get(S.multi, 1));
	const double hom = dtrue(R0, S.homing, 0.0), spread = dtrue(R0, S.spread, 0.0);
	for (int i = 0; i < n; i++) {
		const Vector3 a = lead(tg, mx, my, mz, speed);
		const double off = n > 1 ? (i - (n - 1) / 2.0) * 0.9 : 0.0;
		Ref<KsProj> keep; KsProj *p = spawn(keep);
		p->kind = proj; p->x = mx; p->y = my; p->z = mz; p->src = Variant(t); if (hom != 0.0) p->target = tg;
		p->homing = hom; p->speed = speed; p->dmg = d; if (dtv.booleanize()) p->dtype = dtv;
		p->pierce = int64_t(dtrue(R0, S.pierce, 1)); p->splash = df(R0, S.splash, 0.0); p->splash_frac = df(R0, S.splashFrac, 1.0); p->st = pst; p->crit = dg(R0, S.crit);
		Dictionary pf; pf[S.f_burn] = dg(tfx, S.u_burn); pf[S.f_expl] = expl; pf[S.f_field] = dg(tfx, S.u_field); pf[S.f_boom] = dg(tfx, S.u_boom);
		p->fx = pf; p->spin_v = proj == "shuriken" ? 20.0 : 0.0; p->trail = trail; p->scl = db(tfx, S.u_sun) ? 1.8 : 1.0;
		launch(p, true, double(a.x) + cy * off, a.y, double(a.z) - sy * off, Variant(), 0.35, 1.0, spread, Variant(), NAN, range + 2);
		projs.append(keep);
		if (expl.get_type() == Variant::DICTIONARY) {
			Dictionary E = expl; p->splash = E[S.r]; p->splash_frac = E[S.frac];
			if (!dtv.booleanize()) p->dtype = S.blast;
		}
		if (slow.booleanize()) p->st[S.slow] = slow;
	}
	if (hands) units->call(S._shot_glow, mx, my, mz, T.get(S.glow, Variant()));
	else { static const Array *col = nullptr; if (!col) { Array *c = new Array(); c->append(5); c->append(3); c->append(1.2); col = c; } fx->muzzle(mx, my, mz, sy, 0, cy, R0.get(S.proj, S.empty) == Variant("arrow") ? 0.15 : 0.6, *col); }
	const double rate = R0[S.rate];
	if (!db(R0, S.volley) && R0.get(S.sfx, true).booleanize()) {
		const int64_t sn_ = int64_t(g(uv, S.sfx_n)) + 1; gs(uv, S.sfx_n, sn_);
		if (rate < 4 || sn_ % 3 == 0) units->call(S._shot_sfx, uv, Variant(t), R0);
	}
	gs(uv, S.lunge_t, rate > 4 ? 0.15 : 0.5);
	return 1;
}

// Combat._home
void KsShots::home(KsProj *p, double dt) {
	if (!fx || !grid) { C->call(sn->_home, p, dt); return; }
	Object *to = foe(p->target);
	if (!to && p->target.booleanize()) { C->call(sn->_home, p, dt); return; }   // a stand-in
	if (!to || !gb(p->target, sn->alive)) { p->target = grid->find_plain(p->x, p->z, 10, 3, true, p->hit); }
	const FV t = p->target;
	if (t.v.get_type() == Variant::NIL || (p->top_attack && !p->dive)) return;
	Vector3 h;
	if (gb(t, sn->big)) {
		if (!same(p->ao_e, t)) { p->ao_e = t; const double a = 0.08 + rnd() * 0.84, l = (rnd() - 0.5) * 1.1, q = 0.28 + rnd() * 0.56; p->ao = v3(a, l, q); }
		h = hull_pt(t, p->ao.x, p->ao.y, p->ao.z);
	} else h = v3(gf(t, sn->x), gf(t, sn->y) + center(t), gf(t, sn->z));
	const double k = mind(1.0, p->homing * dt);
	if (p->grav > 0) {
		const double hs = p->hs, ddx = h.x - p->x, ddz = h.z - p->z, dd = maxd(1e-3, hyp(ddx, ddz)), T = maxd(0.06, dd / hs);
		p->vx = lerpd(p->vx, ddx / dd * hs, k); p->vz = lerpd(p->vz, ddz / dd * hs, k); p->vy = lerpd(p->vy, (h.y - p->y) / T + 0.5 * p->grav * T, k);
	} else {
		const Vector3 d = v3(h.x - p->x, h.y - p->y, h.z - p->z).normalized() * real_t(p->speed);
		const Vector3 vv = v3(lerpd(p->vx, d.x, k), lerpd(p->vy, d.y, k), lerpd(p->vz, d.z, k)).normalized() * real_t(p->speed);
		p->vx = vv.x; p->vy = vv.y; p->vz = vv.z;
	}
}

// Combat._big_try (with hull_hit)
bool KsShots::big_try(KsProj *p, const FV &e, double bx, double bz, double reach, double ox, double oy, double oz, double sy) {
	if (!fx) return bool(C->call(sn->_big_try, p, e, bx, bz, reach, ox, oy, oz, sy));
	Dictionary H = hull(e);
	const double lim = reach + double(H[sn->ext]);
	if (bx * bx + bz * bz > lim * lim) return true;   // too far to touch any part of its hull
	if (p->hit.has(e)) return true;
	if (gb(e, sn->smoke) && gf(e, sn->reveal_t) <= 0 && !db(p->st, sn->detect) && !p->manual) return true;
	const double yw = gf(e, sn->yaw), s = std::sin(yw), c = std::cos(yw), z0 = H[sn->z0], z1 = H[sn->z1], r = H[sn->r], ex = gf(e, sn->x), ez = gf(e, sn->z);
	const PackedVector3Array q = Geometry3D::get_singleton()->get_closest_points_between_segments(v3(ox, 0, oz), v3(p->x, 0, p->z), v3(ex + s * z0, 0, ez + c * z0), v3(ex + s * z1, 0, ez + c * z1));
	const double ax = q[0].x, az = q[0].z, hx = q[1].x, hz = q[1].z, dx = ax - hx, dz = az - hz, rr = r + p->radius;
	if (dx * dx + dz * dz > rr * rr) return true;
	const double sx = p->x - ox, sz = p->z - oz, L2 = sx * sx + sz * sz, f = L2 > 1e-8 ? clampd(((ax - ox) * sx + (az - oz) * sz) / L2, 0, 1) : 0.0;
	double l = std::sqrt(dx * dx + dz * dz); if (l == 0) l = 1;
	const double k = mind(1.0, r / l), cy = oy + sy * f, ey = gf(e, sn->y);
	if (cy < ey - 0.3 || cy > ey + double(H[sn->y1]) + 0.5) return true;
	strike(p, e, hx + dx * k, cy, hz + dz * k);
	return p->alive;
}

// Combat.ray's search: how far the ray gets before the ground ([0]), then the foes it goes through, nearest first. dx, dz: a unit vector.
// Empty: no C++ grid, Combat looks for itself
Array KsShots::ray_hits(double ax, double ay, double az, double dx, double dz, double L, double w, double slope, const Array &big_ones) {
	const SN &S = *sn;
	Array out;
	if (!grid) return out;
	for (double k = 1.0; k <= L; k += 1.0) if (ay + slope * k < gy(ax + dx * k, az + dz * k)) { L = maxd(2, k); break; }
	struct Hit { double t; Variant e; };
	std::vector<Hit> hits;
	std::vector<KsFoeStep::Near> near;
	grid->near(ax + dx * L / 2, az + dz * L / 2, L / 2 + 1, near);
	for (const KsFoeStep::Near &q : near) {
		const FV e = grid->at(q.k);
		if (gb(e, S.untargetable) || gb(e, S.big)) continue;
		const double ex = q.x - ax, ez = q.z - az, t = ex * dx + ez * dz;
		if (t < 0 || t > L) continue;
		const double qx = ex - dx * t, qz = ez - dz * t, rr = w + grid->def_rad(q.k) * 0.5;
		if (qx * qx + qz * qz > rr * rr) continue;
		hits.push_back({ t, e.v });
	}
	const double x1 = ax + dx * L, z1 = az + dz * L;
	for (int i = 0; i < big_ones.size(); i++) {
		const FV e = big_ones[i];
		if (!e.r || !gb(e, S.alive) || gb(e, S.untargetable)) continue;
		const Dictionary H = hull(e);
		const double ex = gf(e, S.x), ez = gf(e, S.z), lim = w + double(H[S.ext]) + 0.01;
		const double tq = clampd((ex - ax) * dx + (ez - az) * dz, 0, L), nx = ax + dx * tq - ex, nz = az + dz * tq - ez;
		if (nx * nx + nz * nz > lim * lim) continue;   // too far to touch any part of its hull
		const double yw = gf(e, S.yaw), s = std::sin(yw), c = std::cos(yw), z0 = H[S.z0], ze = H[S.z1], rr = double(H[S.r]) + w;
		const PackedVector3Array q = Geometry3D::get_singleton()->get_closest_points_between_segments(v3(ax, 0, az), v3(x1, 0, z1), v3(ex + s * z0, 0, ez + c * z0), v3(ex + s * ze, 0, ez + c * ze));
		const double px = q[0].x, pz = q[0].z, ox = px - q[1].x, oz = pz - q[1].z;
		if (ox * ox + oz * oz > rr * rr) continue;
		const double sx = x1 - ax, sz = z1 - az, L2 = sx * sx + sz * sz;
		hits.push_back({ (L2 > 1e-8 ? clampd(((px - ax) * sx + (pz - az) * sz) / L2, 0, 1) : 0.0) * L, e.v });
	}
	std::stable_sort(hits.begin(), hits.end(), [](const Hit &a, const Hit &b) { return a.t < b.t; });
	out.append(L);
	for (const Hit &h : hits) out.append(h.e);
	return out;
}

// Tower.credit for a tower nobody possesses
void KsShots::credit(Object *t, const FV &e, double dealt) {
	if (!(dealt > 0)) return;
	const SN &S = *sn;
	const Variant tv(t);
	const int64_t level = g(tv, S.level);
	const double behind = maxd(0, double(int64_t(g(Variant(Tw), S.max_level)) - level));
	t->set(S.xp, gf(tv, S.xp) + dealt * xp_mul * 0.75 * (1 + behind * 0.6) * xp_k * vet_k);
	if (gb(e, S.alive)) {
		Array A = g(e, S.t_ast);
		if (A.is_empty() || !same(A[0], tv)) { A.erase(tv); A.push_front(tv); if (A.size() > 3) A.resize(3); }
	}
	Tw->set(S.share_pool, double(Tw->get(S.share_pool)) + dealt * xp_mul * 0.3);
	t->set(S.dmg_total, gf(tv, S.dmg_total) + dealt);
	t->set(S.res, mind(100, gf(tv, S.res) + gf(tv, S.res_per_hit) * 0.35));
	if (level >= 4) t->call(S.check_stars);
}

// no shell, ward or mantlet: a blow lands on it like on any other foe
bool KsShots::bare(const FV &e) const {
	const SN &S = *sn;
	Dictionary d = g(e, S.def);
	if (db(d, S.shell_s)) return false;
	const Variant tr = dg(d, S.traits);
	if (tr.get_type() != Variant::DICTIONARY) return true;
	const Dictionary q = tr;
	return !db(q, S.warded) && !db(q, S.mantlet);
}

// Enemies.damage for a tower nobody possesses on a common living foe (bare): edit the two together. p: the shot that hit (its options are only
// written out when someone asks for them), or null and opts are the caller's
double KsShots::land(const FV &e, Object *t, const Variant &src, double amt, const String &dtype, double crit, double shred, bool dot, bool doom, Dictionary &opts, KsProj *p, double hx, double hy, double hz) {
	const SN &S = *sn;
	const double hemo = gf(e, S.bleed_hemo);
	double m = gf(e, S.dmg_taken_mul) * (1.0 + gf(e, S.mark_amt)) * (hemo != 0.0 ? 1.0 + mind(0.6, hemo * gf(e, S.bleed_n)) : 1.0);
	m *= hide_a;
	if (crit > 0.0) m *= crit;
	double a = amt * (m * hide_b), dealt = 0.0;
	hide_a = hide_b = 1.0;
	const double plates = gf(e, S.plates);
	if (plates > 0.0 && dtype != "true") {
		double pm = dtype == S.pierce ? 0.3 : (dtype == S.blast || dtype == "melee" ? 1.25 : 1.0);
		if (shred > 0.0) pm *= shred;
		const double pa = a * pm;
		if (pa >= plates) { dealt += plates; a = (pa - plates) / pm; gs(e, S.plates, 0.0); E->call(S.break_plates, e, src); }
		else {
			gs(e, S.plates, plates - pa); dealt += pa; a = 0.0;
			const double f = (plates - pa) / gf(e, S.plate_max);
			const int64_t want = f < 0.25 ? 7 : (f < 0.5 ? 3 : (f < 0.75 ? 1 : 0)), hide = g(e, S.hide);
			if (want != (hide & 7)) { gs(e, S.hide, (hide & 8) | want); E->call(S._fx, S.plate_chip, Array::make(e)); }
		}
	}
	double hp = gf(e, S.hp);
	if (a > 0.0) { const double before = hp; hp -= a; gs(e, S.hp, hp); dealt += mind(a, before); }
	const double age = gf(e, S.age);
	if (dealt > 0.0) gs(e, S.hurt_t, age);
	auto fill = [&]() {
		if (!p || !opts.is_empty()) return;
		opts[S.dir] = v3(p->vx, 0, p->vz).normalized(); if (crit > 0.0) opts[S.crit] = crit; opts[S.shred] = shred;
		if (gb(e, S.big)) opts[S.at] = v3(hx, hy, hz);
	};
	if (!dot) {
		gs(e, S.flash, mind(1.0, gf(e, S.flash) + 0.7));
		if (dealt > 0.0) {
			gs(e, S.recoil, mind(1.0, gf(e, S.recoil) + 0.25 + dealt / maxd(1.0, gf(e, S.max_hp)) * 2.0));
			if (dtype != S.fire && !(now_s - gf(e, S.fx_t) < 0.07)) { fill(); E->call(S._fx, S.impact, Array::make(e, dtype, dealt, opts.get(S.fx_dir, opts.get(S.dir, Variant())), src, opts)); }
		}
	}
	gs(e, S.last_hit_t, age);
	if (!doom && gf(e, S.doom_t) > 0.0) gs(e, S.doom_acc, gf(e, S.doom_acc) + dealt);
	gs(e, S.last_src, src);
	credit(t, e, dealt);
	gs(e, S.die_type, dtype);
	if (gf(e, S.hp) <= 0.0) { fill(); E->call(S.kill, e, src, opts); }
	return dealt;
}

// Enemies.damage asks here first: what was dealt, or null when the blow is out of the ordinary (nothing has changed then)
Variant KsShots::hurt(const Variant &foe_v, double amt, const String &dtype, const Variant &src, const Dictionary &p_opts) {
	if (!E || !(amt > 0.0) || src.get_type() != Variant::OBJECT) return Variant();
	Object *t = src;
	if (!t || t->get_script() != tower_script || gb(src, sn->possessed)) return Variant();
	const SN &S = *sn;
	const FV e(foe_v);
	if (!e.r || !gb(e, S.alive) || gb(e, S.boss) || gb(e, S.warlord) || gb(e, S.brute)) return Variant();
	Dictionary opts = p_opts;
	hide_a = hide_b = 1.0;
	if (!bare(e)) {   // wards, mantlets and shells: what they take off a blow. One that makes a shell-back tuck in is Enemies.damage's
		const Dictionary d = g(e, S.def); const Variant tr = dg(d, S.traits); const bool magic = dtype == S.magic || dtype == S.fire;
		if (tr.get_type() == Variant::DICTIONARY) {
			const Dictionary q = tr;
			if (magic && db(q, S.warded)) hide_a *= db(opts, S.exorcise) ? 3.0 : 0.35;
			if (!magic && dtype != "true" && db(q, S.mantlet) && opts.has(S.dir)) {
				const Vector3 v = opts[S.dir]; const double yw = gf(e, S.yaw);
				if (v.x * std::sin(yw) + v.z * std::cos(yw) < -0.35) hide_a *= 0.25;
			}
		}
		if (db(d, S.shell_s) && dtype != "true") {
			if (gf(e, S.tuck_t) > 0.0) hide_b = SHELL_K;
			else if (!(gf(e, S.tuck_cd) > 0.0) && !db(opts, S.dot)) { hide_a = 1.0; return Variant(); }
		}
	}
	return land(e, t, src, amt, dtype, df(opts, S.crit, 0.0), df(opts, S.shred, 0.0), db(opts, S.dot), db(opts, S.doom), opts, nullptr, 0, 0, 0);
}

// Combat.ray's blows, one foe after another when they do nothing but hurt (a late railgun's round goes through forty)
void KsShots::blows(const Array &foes, double dmg, const String &dtype, const Variant &src, const Variant &shred) {
	for (int i = 0; i < foes.size(); i++) {
		const Variant v = foes[i];
		Dictionary o; o[sn->shred] = shred;
		if (hurt(v, dmg, dtype, src, o).get_type() == Variant::NIL) C->call("damage", v, dmg, dtype, src, o);
	}
}

// Combat._hop_on + _hop for a leap after the first of an arc that only hurts (q.fast): the nearest foe it has not struck, the bolt to him, the blow.
// The mark on the ground and the flash are Combat's, while the effects' budget lasts. 0: nobody in reach, 1: done, -1: nothing done, the GDScript's turn
int KsShots::leap(const Dictionary &q0) {
	const SN &S = *sn;
	if (!grid || !fx || !E) return -1;
	Dictionary q = q0;   // (the same one: what is set here the GDScript sees)
	const double x = q[S.q_x], y = q[S.q_y], z = q[S.q_z];
	Dictionary hit = q[S.q_hit];
	const Array N = grid->nearest_n(x, z, q[S.r], 1, hit, true);
	if (N.is_empty()) return 0;
	const Variant v = N[0], src = q[S.q_src]; const FV e(v);
	hit[v] = true; q[S.q_k] = int64_t(q[S.q_k]) + 1;
	const Dictionary df_ = g(e, S.def);
	const double ex = gf(e, S.x), ez = gf(e, S.z), ey = gf(e, S.y) + double(df_.get(S.center, 0.6)), d = q[S.q_d];   // (KsU.dk: without the foe's scale)
	fx->boltc(x, y, z, ex, ey, ez, { 1.6, 2.6, 4.2 }, 0.11, 0.18, 1);
	const String dtype = q[S.q_dtype];
	if (hurt(v, d, dtype, src, Dictionary()).get_type() == Variant::NIL) C->call("damage", v, d, dtype, src, Dictionary());
	q[S.q_x] = ex; q[S.q_y] = ey; q[S.q_z] = ez; q[S.q_d] = d * double(q[S.q_fall]);
	return 1;
}

Array KsShots::manuals() const {   // the shots he fired himself, in order (Combat.hand_sweep)
	Array out;
	for (int i = 0; i < projs.size(); i++) { const Variant v = projs[i]; const KsProj *p = Object::cast_to<KsProj>((Object *)v); if (p && p->manual) out.append(v); }
	return out;
}

// Combat.splash's blows when they do nothing but hurt: the same foes in the same order, the out of the ordinary ones by Combat.damage
void KsShots::splash_hurt(const Array &near, const Variant &direct, double x, double z, double r, double dmg, const String &dtype, const Variant &src, const Variant &shred, bool gnd) {
	const SN &S = *sn;
	Object *skip = direct.get_type() == Variant::OBJECT ? (Object *)direct : nullptr;
	for (int i = 0; i < near.size(); i++) {
		const Variant v = near[i]; const FV e(v);
		if ((skip && (Object *)v == skip) || (gnd && gb(e, S.kite))) continue;
		const double f = 1 - 0.5 * (hyp(gf(e, S.x) - x, gf(e, S.z) - z) / (r + 0.01));
		Dictionary o; o[S.shred] = shred;
		if (hurt(v, dmg * f, dtype, src, o).get_type() == Variant::NIL) C->call("damage", v, dmg * f, dtype, src, o);
	}
}

// Combat.hit_enemy + Enemies.damage for a tower's plain shot on a common foe. Everything out of the ordinary (the captain's shots, a
// possessed tower, bosses and brutes, shell-backs, wards, shots that bounce, chain, lodge or pin) is left to the GDScript, before
// anything has changed. Edit those two functions and this one together
void KsShots::strike(KsProj *p, const FV &e, double hx, double hy, double hz) {
	const SN &S = *sn;
	if (p->plain < 0) {
		p->plain = p->manual || db(p->st, S.knock) ? 0 : 1;
		for (const String &k : S.odd) if (p->plain && db(p->fx, k)) p->plain = 0;
		if (p->plain) {
			Array ks = p->st.keys();
			for (int i = 0; i < ks.size(); i++) { const String k = ks[i]; if (k != S.shred && k != S.detect) p->plain = 2; }
			for (const String &k : S.laid) if (db(p->fx, k)) p->plain = 2;
		}
	}
	Object *t = p->src.get_type() == Variant::OBJECT ? (Object *)p->src : nullptr;
	bool fast = E && fx && p->plain && t && t->get_script() == tower_script && !gb(p->src, S.possessed) && !(gf(p->src, S.over_t) > 0) && foe(e) && gb(e, S.alive) && p->dmg > 0.0 && !gb(e, S.boss) && !gb(e, S.warlord) && !gb(e, S.brute);
	if (!fast || !bare(e)) { C->call(S.hit_enemy, p, e, hx, hy, hz); return; }
	p->hit[e] = true;
	double crit = 0.0;
	if (p->crit.get_type() == Variant::ARRAY) { Array c = p->crit; if (rnd() < double(c[0])) crit = double(c[1]); }
	const Variant src = p->src;   // (kept: the shot may be used again before this is over)
	const String dtype = p->dtype;
	Dictionary opts;
	land(e, t, src, p->dmg, dtype, crit, double(p->st.get(S.shred, p->fx.get(S.shredHit, 0))), false, false, opts, p, hx, hy, hz);
	if (p->plain == 2) C->call(S.apply_effects, e, src, p->st, p->fx, dtype);
	const String &k = p->kind;
	if (k == "orb" || k == "talisman" || k == "void" || k == "blood" || k.begins_with("shard")) C->call(S._hit_look, k, hx, hy, hz);
	if (p->splash != 0.0) C->call(S.splash_m, p, hx, hy, hz, e);
	if (p->pierce >= 50 && p->homing <= 0) { p->vy = 0; const double l = maxd(1e-6, hyp(p->vx, p->vz)); p->vx = p->vx / l * p->speed; p->vz = p->vz / l * p->speed; }
	p->pierce -= 1;
	if (p->pierce <= 0) {
		if (p->end_blast.booleanize()) C->call(S.end_blast, p);
		p->alive = false;
	}
}

void KsShots::step_one(Object *o, double dt) { if (!sn) sn = new SN(); KsProj *p = Object::cast_to<KsProj>(o); if (p) step(p, dt); }

// Combat.update's loop: every shot flies one step, the spent ones go back to the pool
void KsShots::run(double dt) {
	int n = 0;
	if (fx) fx->flying = projs.size();
	for (int i = 0; i < projs.size(); i++) {   // (grows as it goes: a bomb's bomblets, a ricochet, a kill's sparks are shot by the shots themselves)
		Ref<KsProj> p = projs[i];
		if (p->alive) step(p.ptr(), dt);
		if (p->alive) { if (n != i) projs[n] = p; n++; }
		else pool.append(p);
	}
	projs.resize(n);
}

// Combat.step(p, dt): same order, same maths; see scripts/combat/combat.gd
void KsShots::step(KsProj *p, double dt) {
	if (p->stuck_t > 0) {
		p->stuck_t -= dt;
		if (p->stuck_t <= 0) p->alive = false;
		return;
	}
	p->life -= dt; p->ttl += dt;
	const bool shell = p->shell;
	if (p->life <= 0) {
		if (shell) C->call(sn->detonate, p, p->x, maxd(p->y, gy(p->x, p->z)), p->z);
		else if (p->end_blast.booleanize()) C->call(sn->end_blast, p);
		p->alive = false;
		return;
	}
	if (p->homing > 0 && !shell) home(p, dt);
	if (p->top_attack && !p->dive) {
		p->vy -= 4 * dt;
		if (p->ttl > 0.55) { p->dive = 1; p->homing = maxd(p->homing, 6); p->speed *= 1.4; }
	}
	const double ox = p->x, oy = p->y, oz = p->z;
	if (p->grav > 0) { p->y += p->vy * dt - 0.5 * p->grav * dt * dt; p->vy -= p->grav * dt; }
	else p->y += p->vy * dt;
	p->x += p->vx * dt; p->z += p->vz * dt;
	if (p->wob != 0.0) {
		const double w = std::cos(p->ttl * 17 + p->wob) * 2.2 * maxd(0, 1 - p->ttl / (p->T > 0 ? p->T : 1.0)) * dt, l = maxd(1e-6, hyp(p->vx, p->vz));
		p->x += -p->vz / l * w; p->z += p->vx / l * w; p->y += std::sin(p->ttl * 13 + p->wob) * 0.8 * dt;
	}
	p->spin_a += p->spin_v * dt;
	if (p->wave.get_type() != Variant::NIL) C->call(sn->wave_step, p, ox, oy, oz);
	if (p->hug != 0.0) p->y = gy(p->x, p->z) + p->hug;
	if (p->manual && p->ttl > 0.03 && bool(C->call(sn->_rock_step, p, ox, oy, oz))) return;
	if (p->trail.booleanize()) {
		p->trail_t -= dt;
		if (p->trail_t <= 0) {
			const String tk = p->trail;
			p->trail_t = fx ? fx->trail_gap(tk, p->x, p->y, p->z) : 0.03;
			if (!fx || !fx->trail(tk, p->x, p->y, p->z, p->vx, p->vy, p->vz, p->scl, p->ttl, p->trail_t)) C->call(sn->_trail, p);
		}
	}
	if (p->tracer.booleanize()) C->call(sn->_tracer, p, ox, oy, oz);
	if (shell) {
		const double g0 = gy(p->x, p->z);
		if (p->y <= g0 + 0.05 && (p->vy < 0 || p->ttl > 0.12)) {
			const double d0 = oy - gy(ox, oz), d1 = p->y - g0, f = d0 > 0 ? clampd(d0 / maxd(1e-6, d0 - d1), 0, 1) : 1.0;
			const double hx = lerpd(ox, p->x, f), hz = lerpd(oz, p->z, f);
			C->call(sn->detonate, p, hx, gy(hx, hz), hz); p->alive = false;
		}
		return;
	}
	if (p->ttl > 0.05 && std::pow(p->x - ox, 2.0) + std::pow(p->y - oy, 2.0) + std::pow(p->z - oz, 2.0) > 2.25) {
		const double mx0 = (ox + p->x) * 0.5, my0 = (oy + p->y) * 0.5, mz0 = (oz + p->z) * 0.5;
		if (my0 < gy(mx0, mz0) - 0.1 && p->y >= gy(p->x, p->z) - 0.1) { p->x = mx0; p->y = my0; p->z = mz0; }
	}
	bool in_earth = false;
	if (p->ttl > 0.05 || p->y < oy) {
		const double g1 = gy(p->x, p->z);
		if (p->y < g1 - 0.1 && (p->ttl > 0.05 || oy > gy(ox, oz) + 0.5)) {
			if (p->pierce >= 50) { p->y = g1 + 0.6; p->vy = maxd(0, p->vy); }
			else {
				in_earth = true;
				const double d0 = oy - gy(ox, oz), d1 = p->y - g1, f = d0 > 0 ? clampd(d0 / maxd(1e-6, d0 - d1), 0, 1) : 1.0;
				p->x = lerpd(ox, p->x, f); p->y = lerpd(oy, p->y, f); p->z = lerpd(oz, p->z, f);
			}
		}
	}
	// swept collision with foes (segment o..p). A hit runs GDScript: from then on places are read again
	const double sx = p->x - ox, sz = p->z - oz, sy = p->y - oy, seg_l = hyp(sx, sz), radius = p->radius;
	// kept per thread and never freed: MinGW runs the destructor of a thread_local after its memory is gone, a crash when the game closes
	static thread_local std::vector<KsFoeStep::Near> *near_v = nullptr;
	if (!near_v) near_v = new std::vector<KsFoeStep::Near>();
	std::vector<KsFoeStep::Near> &near = *near_v;
	near.clear();
	Array ns;
	if (grid) grid->near((ox + p->x) / 2, (oz + p->z) / 2, seg_l / 2 + 1.2, near);
	else ns = C->call(sn->near, (ox + p->x) / 2, (oz + p->z) / 2, seg_l / 2 + 1.2);
	const int nn = grid ? int(near.size()) : int(ns.size());
	bool struck = !grid;
	for (int i = 0; i < nn && p->alive; i++) {
		const FV e = grid ? grid->at(near[i].k) : Variant(ns[i]);
		const double exx = struck ? gf(e, sn->x) : near[i].x, ezz = struck ? gf(e, sn->z) : near[i].z;
		const double ex = exx - ox, ez = ezz - oz;
		const double t = seg_l > 1e-6 ? clampd((ex * sx + ez * sz) / (seg_l * seg_l), 0, 1) : 0.0;
		const double cx = ox + sx * t, cz = oz + sz * t, cy = oy + sy * t;
		double er, ec;
		if (grid) { er = grid->def_rad(near[i].k); ec = 0; } else { Dictionary d = g(e, sn->def); er = d.get(sn->rad, 0.8); ec = d.get(sn->center, 0.6); }
		const double r = er * 0.62 + radius, dx = exx - cx, dz = ezz - cz;
		if (dx * dx + dz * dz > r * r) continue;
		if (gb(e, sn->untargetable) || gb(e, sn->big) || p->hit.has(e)) continue;
		if (grid) ec = grid->def_ctr(near[i].k);
		const double ey = gf(e, sn->y);
		if (cy < ey - 0.2 || cy > ey + ec * 2 + 0.6) continue;
		if (gb(e, sn->smoke) && gf(e, sn->reveal_t) <= 0 && !p->manual && !db(p->st, sn->detect)) continue;
		strike(p, e, cx, cy, cz);
		struck = true;
	}
	if (p->alive && !big_v.empty()) {
		const double mx = (ox + p->x) / 2, mz = (oz + p->z) / 2, reach = hyp(p->x - ox, p->z - oz) / 2 + radius + 0.01, far2 = (reach + big_r) * (reach + big_r);
		for (size_t i = 0; i < big_v.size(); i++) {
			const FV &e = big_v[i];
			const double bx = gf(e, sn->x) - mx, bz = gf(e, sn->z) - mz;
			if (bx * bx + bz * bz > far2) continue;
			if (!gb(e, sn->alive) || gb(e, sn->untargetable)) continue;
			if (!big_try(p, e, bx, bz, reach, ox, oy, oz, sy)) break;
		}
	}
	if (in_earth && p->alive) C->call(sn->in_ground, p, ox, oy, oz);
}

// Combat.render: one MultiMesh a model (Combat._model_info names it once), and the glow riding some of them
void KsShots::draw() {
	for (Model &m : models) m.n = 0;
	RenderingServer *R = RenderingServer::get_singleton();
	for (int i = 0; i < projs.size(); i++) {
		KsProj *p = Object::cast_to<KsProj>((Object *)projs[i]);
		if (p->mk < 0) {
			const bool lk = !p->look.is_empty(); const String key = lk ? p->look : p->kind;
			const std::string name(key.utf8().get_data()), id = (lk ? "~" : "") + name;
			auto it = kind_of.find(id);
			if (it == kind_of.end()) {
				Array I = C->call(sn->_model_info, key, lk);   // [is there one, its MultiMesh, most of them, glow size, glow colour]
				Kind q; q.model = -1; q.gs = I[3]; q.glows = q.gs > 0;
				if (q.glows) { Array c = I[4]; q.gc = { double(c[0]), double(c[1]), double(c[2]) }; }
				if (bool(I[0])) {
					auto mt = model_of.find(name);
					if (mt == model_of.end()) { mt = model_of.emplace(name, int(models.size())).first; models.push_back({ RID(I[1]), int(I[2]), 0 }); }
					q.model = mt->second;
				}
				it = kind_of.emplace(id, int(kinds.size())).first; kinds.push_back(q);
			}
			p->mk = it->second;
		}
		const Kind &q = kinds[p->mk];
		if (q.model < 0) continue;
		Model &m = models[q.model];
		if (m.n >= m.cap) continue;
		Vector3 d = v3(p->vx, p->vy, p->vz);
		d = d.length_squared() > 1e-10 ? d.normalized() : Vector3(0, 0, 1);
		Basis b;
		if (p->tumble) b = Basis(p->tax, real_t(p->spin_a));
		else {
			b = Basis::looking_at(-d, std::abs(d.y) < 0.99 ? Vector3(0, 1, 0) : Vector3(1, 0, 0));
			if (p->spin_v != 0.0) b = b * Basis(Vector3(0, 0, 1), real_t(p->spin_a));
		}
		const real_t s = real_t(p->scl);
		R->multimesh_instance_set_transform(m.mm, m.n++, Transform3D(b.scaled_local(Vector3(s, s, s)), v3(p->x, p->y, p->z)));
		if (q.glows && fx) fx->immc(p->x, p->y, p->z, q.gs, q.gc, 0.9);
	}
	for (const Model &m : models) R->multimesh_set_visible_instances(m.mm, m.n);
}
