// Clockwork Siege: trees and plants (meshes from tools/world/flora.gd, which lists the vertex layout; leaves from tools/world/leaf_tex.py).
// Leaf cards turn to the camera and are lit by the roundness of the crown they belong to, let a little sun through, and each one flutters on its own.
// Leaves close to the camera, or between it and what it looks at (flora_eye: the captain, the tower you are in, the map's centre of view), draw in one
// by one until they are gone (a crown's dark core goes before its leaves do), so a crown opens up instead of turning into a grid of dots; stems still thin out by dither. flora_eye.y < -9000 = off.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 flora_eye = vec3(0.0, -9999.0, 0.0);
uniform float dusk = 0.0;   // World.day: 1 = the light among the leaves is that of a red or a moonlit sky
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D bark : filter_linear_mipmap, repeat_enable, hint_default_white;   // assets/fx/tower_detail: r = wood grain
varying vec3 v_w;
varying vec4 v_c;                // linear colour, baked shade
varying float v_y;               // height over its own foot
varying flat vec4 v_k;           // what it is, phase, how far it is cleared away, glow
varying flat vec2 v_t;           // the tree's own light / warm shift

vec3 srgb_to_linear(vec3 c) { c = max(c, vec3(0.0)); return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
float see(vec3 p, vec3 eye, vec2 close) {    // 0..1: how much this spot is in the way
	vec3 fd = flora_eye - eye; float l2 = max(dot(fd, fd), 1e-3), t = clamp(dot(p - eye, fd) / l2, 0.0, 1.0), r = length(p - (eye + fd * t));
	float s = (1.0 - smoothstep(1.4, 4.2, r)) * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.88, 1.0, t)) * step(-9000.0, flora_eye.y);
	return max(s, 1.0 - smoothstep(close.x, close.y, length(p - eye)));
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float ph = o.x * 0.21 + o.z * 0.17, sz = length(MODEL_MATRIX[0].xyz);
	float what = floor(CUSTOM0.x * 4.0 + 0.25), sway = CUSTOM0.z;
	float h1 = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453), h2 = fract(h1 * 57.31);   // (one number a tree: nothing blends between them)
	v_t = vec2(0.86 + 0.26 * h1, (h2 - 0.5) * 0.2);
	v_c = vec4(srgb_to_linear(COLOR.rgb), COLOR.a);
	// wind: the whole plant leans in slow gusts, more toward the top
	float gust = sin(dot(o.xz, vec2(0.045, 0.03)) - TIME * 0.9) * 0.5 + 0.5, hh = max(0.0, VERTEX.y - 0.4);
	vec3 off = vec3(sin(TIME * 1.3 + ph) * 0.65 + sin(TIME * 2.7 + ph * 1.9) * 0.35 + gust, 0.0, cos(TIME * 1.05 + ph) * 0.6) * hh * 0.018;
	vec3 p = VERTEX + off; float cl = 0.0;
	if (what == 1.0) {
		vec3 c = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		cl = see(c, CAMERA_POSITION_WORLD, mix(vec2(0.3, 1.0), vec2(1.6, 5.0), smoothstep(1.2, 2.2, VERTEX.y)));
		float keep = smoothstep(cl, cl + 0.15, CUSTOM0.y * 0.93 + 0.08);   // leaves go one after the other
		if (cl < 0.01) keep = 1.0;
		float r = sin(TIME * (2.1 + CUSTOM0.y * 1.6) + CUSTOM0.y * 40.0) * (0.05 + 0.1 * gust) * (0.5 + sway), cr = cos(r), sr = sin(r);
		vec2 q = mat2(vec2(cr, sr), vec2(-sr, cr)) * UV2 * keep;
		vec3 w = (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y);
		p += (w * mat3(MODEL_MATRIX)) / sz;   // (transpose = inverse of a turned, evenly scaled instance, up to sz^2)
		NORMAL = normalize(normalize(NORMAL) + (w * mat3(MODEL_MATRIX)) / (sz * max(length(UV2), 0.01)) * 0.42);   // the card's edges bend away, like the leaves they are
		cl = 0.0;
	} else if (what == 2.0) {
		p += vec3(sin(TIME * 2.3 + CUSTOM0.y * 30.0 + ph), 0.35 * sin(TIME * 3.1 + CUSTOM0.y * 17.0), cos(TIME * 1.9 + CUSTOM0.y * 23.0)) * sway * (0.05 + 0.07 * gust);
	}
	VERTEX = p;
	v_w = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	v_k = vec4(CUSTOM0.x * 4.0, CUSTOM0.y, 0.0, CUSTOM0.w); v_y = v_w.y - o.y;
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	float what = floor(v_k.x + 0.25); vec3 c = v_c.rgb; float ao = v_c.a; vec3 n = NORMAL;
	if (!FRONT_FACING) n = -n;   // both sides keep the crown's own light (Godot has turned it round for the back)
	bool leaf = what == 1.0 || (what == 2.0 && v_k.x < 2.2);
	if (leaf) {
		vec4 t = texture(leaves, UV); vec2 px = fwidth(UV) * vec2(1024.0, 768.0);
		if (t.a * (1.0 + 0.16 * clamp(log2(max(max(px.x, px.y), 1.0)), 0.0, 4.0)) < 0.42) discard;   // far leaves stay as full as near ones
		c *= mix(0.4, 1.18, t.r) * mix(0.86, 1.14, t.g);
		c = mix(c, c * vec3(1.0, 0.72, 0.62) + vec3(0.09, 0.03, 0.0), smoothstep(0.7, 1.0, t.b) * 0.55);
		c = mix(c, vec3(dot(c, vec3(0.25, 0.6, 0.15))), 0.4 * dusk) * (1.0 - 0.28 * dusk);
	} else {
		float cl = what == 3.0 ? see(v_w, CAMERA_POSITION_WORLD, mix(vec2(0.5, 1.3), vec2(1.6, 5.0), smoothstep(1.2, 2.2, v_y))) : see(v_w, CAMERA_POSITION_WORLD, vec2(0.5, 1.5)) * smoothstep(0.5, 1.6, v_y);   // (a core goes wherever its leaves go, low bushes too, or a bare black ball is left)
		if (what == 3.0) cl = max(min(1.0, cl * 2.2), 1.05 * smoothstep(0.75, 0.35, normalize(MODEL_MATRIX[1].xyz).y));   // (a felled tree shows its crown from below, where no leaves cover the core: it goes as the tree tips over. What stands lower than his knee is never in the way: no pads and reeds full of dots)
		if (cl > 0.01) { float ign = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))); if (ign < (cl > 1.0 ? cl : cl * 0.97)) discard; }
		if (what == 0.0) { float g = texture(bark, UV * vec2(0.5, 1.0)).r; c *= mix(0.8, 1.95, g); }
	}
	c *= v_t.x; c *= vec3(1.0 + v_t.y, 1.0, 1.0 - v_t.y);
	NORMAL = normalize(n);
	ALBEDO = c * mix(0.5, 1.0, ao) * (1.0 - 0.7 * v_k.w);
	ROUGHNESS = 0.9; SPECULAR = 0.2; METALLIC = 0.0;
	BACKLIGHT = leaf ? c * 0.55 : vec3(0.0);
	EMISSION = v_c.rgb * v_k.w * 2.6;
	KS_AMBIENT
	IRRADIANCE.rgb = mix(IRRADIANCE.rgb, vec3(dot(IRRADIANCE.rgb, vec3(0.3, 0.55, 0.15))) * vec3(1.08, 1.0, 0.9), 0.65 * (1.0 - dusk)) * mix(0.6, 1.15, ao);   // light among leaves is not sky blue (by day)
}

void light() {
	KS_CEL_LIGHT(false)
	// sun through the leaves: brightest looking toward it
	float th = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0) * clamp(0.6 - dot(NORMAL, LIGHT) * 0.6, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * BACKLIGHT / max(ALBEDO, vec3(0.02)) * th * 0.3183;
}
