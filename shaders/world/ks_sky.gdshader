// Clockwork Siege: the sky. A three-stop gradient, the sun or the moon, stars, heaped clouds standing round the horizon (cloud_bank.png,
// tools/world/cloud_bank_tex.py), clouds drifting overhead (cloud_deck.png: seen from below,
// tools/world/cloud_deck_tex.py) and wisps of ice high above those (cloud_wisps.png, tools/world/cloud_wisps_tex.py). The first two are
// pictures of real blocks of cloud lit from several sides, so every realm's own sun lights them.
// clouds.png (tools/world/cloud_tex.py) is the noise that frays edges and says where the weather is. Every realm has its own weather (World.SKY). The cubemap pass is what metal and lacquer reflect and stays V6.2's studio sky.
shader_type sky;
uniform vec3 c_top;
uniform vec3 c_mid = vec3(0.4, 0.6, 0.8);  // a third of the way up; mid_k = how much it shows
uniform float mid_k = 0.0;
uniform vec3 c_hor;
uniform vec3 c_env_hor = vec3(0.5);   // sky.horizon (linear): R.buildEnv's horizon; the visible dome uses the fog colour (c_hor)
uniform vec3 c_sun;
uniform vec3 c_bot = vec3(0.11, 0.19, 0.09);   // sky.ground (linear): the lower half of V6.2's reflection map
uniform vec3 sun_dir = vec3(0.45, 0.62, 0.35);
uniform float night = 0.0;   // 0 day .. 1 night: the opening story fades between them, realms are one or the other
uniform float ember = 1.0;   // the burning country's red glow along a night's horizon
uniform float detail = 2.0;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud_deck : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud_wisps : repeat_enable, filter_linear_mipmap;
uniform vec4 weather = vec4(0.6, 0.2, 0.3, 0.5);      // the clouds overhead: size (smaller = bigger clouds), how much stays clear, softness of the edge; how thick the wisps are
uniform sampler2D cloud_bank : repeat_enable, filter_linear_mipmap;
uniform vec3 bank = vec3(1.0, 1.0, 0.0);              // how tall the heaped clouds stand, how solid, turned how far round
uniform float high_k = 0.9;                            // how solid the clouds overhead are
uniform vec2 weather_at = vec2(0.0);                  // where in the picture this realm lies
uniform vec3 cloud_lit = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_dark = vec3(0.45, 0.55, 0.7);
uniform vec3 cloud_glow = vec3(0.0);                  // light from below (fire), strongest near the horizon
uniform float veil = 0.0;                             // the sun behind haze
uniform vec3 c_moon = vec3(0.75, 0.82, 1.0);
uniform float murk = 0.0;                             // driving snow: the vault itself goes pale, most of all low down
uniform float closed = 0.0;                           // bad weather: a low grey deck draws shut over all of it (KsWeather)
uniform float moon_r = 0.042;                         // its half width, radians

float h1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }

void sky() {
	vec3 d = EYEDIR; float y = d.y, yp = max(y, 0.0); vec3 sn = normalize(sun_dir); float sd = max(dot(d, sn), 0.0);
	if (AT_CUBEMAP_PASS) {	// what metal and lacquer reflect (and the sky light): V6.2's procedural studio sky (R.buildEnv, game.js 6318)
		vec3 e = y > 0.0 ? mix(c_env_hor, c_top, pow(y, 0.6)) : mix(c_env_hor, c_bot, pow(-y, 0.4));
		e += c_sun * (pow(sd, 64.0) * 6.0 + pow(sd, 6.0) * 0.6);
		e += vec3(0.8) * smoothstep(0.92, 0.99, 1.0 - abs(d.x)) * smoothstep(0.1, 0.4, y);
		COLOR = e;   // (no night dimming: V6.2's env map has none)
	} else {
		vec3 c = mix(c_hor, c_top, 1.0 - exp(-yp * 3.6));
		c = mix(c, c_mid, mid_k * smoothstep(0.0, 0.16, yp) * (1.0 - smoothstep(0.2, 0.62, yp)));
		c += c_hor * 0.10 * exp(-yp * 16.0);
		if (y < 0.0) c = mix(c, c_hor, smoothstep(0.0, -0.06, y));
		// the sun: a small hot disc in a wide warm glow
		float day = 1.0 - night, disc = smoothstep(mix(0.99962, 0.9970, veil), mix(0.99990, 0.99995, veil), sd);   // no hard rim: it burns out at its heart, and behind haze it is only the brightest place in it
		c += c_sun * ((disc * 9.0 + pow(sd, 1400.0) * 3.0) * (1.0 - veil * 0.90) * day + (pow(sd, 180.0) * (0.55 + veil * 0.5) + pow(sd, 24.0) * 0.30 + pow(sd, 4.0) * 0.12) * (1.0 - night * 0.6));
		if (night > 0.01) {
			for (int k = 0; k < 2; k++) {   // stars in two sizes, thicker along a pale band across the sky
				vec3 q = d * (k == 0 ? 150.0 : 330.0), qi = floor(q), qf = fract(q) - 0.5; float r = h1(qi), band = exp(-pow(dot(d, vec3(0.55, 0.35, -0.76)) * 4.0, 2.0));
				vec3 off = vec3(h1(qi + 1.3), h1(qi + 2.7), h1(qi + 4.1)) - 0.5;
				float st = step((k == 0 ? 0.978 : 0.975) - band * 0.025, r) * smoothstep(0.17, 0.02, length(qf - off * 0.6)) * smoothstep(0.03, 0.3, y) * night * night;
				c += mix(vec3(1.0, 0.85, 0.7), vec3(0.75, 0.87, 1.0), off.x + 0.5) * st * (k == 0 ? 1.0 : 0.45) * (0.65 + 0.35 * sin(TIME * 2.0 + r * 4000.0));
				if (k == 1) c += c_moon * band * 0.022 * night * smoothstep(0.0, 0.4, y) * (0.4 + textureLod(clouds, d.xz * 0.4, 1.0).r);
			}
			c += vec3(0.9, 0.25, 0.05) * pow(1.0 - clamp(y * 3.0, 0.0, 1.0), 3.0) * 0.35 * ember * night;
			// the moon, with its seas, in a soft ring of light
			vec3 mx = normalize(cross(vec3(0.0, 1.0, 0.0), sn)), my = cross(sn, mx); vec2 m = vec2(dot(d, mx), dot(d, my)) / moon_r; float ml = length(m);
			if (sd > 0.5) {
				if (ml < 1.05) {
					float limb = sqrt(max(0.0, 1.0 - ml * ml)), sea = textureLod(clouds, m * 0.09 + 0.62, 1.0).r * 0.7 + textureLod(clouds, m * 0.05 + 0.2, 2.0).g * 0.3;
					c = mix(c, c_moon * (0.75 + 0.45 * limb) * mix(0.52, 1.12, smoothstep(0.32, 0.62, sea)), smoothstep(1.03, 0.98, ml) * night);
				}
				c += c_moon * (0.16 * exp(-max(ml - 1.0, 0.0) * 1.1) + 0.05 * exp(-ml * 0.22)) * night * step(1.0, ml + 0.03);
			}
		}
		if (y > -0.02) {
			float px = length(fwidth(d)); vec3 far = c, shady = mix(cloud_dark, vec3(dot(cloud_dark, vec3(0.3, 0.6, 0.1))), 0.35);   // how much sky one pixel sees; the bare sky, which distance mixes into every cloud; their shaded side
			// overhead: a low dome, so straight up and near the horizon are at much the same scale and nothing rushes at him out of one point
			vec2 dome = d.xz / (y + 0.42), sv = sn.xz / max(length(sn.xz), 0.01); float rise = smoothstep(0.0, 0.16, y), air = 0.60 * exp(-yp * 7.0), spread = px / (y + 0.42);
			vec2 wp = dome * 0.42 + weather_at.yx + TIME * vec2(0.00022, 0.00006);
			float wisp = textureLod(cloud_wisps, wp, max(log2(spread * 0.42 * 2048.0), 0.0)).r * weather.w * rise;
			c = mix(c, mix(cloud_lit, far, air) + c_sun * (pow(sd, 6.0) * 0.35 + pow(sd, 60.0) * 0.5) * (1.0 - night * 0.7) + cloud_glow * 0.25, wisp * 0.85);
			vec2 cp = dome * weather.x + weather_at + TIME * vec2(0.0011, 0.0005);
			vec4 k = textureLod(cloud_deck, cp, max(log2(spread * weather.x * 2048.0) - 0.3, 0.0));
			float where = textureLod(clouds, cp * 0.37 + 0.6, 1.0).a, fray = textureLod(clouds, cp * 3.1 - TIME * 0.0007, 0.0).g;   // where the weather is (no two tiles of it alike); edges that fray and slowly change
			float clear = weather.y + (0.5 - where) * 0.5, cov = smoothstep(clear, clear + weather.z, k.a - (1.0 - fray) * 0.10) * rise;
			if (cov > 0.003) {
				float lit = clamp(0.06 + k.b * 0.80 + dot(k.rg - 0.5, sv) * 0.95, 0.0, 1.0); lit = mix(lit, smoothstep(0.10, 0.90, lit), 0.5);
				vec3 cc = mix(shady * 0.62 + c_top * 0.14, cloud_lit, lit) + c_sun * (pow(sd, 10.0) * 0.55 * (1.0 - k.a * 0.8) + pow(sd, 5.0) * 0.10) * (1.0 - night * 0.7);   // a bright rim where they are thin before the sun
				cc += cloud_glow * (0.06 + exp(-yp * 2.6)) * (0.10 + 1.1 * lit * lit) * 0.9;                                             // smoke over the burning land, red from below
				c = mix(c, mix(cc, far, air), cov * high_k);
			}
			// the heaped clouds
			float el = asin(clamp(y, -1.0, 1.0)) / (0.80 * bank.x);
			if (el < 1.0 && bank.y > 0.0) {
				vec2 uv = vec2(atan(d.x, -d.z) / PI + bank.z + TIME * 0.00035, 1.0 - clamp(el, 0.002, 0.998));
				float bl = clamp(log2(px * 920.0), 0.0, 5.0); vec4 b = textureLod(cloud_bank, uv, bl);
				if (b.a > 0.004) {
					vec3 f = normalize(vec3(d.x, 0.0, d.z)), rt = vec3(-f.z, 0.0, f.x), l = vec3(dot(sn, rt), sn.y, -dot(sn, f));   // the sun as this cloud sees it: to the right, high, behind the onlooker
					float lit = clamp(0.02 + b.b * 0.78 + (b.r - 0.5) * l.x * 1.15 + (b.g - 0.5) * l.y * 0.7 + l.z * 0.10, 0.0, 1.0); lit = mix(lit, smoothstep(0.10, 0.90, lit), 0.7);
					vec3 cc = mix(shady * 0.66 + c_top * 0.10, cloud_lit, lit);
					cc += c_sun * (pow(sd, 10.0) * 0.7 * (1.0 - b.a * 0.75) + pow(sd, 5.0) * 0.12) * (1.0 - night * 0.8);        // the rim round the sun
					cc += cloud_glow * (exp(-yp * 4.5) * (0.12 + 1.1 * lit * lit));
					cc = mix(cc, far, 0.08 + 0.74 * exp(-max(el, 0.0) * 8.0));                                                 // their feet sink into the haze
					c = mix(c, cc, b.a * bank.y);
				}
			}
		}
		if (closed > 0.003 && y > -0.02) {
			vec2 dm = d.xz / (yp + 0.36), sv = sn.xz / max(length(sn.xz), 0.01), wind = TIME * vec2(0.0042, 0.0019); float sp = length(fwidth(d)) / (yp + 0.36);
			float big = textureLod(clouds, dm * 0.055 + wind * 0.2, 4.0).r * 0.6 + textureLod(clouds, dm * 0.13 + wind * 0.4 + 0.3, 3.5).g * 0.4;   // one grey vault, darker and lighter by the mile
			vec3 deck = mix(cloud_dark * 0.55, cloud_lit * 0.80, smoothstep(0.32, 0.66, big));
			for (int i = 0; i < 2; i++) {                                         // heavy rolls hang under it in two layers
				float z = i == 0 ? 0.30 : 0.47; vec4 k = textureLod(cloud_deck, dm * z + weather_at + wind * (i == 0 ? 0.6 : 1.0) + float(i) * 0.43, max(log2(sp * z * 2048.0) + 0.6, 0.0));
				float lit = clamp(0.10 + k.b * 0.62 + dot(k.rg - 0.5, sv) * 0.7, 0.0, 1.0);
				deck = mix(deck, mix(cloud_dark * (i == 0 ? 0.62 : 0.50), cloud_lit * 0.86, lit * lit * (0.55 + 0.6 * big)), smoothstep(0.05, 0.75, k.a) * (i == 0 ? 0.75 : 0.85));
			}
			deck += cloud_glow * (0.05 + exp(-yp * 4.0) * 0.5) * (0.3 + big);
			deck = mix(deck, c_hor, max(0.9 * exp(-yp * 6.0), murk * (0.45 + 0.55 * exp(-yp * 2.2))));                         // rain hangs before the hills
			float shut = smoothstep(1.0 - closed * 1.6, 1.5 - closed * 1.6, big + 0.15);
			c = mix(c, deck, shut * smoothstep(-0.02, 0.05, y));
		}
		COLOR = max(c, vec3(0.0));
	}
}
