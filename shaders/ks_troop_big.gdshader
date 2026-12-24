// The Iron Colossus, twice a man's height: ks_troop, and he dissolves while he stands between the eye and the captain (Units._see_captain).
// Its own shader, because `discard` would slow every other squad down.
shader_type spatial;
render_mode skip_vertex_transform;
#define KS_SEE_PAST
#include "res://shaders/ks_troop.gdshaderinc"
