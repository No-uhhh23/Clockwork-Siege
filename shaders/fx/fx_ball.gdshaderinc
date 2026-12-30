// The body of fx_ball.gdshader (balls in flight, and in the hands of the automaton he pilots) and fx_ball_squad.gdshader (KS_SQUAD: the ones the men of the
// barracks hold). What it is: see fx_ball.gdshader.
#include "res://shaders/ks_noise.gdshaderinc"
#include "res://shaders/fx/ks_flame.gdshaderinc"
uniform sampler2D flow_tex : filter_linear_mipmap, repeat_enable;   // assets/fx/flow.png: R billows, G veins, B slow swells; it repeats (tools/fx/fx_tex.py flow)
uniform float now = 0.0;       // FX.now, wrapped at 64 s (KsBall.step): speeds along flow_tex are whole multiples of 1/64, or the wrap would show
uniform int school = 0;        // 0 fire, 1 spirit fire, 2 lightning, 3 void, 4 blood
uniform float radius = 0.25;    // of the ball, at scale 1
uniform float held = 0.0;      // 1: it sits in a hand and burns straight up
varying vec2 p;                // in ball radii from the ball's heart; y = where its tail goes
varying flat float len;        // the tail
varying flat vec2 seed;
varying flat float near;

void vertex() {
#ifdef KS_SQUAD
	vec3 at = VERTEX, no = vec3(0.0, 1.0, 0.0); vec2 q = UV;   // VERTEX = where in the model the hand is, UV = the quad's corner, UV2.x = the ball's radius there
	ks_deform(INSTANCE_CUSTOM, at, no, CUSTOM0, CUSTOM1, -1.0, now);   // it swings with the arm
	vec3 c = (MODEL_MATRIX * vec4(at, 1.0)).xyz; float s = length(MODEL_MATRIX[0].xyz) * UV2.x * (1.0 + 0.7 * fract(INSTANCE_CUSTOM.z));   // it flares as he throws
#else
	vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz) * radius; vec2 q = VERTEX.xy;
#endif
	vec3 cv = (VIEW_MATRIX * vec4(c, 1.0)).xyz, eye = normalize(cv);
	vec3 d = (VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[2].xyz), 0.0)).xyz, up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	d -= eye * dot(d, eye); up -= eye * dot(up, eye);
	float k = clamp(length(d), 0.0, 1.0) * (1.0 - held);
	vec2 ax = mix(up.xy, -d.xy, smoothstep(0.12, 0.6, k)); ax = length(ax) > 1e-3 ? normalize(ax) : vec2(0.0, 1.0);
	len = mix(1.5, school == 2 ? 2.4 : 3.1, k);
	p = vec2(q.x * 4.4, mix(-2.1, len + 0.9, q.y + 0.5));
	seed = fract(vec2(dot(c, vec3(0.031, 0.047, 0.023)), dot(c, vec3(-0.027, 0.019, 0.041))));   // its place, not its number: a shot that dies must not change its neighbours
	near = smoothstep(0.25, 0.9, -cv.z);
#ifdef KS_SQUAD
	cv -= eye * s * 1.5;   // in front of the still flame modelled in his hand (which the far models keep)
#endif
	cv.xy += (vec2(ax.y, -ax.x) * p.x + ax * p.y) * s;
	POSITION = PROJECTION_MATRIX * vec4(cv, 1.0);
}

float hash(float n) { return fract(sin(n * 12.9898) * 43758.547); }   // (only picks whole new bolts; never blended between cells)

// ---- fire: a churning ball that drags its flames behind it
// how its gas churns at q, 0..1, mean 0.5: big rolls carrying small ones, all streaming down the tail
float churn(vec2 q, float t, out vec2 push) {
	vec3 w = texture(flow_tex, q * vec2(0.13, 0.085) + seed + vec2(t * 0.03125, -t * 0.4375)).rgb;
	push = vec2(w.b - 0.5, w.r - 0.5); q += push * vec2(0.9, 0.6);
	return texture(flow_tex, q * vec2(0.27, 0.15) + seed.yx + vec2(0.0, -t * 0.875)).r * 0.62 + texture(flow_tex, q * vec2(0.55, 0.30) - seed + vec2(-t * 0.0625, -t * 1.5)).r * 0.38;
}
// -> (edge, heat)
vec2 fire(float dark) {
	vec2 push; float n = churn(p, now, push), y = max(p.y, 0.0), u = y / len, r0 = length(p);
	// the flames: a sheath round the ball, blown back and torn into licks that come loose toward the end
	float x = p.x + push.x * (0.35 + 1.1 * u);
	float lick = texture(flow_tex, vec2(x * 0.42 + push.y * 0.08, p.y * 0.105 - now * 0.75) + seed).r, fine = texture(flow_tex, vec2(x * 0.95, p.y * 0.26 - now * 1.5) - seed.yx).r;
	float wide = mix(1.18, 0.72, u), sheath = 1.0 - (p.y > 0.0 ? abs(x) / wide : length(vec2(x, p.y)) / 1.18);
	float tail = sheath * (1.25 - 0.55 * u) + (lick * 0.62 + fine * 0.38 - 0.56) * (1.0 + 1.7 * u) - u * u * 0.75;
	// the ball: its skin bulges toward the eye and rolls, dark cooler seams between bright veins, and flares break out of its rim
	float ball = smoothstep(1.06, 0.80, r0 + (n - 0.5) * 0.42); vec2 b = p * (0.5 + 0.5 * min(1.0, r0 * r0)) + push * 0.55;
	float g = texture(flow_tex, b * 0.19 + seed.yx + vec2(now * 0.0625, -now * 0.25)).g, g2 = texture(flow_tex, b * 0.40 - seed + vec2(-now * 0.125, -now * 0.4375)).r, g3 = texture(flow_tex, b * 0.62 + seed + vec2(0.0, -now * 0.625)).g;
	float skin = (g * 0.62 + g2 * 0.42 + g3 * 0.22 - dark) * 1.35 - r0 * r0 * 0.20 + 0.24 * exp(-r0 * r0 * 3.0);
	float hot = tail * 0.74 - 0.20 * u + (fine - 0.5) * 0.45 - 0.02;
	return vec2(max(smoothstep(0.0, 0.14, tail) * smoothstep(1.12, 0.8, u), ball), clamp(mix(hot, max(skin, hot * 0.35), ball), 0.0, 1.0));
}
vec4 burn(vec2 f, vec3 light) { float a = f.x; return vec4(light * a, ks_fire_cover(a, f.y)); }

// ---- lightning
float jag(float along, float id) { return (texture(flow_tex, vec2(along * 0.16 + hash(id), hash(id + 3.7))).r - 0.5) + 0.45 * (texture(flow_tex, vec2(along * 0.55 + hash(id + 1.3), hash(id + 5.1))).r - 0.5); }
float wire(float d, float w) { d = abs(d) / w; return 1.9 / (1.0 + d * d * (1.0 + 0.35 * d)); }   // a white-hot thread that dies off fast

vec4 storm() {
	float r = length(p), a = atan(p.x, p.y), px = fwidth(r) * 0.7, hot = 0.0, soft_ = 0.0;
	for (int i = 0; i < 9; i++) {   // bolts that leap out of the heart; each lives a twentieth of a second or two, then strikes elsewhere
		float f = float(i), tick = floor(now * (13.0 + 3.0 * mod(f, 4.0)) + hash(f) * 7.0), id = f * 17.0 + mod(tick, 251.0) * 3.1 + seed.x * 40.0;
		float reach = 0.95 + 1.15 * hash(id + 9.0) * hash(id + 2.0), at = (f + hash(id)) / 9.0 * TAU;
		if (i < 3) { at = (hash(id) - 0.5) * 0.9; reach = 1.1 + (len - 0.4) * hash(id + 4.0); }   // three always trail behind
		float da = mod(a - at + PI, TAU) - PI, side = da * r - jag(r, id) * 1.15 * smoothstep(0.0, 0.7, r);
		float on = smoothstep(reach, reach * 0.6, r) * step(abs(da), 1.5), w = max(0.030 * (1.25 - r / reach * 0.8), px);
		hot += wire(side, w) * on; soft_ += exp(-abs(side) * 9.0) * on;
		float fk = side - (r - reach * 0.45) * (hash(id + 6.0) > 0.5 ? 0.75 : -0.75) - jag(r * 1.7, id + 30.0) * 0.4;   // a fork
		hot += wire(fk, w * 0.6) * on * smoothstep(reach * 0.45, reach * 0.5, r) * 0.7;
	}
	for (int i = 0; i < 4; i++) {   // and arcs that race round the ball and hold it together
		float f = float(i), tick = floor(now * (11.0 + 2.0 * f)), id = f * 31.0 + mod(tick, 241.0) * 2.3 + 60.0, tilt = hash(id) * PI, fl = 0.35 + 0.65 * hash(id + 1.0);
		vec2 e = vec2(p.x * cos(tilt) + p.y * sin(tilt), (p.y * cos(tilt) - p.x * sin(tilt)) / fl); float ea = atan(e.y, e.x);
		float ring = length(e) - 0.86 - jag(cos(ea) * 2.0 + sin(ea) * 1.3, id) * 0.42;
		hot += wire(ring * mix(fl, 1.0, 0.4), max(0.026, px)) * (0.5 + 0.5 * sin(ea + id)) * 0.9; soft_ += exp(-abs(ring) * 8.0) * 0.4;
	}
	float beat = 0.8 + 0.35 * hash(floor(now * 21.0) + seed.y), core = exp(-r * r * 24.0) * beat, cloud = texture(flow_tex, p * 0.21 + seed + vec2(now * 0.125, -now * 0.3125)).g;
	float body = smoothstep(1.12, 0.6, r);
	vec3 c = vec3(0.02, 0.035, 0.14) * body + vec3(0.10, 0.28, 1.25) * body * cloud * cloud * 0.7;   // a dark thundercloud, lit from inside
	c += vec3(0.16, 0.42, 1.7) * min(soft_, 2.2) * 0.20 + vec3(2.0, 2.9, 4.4) * min(hot, 1.6) + vec3(2.6, 3.3, 4.4) * core * 1.2;
	float al = clamp(body * 0.86 + min(hot, 1.0) * 0.9 + soft_ * 0.12 + core, 0.0, 1.0);
	return vec4(c, al) * smoothstep(2.15, 1.6, abs(p.x)) * smoothstep(-2.1, -1.6, p.y) * smoothstep(len + 0.9, len + 0.2, p.y);
}

// ---- void: light falls in and does not come out
vec4 hole() {
	float r = length(p), sw = 2.6 / (r + 0.35); float cs = cos(sw + now * TAU * 0.25), sn = sin(sw + now * TAU * 0.25);
	vec2 q = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);
	vec3 n = texture(flow_tex, q * 0.17 + seed).rgb; float g = texture(flow_tex, q * 0.33 - seed).g;
	float disc = smoothstep(0.62, 0.86, r) * exp(-(r - 0.8) * 2.8) * smoothstep(2.05, 1.3, r) * (0.25 + 1.5 * n.g * n.r + 0.6 * g);
	vec2 f = fire(0.35); vec4 o = burn(f, ks_fire_tint(f.y * 0.8, vec3(0.42, 0.07, 1.0))); vec3 dc = mix(vec3(0.55, 0.06, 1.5), vec3(2.6, 1.5, 3.8), smoothstep(0.35, 1.0, disc)) * disc * 1.7;
	o = vec4(dc, clamp(disc * 1.2, 0.0, 1.0)) + o * (1.0 - clamp(disc * 1.2, 0.0, 1.0));
	float dark = smoothstep(0.78, 0.66, r); o = mix(o, vec4(0.006, 0.0, 0.014, 1.0), dark);
	o.rgb += vec3(1.9, 0.9, 3.4) * wire(r - 0.74, 0.03) * 0.55;   // the last light before the edge
	return o;
}

// ---- blood: a heavy wet drop, light sliding over it
vec4 blood() {
	vec2 push; float n = churn(p * 0.6, now * 0.5, push); float y = max(p.y, 0.0), u = y / (len * 0.8);
	vec2 q = p + push * vec2(0.4 + 0.5 * u, 0.4);
	float f = 1.0 - length(vec2(q.x * (1.0 + 1.4 * u), q.y > 0.0 ? u : q.y)) + (n - 0.5) * (0.35 + 0.9 * u);
	float a = smoothstep(0.02, 0.10, f), z = sqrt(clamp(f * 1.6, 0.0, 1.0));
	vec3 N = normalize(vec3(q.x * 0.8 + push.x * 1.8, (p.y > 0.0 ? u : p.y) * 0.8 + push.y * 1.8, z * 0.9 + 0.1));
	vec3 c = mix(vec3(0.10, 0.002, 0.004), vec3(0.62, 0.012, 0.018), z) + vec3(1.5, 1.1, 1.05) * pow(max(0.0, dot(N, normalize(vec3(-0.4, -0.5, 0.75)))), 34.0);
	return vec4(c * a, a);
}

void fragment() {
	vec4 o; float r = length(p), halo = exp(-r * r * 0.75) * 0.16;
	halo *= smoothstep(2.15, 1.5, abs(p.x)) * smoothstep(-2.05, -1.4, p.y);
	if (school == 0) { vec2 f = fire(0.36); o = burn(f, ks_fire_ramp(f.y) * mix(0.38, 1.12, smoothstep(0.02, 0.40, f.y))); o.rgb += vec3(1.6, 0.45, 0.06) * halo * (1.0 - o.a); }
	else if (school == 1) { vec2 f = fire(0.30); o = burn(f, ks_fire_tint(f.y, vec3(0.10, 1.0, 0.82))); o.rgb += vec3(0.05, 0.9, 0.75) * halo * (1.0 - o.a); }
	else if (school == 2) { o = storm(); o.rgb += vec3(0.25, 0.6, 1.7) * halo; }
	else if (school == 3) { o = hole(); o.rgb += vec3(0.5, 0.1, 1.1) * halo * (1.0 - o.a); }
	else o = blood();
	o *= near;
	if (max(o.a, max(o.r, max(o.g, o.b))) < 0.004) discard;
	ALBEDO = max(o.rgb, vec3(0.0));
	ALPHA = clamp(o.a, 0.0, 1.0);
}
