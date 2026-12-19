extends SceneTree
# Машина стоит поперёк зебры. Пешеход должен обойти её, а не толкать.
var scn
var car
var f := 0
var ped
var start_pos: Vector3
var min_d := 99.0
var max_z := -99.0
var phases := {}
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 5:
		car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90)), Vector3(-10.0, 0.4, 0.0))
		car.linear_velocity = Vector3.ZERO
		for p in scn.get_children():
			if p.has_method("_can_start_crossing") and absf(p.point_a.x + 10.0) < 0.1 and absf(p.point_a.z + 8.5) < 0.1:
				ped = p
		print("ped=", ped.archetype_name if ped else "none")
	if f == 60:
		start_pos = car.global_position
	if f > 60 and ped:
		if ped.visible:
			min_d = minf(min_d, Vector2(ped.global_position.x, ped.global_position.z).distance_to(Vector2(car.global_position.x, car.global_position.z)))
		max_z = maxf(max_z, ped.global_position.z)
		phases[ped.phase] = true
	if f % 600 == 0:
		print("t=%d car_shift=%.3f ped=%s phase=%d vis=%s min_d=%.2f" % [f / 60, car.global_position.distance_to(start_pos), ped.global_position, ped.phase, ped.visible, min_d])
	if f >= 60 * 120:
		print("RESULT car_shift=%.3f min_dist=%.2f ped_max_z=%.1f phases=%s" % [car.global_position.distance_to(start_pos), min_d, max_z, phases.keys()])
		return true
	return false
