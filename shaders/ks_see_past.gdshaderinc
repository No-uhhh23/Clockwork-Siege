// What stands between the eye and the captain dissolves: a cone from the eye to him, a little wider than he is. For the giants (ks_mob_big) and
// the pieces they fall into (fx/ks_frac); set by Bosses._see_captain. Shadows stay whole (the caller leaves the shadow pass out).
uniform vec4 clear_at = vec4(0.0);   // the captain's chest in the world; w: how far he is seen through what stands before him (0: not at all)
varying flat vec3 v_cap;             // the same, seen from the eye: v_cap = (VIEW_MATRIX * vec4(clear_at.xyz, 1.0)).xyz in vertex()

float ks_see_past(vec3 v, float to) {   // 0: drawn .. 1: gone; to = how near him (metres) it still dissolves
	float far = max(0.01, length(v_cap)), t = dot(v, v_cap) / far, r = 2.6 * t / far;
	return clear_at.w * (1.0 - smoothstep(r * 0.65, r + 0.1, distance(v, v_cap * (t / far)))) * smoothstep(to, to + 0.9, far - t);
}
float ks_dither(vec2 at) { return fract(52.9829189 * fract(dot(at, vec2(0.06711056, 0.00583715)))); }
