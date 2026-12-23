// Clockwork Siege: V6.2's ink silhouettes (composite pass, game.js 6177-6185): the second difference of reciprocal view depth is ~0
// on any flat face and spikes only where one form passes in front of another, a clean warm brush-brown line round near forms that
// fades into the distance haze. A full-screen quad in the transparent pass (render_priority -100: before the effects), multiplying.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
stencil_mode read, compare_not_equal, 1;   // never on the ground itself (ks_ground writes 1): a crest is no edge, and the line ran along the foot of every hill

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float ink_px = 1.0;
uniform vec2 ink_far = vec2(28.0, 72.0);   // where the lines begin to fade, and are gone (the opening story draws them in with its mist)

void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }

// reciprocal view depth of a pixel: 1 / distance is a straight line in the depth buffer's value, so no matrix work per read
float W(vec2 uv, vec2 k) {
	float d = textureLod(depth_tex, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	return min(1e4, k.x * d + k.y);
}

void fragment() {
	vec2 k = -vec2(INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w) / INV_PROJECTION_MATRIX[3].z;
	vec2 o = ink_px / VIEWPORT_SIZE, q = o * 0.75, uv = SCREEN_UV;
	float c = W(uv, k);
	// the eight neighbours as four opposite pairs (across, up, both slants): four soft lines added up have no stair steps
	vec4 a = vec4(W(uv - vec2(o.x, 0.0), k), W(uv + vec2(0.0, o.y), k), W(uv - q, k), W(uv + vec2(q.x, -q.y), k));
	vec4 b = vec4(W(uv + vec2(o.x, 0.0), k), W(uv - vec2(0.0, o.y), k), W(uv + q, k), W(uv + vec2(-q.x, q.y), k));
	a = max(vec4(0.0), c - a); b = max(vec4(0.0), c - b);
	// ink only where ONE side falls away: a grass blade a pixel or two wide falls away on both, and its ink broke up into dots
	vec4 s = (a + b - 3.0 * min(a, b)) / c;
	float e = min(1.0, dot(smoothstep(vec4(0.015), vec4(0.1), s), vec4(0.36))) * (1.0 - smoothstep(ink_far.x, ink_far.y, 1.0 / c));
	ALBEDO = mix(vec3(1.0), vec3(0.26, 0.19, 0.16), e * 0.9);
}
