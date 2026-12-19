extends SceneTree
# Въезжаем в бордюр под углом, затем пробуем уехать назад и вперёд.
var scn
var car
var t := 0.0
func _initialize() -> void:
	var gs = root.get_node("GameSettings")
	gs.current_mode = int(ARGS_MODE)
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
const ARGS_MODE := 1
func _physics_process(d: float) -> bool:
	t += d
	if t < 0.5: return false
	if t < 0.6:
		car.toggle_seatbelt(); car.toggle_headlights()
	if t < 3.0:
		Input.action_press("throttle", 0.7)
		if t > 1.6: Input.action_press("steer_right", 1.0)
	elif t < 5.0:
		Input.action_release("steer_right"); Input.action_press("throttle", 1.0)
	elif t < 5.1:
		Input.action_release("throttle"); car.shift_gear_down()
	elif t < 8.0:
		Input.action_press("throttle", 1.0); Input.action_press("steer_left", 0.5)
	if int(t * 2) != int((t - d) * 2):
		print("t=%.1f pos=%s v=%.1f gear=%d exam=%s hint=%s" % [t, car.global_position, car.telemetry.speed_kmh, car.current_gear, root.get_node("PddManager").is_exam_active, car.hint_text])
	if t > 8.0:
		for v in root.get_node("PddManager").violation_log: print("VIOL ", v["code"], " ", v["points"])
		return true
	return false
