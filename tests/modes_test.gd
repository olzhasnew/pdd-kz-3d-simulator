extends SceneTree
# Loads MainCity in every game mode, drives forward a bit, reports errors via the log.
var mode := 3
var frames := 0
var scn: Node = null
func _initialize() -> void:
	_load_mode()
func _load_mode() -> void:
	var gs = root.get_node("GameSettings")
	gs.current_mode = mode
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	frames = 0
	Input.action_press("throttle")
func _physics_process(_d: float) -> bool:
	frames += 1
	if frames == 240:
		var car = scn.get_node("PlayerCar")
		print("mode %d: speed=%.1f hb=%s pos=%s exam=%s paused=%s gear=%d eng=%s ef=%.0f br=%.0f" % [mode, car.telemetry.speed_kmh, car.handbrake_engaged, car.global_position, root.get_node("PddManager").is_exam_active, root.get_node("PddManager").is_paused_for_quiz, car.current_gear, car.engine_running, car.engine_force, car.brake])
		Input.action_release("throttle")
		scn.queue_free()
		mode += 1
		if mode >= root.get_node("GameSettings").GameMode.size():
			return true
		_load_mode()
	return false
