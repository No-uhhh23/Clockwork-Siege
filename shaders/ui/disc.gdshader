// A wide picture cut to a disc (its middle square), a faded sepia sketch while the realm is locked.
shader_type canvas_item;
uniform float dim = 0.0;
void fragment() {
	vec2 q = UV - 0.5; vec3 c = texture(TEXTURE, vec2(0.5 + q.x * 0.5625 / 1.12, 0.5 + q.y / 1.12)).rgb; float r = length(q) * 2.0;
	float l = smoothstep(0.04, 0.92, dot(c, vec3(0.3, 0.6, 0.1))); c = mix(c, mix(vec3(0.13, 0.085, 0.06), vec3(0.66, 0.54, 0.39), l), dim); c *= 1.0 - 0.35 * smoothstep(0.7, 1.0, r);
	COLOR = vec4(c, 1.0 - smoothstep(1.0 - fwidth(r) * 1.5, 1.0, r));
}
