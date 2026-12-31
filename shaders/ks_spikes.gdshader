// The spike ring outside the castle's wall (assets/castle/spikes.scn): the towers' wood and forged steel; what stands between the eye and the
// captain dissolves, as on the castle (SeePast sets clear_*). Its own shader, because `discard` would slow the towers down.
shader_type spatial;
render_mode skip_vertex_transform;
#define KS_SPIKES
#include "res://shaders/ks_tower.gdshaderinc"
