#include "ks_shots.h"
#include "ks_foe_step.h"
#include "ks_world.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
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

#define SNL(X) X{ #X }
struct SN {
	StringName SNL(_H), SNL(_HF), SNL(water_y), SNL(bridges), SNL(ground_y), SNL(height),
			SNL(alive), SNL(scale), SNL(boss), SNL(def), SNL(_hsc), SNL(_hboss), SNL(_hdef), SNL(_hbig), SNL(_hull), SNL(big), SNL(_hull_foe),
			SNL(stuck_t), SNL(life), SNL(ttl), SNL(shell), SNL(end_blast), SNL(homing), SNL(target), SNL(top_attack), SNL(dive), SNL(grav),
			SNL(hs), SNL(speed), SNL(x), SNL(y), SNL(z), SNL(vx), SNL(vy), SNL(vz), SNL(wob), SNL(T), SNL(spin_a), SNL(spin_v), SNL(wave),
			SNL(hug), SNL(manual), SNL(trail), SNL(trail_t), SNL(tracer), SNL(pierce), SNL(radius), SNL(hit), SNL(st), SNL(untargetable),
			SNL(smoke), SNL(reveal_t), SNL(detonate), SNL(_home), SNL(wave_step), SNL(_rock_step), SNL(_trail), SNL(_tracer), SNL(hit_enemy),
			SNL(_big_try), SNL(in_ground), SNL(near), SNL(get_script);
	String center{ "center" }, rad{ "rad" }, detect{ "detect" }, z0{ "z0" }, z1{ "z1" }, r{ "r" };
};
SN *sn = nullptr;
inline Variant g(const Variant &o, const StringName &k) { bool ok; return o.get_named(k, ok); }
inline double gf(const Variant &o, const StringName &k) { return double(g(o, k)); }
inline bool gb(const Variant &o, const StringName &k) { return g(o, k).booleanize(); }
} // namespace

void KsShots::_bind_methods() {
	ClassDB::bind_method(D_METHOD("begin", "combat", "world", "grid", "foe_script", "bigs", "big_r"), &KsShots::begin);
	ClassDB::bind_method(D_METHOD("track", "list", "foe_script", "combat"), &KsShots::track);
	ClassDB::bind_method(D_METHOD("step", "p", "dt"), &KsShots::step);
}

void KsShots::begin(Object *combat, Object *world, Object *grid_obj, const Variant &fs, const Array &bg, double br) {
	big_r = br;
	if (!sn) sn = new SN();
	C = combat; Wn = world; foe_script = fs; bigs = bg;
	grid = grid_obj ? Object::cast_to<KsFoeStep>(grid_obj) : nullptr;
	if (!Wd) Wd = new KsWorld();
	Wd->load(Wn);
}

KsShots::~KsShots() { delete Wd; }

double KsShots::gy(double x, double z) const { return Wd->ground_y(x, z); }

// Combat.track_bigs for a list of Foes: [bigs, big_r], or null when the list holds anything else (the GDScript does those)
Variant KsShots::track(const Array &list, const Variant &fs, Object *combat) {
	if (!sn) sn = new SN();
	foe_script = fs; C = combat;
	Array out; double br = 0.0;
	for (int i = 0; i < list.size(); i++) {
		const Variant &ev = list[i];
		if (ev.get_type() != Variant::OBJECT) return Variant();
		Object *e = ev;
		if (!e || e->get_script() != foe_script) return Variant();
		if (!gb(ev, sn->alive)) continue;
		// Combat._hull_foe: refresh the hull when scale, boss or def changed
		if (!(gf(ev, sn->_hsc) == gf(ev, sn->scale)) || gb(ev, sn->_hboss) != gb(ev, sn->boss) || !UtilityFunctions::is_same(g(ev, sn->_hdef), g(ev, sn->def)))
			C->call(sn->_hull_foe, ev);
		bool b = gb(ev, sn->_hbig);
		e->set(sn->big, b ? 1 : 0);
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

namespace {
// the shot's moving fields: read once, written back (only what changed) before any GDScript sees the shot
struct PF {
	Object *o; Variant v;
	double x, y, z, vx, vy, vz, life, ttl, spin_a, homing, speed;
	double x0, y0, z0, vx0, vy0, vz0, life0, ttl0, spin_a0, homing0, speed0;
	void snap() { x0 = x; y0 = y; z0 = z; vx0 = vx; vy0 = vy; vz0 = vz; life0 = life; ttl0 = ttl; spin_a0 = spin_a; homing0 = homing; speed0 = speed; }
	void load() {
		x = gf(v, sn->x); y = gf(v, sn->y); z = gf(v, sn->z); vx = gf(v, sn->vx); vy = gf(v, sn->vy); vz = gf(v, sn->vz);
		snap();
	}
	void reload_v() { vx = gf(v, sn->vx); vy = gf(v, sn->vy); vz = gf(v, sn->vz); vx0 = vx; vy0 = vy; vz0 = vz; }
	inline void put1(const StringName &k, double now, double old) { if (!(now == old) || std::isnan(now) != std::isnan(old)) o->set(k, now); }
	void put() {
		put1(sn->x, x, x0); put1(sn->y, y, y0); put1(sn->z, z, z0); put1(sn->vx, vx, vx0); put1(sn->vy, vy, vy0); put1(sn->vz, vz, vz0);
		put1(sn->life, life, life0); put1(sn->ttl, ttl, ttl0); put1(sn->spin_a, spin_a, spin_a0); put1(sn->homing, homing, homing0);
		put1(sn->speed, speed, speed0);
		snap();
	}
};
} // namespace

// Combat.step(p, dt): same order, same maths; see scripts/combat/combat.gd
void KsShots::step(Object *po, double dt) {
	if (!sn) sn = new SN();
	PF p; p.o = po; p.v = Variant(po);
	const Variant &pv = p.v;
	double stuck_t = gf(pv, sn->stuck_t);
	if (stuck_t > 0) {
		stuck_t -= dt;
		po->set(sn->stuck_t, stuck_t);
		if (stuck_t <= 0) po->set(sn->alive, false);
		return;
	}
	p.life = gf(pv, sn->life) - dt; p.ttl = gf(pv, sn->ttl) + dt;
	p.homing = gf(pv, sn->homing); p.speed = gf(pv, sn->speed); p.spin_a = gf(pv, sn->spin_a);
	p.load();
	p.life0 = NAN; p.ttl0 = NAN;   // always written
	bool shell = gb(pv, sn->shell);
	if (p.life <= 0) {
		p.put();
		if (shell) C->call(sn->detonate, pv, p.x, maxd(p.y, gy(p.x, p.z)), p.z);
		else if (gb(pv, sn->end_blast)) C->call(sn->end_blast, pv);
		po->set(sn->alive, false);
		return;
	}
	if (p.homing > 0 && !shell) {
		// a plain live foe is followed here; anything else (a big hull, a lost target, other targets) by Combat._home
		Variant t = g(pv, sn->target);
		bool fast = false;
		bool top = gb(pv, sn->top_attack);
		if (t.get_type() == Variant::OBJECT) {
			Object *to = t;
			if (to && to->get_script() == foe_script && gb(t, sn->alive) && int64_t(g(t, sn->big)) == 0) fast = true;
		}
		if (fast) {
			if (!top || int64_t(g(pv, sn->dive)) != 0) {
				Dictionary df = g(t, sn->def);
				double ctr = double(df.get(sn->center, 0.6)) * gf(t, sn->scale);
				Vector3 h(real_t(gf(t, sn->x)), real_t(gf(t, sn->y) + ctr), real_t(gf(t, sn->z)));
				double k = mind(1.0, p.homing * dt);
				double grav = gf(pv, sn->grav);
				if (grav > 0) {
					double hs = gf(pv, sn->hs);
					double ddx = h.x - p.x, ddz = h.z - p.z; double dd = maxd(1e-3, std::sqrt(ddx * ddx + ddz * ddz)); double T = maxd(0.06, dd / hs);
					p.vx = lerpd(p.vx, ddx / dd * hs, k); p.vz = lerpd(p.vz, ddz / dd * hs, k); p.vy = lerpd(p.vy, (h.y - p.y) / T + 0.5 * grav * T, k);
				} else {
					Vector3 d = Vector3(real_t(h.x - p.x), real_t(h.y - p.y), real_t(h.z - p.z)).normalized() * real_t(p.speed);
					Vector3 vv = Vector3(real_t(lerpd(p.vx, d.x, k)), real_t(lerpd(p.vy, d.y, k)), real_t(lerpd(p.vz, d.z, k))).normalized() * real_t(p.speed);
					p.vx = vv.x; p.vy = vv.y; p.vz = vv.z;
				}
			}
		} else {
			p.put();
			C->call(sn->_home, pv, dt);
			p.reload_v();
		}
	}
	if (gb(pv, sn->top_attack) && int64_t(g(pv, sn->dive)) == 0) {
		p.vy -= 4 * dt;
		if (p.ttl > 0.55) { po->set(sn->dive, 1); p.homing = maxd(p.homing, 6); p.speed *= 1.4; }
	}
	double ox = p.x, oy = p.y, oz = p.z;
	double grav = gf(pv, sn->grav);
	if (grav > 0) { p.y += p.vy * dt - 0.5 * grav * dt * dt; p.vy -= grav * dt; }
	else p.y += p.vy * dt;
	p.x += p.vx * dt; p.z += p.vz * dt;
	double wob = gf(pv, sn->wob);
	if (wob != 0.0) {
		double T = gf(pv, sn->T);
		double w = std::cos(p.ttl * 17 + wob) * 2.2 * maxd(0, 1 - p.ttl / (T > 0 ? T : 1.0)) * dt; double l = maxd(1e-6, std::sqrt(p.vx * p.vx + p.vz * p.vz));
		p.x += -p.vz / l * w; p.z += p.vx / l * w; p.y += std::sin(p.ttl * 13 + wob) * 0.8 * dt;
	}
	p.spin_a += gf(pv, sn->spin_v) * dt;
	p.put();
	if (g(pv, sn->wave).get_type() != Variant::NIL) C->call(sn->wave_step, pv, ox, oy, oz);
	double hug = gf(pv, sn->hug);
	if (hug != 0.0) { p.y = gy(p.x, p.z) + hug; p.put(); }
	bool manual = gb(pv, sn->manual);
	if (manual && p.ttl > 0.03 && bool(C->call(sn->_rock_step, pv, ox, oy, oz))) return;
	if (gb(pv, sn->trail)) {
		double tt = gf(pv, sn->trail_t) - dt;
		if (tt <= 0) { po->set(sn->trail_t, 0.03); C->call(sn->_trail, pv); }
		else po->set(sn->trail_t, tt);
	}
	if (gb(pv, sn->tracer)) C->call(sn->_tracer, pv, ox, oy, oz);
	if (shell) {
		double g0 = gy(p.x, p.z);
		if (p.y <= g0 + 0.05 && (p.vy < 0 || p.ttl > 0.12)) {
			double d0 = oy - gy(ox, oz), d1 = p.y - g0;
			double f = d0 > 0 ? clampd(d0 / maxd(1e-6, d0 - d1), 0, 1) : 1.0;
			double hx = lerpd(ox, p.x, f), hz = lerpd(oz, p.z, f);
			C->call(sn->detonate, pv, hx, gy(hx, hz), hz); po->set(sn->alive, false);
		}
		return;
	}
	if (p.ttl > 0.05 && std::pow(p.x - ox, 2.0) + std::pow(p.y - oy, 2.0) + std::pow(p.z - oz, 2.0) > 2.25) {
		double mx0 = (ox + p.x) * 0.5, my0 = (oy + p.y) * 0.5, mz0 = (oz + p.z) * 0.5;
		if (my0 < gy(mx0, mz0) - 0.1 && p.y >= gy(p.x, p.z) - 0.1) { p.x = mx0; p.y = my0; p.z = mz0; }
	}
	bool in_earth = false;
	if (p.ttl > 0.05 || p.y < oy) {
		double g1 = gy(p.x, p.z);
		if (p.y < g1 - 0.1 && (p.ttl > 0.05 || oy > gy(ox, oz) + 0.5)) {
			if (int64_t(g(pv, sn->pierce)) >= 50) { p.y = g1 + 0.6; p.vy = maxd(0, p.vy); }
			else {
				in_earth = true;
				double d0 = oy - gy(ox, oz), d1 = p.y - g1;
				double f = d0 > 0 ? clampd(d0 / maxd(1e-6, d0 - d1), 0, 1) : 1.0;
				p.x = lerpd(ox, p.x, f); p.y = lerpd(oy, p.y, f); p.z = lerpd(oz, p.z, f);
			}
		}
	}
	p.put();
	// swept collision with foes (segment o..p)
	double sx = p.x - ox, sz = p.z - oz, sy = p.y - oy, seg_l = std::sqrt(sx * sx + sz * sz);
	double radius = gf(pv, sn->radius);
	Array ns = grid ? grid->in_radius((ox + p.x) / 2, (oz + p.z) / 2, seg_l / 2 + 1.2)
					: Array(C->call(sn->near, (ox + p.x) / 2, (oz + p.z) / 2, seg_l / 2 + 1.2));
	bool alive = true;
	if (ns.size()) {
		Dictionary hit = g(pv, sn->hit);
		Variant stv; int detect = -1;
		for (int i = 0; i < ns.size(); i++) {
			if (!alive) break;
			const Variant &e = ns[i];
			if (gb(e, sn->untargetable) || gb(e, sn->big) || hit.has(e)) continue;
			double exx = gf(e, sn->x), ezz = gf(e, sn->z);
			double ex = exx - ox, ez = ezz - oz;
			double t = seg_l > 1e-6 ? clampd((ex * sx + ez * sz) / (seg_l * seg_l), 0, 1) : 0.0;
			double cx = ox + sx * t, cz = oz + sz * t, cy = oy + sy * t;
			Dictionary df = g(e, sn->def);
			double r = double(df.get(sn->rad, 0.8)) * 0.62 + radius;
			double dx = exx - cx, dz = ezz - cz;
			if (dx * dx + dz * dz > r * r) continue;
			double ey = gf(e, sn->y);
			if (cy < ey - 0.2 || cy > ey + double(df.get(sn->center, 0.6)) * 2 + 0.6) continue;
			if (gb(e, sn->smoke) && gf(e, sn->reveal_t) <= 0 && !manual) {
				if (detect < 0) { Dictionary st = g(pv, sn->st); detect = st.get(sn->detect, false).booleanize() ? 1 : 0; }
				if (!detect) continue;
			}
			C->call(sn->hit_enemy, pv, e, cx, cy, cz);
			alive = gb(pv, sn->alive);
		}
	}
	if (alive && bigs.size()) {
		double mx = (ox + p.x) / 2, mz = (oz + p.z) / 2; double reach = std::sqrt((p.x - ox) * (p.x - ox) + (p.z - oz) * (p.z - oz)) / 2 + radius + 0.01;
		double far2 = (reach + big_r) * (reach + big_r);
		for (int i = 0; i < bigs.size(); i++) {
			const Variant &e = bigs[i];
			if (!gb(e, sn->alive) || gb(e, sn->untargetable)) continue;
			double bx = gf(e, sn->x) - mx, bz = gf(e, sn->z) - mz;
			if (bx * bx + bz * bz > far2) continue;
			if (!bool(C->call(sn->_big_try, pv, e, bx, bz, reach, ox, oy, oz, sy))) { alive = false; break; }
		}
	}
	if (in_earth && alive) C->call(sn->in_ground, pv, ox, oy, oz);
}
