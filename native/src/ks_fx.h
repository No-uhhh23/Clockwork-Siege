#pragma once
// KsFx: the bookkeeping of FX's particle pools (scripts/fx/fx_pool.gd, fx_ribbons.gd: which row is next, when each one ends), the
// glow sprites rebuilt every step and the flashes of light, plus the few effects that shots make by the hundred: glow riding a shot,
// trails, muzzle flashes. Same dice in the same order as the GDScript, which stays the reference and the fallback.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/rid.hpp>
#include <vector>

namespace godot {

struct KsCol { double r = 0, g = 0, b = 0; };

class KsFx : public RefCounted {
	GDCLASS(KsFx, RefCounted)
	struct Pool { RID rid; int cap = 0, q = 0, n = 0; bool thin = false, dirty = false; std::vector<float> ends; double last_end = 0; };
	struct Light { double x, y, z, r, cr, cg, cb, k, life, max; };
	std::vector<Pool> P;
	std::vector<Light> lights;
	int imm_n = 0;
	double tk_full = 8, tk_mid = 12, tk_t = 0;   // blast: how many whole and middling ones may still be drawn just now

	void puff(double x, double y, double z, double vx, double vy, double vz, double life, double s0, double s1, const KsCol &c, double a, const KsCol &c2, double grav, double drag, double turn, double fade_in);
	void fireball(double x, double y, double z, double r, const KsCol &hot, const KsCol &cold, double n, double life, double big);
	void sparks(double x, double y, double z, int n, double speed, const KsCol &c, double life, double size, double up = 0.4);
	void smoke(double x, double y, double z, int n, double size, const KsCol &c, double a, double life, double rise);
	void glow(double x, double y, double z, double size, const KsCol &c, double life, bool lit);
	void ring(double x, double y, double z, double r, const KsCol &c, double life);
	struct Pt { double x, y, z; };
	struct Fade { const double *S = nullptr; double fade = 0, fin = 0; };   // a beam's: where its points lie along it, 0..1
	std::vector<Pt> jg, jq;   // jag's channel, kept between calls
	void jag(const Pt &a, const Pt &b, int depth, double rough);   // FX._jag, into jg
	void strip(int id, const Pt *p, int m, double width, const KsCol &c, double life, int taper, double jitter, double tip, double mouth, double delay, const Fade *bm);

protected:
	static void _bind_methods();

public:
	enum { ADD, STAR, BURST, SPK, ALPHA, PETAL, FLAT, FLAT_SOFT, RIB, FLAME, IMM };   // the order FX.init makes them in
	double now = 0, k = 1;
	int64_t pri = 0, lights_cap = 0;
	int64_t flying = 0;   // shots in the air (KsShots.run): past MANY of them the far ones' smoke is thinned out
	Vector3 eye;
	Vector3 get_eye() const { return eye; }
	void set_eye(const Vector3 &v) { eye = v; }
	double get_now() const { return now; }
	void set_now(double v) { now = v; }
	double get_k() const { return k; }
	void set_k(double v) { k = v; }
	int64_t get_pri() const { return pri; }
	void set_pri(int64_t v) { pri = v; }
	int64_t get_lights_cap() const { return lights_cap; }
	void set_lights_cap(int64_t v) { lights_cap = v; }

	int pool(const RID &rid, int cap, bool thin);
	void set_thin(int id, bool on) { P[id].thin = on; }
	int live(int id) const { return now >= P[id].last_end ? 0 : P[id].n; }
	int flush(int id, double t);   // the rows to draw; 0: all have ended; -1: nothing there
	void clear(int id);
	void add(int id, double x, double y, double z, double vx, double vy, double vz, double life, double s0, double s1, const Array &col, double a, const Variant &col2,
			double grav, double drag, double stretch, double rot, double rot_v, double fade_in, double vr);
	void seg(int id, double ax, double ay, double az, double bx, double by, double bz, double w0, double w1, const Array &col, double life,
			double k0, double k1, double jitter, double seed, int j, double flags, double delay);
	void line(int id, const Array &pts, double width, const Array &col, double life, int taper, double jitter, double tip, double mouth, double delay);   // FxRibbons.add
	void bolt(double ax, double ay, double az, double bx, double by, double bz, const Array &col, double width, double life, int forks);   // FX.bolt
	void boltc(double ax, double ay, double az, double bx, double by, double bz, const KsCol &c, double width, double life, int forks);
	void beam(double ax, double ay, double az, double bx, double by, double bz, double width, const Array &col, double life, double fade, double fin, double tip);   // FX.beam
	void imm_start() { imm_n = 0; }
	int imm_count() const { return imm_n; }
	void imm_add(double x, double y, double z, double size, const Array &col, double a);
	void light(double x, double y, double z, double r, const Array &col, double life, double a);
	void lights_step(double dt);
	void lights_clear() { lights.clear(); }
	PackedFloat32Array lights_top(int cap, const Vector3 &cam) const;
	void sparks_n(double x, double y, double z, int n, double speed, const Array &col, double life, double size, double up);   // FX.sparks / smoke / dir_sparks
	void smoke_n(double x, double y, double z, int n, double size, const Array &col, double a, double life, double rise);
	void dir_sparks(double x, double y, double z, double nx, double ny, double nz, int n, double speed, const Array &col, double life, double size);
	void muzzle(double x, double y, double z, double dx, double dy, double dz, double size, const Array &col);
	int mark_slot(const PackedFloat32Array &buf, int n, double x, double z, double size, double t) const;

	void put(int id, double x, double y, double z, double vx, double vy, double vz, double life, double s0, double s1, const KsCol &c, double a, const KsCol &c2,
			double grav = 0, double drag = 0, double stretch = 0, double rot = 0, double rot_v = 0, double fade_in = 0, double vr = 0);
	void sega(int id, double ax, double ay, double az, double bx, double by, double bz, double w0, double w1, const KsCol &c, double life,
			double k0, double k1, double jitter, double seed, int j, double flags, double delay);
	void immc(double x, double y, double z, double size, const KsCol &c, double a);
	void lightc(double x, double y, double z, double r, const KsCol &c, double life, double a);
	void lick(double x, double y, double z, double s, double life, double kk, double vx, double vy, double vz);
	bool trail(const String &kind, double x, double y, double z, double vx, double vy, double vz, double scl, double ttl = 1.0, double gap = 0.0);   // false: not one of these
	double trail_gap(const String &kind, double x, double y, double z) const;   // seconds to this shot's next puff
	int blast(double x, double y, double z, double r, int kind, int heap, const Array &dust);   // 2: drawn whole, 1: middling, 0: small
};

} // namespace godot
