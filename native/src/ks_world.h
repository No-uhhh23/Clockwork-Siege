#pragma once
// World.height / _height_far / ground_y (scripts/world/world.gd) from its grids, for the C++ steps. Bridge decks are done
// here too; only a point below the water line asks World.water_at (rivers and lakes stay in GDScript).
#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/string_name.hpp>
#include <cmath>
#include <vector>

namespace godot {

struct KsWorld {
	struct K { StringName _H{ "_H" }, _HF{ "_HF" }, water_y{ "water_y" }, bridges{ "bridges" }, water_at{ "water_at" }; String x{ "x" }, z{ "z" }, ax{ "ax" }, az{ "az" }, half{ "half" }, hw{ "hw" }, y{ "y" }; };
	static K *k() { static K *p = nullptr; if (!p) p = new K(); return p; }
	struct Br { double x, z, ax, az, half, hw, y; };
	Object *w = nullptr;
	PackedFloat32Array H, HF;
	double water_y = -99.0;
	std::vector<Br> br;
	static double clampd(double v, double a, double c) { return v < a ? a : (v > c ? c : v); }
	void load(Object *p) {
		w = p; br.clear(); H = PackedFloat32Array(); HF = PackedFloat32Array(); water_y = -99.0;
		if (!w) return;
		K &K_ = *k();
		H = w->get(K_._H); HF = w->get(K_._HF);
		water_y = double(w->get(K_.water_y));
		Array bs = w->get(K_.bridges);
		for (int i = 0; i < bs.size(); i++) {
			Dictionary b = bs[i];
			br.push_back({ double(b[K_.x]), double(b[K_.z]), double(b[K_.ax]), double(b[K_.az]), double(b[K_.half]), double(b[K_.hw]), double(b[K_.y]) });
		}
	}
	double far(double x, double z) const {
		if (HF.is_empty()) return 0.0;
		const int n = 320;
		double fx = clampd((x - -640.0) / 4.0, 0.0, n - 1.001), fz = clampd((z - -640.0) / 4.0, 0.0, n - 1.001);
		int i = int(fx), j = int(fz); double u = fx - i, v = fz - j; int q = j * n + i;
		double a = HF[q], bb = HF[q + 1], d = HF[q + n], e = HF[q + n + 1];
		return (a + (bb - a) * u) * (1.0 - v) + (d + (e - d) * u) * v;
	}
	double height(double x, double z) const {
		if (!w) return 0.0;
		double fx = x - -112.0, fz = z - -112.0; const int n = 225;
		if (fx < 0.0 || fz < 0.0 || fx >= n - 1 || fz >= n - 1 || H.is_empty()) return far(x, z);
		int i = int(fx), j = int(fz); double u = fx - i, v = fz - j;
		double a = H[j * n + i], bb = H[j * n + i + 1], c = H[(j + 1) * n + i], d = H[(j + 1) * n + i + 1];
		if (u >= v) return a + (bb - a) * u + (d - bb) * v;
		return a + (d - c) * u + (c - a) * v;
	}
	// World.ground_y: land, the water's surface (World.water_at), or a bridge deck (bridge_at(x, z, 0.4), deck_y)
	double ground_y(double x, double z) const {
		if (!w) return 0.0;
		double g = height(x, z);
		if (water_y > -50.0 && g < water_y) { double wa = double(w->call(k()->water_at, x, z)); g = g > wa ? g : wa; }
		for (const Br &b : br) {
			double dx = x - b.x, dz = z - b.z;
			double u = dx * b.ax + dz * b.az, v = -dx * b.az + dz * b.ax;
			if (std::abs(u) <= b.half + 0.4 && std::abs(v) <= b.hw + 0.4) {
				double uu = clampd(((x - b.x) * b.ax + (z - b.z) * b.az) / (b.half * 2.0) + 0.5, 0.0, 1.0);
				double dy = b.y + std::sin(uu * 3.14159265358979323846) * 0.55;
				return g > dy ? g : dy;
			}
		}
		return g;
	}
};

} // namespace godot
