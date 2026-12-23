// Clockwork Siege: the sky. A three-stop gradient, the sun or the moon, stars, heaped clouds standing round the horizon (cloud_bank.png, which holds the
// lie of their surface, so the realm's own sun lights them; tools/world/cloud_bank_tex.py) and a high thin layer over them (clouds.png,
// tools/world/cloud_tex.py). Every realm has its own weather (World.SKY). The cubemap pass is what metal and lacquer reflect and stays V6.2's studio sky.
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
uniform vec4 weather = vec4(0.16, 0.48, 0.14, 0.2);   // size, how much stays clear, softness of the edge, streaks
uniform sampler2D cloud_bank : repeat_enable, filter_linear_mipmap;
uniform vec3 bank = vec3(1.0, 1.0, 0.0);              // how tall the heaped clouds stand, how solid, turned how far round
uniform float high_k = 0.9;                            // how solid the high layer is
uniform vec2 weather_at = vec2(0.0);                  // where in the picture this realm lies
uniform vec3 cloud_lit = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_dark = vec3(0.45, 0.55, 0.7);
uniform vec3 cloud_glow = vec3(0.0);                  // light from below (fire), strongest near the horizon
uniform float veil = 0.0;                             // the sun behind haze
uniform vec3 c_moon = vec3(0.75, 0.82, 1.0);
uniform float moon_r = 0.042;                         // its half width, radians

float h1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }

// how thick the cloud is at p
float cloud(vec2 p, float lod) {
	vec4 a = textureLod(clouds, p, lod), b = textureLod(clouds, p * 0.31 + 0.17, 0.0);
	float g = textureLod(clouds, p * 2.3 + TIME * 0.0006, lod).g, s = textureLod(clouds, p * vec2(0.9, 0.55) + 0.4, lod).b;
	return mix(a.r * 0.72 + b.a * 0.30, s * 0.62 + b.a * 0.34, weather.w) - (1.0 - g) * 0.13 * (1.0 - weather.w * 0.6);
}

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
			vec2 cp = d.xz / (y + 0.42) * weather.x * 1.55 + weather_at + vec2(TIME * 0.0011, TIME * 0.0005);   // (a low dome: overhead and horizon at much the same scale, so nothing rushes at him out of one point)
			vec4 bw = textureLod(clouds, cp * 0.23 + 0.6, 1.0); cp += (vec2(bw.a, bw.r) - 0.5) * 0.34 * weather.w;                  // high wind combs the streaks into curves
			vec2 sv = sn.xz / max(length(sn.xz), 0.01); float lod = clamp(1.2 - y * 6.0, 0.0, 1.2);
			float dn = cloud(cp, lod), cov = smoothstep(weather.y, weather.y + weather.z, dn), rise = smoothstep(-0.01, 0.10, y);
			if (cov * rise > 0.003) {
				float toward = cloud(cp + sv * 0.022, lod + 1.0), thick = smoothstep(weather.y, weather.y + 0.34, dn);
				float lit = clamp(0.60 + (dn - toward) * 5.0 - thick * 0.38 + (1.0 - cov) * 0.25, 0.0, 1.0);
				vec3 cc = mix(cloud_dark, cloud_lit, lit) + c_sun * pow(sd, 8.0) * 0.4 * (1.0 - night * 0.7);
				cc += cloud_glow * (0.10 + exp(-yp * 1.9)) * (0.35 + 0.9 * (1.0 - lit)) * 0.8;                                              // smoke over the burning land, red from below
				c = mix(c, mix(c, cc, 1.0 - 0.55 * exp(-yp * 9.0)), cov * rise * high_k);
			}
			// the heaped clouds
			float el = asin(clamp(y, -1.0, 1.0)) / (0.80 * bank.x);
			if (el < 1.0 && bank.y > 0.0) {
				vec2 uv = vec2(atan(d.x, -d.z) / PI + bank.z + TIME * 0.00035, 1.0 - clamp(el, 0.002, 0.998));
				float bl = clamp(log2(length(fwidth(d)) * 920.0), 0.0, 5.0); vec4 fr = textureLod(clouds, uv * vec2(9.0, 2.6) + TIME * 0.0004, 1.0);
				uv += (vec2(fr.r, fr.a) - 0.5) * vec2(0.010, 0.022);                                   // vapour: the wind pulls their outlines about
				vec4 b = textureLod(cloud_bank, uv, bl);
				if (b.a > 0.004) {
					vec4 b2 = textureLod(cloud_bank, uv, bl + 3.2); b.rgb = mix(b.rgb, b2.rgb, 0.52);     // the great masses carry the light, the small billows only trouble it
					b.a *= smoothstep(0.0, 0.55, b.a - (1.0 - fr.g) * 0.5 * (1.0 - smoothstep(0.5, 0.95, b2.a)) + 0.10);   // edges fray into the sky
					vec3 f = normalize(vec3(d.x, 0.0, d.z)), rt = vec3(-f.z, 0.0, f.x); vec3 l = vec3(dot(sn, rt), sn.y, -dot(sn, f)), n = vec3(b.rg * 2.0 - 1.0, 0.0); n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
					float lit = clamp(dot(n, l) * 0.62 + 0.40, 0.0, 1.0) * mix(0.45, 1.12, b.b); lit = mix(lit, smoothstep(0.12, 0.88, lit), 0.6);
					vec3 cc = mix(cloud_dark, cloud_lit, lit) + mix(c_top, c_hor, 0.4) * (1.0 - lit) * 0.12 * (1.0 - night);
					cc += c_sun * (pow(sd, 10.0) * 0.7 * (1.0 - b.a * 0.75) + pow(sd, 5.0) * 0.12) * (1.0 - night * 0.8);        // the rim round the sun
					cc += cloud_glow * (exp(-yp * 4.5) * clamp(0.55 - n.y * 0.75, 0.0, 1.2) * (0.3 + b.b));
					cc = mix(cc, c, 0.12 + 0.70 * exp(-max(el, 0.0) * 6.5));                                                 // their feet sink into the haze
					c = mix(c, cc, b.a * bank.y);
				}
			}
		}
		COLOR = max(c, vec3(0.0));
	}
}
