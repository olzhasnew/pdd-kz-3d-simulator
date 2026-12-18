extends SceneTree
# Едем по правилам по пр. Абылай хана: ремень, фары, 45 км/ч, полная остановка у знака STOP.
var scn
var car
var t := 0.0
var phase := 0
var stop_t := 0.0
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = root.get_node("GameSettings").GameMode.FREE_DRIVE
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _blocked() -> bool:
	for p in root.get_tree().get_nodes_in_group("pedestrians"):
		var l: Vector3 = car.global_transform.affine_inverse() * p.global_position
		if l.z > 0.0 and l.z < 12.0 and absf(l.x) < 6.0:
			return true
	return false
func _drive(target_kmh: float) -> void:
	if _blocked(): target_kmh = 0.0
	var spd: float = car.telemetry.speed_kmh
	if spd < target_kmh - 2.0:
		Input.action_press("throttle", clampf((target_kmh - spd) / 15.0, 0.25, 1.0)); Input.action_release("brake")
	elif target_kmh == 0.0:
		Input.action_release("throttle"); Input.action_press("brake", 1.0)
	elif spd > target_kmh + 3.0:
		Input.action_release("throttle"); Input.action_press("brake", 0.5)
	else:
		Input.action_release("throttle"); Input.action_release("brake")
	# держим центр полосы x = -93.125, курс на -z
	var err: float = car.global_position.x - (-93.125)
	var fwd: Vector3 = car.global_transform.basis.z
	var heading_err: float = fwd.x
	var steer: float = clampf(err * 0.35 + heading_err * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if steer > 0.05: Input.action_press("steer_left", steer)
	elif steer < -0.05: Input.action_press("steer_right", -steer)
func _physics_process(d: float) -> bool:
	t += d
	if t < 1.0: return false
	if phase == 0:
		car.toggle_seatbelt(); car.toggle_headlights(); phase = 1
	var z: float = car.global_position.z
	match phase:
		1:
			_drive(45.0 if z > 30.0 else 15.0)
			if z < 14.5:
				phase = 2
		2:
			Input.action_release("throttle"); Input.action_press("brake", 1.0)
			if car.telemetry.is_stopped:
				stop_t += d
				if stop_t > 2.0: phase = 3; Input.action_release("brake")
		3:
			_drive(40.0)
			if z < -70.0: phase = 4
		4:
			_drive(0.0); Input.action_press("brake", 1.0)
			if car.telemetry.is_stopped: phase = 5
	if int(t * 2) != int((t - d) * 2):
		print("t=%.1f ph=%d z=%.1f x=%.2f v=%.1f viol=%d" % [t, phase, z, car.global_position.x, car.telemetry.speed_kmh, root.get_node("PddManager").violation_log.size()])
	if phase == 5 or t > 90.0:
		for v in root.get_node("PddManager").violation_log: print("VIOL ", v["code"], " | ", v["description"], " @t=", v["elapsed_sec"])
		return true
	return false
