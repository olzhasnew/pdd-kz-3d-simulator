extends SceneTree
# Снимки города с заданных точек: VIEWS = [[имя, позиция камеры, куда смотрит], ...]
var VIEWS := [
	["hill_side", Vector3(40, 14, 150), Vector3(95, 6, 180)],
	["hill_east", Vector3(150, 12, 200), Vector3(95, 10, 200)],
	["hill_drive", Vector3(92, 7.5, 150), Vector3(93, 11, 190)],
]
var f := 0
var i := 0
var scn
var cam: Camera3D
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	if OS.get_environment("Q") != "": root.get_node("GameSettings").graphics_quality = int(OS.get_environment("Q"))
	var env_views = OS.get_environment("VIEWS")
	if env_views != "":
		VIEWS = str_to_var(env_views)
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		cam = Camera3D.new()
		cam.far = 3000
		scn.add_child(cam)
		cam.current = true
		for n in scn.find_children("*", "CanvasLayer", true, false): n.visible = false
	if f >= 30 and (f - 30) % 20 == 0:
		if i > 0:
			root.get_viewport().get_texture().get_image().save_png("/tmp/view_%s.png" % VIEWS[i - 1][0])
		if i >= VIEWS.size(): return true
		cam.global_position = VIEWS[i][1]
		cam.look_at(VIEWS[i][2])
		i += 1
	return false
