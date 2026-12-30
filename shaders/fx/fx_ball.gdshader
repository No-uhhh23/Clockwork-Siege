// The balls automatons and towers throw, and hold in their hands: a ball of real fire, spirit fire, a knot of lightning, a hole in the world, blood.
// A quad that faces the eye, one per ball (MultiMesh: Combat's shots; KsBall.held for the hands). Its transform gives the place, the size and, as +Z, the
// flight: the tail streams back along it, and the more the ball flies straight at or from the eye, the shorter the tail and the more it burns upward.
// No instance data and no depth writes: forty in the air are forty quads in one draw.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/fx/fx_ball.gdshaderinc"
