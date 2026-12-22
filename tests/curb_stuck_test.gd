extends SceneTree
# Медленно упираемся в бордюр под углом 45°, затем: 1) газ вперёд с рулём от бордюра, 2) задний ход.
# Машина должна уехать в обоих случаях (не «застрять»).
var scn
var car
var t := 0.0
var phase := 0
var p_mark: Vector3
var results := []
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _place() -> void:
	# пр. Абылай хана, едем на север (-Z), правый бордюр на x≈-85.5; разворот на 45° вправо
	car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(180.0 - 45.0)), Vector3(-89.0, 0.4, 40.0))
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.sleeping = false
func _rel() -> void:
	for a in ["throttle", "brake", "steer_left", "steer_right"]: Input.action_release(a)
func _physics_process(d: float) -> bool:
	t += d
	if phase == 0 and t > 0.3:
		car.toggle_seatbelt(); _place(); phase = 1; t = 0.0
	elif phase == 1:
		# медленно ползём в бордюр 5 с
		Input.action_press("throttle", 0.25)
		if t > 5.0:
			_rel(); p_mark = car.global_position; phase = 2; t = 0.0
			print("AT CURB pos=", p_mark.snapped(Vector3.ONE * 0.01), " v=", car.telemetry.speed_kmh)
	elif phase == 2:
		# газ вперёд, руль влево (от бордюра)
		Input.action_press("throttle", 1.0); Input.action_press("steer_left", 1.0)
		if t > 3.0:
			var dd: float = car.global_position.distance_to(p_mark)
			results.append("forward_away moved=%.1f" % dd)
			_rel(); _place(); phase = 3; t = 0.0
	elif phase == 3:
		Input.action_press("throttle", 0.25)
		if t > 5.0:
			_rel(); p_mark = car.global_position; phase = 4; t = 0.0
			car.shift_gear_down()
	elif phase == 4:
		Input.action_press("throttle", 1.0)
		if t > 3.0:
			results.append("reverse moved=%.1f gear=%d" % [car.global_position.distance_to(p_mark), car.current_gear])
			_rel(); car.shift_gear_up(); _place(); phase = 5; t = 0.0
	elif phase == 5:
		# прямо через бордюр медленно (газ вперёд без руля)
		Input.action_press("throttle", 0.25)
		if t > 5.0:
			p_mark = car.global_position; phase = 6; t = 0.0
	elif phase == 6:
		Input.action_press("throttle", 1.0)
		if t > 3.0:
			results.append("forward_over moved=%.1f end=%s" % [car.global_position.distance_to(p_mark), car.global_position.snapped(Vector3.ONE * 0.1)])
			_rel(); phase = 7; t = 0.0
			# машина ставится прямо поверх бордюра (бордюр под серединой днища)
			car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-85.5, 0.6, 20.0))
			car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO; car.sleeping = false
	elif phase == 7:
		if t > 1.0:
			p_mark = car.global_position; phase = 8; t = 0.0
			print("STRADDLE y=%.2f" % car.global_position.y)
	elif phase == 8:
		Input.action_press("throttle", 1.0)
		if t > 3.0:
			results.append("straddle forward moved=%.1f" % car.global_position.distance_to(p_mark))
			_rel()
			car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-85.5, 0.6, 20.0))
			car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO; car.sleeping = false
			car.shift_gear_down(); phase = 9; t = 0.0
	elif phase == 9:
		if t > 1.0:
			Input.action_press("throttle", 1.0)
		if t > 4.0:
			results.append("straddle reverse moved=%.1f gear=%d" % [car.global_position.distance_to(Vector3(-85.5, car.global_position.y, 20.0)), car.current_gear])
			for r in results: print("RESULT ", r)
			for v in root.get_node("PddManager").violation_log: print("VIOL ", v["code"])
			return true
	return false
