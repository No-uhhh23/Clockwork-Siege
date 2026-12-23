// Clockwork Siege: the birds of every realm (scripts/world/birds.gd). One MultiMesh, no script work per frame: each bird rides its own wide
// circle and beats or rests its wings here. The instance's origin is the circle's centre, its scale the bird's size;
// INSTANCE_CUSTOM = (circle's radius, turns per second x TAU (sign = which way round), where on the circle, wing beats).
// Mesh: +z = forward, UV.x = 0 body .. 1 wing tip, UV.y = how much of `tip` the feathers take, COLOR.r = 1 for beak and legs.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, skip_vertex_transform;

uniform vec3 coat = vec3(0.86, 0.86, 0.84);     // linear, set with KsU.lin
uniform vec3 tip = vec3(0.03, 0.03, 0.04);
uniform vec3 bill = vec3(0.30, 0.09, 0.03);

varying vec3 v_wn;

void vertex() {
	vec4 I = INSTANCE_CUSTOM;
	vec3 c = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz), a = I.z + I.y * TIME, sd = sign(I.y);
	float up = sin(a * 3.0 + I.z * 5.0) * 0.035 * I.x;
	vec3 at = c + vec3(cos(a) * I.x, up, sin(a) * I.x * 0.86);
	vec3 fw = normalize(vec3(-sin(a) * sd, cos(a * 3.0 + I.z * 5.0) * 0.1 * sd, cos(a) * 0.86 * sd));
	vec3 inw = vec3(-cos(a), 0.0, -sin(a));
	vec3 upv = normalize(vec3(0.0, 1.0, 0.0) + inw * 0.32);              // leaning into the turn
	vec3 rt = normalize(cross(upv, fw)); upv = cross(fw, rt);
	// a few beats, then a glide on stiff wings
	float t = TIME * I.w + I.z * 17.0, beat = smoothstep(-0.25, 0.35, sin(t * 0.11 + I.z * 9.0));
	float w = UV.x, flap = mix(0.16, sin(t - w * 1.3) * 0.75 + 0.12, beat);
	vec3 p = VERTEX, n = NORMAL;
	float x = abs(p.x);
	if (w > 0.0) {
		float bend = flap * (0.55 + 0.55 * w);
		p.y += x * sin(bend); p.x *= cos(bend);
		n = normalize(n + vec3(-sign(p.x) * sin(bend), 0.0, 0.0));
	} else p.y -= flap * 0.05 * beat;
	vec3 wp = at + (rt * p.x + upv * p.y + fw * p.z) * s;
	v_wn = normalize(rt * n.x + upv * n.y + fw * n.z);
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(v_wn, 0.0)).xyz);
}

#include "res://shaders/ks_cel.gdshaderinc"

void fragment() {
	ALBEDO = mix(mix(coat, tip, smoothstep(0.35, 0.65, UV.y)), bill, step(0.5, COLOR.r));
	ROUGHNESS = 0.8;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	KS_AMBIENT
	IRRADIANCE.rgb *= 1.25;
}

void light() { KS_CEL_LIGHT(false) }
