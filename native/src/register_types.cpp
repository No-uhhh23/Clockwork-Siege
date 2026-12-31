#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>
#include "ks_coins.h"
#include "ks_crowd.h"
#include "ks_foe_step.h"
#include "ks_fx.h"
#include "ks_hud.h"
#include "ks_load.h"
#include "ks_interp.h"
#include "ks_proj.h"
#include "ks_rec.h"
#include "ks_troops.h"
#include "ks_shots.h"

using namespace godot;

void initialize_ksnative(ModuleInitializationLevel p_level) {
	if (p_level != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_ABSTRACT_CLASS(KsRec);
	GDREGISTER_CLASS(KsFoe);
	GDREGISTER_CLASS(KsUnit);
	GDREGISTER_CLASS(KsCoin);
	GDREGISTER_CLASS(KsCoins);
	GDREGISTER_CLASS(KsCrowd);
	GDREGISTER_CLASS(KsFoeStep);
	GDREGISTER_CLASS(KsFx);
	GDREGISTER_CLASS(KsHud);
	GDREGISTER_CLASS(KsProj);
	GDREGISTER_CLASS(KsInterpN);
	GDREGISTER_CLASS(KsShots);
	GDREGISTER_CLASS(KsLoad);
	GDREGISTER_CLASS(KsTroops);
}

void uninitialize_ksnative(ModuleInitializationLevel p_level) {}

extern "C" {
GDExtensionBool GDE_EXPORT ksnative_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	godot::GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(initialize_ksnative);
	init_obj.register_terminator(uninitialize_ksnative);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
}
