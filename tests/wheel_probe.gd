extends SceneTree
var scn
var f := 0
func _initialize() -> void:
	root.get_node("GameSettings").selected_car_model = 3
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 180:
		var car = scn.get_node("PlayerCar")
		for w in ["WheelFL","WheelRR"]:
			var wh = car.get_node(w)
			print(w, " cp=", wh.get_contact_point() if wh.has_method("get_contact_point") else "-", " local=", car.global_transform.affine_inverse() * wh.global_position, " r=", wh.wheel_radius, " contact=", wh.is_in_contact())
		var q := PhysicsRayQueryParameters3D.create(car.global_position + Vector3(0, 3, 0), car.global_position + Vector3(0, -5, 0))
		q.exclude = [car.get_rid()]
		var hit = car.get_world_3d().direct_space_state.intersect_ray(q)
		print("ground local y=", (car.global_transform.affine_inverse() * hit["position"]).y if hit else "none")
		print("car y=", car.global_position.y, " up=", car.global_transform.basis.y)
		return true
	return false
