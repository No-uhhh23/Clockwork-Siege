// What marks the golden ram from afar (scripts/fx/ram_shine.gd): a tall soft shaft of light over it, and glitter that hangs where it ran and flies when it bursts.
// White at the heart, burnt gold at the rim, so it stands out on golden grass, green fields and snow alike.
// An instance's rows: 0 = (place, birth) 1 = (speed, life) 2 = (kind 0 shaft / 1 glitter, size m, seed, fall m/s2)   mesh: a quad, UV 0 .. 1
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/fx/fx_rows.gdshaderinc"
#include "res://shaders/ks_noise.gdshaderinc"
uniform float now = 0.0;
uniform float power = 0.0;   // the shaft: 0 out .. 1
varying vec2 v_p;
varying float v_a;
varying flat float v_kind;

void vertex() {
	vec4 r0 = fx_row(MODEL_MATRIX, 0), r1 = fx_row(MODEL_MATRIX, 1), r2 = fx_row(MODEL_MATRIX, 2);
	float age = now - r0.w; v_kind = r2.x; v_p = UV * 2.0 - 1.0; v_a = 0.0;
	vec3 cam = INV_VIEW_MATRIX[3].xyz, p = r0.xyz;
	if (r2.x < 0.5) {
		vec3 to = cam - p; to.y = 0.0; float d = length(to); vec3 side = normalize(vec3(to.z, 0.0, -to.x) + vec3(1e-5, 0.0, 0.0));
		p += side * v_p.x * r2.y * max(1.0, d * 0.022) + vec3(0.0, (1.0 - UV.y) * 13.0, 0.0);
		v_a = power * mix(0.3, 1.0, smoothstep(7.0, 22.0, d));   // by his blade it steps back
		POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
	} else if (age < 0.0 || age > r1.w || r1.w <= 0.0) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	else {
		float t = age / r1.w, slow = (1.0 - exp(-1.6 * age)) / 1.6;
		p += r1.xyz * slow - vec3(0.0, r2.w * age * age * 0.5, 0.0);
		vec4 q = VIEW_MATRIX * vec4(p, 1.0); float d = -q.z;
		float tw = 0.62 + 0.38 * sin(now * (7.0 + 5.0 * fract(r2.z)) + r2.z * 6.3);
		float s = r2.y * clamp(d * 0.055, 0.75, 2.4) * tw * smoothstep(0.0, 0.05, t) * (1.0 - t * t);
		q.xy += v_p * s; v_a = min(1.0, (1.0 - t) * 2.2) * smoothstep(0.6, 2.5, d);
		POSITION = PROJECTION_MATRIX * q;
	}
}

void fragment() {
	vec3 white = vec3(1.0, 0.97, 0.84), rim = vec3(0.66, 0.19, 0.0);
	if (v_kind < 0.5) {
		float y = 1.0 - (v_p.y * 0.5 + 0.5), x2 = v_p.x * v_p.x;
		float streaks = 0.7 + 0.6 * (ks_noise2(vec2(v_p.x * 3.0 + 50.0, y * 2.2 - now * 0.9 + 90.0)) - 0.2);
		float core = exp(-x2 * 34.0), wide = max(0.0, exp(-x2 * 4.0) - 0.0183), fade = pow(1.0 - y, 0.75) * smoothstep(0.0, 0.05, y);
		ALBEDO = mix(rim, white, clamp(core * 1.15 + 0.04, 0.0, 1.0));
		ALPHA = clamp((wide * 1.5 * streaks + core * 0.6) * fade, 0.0, 1.0) * v_a;
	} else {
		vec2 a = abs(v_p); float star = 1.0 - (sqrt(a.x) + sqrt(a.y)), ball = 1.0 - length(v_p) * 2.6, k = max(star, ball);
		ALBEDO = mix(rim, white, smoothstep(0.02, 0.3, k));
		ALPHA = smoothstep(-0.12, 0.02, k) * v_a;
	}
}
