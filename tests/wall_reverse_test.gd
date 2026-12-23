extends SceneTree
# Удар в стену (как в здание) и сразу [↓]: машина должна поехать назад без отпускания/повторного нажатия.
# Случаи: A — держим тормоз с ходу до удара; B — упёрлись газом, потом [↓]; C — то же со стиком телефона.
var scn
var car
var t := 0.0
var phase := 0
var case_i := 0
var wall: StaticBody3D
var p0: Vector3
var bad := 0
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	root.get_node("GameSettings").use_manual_transmission = false
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _release_all() -> void:
	Input.action_release("throttle"); Input.action_release("brake")
	var gs = root.get_node("GameSettings")
	gs.touch_brake = 0.0; gs.touch_throttle = 0.0
func _down(v: float) -> void:
	if case_i == 2: root.get_node("GameSettings").touch_brake = v
	elif v > 0.0: Input.action_press("brake", v)
	else: Input.action_release("brake")
func _physics_process(d: float) -> bool:
	t += d
	match phase:
		0:
			if t < 0.5: return false
			if case_i == 0:
				car.toggle_seatbelt(); car.toggle_headlights()
			_release_all()
			if wall: wall.queue_free()
			car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(5.0, 0.4, 93.0))
			car.linear_velocity = Vector3.ZERO; car.angular_velocity = Vector3.ZERO
			car.current_gear = 1; car.sleeping = false
			wall = StaticBody3D.new()
			var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.0, 6.0, 12.0); cs.shape = bs
			wall.add_child(cs); scn.add_child(wall)
			wall.global_position = Vector3(-30.0, 3.0, 93.0)
			phase = 1; t = 0.0
		1:
			Input.action_press("throttle")
			if case_i == 0 and car.global_position.x < -22.0:
				Input.action_release("throttle"); _down(1.0) # тормоз зажат с ходу
			if (t > 3.0 and car.global_position.x < -24.0 and car.telemetry.speed_kmh < 2.0) or t > 12.0:
				Input.action_release("throttle")
				if case_i != 0: _down(1.0)
				print("CASE %d hit wall: x=%.1f speed=%.1f gear=%d" % [case_i, car.global_position.x, car.telemetry.speed_kmh, car.current_gear])
				p0 = car.global_position
				phase = 2; t = 0.0
		2:
			if t > 1.0 and t < 1.0 + d: print("  after 1s: gear=%d back=%.1f" % [car.current_gear, car.global_position.x - p0.x])
			if t > 2.5:
				var back: float = car.global_position.x - p0.x # назад от стены = +x
				var ok: bool = car.current_gear == -1 and back > 1.5
				print("  gear=%d moved_back=%.1f %s" % [car.current_gear, back, "PASS" if ok else "FAIL"])
				if not ok: bad += 1
				_down(0.0)
				case_i += 1; phase = 0; t = 0.0
				if case_i > 2:
					print("RESULT ", "OK" if bad == 0 else "FAILED %d" % bad); return true
	return false
