// Clockwork Siege: V6.2's ink silhouettes (composite pass, game.js 6177-6185): the second difference of reciprocal view depth is ~0
// on any flat face and spikes only where one form passes in front of another, a clean warm brush-brown line round near forms that
// fades into the distance haze. A full-screen quad in the transparent pass (render_priority -100: before the effects), multiplying.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float ink_px = 1.0;

void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }

float W(vec2 uv, mat4 ip) {
	float d = textureLod(depth_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = ip * vec4(ndc, 1.0);
	return 1.0 / max(1e-4, -v.z / v.w);
}

void fragment() {
	vec2 o = ink_px / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float c = W(uv, INV_PROJECTION_MATRIX);
	float l = W(uv - vec2(o.x, 0.0), INV_PROJECTION_MATRIX), r = W(uv + vec2(o.x, 0.0), INV_PROJECTION_MATRIX);
	float u = W(uv + vec2(0.0, o.y), INV_PROJECTION_MATRIX), b = W(uv - vec2(0.0, o.y), INV_PROJECTION_MATRIX);
	float s = max(2.0 * c - l - r, 2.0 * c - u - b) / c;
	float e = smoothstep(0.02, 0.08, s) * (1.0 - smoothstep(90.0, 260.0, 1.0 / c));
	ALBEDO = mix(vec3(1.0), vec3(0.26, 0.19, 0.16), e * 0.9);
}
