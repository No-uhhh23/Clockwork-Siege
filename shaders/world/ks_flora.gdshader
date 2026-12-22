// Clockwork Siege: trees, shrubs, grass tufts (V6.2 MAT 'flora' / 'floraSoft' = vertex PBR + KS_FLORA, game.js ~6942 / ~7058).
// Same vertex look as ks_vertex_pbr (COLOR albedo sRGB, UV = roughness/metalness, UV2.x = emissive), plus:
// they breathe in the wind (more toward the crown, phased by where each instance stands), and leaves and trunks right by the
// camera, or between the camera and what it looks at (flora_eye: the captain, the tower you are in, the map's centre of view),
// thin out with a screen-door dither so foliage never blocks the view. flora_eye.y < -9000 turns the see-through off.
shader_type spatial;
uniform vec3 flora_eye = vec3(0.0, -9999.0, 0.0);
varying vec3 v_w;

vec3 srgb_to_linear(vec3 c) { c = max(c, vec3(0.0)); return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

void vertex() {
	float h = max(0.0, VERTEX.y - 0.5);
	vec2 w = MODEL_MATRIX[3].xz;
	float ph = w.x * 0.21 + w.y * 0.17;
	float sw = sin(TIME * 1.3 + ph) * 0.65 + sin(TIME * 2.7 + ph * 1.9) * 0.35;
	VERTEX.x += sw * h * 0.03;
	VERTEX.z += cos(TIME * 1.05 + ph) * h * 0.018;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	vec3 fc = CAMERA_POSITION_WORLD, fd = flora_eye - fc; float fl2 = max(dot(fd, fd), 1e-3);
	float ft = clamp(dot(v_w - fc, fd) / fl2, 0.0, 1.0), fr = length(v_w - (fc + fd * ft));
	float fsee = (1.0 - smoothstep(1.4, 4.2, fr)) * smoothstep(0.0, 0.12, ft) * (1.0 - smoothstep(0.88, 1.0, ft)) * step(-9000.0, flora_eye.y);
	float fnear = 1.0 - smoothstep(2.5, 7.0, length(v_w - fc));
	float ff = max(fsee * 0.82, fnear * 0.9);
	if (ff > 0.001) { float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))); if (ign < ff) discard; }
	vec3 base = srgb_to_linear(COLOR.rgb);
	float e = UV2.x;
	ALBEDO = base * (1.0 - 0.6 * min(1.0, e));
	ROUGHNESS = clamp(UV.x, 0.04, 1.0);
	METALLIC = UV.y;
	EMISSION = base * e;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
