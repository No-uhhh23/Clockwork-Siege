#include "ks_rec.h"
#include <godot_cpp/core/class_db.hpp>
#include <string>
#include <unordered_map>

using namespace godot;

#define KS_REC_BIND(C, T, N, V) \
	ClassDB::bind_method(D_METHOD("get_" #N), &C::get_##N); \
	ClassDB::bind_method(D_METHOD("set_" #N, "v"), &C::set_##N); \
	ADD_PROPERTY(PropertyInfo(Variant::V, #N, PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT | (Variant::V == Variant::NIL ? PROPERTY_USAGE_NIL_IS_VARIANT : 0)), "set_" #N, "get_" #N);

void KsFoe::_bind_methods() {
#define X(T, N, V, D) KS_REC_BIND(KsFoe, T, N, V)
	KS_FOE_FIELDS(X)
#undef X
}

void KsUnit::_bind_methods() {
#define X(T, N, V, D) KS_REC_BIND(KsUnit, T, N, V)
	KS_UNIT_FIELDS(X)
#undef X
}

namespace {
template <class T> constexpr KsTy ty_of() {
	if constexpr (std::is_same_v<T, double>) return KT_DBL;
	else if constexpr (std::is_same_v<T, bool>) return KT_BOOL;
	else if constexpr (std::is_same_v<T, int64_t>) return KT_INT;
	else if constexpr (std::is_same_v<T, String>) return KT_STR;
	else if constexpr (std::is_same_v<T, Variant>) return KT_VAR;
	else if constexpr (std::is_same_v<T, Dictionary>) return KT_DICT;
	else if constexpr (std::is_same_v<T, Array>) return KT_ARR;
	else if constexpr (std::is_same_v<T, Vector3>) return KT_VEC3;
	else { static_assert(std::is_same_v<T, PackedFloat32Array>); return KT_PF32; }
}
struct Place { int32_t at; KsTy ty; };
typedef std::unordered_map<std::string, Place> Places;
// where each field lies, counted from the KsRec: read off one living object of each class
const Places &places(int kind) {
	static Places *p[2] = { nullptr, nullptr };
	if (!p[0]) {
		p[0] = new Places(); p[1] = new Places();
		Ref<KsFoe> f; f.instantiate(); Ref<KsUnit> u; u.instantiate();
		const char *f0 = reinterpret_cast<const char *>(static_cast<KsRec *>(f.ptr())), *u0 = reinterpret_cast<const char *>(static_cast<KsRec *>(u.ptr()));
#define X(T, N, V, D) p[0]->emplace(#N, Place{ int32_t(reinterpret_cast<const char *>(&f->N) - f0), ty_of<T>() });
		KS_FOE_FIELDS(X)
#undef X
#define X(T, N, V, D) p[1]->emplace(#N, Place{ int32_t(reinterpret_cast<const char *>(&u->N) - u0), ty_of<T>() });
		KS_UNIT_FIELDS(X)
#undef X
	}
	return *p[kind];
}
} // namespace

KsKey::KsKey(const char *name) : n(name) {
	for (int i = 0; i < 2; i++) {
		const Places &p = places(i);
		auto it = p.find(name);
		if (it != p.end()) { at[i] = it->second.at; ty[i] = it->second.ty; }
	}
}

Variant godot::ks_get_var(KsRec *r, const KsKey &k) {
	const int32_t at = k.at[r->ks_kind];
	switch (k.ty[r->ks_kind]) {
		case KT_DBL: return ks_at<double>(r, at);
		case KT_BOOL: return ks_at<bool>(r, at);
		case KT_INT: return ks_at<int64_t>(r, at);
		case KT_STR: return ks_at<String>(r, at);
		case KT_VAR: return ks_at<Variant>(r, at);
		case KT_DICT: return ks_at<Dictionary>(r, at);
		case KT_ARR: return ks_at<Array>(r, at);
		case KT_VEC3: return ks_at<Vector3>(r, at);
		case KT_PF32: return ks_at<PackedFloat32Array>(r, at);
		default: return Variant();
	}
}

void godot::ks_set_var(KsRec *r, const KsKey &k, const Variant &v) {
	const int32_t at = k.at[r->ks_kind];
	switch (k.ty[r->ks_kind]) {
		case KT_DBL: ks_at<double>(r, at) = v; break;
		case KT_BOOL: ks_at<bool>(r, at) = v.booleanize(); break;
		case KT_INT: ks_at<int64_t>(r, at) = v; break;
		case KT_STR: ks_at<String>(r, at) = v; break;
		case KT_VAR: ks_at<Variant>(r, at) = v; break;
		case KT_DICT: ks_at<Dictionary>(r, at) = v; break;
		case KT_ARR: ks_at<Array>(r, at) = v; break;
		case KT_VEC3: ks_at<Vector3>(r, at) = v; break;
		case KT_PF32: ks_at<PackedFloat32Array>(r, at) = v; break;
		default: break;
	}
}
