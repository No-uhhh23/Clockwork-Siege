// The tower he sits in: dissolves while he aims and never covers the crosshair. Its own shader, because `discard` would slow every other tower down.
shader_type spatial;
render_mode skip_vertex_transform;
#define KS_INSIDE
#include "res://shaders/ks_tower.gdshaderinc"
