// The balls the squads' magi and automatons hold (fx_ball.gdshader draws those in flight): one mesh of a quad per hand, drawn with the very rows the men
// themselves are drawn with (KsHordeMesh.hands), so no man is looked at twice and one draw does a whole squad. Points: data/hand_balls.json.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#define KS_SQUAD
#include "res://shaders/ks_vertex_pbr.gdshaderinc"
#include "res://shaders/fx/fx_ball.gdshaderinc"
