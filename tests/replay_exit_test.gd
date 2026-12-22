extends SceneTree
# Превышение у «Сергека», открываем повтор, жмём «✕ Выйти» — машина должна вернуться и снова ехать.
var scn
var car
var hud
var rec
var t := 0.0
var phase := 0
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
	hud = scn.get_node("CanvasLayer/ExamHUD")
	rec = scn.get_node("ViolationReplayRecorder")
func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("/tmp/replay_%s.png" % n)
func _state(tag: String) -> void:
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	print("%s pos=%s freeze=%s in_replay=%s cam=%s fov=%.0f replay_panel=%s v=%.1f" % [tag, car.global_position.snapped(Vector3.ONE * 0.1), car.freeze, root.get_node("PddManager").is_in_replay, cam.name if cam else "none", cam.fov if cam else 0.0, hud.replay_panel.visible, car.telemetry.speed_kmh])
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
			Input.action_press("throttle", 1.0)
			if t > 7.0 or rec.has_clips():
				Input.action_release("throttle")
				print("clips=", rec.clips.size(), " viol=", root.get_node("PddManager").violation_log.map(func(v): return v["code"]))
				_state("BEFORE")
				phase = 2; t = 0.0
		2:
			if t > 1.0:
				var ev := InputEventAction.new(); ev.action = "open_replay"; ev.pressed = true
				Input.parse_input_event(ev)
				phase = 3; t = 0.0
		3:
			if t > 2.0:
				_state("IN_REPLAY"); _shot("in")
				hud.replay_close_btn.emit_signal("pressed")
				phase = 4; t = 0.0
		4:
			if t > 2.0:
				_state("AFTER_EXIT"); _shot("after")
				phase = 5; t = 0.0
		5:
			Input.action_press("throttle", 1.0)
			if t > 3.0:
				_state("DRIVE_AGAIN"); _shot("drive")
				var p: Vector3 = car.global_position
				var good: bool = p.is_finite() and not root.get_node("PddManager").is_in_replay and not hud.replay_panel.visible and car.telemetry.speed_kmh > 20.0
				print("RESULT ", "OK" if good else "FAILED")
				return true
	return false
