extends SceneTree
# Teleports the car off the map and upside down; checks that it is put back on the road.
var car
var t := 0.0
var step := 0
func _initialize() -> void:
	var scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _physics_process(delta: float) -> bool:
	t += delta
	if step == 0 and t > 2.0:
		step = 1
		car.global_position = Vector3(500, 5, 0)
	elif step == 1 and t > 2.5:
		step = 2
		print("after off-map: pos=", car.global_position, " hint=", car.hint_text)
		car.global_transform = Transform3D(Basis(Vector3.FORWARD, PI), car.global_position + Vector3.UP * 1.0)
	elif step == 2 and t > 6.0:
		print("after flip: up=", car.global_transform.basis.y, " pos=", car.global_position, " hint=", car.hint_text)
		return true
	return false
