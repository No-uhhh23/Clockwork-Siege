#include "ks_proj.h"
#include <godot_cpp/core/class_db.hpp>

using namespace godot;

void KsProj::_bind_methods() {
#define X(T, N, V, D) \
	ClassDB::bind_method(D_METHOD("get_" #N), &KsProj::get_##N); \
	ClassDB::bind_method(D_METHOD("set_" #N, "v"), &KsProj::set_##N); \
	ADD_PROPERTY(PropertyInfo(Variant::V, #N, PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT | (Variant::V == Variant::NIL ? PROPERTY_USAGE_NIL_IS_VARIANT : 0)), "set_" #N, "get_" #N);
	X(String, kind, STRING, "")
	X(String, look, STRING, "")
	KS_PROJ_FIELDS(X)
#undef X
}
