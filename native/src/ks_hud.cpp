#include "ks_hud.h"
#include "ks_rec.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <algorithm>
#include <unordered_map>
#include <vector>

using namespace godot;

namespace {
KsFoe *foe(const Variant &v) {
	KsRec *r = ks_rec(v);
	return r && r->ks_kind == 0 ? static_cast<KsFoe *>(r) : nullptr;
}
// a foe's size as a number: XS 0, S 1, M 2, L 3, XL 4, XXL 5, else -1
int size_i(const String &s) {
	const int n = s.length(); if (n < 1 || n > 3) return -1;
	const char32_t *p = s.ptr();
	if (n == 1) return p[0] == U'S' ? 1 : p[0] == U'M' ? 2 : p[0] == U'L' ? 3 : -1;
	if (n == 2) return p[0] != U'X' ? -1 : p[1] == U'S' ? 0 : p[1] == U'L' ? 4 : -1;
	return p[0] == U'X' && p[1] == U'X' && p[2] == U'L' ? 5 : -1;
}
const char *const SZ[6] = { "XS", "S", "M", "L", "XL", "XXL" };
struct Weights {
	double w[7];   // [size_i + 1]
	Weights(const Dictionary &d, double other) { w[0] = other; for (int i = 0; i < 6; i++) w[i + 1] = double(d.get(SZ[i], other)); }
	double of(const KsFoe *f) const { return w[size_i(f->size) + 1]; }
};
int threat(const KsFoe *f) { return f->boss ? 6 : f->warlord ? 5 : std::max(0, size_i(f->size) - 1); }
} // namespace

void KsHud::_bind_methods() {
	ClassDB::bind_static_method("KsHud", D_METHOD("scan", "list", "view", "weights", "boss", "warlord", "parts", "cell", "least", "detect", "hunting"), &KsHud::scan);
	ClassDB::bind_static_method("KsHud", D_METHOD("dots", "on", "foes", "view", "r", "detect"), &KsHud::dots);
	ClassDB::bind_static_method("KsHud", D_METHOD("bars", "list", "eye", "far2", "hurt", "ref", "most"), &KsHud::bars);
	ClassDB::bind_static_method("KsHud", D_METHOD("weigh", "list", "edge2", "weights"), &KsHud::weigh);
}

// minimap.gd _scan. view: [half width, centre x, centre z, cos, sin, scale, draw centre x, y]. Gives [count, sum x, sum z of each patch, the lone foes, the big ones,
// the glow of each part of the rim], or nothing if the list holds a stand-in
Array KsHud::scan(const Array &list, const PackedFloat64Array &view, const Dictionary &weights, double wb, double ww, int N, double cz, int least, bool detect, bool hunting) {
	const double hw = view[0], mx = view[1], mz = view[2], cs = view[3], sn = view[4], sc = view[5], ox = hw - view[6], oy = hw - view[7];
	const Weights W(weights, 1.0);
	struct Cell { int n = 0; double x = 0, z = 0; std::vector<int> f; };
	std::unordered_map<int64_t, int> at; std::vector<Cell> cells;
	std::vector<float> raw(N, 0.0f);
	static const String &GOLD = *new String("golden");
	Array big;
	for (int i = 0; i < list.size(); i++) {
		const KsFoe *f = foe(list[i]);
		if (!f) return Array();
		if (!f->alive) continue;
		const int th = threat(f);
		if (!f->untargetable && (!f->smoke || f->reveal_t > 0.0 || detect)) {
			const double w = f->boss ? wb : (f->warlord || f->brute || f->heart_boss) ? ww : W.of(f) * (f->scale > 1.3 ? f->scale : 1.0);
			if (w > 0.0) {
				const double dx = f->x - mx, dz = f->z - mz;
				double u = Math::fposmod(std::atan2(oy - (dx * sn + dz * cs) * sc, ox - (dx * cs - dz * sn) * sc) / 6.2831853071795864769252867666, 1.0);
				float &r = raw[std::clamp(int(u * N), 0, N - 1)]; r = float(double(r) + w);
			}
		}
		if (hunting || th >= 2 || f->id == GOLD) { big.append(list[i]); continue; }
		const int64_t k = (int64_t(std::floor(f->x / cz)) + 32768) * 65536 + int64_t(std::floor(f->z / cz)) + 32768;
		auto it = at.find(k);
		if (it == at.end()) { it = at.emplace(k, int(cells.size())).first; cells.emplace_back(); }
		Cell &c = cells[it->second];
		c.n++; c.x += f->x; c.z += f->z;
		if (c.n < least) c.f.push_back(i);
	}
	PackedInt32Array cn; PackedFloat64Array cx, czs; Array lone; PackedFloat32Array glow;
	for (const Cell &c : cells) {
		if (c.n >= least) { cn.append(c.n); cx.append(c.x); czs.append(c.z); }
		else for (int i : c.f) lone.append(list[i]);
	}
	glow.resize(N); std::copy(raw.begin(), raw.end(), glow.ptrw());
	return Array::make(cn, cx, czs, lone, big, glow);
}

// minimap.gd glyph() for the lone foes of a scan (all small: a dot each)
void KsHud::dots(CanvasItem *on, const Array &foes, const PackedFloat64Array &view, double R0, bool detect) {
	const double hw = view[0], mx = view[1], mz = view[2], cs = view[3], sn = view[4], sc = view[5];
	const Vector2 c(view[6], view[7]);
	const Color veil(0.67, 0.67, 0.75, 0.45), xs = Color::html("e8d3c2"), s = Color::html("ffd6b8"), m = Color::html("ffa070");
	for (int i = 0; i < foes.size(); i++) {
		const KsFoe *f = foe(foes[i]);
		if (!f) continue;
		const double x = f->x - mx, z = f->z - mz;
		const Vector2 p(hw - (x * cs - z * sn) * sc, hw - (x * sn + z * cs) * sc);
		if ((p - c).length() > R0) continue;
		const int k = size_i(f->size);
		if (f->smoke && f->reveal_t <= 0.0 && !detect) on->draw_circle(p, 1.5, veil);
		else if (k == 2) on->draw_circle(p, 2.4, m);
		else on->draw_circle(p, k == 0 ? 1.2 : 1.6, k == 0 ? xs : s);
	}
}

// hud.gd _hp_bars: who gets a bar, nearest first when there are too many (kept in the list's order). eye: [x, z, forward x, z]. Gives [foes, distances squared]
Array KsHud::bars(const Array &list, const PackedFloat64Array &eye, double far2, double hurt, double ref, int most) {
	const double ox = eye[0], oz = eye[1], fx = eye[2], fz = eye[3];
	static const String &GOLD = *new String("golden");
	std::vector<std::pair<float, int>> v;
	for (int i = 0; i < list.size(); i++) {
		const KsFoe *f = foe(list[i]);
		if (!f) continue;
		if (f->age - f->hurt_t >= hurt && f->max_hp <= ref && !(f->brute || f->warlord || f->boss)) continue;
		if (!f->alive || f->boss) continue;
		const double dx = f->x - ox, dz = f->z - oz, d2 = dx * dx + dz * dz;
		if (d2 > far2 || dx * fx + dz * fz < 0.0 || (f->smoke && f->reveal_t <= 0.0 && f->id != GOLD)) continue;
		v.emplace_back(float(d2), i);
	}
	float cut = INFINITY;
	if (int(v.size()) > most && most > 0) {
		std::vector<float> s; s.reserve(v.size()); for (auto &q : v) s.push_back(q.first);
		std::nth_element(s.begin(), s.begin() + (most - 1), s.end()); cut = s[most - 1];
	}
	Array who; PackedFloat32Array d;
	for (auto &q : v) if (q.first <= cut) { who.append(list[q.second]); d.append(q.first); }
	return Array::make(who, d);
}

// music.gd _auto_feed: [the horde's weight inside the edge, how many are at the wall, is a warlord there, the first boss's life left or null], or nothing (a stand-in)
Array KsHud::weigh(const Array &list, double e2, const Dictionary &weights) {
	const Weights W(weights, 0.5);
	double sum = 0.0; int64_t wall = 0; bool lord = false; Variant bf;
	for (int i = 0; i < list.size(); i++) {
		const KsFoe *f = foe(list[i]);
		if (!f) return Array();
		if (!f->alive) continue;
		if (f->at_wall) wall++;
		if (f->warlord) lord = true;
		if (f->x * f->x + f->z * f->z < e2) sum += W.of(f);
		if (f->boss && bf.get_type() == Variant::NIL) bf = (f->hp + f->plates) / std::max(1.0, f->max_hp + f->plate_max);
	}
	return Array::make(sum, wall, lord, bf);
}
