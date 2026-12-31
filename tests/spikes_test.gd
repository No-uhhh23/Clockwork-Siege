extends SceneTree
## The spike ring (CastleView._build_spikes): in every realm, at every radius of the outer wall and in every grade its bays stand on the ground,
## clear of the wall's stones, inside the strip that cuts (outer_r - 0.3 .. + 3.2), and only the sections the castle has are shown.
## xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/spikes_test.gd   (not --headless: it forgets where the copies of a MultiMesh stand)
var bad := 0
func ok(c: bool, t: String) -> void:
	if not c: bad += 1; print("FAIL  ", t)

func _init() -> void:
	await process_frame
	root.disable_3d = true
	var W := root.get_node("World"); var C := root.get_node("Castle"); var n := 0
	for map in 12:
		W.build(map); await process_frame
		for stage in ([1, 17, 33, 50] if map == 0 else [1, 50]):
			for lv in ([0, 1, 5, 8, 9, 10, 11, 12] if map == 0 else [3, 12]):
				C.castle_stage(stage, {"walls": 9, "stakes": lv}, "gun")
				var tag := "map %d stage %d stakes %d: " % [map, stage, lv]
				var ring: Node3D = C.view.perim.get_node_or_null("SpikeRing")
				ok(ring != null and ring.get_child_count() == 8, tag + "eight sections")
				if ring == null: continue
				ok(C.view.perim.find_children("spikes_*", "MeshInstance3D", true, false).is_empty(), tag + "none of the old ones")
				ok(ring.get_children().filter(func(s): return s.visible).size() == mini(8, lv), tag + "as many sections as were bought")
				for j in 8:
					var s: MultiMeshInstance3D = ring.get_child(j)
					ok(s.visible == C.spike_on[j], tag + "section %d" % j)
					ok(s.multimesh.mesh == C.view._bays[clampi(lv - 8, 0, 4)], tag + "the right grade")
					for i in s.multimesh.instance_count:
						var x: Transform3D = s.global_transform * s.multimesh.get_instance_transform(i)
						var box: AABB = s.multimesh.mesh.get_aabb(); n += 1
						ok(C.sec_idx(atan2(x.origin.z, x.origin.x)) == j, tag + "stands in its own eighth")
						ok(absf(x.basis.x.length() - 1.0) < 0.12 and absf(x.basis.y.length() - 1.0) < 0.001 and absf(x.basis.z.length() - 1.0) < 0.001, tag + "not stretched (%s)" % x.basis.get_scale())
						var r := Vector2(x.origin.x, x.origin.z).length()
						ok(r + box.position.z > C.outer_r() + 1.0 and r + box.end.z < C.outer_r() + 3.2, tag + "between the stones and the end of the strip")
						for q: Vector3 in [Vector3(-0.87, 0, 0.7), Vector3(0.87, 0, 0.7), Vector3(-0.85, 0, 1.3), Vector3(0.85, 0, 1.3)]:
							var f := x * q; var up: float = f.y - W.ground_y(f.x, f.z)
							ok(up < 0.1 and up > -0.45, tag + "bay %d.%d foot %.2f m off the ground" % [j, i, up])
	print("spikes_test: %d bays, %s" % [n, "PASS" if bad == 0 else "FAIL %d" % bad]); quit(bad)
