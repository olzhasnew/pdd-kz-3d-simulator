extends SceneTree
# Сенсорное управление настоящими событиями касаний: кнопки двумя пальцами, палец вперёд/назад/вбок,
# в книжном и альбомном окне.
#   godot --headless --path . -s res://tests/touch_test.gd
var gs
var scn
var car
var ui
var t := 0.0
var phase := 0
var p0: Vector3
var heading0 := 0.0
var fails := 0
var portrait := true
var origin: Vector2

func _initialize() -> void:
	gs = root.get_node("GameSettings")

func _start() -> void:
	root.size = Vector2i(1080, 2400) if portrait else Vector2i(2400, 1080)
	gs.current_mode = 7
	gs.use_manual_transmission = false
	gs.show_touch_controls = true
	gs.touch_drag_enabled = true
	root.get_node("ScreenLayout").refresh()
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
	ui = scn.get_node("CanvasLayer/ExamHUD/TouchDriveOverlay")

func _check(name: String, cond: bool) -> void:
	print("PASS " if cond else "FAIL ", "portrait " if portrait else "landscape ", name,
		"  gear=%d speed=%.1f moved=%.1f" % [car.current_gear, car.telemetry.speed_kmh, _fwd()])
	if not cond:
		fails += 1

func _fwd() -> float:
	return (car.global_position - p0).dot(car.global_transform.basis.z)

func _touch(id: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = root.get_final_transform() * pos
	e.pressed = down
	Input.parse_input_event(e)

func _drag(id: int, pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = root.get_final_transform() * pos
	Input.parse_input_event(e)

func _mid(key: Control) -> Vector2:
	return key.get_rect().get_center()

func _next() -> void:
	phase += 1
	t = 0.0

func _place_car() -> void:
	car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(5.0, 0.4, 93.0))
	car.linear_velocity = Vector3.ZERO
	car.sleeping = false

func _physics_process(d: float) -> bool:
	t += d
	match phase:
		0:
			_start()
			_next()
		1:
			if t > 0.6:
				var scr := root.get_visible_rect()
				var inside := true
				for k in ui._keys:
					inside = inside and scr.encloses(k.get_rect())
				_check("all buttons on screen %s" % scr.size, inside)
				_place_car()
				p0 = car.global_position
				_touch(0, _mid(ui._pedal_keys[1]), true)
				_next()
		2:
			if t > 2.0:
				_check("gas button drives", _fwd() > 3.0)
				_touch(1, _mid(ui._steer_keys[1]), true)
				_next()
		3:
			if t > 0.4:
				_check("gas + right with two fingers", gs.touch_throttle == 1.0 and gs.touch_steer == 1.0 and car.steering < -0.05)
				_touch(1, _mid(ui._steer_keys[1]), false)
				_touch(0, _mid(ui._pedal_keys[1]), false)
				_next()
		4:
			if t > 0.2:
				_check("released", gs.touch_throttle == 0.0 and gs.touch_steer == 0.0)
				_place_car()
				p0 = car.global_position
				origin = root.get_visible_rect().size * Vector2(0.5, 0.55)
				_touch(3, origin, true)
				_drag(3, origin + Vector2(0, -120))
				_next()
		5:
			if t > 2.0:
				_check("finger forward drives forward", _fwd() > 3.0)
				_drag(3, origin + Vector2(80, -80))
				_next()
		6:
			if t > 0.3:
				_check("finger right steers right", car.steering < -0.03 and gs.touch_throttle > 0.3)
				_drag(3, origin + Vector2(-80, -80))
				_next()
		7:
			if t > 0.4:
				_check("finger left steers left", car.steering > 0.03)
				_drag(3, origin + Vector2(0, 120))
				_next()
		8:
			if t > 3.0:
				_check("finger back stops, stays in D", car.telemetry.speed_kmh < 1.0 and car.current_gear == 1)
				_drag(3, origin)
				_next()
		9:
			if t > 0.2:
				p0 = car.global_position
				_drag(3, origin + Vector2(0, 120))
				_next()
		10:
			if t > 2.5:
				_check("finger back again reverses", car.current_gear == -1 and _fwd() < -1.5)
				_drag(3, origin + Vector2(0, -120))
				_next()
		11:
			if t > 4.0:
				_check("finger forward goes forward again", car.current_gear == 1 and car.telemetry.speed_kmh > 3.0)
				_touch(3, origin, false)
				_next()
		12:
			if t > 0.1:
				_check("finger up releases", gs.touch_throttle == 0.0 and gs.touch_brake == 0.0)
				scn.free()
				if portrait:
					portrait = false
					phase = 0
					return false
				print("RESULT ", "OK" if fails == 0 else "FAILED")
				quit(1 if fails > 0 else 0)
				return true
	return false
