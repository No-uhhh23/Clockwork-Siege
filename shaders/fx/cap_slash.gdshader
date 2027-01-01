// The slash his charged dash throws (scripts/captain/cap_slash.gd): one wide crescent of wind and light lying flat, its bow forward and its
// horns swept back, gliding a hand above the grass and bending with the land (Noah: "curved and flat against the ground, not up and curved like a rainbow").
// The mesh only says where on it a point is; the shape is made here.
// Mesh: UV = (across -1 .. 1, 0 the edge .. 1 the tail)   UV2.x = 0 the sheet / 1 the edge's own light, turned to the camera (UV.y = its side -1 .. 1)
//       / 2 its light on the grass (UV.y from before the edge to behind the tail)
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/ks_noise.gdshaderinc"
uniform vec3 at = vec3(0.0);           // the middle of the edge (y unused: it rides on `ground`)
uniform vec2 dir = vec2(0.0, 1.0);
uniform float half_w = 4.0;
uniform float sag = 2.0;               // how far the tips trail behind the middle
uniform float depth = 2.0;             // edge to tail, in the middle
uniform float skew = 0.0;              // m one horn runs ahead for every m to its side
uniform float lift = 0.5;              // m above the field at its edge
uniform float ground[36];              // the field's height under it: 9 from horn to horn, 4 rows from v -0.3 to 1.5
uniform float run = 0.0;               // m flown
uniform float power = 1.0;             // 0 .. 1: in and out
uniform float torn = 0.0;              // 0 whole .. 1 blown away
uniform float seed = 0.0;
uniform vec3 heart : source_color = vec3(1.0);
uniform vec3 body : source_color = vec3(0.3, 0.8, 1.0);
uniform vec3 deep : source_color = vec3(0.02, 0.15, 0.3);
const float A = 1.12;                  // half the arc's angle
varying vec2 v_p;
varying flat float v_edge;
varying float v_thick;

float ground_at(float u, float v) {
	float f = clamp(u * 0.5 + 0.5, 0.0, 1.0) * 8.0, g = clamp((v + 0.3) / 1.8, 0.0, 1.0) * 3.0; int i = min(int(f), 7), j = min(int(g), 2), k = j * 9 + i;
	return mix(mix(ground[k], ground[k + 1], f - float(i)), mix(ground[k + 9], ground[k + 10], f - float(i)), g - float(j));
}
vec3 shape(float u, float v, float wide) {   // (CapSlash._draw looks up the field the same way: edit them together)
	float th = max(wide, pow(max(0.0, 1.0 - u * u), 0.8));
	float s = sin(u * A) / sin(A) * half_w, b = (1.0 - cos(u * A)) / (1.0 - cos(A)) * sag - skew * s + v * th * depth;
	float y = wide > 0.0 ? 0.1 : mix(lift, lift * 0.45, v) * mix(0.6, 1.0, th);   // the blade's edge a little higher than its tail
	return vec3(at.x + dir.x * -b + dir.y * s, ground_at(u, v) + y, at.z + dir.y * -b - dir.x * s);
}

void vertex() {
	v_p = UV; v_edge = UV2.x; v_thick = pow(max(0.0, 1.0 - UV.x * UV.x), 0.8);
	vec3 p;
	if (UV2.x < 0.5) p = shape(UV.x, UV.y, 0.0);
	else if (UV2.x > 1.5) p = shape(UV.x, UV.y, 0.3);
	else {
		p = shape(UV.x, 0.0, 0.0); vec3 t = shape(UV.x + 0.01, 0.0, 0.0) - shape(UV.x - 0.01, 0.0, 0.0), s = cross(t, INV_VIEW_MATRIX[3].xyz - p);
		float d = distance(INV_VIEW_MATRIX[3].xyz, p);
		p += s / max(1e-5, length(s)) * UV.y * max(0.42 * sqrt(v_thick), d * 0.004);
	}
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
}

void fragment() {
	float u = v_p.x, v = v_p.y, ends = smoothstep(0.0, 0.16, 1.0 - abs(u));
	if (v_edge > 1.5) {
		float l = smoothstep(-0.3, 0.06, v) * (1.0 - smoothstep(0.06, 1.5, v)) * smoothstep(0.0, 0.45, 1.0 - abs(u)) * power * (1.0 - torn);
		l *= l; ALBEDO = body * l * 0.34; ALPHA = l * 0.16;
	} else if (v_edge > 0.5) {
		float d = abs(v), thin = mix(0.35, 1.0, v_thick);
		float core = 1.0 - smoothstep(0.05 * thin, 0.17 * thin, d), glow = pow(max(0.0, 1.0 - d), 3.0);
		float gone = smoothstep(torn * 1.3 - 0.25, torn * 1.3, ks_noise2(vec2(u * half_w * 1.6 + seed, 4.0)) + 0.02);
		float k = power * ends * mix(1.0, gone, step(0.001, torn));
		ALBEDO = (heart * core * 2.6 + body * glow * 0.9) * k; ALPHA = clamp(core + glow * 0.35, 0.0, 1.0) * k;
	} else {
		float m = u * half_w;
		// strands of wind lying along the cut, drawn out by its flight, finer toward the tail
		float wave = v + 0.05 * sin(m * 0.9 + run * 0.7 + seed);
		float a = ks_noise2(vec2(m * 0.45 + seed + 40.0, wave * 13.0 + run * 0.35 + 20.0)), b = ks_noise2(vec2(m * 1.1 + seed * 2.0 + 80.0, wave * 31.0 + run * 0.8 + 60.0));
		float strand = smoothstep(0.42, 0.92, a * 0.62 + b * 0.38 + 0.16 * (1.0 - v));
		// the tail is worn into tongues that run back
		float tongue = ks_noise2(vec2(m * 2.1 + seed * 3.0 + 30.0, v * 2.0 - run * 0.55 + 90.0)) * 0.65 + ks_noise2(vec2(m * 5.3 + seed + 10.0, v * 4.0 - run * 1.1 + 50.0)) * 0.35;
		float end = 0.5 + 0.62 * tongue - torn * 0.9, cover = (1.0 - smoothstep(end - 0.22, end + 0.03, v)) * ends;
		float lip = exp(-v * 16.0), near = exp(-v * 2.7);
		vec3 c = deep * (0.75 * (1.0 - near)) + body * (near * 0.75 + strand * (0.55 + 0.5 * near)) + heart * (lip * 1.5 + strand * strand * near * 0.7);
		float al = clamp(0.52 + near * 0.38 + strand * 0.34 + lip, 0.0, 0.96) * cover * power;
		ALBEDO = c * cover * power * (0.35 + 0.65 * al); ALPHA = al;
	}
}
