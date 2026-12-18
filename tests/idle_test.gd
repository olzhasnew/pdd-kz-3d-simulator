extends SceneTree
var scn
var f := 0
func _initialize() -> void:
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _physics_process(_d: float) -> bool:
	f += 1
	var car = scn.get_node("PlayerCar")
	if f == 2:
		car.body_entered.connect(func(b): print("  HIT by ", b.name, " ", b.get_class(), " at t=", f/60.0, " ", b.global_position))
	if f % 60 == 0:
		print("t=", f/60.0, " pos=", car.global_position, " spd=", car.telemetry.speed_kmh, " viol=", root.get_node("PddManager").violation_log.size(), " lane=", car.telemetry.current_lane.street_name if car.telemetry.current_lane else "none")
	if f == 600:
		for v in root.get_node("PddManager").violation_log: print(v["code"], " ", v["description"])
		return true
	return false
