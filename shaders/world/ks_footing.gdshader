// Clockwork Siege: the dry-stone terraces under houses and ruins (KsFooting, meshes from tools/world/scenery.gd _base). One mesh for all of a kind: its
// foot is pulled down to the land at each corner (INSTANCE_CUSTOM: +x+z, -x+z, +x-z, -x-z) and steps out as it goes, as such walls are built.
// The stones are drawn: rough courses, no two alike, long and short ones by turns at the corners. Joints, moss, soil at the foot: metres in the world.
// UV.y = how far down the wall (0 top .. 1 foot), or -shade for the stones along its rim. UV2 = half the size of the top.
shader_type spatial;
uniform vec3 rock_col = vec3(0.25, 0.23, 0.2);
uniform vec4 cover = vec4(0.06, 0.1, 0.02, 0.5);   // moss, leaves or snow (linear), how much
uniform int style = 0;                             // as ks_ground: 1 = snow
const float TOP = 0.24;    // KsFooting.TOP
const float SINK = 0.4;    // KsFooting.SINK
varying vec3 v_w;
varying vec3 v_n;
varying vec3 v_c;          // along the wall, down the wall, to the nearer corner: metres
varying float v_h;         // over the land, metres
varying flat float v_s;

#include "res://shaders/world/ks_land.gdshaderinc"

float out_at(float d) { return 0.13 * d + 0.035 * d * d; }   // KsFooting.batter

void vertex() {
	float s = length(MODEL_MATRIX[0].xyz); vec2 q = clamp(VERTEX.xz / UV2, -1.0, 1.0) * 0.5 + 0.5;
	float d = mix(mix(INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.z, q.x), mix(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.x, q.x), q.y), k = max(UV.y, 0.0) * d, o = out_at(k);
	bool side = abs(NORMAL.x) > 0.5; v_c = vec3(0.0);
	if (UV.y >= 0.0) {
		VERTEX.y = TOP - k; VERTEX.xz *= 1.0 + o / UV2; NORMAL = normalize(NORMAL + vec3(0.0, 0.13 + 0.07 * k, 0.0));
		float a = side ? VERTEX.z : VERTEX.x; v_c = vec3(a, k, (side ? UV2.y : UV2.x) + o - abs(a)) * s; v_c.x += UV.x;
	}
	v_h = (d - k) * s - SINK;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); v_s = fract(MODEL_MATRIX[3].x * 0.713 + MODEL_MATRIX[3].z * 0.377);
}

#include "res://shaders/ks_cel.gdshaderinc"

float h2(float a, float b) { return fract(sin(a * 12.99 + b * 78.23 + v_s * 37.0) * 437.58); }
vec4 tri(vec3 p, vec3 w, float s) { return texture(land_far, p.zy * s) * w.x + texture(land_far, p.xz * s) * w.y + texture(land_far, p.xy * s) * w.z; }

void fragment() {
	vec3 n = normalize(v_n), w = n * n; w *= w; w /= w.x + w.y + w.z;
	vec4 a = tri(v_w, w, 0.13), b = tri(v_w + 7.3, w, 0.47); float gd = length(v_w - CAMERA_POSITION_WORLD), shade = -UV.y, joint = 0.0, pil = 1.0, g = a.g * 0.5 + b.g * 0.5;
	if (UV.y >= 0.0) {
		const float CH = 0.37; float y = v_c.y / CH + (a.a - 0.5) * 0.9 + (b.a - 0.5) * 0.22 + sin(v_c.x * 0.9 + v_s * 6.0) * 0.16, r = floor(y), fy = y - r;
		float qu = mod(r, 2.0) < 0.5 ? 0.78 : 0.44, ex, id;
		if (v_c.z < qu) { ex = qu - v_c.z; id = sign(v_c.x) * 50.0; }
		else {
			float wd = 0.44 + 0.30 * h2(r, 3.0), x = v_c.x / wd + h2(r, 1.0) * 7.0 + (b.a - 0.5) * 0.16, i = floor(x), lo = i + (h2(i, r) - 0.5) * 0.62, hi = i + 1.0 + (h2(i + 1.0, r) - 0.5) * 0.62;
			if (x < lo) { hi = lo; i -= 1.0; lo = i + (h2(i, r) - 0.5) * 0.62; } else if (x > hi) { lo = hi; i += 1.0; hi = i + 1.0 + (h2(i + 1.0, r) - 0.5) * 0.62; }
			ex = min(min(x - lo, hi - x) * wd, v_c.z - qu); id = i;
		}
		float ey = min(fy, 1.0 - fy) * CH, e = min(ex, ey) - 0.03 * exp(-(abs(ex - ey)) * 22.0) * step(max(ex, ey), 0.2);   // round corners
		float fade = smoothstep(0.16, 0.03, max(fwidth(v_c.y), fwidth(v_c.x)));   // far off the courses melt into one grey
		shade = mix(0.5, h2(id + 0.5, r + 9.0), fade); joint = smoothstep(0.026, 0.006, e + (b.b - 0.5) * 0.02) * fade; pil = mix(1.0, smoothstep(0.0, 0.065, e), fade);
	}
	vec3 c = rock_col * mix(0.66, 1.30, g) * mix(0.70, 1.20, shade) * mix(vec3(1.10, 1.0, 0.86), vec3(0.92, 1.0, 1.08), fract(shade * 7.3));
	c = mix(c, vec3(0.42, 0.43, 0.33) * mix(0.7, 1.15, b.r), smoothstep(0.56, 0.62, b.a * 0.7 + a.a * 0.3) * (style == 0 ? 0.35 : 0.0));   // lichen
	c *= mix(0.62, 1.0, pil) * (1.0 - 0.78 * joint);
	c *= mix(vec3(0.62, 0.66, 0.60), vec3(1.0), smoothstep(-0.1, 1.1, v_h + (a.a - 0.5) * 0.6));   // damp near the ground
	// moss holds in the joints and hangs from the rim; snow lies only on what faces up
	float up = n.y + (a.a - 0.5) * 0.7 + (g - 0.5) * 0.35, cv = style == 1 ? smoothstep(0.42, 0.56, up) : clamp(smoothstep(0.55, 1.05, up) + smoothstep(0.50, 0.74, a.a + (1.0 - pil) * 0.11 + smoothstep(0.7, 0.0, v_c.y) * 0.06) * 0.75, 0.0, 1.0);
	cv *= cover.a; c = mix(c, cover.rgb * (style == 1 ? vec3(mix(0.86, 1.04, a.g)) : vec3(mix(0.55, 1.35, b.r))), cv);
	// soil and grass climb its foot
	float foot = smoothstep(0.42, 0.04, v_h + (a.a - 0.5) * 0.5 + (b.g - 0.5) * 0.3); c = mix(c, ks_land(mix(land_lo, land_dry, 0.4), v_w.xz) * mix(0.5, 1.1, b.r), foot * 0.9);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), N = NORMAL; float h = (g * 0.03 + pil * 0.055 + shade * pil * 0.025 + cv * 0.02) * (1.0 - foot * 0.7) * smoothstep(45.0, 12.0, gd);   // relief from the height itself
	vec3 r1 = cross(dy, N), r2 = cross(N, dx); float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * N - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.6);
	float ao = mix(0.55, 1.0, smoothstep(0.0, 0.8, v_h)) * mix(0.6, 1.0, 1.0 - joint);
	ALBEDO = c; ROUGHNESS = 0.92; SPECULAR = 0.3; METALLIC = 0.0; AO = ao;
	KS_AMBIENT
}

void light() { KS_CEL_LIGHT(false) }
