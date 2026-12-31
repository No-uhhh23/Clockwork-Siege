// Clockwork Siege: the land (V6.2's painted terrain grids, World._gridGeometry), surfaced from one drawn texture (ks_land).
// COLOR = painted ground colour (sRGB), UV.x = roughness, UV2.x = mud (0..1: trodden earth, camp grounds, shores).
// detail = 1 on the battlefield grid (scorch marks live there); the hills beyond get the same turf, earth and rock.
// style: 0 turf, 1 snow (drifts, sparkle, blue hollows), 2 burnt land (cracked crust, embers in the cracks).
shader_type spatial;
uniform float detail = 1.0;
uniform float water_y = -999.0;            // the ponds' level: their shores are wet and pebbly just above it, their beds just below
uniform vec4 ponds[6];                     // x, z, radius (0 = none): only their shores are shingle
uniform vec4 woods = vec4(0.0);            // the far hills' trees (linear) and how much of the land they cover
uniform vec3 wood2 = vec3(0.1);            // the second kind among them
uniform float puddles = 1.0;              // 0 = the hollows are dry (the opening story, where a low sun would turn one into a white patch)
uniform int style = 0;
uniform float fine = 1.0;                 // 0 on the lightest tiers: no close-up turf, no relief
uniform vec3 haze = vec3(0.5);             // the air over far land: the realm's fog, but it never swallows a mountain whole (the story takes full mist: haze_k.z = 1)
uniform vec3 haze_k = vec3(240.0, 1900.0, 0.62);   // where it begins, where it ends, the most there is
global uniform sampler2D ks_scorch : filter_linear;   // Ground.burn: char, heat (448 x 448 over -112..112)
varying vec3 v_w;
varying vec3 v_n;

#include "res://shaders/ks_noise.gdshaderinc"
#include "res://shaders/world/ks_land.gdshaderinc"

varying float v_cl;  // clouds' shadows
varying float v_sh;  // how near a pond's edge
varying vec3 v_g;   // the open land's colour: broad clouds, so a corner's worth is plenty

vec3 to_lin(vec3 cv) { cv = max(cv, vec3(0.0)); return mix(cv / 12.92, pow((cv + 0.055) / 1.055, vec3(2.4)), step(0.04045, cv)); }

void vertex() { v_g = vec3(0.0); v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; v_n = NORMAL; v_g = ks_land(to_lin(COLOR.rgb), v_w.xz); v_cl = ks_cloud(v_w.xz);
	v_sh = 0.0; if (detail > 0.5) for (int i = 0; i < 6; i++) if (ponds[i].z > 0.0) v_sh = max(v_sh, 1.0 - clamp((length(v_w.xz - ponds[i].xy) - ponds[i].z * 1.05) / 4.0, 0.0, 1.0));
}

#include "res://shaders/ks_cel.gdshaderinc"

float hgt(vec4 t, float mud) { return mix(style == 1 ? t.g * 0.35 : style == 2 ? t.g * 1.1 : t.r, t.g * 1.15 + t.b * 0.8, mud); }

void fragment() {
	vec3 c = to_lin(COLOR.rgb);   // (antialiased edges read a little past the triangle: to_lin never raises a negative number)
	vec2 p = v_w.xz; float gd = length(v_w - CAMERA_POSITION_WORLD), wet = 0.0, up = normalize(v_n).y;
	vec4 cl = texture(land_far, p * 0.031);                                      // clouds of 32 m: ragged edges, patches
	vec4 t2 = texture(land_far, vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) * 0.047 + 0.3);
	float nr = 1.0 - smoothstep(16.0, 70.0, gd);                                  // near: every tuft; far: the same turf four times as large
	vec2 q1 = p * 0.21, gx = dFdx(q1), gy = dFdy(q1); vec4 t1 = t2; if (fine > 0.0 && nr > 0.0) t1 = mix(t2, textureGrad(land_tex, q1, gx, gy), fine);
	vec4 t = mix(t2, mix(t1, t2, 0.25), nr);
	float mud = smoothstep(0.34, 0.54, UV2.x + ((cl.a - 0.5) * 0.85 + (t2.a - 0.5) * 0.45 + (t.r - 0.5) * 0.30) * smoothstep(0.05, 0.30, UV2.x));   // turf reaches in, tongues of earth reach out: no round stains
	float over = v_w.y - water_y, shore = v_sh > 0.0 ? smoothstep(0.55, 0.12, over + (cl.a - 0.5) * 0.5 + (t.g - 0.5) * 0.2) * smoothstep(0.0, 0.6, v_sh + (t2.a - 0.5) * 0.5) : 0.0; if (style == 0) mud = max(mud, shore);
	if (style == 1) mud = smoothstep(0.45, 0.8, UV2.x + (cl.a - 0.5) * 0.35 + (t.g - 0.5) * 0.3) * 0.85;

	// open land
	vec3 g = max(v_g, vec3(0.0)), em = vec3(0.0); float rough = UV.x;
	if (style == 0) { g *= mix(0.52, 1.42, t.r); g = mix(g, land_dry * (0.6 + 0.7 * t.r), smoothstep(0.62, 0.95, t.r) * 0.16); }
	else if (style == 1) {
		float dr = sin(p.x * 0.34 + p.y * 0.21 + cl.a * 9.0) * 0.5 + 0.5;       // long wind drifts
		g *= mix(vec3(0.80, 0.87, 0.97), vec3(1.05), clamp(dr * 0.6 + t.g * 0.5, 0.0, 1.0));
	} else {   // slag and grey ash, blown into long drifts that lie in the lee of things
		vec4 dr = texture(land_far, vec2(p.x * 0.9 + p.y * 0.43, (p.y * 0.9 - p.x * 0.43) * 3.4) * 0.011 + cl.a * 0.05);
		float ash = smoothstep(0.46, 0.74, dr.a * 0.75 + cl.a * 0.25 + (t.g - 0.5) * 0.10) * smoothstep(0.80, 0.95, up) * smoothstep(150.0, 30.0, gd);
		g *= mix(0.40, 1.45, t.g); g = mix(g, vec3(0.17, 0.165, 0.175) * mix(0.75, 1.1, t.g), ash * 0.5);
	}

	// trodden earth: clods, crust, puddles in the hollows, stones
	vec3 base = mix(c * vec3(0.8, 0.68, 0.55), style == 2 ? vec3(0.05, 0.036, 0.03) : style == 1 ? vec3(0.16, 0.125, 0.1) : vec3(0.15, 0.095, 0.055), 0.6);
	vec3 mc = base * mix(0.5, 1.55, t.g) * (0.8 + 0.4 * cl.a);
	// puddles lie in the low spots: a dark soaked margin, then a film of water with the crumbs of earth still standing in it
	float ph = cl.a + (t2.g - 0.5) * 0.16 + (t1.g - 0.5) * 0.10 * nr, damp = smoothstep(0.36, 0.26, ph) * mud * puddles * (style == 2 ? 0.0 : 1.0);
	mc *= 1.0 - 0.42 * damp; damp = max(damp, shore * smoothstep(0.30, 0.05, over));
	float pud = smoothstep(0.255, 0.235, ph) * mud * puddles * (style == 2 ? 0.0 : 1.0);
	mc = mix(mc, base * 0.20, pud * 0.9);
	g = mix(g, mc, mud);
	float st = t1.b * nr * mix(0.25, 1.0 + shore, mud) * (1.0 - pud); if (style == 1) st *= mud;
	g = mix(g, land_rock * 1.5 * t1.b, smoothstep(0.1, 0.3, st));
	if (shore > 0.0 && style == 0) {   // a shingle of round pebbles, darker where the water has been
		float pb = max(texture(land_far, p * 0.52).b, texture(land_far, p.yx * 0.83 + 0.4).b * 0.8); vec3 pc = land_rock * mix(vec3(1.5, 1.35, 1.1), vec3(0.85, 1.0, 1.15), t1.a) * pb * 1.7;
		g = mix(g, pc, smoothstep(0.12, 0.3, pb) * shore * smoothstep(60.0, 25.0, gd)); g *= mix(1.0, 0.52, smoothstep(0.16, 0.02, over) * shore);
	}
	wet = pud;

	// the castle's court: raked gravel in rings, held by a kerb of set stones, no two as wide, some sunk under the turf
	float cr = length(p);
	if (detail > 0.5 && cr < 19.0) {
		float ed = cr + (cl.a - 0.5) * 0.5, in_c = smoothstep(16.0, 15.8, cr), lum = style == 2 ? 0.2 : 1.0; vec3 sand = mix(land_rock, vec3(0.50, 0.42, 0.31), 0.62) * lum;
		if (style == 1) sand = vec3(0.50, 0.55, 0.62); else if (style == 2) sand = land_rock * 2.6;
		float fr = clamp(1.2 - fwidth(cr) * 5.0, 0.0, 1.0), rk = cr * 17.0 + 0.4 * sin(atan(p.y, p.x) * 24.0), rake = sin(rk) * 0.5 + 0.5;
		vec3 gv = sand * mix(0.78, 1.16, t.g * 0.6 + t2.g * 0.4) * mix(1.0, mix(0.62, 1.12, smoothstep(0.05, 0.75, rake)), fr) * (0.9 + 0.2 * cl.a); gv = mix(gv, mc, smoothstep(0.55, 0.75, cl.a * 0.6 + t2.g * 0.4) * 0.35);
		g = mix(g, gv, in_c); wet *= 1.0 - in_c; damp *= 1.0 - in_c;
		vec2 rd = p / max(cr, 0.1) * cos(rk) * 0.42 * fr * in_c; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-rd.x, 0.0, -rd.y, 0.0)).xyz);   // real furrows: the sun picks out one side of each
		float aw = atan(p.y, p.x), an = aw * 124.0 / 6.2831853 + 0.17 * sin(aw * 53.0) + 0.16 * sin(aw * 37.0 + 1.0), id = floor(an), k = ks_hash2(ivec2(int(id) + 300, 7), 3u); vec2 q = vec2(fract(an) - 0.5, (cr - 16.25 - (k - 0.5) * 0.22) / mix(0.62, 0.92, fract(k * 7.3)));
		q += (t.rg - 0.5) * 0.10; float dq = length(max(abs(q) - vec2(0.34, 0.30), 0.0)), aa = clamp(fwidth(cr) * 1.6, 0.02, 0.5), ks = (1.0 - smoothstep(0.13 - aa * 0.5, 0.13 + aa * 0.5, dq)) * (1.0 - smoothstep(0.52, 0.62, cl.a * 0.55 + k * 0.45) * 0.85), band = smoothstep(0.62, 0.40, abs(cr - 16.25));
		g = mix(g, g * 0.45, band * (1.0 - ks) * 0.9); g = mix(g, land_rock * (style == 2 ? 0.9 : 1.35) * mix(0.72, 1.2, k) * mix(0.7, 1.25, t.g) * (1.0 - 0.35 * smoothstep(0.03, 0.13, dq)), ks * band);
	}

	// a steep slope sheds its cover: ledges of rock
	float sl = 0.0;
	if (up < 0.92) {
		// (each picture is laid on from the side it faces, so a cliff shows ledges and cracks, not streaks)
		vec3 rw = v_n * v_n; rw /= rw.x + rw.y + rw.z; const float S1 = 0.034, S2 = 0.0093;
		vec4 r1 = texture(land_far, v_w.zy * S1) * rw.x + texture(land_far, v_w.xz * S1) * rw.y + texture(land_far, v_w.xy * S1) * rw.z;
		vec4 r2 = texture(land_far, v_w.zy * S2 + 0.4) * rw.x + texture(land_far, v_w.xz * S2 + 0.4) * rw.y + texture(land_far, v_w.xy * S2 + 0.4) * rw.z;
		// beds of stone: thick ones and thin ones, broken along their length; from afar they melt into one face (even stripes looked like a zebra's)
		float lv = v_w.y * 0.021 + (r2.a - 0.5) * 0.30, led = mix(texture(land_far, vec2(lv, (v_w.x + v_w.z) * 0.0016)).a, texture(land_far, vec2(lv * 3.7, (v_w.x - v_w.z) * 0.004 + 0.5)).g, 0.45);
		led = mix(smoothstep(0.30, 0.70, led + (r1.g - 0.5) * 0.2), 0.55, smoothstep(180.0, 700.0, gd) * 0.7); sl = smoothstep(0.80, 0.68, up + (r2.a - 0.5) * 0.3 + (r1.g - 0.5) * 0.16);
		vec3 rc = land_rock * mix(0.40, 1.35, r1.g * 0.55 + r2.g * 0.45) * mix(0.62, 1.12, led) * mix(0.8, 1.15, r2.r);
		rc = mix(rc, v_g, smoothstep(0.62, 0.9, led * 0.55 + r1.a * 0.35 + up * 0.35) * (style == 1 ? 0.80 : 0.5) * smoothstep(0.35, 0.72, up + (r2.g - 0.5) * 0.3));   // snow or turf holds on along the ledges
		g = mix(g, rc, sl);
		vec3 rn = normalize(mix(v_n, normalize(vec3(v_n.x, 0.25, v_n.z)), 0.5) + vec3(r2.a - 0.5, (led - 0.45) * 0.9, r1.a - 0.5) * vec3(1.3, 1.0, 1.3));
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(rn, 0.0)).xyz, sl * 0.8));
	}

	// the hills beyond the banners carry woods: crowns by the thousand, thick in the folds, thinning out toward the tops
	float wood = 0.0;
	if (woods.w > 0.0 && gd > 150.0) {
		vec4 w1 = texture(land_far, p * 0.0017), w2 = texture(land_far, p.yx * 0.0029 + 0.3), w3 = texture(land_far, p * 0.00061 + 0.17), w4 = texture(land_far, p * 0.0105);
		float cr1 = max(max(w1.b, w2.b), w4.g * 0.55), wd = smoothstep(0.66 - woods.w * 0.42, 0.74 - woods.w * 0.42, (cr1 - 0.35) * 0.16 + (w4.r - 0.5) * 0.14 + w3.a * 0.55 + w1.a * 0.30 + (w4.a - 0.5) * 0.18 + (1.0 - up) * 0.25) * smoothstep(150.0, 330.0, gd) * smoothstep(0.50, 0.70, up);
		vec3 wc = mix(woods.rgb, wood2, smoothstep(0.42, 0.62, w2.a * 0.6 + w4.r * 0.4)); wc *= mix(0.40, 1.55, clamp(cr1 * 0.8 + (w4.r - 0.5) * 0.9 + (w1.r - 0.5) * 0.4, 0.0, 1.0));
		g = mix(g, wc, wd * 0.94); wood = wd;
	}

	// relief: the same heights as a normal, fading out before it can shimmer
	float fb = (1.0 - smoothstep(10.0, 34.0, gd));
	if (fine > 0.0 && fb > 0.0) {
		const float EPS = 0.03; float h0 = hgt(t1, mud), hx = hgt(textureGrad(land_far, q1 + vec2(EPS * 0.21, 0.0), gx, gy), mud), hz = hgt(textureGrad(land_far, q1 + vec2(0.0, EPS * 0.21), gx, gy), mud);
		vec3 dn = vec3(h0 - hx, 0.0, h0 - hz) / EPS * mix(style == 0 ? 0.022 : 0.03, 0.045, mud) * fb * fine * (1.0 - pud);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dn, 0.0)).xyz);
	}

	if (style == 1 && gd < 34.0) {   // snow crystals catch the sun, a few at a time as you move
		ivec2 cell = ivec2(floor(p * 26.0)); float h = ks_hash2(cell, 5u); vec3 V = normalize(CAMERA_POSITION_WORLD - v_w);
		float tw = fract(h * 91.0 + dot(V, vec3(7.0, 3.0, 9.0))), dd = length(fract(p * 26.0) - 0.5);
		em += vec3(1.0, 1.05, 1.15) * step(0.965, h) * smoothstep(0.93, 1.0, tw) * smoothstep(0.42, 0.1, dd) * (1.0 - smoothstep(12.0, 34.0, gd)) * (1.0 - mud) * 1.6;
	}
	if (style == 2) {   // the crust is split; here and there it still burns below
		float ck = smoothstep(0.30, 0.12, mix(t2.g, t1.g, nr * 0.75)), hot = smoothstep(0.6, 0.82, cl.a) * (0.65 + 0.35 * sin(TIME * 0.8 + cl.a * 40.0 + p.x * 0.2));
		em += vec3(2.4, 0.5, 0.06) * ck * hot * 0.75 * (1.0 - sl); g *= 1.0 - 0.6 * ck;
	}
	if (detail > 0.5 && abs(p.x) < 111.5 && abs(p.y) < 111.5) {   // batch 47: scorched earth, a ragged black burn with grey ash and embers while hot
		vec2 sc = texture(ks_scorch, p / 224.0 + 0.5).rg;
		if (sc.r > 0.012) {
			float nb = cl.a * 0.5 + t.g * 0.5, nf = t1.g;
			float q = sc.r * 1.15 + (nb - 0.5) * 0.75 + (nf - 0.5) * 0.4, on = smoothstep(0.0, 0.2, sc.r);
			float ch = smoothstep(0.24, 0.7, q) * on, dry = smoothstep(0.02, 0.34, q) * on;   // straw at the rim, char inside, paler ash where it burnt out
			vec3 ash = mix(vec3(0.105, 0.078, 0.058) * (0.55 + 0.9 * nf), vec3(0.27, 0.25, 0.225), smoothstep(0.42, 0.72, nb * 0.6 + nf * 0.4) * 0.75);
			float lg = dot(g, vec3(0.3, 0.59, 0.11)); ash *= min(1.0, 0.7 * lg / max(dot(ash, vec3(0.3, 0.59, 0.11)), 0.001));   // never paler than the ground it lies on
			if (style != 2) g = mix(g, vec3(1.15, 0.86, 0.42) * lg * (0.6 + 0.4 * nf), dry * 0.7);
			g = mix(g, ash, ch * 0.86); wet *= 1.0 - ch;
			em += vec3(2.3, 0.5, 0.05) * sc.g * ch * smoothstep(0.34, 0.14, t1.g) * (0.65 + 0.35 * sin(TIME * 3.0 + nb * 20.0)) * 1.4;
		}
	}
	if (wet > 0.01) {   // a puddle holds the sky
		vec3 V = normalize(CAMERA_POSITION_WORLD - v_w); float fr = 0.06 + 0.94 * pow(1.0 - clamp(V.y, 0.0, 1.0), 4.0);
		em += ks_ambient(reflect(-V, vec3(0.0, 1.0, 0.0))) * 0.42 * fr * wet;
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, wet));
	}
	FOG = vec4(haze, min(clamp((gd - haze_k.x) / (haze_k.y - haze_k.x), 0.0, 1.0), haze_k.z) * (1.0 - 0.45 * wood));   // (trees stay darker than the fields through the same air)
	EMISSION = em;
	ALBEDO = max(g, vec3(0.0)) * v_cl;
	ROUGHNESS = mix(mix(clamp(rough, 0.04, 1.0), 0.45, damp * 0.7), 0.08, wet);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
