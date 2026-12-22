extends SceneTree
# АКПП: тормоз до остановки — остаётся D; повторное нажатие [↓] стоя — R и едем назад; [↑] — снова D.
var scn
var car
var t := 0.0
var phase := 0
var p0: Vector3
var ok := true
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	root.get_node("GameSettings").use_manual_transmission = false
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _fwd() -> float:
	return (car.global_position - p0).dot(car.global_transform.basis.z)
func _check(name: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL ") + name, " gear=", car.current_gear, " moved=%.1f" % _fwd())
	ok = ok and cond
func _physics_process(d: float) -> bool:
	t += d
	match phase:
		0:
			if t > 0.5:
				car.toggle_seatbelt(); car.toggle_headlights()
				car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(5.0, 0.4, 93.0))
				car.sleeping = false
				phase = 1; t = 0.0
		1:
			Input.action_press("throttle")
			if t > 2.5:
				Input.action_release("throttle"); Input.action_press("brake"); phase = 2; t = 0.0
		2:
			if t > 3.0:
				_check("held brake to a stop stays in D", car.current_gear == 1 and car.telemetry.speed_kmh < 1.0)
				Input.action_release("brake"); phase = 3; t = 0.0
		3:
			if t > 0.3:
				p0 = car.global_position; Input.action_press("brake"); phase = 4; t = 0.0
		4:
			if t > 3.0:
				_check("second press of down = R and drives backward", car.current_gear == -1 and _fwd() < -2.0)
				Input.action_release("brake"); p0 = car.global_position; Input.action_press("throttle"); phase = 5; t = 0.0
		5:
			if t > 4.0:
				_check("up = brake, then D and drives forward", car.current_gear == 1 and _fwd() > 5.0)
				Input.action_release("throttle")
				print("RESULT ", "OK" if ok else "FAILED")
				return true
	return false
