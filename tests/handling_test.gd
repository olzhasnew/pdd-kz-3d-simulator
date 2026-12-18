extends SceneTree
# Handling probe: accelerate straight, then full steer; prints slip angle, roll and bounce.
var car
var t := 0.0
var last_y := 0.0
func _initialize() -> void:
	var scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
	root.get_node("GameSettings").current_mode = 7
func _physics_process(delta: float) -> bool:
	t += delta
	if t > 0.5 and t < 4.0: Input.action_press("throttle")
	if t >= 4.0: Input.action_release("throttle")
	if t > 4.0 and t < 6.5: Input.action_press("steer_left")
	if t >= 6.5: Input.action_release("steer_left")
	if t > 6.5 and t < 9.0: Input.action_press("brake")
	if t >= 9.0: Input.action_release("brake")
	if int(t * 4) != int((t - delta) * 4):
		var v: Vector3 = car.linear_velocity
		var fwd: Vector3 = car.global_transform.basis.z
		var slip := 0.0
		if v.length() > 1.0:
			slip = rad_to_deg(fwd.signed_angle_to(Vector3(v.x, 0, v.z).normalized(), Vector3.UP))
		var roll := rad_to_deg(car.global_rotation.z)
		var pitch := rad_to_deg(car.global_rotation.x)
		print("t=%.2f v=%.1f slip=%.1f roll=%.1f pitch=%.1f y=%.3f yawrate=%.1f" % [t, v.length() * 3.6, slip, roll, pitch, car.global_position.y, rad_to_deg(car.angular_velocity.y)])
	return t > 10.0
