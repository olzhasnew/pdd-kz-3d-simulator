extends SceneTree
# Plays the beginner tutorial with realistic inputs and checks each step advances.
var car
var tut
var scn
var t := 0.0
var step_t := 0.0
var last_step := -1
var phase := 0
var city_phase := 0
var city_t := 0.0
func _city(d: float) -> bool:
	city_t += d
	if city_t < 1.0: return false
	var c = current_scene.get_node("PlayerCar")
	if city_phase == 1:
		print("city: mode=", root.get_node("GameSettings").current_mode, " pos=", c.global_position, " exam_active=", root.get_node("PddManager").is_exam_active)
		Input.action_press("throttle")
		city_phase = 2
	elif city_t > 5.0:
		print("city after 4s: speed=%.1f pos=%s" % [c.telemetry.speed_kmh, c.global_position])
		return true
	return false
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 0
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	current_scene = scn
	car = scn.get_node("PlayerCar")
	tut = scn.get_node("TutorialDirector")
	tut.tip_message.connect(func(s): print("   TIP: ", s))
	tut.tutorial_finished.connect(func(): print("TUTORIAL FINISHED t=%.1f" % t))
func _rel_all() -> void:
	for a in ["throttle", "brake", "steer_left", "steer_right"]:
		Input.action_release(a)
func _physics_process(d: float) -> bool:
	t += d
	if t < 1.0: return false
	if city_phase > 0:
		return _city(d)
	if not tut.is_active and t > 2.0:
		print("done active=false step=", tut.current_step)
		var hud = scn.get_node("CanvasLayer/ExamHUD")
		print("result panel visible=", hud.result_panel.visible, " city btn=", hud._city_drive_btn != null)
		_rel_all()
		hud._city_drive_btn.emit_signal("pressed")
		city_phase = 1
		return false
	if tut.current_step != last_step:
		_rel_all()
		print("[t=%.1f] -> step %d  speed=%.1f gear=%d hb=%s" % [t, tut.current_step + 1, car.telemetry.speed_kmh, car.current_gear, car.handbrake_engaged])
		last_step = tut.current_step
		step_t = 0.0
		phase = 0
	step_t += d
	if step_t > 15.0:
		print("STUCK on step ", tut.current_step + 1, " speed=", car.telemetry.speed_kmh, " stopped=", car.telemetry.is_stopped, " hb=", car.handbrake_engaged, " steer=", rad_to_deg(car.steering))
		return true
	match tut.current_step:
		0: if phase == 0: car.toggle_headlights(); phase = 1
		1: if phase == 0: car.toggle_handbrake(); phase = 1
		2: Input.action_press("throttle")
		3: Input.action_press("brake")
		4:
			if phase == 0: car.toggle_left_blinker(); phase = 1
			elif step_t > 0.5 and phase == 1: car.toggle_right_blinker(); phase = 2
		5:
			Input.action_press("throttle") if car.telemetry.speed_kmh < 15 else Input.action_release("throttle")
			if step_t > 1.5 and step_t < 2.5: Input.action_press("steer_left")
			else: Input.action_release("steer_left")
			if step_t > 2.7 and step_t < 3.7: Input.action_press("steer_right")
			else: Input.action_release("steer_right")
		6:
			Input.action_press("brake")
			if phase == 0: car.switch_camera(); car.cycle_mirror_mode(); phase = 1
		7:
			if car.telemetry.speed_kmh > 1.0 and car.current_gear != -1:
				Input.action_press("brake")
			else:
				Input.action_release("brake")
				if car.current_gear != -1: car.shift_gear_down()
				else: Input.action_press("throttle")
		8:
			# user-like: press brake, then handbrake as soon as speed is low (before fully stopped)
			Input.action_release("throttle")
			Input.action_press("brake")
			if phase == 0 and car.telemetry.speed_kmh < 3.0: car.toggle_handbrake(); phase = 1
			if phase == 1 and step_t > 1.0: Input.action_release("brake"); phase = 2
		9:
			if phase == 0:
				Input.action_release("brake")
				if car.current_gear != 1:
					car.shift_gear_up(); car.shift_gear_up()
				if car.current_gear == 1: phase = 1
			elif phase == 1:
				if not car.telemetry.right_blinker: car.toggle_right_blinker()
				if car.handbrake_engaged: car.toggle_handbrake()
				phase = 2
			else:
				Input.action_press("throttle")
	return false
