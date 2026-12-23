// Clockwork Siege: boulders, basalt and ember stones (meshes from tools/world/scenery.gd). COLOR.r = the stone's own shade, .g = how hot it is inside,
// a = baked shade. Its surface is the land's own drawn texture from three sides, in world space, so no two instances look alike; what the realm
// drops on it (moss, leaves, snow, ash) lies on top and gathers round its foot, where it sinks into the field.
shader_type spatial;
uniform vec3 rock_col = vec3(0.25, 0.23, 0.2);
uniform vec4 cover = vec4(0.06, 0.1, 0.02, 0.5);   // what lies on top (linear), how much
uniform int style = 0;                             // as ks_ground: 1 = snow, 2 = burnt land
varying vec3 v_w;
varying vec3 v_n;
varying float v_h;                                 // height over its own foot, metres
varying flat float v_s;

#include "res://shaders/world/ks_land.gdshaderinc"

void vertex() {
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_h = v_w.y - MODEL_MATRIX[3].y; v_s = fract(MODEL_MATRIX[3].x * 0.713 + MODEL_MATRIX[3].z * 0.377);
}

#include "res://shaders/ks_cel.gdshaderinc"

vec4 tri(vec3 p, vec3 w, float s) { return texture(land_tex, p.zy * s) * w.x + texture(land_tex, p.xz * s) * w.y + texture(land_tex, p.xy * s) * w.z; }

void fragment() {
	vec3 n = normalize(v_n), w = n * n; w *= w; w /= w.x + w.y + w.z;
	vec4 a = tri(v_w, w, 0.13), b = tri(v_w + 7.3, w, 0.41); float ao = COLOR.a, gd = length(v_w - CAMERA_POSITION_WORLD);
	float lay = texture(land_tex, vec2(v_w.y * 0.23 + v_s, (v_w.x - v_w.z) * 0.02)).g;                      // beds of the stone
	float g = a.g * 0.6 + b.g * 0.4;
	vec3 c = rock_col * COLOR.r * 2.0 * mix(0.62, 1.32, g) * mix(0.82, 1.12, lay) * mix(vec3(1.06, 1.0, 0.9), vec3(0.94, 1.0, 1.08), a.a);
	c = mix(c, c * 1.35 + 0.03, smoothstep(0.62, 0.8, b.a) * 0.3);                                          // pale lichen
	float ck = smoothstep(0.24, 0.1, a.g), hot = COLOR.g;
	c *= 1.0 - 0.45 * ck;
	// cover: thick on what faces up, ragged at its edge
	float up = n.y + (a.a - 0.5) * 0.7 + (g - 0.5) * 0.35, cv = style == 1 ? smoothstep(0.42, 0.56, up) : smoothstep(0.55, 1.05, up + (1.0 - ao) * 0.35);
	cv *= cover.a * (1.0 - hot);
	c = mix(c, cover.rgb * (style == 1 ? mix(0.92, 1.05, a.g) : mix(0.6, 1.5, b.r)), cv);
	// its foot stands in the field: soil and grass climb a hand's breadth up
	float foot = smoothstep(0.34, 0.0, v_h + (a.a - 0.5) * 0.35 + (b.g - 0.5) * 0.12);
	c = mix(c, ks_land(mix(land_lo, land_dry, 0.5), v_w.xz) * mix(0.5, 1.1, b.r), foot * 0.8);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), N = NORMAL; float h = (g * 0.05 + cv * 0.03) * smoothstep(26.0, 6.0, gd);   // relief from the height itself
	vec3 r1 = cross(dy, N), r2 = cross(N, dx); float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * N - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.5);
	ALBEDO = c * mix(vec3(0.4, 0.38, 0.4), vec3(1.0), ao);
	EMISSION = vec3(2.6, 0.52, 0.06) * hot * (0.25 + 1.4 * ck) * (0.75 + 0.25 * sin(TIME * 0.9 + v_s * 40.0 + v_w.y * 2.0));
	ROUGHNESS = style == 1 ? mix(0.9, 0.6, cv) : 0.92; SPECULAR = 0.3; METALLIC = 0.0; AO = mix(0.45, 1.0, ao);
	KS_AMBIENT
}

void light() { KS_CEL_LIGHT(false) }
