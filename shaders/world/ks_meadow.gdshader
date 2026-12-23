// Clockwork Siege: the meadow (V6.2 KS_MEADOW, game.js ~6958-6980). Each MultiMesh instance is one grass clump; INSTANCE_CUSTOM =
// its offset on the tile (x, z), its turn, a random. The tile wraps round u_mc.xy (the point ahead of the camera); clumps stand on
// the field's heights (mh), take the ground's colour and density (ma: rgb = sqrt(linear colour), a = how much grows), bend in
// gusts that cross the field and part round u_mp (the captain). COLOR = (height along the blade, tint, 1 = flower).
shader_type spatial;
render_mode cull_disabled, depth_draw_always;   // (drawn after the ink lines, see ALPHA below)
uniform vec4 u_mc = vec4(0.0, 0.0, 58.0, 0.5);   // tile centre xz, tile side, blade height
uniform vec4 u_mp = vec4(0.0);                   // what parts the grass: xz, how much
uniform vec4 u_mf = vec4(1.0, 1.0, 1.0, 0.95);   // flower colour, rarity
uniform vec4 u_mt = vec4(1.0, 1.0, 1.0, 0.0);    // dry tint, share
uniform sampler2D mh : filter_nearest;
uniform sampler2D ma : filter_linear;
global uniform sampler2D ks_scorch : filter_linear;   // Ground.burn (FX thread): burnt grass shrivels
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable, hint_default_white;
varying vec3 v_col;

#include "res://shaders/world/ks_land.gdshaderinc"

float m_ht(vec2 g) {
	ivec2 i = ivec2(floor(g)); vec2 f = g - vec2(i);
	float a = texelFetch(mh, i, 0).r, b = texelFetch(mh, i + ivec2(1, 0), 0).r, c = texelFetch(mh, i + ivec2(0, 1), 0).r, d = texelFetch(mh, i + ivec2(1, 1), 0).r;
	return f.x >= f.y ? a + (b - a) * f.x + (d - b) * f.y : a + (d - c) * f.x + (c - a) * f.y;
}

void vertex() {
	vec4 o = INSTANCE_CUSTOM;
	vec2 mW = o.xy + floor((u_mc.xy - o.xy) / u_mc.z + 0.5) * u_mc.z, mG = mW + vec2(112.0);
	vec2 mE = step(vec2(1.0), mG) * step(mG, vec2(222.0));
	vec4 mA = texture(ma, (mG + 0.5) / 225.0);
	float mD = distance(mW, CAMERA_POSITION_WORLD.xz), mR = distance(mW, u_mc.xy);
	bool mFl = COLOR.b > 0.5 && fract(o.w * 91.7) > 1.0 - 4.0 * (1.0 - u_mf.w + (textureLod(land_tex, mW * 0.013 + 0.2, 0.0).a > 0.62 ? 0.3 : -0.03));   // flowers come in drifts
	vec2 mB = min(mG, 224.0 - mG);   // the grass thins out over the field's last metres, or it ends in a straight line
	float mPat = textureLod(land_tex, mW * 0.031, 0.0).a, mK = step(o.w, mA.a * smoothstep(0.0, 16.0, min(mB.x, mB.y))) * mE.x * mE.y * (1.0 - smoothstep(u_mc.z * 0.34, u_mc.z * 0.49, mR)) * smoothstep(1.0, 2.6, mD);
	if (mK <= 0.02 || (COLOR.b > 0.5 && !mFl)) {
		VERTEX = vec3(0.0, -9999.0, 0.0);
		v_col = vec3(0.0);
	} else {
		float mBu = smoothstep(0.12, 0.6, texture(ks_scorch, mW / 224.0 + 0.5).r);   // batch 47
		float mS = u_mc.w * (0.62 + 0.4 * fract(o.w * 37.0) + 0.55 * mPat) * mK * mix(0.62, 1.0, mA.a) * (1.0 - 0.72 * mBu), mc = cos(o.z), ms = sin(o.z), y2 = VERTEX.y * VERTEX.y;
		vec3 mp = vec3(VERTEX.x * mc - VERTEX.z * ms, VERTEX.y, VERTEX.x * ms + VERTEX.z * mc);
		float gust = sin(dot(mW, vec2(0.16, 0.11)) - TIME * 1.5) * 0.5 + 0.5;
		mp.xz += vec2(0.83, 0.55) * (0.08 + 0.34 * gust * gust + 0.06 * sin(TIME * 3.4 + o.z * 5.0 + mW.x)) * y2;
		vec2 pd = mW - u_mp.xy; float pl = length(pd), pk = (1.0 - smoothstep(0.25, 1.1, pl)) * u_mp.z;
		mp.xz += (pl > 0.01 ? pd / pl : vec2(1.0, 0.0)) * pk * 0.9 * VERTEX.y; mp.y *= 1.0 - 0.55 * pk;
		VERTEX = vec3(mW.x, m_ht(mG) - 0.03, mW.y) + mp * mS;
		vec3 gcol = ks_land(mA.rgb * mA.rgb, mW), tip = mix(gcol * mix(1.0, 1.35, COLOR.g), u_mt.rgb, u_mt.w * 0.6);
		tip *= 0.88 + 0.24 * gust;
		v_col = COLOR.b > 0.5 ? (COLOR.r < 0.7 ? vec3(0.95, 0.62, 0.12) : u_mf.rgb * (0.8 + 0.4 * fract(o.w * 713.0))) : mix(gcol * 0.62, tip, COLOR.r);
		v_col *= ks_cloud(mW);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);   // both sides of a blade are lit like the ground it stands on
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);   // both faces lit like the ground
	vec3 c = v_col;
	if (UV.x > 0.0) { vec4 t = texture(leaves, UV); vec2 px = fwidth(UV) * vec2(1024.0, 768.0); if (t.a * (1.0 + 0.35 * clamp(log2(max(max(px.x, px.y), 1.0)), 0.0, 4.0)) < 0.4) discard; c *= mix(0.7, 1.2, t.g); }
	ALBEDO = c;
	ALPHA = 1.0;   // puts the meadow in the pass after the ink outlines (render priority -99): outlined blades looked like wire
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
