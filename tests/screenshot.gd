extends SceneTree
# Renders a few screenshots of MainCity (needs a display, e.g. xvfb-run).
var frames := 0
var scn
var shots := [
	{"name": "chase", "cam": null},
	{"name": "car_front", "pos": Vector3(3.6, 1.4, 4.8), "look": Vector3(0, 0.7, 0)},
	{"name": "car_side", "pos": Vector3(-5.5, 1.2, -1.2), "look": Vector3(0, 0.7, 0)},
	{"name": "car_top", "pos": Vector3(3.5, 3.4, -4.0), "look": Vector3(0, 0.8, 0)},
	{"name": "car_rear", "pos": Vector3(-1.2, 1.0, -5.0), "look": Vector3(0, 0.7, 0)},
	{"name": "car_close", "pos": Vector3(1.0, 0.8, 4.8), "look": Vector3(0, 0.4, 1.5)},
	{"name": "aerial", "pos": Vector3(30.0, 45.0, -60.0), "look": Vector3(0, 0, 40.0)},
	{"name": "street_w", "pos": Vector3(-2.0, 2.0, 6.0), "look": Vector3(-8.0, 1.5, -40.0)},
	{"name": "street", "pos": Vector3(4.0, 3.5, -14.0), "look": Vector3(0, 1.0, 30.0)},
]
var idx := 0
var cam: Camera3D
func _initialize() -> void:
	root.get_node("GameSettings").selected_car_model = 3
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _process(_d: float) -> bool:
	frames += 1
	if frames < 90:
		return false
	if (frames - 90) % 30 != 0:
		return false
	if idx > 0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("/tmp/shot_%s.png" % shots[idx - 1]["name"])
		print("saved ", shots[idx - 1]["name"])
	if idx >= shots.size():
		return true
	var s = shots[idx]
	var car: Node3D = scn.get_node("PlayerCar")
	if s.has("pos"):
		if cam == null:
			cam = Camera3D.new()
			scn.add_child(cam)
			for c in scn.find_children("*", "Camera3D", true, false):
				if c != cam: c.set_physics_process(false); c.set_process(false)
			scn.get_node("CanvasLayer").visible = false
		cam.global_position = car.to_global(s["pos"])
		cam.look_at(car.to_global(s["look"]), Vector3.UP)
		cam.current = true
	idx += 1
	return false
