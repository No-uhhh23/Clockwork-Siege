// Clockwork Siege: V6.2's screen overlays from its composite pass (game.js 6215-6235), drawn over the 3D view under the HUD:
// possession spirit edge, overdrive warmth, hurt flash, white flash, vignette, fade to black, film grain. One premultiplied quad:
// out = add + scene * mul (hurt's red cast is folded into a darkening plus a red add).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform float vignette = 0.32;
uniform float possess = 0.0;
uniform float over = 0.0;
uniform float hurt = 0.0;
uniform float flash = 0.0;
uniform float fade = 0.0;
uniform float grain = 0.025;
uniform vec3 spirit = vec3(0.35, 0.85, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 dc = SCREEN_UV - 0.5;
	float r2 = dot(dc, dc);
	float edge = smoothstep(0.10, 0.42, r2);
	float pulse = 0.65 + 0.35 * sin(TIME * 3.1);
	vec3 add = spirit * edge * possess * 0.10 * pulse + vec3(1.0, 0.55, 0.2) * edge * over * 0.15 * pulse + vec3(0.05, 0.0, 0.0) * over * 0.35;
	float h = min(1.0, hurt * edge * 1.2);
	add += vec3(0.25, 0.0, 0.0) * h + vec3(flash);
	float mul = (1.0 - 0.55 * h) * (1.0 - vignette * smoothstep(0.08, 0.62, r2) * (1.0 + possess * 0.6));
	float g = hash(FRAGCOORD.xy + fract(TIME) * 91.7) * grain;
	mul *= (1.0 - grain * 0.5);
	mul *= 1.0 - fade; add = (add + vec3(g)) * (1.0 - fade);
	COLOR = vec4(add, 1.0 - mul);
}
