// Smoke, dust, steam and fireballs: a round billow (assets/fx/puff.png: RG = which way it faces, B = noise, A = body) lit from the sun's side,
// eaten away by its own noise as it thins, soft where it meets the ground. Born brighter than white it is a fireball: the heat lasts
// longest in its folds and the rest goes to its second colour.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#define FX_SMOKE
#include "res://shaders/fx/fx_billboard.gdshaderinc"
void fragment() {
	vec4 t = texture(tex, v_uv);
	float eat = 1.0 - clamp(v_col.a * 2.3, 0.0, 1.0), a = smoothstep(0.0, 0.34, t.a - t.b * eat * 1.75) * min(0.92, v_col.a * 1.45);
	if (a < 0.004) discard;
	a *= fx_soft(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec2 n = t.rg * 2.0 - 1.0; n.y = -n.y; float l = dot(vec3(n, sqrt(max(0.0, 1.0 - dot(n, n)))), v_sun);
	float heat = max(v_c0.r, max(v_c0.g, v_c0.b)), hot = smoothstep(1.0, 1.6, heat);
	vec3 c = mix(v_c0, v_c1, mix(v_t, smoothstep(0.0, 0.42, v_t * 1.5 - t.b * 0.62), hot));
	float burning = hot * smoothstep(0.5, 1.4, max(c.r, max(c.g, c.b)));
	vec3 lit = vec3(mix(0.60, 1.22, smoothstep(-0.30, 0.55, l)) * mix(1.06, 0.86, t.b)), fold = mix(vec3(1.15), vec3(0.62, 0.26, 0.30), clamp(smoothstep(0.30, 0.62, t.b) * 0.8 + smoothstep(0.75, 0.25, t.a) * 0.4 + 0.25 * v_t, 0.0, 1.0));   // (a fireball is deepest red in its folds)
	ALBEDO = c * mix(lit, fold, burning);
	ALPHA = a;
}
