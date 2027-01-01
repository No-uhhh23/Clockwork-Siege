shader_type canvas_item;
// The photo mode's colours (scripts/game/photo.gd): 1 golden, 2 old film, 3 ink. Drawn over the finished picture.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform int look = 0;

float grain(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec2 q = (SCREEN_UV - 0.5) * vec2(1.0, 0.86);
	float edge = smoothstep(0.30, 0.72, length(q));
	if (look == 1) {
		c = mix(c, c * vec3(1.12, 0.99, 0.80) + vec3(0.035, 0.016, 0.0), 0.85);
		c = mix(c, smoothstep(0.0, 1.0, c), 0.35);
		c *= 1.0 - edge * 0.35;
	} else if (look == 2) {
		c = mix(vec3(l), c, 0.16) * vec3(1.10, 0.97, 0.76) * 0.92 + vec3(0.055, 0.04, 0.025);
		c += (grain(floor(FRAGCOORD.xy / 1.5)) - 0.5) * 0.06;
		c *= 1.0 - edge * 0.6;
	} else if (look == 3) {
		float k = smoothstep(0.06, 0.82, l);
		k = mix(k, floor(k * 5.0 + 0.5) / 5.0, 0.45);
		c = mix(vec3(0.055, 0.05, 0.06), vec3(0.96, 0.93, 0.86), k);
		c *= 1.0 - edge * 0.25;
	}
	COLOR = vec4(c, 1.0);
}
