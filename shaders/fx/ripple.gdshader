// V6.2 Ripple (batch 47): rings running out over the water, thin bright lines that widen and fade (colour per instance, additive).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
varying vec3 v_c;
void vertex() { v_c = COLOR.rgb; }
void fragment() { ALBEDO = v_c; }
