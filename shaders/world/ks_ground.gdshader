// Clockwork Siege: the battlefield ground (V6.2 MAT 'ground' / 'static' on the terrain grids, World._gridGeometry).
// COLOR = painted ground colour (sRGB), UV.x = roughness, UV2.x = mud (0..1: trodden earth, camp grounds, shores).
// detail = 1 on V6.2's KS_GROUND meshes (the battlefield grid): V6.2's full procedural ground colour + bump (high quality).
shader_type spatial;
uniform float detail = 1.0;
uniform float puddles = 1.0;              // 0 = the hollows are dry (the opening story, where a low sun would turn one into a white patch)
global uniform sampler2D ks_scorch : filter_linear;   // Ground.burn: char, heat (448 x 448 over -112..112)
varying vec3 v_w;

#include "res://shaders/ks_noise.gdshaderinc"

// V6.2 batch 19: procedural ground detail (world-space value noise), the same octaves (whole-number hash: see ks_noise)
float gN(vec2 p) { return ks_noise2(p); }
float gF(vec2 p) { return gN(p) * 0.55 + gN(p * 2.07 + 13.1) * 0.3 + gN(p * 4.3 - 7.7) * 0.15; }
// the height of the little bumps of the ground (grass tufts, mud ruts, pebbles), used for the colour and the normal
float gBump(vec2 p, float mud, out float wet, out float peb) {
	float g = gN(p * 2.2) * 0.6 + gN(vec2(p.x * 9.0, p.y * 2.6) + 4.0) * 0.4;   // tufts, a little streaky
	float rut = gF(p * 0.55 + 3.0);                                               // churned earth
	float pud = smoothstep(0.31, 0.25, gF(p * 0.32 - 9.0));                        // puddles in the hollows
	ivec2 c = ivec2(floor(p * 3.2)); float h = ks_hash2(c, 1u); vec2 o = vec2(ks_hash2(c, 2u), ks_hash2(c, 3u)) * 0.6 + 0.2;
	peb = h > 0.9 ? smoothstep(0.12, 0.05, length(fract(p * 3.2) - o)) : 0.0;      // pebbles
	wet = pud * mud * puddles;
	return mix(g * 0.5, rut * 1.4 + peb * 0.5 - pud * 0.6, mud);
}

void vertex() { v_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	vec3 cv = max(COLOR.rgb, vec3(0.0));   // antialiased edges read a little past the triangle: never raise a negative number
	vec3 c = mix(cv / 12.92, pow((cv + 0.055) / 1.055, vec3(2.4)), step(0.04045, cv));
	float rough = UV.x, wet = 0.0;
	vec2 gp = v_w.xz;
	float gd = length(v_w - CAMERA_POSITION_WORLD);
	if (detail > 0.5) {   // V6.2 KS_GROUND colour (high quality): grass clumps and dry tips, mud with crust, puddles and pebbles, fine grit
		float fd = 1.0 - smoothstep(30.0, 110.0, gd);
		float mud = smoothstep(0.12, 0.62, UV2.x + (gN(gp * 0.7) - 0.5) * 0.45);
		float peb; float b = gBump(gp, mud, wet, peb);
		float n1 = gN(gp * 0.45), n3 = gN(vec2(gp.x * 14.0, gp.y * 4.0));
		vec3 gc = c * (0.86 + 0.22 * n1 + 0.14 * (b - 0.25) + 0.08 * (n3 - 0.5));
		gc = mix(gc, gc * vec3(1.18, 1.1, 0.72), smoothstep(0.62, 0.9, gN(gp * 0.21 + 5.0)) * 0.5);
		vec3 base = mix(c * vec3(0.8, 0.68, 0.55), vec3(0.15, 0.095, 0.055), 0.55);
		vec3 mc = base * (0.62 + 0.55 * gF(gp * 1.7)) * (0.85 + 0.3 * b);
		mc = mix(mc, base * 1.25 + 0.015, smoothstep(0.62, 0.8, b) * 0.6);
		mc = mix(mc, mc * 0.5 + vec3(0.004, 0.003, 0.002), wet);
		mc = mix(mc, vec3(0.13, 0.125, 0.12) * (0.7 + 0.6 * ks_hash2(ivec2(floor(gp * 3.2)), 4u)), peb * 0.8);
		float gn = 1.0 - smoothstep(5.0, 24.0, gd);
		if (gn > 0.0) { float g1 = gN(gp * 7.3) - 0.5, g2 = gN(gp * 17.0 + 3.1) - 0.5;
			mc *= 1.0 + (g1 * 0.26 + g2 * 0.2) * gn * (1.0 - 0.7 * wet);
			gc *= 1.0 + (g1 * 0.14 + g2 * 0.12) * gn; }
		c = mix(c, mix(gc, mc, mud), fd);
		wet *= fd;
		// the bump: the same heights as a normal (fades out by 90 m)
		float fb = 1.0 - smoothstep(25.0, 90.0, gd);
		if (fb > 0.0) {
			float w0, p0, w1, p1, w2, p2, e = 0.06;
			float h0 = gBump(gp, mud, w0, p0), hx = gBump(gp + vec2(e, 0.0), mud, w1, p1), hz = gBump(gp + vec2(0.0, e), mud, w2, p2);
			float k = mix(0.05, 0.13, mud) * fb * (1.0 - w0 * 0.85);
			vec3 dn = vec3(-(hx - h0) / e, 0.0, -(hz - h0) / e) * k;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dn, 0.0)).xyz);
		}
	}
	float emb = 0.0;
	if (detail > 0.5 && abs(gp.x) < 111.5 && abs(gp.y) < 111.5) {   // batch 47: scorched earth, a ragged black burn with grey ash and embers while hot
		vec2 sc = texture(ks_scorch, gp / 224.0 + 0.5).rg;
		if (sc.r > 0.012) {
			float nb = gF(gp * 1.9 + 7.0), nf = gN(gp * 11.0);
			float ch = smoothstep(0.26, 0.6, sc.r * 1.2 + (nb - 0.5) * 0.6 + (nf - 0.5) * 0.16) * smoothstep(0.0, 0.16, sc.r);
			vec3 ash = mix(vec3(0.04, 0.032, 0.026) * (0.6 + 0.7 * nb), vec3(0.12, 0.108, 0.095), smoothstep(0.5, 0.85, gF(gp * 5.3 + 2.0)) * 0.42) * (0.82 + 0.36 * nf);
			c = mix(c, ash, ch * 0.86); wet *= 1.0 - ch;
			float rg = 1.0 - abs(gN(gp * 3.1 + nb * 1.4) * 2.0 - 1.0), rf = 1.0 - abs(gN(gp * 7.3 - 3.0) * 2.0 - 1.0);   // embers run in the cracks
			emb = sc.g * ch * (smoothstep(0.9, 0.99, rg) + 0.6 * smoothstep(0.93, 1.0, rf)) * (0.65 + 0.35 * sin(TIME * 3.0 + nb * 20.0));
		}
	}
	EMISSION = vec3(2.3, 0.5, 0.05) * emb;
	ALBEDO = c;
	ROUGHNESS = mix(clamp(rough, 0.04, 1.0), 0.38, wet);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	KS_AMBIENT   // V6.2 hemi + env-map ambient (KsLook.ambient)
}

void light() { KS_CEL_LIGHT(false) }   // V6.2 soft cel lighting (shaders/ks_cel.gdshaderinc)
