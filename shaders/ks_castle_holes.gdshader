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

// Each castle surface is told apart by its finish (roughness / metal / colour) and gets its own painted surface map (assets/fx/castle_surf.webp,
// made by tools/world/castle_surf.py), laid on the face's own plane: troweled lime plaster, split granite, planed timber, kiln-fired tile and
// hammered metal; thatch stays procedural. The map is read twice, once at its own size and once far larger, so it never shows as a repeat, and
// its mipmaps keep it calm at any distance (the noise it replaced could not be filtered and cost more). Fades out 60-170 m, off on lite.
#include "res://shaders/ks_noise.gdshaderinc"
uniform sampler2DArray surf : filter_linear_mipmap, repeat_enable;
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
	bool limed = false;   // ash realms' sooty plaster is still plaster
	if (ash > 0.5) {   // the plaster (FIN.plaster #ebe6dc) and roof tiles (FIN.tile #2f3740) the stage was built with, at any shade
		vec3 cs = COLOR.rgb, Ps = vec3(0.9216, 0.902, 0.8627), Ts = vec3(0.1843, 0.2157, 0.251);
		float kp = dot(cs, Ps) / dot(Ps, Ps), kt = dot(cs, Ts) / dot(Ts, Ts);
		if (mtl < 0.05 && rgh > 0.8 && kp > 0.74 && length(cs - kp * Ps) < 0.012) { base = srgb_to_linear(clamp(kp * vec3(0.30, 0.275, 0.25), 0.0, 1.0)); limed = true; }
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
	float ksCR = -1.0;
	vec3 alb = base;
	{
		vec3 cP = v_cp, cNo = cross(dFdx(v_cp), dFdy(v_cp));
		cNo = cNo / max(length(cNo), 1e-8); if (cNo.y < 0.0) cNo = -cNo;
		bool cFlat = cNo.y > 0.92, cRoof = cNo.y > 0.28 && !cFlat;
		// (a wall at exactly 45 degrees must not flip between the two planes from one pixel to the next: that was the speckle on the turrets)
		vec2 cUV = cFlat ? cP.xz : (abs(cNo.x) > abs(cNo.z) * 1.06 ? vec2(cP.z, cP.y) : vec2(cP.x, cP.y));
		vec3 cTD = cRoof ? normalize(vec3(0.0, -1.0, 0.0) + cNo * cNo.y) : vec3(0.0, -1.0, 0.0), cTA = cRoof ? cross(cNo, cTD) : vec3(1.0, 0.0, 0.0);
		vec2 cSL = vec2(dot(cP, cTA), dot(cP, cTD));
		vec3 cc = alb;
		float cL = dot(cc, vec3(0.2126, 0.7152, 0.0722)), cMx = max(cc.r, max(cc.g, cc.b)), cMn = min(cc.r, min(cc.g, cc.b)), cS = (cMx - cMn) / max(cMx, 1e-4);
		float cRo = rgh, cMe = mtl, cFd = (1.0 - smoothstep(60.0, 170.0, length(VERTEX))) * clamp(detail, 0.0, 1.0);
		int cK = 0;   // 1 stone, 2 plaster, 3 wood, 4 tile, 5 thatch, 6 metal
		if (pane || e > (cMe > 0.5 ? 0.2 : 0.05) || cFd <= 0.0) cK = 0;   // (the banners are cloth: all of them glow a little)
		else if (cMe > 0.5) cK = cS > 0.45 ? 6 : 0;   // gold, brass, bronze (iron and steel stay as modelled)
		else if (cMe > 0.1 && cMe < 0.35 && cRo > 0.4 && cRo < 0.72) cK = 4;
		else if (cMe < 0.1 && cRo > 0.94 && cS > 0.4) cK = 5;
		else if (cMe < 0.1 && cRo > 0.64 && cRo < 0.89 && cS > 0.4 && cc.r >= cc.g && cc.g >= cc.b) cK = 3;
		else if (limed || (cMe < 0.1 && cRo > 0.84 && cL > 0.4 && cS < 0.3)) cK = 2;
		else if (cMe < 0.1 && cRo > 0.84 && cS < 0.36) cK = 1;
		if (cK == 5) {
			vec2 sl = cRoof ? cSL : cUV.yx;
			float stl = cN(vec2(sl.x * 55.0, sl.y * 2.5)), bund = cF(vec2(sl.x * 3.0, sl.y * 0.8));
			cc *= (0.68 + 0.46 * stl) * (0.84 + 0.3 * bund);
		} else if (cK > 0) {
			// q: where on the map; big: how much larger the second look at it is; bump: how deep the relief reads
			vec2 q = cUV * 0.25, big = vec2(0.23, 0.19); float bump = 1.0, layer = 0.0, rib = 0.0;
			if (cK == 1) { q = cUV * 0.5; layer = 1.0; bump = 0.8; }
			else if (cK == 2) { big = vec2(0.9, 0.085); bump = 1.25; }   // drawn long: where rain has run down the wall
			else if (cK == 3) { q = cUV * vec2(0.8333, 0.2083); big = vec2(0.31, 0.27); layer = 2.0; bump = own_space ? 1.0 : 0.4; }
			else if (cK == 4) { q = cRoof ? cSL : cUV; big = vec2(0.17, 0.13); layer = 3.0; bump = 0.8; }
			else { q = cUV * 1.6667; big = vec2(0.21, 0.27); layer = 4.0; bump = 0.7; }
			vec2 qx = dFdx(q), qy = dFdy(q);
			vec4 t = textureGrad(surf, vec3(q, layer), qx, qy);
			vec4 T = textureGrad(surf, vec3(q * big + 0.37, layer), qx * big, qy * big);
			float tone = t.b * 2.0 - 1.0, wide = T.b * 2.0 - 1.0;
			if (cK == 1) {
				cc *= 1.0 + 0.62 * tone + 0.55 * wide;
				cc = mix(cc, cc * vec3(0.86, 0.95, 0.78), smoothstep(0.05, 0.35, wide - 0.25 * tone) * 0.45);   // moss
				cc *= mix(0.78, 1.0, smoothstep(0.0, 1.6, cP.y));
				ksCR = clamp(cRo - 0.25 * tone, 0.5, 1.0);
			} else if (cK == 2) {
				// the model shades each storey under its eaves and at its foot (1 in the middle of the wall, 0.6 at the ends): that shade is
				// drawn deeper and warmer, and the rain marks gather in it. From afar the fine relief melts away, so the broad patches carry the wall.
				float far = smoothstep(14.0, 45.0, length(VERTEX));
				float sh = limed || cRo < 0.89 ? 0.0 : clamp((1.0 - cL / 0.785) * 2.5, 0.0, 1.0);
				cc *= mix(vec3(0.65, 0.625, 0.57), vec3(0.68, 0.65, 0.59), far);   // (pure white burnt out in the sun and took every trace of the trowel with it)
				cc *= mix(vec3(1.0), mix(vec3(0.70, 0.655, 0.60), vec3(0.50, 0.46, 0.42), far), sh);
				if (!own_space && cNo.y < 0.2 && max(abs(cNo.x), abs(cNo.z)) > 0.995) {   // (the outer wall has pillars of its own) the timber frame under the lime: shallow pillars, and each bay between them limed on its own day
					float pu = cUV.x / 1.12 + 0.5, pd = (fract(pu) - 0.5) * 1.12, pa = abs(pd), aa = fwidth(cUV.x) * 0.75;
					float edge = smoothstep(0.095 - aa, 0.105, pa) * (1.0 - smoothstep(0.135, 0.145 + aa, pa));
					rib = -sign(pd) * edge;
					cc *= 1.0 - mix(0.28, 0.46, far) * (detail > 1.0 ? 1.0 : 0.4) * smoothstep(0.12, 0.14 + aa, pa) * (1.0 - smoothstep(0.14, 0.34, pa));   // shade gathers beside a pillar
					cc *= 1.0 + mix(0.06, 0.16, far) * (1.0 - smoothstep(0.10, 0.12 + aa, pa));
					if (pa > 0.12) cc *= 0.90 + 0.14 * ks_hash2(ivec2(int(floor(pu + 0.5)), int(floor(cP.y / 3.0))), 5u);
				}
				cc *= 1.0 + mix(0.46, 0.62, far) * tone;
				float run = cFlat ? 0.0 : smoothstep(0.02, -0.40, wide + 0.25 * tone - 0.16 * sh) * (detail > 1.0 ? 1.0 : 0.5);   // (without the relief the marks stand alone and read as stripes)
				cc *= mix(vec3(1.0), mix(vec3(0.86, 0.845, 0.81), vec3(0.74, 0.70, 0.64), max(sh, far * 0.45)), run);
				cc = mix(cc, cc * vec3(0.80, 0.77, 0.70), (1.0 - smoothstep(0.0, 1.5, cP.y + 1.2 * tone)) * 0.7);   // splashed earth at its foot
				bump *= 1.0 + 0.9 * far;
				ksCR = clamp(cRo - 0.35 * tone, 0.55, 1.0);
			} else if (cK == 3) {
				cc *= 1.0 + (own_space ? 1.1 : 0.5) * tone + 0.45 * wide;   // (the castle's beams lie as often as they stand: a strong grain would run across them)
				ksCR = clamp(cRo - 0.5 * tone, 0.35, 1.0);
			} else if (cK == 4) {
				// smoked tile (ibushi): silvery, each patch of the kiln its own shade; near black it hid its own shapes
				float slate = 1.0 - smoothstep(0.52, 0.66, cS);   // (golden and glazed green roofs keep their colour)
				cc = mix(cc, mix(cc, vec3(cL), 0.35) * mix(1.75, 1.3, ash), slate);
				cc *= 1.0 + 0.75 * tone + mix(0.7, 1.5, slate) * wide;
				cc *= mix(vec3(1.0), vec3(1.14, 1.0, 0.86), smoothstep(-0.05, -0.35, wide));
				cc = mix(cc, cc * vec3(0.95, 1.05, 0.88) + vec3(0.008, 0.01, 0.004), smoothstep(0.1, 0.5, wide) * 0.4);   // lichen
				ksCR = clamp(cRo - 0.6 * tone, 0.3, 1.0);
			} else {
				cc *= 1.0 + 0.5 * tone + 0.35 * wide;
				ksCR = clamp(cRo - 0.6 * tone + 0.25 * (1.0 - t.a), 0.12, 1.0);
			}
			cc *= mix(0.35, 1.0, t.a);
			if (detail > 1.0) {   // the relief stands out of the surface: tilt the normal against the map's slope, along the map's own axes on screen
				vec3 r1 = cross(dFdy(VERTEX), NORMAL), r2 = cross(NORMAL, dFdx(VERTEX));
				float det = dot(dFdx(VERTEX), r1);
				vec3 gu = r1 * qx.x + r2 * qy.x, gv = r1 * qx.y + r2 * qy.y;
				vec2 sl = (t.rg * 2.0 - 1.0) * bump * cFd * min(detail - 1.0, 1.0) * sign(det);
				sl.x += rib * 1.1 * cFd * sign(det);
				vec3 nb = NORMAL - gu * sl.x / max(length(gu), 1e-9) - gv * sl.y / max(length(gv), 1e-9);
				float nl = length(nb); if (nl > 1e-6) NORMAL = nb / nl;   // a sliver seen edge on has no slope: normalizing nothing gave stray black dots
			}
		}
		// the yard's clipped pines and cherry trees: tufts of needles or blossom instead of a smooth green pill, ragged at the edge
		bool pine = cMe < 0.1 && cRo > 0.885 && cc.g > cc.r * 1.6 && cc.g > cc.b * 1.3 && e < 0.01;
		if (cFd > 0.0 && (pine || (cMe < 0.1 && cRo > 0.84 && e > 0.04 && e < 0.17 && cc.b > cc.g * 1.2 && cc.r > cc.b * 1.15 && cL > 0.25))) {
			vec3 q = cP * 13.0, on = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, s1 = normalize(cross(on, vec3(0.31, 0.12, 0.94))), s2 = cross(on, s1);
			float t = ks_noise3(q), fine = ks_noise3(cP * (pine ? vec3(52.0, 24.0, 52.0) : vec3(38.0))), tuft = t * 0.62 + fine * 0.38;
			float tx = ks_noise3(q + s1 * 0.45) - t, ty = ks_noise3(q + s2 * 0.45) - t;
			if (!IN_SHADOW_PASS && dot(NORMAL, normalize(VIEW)) < (tuft - 0.30) * 0.85 * cFd) discard;
			vec3 nb = on - (s1 * tx + s2 * ty) * 2.0 * cFd;
			NORMAL = normalize((VIEW_MATRIX * vec4(nb, 0.0)).xyz);
			cc *= mix(pine ? 0.3 : 0.62, 1.5, smoothstep(0.22, 0.75, tuft)); if (pine) cc = mix(cc, vec3(cL), 0.22) * mix(vec3(1.15, 0.78, 0.7), vec3(1.9, 1.0, 0.55), smoothstep(0.42, 0.8, tuft));   // new needles are yellower
			alb = mix(alb, cc, cFd); ksCR = 0.95;
		}
		if (cK > 0) alb = mix(alb, max(cc, vec3(0.0)), cFd);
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
