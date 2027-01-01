#include "ks_foe_step.h"
#include "ks_path.h"
#include "ks_rec.h"
#include "ks_shots.h"
#include "ks_world.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <algorithm>
#include <cmath>
#include <unordered_map>
#include <vector>

using namespace godot;

namespace {
const double PI_ = 3.14159265358979323846, TAU_ = 6.28318530717958647692, CROWD_RELAX = 0.35;
const int UNDER_SLICES[4] = { 0, 2, 5, 7 };
const int UNDER_ALL[8] = { 0, 1, 2, 3, 4, 5, 6, 7 };

inline double clampd(double v, double a, double c) { return v < a ? a : (v > c ? c : v); }
inline double damp(double a, double b, double k, double dt) { return b + (a - b) * std::exp(-k * dt); }
inline double smooth(double e0, double e1, double x) { double t = clampd((x - e0) / (e1 - e0), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
inline double lerpd(double a, double b, double t) { return a + (b - a) * t; }
inline bool approx(double a, double b) {   // Math::is_equal_approx
	if (a == b) return true;
	double tol = 0.00001 * std::abs(a);
	if (tol < 0.00001) tol = 0.00001;
	return std::abs(a - b) < tol;
}
inline double wrapd(double v, double mn, double mx) {   // Math::wrapf
	double range = mx - mn;
	if (std::abs(range) < 0.00001) return mn;
	double r = v - (range * std::floor((v - mn) / range));
	if (approx(r, mx)) return mn;
	return r;
}
inline double ang_diff(double a, double b) { return wrapd(b - a, -PI_, PI_); }
inline double ang_approach(double a, double b, double step) { double d = ang_diff(a, b); return std::abs(d) <= step ? b : a + (d > 0 ? 1.0 : (d < 0 ? -1.0 : 0.0)) * step; }

#define SNL(X) X{ #X }
struct SN {
	KsKey SNL(_rad), SNL(gait), SNL(_sp), SNL(train), SNL(lane), SNL(lane0), SNL(boss), SNL(kite), SNL(path), SNL(L), SNL(s),
			SNL(cap_on), SNL(blocker), SNL(cx), SNL(cz), SNL(x), SNL(z), SNL(heat), SNL(heart_boss), SNL(yaw), SNL(hunt_r), SNL(flanker),
			SNL(full), SNL(lunge_cd), SNL(lunge_t), SNL(size), SNL(flank), SNL(weave), SNL(age), SNL(w_hz), SNL(w_ph), SNL(hole_k), SNL(sep),
			SNL(thrust_t), SNL(tx), SNL(tz), SNL(n), SNL(STEP), SNL(y), SNL(at_wall), SNL(hmx), SNL(hmz), SNL(vxs), SNL(vzs), SNL(turn),
			SNL(bend), SNL(v), SNL(lean), SNL(v_prev), SNL(pitch_a), SNL(crowd_v), SNL(pitch), SNL(recoil), SNL(dive_t), SNL(dive_cd),
			SNL(kites), SNL(bombed), SNL(phase), SNL(roll), SNL(hop_t), SNL(burst_t), SNL(stun_t), SNL(rear_t), SNL(flinch), SNL(flinch_dir),
			SNL(tw_t), SNL(tw), SNL(tw_dir), SNL(tw_y), SNL(wall_t), SNL(_atk_style), SNL(tele_w), SNL(atk_m), SNL(atk_t), SNL(atk_dir),
			SNL(atk_y), SNL(dist), SNL(_under), SNL(_under_len), SNL(scale), SNL(_lx), SNL(_lz), SNL(_lyaw), SNL(_lsc), SNL(_lg),
			SNL(em_t), SNL(em_d), SNL(fl_t), SNL(em_x), SNL(em_y), SNL(em_z), SNL(em_h), SNL(ground), SNL(cap), SNL(lift), SNL(world),
			SNL(water_y), SNL(bridges), SNL(_H), SNL(_HF), SNL(ground_y),
			SNL(alive), SNL(past_outer), SNL(outer_sec), SNL(_cdef), SNL(def), SNL(_cache_def), SNL(_tr), SNL(spawn_t), SNL(flash), SNL(_shell),
			SNL(tuck_t), SNL(tuck_cd), SNL(tuck), SNL(_center), SNL(_fx), SNL(slow_t), SNL(slow_mul), SNL(mark_t), SNL(mark_amt), SNL(reveal_t),
			SNL(haste_t), SNL(smoke_until), SNL(smoke), SNL(burn_t), SNL(burn_dps), SNL(burn_src), SNL(damage), SNL(poison_t), SNL(poison_dps),
			SNL(poison_src), SNL(bleed_t), SNL(bleed_n), SNL(bleed_per), SNL(bleed_src), SNL(bleed_hemo), SNL(rot_t), SNL(rot_n), SNL(rot_per),
			SNL(rot_src), SNL(doom_t), SNL(doom_acc), SNL(doom_frac), SNL(doom_src), SNL(_regen), SNL(last_hit_t), SNL(hp), SNL(max_hp), SNL(_mech),
			SNL(mech_t), SNL(in_radius), SNL(update_boss), SNL(_spd), SNL(spd_mul), SNL(unwind), SNL(kb_heat), SNL(frenzy), SNL(kb_v), SNL(ext_s),
			SNL(_burst), SNL(burst_cd), SNL(_hopper), SNL(hop_cd), SNL(release), SNL(holds), SNL(stagger_t), SNL(block_t), SNL(hurt), SNL(hp_mul),
			SNL(block), SNL(u_atk_t), SNL(attack_move), SNL(_charger), SNL(knock), SNL(charm_t), SNL(charm_tick), SNL(last_src), SNL(surge), SNL(hz),
			SNL(acc), SNL(g_ph), SNL(herd_v), SNL(follow_v), SNL(v_want), SNL(step_acc), SNL(_fam), SNL(_sfx), SNL(voice_t), SNL(wall_off),
			SNL(stop_off), SNL(stop_snap), SNL(press_t), SNL(batter), SNL(in_hole), SNL(brute), SNL(rad), SNL(quiet), SNL(fx_fl), SNL(siege_t), SNL(_siege);
};
SN *sn = nullptr;
// The foe being stepped, with its own fields within reach (KsRec)
Object *g_co = nullptr;
KsRec *g_cr = nullptr;
inline void cur(Object *o) { g_co = o; g_cr = ks_rec(o); }
inline KsRec *rec(Object *o) { return o == g_co ? g_cr : ks_rec(o); }
inline Variant gv(Object *o, const KsKey &k) { KsRec *r = rec(o); return ks_own(r, k) ? ks_get_var(r, k) : o->get(k.n); }
inline double f(Object *o, const KsKey &k) { KsRec *r = rec(o); return ks_own(r, k) ? ks_f(r, k) : double(o->get(k.n)); }
inline bool b(Object *o, const KsKey &k) { KsRec *r = rec(o); return ks_own(r, k) ? ks_b(r, k) : o->get(k.n).booleanize(); }
template <class V_> inline void st(Object *o, const KsKey &k, const V_ &v) { KsRec *r = rec(o); if (ks_own(r, k)) ks_put(r, k, v); else o->set(k.n, v); }
inline void setd(Object *o, const KsKey &k, double old, double now) { if (!(old == now)) st(o, k, now); }

typedef KsWorld World;   // World.height / ground_y (native/src/ks_world.h)

typedef KsPath Path;     // GamePath.at (native/src/ks_path.h)

double atk_dur(const String &m) {
	if (m == "slam") return 0.5; if (m == "gore") return 0.42; if (m == "buck") return 0.55; if (m == "pounce") return 0.45;
	if (m == "shake") return 0.5; if (m == "whirl") return 0.6; if (m == "ram") return 0.5; if (m == "grind") return 0.8;
	return 0.5;
}
} // namespace

void KsFoeStep::_bind_methods() {
	ClassDB::bind_method(D_METHOD("pass1", "list", "dt", "sim_t", "freeze", "enemies", "castle", "csnap", "bosses", "cap", "mv"), &KsFoeStep::pass1);
	ClassDB::bind_method(D_METHOD("set_dots", "shots"), &KsFoeStep::set_dots);
	ClassDB::bind_method(D_METHOD("siege_due", "mv", "dt", "towers"), &KsFoeStep::siege_due);
	ClassDB::bind_method(D_METHOD("grid_build", "mv"), &KsFoeStep::grid_build);
	ClassDB::bind_method(D_METHOD("in_radius", "x", "z", "r"), &KsFoeStep::in_radius);
	ClassDB::bind_method(D_METHOD("firsts", "x", "z", "rng", "k", "detect", "exclude"), &KsFoeStep::firsts);
	ClassDB::bind_method(D_METHOD("nearest_n", "x", "z", "r", "n", "exclude", "detect"), &KsFoeStep::nearest_n);
	ClassDB::bind_method(D_METHOD("find", "x", "z", "rng", "mode", "opts"), &KsFoeStep::find);
	ClassDB::bind_method(D_METHOD("render_units", "list", "kinds", "view", "lod_k", "cam_on", "held", "now", "cap_unit", "sword_sc", "gait", "units"), &KsFoeStep::render_units);
	ClassDB::bind_method(D_METHOD("render", "list", "kinds", "view", "lod_k", "cam_on", "bosses_draw", "enemies"), &KsFoeStep::render);
	ClassDB::bind_method(D_METHOD("pass2", "mv", "dt", "ctx", "world"), &KsFoeStep::pass2);
}

void KsFoeStep::pass2(const Array &mv, double dt, Object *C, Object *world) {
	if (!sn) sn = new SN();
	World W; W.load(world); gw = W;
	std::unordered_map<Object *, Path> paths;
	bool cap_on = b(C, sn->cap_on);
	double Ccx = f(C, sn->cx), Ccz = f(C, sn->cz), Cheat = f(C, sn->heat); bool Cfull = b(C, sn->full);
	Array kites = C->get(sn->kites);
	// (these are never freed: at exit the engine is gone before a static String would be)
	static const String &XS = *new String("XS"), &S_ = *new String("S"), &WEAVE = *new String("weave"), &TURN = *new String("turn"), &ZB = *new String("zb"), &YB = *new String("yb"), &Z0 = *new String("z0"), &Z1 = *new String("z1");
	for (int ei = 0; ei < mv.size(); ei++) {
		Object *e = mv[ei]; cur(e);
		double rad = f(e, sn->_rad);
		Dictionary G = gv(e, sn->gait);
		double sp = f(e, sn->_sp);
		bool train = b(e, sn->train), boss = b(e, sn->boss), kite = b(e, sn->kite);
		Object *Po = gv(e, sn->path);
		auto pit = paths.find(Po);
		if (pit == paths.end()) { pit = paths.emplace(Po, Path()).first; pit->second.load(Po); }
		const Path &P = pit->second;
		double ex = f(e, sn->x), ez = f(e, sn->z), eyaw = f(e, sn->yaw), es = f(e, sn->s), age = f(e, sn->age);
		String size = gv(e, sn->size);
		// the lane breathes: a slow weave, and a swerve to hunt the captain; both fade near the wall
		double lane0v = f(e, sn->lane0);
		double lane_old = f(e, sn->lane), lane = lane_old;
		if (train) lane = lane0v;
		else if (!boss && !kite) {
			double wall_k = smooth(0.0, 8.0, P.L - es);
			double want = 0.0;
			double lunge_cd0 = f(e, sn->lunge_cd), lunge_cd = lunge_cd0;
			double lunge_t0 = f(e, sn->lunge_t), lunge_t = lunge_t0;
			Variant blk = gv(e, sn->blocker);
			if (cap_on && (blk.get_type() == Variant::NIL || (blk.get_type() == Variant::OBJECT && (Object *)blk == nullptr))) {
				double dx = Ccx - ex, dz = Ccz - ez, d2 = dx * dx + dz * dz, H = Cheat;
				bool hb = int64_t(f(e, sn->heart_boss)) != 0;
				double AR = hb ? 34.0 : 11.0 + 8.0 * H;
				if (d2 < AR * AR) {
					double fx = std::sin(eyaw), fz = std::cos(eyaw), ahead = dx * fx + dz * fz, dd = std::sqrt(d2);
					if (hb || ahead > -1.0 - 3.0 * H) {
						double side = -(dx * fz - dz * fx);
						bool hunter = f(e, sn->hunt_r) < 0.62 + 0.38 * H;
						double LW = hb ? 9.0 : 3.0 + 3.0 * H;
						if (b(e, sn->flanker) && !hunter && Cfull)
							want = dd < 8.0 ? ((side > 0 ? -1.0 : 1.0) * (1.5 + rad * 0.5) * (1.0 - dd / 8.0) * 1.5) : 0.0;
						else
							want = clampd(side, -LW, LW) * (hunter ? 1.0 : 0.85) * (1.0 - 0.6 * dd / AR);
						if (ahead > 1.5 && ahead < 6.0 && std::abs(side) < 2.0 && lunge_cd <= 0.0 && lunge_t <= 0.0 && size != XS) {
							lunge_t = 0.32; lunge_cd = 2.5 + UtilityFunctions::randf() * 2.5;
						}
					}
				}
			}
			lunge_cd -= dt;
			setd(e, sn->lunge_cd, lunge_cd0, lunge_cd); setd(e, sn->lunge_t, lunge_t0, lunge_t);
			double flank0 = f(e, sn->flank), flank = damp(flank0, want, 3.2, dt);
			setd(e, sn->flank, flank0, flank);
			lane = lane0v + (double(G[WEAVE]) * std::sin(age * f(e, sn->w_hz) * TAU_ + f(e, sn->w_ph)) + flank) * wall_k;
			double hk = f(e, sn->hole_k);
			if (hk != 0.0) lane *= 1.0 - 0.75 * hk;
		}
		setd(e, sn->lane, lane_old, lane);
		// position (a battering lunge pushes toward the wall)
		double px = ex, pz = ez;
		double sep0 = f(e, sn->sep), sep = sep0;
		if (sep != 0.0) {
			sep *= std::exp(-CROWD_RELAX * dt);
			if (std::abs(sep) < 1e-3) sep = 0.0;
			setd(e, sn->sep, sep0, sep);
		}
		double thrust0 = f(e, sn->thrust_t), thrust = thrust0;
		Path::Out o;
		P.at(es - (thrust > 0.0 ? std::sin(thrust * PI_) * 0.6 : 0.0), lane + sep, o, W);
		ex = o.x; ez = o.z;
		double y = o.y;
		int fi = std::min(P.n - 2, int(es / P.STEP));
		double slope = 0.0;
		if (P.y.size() == P.n) slope = (double(P.y[std::min(P.n - 1, fi + 2)]) - double(P.y[std::max(0, fi - 2)])) / (4.0 * P.STEP);
		bool at_wall = b(e, sn->at_wall);
		double yaw0 = eyaw;
		double v = f(e, sn->v);
		double bend0 = f(e, sn->bend), bend = bend0, lean0 = f(e, sn->lean), lean = lean0;
		if (boss || kite || at_wall || age < 0.05) eyaw = std::atan2(o.tx, o.tz);
		else {
			double kk = 1.0 - std::exp(-6.0 * dt);
			double hmx = f(e, sn->hmx), hmz = f(e, sn->hmz);
			double h0x = !std::isnan(hmx) ? hmx : o.tx * 0.01, h0z = !std::isnan(hmz) ? hmz : o.tz * 0.01;
			hmx = h0x + (ex - px - h0x) * kk; hmz = h0z + (ez - pz - h0z) * kk;
			st(e, sn->hmx, hmx); st(e, sn->hmz, hmz);
			double iv = 1.0 / std::max(1e-3, dt);
			st(e, sn->vxs, hmx * iv); st(e, sn->vzs, hmz * iv);
			double ml = std::sqrt(hmx * hmx + hmz * hmz) / std::max(1e-3, dt);
			double head = (ml > 0.12 && sp > 0.0) ? std::atan2(hmx * 0.6 + o.tx * ml * dt * 0.4, hmz * 0.6 + o.tz * ml * dt * 0.4) : std::atan2(o.tx, o.tz);
			double y0 = eyaw, turn = double(G[TURN]);
			if (train) {
				double tw_ = ang_diff(eyaw, std::atan2(o.tx, o.tz)) * (1.0 - std::exp(-2.5 * dt));
				eyaw += clampd(tw_, -turn * dt, turn * dt);
				double yr = dt > 0.0 ? ang_diff(y0, eyaw) / dt : 0.0;
				bend = damp(bend, clampd(0.5 * yr / std::max(0.6, std::abs(v)), -0.12, 0.12), 3.0, dt);
				lean = damp(lean, clampd(-yr * std::abs(v) * 0.015, -0.06, 0.06), 4.0, dt);
			} else {
				eyaw = ang_approach(eyaw, head, turn * dt);
				double yr = dt > 0.0 ? ang_diff(y0, eyaw) / dt : 0.0;
				bend = damp(bend, clampd(yr * 0.45, -0.8, 0.8), 5.0, dt);
				lean = damp(lean, clampd(-yr * std::abs(v) * 0.05, -0.28, 0.28), 4.0, dt);
			}
		}
		st(e, sn->x, ex); st(e, sn->z, ez); st(e, sn->tx, o.tx); st(e, sn->tz, o.tz);
		setd(e, sn->yaw, yaw0, eyaw); setd(e, sn->bend, bend0, bend); setd(e, sn->lean, lean0, lean);
		// weight: the nose dips as it surges and lifts as it pulls up
		double vp = f(e, sn->v_prev);
		double va = dt > 0.0 ? (v - vp) / dt : 0.0;
		setd(e, sn->v_prev, vp, v);
		double pa0 = f(e, sn->pitch_a);
		double pa = damp(pa0, clampd(va * 0.018 * (b(e, sn->crowd_v) ? 0.3 : 1.0), -0.1, 0.1), 6.0, dt);
		setd(e, sn->pitch_a, pa0, pa);
		double recoil0 = f(e, sn->recoil), recoil = recoil0;
		double pitch = -std::atan(slope) * 0.9 + pa - (recoil > 0.0 ? recoil * 0.16 : 0.0);
		if (recoil > 0.0) recoil = std::max(0.0, recoil - dt * 4.0);
		setd(e, sn->recoil, recoil0, recoil);
		double roll0 = f(e, sn->roll), roll = roll0;
		double phase = f(e, sn->phase);
		double stun_t = f(e, sn->stun_t);
		if (kite) {
			double dive_t0 = f(e, sn->dive_t), dive_t = dive_t0, dive_cd0 = f(e, sn->dive_cd), dive_cd = dive_cd0;
			if (dive_t > 0.0) dive_t = std::max(0.0, dive_t - dt);
			else {
				dive_cd -= dt;
				if (dive_cd <= 0.0) {
					Dictionary bombed = gv(e, sn->bombed);
					for (int k = 0; k < kites.size(); k++) {
						Array kt = kites[k];
						if (bombed.has(kt[2])) continue;
						double ddx = double(kt[0]) - ex, ddz = double(kt[1]) - ez, tdd = ddx * ddx + ddz * ddz;
						if (tdd < 56.0 && tdd > 12.0) { dive_t = 0.85; dive_cd = 2.5; break; }
					}
				}
			}
			setd(e, sn->dive_t, dive_t0, dive_t); setd(e, sn->dive_cd, dive_cd0, dive_cd);
			double dk = dive_t > 0.0 ? std::sin((1.0 - dive_t / 0.85) * PI_) : 0.0;
			y += 3.2 + std::sin(age * 2.2 + phase) * 0.3 + std::sin(age * (size == S_ ? 8.5 : 5.5) + phase) * 0.14 - dk * 2.3;
			roll = std::sin(age * 1.7 + phase) * 0.25; pitch = -0.15 + dk * 0.6;
		} else {
			double hop_t = f(e, sn->hop_t);
			if (hop_t > 0.0) {
				y += std::sin((1.0 - hop_t / 0.5) * PI_) * (1.2 + rad * 0.4);
				pitch -= 0.35 * std::cos((1.0 - hop_t / 0.5) * PI_);
			} else if (f(e, sn->burst_t) > 0.0) pitch -= 0.08;
		}
		if (stun_t > 0.0 && !boss) roll = std::sin(age * 40.0) * 0.05;
		else if (!kite) roll = lean;
		double rear0 = f(e, sn->rear_t);
		if (rear0 > 0.0) { pitch -= rear0 * 0.3; st(e, sn->rear_t, std::max(0.0, rear0 - dt * 4.0)); }
		double fl0 = f(e, sn->flinch);
		if (fl0 > 0.0) {
			double fl = std::max(0.0, fl0 - dt * 5.0); st(e, sn->flinch, fl);
			roll += f(e, sn->flinch_dir) * fl * 0.22; pitch += fl * 0.1;
		}
		// twitches, head-snaps, a shudder down the spine; the readable wind-up before each blow at the wall
		if (dt > 0.0) {
			double tw_t0 = f(e, sn->tw_t), tw_t = tw_t0 - dt;
			double tw0 = f(e, sn->tw), tw = tw0, twd0 = f(e, sn->tw_dir), twd = twd0;
			if (tw_t <= 0.0) {
				tw_t = 2.5 + UtilityFunctions::randf() * 4.0; tw = train ? 0.0 : 1.0; twd = UtilityFunctions::randf() < 0.5 ? -1.0 : 1.0;
			}
			if (train && v > 0.1) pitch += std::sin(age * 23.0 + phase) * 0.004;
			if (tw > 0.0) {
				tw = std::max(0.0, tw - dt * 6.5);
				double k2 = tw * tw;
				roll += twd * k2 * 0.12; pitch += std::sin(age * 71.0) * k2 * 0.03 - k2 * 0.04;
			}
			st(e, sn->tw_t, tw_t); setd(e, sn->tw, tw0, tw); setd(e, sn->tw_dir, twd0, twd);
			setd(e, sn->tw_y, f(e, sn->tw_y), 0.0);
			if (at_wall && stun_t <= 0.0 && !kite && !train) {
				double w = 1.0 - clampd(f(e, sn->wall_t) / 0.5, 0.0, 1.0);
				bool tele = b(e, sn->tele_w);
				if (w > 0.0) {
					Array sty = gv(e, sn->_atk_style);
					pitch -= w * w * double(sty[0]); y += w * w * double(sty[1]); roll += std::sin(age * 34.0) * w * double(sty[2]);
					if (!tele && w > 0.15) st(e, sn->tele_w, true);
				} else if (tele) st(e, sn->tele_w, false);
			}
		}
		// the attack move in progress
		String atk_m = gv(e, sn->atk_m);
		double atk_t0 = f(e, sn->atk_t), atk_y0 = f(e, sn->atk_y), atk_y = atk_y0;
		if (!atk_m.is_empty() && atk_t0 < 1.0) {
			double t = std::min(1.0, atk_t0 + dt / atk_dur(atk_m));
			st(e, sn->atk_t, t);
			double s1 = std::sin(t * PI_), dr = f(e, sn->atk_dir);
			if (atk_m == "slam") pitch -= t < 0.55 ? (std::sin(t / 0.55 * PI_ * 0.5) * 0.5) : ((1.0 - (t - 0.55) / 0.45) * 0.5 - std::sin((t - 0.55) / 0.45 * PI_) * 0.6);
			else if (atk_m == "gore") { atk_y = dr * std::sin(t * PI_ * 2.0) * 0.5 * (1.0 - t * 0.5); roll += dr * s1 * 0.3; pitch += s1 * 0.12; }
			else if (atk_m == "buck") { y += s1 * (0.25 + rad * 0.25); pitch += std::sin(t * PI_ * 2.0) * 0.35; }
			else if (atk_m == "pounce") { y += s1 * (0.35 + rad * 0.3); pitch -= std::sin(t * PI_ * 2.0) * 0.25; thrust = std::max(thrust, s1); }
			else if (atk_m == "shake") { atk_y = std::sin(t * 34.0) * 0.22 * (1.0 - t); roll += std::sin(t * 34.0 + 1.0) * 0.12 * (1.0 - t); pitch += s1 * 0.1; }
			else if (atk_m == "whirl") { double k3 = t * t * (3.0 - 2.0 * t); atk_y = dr * k3 * TAU_; roll -= dr * s1 * 0.2; }
			else if (atk_m == "ram") { thrust = std::max(thrust, s1); pitch += s1 * 0.04; }
			else if (atk_m == "grind") {
				double on = std::min(1.0, t * 6.0) * std::min(1.0, (1.0 - t) * 5.0);
				st(e, sn->dist, f(e, sn->dist) + dt * 16.0 * on); thrust = std::max(thrust, 0.75 * on); atk_y = std::sin(t * 90.0) * 0.04 * on;
				roll += std::sin(t * 77.0) * 0.06 * on; pitch -= 0.08 * on;
			}
			if (t >= 1.0) atk_y = 0.0;
		} else atk_y = 0.0;
		setd(e, sn->atk_y, atk_y0, atk_y); setd(e, sn->thrust_t, thrust0, thrust);
		// a long body never sinks into the ground: lift it until no slice of its underside is below the terrain
		Variant Uv = gv(e, sn->_under);
		double sc = f(e, sn->scale);
		if (Uv.get_type() == Variant::DICTIONARY && !kite && !boss && f(e, sn->_under_len) * sc > 1.2) {
			Dictionary U = Uv;
			double ulen = f(e, sn->_under_len);
			double sy = std::sin(eyaw), cy = std::cos(eyaw);
			Array zb = U[ZB], yb = U[YB];
			if (train) {
				double zt = double(U[Z0]) * sc, zn = double(U[Z1]) * sc;
				double gT = W.ground_y(ex + sy * zt, ez + cy * zt), gN = W.ground_y(ex + sy * zn, ez + cy * zn);
				pitch = -std::atan2(gN - gT, zn - zt) + (v > 0.1 ? std::sin(age * 23.0 + phase) * 0.004 : 0.0);
				roll = clampd(roll, -0.05, 0.05);
			}
			double spp = std::sin(pitch), cpp = std::cos(pitch), cr = std::cos(roll), lift = 0.0;
			double lmx = ex - f(e, sn->_lx), lmz = ez - f(e, sn->_lz);
			bool fresh = train || lmx * lmx + lmz * lmz > 0.04 || std::abs(eyaw - f(e, sn->_lyaw)) > 0.04 || !approx(sc, f(e, sn->_lsc));
			if (fresh) { st(e, sn->_lx, ex); st(e, sn->_lz, ez); st(e, sn->_lyaw, eyaw); st(e, sn->_lsc, sc); }
			PackedFloat32Array lg = gv(e, sn->_lg);
			const int *bs = (ulen * sc > 6.0 || train) ? UNDER_ALL : UNDER_SLICES;
			int nb = (ulen * sc > 6.0 || train) ? 8 : 4;
			for (int bi = 0; bi < nb; bi++) {
				int bb = bs[bi];
				double zz = double(zb[bb]) * sc;
				if (fresh) lg.set(bi, float(W.ground_y(ex + sy * zz * cpp, ez + cy * zz * cpp)));
				double wy = y - zz * spp + double(yb[bb]) * sc * cpp * cr;
				double g = lg[bi];
				if (g - wy > lift) lift = g - wy;
			}
			if (fresh) st(e, sn->_lg, lg);
			if (lift > 0.0) y += lift;
		}
		st(e, sn->pitch, pitch); setd(e, sn->roll, roll0, roll);
		st(e, sn->y, y);
		// a split child bursts out of its parent and hops to its own place on the road
		double em_t = f(e, sn->em_t), em_d = f(e, sn->em_d);
		if (em_t < em_d) {
			em_t += dt; st(e, sn->em_t, em_t);
			double k4 = f(e, sn->fl_t) > 0.0 ? clampd(em_t / em_d, 0.0, 1.0) : smooth(0.0, 1.0, em_t / em_d);
			st(e, sn->x, lerpd(f(e, sn->em_x), ex, k4)); st(e, sn->z, lerpd(f(e, sn->em_z), ez, k4));
			st(e, sn->y, lerpd(f(e, sn->em_y), y, k4) + std::sin(k4 * PI_) * f(e, sn->em_h));
		}
	}
	cur(nullptr);
}


// ---------------------------------------------------------------------------------------------------------------- pass 1
namespace {
inline Variant V(Object *o, const KsKey &k) { return gv(o, k); }
inline bool valid_obj(const Variant &v) { return v.get_type() == Variant::OBJECT && (Object *)v != nullptr; }
inline int sec_idx(double a) { int64_t r = (int64_t)std::round(a / (TAU_ / 8.0)); int64_t m = r % 8; if (m < 0) m += 8; return int(m); }
double size_dps(const String &s) {
	if (s == "XS") return 5.0; if (s == "S") return 8.0; if (s == "M") return 16.0; if (s == "L") return 34.0;
	if (s == "XL") return 70.0; if (s == "XXL") return 160.0; if (s == "BOSS") return 600.0; return 16.0;
}
// Castle._thru / stop_off (scripts/castle/castle.gd) from Castle.stop_snap()
struct CastleSnap {
	bool on = false, walls = false; double base = 0, keep_off = 0, off = 0, big = 1.7; int segs_n = 0; PackedByteArray holes; Array sec;
	void load(const Dictionary &d) {
		on = !d.is_empty(); if (!on) return;
		base = d["base"]; walls = d["walls"]; keep_off = d["keep_off"]; segs_n = int(d["segs_n"]); holes = d["holes"]; sec = d["sec"];
		off = d["off"]; big = d["big"];
	}
	static void ease_hole(Object *e, double to) {   // Castle.HOLE_EASE a step
		double k = f(e, sn->hole_k);
		if (k == to) return;
		st(e, sn->hole_k, std::fabs(to - k) <= 0.06 ? to : k + (to > k ? 0.06 : -0.06));
	}
	double thru(Object *e, double base_) const {
		Object *P = gv(e, sn->path);
		double s = f(e, sn->s);
		double sw = f(P, sn->L) - f(e, sn->wall_off) - base_;
		ease_hole(e, clampd(1.0 - (sw - s) / 10.0, 0.0, 1.0));
		if (s >= sw - 0.3) st(e, sn->in_hole, true);
		return keep_off;
	}
	template <class FC> double stop_off(Object *e, const FC &C) const {
		static const String &ON = *new String("on"), &BROKEN = *new String("broken");
		if (walls && b(e, sn->in_hole)) { ease_hole(e, 1.0); return keep_off; }
		bool hole = false; int si = -1;
		bool kite = C.kite;
		if (walls && !kite && !C.boss && !C.brute && !C.train) {
			if (C.drad * C.scale <= big && segs_n > 0) {
				si = sec_idx(std::atan2(f(e, sn->z), f(e, sn->x)));
				hole = holes[si] != 0;
			}
		}
		if (!hole) ease_hole(e, 0.0);
		if (kite || b(e, sn->past_outer) || sec.is_empty()) return hole ? thru(e, base) : base;
		if (si < 0) si = sec_idx(std::atan2(f(e, sn->z), f(e, sn->x)));
		Dictionary s = sec[si];
		if (!bool(s[ON]) || bool(s[BROKEN])) {
			st(e, sn->outer_sec, Variant());
			return hole ? thru(e, base) : base;
		}
		Object *P = gv(e, sn->path);
		if (f(e, sn->s) > f(P, sn->L) - f(e, sn->wall_off) - off + 0.8) {
			st(e, sn->past_outer, true); st(e, sn->outer_sec, Variant());
			return base;
		}
		st(e, sn->outer_sec, s);
		return off;
	}
};
} // namespace

// What pass 1 reads that is fixed per foe while its def is unchanged (all set at spawn or by Enemies._cache_def): read once,
// kept by instance id (never reused), refreshed when e.def is a different dictionary. Saves ~20 property reads a foe a step.
namespace {
struct FoeC {
	Variant def; Dictionary tr; String size, fam;
	double rad = 0, center = 0, spd = 0, scale = 1, drad = 1, gs = 0, ghz = 0, gacc = 0;
	bool kite = false, boss = false, brute = false, train = false, shell = false, regen = false, burst = false, hopper = false,
			charger = false, bigf = false, gyuki = false;
	int64_t mech = 0;
	uint32_t seen = 0;
};
std::unordered_map<uint64_t, FoeC> &g_fc = *new std::unordered_map<uint64_t, FoeC>();   // never destroyed: its Variants must not die after the engine
uint32_t g_fc_tick = 0;
FoeC &foe_c(Object *e, const Variant &def) {
	FoeC &c = g_fc[e->get_instance_id()];
	c.seen = g_fc_tick;
	if (c.def.get_type() == Variant::DICTIONARY && UtilityFunctions::is_same(c.def, def)) return c;
	static const String &RAD = *new String("rad"), &SURGE = *new String("surge"), &HZ = *new String("hz"), &ACC = *new String("acc"), &L_ = *new String("L"), &XL = *new String("XL"), &XXL = *new String("XXL"), &GYUKI = *new String("gyuki");
	c.def = def;
	Dictionary d = def;
	c.tr = gv(e, sn->_tr); c.rad = f(e, sn->_rad); c.center = f(e, sn->_center); c.spd = f(e, sn->_spd); c.scale = f(e, sn->scale);
	c.drad = double(d.get(RAD, 1));
	c.kite = b(e, sn->kite); c.boss = b(e, sn->boss); c.brute = b(e, sn->brute); c.train = b(e, sn->train); c.shell = b(e, sn->_shell);
	c.regen = b(e, sn->_regen); c.burst = b(e, sn->_burst); c.hopper = b(e, sn->_hopper); c.charger = b(e, sn->_charger);
	c.mech = int64_t(f(e, sn->_mech));
	c.size = gv(e, sn->size); c.fam = gv(e, sn->_fam);
	c.bigf = c.size == L_ || c.size == XL || c.size == XXL; c.gyuki = c.fam == GYUKI;
	Dictionary G = gv(e, sn->gait);
	c.gs = G[SURGE]; c.ghz = G[HZ]; c.gacc = G[ACC];
	return c;
}
} // namespace

PackedInt32Array KsFoeStep::pass1(const Array &list_c, double dt, double sim_t, bool freeze, Object *EN, Object *castle, const Dictionary &csnap,
		Object *bosses, Object *cap, Array mv) {
	if (!sn) sn = new SN();
	Array list = list_c;   // the same Array (shared): compacted in place like the GDScript loop
	CastleSnap CS; CS.load(csnap);
	bool boss_hook = bosses && bosses->has_method(sn->update_boss);
	static const String &FIRE = *new String("fire"), &TRUE_ = *new String("true"), &MELEE = *new String("melee"), &SMOKE = *new String("smoke"), &SIZE = *new String("size"), &M = *new String("M"), &S_ = *new String("S"), &L_ = *new String("L"), &XL = *new String("XL"), &XXL = *new String("XXL"),
			&GYUKI = *new String("gyuki"), &STEAM = *new String("steam"), &BURN_LICK = *new String("burn_tongue"), &BLEED_DROP = *new String("bleed_drop"), &ROT_DROP = *new String("rot_drop"), &DOOM = *new String("doom"), &BLOW = *new String("blow"),
			&SPIDER = *new String("spiderStep"), &RAMSTEP = *new String("ramStep"), &RAMVOICE = *new String("ramVoice");
	Dictionary DOT; DOT["dot"] = true;
	Dictionary DOOMO; DOOMO["doom"] = true;
	// Enemies.damage for a wound that goes on: its first lines (KsShots.hurt), and only what that leaves alone by GDScript
	KsShots *ks = Object::cast_to<KsShots>(dots);
	auto wound = [&](Object *e, double amt, const String &type, const Variant &src) {
		if (ks && ks->hurt(e, amt, type, src, DOT).get_type() != Variant::NIL) return;
		EN->call(sn->damage, e, amt, type, src, DOT.duplicate());
	};
	const bool show = !b(EN, sn->quiet);
	int n = 0, n_in = 0;
	int count = list.size();
	for (int li = 0; li < count; li++) {
		Object *e = list[li]; cur(e);
		if (!b(e, sn->alive)) continue;
		list[n] = e; n++;
		if (!UtilityFunctions::is_same(V(e, sn->_cdef), V(e, sn->def))) EN->call(sn->_cache_def, e);
		FoeC &C = foe_c(e, gv(e, sn->def));
		bool kite = C.kite;
		if (!kite && (b(e, sn->past_outer) || (b(e, sn->at_wall) && V(e, sn->outer_sec).get_type() == Variant::NIL))) n_in++;
		// ---- pass 1 proper (Enemies._pass1)
		const Dictionary &tr = C.tr;
		double rad = C.rad;
		double age = f(e, sn->age) + dt; st(e, sn->age, age);
		double t;
		if ((t = f(e, sn->spawn_t)) < 1.0) st(e, sn->spawn_t, std::min(1.0, t + dt * 3.5));
		if ((t = f(e, sn->flash)) > 0.0) st(e, sn->flash, std::max(0.0, t - dt * 9.0));
		if (C.shell) {
			double tt = f(e, sn->tuck_t);
			if (tt > 0.0) {
				tt -= dt; st(e, sn->tuck_t, tt);
				if (tt <= 0.0 && (C.size != S_ || UtilityFunctions::randf() < 0.3)) {
					double sc = C.scale;
					Array a; a.append(f(e, sn->x)); a.append(f(e, sn->y) + C.center * sc); a.append(f(e, sn->z)); a.append(0.4 + sc * 0.25);
					EN->call(sn->_fx, STEAM, a);
				}
			}
			if ((t = f(e, sn->tuck_cd)) > 0.0) st(e, sn->tuck_cd, t - dt);
			tt = f(e, sn->tuck_t);
			st(e, sn->tuck, damp(f(e, sn->tuck), tt > 0.0 ? 1.0 : 0.0, tt > 0.0 ? 16.0 : 5.0, dt));
		} else if (f(e, sn->tuck) != 0.0) st(e, sn->tuck, 0.0);
		// statuses
		if ((t = f(e, sn->slow_t)) > 0.0) { t -= dt; st(e, sn->slow_t, t); if (t <= 0.0) st(e, sn->slow_mul, 1.0); }
		if ((t = f(e, sn->mark_t)) > 0.0) { t -= dt; st(e, sn->mark_t, t); if (t <= 0.0) st(e, sn->mark_amt, 0.0); }
		if ((t = f(e, sn->reveal_t)) > 0.0) st(e, sn->reveal_t, t - dt);
		if ((t = f(e, sn->haste_t)) > 0.0) st(e, sn->haste_t, t - dt);
		if ((t = f(e, sn->smoke_until)) > 0.0 && sim_t > t) { st(e, sn->smoke, tr.get(SMOKE, false).booleanize()); st(e, sn->smoke_until, 0.0); }
		if ((t = f(e, sn->burn_t)) > 0.0) {
			st(e, sn->burn_t, t - dt);
			wound(e, f(e, sn->burn_dps) * dt, FIRE, V(e, sn->burn_src));
			if (!b(e, sn->alive)) continue;
			if (show) {   // FX.burn_lick
				const double fl = f(e, sn->fx_fl) + dt * (7.0 + C.scale * C.drad * 5.0);
				st(e, sn->fx_fl, fl < 1.0 ? fl : fl - 1.0);
				if (!(fl < 1.0)) { Array a; a.append(e); EN->call(sn->_fx, BURN_LICK, a); }
			}
		}
		if ((t = f(e, sn->poison_t)) > 0.0) {
			t -= dt; st(e, sn->poison_t, t);
			wound(e, f(e, sn->poison_dps) * dt, TRUE_, V(e, sn->poison_src));
			if (f(e, sn->poison_t) <= 0.0) st(e, sn->poison_dps, 0.0);
			if (!b(e, sn->alive)) continue;
		}
		if ((t = f(e, sn->bleed_t)) > 0.0) {
			st(e, sn->bleed_t, t - dt);
			wound(e, f(e, sn->bleed_n) * f(e, sn->bleed_per) * dt, TRUE_, V(e, sn->bleed_src));
			if (!b(e, sn->alive)) continue;
			if (f(e, sn->bleed_t) <= 0.0) { st(e, sn->bleed_n, 0.0); st(e, sn->bleed_hemo, 0.0); }
			else if (show && UtilityFunctions::randf() < dt * (1.0 + f(e, sn->bleed_n) * 0.5)) { Array a; a.append(e); EN->call(sn->_fx, BLEED_DROP, a); }   // FX.bleed_mote
		}
		if ((t = f(e, sn->rot_t)) > 0.0) {
			st(e, sn->rot_t, t - dt);
			wound(e, f(e, sn->rot_n) * f(e, sn->rot_per) * dt, TRUE_, V(e, sn->rot_src));
			if (!b(e, sn->alive)) continue;
			if (f(e, sn->rot_t) <= 0.0) st(e, sn->rot_n, 0.0);
			else if (show && UtilityFunctions::randf() < dt * (1.0 + f(e, sn->rot_n) * 0.5)) { Array a; a.append(e); EN->call(sn->_fx, ROT_DROP, a); }   // FX.rot_mote
		}
		if ((t = f(e, sn->doom_t)) > 0.0) {
			t -= dt; st(e, sn->doom_t, t);
			if (t <= 0.0) {
				double dv = f(e, sn->doom_acc) * f(e, sn->doom_frac);
				st(e, sn->doom_acc, 0.0);
				if (dv > 0.0) {
					EN->call(sn->damage, e, dv, TRUE_, V(e, sn->doom_src), DOOMO.duplicate());
					Array a; a.append(e); EN->call(sn->_fx, DOOM, a);
				}
				if (!b(e, sn->alive)) continue;
			}
		}
		// self-winding springs
		if (C.regen) {
			double hp = f(e, sn->hp), mhp = f(e, sn->max_hp);
			if (age - f(e, sn->last_hit_t) > 2.0 && hp < mhp) st(e, sn->hp, std::min(mhp, hp + mhp * 0.025 * dt));
		}
		// mechanic: re-winds nearby rams
		int64_t mech = C.mech;
		if (mech) {
			t = f(e, sn->mech_t) - dt; st(e, sn->mech_t, t);
			if (t <= 0.0) {
				st(e, sn->mech_t, 2.2);
				double amt = mech == 2 ? 0.08 : 0.05;
				Array near = EN->call(sn->in_radius, f(e, sn->x), f(e, sn->z), 5.5);
				for (int k = 0; k < near.size(); k++) {
					Object *o2 = near[k];
					if (o2 == e) continue;
					double hp = f(o2, sn->hp), mhp = f(o2, sn->max_hp);
					if (hp < mhp && !b(o2, sn->boss)) st(o2, sn->hp, std::min(mhp, hp + mhp * amt));
				}
			}
		}
		bool boss = C.boss;
		if (boss && boss_hook) bosses->call(sn->update_boss, e, dt);
		if (!b(e, sn->alive)) continue;
		// ---- movement
		double spd = C.spd;
		double sp = spd * f(e, sn->spd_mul) * f(e, sn->slow_mul) * (f(e, sn->haste_t) > 0.0 ? 1.4 : 1.0);
		if ((t = f(e, sn->unwind)) > 0.0) { sp *= std::max(0.05, 1.0 - t); st(e, sn->unwind, std::max(0.0, t - dt * 0.12)); }
		if ((t = f(e, sn->kb_heat)) > 0.0) st(e, sn->kb_heat, std::max(0.0, t - dt * 0.8));
		bool frenzy = b(e, sn->frenzy);
		if (frenzy) { sp = std::max(sp, spd * 1.6); st(e, sn->kb_v, 0.0); st(e, sn->unwind, 0.0); st(e, sn->stun_t, 0.0); }
		Object *P = gv(e, sn->path);
		double ext_s = f(P, sn->ext_s), es = f(e, sn->s);
		if (ext_s > 0.0 && es < ext_s) {
			double k = std::max(2.2, 6.5 / std::max(0.3, spd));
			sp *= 1.0 + (k - 1.0) * smooth(0.0, 28.0, ext_s - es) * (boss ? 0.3 : 1.0);
		}
		if (C.burst) {
			double cd = f(e, sn->burst_cd) - dt, bt = f(e, sn->burst_t);
			if (cd <= 0.0 && bt <= 0.0) { bt = 0.9; cd = 3.5 + UtilityFunctions::randf() * 2.5; st(e, sn->burst_t, bt); }
			st(e, sn->burst_cd, cd);
			if (bt > 0.0) { st(e, sn->burst_t, bt - dt); sp *= 2.6; }
		}
		if (C.hopper) {
			double cd = f(e, sn->hop_cd) - dt; st(e, sn->hop_cd, cd);
			double ht = f(e, sn->hop_t);
			if (ht > 0.0) { st(e, sn->hop_t, ht - dt); sp *= 1.5; }
			else if (cd <= 0.0) {
				st(e, sn->hop_t, 0.5); st(e, sn->hop_cd, 1.4 + UtilityFunctions::randf() * 0.6);
				Variant bl = gv(e, sn->blocker);
				if (bl.booleanize()) { ((Object *)bl)->call(sn->release, e); st(e, sn->blocker, Variant()); }
			}
		}
		if ((t = f(e, sn->stun_t)) > 0.0) { st(e, sn->stun_t, t - dt); sp = 0.0; }
		if (freeze) sp = 0.0;
		if ((t = f(e, sn->stagger_t)) > 0.0) { st(e, sn->stagger_t, t - dt); sp = 0.0; }
		{
			Variant bl = gv(e, sn->blocker);
			if (bl.booleanize()) {
				Object *B = bl;
				if (!b(B, sn->alive) || !B->call(sn->holds, e).booleanize()) st(e, sn->blocker, Variant());
				else {
					sp = 0.0;
					double bt = f(e, sn->block_t) + dt; st(e, sn->block_t, bt);
					double hpm = f(e, sn->hp_mul);
					B->call(sn->hurt, size_dps(C.size) * (hpm > 1.0 ? std::sqrt(hpm) : 1.0) * dt, e);
					Variant cblock = cap ? cap->get(sn->block) : Variant();
					Variant cur = gv(e, sn->blocker);
					if (!(valid_obj(cur) && valid_obj(cblock) && (Object *)cur == (Object *)cblock) && !(!valid_obj(cur) && !valid_obj(cblock))) {
						double ua = f(e, sn->u_atk_t);
						ua = (ua != 0.0 ? ua : UtilityFunctions::randf()) - dt;
						st(e, sn->u_atk_t, ua);
						if (ua <= 0.0) { st(e, sn->u_atk_t, 1.0 + UtilityFunctions::randf() * 0.7); EN->call(sn->attack_move, e); }
					}
					cur = gv(e, sn->blocker);
					if (cur.booleanize() && C.charger && f(e, sn->block_t) > 1.2) { ((Object *)cur)->call(sn->knock, e); st(e, sn->blocker, Variant()); }
					cur = gv(e, sn->blocker);
					if (cur.booleanize() && frenzy && f(e, sn->block_t) > 12.0) { ((Object *)cur)->call(sn->release, e); st(e, sn->blocker, Variant()); st(e, sn->block_t, 0.0); }
				}
			}
		}
		double charm = f(e, sn->charm_t);
		if (charm > 0.0) {
			charm -= dt; st(e, sn->charm_t, charm); sp = -std::abs(sp) * 0.6;
			double ct = f(e, sn->charm_tick) - dt; st(e, sn->charm_tick, ct);
			if (ct <= 0.0) {
				st(e, sn->charm_tick, 0.4);
				Array near = EN->call(sn->in_radius, f(e, sn->x), f(e, sn->z), 1.6 + rad);
				for (int k = 0; k < near.size(); k++) {
					Object *o2 = near[k];
					if (o2 != e && f(o2, sn->charm_t) <= 0.0)
						EN->call(sn->damage, o2, f(e, sn->max_hp) * 0.08 + 6.0, MELEE, V(e, sn->last_src), Dictionary());
				}
			}
		}
		// momentum, a gait surge, a lunge; car-following / the herd (Crowd)
		double fwd = sp;
		if (!boss && !kite) {
			if (sp > 0.0) {
				fwd = sp * (1.0 + C.gs * std::sin(age * C.ghz * TAU_ + f(e, sn->g_ph)));
				if ((t = f(e, sn->lunge_t)) > 0.0) { st(e, sn->lunge_t, t - dt); fwd *= 2.2; }
			}
			bool charmed = f(e, sn->charm_t) > 0.0;
			bool held = sp <= 0.0 && !charmed;
			st(e, sn->v_want, sp > 0.0 ? fwd : 0.0);
			double herd = f(e, sn->herd_v), fol_v = f(e, sn->follow_v);
			bool herded = herd > fwd && sp > 0.0 && !charmed;
			if (herded) fwd = std::min(herd, sp * 1.6);
			bool fol = fol_v < fwd && sp > 0.0 && !charmed;
			if (fol) fwd = std::max(0.0, fol_v);
			st(e, sn->crowd_v, fol || herded);
			double v = f(e, sn->v), acc = C.gacc;
			if (held) v = damp(v, 0.0, 16.0, dt);
			else if (fwd > v) v = std::min(fwd, v + acc * dt);
			else v = std::max(fwd, v - acc * 2.2 * dt);
			st(e, sn->v, v);
			if (!charmed) sp = v;
		} else st(e, sn->v, sp);
		if ((t = f(e, sn->kb_v)) > 0.0) { sp -= t; st(e, sn->kb_v, std::max(0.0, t - dt * 18.0)); }
		es = std::max(0.0, f(e, sn->s) + sp * dt); st(e, sn->s, es);
		st(e, sn->dist, f(e, sn->dist) + std::abs(sp) * dt);
		st(e, sn->_sp, sp);
		// sounds: heavy footfalls and growls
		if (!boss) {
			const String &size = C.size;
			bool bigf = C.bigf;
			if (bigf && std::abs(sp) > 0.05) {
				double sa = f(e, sn->step_acc) + std::abs(sp) * dt;
				double step_len = C.gyuki ? 0.9 : (size == L_ ? 1.6 : 2.2);
				if (sa > step_len) { st(e, sn->step_acc, 0.0); EN->call(sn->_sfx, C.gyuki ? SPIDER : RAMSTEP, e); }
				else st(e, sn->step_acc, sa);
			}
			double vt = f(e, sn->voice_t) - dt;
			if (vt <= 0.0) { st(e, sn->voice_t, (bigf ? 4.0 : 7.0) + UtilityFunctions::randf() * 7.0); EN->call(sn->_sfx, RAMVOICE, e); }
			else st(e, sn->voice_t, vt);
		}
		// at the castle wall: stop and batter it
		double so = castle ? (CS.on ? CS.stop_off(e, C) : double(castle->call(sn->stop_off, e))) : 0.0;
		double s_end = f(P, sn->L) - f(e, sn->wall_off) - so;
		double press = f(e, sn->press_t);
		if (press > 0.0) { press -= dt; st(e, sn->press_t, press); }
		es = f(e, sn->s);
		bool pressing = press > 0.0 && es >= s_end - 9.0;
		if (es >= s_end || pressing) {
			if (es >= s_end) st(e, sn->s, s_end);
			if (!b(e, sn->at_wall)) { st(e, sn->at_wall, true); st(e, sn->wall_t, 0.5 + UtilityFunctions::randf() * 0.5); }
			st(e, sn->reveal_t, std::max(f(e, sn->reveal_t), 0.5));
			if (f(e, sn->stun_t) <= 0.0) {
				double wt = f(e, sn->wall_t) - dt; st(e, sn->wall_t, wt);
				if (wt <= 0.0) {
					st(e, sn->wall_t, (boss ? 1.6 : 1.3) * (0.85 + UtilityFunctions::randf() * 0.3)); st(e, sn->thrust_t, 1.0);
					if (castle) { castle->call(sn->batter, e); if (CS.on) CS.load(castle->call(sn->stop_snap)); }   // a breach changes holes / keep_off
					if (!b(e, sn->alive)) continue;
					if (!boss) { Array a; a.append(e); EN->call(sn->_fx, BLOW, a); EN->call(sn->attack_move, e); }
				}
			}
		} else if (b(e, sn->at_wall)) st(e, sn->at_wall, false);
		if ((t = f(e, sn->thrust_t)) > 0.0) st(e, sn->thrust_t, std::max(0.0, t - dt * 3.2));
		mv.append(e);
	}
	if (++g_fc_tick % 64 == 0)   // forget foes not seen for a while (dead)
		for (auto it = g_fc.begin(); it != g_fc.end();) it = (g_fc_tick - it->second.seen > 8) ? g_fc.erase(it) : std::next(it);
	cur(nullptr);
	PackedInt32Array out; out.append(n); out.append(n_in);
	return out;
}

// ---------------------------------------------------------------------------------------------------------------- render
// Enemies.render's loop (scripts/enemies/enemies.gd): each living foe written once into its kind's KsHordeMesh slot
// (distance tier x in/out of view), 20 floats: transform rows, (colour left as the slot's white), dist, fx bits, hide, bend.
// H.begin() / H.flush() stay in GDScript. Slot buffers are taken once, written here, and handed back at the end.
namespace {
struct RN {
	KsKey alive{ "alive" }, boss{ "boss" }, id{ "id" }, H{ "H" }, rad{ "rad" }, tiers{ "tiers" }, k2{ "k2" }, slots{ "slots" },
			x{ "x" }, y{ "y" }, z{ "z" }, scale{ "scale" }, size{ "size" }, _len_sz{ "_len_sz" }, _len{ "_len" }, lod{ "lod" },
			n{ "n" }, cap{ "cap" }, buf{ "buf" }, grow{ "grow" }, spawn_t{ "spawn_t" }, yaw{ "yaw" }, tw_y{ "tw_y" }, atk_y{ "atk_y" },
			pitch{ "pitch" }, roll{ "roll" }, dist{ "dist" }, flash{ "flash" }, burn_t{ "burn_t" }, slow_mul{ "slow_mul" },
			stun_t{ "stun_t" }, unwind{ "unwind" }, mark_amt{ "mark_amt" }, charm_t{ "charm_t" }, warlord{ "warlord" },
			brute{ "brute" }, heart_boss{ "heart_boss" }, phase{ "phase" }, hide{ "hide" }, tuck{ "tuck" }, bend{ "bend" },
			bend_k{ "bend_k" }, size_len{ "size_len" }, cp{ "cp" }, fw{ "fw" }, rt{ "rt" }, up{ "up" }, cx{ "cx" }, sx{ "sx" },
			cy{ "cy" }, sy{ "sy" }, on{ "on" };
};
RN *rn = nullptr;
struct SlotW {
	Object *S = nullptr; PackedFloat32Array buf; float *w = nullptr; int n = 0, cap = 0;
	void take(Object *s) { S = s; buf = s->get(rn->buf); w = buf.ptrw(); n = int(s->get(rn->n)); cap = int(s->get(rn->cap)); }
	void give() { S->set(rn->buf, buf); S->set(rn->n, n); }
	void grow() { give(); S->call(rn->grow); take(S); }
};
const double VIEW_PAD = 1.0, SHADOW_PAD = 24.0;   // KsHordeMesh.VIEW_PAD / SHADOW_PAD
const int STRIDE = 20;
inline double out_back(double t) { const double c1 = 1.70158, c3 = c1 + 1.0; return 1.0 + c3 * std::pow(t - 1.0, 3) + c1 * std::pow(t - 1.0, 2); }
} // namespace

void KsFoeStep::render(const Array &list, const Dictionary &kinds, Object *view, double lod_k, bool cam_on, bool bosses_draw, Object *EN) {
	if (!rn) rn = new RN();
	const RN &R = *rn;
	bool cull = view->get(R.on).booleanize();
	Vector3 cp0 = view->get(R.cp), fw = view->get(R.fw), rt = view->get(R.rt), up = view->get(R.up);
	double cx = view->get(R.cx), sx = view->get(R.sx), cyy = view->get(R.cy), syy = view->get(R.sy);
	std::vector<SlotW> sw;                         // every slot taken this frame
	std::unordered_map<uint64_t, int> sw_at;      // Slot instance id -> sw index
	// what a kind's horde mesh says, asked once a frame each: a mixed horde changes kind at nearly every foe
	struct Kd { bool have = false; double reach = 1.0, k2 = 2.0; int tiers = 1; Array slots; int sidx[6] = { -1, -1, -1, -1, -1, -1 }; };
	std::unordered_map<uint32_t, Kd> kd;
	String last_id; Kd *q = nullptr;
	int count = list.size();
	for (int li = 0; li < count; li++) {
		Object *e = list[li]; cur(e);
		if (!b(e, R.alive) || (bosses_draw && b(e, R.boss))) continue;
		String id = gv(e, R.id);
		if (!q || id != last_id) {
			last_id = id;
			auto kt = kd.try_emplace(id.hash());
			q = &kt.first->second;
			Variant k0 = kt.second ? kinds.get(id, Variant()) : Variant();
			if (k0.get_type() == Variant::DICTIONARY && !Dictionary(k0).is_empty()) {
				Object *H = Dictionary(k0).get(String("H"), Variant());   // k0.H (String keys)
				if (H) { q->have = true; q->reach = H->get(R.rad); q->tiers = H->get(R.tiers); q->k2 = H->get(R.k2); q->slots = H->get(R.slots); }
			}
		}
		if (!q->have) continue;
		const double reach = q->reach, k2 = q->k2; const int tiers = q->tiers;
		Array &slots = q->slots; int *sidx = q->sidx;
		double ex = f(e, R.x), ey = f(e, R.y), ez = f(e, R.z), esc = f(e, R.scale);
		int off = 0;
		Vector3 rel = Vector3(ex, ey, ez) - cp0;
		if (cull) {
			double dep = rel.dot(fw);
			double past = std::max(std::abs(double(rel.dot(rt))) * cx - dep * sx, std::abs(double(rel.dot(up))) * cyy - dep * syy) - reach * esc;
			if (past > VIEW_PAD) {
				if (past > SHADOW_PAD) continue;
				off = 1;
			}
		}
		int lod = 0;
		if (cam_on && tiers > 1) {
			String sz = gv(e, R.size);
			double len;
			if (String(gv(e, R._len_sz)) != sz) { st(e, R._len_sz, sz); len = EN->call(R.size_len, sz); st(e, R._len, len); }
			else len = f(e, R._len);
			double dd = lod_k * clampd(len * esc * 0.5, 0.6, 3.0);
			double d2 = rel.length_squared();
			int el = int(f(e, R.lod));
			double d1 = dd * (el > 0 ? 0.92 : 1.08);
			if (d2 > d1 * d1) {
				lod = 1;
				if (tiers > 2) {
					d1 = dd * k2 * (el > 1 ? 0.92 : 1.08);
					if (d2 > d1 * d1) lod = 2;
				}
			}
			st(e, R.lod, lod);
		}
		int si = lod * 2 + off;
		if (sidx[si] < 0) {
			Object *S = slots[si];
			uint64_t iid = S->get_instance_id();
			auto it = sw_at.find(iid);
			if (it == sw_at.end()) { sw.emplace_back(); sw.back().take(S); it = sw_at.emplace(iid, int(sw.size()) - 1).first; }
			sidx[si] = it->second;
		}
		SlotW &W = sw[sidx[si]];
		int j = W.n;
		if (j >= W.cap) W.grow();
		W.n = j + 1;
		float *buf = W.w;
		double grow_ = f(e, R.spawn_t);
		double sc = (grow_ < 1.0 ? out_back(grow_) : 1.0) * esc;
		double yw = f(e, R.yaw) + f(e, R.tw_y) * 0.5 + f(e, R.atk_y);
		double cy = std::cos(yw) * sc, sy = std::sin(yw) * sc;
		int o = j * STRIDE;
		double pit = f(e, R.pitch), rol = f(e, R.roll);
		if (rol == 0.0 && pit == 0.0) {
			buf[o] = cy; buf[o + 1] = 0.0f; buf[o + 2] = sy;
			buf[o + 4] = 0.0f; buf[o + 5] = sc; buf[o + 6] = 0.0f;
			buf[o + 8] = -sy; buf[o + 9] = 0.0f; buf[o + 10] = cy;
		} else {
			double cpp = std::cos(pit), spp = std::sin(pit), cr = std::cos(rol), sr = std::sin(rol);
			double ysp = sy * spp, csp = cy * spp;
			buf[o] = cy * cr + ysp * sr; buf[o + 1] = ysp * cr - cy * sr; buf[o + 2] = sy * cpp;
			buf[o + 4] = cpp * sr * sc; buf[o + 5] = cpp * cr * sc; buf[o + 6] = -spp * sc;
			buf[o + 8] = csp * sr - sy * cr; buf[o + 9] = sy * sr + csp * cr; buf[o + 10] = cy * cpp;
		}
		buf[o + 3] = ex; buf[o + 7] = ey; buf[o + 11] = ez;
		buf[o + 16] = f(e, R.dist);
		int64_t fx = 0;
		double fl = f(e, R.flash);
		if (fl > 0.0) fx = int64_t(std::round(std::min(fl, 1.0) * 15.0));
		if (f(e, R.burn_t) > 0.0) fx |= 16;
		if (f(e, R.slow_mul) < 1.0 || f(e, R.stun_t) > 0.0 || f(e, R.unwind) > 0.2) fx |= 32;
		if (f(e, R.mark_amt) > 0.0) fx |= 15 << 6;
		else if (f(e, R.charm_t) > 0.0) fx |= 9 << 6;
		if (b(e, R.warlord) || b(e, R.brute) || b(e, R.heart_boss) || b(e, R.boss)) fx |= 1024;
		buf[o + 17] = std::floor(std::fmod(f(e, R.phase), 10.0) * 64.0) + 1024.0 * double(fx);
		double tk = f(e, R.tuck);
		buf[o + 18] = double(int64_t(f(e, R.hide))) + (tk > 0.01 ? std::min(0.98, tk) : 0.0);
		buf[o + 19] = (f(e, R.bend) + f(e, R.tw_y) * 1.6) * f(e, R.bend_k);
	}
	for (SlotW &W : sw) W.give();
	cur(nullptr);
}

// Units.render's loop (scripts/units/units.gd), the same way: the blow, the gait, which list, and one row a warrior
namespace {
struct UN {
	KsKey dead{ "dead" }, death_t{ "death_t" }, type{ "type" }, cap{ "cap" }, spawn_t{ "spawn_t" }, lunge_t{ "lunge_t" }, attacks{ "attacks" }, ph{ "ph" }, _gt{ "_gt" }, _gx{ "_gx" }, _gz{ "_gz" },
			gv{ "gv" }, gw{ "gw" }, gd{ "gd" }, bob{ "bob" }, _lx{ "_lx" }, _lz{ "_lz" }, hurt_t{ "hurt_t" }, stand_t{ "stand_t" }, leap_t{ "leap_t" }, tint{ "tint" }, x{ "x" }, y{ "y" }, z{ "z" }, yaw{ "yaw" },
			lod{ "lod" }, _led{ "_led" }, _kind{ "_kind" }, ty{ "ty" };
	String scale{ "scale" }, acap{ "acap" };
};
UN *un = nullptr;
struct KindU { bool have = false, walk = false; double scale = 1, rad = 1, k2 = 2, len = 1, swing = 1; int tiers = 1; Array slots; int si[6] = { -1, -1, -1, -1, -1, -1 }; };
inline double e_out(double t) { return 1.0 - std::pow(1.0 - t, 3); }
inline double e_io(double t) { t = clampd(t, 0, 1); return t < 0.5 ? 4 * t * t * t : 1 - std::pow(-2 * t + 2, 3) / 2; }
} // namespace

void KsFoeStep::render_units(const Array &list, const Dictionary &kinds, Object *view, double lod_k, bool cam_on, bool held, double now, Object *cap_unit, double sword_sc, const Dictionary &gait, Object *units) {
	if (!rn) rn = new RN();
	if (!un) un = new UN();
	const RN &R = *rn; const UN &N = *un;
	const double PI_ = 3.1415926535897932384626433833, TAU_ = 6.2831853071795864769252867666, GAIT_OM = 3.0;
	const bool cull = view->get(R.on).booleanize();
	const Vector3 cp0 = view->get(R.cp), fw = view->get(R.fw), rt = view->get(R.rt), up = view->get(R.up);
	const double cx = view->get(R.cx), sx = view->get(R.sx), cyy = view->get(R.cy), syy = view->get(R.sy);
	std::vector<SlotW> sw; sw.reserve(64);
	std::vector<std::pair<String, KindU>> ks; int at = -1;   // the kinds met so far, a squad's warriors come in runs
	auto gait_of = [&](const Variant &k, KindU &K) {
		const Variant v = gait.get(k, Variant());
		K.walk = v.get_type() == Variant::ARRAY;
		if (K.walk) { Array a = v; K.len = a[0]; K.swing = a[1]; }
	};
	KindU autom; gait_of(N.acap, autom);
	const int count = list.size();
	for (int li = 0; li < count; li++) {
		Object *u = list[li]; cur(u);
		const bool dead = b(u, N.dead); const double death_t = f(u, N.death_t);
		if (dead && death_t <= 0) continue;
		if (u == cap_unit && units->call(N._led, u).booleanize()) continue;   // the captain's own body leads it
		const String type = gv(u, N.type);
		if (at < 0 || ks[at].first != type) {
			at = -1;
			for (size_t i = 0; i < ks.size(); i++) if (ks[i].first == type) { at = int(i); break; }
			if (at < 0) {
				KindU K;
				Object *H = kinds.has(type) ? (Object *)kinds[type] : (Object *)units->call(N._kind, type);
				if (H) { K.have = true; K.rad = H->get(R.rad); K.tiers = H->get(R.tiers); K.k2 = H->get(R.k2); K.slots = H->get(R.slots); }
				Dictionary T = units->call(N.ty, type); K.scale = T[N.scale];
				gait_of(type, K);
				ks.push_back({ type, K }); at = int(ks.size()) - 1;
			}
			cur(u);
		}
		KindU &K = ks[at].second;
		if (!K.have) continue;
		const bool cap = b(u, N.cap);
		const KindU &GT = cap ? autom : K;
		const double spawn_t = f(u, N.spawn_t), lunge_t = f(u, N.lunge_t), ux = f(u, N.x), uy = f(u, N.y), uz = f(u, N.z), yaw = f(u, N.yaw);
		double sc = (cap ? sword_sc : K.scale) * (spawn_t < 1 ? out_back(spawn_t) : 1.0);
		if (dead) sc *= std::max(0.0, death_t / 0.6);
		const double ak = 1.0 - lunge_t;
		const double strike = lunge_t > 0 ? (ak < 0.22 ? e_out(ak / 0.22) : 1.0 - e_io((ak - 0.22) / 0.78)) : 0.0;
		const double lunge = strike * 0.42, twist = strike * 0.32 * (int64_t(f(u, N.attacks)) % 2 ? 1.0 : -1.0);
		double bob = 0.0, g_pitch = 0.0, g_roll = 0.0, gw = 0.0;
		double ph0 = f(u, N.ph), gd = f(u, N.gd);
		if (ph0 < 0) { ph0 = UtilityFunctions::randf() * 20; st(u, N.ph, ph0); }
		if (GT.walk) {
			const double gt = f(u, N._gt), gx = f(u, N._gx);
			const double gdt = std::isnan(gt) || held ? 0.0 : std::min(0.25, std::max(0.0, now - gt));
			double mv = 0.0;
			if (!std::isnan(gx)) { const double dx = ux - gx, dz = uz - f(u, N._gz); mv = std::sqrt(dx * dx + dz * dz); }
			st(u, N._gx, ux); st(u, N._gz, uz); st(u, N._gt, now);
			double v = f(u, N.gv);
			if (gdt > 0) {
				const double vi = (mv > 3 || dead) ? v : std::min(14.0, mv / gdt);
				v += (vi - v) * std::min(1.0, gdt * 9); st(u, N.gv, v);
			}
			const double Lw = GT.len * sc, vr = v / std::max(0.2, Lw), fr = clampd(1.55 + 0.42 * vr, 1.55, 3.6);
			const double aeff = std::asin(std::min(0.9, v / fr / (2 * Lw))), wt = clampd(aeff / GT.swing, 0, 1.3) * smooth(0.08, 0.45, v);
			gw = f(u, N.gw); gw += (wt - gw) * std::min(1.0, gdt * 10); st(u, N.gw, gw);
			gd += PI_ * fr * gdt * smooth(0.04, 0.3, v) / GAIT_OM; st(u, N.gd, gd);
			const double w = gw, ph = std::fmod(gd * GAIT_OM, TAU_), ha = GT.swing * std::min(w, 1.25) * std::sin(ph);
			bob = -GT.len * (1 - std::cos(ha)) * sc + (w < 0.25 ? std::sin(now * 1.7 + ph0) * 0.006 * sc * (1 - w * 4) : 0.0);
			g_pitch = w * 0.05 + std::max(0.0, w - 0.8) * 0.16;
			g_roll = 0.02 * w * std::sin(ph);
		} else {
			const double sb = std::sin(f(u, N.bob)), lx = f(u, N._lx); bob = (std::sqrt(sb * sb + 0.02) - 0.1414) * 0.058;
			if (!std::isnan(lx)) { const double dx = ux - lx, dz = uz - f(u, N._lz); gd += std::min(1.0, std::sqrt(dx * dx + dz * dz)) / sc; st(u, N.gd, gd); }
			st(u, N._lx, ux); st(u, N._lz, uz);
		}
		const double pitch = g_pitch - lunge * 0.42 + (dead ? (1 - death_t / 0.6) * 1.2 : 0.0);
		const double yw = yaw + twist, roll = (f(u, N.hurt_t) > 0 ? 0.15 : 0.0) + twist * 0.25 + g_roll;
		int off = 0;
		const Vector3 rel = Vector3(ux, uy, uz) - cp0;
		if (cull) {
			const double dep = rel.dot(fw);
			const double past = std::max(std::abs(double(rel.dot(rt))) * cx - dep * sx, std::abs(double(rel.dot(up))) * cyy - dep * syy) - K.rad * sc - 1.5;
			if (past > VIEW_PAD) { if (past > SHADOW_PAD) continue; off = 1; }
		}
		int lod = 0;
		if (cam_on && K.tiers > 1 && u != cap_unit) {
			const double dd = lod_k * clampd((cap ? 2.0 : K.scale) * 0.6, 0.6, 2.5), ds = rel.length();
			const int ul = int(f(u, N.lod));
			if (ds > dd * (ul > 0 ? 0.92 : 1.08)) lod = K.tiers > 2 && ds > dd * K.k2 * (ul > 1 ? 0.92 : 1.08) ? 2 : 1;
		}
		st(u, N.lod, lod);
		const int s = lod * 2 + off;
		if (K.si[s] < 0) { sw.emplace_back(); sw.back().take(K.slots[s]); K.si[s] = int(sw.size()) - 1; }
		SlotW &W = sw[K.si[s]];
		const int j = W.n;
		if (j >= W.cap) W.grow();
		W.n = j + 1;
		float *buf = W.w + j * STRIDE;
		const double cy = std::cos(yw), sy = std::sin(yw), cpp = std::cos(pitch), spp = std::sin(pitch), cr = std::cos(roll), sr = std::sin(roll);
		const double leap_t = f(u, N.leap_t), stand = f(u, N.stand_t), fl = stand > 0 ? 1.5 : 1.0;
		buf[0] = (cy * cr + sy * spp * sr) * sc; buf[1] = (-cy * sr + sy * spp * cr) * sc; buf[2] = sy * cpp * sc; buf[3] = ux + std::sin(yaw) * lunge;
		buf[4] = cpp * sr * sc; buf[5] = cpp * cr * sc; buf[6] = -spp * sc; buf[7] = uy + bob + (leap_t > 0 ? std::sin((1 - leap_t / 0.42) * PI_) * 1.3 : 0.0);
		buf[8] = (-sy * cr + cy * spp * sr) * sc; buf[9] = (sy * sr + cy * spp * cr) * sc; buf[10] = cy * cpp * sc; buf[11] = uz + std::cos(yaw) * lunge;
		const Vector3 tint = gv(u, N.tint);
		buf[12] = tint.x * fl; buf[13] = tint.y * (stand > 0 ? 0.6 : fl); buf[14] = tint.z * (stand > 0 ? 0.5 : fl); buf[15] = 1.0f;
		if (GT.walk) { buf[16] = gd + strike * 0.35; buf[17] = ph0 + std::round(clampd(std::max(gw, strike * 0.45), 0, 1.3) * 64) * 512; }
		else { buf[16] = gd + lunge_t * 0.6; buf[17] = ph0; }
		buf[18] = std::min(0.999, std::max(0.0, strike)); buf[19] = 0.0f;
	}
	for (SlotW &W : sw) W.give();
	cur(nullptr);
}

// ---------------------------------------------------------------------------------------------------------------- grid
// Enemies' grid (scripts/enemies/enemies.gd: _pass3's insert, in_radius, find). Built once a step from pass 3's foes in the same
// order, so every query returns the same foes in the same order as the GDScript grid.
namespace {
struct QN {
	KsKey alive{ "alive" }, x{ "x" }, y{ "y" }, z{ "z" }, _rad{ "_rad" }, untargetable{ "untargetable" }, smoke{ "smoke" }, reveal_t{ "reveal_t" },
			kite{ "kite" }, past_outer{ "past_outer" }, at_wall{ "at_wall" }, outer_sec{ "outer_sec" }, path{ "path" }, L{ "L" }, s{ "s" },
			hp{ "hp" }, plates{ "plates" }, boss{ "boss" }, def{ "def" }, has{ "has" }, can_aim{ "can_aim" }, scale{ "scale" };
	String detect{ "detect" }, ground{ "ground" }, exclude{ "exclude" }, min_r{ "min_r" }, inner{ "inner" }, aim{ "aim" },
			totalHp{ "totalHp" }, hp_s{ "hp" }, first{ "first" }, last{ "last" }, strong{ "strong" };
};
QN *qn = nullptr;
} // namespace

// Enemies._pass3 for those who only wait for their next bolt at a tower (their clock runs down); the others are handed back for it, in order
Array KsFoeStep::siege_due(const Array &mv, double dt, bool towers) {
	if (!sn) sn = new SN();
	Array out;
	for (int i = 0; i < mv.size(); i++) {
		Object *e = mv[i]; cur(e);
		const bool flung = f(e, sn->fl_t) > 0.0;
		if (!flung && !b(e, sn->_siege)) continue;
		if (!b(e, sn->alive)) continue;
		if (!flung && !b(e, sn->kite)) {
			if (!towers) continue;
			const double t = f(e, sn->siege_t);
			if (t > dt) { st(e, sn->siege_t, t - dt); continue; }
		}
		out.append(mv[i]);
	}
	cur(nullptr);
	return out;
}

void KsFoeStep::grid_build(const Array &mv) {
	if (!qn) qn = new QN();
	if (g_cell.empty()) g_cell.resize(GW * GH);
	for (int ci : g_used) g_cell[ci].clear();
	g_used.clear(); g_obj.clear(); g_rad.clear(); g_var.clear(); g_rec.clear(); g_road.clear();
	g_keep = Array();
	int n = mv.size();
	for (int i = 0; i < n; i++) {
		Object *e = mv[i]; cur(e);
		if (!b(e, qn->alive)) continue;
		int cx = int((f(e, qn->x) - GX0) / GCS), cz = int((f(e, qn->z) - GZ0) / GCS);
		if (cx < 0 || cz < 0 || cx >= GW || cz >= GH) continue;
		int ci = cz * GW + cx;
		if (g_cell[ci].empty()) g_used.push_back(ci);
		auto it = g_fc.find(e->get_instance_id());
		g_rad.push_back(it != g_fc.end() ? it->second.rad : f(e, qn->_rad));   // = size_rad(def): pass 1 cached it
		g_cell[ci].push_back(int(g_obj.size()));
		g_obj.push_back(e); g_keep.append(e); g_var.push_back(mv[i]); g_rec.push_back(g_cr);
	}
	cur(nullptr);
	g_drad.assign(g_obj.size(), NAN); g_dctr.assign(g_obj.size(), NAN);
}

double KsFoeStep::kf(int k, const KsKey &n) const { KsRec *r = g_rec[k]; return ks_own(r, n) ? ks_f(r, n) : double(g_obj[k]->get(n.n)); }
bool KsFoeStep::kb(int k, const KsKey &n) const { KsRec *r = g_rec[k]; return ks_own(r, n) ? ks_b(r, n) : g_obj[k]->get(n.n).booleanize(); }

void KsFoeStep::cand(double x, double z, double r, std::vector<int> &out) {
	if (g_cell.empty()) return;
	int ca = std::max(0, int((x - r - GX0) / GCS)), cb = std::min(GW - 1, int((x + r - GX0) / GCS));
	int ra = std::max(0, int((z - r - GZ0) / GCS)), rb = std::min(GH - 1, int((z + r - GZ0) / GCS));
	for (int cz = ra; cz <= rb; cz++)
		for (int cx = ca; cx <= cb; cx++)
			for (int k : g_cell[cz * GW + cx]) {
				if (!kb(k, qn->alive)) continue;
				double dx = kf(k, qn->x) - x, dz = kf(k, qn->z) - z;
				double rr = r + g_rad[k] * 0.5;
				if (dx * dx + dz * dz <= rr * rr) out.push_back(k);
			}
}

// cand() with each foe's place (the cells and tests are the same)
void KsFoeStep::near(double x, double z, double r, std::vector<Near> &out) {
	if (!qn) qn = new QN();
	if (g_cell.empty()) return;
	int ca = std::max(0, int((x - r - GX0) / GCS)), cb = std::min(GW - 1, int((x + r - GX0) / GCS));
	int ra = std::max(0, int((z - r - GZ0) / GCS)), rb = std::min(GH - 1, int((z + r - GZ0) / GCS));
	for (int cz = ra; cz <= rb; cz++)
		for (int cx = ca; cx <= cb; cx++)
			for (int k : g_cell[cz * GW + cx]) {
				const double ex = kf(k, qn->x), dx = ex - x, rr = r + g_rad[k] * 0.5;
				if (dx * dx > rr * rr) continue;
				const double ez = kf(k, qn->z), dz = ez - z;
				if (dx * dx + dz * dz <= rr * rr && kb(k, qn->alive)) out.push_back({ k, ex, ez });
			}
}
double KsFoeStep::def_rad(int k) {
	if (std::isnan(g_drad[k])) { Dictionary d = ks_v(g_obj[k], qn->def); g_drad[k] = d.get(String("rad"), 0.8); }
	return g_drad[k];
}
double KsFoeStep::def_ctr(int k) {
	if (std::isnan(g_dctr[k])) { Dictionary d = ks_v(g_obj[k], qn->def); g_dctr[k] = d.get(String("center"), 0.6); }
	return g_dctr[k];
}

Array KsFoeStep::in_radius(double x, double z, double r) {
	if (!qn) qn = new QN();
	static std::vector<int> ks; ks.clear();
	cand(x, z, r, ks);
	Array out;
	for (int k : ks) out.append(g_keep[k]);
	return out;
}

// the k foes find(mode "first", ground, exclude) would return one after another, each excluded from the next search
Array KsFoeStep::firsts(double x, double z, double rng, int k, bool detect, const Dictionary &exclude) {
	if (!qn) qn = new QN();
	const QN &Q = *qn;
	std::vector<int> ks;
	cand(x, z, rng, ks);
	std::vector<std::pair<double, int>> v;   // way left to the castle, place in the search (a tie goes to the earlier one)
	v.reserve(ks.size());
	for (int i = 0; i < (int)ks.size(); i++) {
		const int kk = ks[i];
		if (kb(kk, Q.untargetable) || kb(kk, Q.kite)) continue;
		if (!detect && kb(kk, Q.smoke) && kf(kk, Q.reveal_t) <= 0.0) continue;
		if (!exclude.is_empty() && exclude.has(g_keep[ks[i]])) continue;
		v.emplace_back(road(kk) - kf(kk, Q.s), i);
	}
	const int m = std::min(k, (int)v.size());
	std::partial_sort(v.begin(), v.begin() + m, v.end());
	Array out;
	for (int i = 0; i < m; i++) out.append(g_keep[ks[v[i].second]]);
	return out;
}

// Enemies.nearest_n: a lightning's next jump, a bloom's next foe. exclude: a dictionary or an array of foes, or null
Array KsFoeStep::nearest_n(double x, double z, double r, int n, const Variant &exclude, bool detect) {
	if (!qn) qn = new QN();
	const QN &Q = *qn;
	std::vector<int> ks;
	cand(x, z, r, ks);
	const bool dict = exclude.get_type() == Variant::DICTIONARY, arr = exclude.get_type() == Variant::ARRAY;
	const Dictionary xd = dict ? Dictionary(exclude) : Dictionary(); const Array xa = arr ? Array(exclude) : Array();
	std::vector<std::pair<double, int>> v;
	v.reserve(ks.size());
	for (int i = 0; i < (int)ks.size(); i++) {
		const int k = ks[i];
		if (kb(k, Q.untargetable) || (!detect && kb(k, Q.smoke) && kf(k, Q.reveal_t) <= 0.0)) continue;
		if (dict ? xd.has(g_keep[k]) : arr && xa.has(g_keep[k])) continue;
		const double dx = kf(k, Q.x) - x, dz = kf(k, Q.z) - z;
		v.emplace_back(dx * dx + dz * dz, i);   // (a tie goes to the earlier one)
	}
	const int m = std::max(0, std::min(n, (int)v.size()));
	std::partial_sort(v.begin(), v.begin() + m, v.end());
	Array out;
	for (int i = 0; i < m; i++) out.append(g_keep[ks[v[i].second]]);
	return out;
}

Variant KsFoeStep::find(double x, double z, double rng, const String &mode, const Dictionary &opts) {
	if (!qn) qn = new QN();
	const QN &Q = *qn;
	bool detect = opts.get(Q.detect, false).booleanize(), ground_only = opts.get(Q.ground, false).booleanize();
	Variant exclude = opts.get(Q.exclude, Variant());
	double min_r = opts.get(Q.min_r, 0.0);
	bool inner = opts.get(Q.inner, false).booleanize();
	Variant aimv = opts.get(Q.aim, Variant());
	Object *aim = aimv.get_type() == Variant::OBJECT ? (Object *)aimv : nullptr;
	if (aim && !aim->has_method(Q.can_aim)) aim = nullptr;
	Variant lv = opts.get(String("lay"), Variant());
	lay = PackedFloat64Array();
	if (gw.w && lv.get_type() == Variant::PACKED_FLOAT64_ARRAY) lay = lv;
	int k = best(x, z, rng, mode_of(mode), detect, ground_only, exclude, min_r, inner, aim);
	lay = PackedFloat64Array();
	return k < 0 ? Variant() : g_keep[k];
}

int KsFoeStep::mode_of(const String &mode) {
	if (!qn) qn = new QN();
	return mode == qn->first ? 0 : (mode == qn->last ? 1 : (mode == qn->strong ? 2 : 3));
}

Variant KsFoeStep::find_plain(double x, double z, double rng, int md, bool detect, const Variant &exclude) {
	int k = best(x, z, rng, md, detect, false, exclude, 0.0, false, nullptr);
	return k < 0 ? Variant() : g_keep[k];
}

// the length of the road a foe walks (asked of its path once a grid)
double KsFoeStep::road(int k) {
	Object *P = ks_v(g_obj[k], qn->path);
	auto it = g_road.find(P);
	if (it == g_road.end()) it = g_road.emplace(P, double(P->get(qn->L))).first;
	return it->second;
}

// Tower._lays: can the mount be laid on foe k? L = Tower._lay(). A cannon whose foes are all under its barrel asked it of every one of them
bool KsFoeStep::lays(int k, const double *L) {
	if (L[8] >= 3) return true;
	const double ax = float(kf(k, qn->x)), az = float(kf(k, qn->z)), ay = float(kf(k, qn->y) + def_ctr(k) * kf(k, qn->scale));
	const double dx = ax - L[0], dz = az - L[1], dh = std::max(0.01, std::sqrt(dx * dx + dz * dz)), b = std::atan2(dx, dz), ex = L[2], ey = L[3];
	const double yw = dh > std::abs(ex) + 0.05 ? b - std::asin(ex / dh) : b;
	const double u = dh * std::cos(yw - b) - L[4];
	if (!(u > 0.05)) return false;
	if (L[8] == 2) return true;
	const double py = L[7]; double pt = 0.0;
	if (L[8] == 1) {
		const double gy = gw.ground_y(ax, az), dy = gy - py, pm = L[12];
		double T = std::max(L[9], u / L[10]) * L[11];   // Tower.shell_t
		if (!std::isnan(pm) && pm < 0.5) { const double q = (u * std::tan(0.03 - pm) - dy) / 9; if (q > T * T) T = std::sqrt(q); }
		pt = -std::atan2((gy - py + 9 * T * T) / T, u / T);
	} else {
		const double w = ay - py, R = std::sqrt(u * u + w * w);
		pt = (R > std::abs(ey) + 0.05 ? std::asin(ey / R) : 0.0) - std::atan2(w, u);
	}
	return pt >= L[5] - 0.02 && pt <= L[6] + 0.02;
}

int KsFoeStep::best(double x, double z, double rng, int md, bool detect, bool ground_only, const Variant &exclude, double min_r, bool inner, Object *aim) {
	if (!qn) qn = new QN();
	const QN &Q = *qn;
	const bool ex_on = exclude.get_type() != Variant::NIL;
	const double *LP = lay.size() >= 13 ? lay.ptr() : nullptr;
	std::vector<int> ks;
	cand(x, z, rng, ks);
	int bk = -1; double bv = -INFINITY;
	for (int k : ks) {
		// its value first: the questions below are only asked of a foe that would win (they change nothing)
		double val;
		if (md == 0) val = -(road(k) - kf(k, Q.s));
		else if (md == 1) val = road(k) - kf(k, Q.s);
		else if (md == 2) {
			Dictionary d = ks_v(g_obj[k], Q.def);
			val = kf(k, Q.hp) + kf(k, Q.plates) + (kb(k, Q.boss) ? 1e12 : 0.0) + double(d.get(Q.totalHp, d.get(Q.hp_s, Variant()))) * 0.001;
		} else { double ex = kf(k, Q.x) - x, ez = kf(k, Q.z) - z; val = -(ex * ex + ez * ez); }
		if (!(val > bv)) continue;
		if (kb(k, Q.untargetable) || (!detect && kb(k, Q.smoke) && kf(k, Q.reveal_t) <= 0.0)) continue;
		if (inner) {   // Enemies.at_castle
			bool kite = kb(k, Q.kite);
			bool at = !kite && (kb(k, Q.past_outer) || (kb(k, Q.at_wall) && ks_v(g_obj[k], Q.outer_sec).get_type() == Variant::NIL));
			if (!at) continue;
		}
		if (ground_only && kb(k, Q.kite)) continue;
		if (ex_on && (exclude.get_type() == Variant::DICTIONARY ? Dictionary(exclude).has(g_keep[k]) : Variant(exclude).call(Q.has, g_keep[k]).booleanize())) continue;
		if (min_r > 0.0) { double ex = kf(k, Q.x) - x, ez = kf(k, Q.z) - z; if (ex * ex + ez * ez < min_r * min_r) continue; }
		if (aim == nullptr || (LP ? lays(k, LP) : aim->call(Q.can_aim, g_keep[k]).booleanize())) { bv = val; bk = k; }
	}
	return bk;
}
