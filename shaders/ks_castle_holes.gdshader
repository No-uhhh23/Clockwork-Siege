// Clockwork Siege: the castle's copy of the vertex-PBR material (ks_vertex_pbr.gdshader) with V6.2's KS_HOLES (batch 37b): a
// breached wall sector is cut away (a little wider at the top, ragged edges; a gatehouse sector has its doorway smashed through).
// Walls.push() sets holes_a / holes_b (openness of sectors 0..3 / 4..7, +10 where a gatehouse stands) and hole_r (band inner,
// band outer, cut height or -1 = no holes). hole_o = the castle group's origin (world). Used by CastleView on the stage meshes.
shader_type spatial;
render_mode skip_vertex_transform;

uniform float emit_gain = 1.0;          // uEmit
uniform vec3 charge_col : source_color = vec3(1.0, 0.8, 0.3);
uniform float charge = 0.0;             // uCharge (possession / tower charge glow)
uniform float heat = 0.0;               // uHeat (hot barrels)
uniform bool use_instance_custom = false;
instance uniform vec4 ks_inst = vec4(0.0);   // same layout as INSTANCE_CUSTOM, for plain MeshInstance3D

varying float v_hide;
varying vec3 v_cp;
uniform vec4 holes_a = vec4(0.0);
uniform vec4 holes_b = vec4(0.0);
uniform vec3 hole_r = vec3(0.0, 0.0, -1.0);
uniform vec3 hole_o = vec3(0.0);
uniform float ash = 0.0;                // 1 on ash-region maps (V6.2 castleStage: wall #3a3330, roof #1d1c1f); CastleView.build sets it
uniform float lamp = 0.25;              // how brightly the lamps behind the paper windows show (CastleView.LAMP: 1 in the fire realms, a hint by day)
uniform float cut_y = 1000.0;             // manning the keep's weapon: the spire, rails and halos above it would stand in the sights
varying float v_wy;
uniform bool own_space = false;           // the grain follows the piece (ks_castle_piece.tres: guns that turn)
uniform float detail = 2.0;             // uDetail: 2 full (with bump), 1 no bump (low), 0 none (lite); CastleView.kit_lod sets it

#include "res://shaders/ks_vertex_pbr.gdshaderinc"
#include "res://shaders/ks_see_past.gdshaderinc"
uniform float clear_near = 0.0;   // he stands before the outer wall (1): its guns and roofs right at the eye dissolve
uniform float clear_in = 0.0;   // he fights inside the walls (1): there the eye is among the houses, and all of the castle nearer than he is dissolves

void vertex() {
	v_wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	v_cap = (VIEW_MATRIX * vec4(clear_at.xyz, 1.0)).xyz;
	vec4 I = use_instance_custom ? INSTANCE_CUSTOM : ks_inst;
	vec3 p = VERTEX, n = NORMAL;
	v_hide = ks_deform(I, p, n, CUSTOM0, CUSTOM1, UV2.y, TIME);
	v_cp = own_space ? p : (MODEL_MATRIX * vec4(p, 1.0)).xyz - hole_o;
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);   // written on every path (see ks_vertex_pbr.gdshader)
}

#include "res://shaders/ks_cel.gdshaderinc"

// KS_CASTLE (V6.2 batch 45/46, game.js 7029-7033 / 7206-7268 / 7283): each castle surface is told apart by its finish
// (roughness / metal / colour) and gets its own procedural weathering, laid on the face's own plane: stone (mottling, grain,
// damp, grime low down), lime plaster (mottling, trowel, rain streaks, yellowed patches), wood (fibres, rings, boards, knots),
// fired tiles (smoke mottling, lichen) and thatch (straws in bundles). Height feeds a bump. Fades out 45-150 m, off on lite.
#include "res://shaders/ks_noise.gdshaderinc"
float cN(vec2 p){ return ks_noise2(p); }
float cF(vec2 p){ return cN(p) * 0.55 + cN(p * 2.13 + 7.3) * 0.3 + cN(p * 4.37 - 3.1) * 0.15; }

void fragment() {
	if (v_hide > 0.5 || v_wy > cut_y) discard;
	// what stands before the captain (not what he stands on)
	if (!IN_SHADOW_PASS && clear_at.w > 0.0 && v_wy > clear_at.y - 0.7 && ks_dither(FRAGCOORD.xy) < max(ks_see_past(VERTEX, 0.5, 0.75), clear_in * (1.0 - smoothstep(-1.6, -0.6, length(VERTEX) - length(v_cap))))) discard;
	if (own_space && !IN_SHADOW_PASS && clear_near > 0.0 && ks_dither(FRAGCOORD.xy) < clear_near * (1.0 - smoothstep(4.0, 6.5, length(VERTEX)))) discard;   // his back to the wall: the eye is among its guns, and a gun's bed filled the view
	float hr = length(v_cp.xz);
	if (hole_r.z > 0.0 && hr > hole_r.x && hr < hole_r.y + 1.8) {
		float ha = atan(v_cp.z, v_cp.x) / 0.78539816, hj = floor(ha + 0.5), hd = ha - hj, hi = mod(hj + 8.0, 8.0);
		float hv = dot(holes_a, vec4(equal(vec4(hi), vec4(0.0, 1.0, 2.0, 3.0)))) + dot(holes_b, vec4(equal(vec4(hi), vec4(4.0, 5.0, 6.0, 7.0))));
		float hg = step(5.0, hv), ho = hv - 10.0 * hg, htop = hole_r.z * mix(1.0, 0.78, hg);
		if (ho > 0.001 && v_cp.y < htop && hr < hole_r.y + 1.8 * hg) {
			float hy = clamp(v_cp.y / htop, 0.0, 1.0);
			float jag = 0.022 * sin(v_cp.y * 6.1 + hj * 3.1) + 0.016 * sin(v_cp.y * 15.0 + hr * 4.0);
			if (abs(hd) < ho * (mix(0.25 + 0.1 * hy, 0.13, hg) + jag)) discard;
		}
	}
	// (clamped: on a sliver at a silhouette the hardware reads these from outside the triangle, and one absurd value became a white disc in a blurred picture)
	vec3 base = srgb_to_linear(clamp(COLOR.rgb, 0.0, 1.0));
	float e = UV.x >= 0.0 ? clamp(UV2.x, 0.0, 6.0) : 0.0;
	float rgh = UV.x, mtl = clamp(UV.y, 0.0, 1.0);
	if (ash > 0.5) {   // the plaster (FIN.plaster #ebe6dc) and roof tiles (FIN.tile #2f3740) the stage was built with, at any shade
		vec3 cs = COLOR.rgb, Ps = vec3(0.9216, 0.902, 0.8627), Ts = vec3(0.1843, 0.2157, 0.251);
		float kp = dot(cs, Ps) / dot(Ps, Ps), kt = dot(cs, Ts) / dot(Ts, Ts);
		if (mtl < 0.05 && rgh > 0.8 && kp > 0.74 && length(cs - kp * Ps) < 0.012) base = srgb_to_linear(clamp(kp * vec3(0.30, 0.275, 0.25), 0.0, 1.0));
		else if (abs(mtl - 0.15) < 0.04 && abs(rgh - 0.6) < 0.05 && length(cs - kt * Ts) < 0.012) { base = srgb_to_linear(clamp(kt * vec3(0.15, 0.14, 0.155), 0.0, 1.0)); rgh = 0.5; mtl = 0.2; }
		else if (mtl < 0.1) {   // the fire realms' own stone is dark basalt (every stone of the footing, or the pale ones look like teeth), their timber is charred
			float hi = max(cs.r, max(cs.g, cs.b)), lo = min(cs.r, min(cs.g, cs.b)), st = (hi - lo) / max(hi, 1e-3);
			if (rgh > 0.79 && st < 0.2) base = srgb_to_linear(clamp(mix(vec3(dot(cs, vec3(0.34))), cs, 0.4) * vec3(0.50, 0.44, 0.43) * mix(1.0, 0.56, smoothstep(0.6, 0.8, hi)), 0.0, 1.0));   // (limewashed rafter ends: sooty like the wall under them)
			else if (st > 0.2 && cs.r >= cs.g && cs.g >= cs.b && rgh > 0.6) base = srgb_to_linear(clamp(mix(vec3(dot(cs, vec3(0.34))), cs, 0.55) * vec3(0.52, 0.46, 0.46), 0.0, 1.0));
		}
		else if (mtl > 0.8 && COLOR.r > COLOR.b * 1.5) base *= vec3(0.44, 0.34, 0.27);   // gold under a red sky is old bronze, not a neon sign
	}
	// the panes behind the window bars (V6.2's #120d0b, no other surface has it): oiled paper with a lamp behind it
	if (mtl < 0.02 && abs(rgh - 0.665) < 0.012 && COLOR.r > 0.5 && COLOR.r > COLOR.b * 1.4) base *= vec3(0.50, 0.44, 0.40);   // the ring of stakes: weathered bamboo, not gold
	bool pane = mtl < 0.02 && abs(rgh - 0.9) < 0.006 && COLOR.r < 0.085 && COLOR.r > COLOR.b * 1.48;
	float ksCH = 0.0, ksCR = -1.0;
	vec3 alb = base;
	{
		vec3 cP = v_cp, cNo = cross(dFdx(v_cp), dFdy(v_cp));
		cNo = cNo / max(length(cNo), 1e-8); if (cNo.y < 0.0) cNo = -cNo;
		bool cFlat = cNo.y > 0.92, cRoof = cNo.y > 0.28 && !cFlat;
		vec2 cUV = cFlat ? cP.xz : (abs(cNo.x) > abs(cNo.z) ? vec2(cP.z, cP.y) : vec2(cP.x, cP.y));
		vec3 cTD = cRoof ? normalize(vec3(0.0, -1.0, 0.0) + cNo * cNo.y) : vec3(0.0, -1.0, 0.0), cTA = cRoof ? cross(cNo, cTD) : vec3(1.0, 0.0, 0.0);
		vec2 cSL = vec2(dot(cP, cTA), dot(cP, cTD));
		float cFw = max(max(fwidth(cUV.x), fwidth(cUV.y)), 1e-4);
		vec3 cc = alb;
		float cL = dot(cc, vec3(0.2126, 0.7152, 0.0722)), cMx = max(cc.r, max(cc.g, cc.b)), cMn = min(cc.r, min(cc.g, cc.b)), cS = (cMx - cMn) / max(cMx, 1e-4);
		float cRo = rgh, cMe = mtl, cFd = (1.0 - smoothstep(45.0, 150.0, length(VERTEX))) * clamp(detail, 0.0, 1.0);
		int cK = 0;   // 1 stone, 2 plaster, 3 wood, 4 tile, 5 thatch
		if (pane || cMe > 0.5 || e > 0.2 || cFd <= 0.0) cK = 0;
		else if (cMe > 0.1 && cMe < 0.35 && cRo > 0.4 && cRo < 0.72) cK = 4;
		else if (cMe < 0.1 && cRo > 0.94 && cS > 0.4) cK = 5;
		else if (cMe < 0.1 && cRo > 0.64 && cRo < 0.89 && cS > 0.4 && cc.r >= cc.g && cc.g >= cc.b) cK = 3;
		else if (cMe < 0.1 && cRo > 0.84 && cL > 0.4 && cS < 0.3) cK = 2;
		else if (cMe < 0.1 && cRo > 0.84 && cS < 0.36) cK = 1;
		if (cK == 1) {
			float sm = cF(cUV * 1.3 + cP.zx * 0.4), sg = cN(cUV * 17.0);
			cc *= (0.84 + 0.3 * sm) * (0.94 + 0.12 * sg);
			cc = mix(cc, cc * vec3(0.84, 0.94, 0.78), smoothstep(0.6, 0.86, cF(cUV * 0.5 + 4.0)) * 0.5);
			cc *= mix(0.78, 1.0, smoothstep(0.0, 1.6, cP.y));
			ksCH = (sm - 0.5) * 0.02 + sg * 0.003;
		} else if (cK == 2) {
			float mot = cF(cUV * 0.45 + 2.0), grain = cN(cUV * 31.0), trow = cN(vec2(cUV.x * 1.3 + cN(cUV * 0.7) * 2.0, cUV.y * 8.0));
			float streak = smoothstep(0.56, 0.9, cN(vec2(cUV.x * 3.1, cUV.y * 0.22 + cUV.x * 0.1)));
			cc *= (0.9 + 0.13 * mot) * (0.975 + 0.05 * grain) * (0.97 + 0.05 * trow);
			cc *= 1.0 - (cFlat ? 0.0 : 0.22 * streak + 0.14 * smoothstep(0.58, 0.88, cN(vec2(cUV.x * 8.0, cUV.y * 0.4))));
			cc = mix(cc, cc * vec3(0.87, 0.85, 0.79), smoothstep(0.52, 0.86, cF(cUV * 0.75 + 9.0)) * 0.55);
			cc = mix(cc, cc * vec3(0.82, 0.8, 0.75), (1.0 - smoothstep(0.0, 1.4, cP.y)) * 0.65);
			ksCH = grain * 0.0018 + trow * 0.003 + mot * 0.002;
		} else if (cK == 3) {
			vec2 w = cUV;
			float fk = clamp(1.0 - cFw * 28.0, 0.0, 1.0);
			float fib = mix(0.5, cN(vec2(w.x * 42.0 + cN(w * vec2(1.7, 0.5)) * 5.0, w.y * 1.4)), fk);
			float ring = 0.5 + 0.5 * sin((w.x * 16.0 + cF(w * vec2(1.2, 0.25)) * 7.0) * 3.14159);
			float board = ks_hash2(ivec2(int(floor(w.x / 0.26)), 4), 0u), knot = smoothstep(0.08, 0.0, length(vec2(fract(w.x / 0.26) - 0.5, fract(w.y / 1.7 + board) - 0.5) * vec2(0.26, 1.7))) * step(0.7, board);
			cc *= (0.78 + 0.28 * fib) * (0.9 + 0.16 * ring) * (0.9 + 0.18 * board);
			cc *= 1.0 - 0.45 * knot;
			ksCH = fib * 0.003 * fk + ring * 0.002 - knot * 0.004;
			ksCR = clamp(cRo + (fib - 0.5) * 0.14, 0.35, 1.0);
		} else if (cK == 4) {
			cc *= 0.88 + 0.22 * cF(cUV * 1.9);
			// kiln-fired: each tile its own grey, its lip worn pale, a fine grain
			vec2 tq = cRoof ? cSL * vec2(3.6, 4.4) : cUV * 4.0;
			cc *= 0.84 + 0.32 * ks_hash2(ivec2(floor(tq)), 3u);
			float grit = cN((cRoof ? cSL : cUV) * 38.0); cc *= 0.93 + 0.14 * grit; ksCR = clamp(cRo + (grit - 0.5) * 0.25, 0.3, 1.0); ksCH = grit * 0.0012;
			cc = mix(cc, cc * vec3(0.95, 1.05, 0.88) + vec3(0.008, 0.01, 0.004), smoothstep(0.62, 0.88, cF(cP.xz * 0.5)) * 0.4);
		} else if (cK == 5) {
			vec2 sl = cRoof ? cSL : cUV.yx;
			float stl = cN(vec2(sl.x * 55.0, sl.y * 2.5)), bund = cF(vec2(sl.x * 3.0, sl.y * 0.8));
			cc *= (0.68 + 0.46 * stl) * (0.84 + 0.3 * bund);
			ksCH = stl * 0.01 + bund * 0.006;
		}
		if (cK > 0) alb = mix(alb, cc, cFd);
		ksCH *= cFd;
	}
	if (detail > 1.0) {   // the stones, tiles and grain stand out of the surface (V6.2 normal_fragment_maps, KS_CASTLE)
		vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX), nn = NORMAL;
		vec3 r1 = cross(dpy, nn), r2 = cross(nn, dpx);
		float det = dot(dpx, r1);
		vec3 grad = sign(det) * (dFdx(ksCH) * r1 + dFdy(ksCH) * r2) * min(detail - 1.0, 1.0);
		vec3 nb = abs(det) * nn - grad; float nl = length(nb);
		if (nl > 1e-12) NORMAL = nb / nl;   // a sliver seen edge on has no slope: normalizing nothing gave stray black dots
	}
	if (!(dot(NORMAL, NORMAL) > 0.25)) NORMAL = vec3(0.0, 0.0, 1.0);   // (or not a number)
	ALBEDO = clamp(alb * (1.0 - 0.6 * min(1.0, e)), 0.0, 4.0);
	AO = clamp(COLOR.a, 0.0, 1.0);   // the hero's baked AO (capBakeAO; 1 on every other model)
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = ksCR >= 0.0 ? ksCR : clamp(rgh, 0.04, 1.0);
	float mx = max(alb.r, max(alb.g, alb.b)), mn = min(alb.r, min(alb.g, alb.b)), gild = mtl * smoothstep(0.35, 0.7, (mx - mn) / max(mx, 1e-3));   // gold, brass, bronze
	METALLIC = mix(mtl, 0.4, gild);   // as full mirrors they turn the green of the ground
	EMISSION = base * e * emit_gain + charge_col * charge * (0.1 + min(e, 2.0) * 0.32) + vec3(1.0, 0.35, 0.08) * heat * smoothstep(0.0, 1.0, UV.y) * 0.6;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	IRRADIANCE.rgb = mix(IRRADIANCE.rgb, vec3(dot(IRRADIANCE.rgb, vec3(0.3, 0.55, 0.15))), 0.5 * smoothstep(0.35, -0.5, wn.y));   // grass throws light up under the eaves, not green paint
	IRRADIANCE.rgb = mix(IRRADIANCE.rgb * 1.3, IRRADIANCE.rgb * 2.4 + vec3(0.44, 0.215, 0.095) * (0.62 - 0.38 * wn.y), ash);   // the shaded side keeps its shapes; in the fire realms the burning land lights it from below
	if (pane) {
		// rooms differ, lamps breathe, and now and then somebody walks past
		vec2 pu = vec2(abs(wn.x) > abs(wn.z) ? v_cp.z : v_cp.x, v_cp.y);
		float room = 0.35 + 0.75 * smoothstep(0.25, 0.7, ks_noise2(pu * 0.31 + floor(wn.xz * 2.0 + 0.5) * 7.0));
		float br = 0.93 + 0.07 * sin(TIME * 2.3 + pu.x * 0.7) * sin(TIME * 1.7 + pu.y);
		float who = 1.0 - 0.6 * smoothstep(0.80, 0.90, ks_noise2(vec2(pu.x * 0.8 - TIME * 0.35, floor(pu.y * 0.4) * 3.7)));
		ALBEDO = vec3(0.36, 0.25, 0.14);
		EMISSION += mix(vec3(1.0, 0.36, 0.09), vec3(1.0, 0.55, 0.20), room) * room * br * who * lamp * 1.5;
	}
	IRRADIANCE.rgb = mix(IRRADIANCE.rgb, vec3(dot(IRRADIANCE.rgb, vec3(0.3, 0.5, 0.2))) * vec3(1.35, 1.2, 1.05), gild * 0.85);   // ... and in shade they keep their own warm colour
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
