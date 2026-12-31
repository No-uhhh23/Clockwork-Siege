// Clockwork Siege: the towers' material (models from tools/models/towers.js). Vertex layout as ks_vertex_pbr, with two differences:
//   UV2.y = 100 + class * 64 + slot. slot 0..36: the colour is pal[slot] * COLOR * 4 (COLOR then holds only shade and wear), and the glow is
//     multiplied by gi: the game repaints one mesh for every tower and vow (Tower.load_model sets pal / gi). slot 63: COLOR is the colour itself.
//   class = what it is made of: 0 plain, 1 metal, 2-4 wood with its grain along x / y / z, 5 stone, 6 roof tile, 7 straw, 8 plaster, 9 cloth.
//   COLOR.a = baked shade. Spinning parts as in ks_vertex_pbr.
// Included by ks_tower.gdshader, ks_spikes.gdshader (KS_SPIKES: the ring outside the castle wall) and ks_tower_inside.gdshader (KS_INSIDE: the one tower the captain fires from, see Tower.see_through).

uniform float emit_gain = 1.0;
uniform vec3 charge_col : source_color = vec3(1.0, 0.8, 0.3);
uniform float charge = 0.0;             // possession / charge glow
uniform float heat = 0.0;               // hot barrels
uniform vec3 pal[37];                   // linear colours, order = SLOTS in tools/models/tower_kit.js
uniform float gi = 1.0;
uniform bool detail = true;
uniform sampler2D tower_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;   // tools/models/tower_tex.py

#ifdef KS_INSIDE
uniform float fade = 0.0;               // 1 = dissolved: he aims with the right mouse button (V6.2 uFade)
uniform float clear_r = 0.1;            // nothing of the tower is drawn this near the crosshair (part of the screen's height)
#endif

#ifdef KS_SPIKES
#include "res://shaders/ks_see_past.gdshaderinc"
uniform float clear_near = 0.0;         // he stands before the outer wall (1): what is right at the eye dissolves
uniform float clear_in = 0.0;           // he fights inside the walls (1)
#endif

varying vec3 v_c;       // the painted colour, linear
varying float v_e;      // glow
varying vec3 v_obj;     // model-space position, turned so that wood grain runs along y
varying vec3 v_on;      // model-space normal, turned the same way
varying float v_y;      // height in the model
varying float v_up;     // how far it faces up
varying vec4 v_k0;      // metal, wood, stone, tile
varying vec3 v_k1;      // straw, plaster, cloth
varying float v_lava;   // molten rock (its own two oranges, C.lava in tools/models/towers/_base.js and kagutsuchi.js / kazan.js)
varying flat float v_wet;   // 1 where things grow; 0 in the fire realms, whose ground lights everything: no moss there
varying vec3 v_ax;
varying vec3 v_ay;

#include "res://shaders/ks_vertex_pbr.gdshaderinc"
#include "res://shaders/ks_cel.gdshaderinc"
#include "res://shaders/ks_mob_iron.gdshaderinc"

void vertex() {
	float code = floor(UV2.y - 99.5), cls = floor(code / 64.0); int slot = int(code - cls * 64.0 + 0.5);
	vec3 k = srgb_to_linear(COLOR.rgb);
	bool named = slot < 37;
	v_c = named ? k * 4.0 * pal[slot] : k;
	v_e = UV2.x * (named ? gi : 1.0);
	v_lava = !named && UV2.x > 0.8 && UV2.x < 1.05 && k.r > 0.5 && k.g > 0.04 && k.g < 0.16 && k.b < 0.03 ? 1.0 : 0.0;
	v_k0 = vec4(cls == 1.0 ? 1.0 : 0.0, cls > 1.5 && cls < 4.5 ? 1.0 : 0.0, cls == 5.0 ? 1.0 : 0.0, cls == 6.0 ? 1.0 : 0.0);
	v_k1 = vec3(cls == 7.0 ? 1.0 : 0.0, cls == 8.0 ? 1.0 : 0.0, cls == 9.0 ? 1.0 : 0.0);
	v_obj = cls == 2.0 ? VERTEX.zxy : cls == 4.0 ? VERTEX.xzy : VERTEX;
	v_on = cls == 2.0 ? NORMAL.zxy : cls == 4.0 ? NORMAL.xzy : NORMAL;
#ifdef KS_SPIKES
	v_cap = (VIEW_MATRIX * vec4(clear_at.xyz, 1.0)).xyz;
	if (cls == 10.0) {   // the stakes lean out over the rail: their grain runs up them (class 10, tools/castle/spikes.js)
		v_k0.y = 1.0;
		v_obj = vec3(VERTEX.x, dot(VERTEX.yz, vec2(0.67, 0.742)), dot(VERTEX.yz, vec2(-0.742, 0.67)));
		v_on = vec3(NORMAL.x, dot(NORMAL.yz, vec2(0.67, 0.742)), dot(NORMAL.yz, vec2(-0.742, 0.67)));
	}
#endif
	v_y = VERTEX.y; v_up = NORMAL.y;
	v_wet = 1.0 - smoothstep(0.22, 0.32, ks_hemi_gnd.g);
	v_ax = normalize(MODELVIEW_MATRIX[0].xyz); v_ay = normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 p = VERTEX, n = NORMAL;
	ks_deform(vec4(0.0), p, n, CUSTOM0, CUSTOM1, -1.0, TIME);
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
}


// molten rock: it creeps down what is steep and drifts on what lies flat; dark crust floats on it, torn open along bright seams. heat 0 crust .. 1 seam
float ks_lava(vec3 P, vec3 on, sampler2D tex) {
	vec3 w = on * on; w *= w; w /= w.x + w.y + w.z;
	vec3 a = vec3(P.x, P.y * 0.55 + TIME * 0.05, P.z) * 0.33; vec2 f = P.xz * 0.35 + vec2(sin(TIME * 0.11), cos(TIME * 0.09)) * 0.03;
	float big = texture(tex, a.zy + 0.17).a * w.x + texture(tex, f).a * w.y + texture(tex, a.xy + 0.53).a * w.z;
	a = vec3(P.x, P.y * 0.6 + TIME * 0.085, P.z) * 0.95; f = P.xz * 0.95 - vec2(TIME * 0.006, 0.0) + big * 0.12;
	float small = texture(tex, a.zy + big * 0.12).a * w.x + texture(tex, f).a * w.y + texture(tex, a.xy + big * 0.12).a * w.z;
	float seam = 1.0 - abs(small * 2.0 - 1.0);   // thin bright lines where two plates part
	return clamp(smoothstep(0.58, 0.16, big * 0.6 + small * 0.4) * 0.8 + pow(seam, 7.0) * 0.42 * smoothstep(0.95, 0.4, big), 0.0, 1.0);
}

void fragment() {
#ifdef KS_INSIDE
	if (!IN_SHADOW_PASS) {   // the tower keeps its shadow
		float gone = max(fade, 1.0 - smoothstep(clear_r, clear_r * 1.7, length((SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0))));
		if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < gone) discard;
	}
#endif
#ifdef KS_SPIKES
	if (!IN_SHADOW_PASS && clear_at.w > 0.0 && ks_dither(FRAGCOORD.xy) < max(max(ks_see_past(VERTEX, 0.5, 0.75), clear_near * (1.0 - smoothstep(1.6, 2.8, length(VERTEX)))), clear_in * (1.0 - smoothstep(-1.6, -0.6, length(VERTEX) - length(v_cap))))) discard;
#endif
	vec3 c = v_c, P = v_obj, on = normalize(v_on), N0 = NORMAL;
	float rough = UV.x, metal = UV.y, ao = COLOR.a, glow = v_e, lit = 1.0 - step(0.25, glow);
	float k_met = v_k0.x * lit;
	if (detail) {
		vec3 w = on * on; w *= w; w /= w.x + w.y + w.z;
		if (k_met > 0.5) {
			c *= mix(0.68, 0.9, ao * ao);   // aged metal: bright only on its edges
			mat3 mv = mat3(v_ax, v_ay, cross(v_ax, v_ay));
			N0 = normalize(N0 + mv * ks_iron(P + vec3(0.0, 1.0, 0.0), on, ao, k_met, 0.25, c, rough, metal) * 0.7);
		} else if (lit > 0.5) {
			// one look from three sides; wood, straw and cloth run along y
			float s = v_k0.y > 0.5 ? 1.1 : v_k0.z > 0.5 ? 0.62 : v_k1.x > 0.5 ? 1.6 : 0.8;
			vec3 q = P * s;
			vec4 d = texture(tower_tex, vec2(q.z, q.y) + 0.13) * w.x + texture(tower_tex, vec2(q.x, q.z) + 0.41) * w.y + texture(tower_tex, vec2(q.x, q.y) + 0.77) * w.z;
			float hollow = 1.0 - ao, h = 0.0;
			if (v_k0.y > 0.5) { h = d.r * 0.012; c *= mix(0.62, 1.22, d.r) * mix(0.86, 1.12, d.a); c = mix(c, vec3(dot(c, vec3(0.33))) * 1.15, 0.22 * d.a * smoothstep(-0.2, 0.8, v_up)); rough += (0.5 - d.r) * 0.16; }
			else if (v_k0.z > 0.5) {
				h = d.g * 0.03; c *= mix(0.5, 0.95, d.g) * mix(0.8, 1.12, d.a);
				float moss = smoothstep(0.58, 0.86, d.a * 0.7 + hollow * 0.35 + v_up * 0.14 + (0.9 - v_y) * 0.12);   // moss where rain sits, thickest near the ground
				c = mix(c, vec3(0.045, 0.062, 0.018) * mix(0.7, 1.5, d.b), moss * 0.62 * v_wet); rough = mix(rough, 0.96, moss * v_wet);
			}
			else if (v_k0.w > 0.5) { h = d.b * 0.006; c *= mix(0.72, 1.24, d.a) * mix(0.9, 1.08, d.b); rough = clamp(rough + (d.a - 0.6) * 0.3, 0.2, 1.0); c = mix(c, vec3(0.05, 0.06, 0.028), v_wet * smoothstep(0.7, 1.0, d.a * 0.55 + hollow * 0.6) * 0.45); }
			else if (v_k1.x > 0.5) { h = d.b * 0.02; c *= mix(0.55, 1.28, d.b) * mix(0.85, 1.1, d.a); }
			else if (v_k1.y > 0.5) { h = d.b * 0.004; c *= mix(0.86, 1.05, d.a); c = mix(c, c * vec3(0.72, 0.62, 0.5), smoothstep(0.35, 0.95, hollow + d.a * 0.25)); }
			else if (v_k1.z > 0.5) { float wv = 0.5 + 0.25 * (sin(P.x * 210.0) + sin(P.y * 210.0)); float far = smoothstep(9.0, 3.0, -VERTEX.z); c *= mix(0.93, 1.05, mix(0.5, wv, far)) * mix(0.84, 1.08, d.a); }
			else c *= mix(0.92, 1.06, d.a);
			// relief from the height itself (Mikkelsen), whatever way the part has turned; it fades out before it can shimmer
			vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); float hx = dFdx(h), hy = dFdy(h);
			vec3 r1 = cross(dy, N0), r2 = cross(N0, dx); float det = dot(dx, r1);
			N0 = normalize(abs(det) * N0 - sign(det) * (hx * r1 + hy * r2) * smoothstep(0.03, 0.006, length(dx)) * 0.8);
		}
		c *= mix(vec3(0.46, 0.41, 0.4), vec3(1.0), ao);
	} else c *= mix(0.55, 1.0, ao);
	vec3 V = normalize(VIEW); { float nv = dot(N0, V); if (nv < 0.08) N0 = normalize(N0 + V * (0.08 - nv)); }   // a smoothed normal may lean past the silhouette
	NORMAL = N0;
	float rim = 1.0 - clamp(dot(N0, V), 0.0, 1.0), r3 = rim * rim * rim;
	vec3 em = v_c * glow * emit_gain + charge_col * charge * (0.1 + min(glow, 2.0) * 0.32) + vec3(1.0, 0.35, 0.08) * heat * smoothstep(0.0, 1.0, UV.y) * 0.6;
	em += (vec3(0.5, 0.58, 0.72) * 0.03 + c * 0.07) * r3 * ao * lit;
	{	// polished metal and lacquer mirror the sky and the field
		vec3 R = (INV_VIEW_MATRIX * vec4(reflect(-V, N0), 0.0)).xyz; float gl = 1.0 - clamp(rough, 0.0, 1.0);
		em += ks_ambient(R) * mix(vec3(0.03), c, metal) * (0.45 + 1.5 * gl) * ao * (0.75 + 0.75 * smoothstep(0.1, 0.7, R.y)) * lit;
	}
	if (v_lava > 0.5 && detail) {
		float hot = ks_lava(P, normalize(v_on), tower_tex) * (0.92 + 0.08 * sin(TIME * 1.3 + P.x * 1.7 + P.z));
		vec3 l = mix(vec3(0.05, 0.004, 0.0), vec3(0.95, 0.1, 0.004), smoothstep(0.0, 0.3, hot));
		l = mix(l, vec3(1.4, 0.38, 0.02), smoothstep(0.28, 0.58, hot)); l = mix(l, vec3(1.7, 0.95, 0.24), smoothstep(0.6, 1.0, hot));
		em = l * emit_gain + charge_col * charge * 0.3;
		c = vec3(0.035, 0.022, 0.02); glow = 0.0; rough = 0.8; metal = 0.0;
	} else if (lit < 0.5 && detail) {
		// anything else that glows is alive too: veins of light drift through a deeper body of the same colour, brighter towards its rim
		vec3 w2 = on * on; w2 /= w2.x + w2.y + w2.z; vec3 e = P * 0.42 + vec3(0.0, -TIME * 0.045, TIME * 0.02);
		float n1 = texture(tower_tex, e.zy + 0.21).a * w2.x + texture(tower_tex, e.xz + 0.37).a * w2.y + texture(tower_tex, e.xy + 0.63).a * w2.z;
		e = P * 1.1 + n1 * 0.22 + vec3(0.0, -TIME * 0.09, 0.0);
		float n2 = texture(tower_tex, e.zy).a * w2.x + texture(tower_tex, e.xz).a * w2.y + texture(tower_tex, e.xy).a * w2.z;
		float vein = pow(1.0 - abs(n2 * 2.0 - 1.0), 4.0), live = clamp(n1 * 0.6 + vein * 0.55 + r3 * 0.5, 0.0, 1.0);
		float hi = max(v_c.r, max(v_c.g, v_c.b)) + 0.0001; vec3 deep = v_c * pow(v_c / hi, vec3(0.8));
		em = em - v_c * glow * emit_gain + mix(deep * 0.4, mix(v_c, vec3(hi), 0.12) * 1.2, live) * glow * emit_gain;
	}
	ALBEDO = c * (1.0 - 0.6 * min(1.0, glow));
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	METALLIC = metal * 0.62;   // a little body colour stays in the shade: pure metal goes black without a mirror of the world
	AO = mix(0.4, 1.0, ao);
	EMISSION = em;
	KS_AMBIENT
	IRRADIANCE.rgb *= 1.3;   // dark wood and iron keep their shape in the shade
}

void light() { KS_CEL_LIGHT(false) }
