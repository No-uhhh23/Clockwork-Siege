class_name CapWaves
extends Node3D
## The katana's flying cuts (KWAVE): the line his blade has just drawn leaves it and flies out from him, over the lie of the land. It opens wide, then closes from both
## ends into its middle. Each is a CapBlade; CapArt.update_waves moves them and makes them cut.

const MOST := 24
var _free: Array[CapBlade] = []
var _n := 0

## a line for one cut: P its path, from `hub`, `rise` how the field climbs under each point; null when too many are out
func open(P: PackedVector3Array, hub: Vector3, rise: PackedVector4Array, length: float, form: int) -> CapBlade:
	var b: CapBlade = _free.pop_back() if _free.size() else null
	if b == null:
		if _n >= MOST: return null
		b = CapBlade.new(); add_child(b); _n += 1
	var I := PackedVector3Array(); I.resize(CapBlade.N)
	for i in CapBlade.N: I[i] = Vector3(hub.x - P[i].x, 0.0, hub.z - P[i].z).normalized()
	b.visible = false; b.look(form); b.path(P, I, length)
	var m := b.mat
	m.set_shader_parameter("hub", hub); m.set_shader_parameter("gnd", rise); m.set_shader_parameter("seed", randf() * 50.0); m.set_shader_parameter("lead", 0.0)
	return b

## f = its age 0 .. 1, fly = m flown
func draw(b: CapBlade, f: float, fly: float, length: float, w: float, power: float) -> void:
	var m := b.mat; var shut := length * 0.5 * pow(maxf(0.0, (f - 0.3) / 0.7), 1.7) * 0.96; var left := length - 2.0 * shut
	b.visible = true
	m.set_shader_parameter("fly", fly); m.set_shader_parameter("far", maxf(f, 1e-4))
	m.set_shader_parameter("open", Vector4(shut, length - shut, left * 0.5, left * 0.5))
	m.set_shader_parameter("width", w * minf(1.0, left / 1.4)); m.set_shader_parameter("peel", 0.3 + 2.2 * f)
	m.set_shader_parameter("power", power * minf(1.0, f / 0.08 + 0.3) * (1.0 - 0.5 * f * f))

func close(b: CapBlade) -> void:
	if b == null or not is_instance_valid(b): return
	b.visible = false; _free.append(b)
