// The great engines and giants (Bosses): ks_mob, and what of them stands between the eye and the captain dissolves (Bosses._see_captain).
// Its own shader, because `discard` would slow the whole horde down.
shader_type spatial;
render_mode skip_vertex_transform;
#define KS_SEE_PAST
#include "res://shaders/ks_mob.gdshaderinc"
