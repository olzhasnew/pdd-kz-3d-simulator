extends SceneTree
var scn
var f := 0
func _initialize() -> void:
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _process(_d: float) -> bool:
	f += 1
	if f < 3: return false
	var regions := {
		"W_n": Rect2(-181, -86, 76, 76), "W_s": Rect2(-181, 9, 76, 76),
		"N_w": Rect2(-86, -181, 76, 76), "N_e": Rect2(9, -181, 76, 76),
		"S_w": Rect2(-86, 104, 76, 76), "S_e": Rect2(9, 104, 76, 76),
		"E_n": Rect2(104, -86, 76, 76), "E_s": Rect2(104, 9, 76, 76),
		"NW": Rect2(-181,-181,76,76), "SW": Rect2(-181,104,76,76),
	}
	for k in regions:
		var r: Rect2 = regions[k]
		var hits := {}
		for m in scn.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null: continue
			var ab: AABB = m.global_transform * m.get_aabb()
			if ab.size.x > 900: continue
			var r2 := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)
			if r.intersects(r2):
				var top: Node = m.get_parent()
				while top.get_parent() != scn: top = top.get_parent()
				hits[top.name] = true
		print(k, " -> ", hits.keys())
	return true
