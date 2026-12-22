extends SceneTree
# Ищет обрывы: перепад высоты твёрдой поверхности > 1.2 м между соседними точками сетки 2 м
var scn
var f := 0
var names := {}
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _h(space, x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 80, z), Vector3(x, -20, z))
	var r = space.intersect_ray(q)
	if r.is_empty(): return -99.0
	var c = r["collider"]
	if c is RigidBody3D or c is CharacterBody3D or c is Area3D: return -50.0
	names[Vector2(x, z)] = str(c.get_path()).replace(str(scn.get_path()), "")
	return r["position"].y
func _physics_process(_d: float) -> bool:
	f += 1
	if f < 10: return false
	var space = scn.get_world_3d().direct_space_state
	var step := 2.0
	var hs := {}
	for ix in range(-200, 201):
		for iz in range(-200, 201):
			hs[Vector2i(ix, iz)] = _h(space, ix * step, iz * step)
	var cells := {}
	for k in hs:
		var h: float = hs[k]
		if h < -40: continue
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var k2: Vector2i = k + d
			if not hs.has(k2): continue
			var h2: float = hs[k2]
			if h2 < -40: continue
			if absf(h - h2) > 1.2 and maxf(h, h2) > 1.5:
				var hk: Vector2i = k if h > h2 else k2
				var nm: String = names.get(Vector2(hk.x * step, hk.y * step), "?")
				nm = nm.get_slice("/", 1) + "/" + nm.get_slice("/", 2)
				if not cells.has(nm): cells[nm] = [hk * 2, maxf(h, h2), 0]
				cells[nm][2] += 1
	for c in cells:
		print("CLIFF ", c, " ", cells[c])
	print("TOTAL ", cells.size())
	return true
