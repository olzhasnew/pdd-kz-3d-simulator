extends SceneTree
# Headless smoke test: loads MainCity, holds keys, prints car state.
# Run from project folder: godot --headless -s res://tests/drive_test.gd
var car
var hud
var t := 0.0
var step := 0
var steps := [
	[1.0, "start", []],
	[0.0, "seatbelt", []],
	[1.0, "lights", []],
	[3.0, "press", ["throttle"]],
	[0.0, "report", []],
	[0.0, "release", ["throttle"]],
	[0.0, "press", ["brake"]],
	[4.0, "report", []],
	[0.0, "release", ["brake"]],
	[0.0, "gear_down", []],
	[0.0, "press", ["throttle"]],
	[3.0, "report", []],
	[0.0, "release", ["throttle"]],
	[0.0, "end", []],
]
var wait := 0.0

func _initialize() -> void:
	var scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
	hud = scn.get_node("CanvasLayer/ExamHUD")

func _report(tag: String) -> void:
	var pdd = root.get_node("PddManager")
	for v in pdd.violation_log: print("   VIOL: ", v["code"], " ", v["points"], " ", v["description"], " t=", v["elapsed_sec"])
	print("pos=", car.global_position, " lane=", (car.telemetry.current_lane.street_name + " " + str(car.telemetry.current_lane.speed_limit_kmh)) if car.telemetry.current_lane else "none")
	print("[t=%.1f] %s speed=%.1f km/h gear=%d hb=%s fwd_vel=%.2f hint='%s' paused=%s violations=%d" % [
		t, tag, car.telemetry.speed_kmh, car.current_gear, car.handbrake_engaged,
		car.linear_velocity.dot(car.global_transform.basis.z), car.hint_text,
		pdd.is_paused_for_quiz, pdd.violation_log.size()])

func _physics_process(delta: float) -> bool:
	t += delta
	wait -= delta
	while wait <= 0.0 and step < steps.size():
		var s = steps[step]
		step += 1
		match s[1]:
			"start": _report("start")
			"press": for a in s[2]: Input.action_press(a)
			"release": for a in s[2]: Input.action_release(a)
			"gear_down": car.shift_gear_down()
			"seatbelt": car.toggle_seatbelt()
			"lights": car.toggle_headlights()
			"report": _report("report")
			"end":
				_report("end")
				return true
		wait = s[0]
	return false
