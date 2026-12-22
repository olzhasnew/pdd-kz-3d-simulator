extends SceneTree
# Разгоняемся прямо на край подъёма Достык и смотровой площадки: машина не должна упасть вниз.
var scn
var car
var f := 0
var case_i := 0
var t := 0.0
var start_y := 0.0
var min_y := 999.0
var cases := [
	{"pos": Vector3(95.0, 5.0, 140.0), "yaw": -90.0, "name": "lower ramp → east"},
	{"pos": Vector3(95.0, 5.0, 140.0), "yaw": 90.0, "name": "lower ramp → west (wall)"},
	{"pos": Vector3(95.0, 9.6, 178.0), "yaw": 90.0, "name": "junction → west"},
	{"pos": Vector3(95.0, 13.5, 225.0), "yaw": -90.0, "name": "upper ramp → east"},
	{"pos": Vector3(95.0, 15.5, 255.0), "yaw": 0.0, "name": "summit → far end"},
	{"pos": Vector3(95.0, 15.5, 255.0), "yaw": -90.0, "name": "summit → west"},
	{"pos": Vector3(95.0, 13.5, 225.0), "yaw": 90.0, "name": "upper ramp → west"},
	{"pos": Vector3(95.0, 15.5, 255.0), "yaw": 90.0, "name": "summit → east"},
]
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
func _place() -> void:
	var c = cases[case_i]
	car.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(c["yaw"])), c["pos"])
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.sleeping = false
	t = 0.0
	min_y = 999.0
func _physics_process(d: float) -> bool:
	f += 1
	if f == 5:
		car.toggle_seatbelt()
		_place()
	if f < 5: return false
	t += d
	if t > 0.5 and t < 0.6: start_y = car.global_position.y
	if t > 0.5: min_y = minf(min_y, car.global_position.y)
	Input.action_press("throttle", 1.0)
	if int(t * 2) != int((t - d) * 2):
		print("   t=%.1f pos=%s v=%.1f gear=%d hb=%s hint=%s" % [t, car.global_position.snapped(Vector3.ONE * 0.1), car.telemetry.speed_kmh, car.current_gear, "%s ef=%.0f br=%.0f run=%s exam=%s quiz=%s" % [car.handbrake_engaged, car.engine_force, car.brake, car.engine_running, root.get_node("PddManager").is_exam_active, root.get_node("PddManager").is_paused_for_quiz], car.hint_text])
	if t > 7.0:
		var c = cases[case_i]
		print("CASE %-26s start_y=%.1f min_y=%.1f end=%s fell=%s" % [c["name"], start_y, min_y, car.global_position.snapped(Vector3.ONE * 0.1), str(start_y - min_y > 2.0)])
		case_i += 1
		if case_i >= cases.size(): return true
		_place()
	return false
