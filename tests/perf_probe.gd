extends SceneTree
# Считает узлы, сетки и draw calls с камеры игрока (нужен дисплей: xvfb-run).
var f := 0
var scn
func _initialize() -> void:
	root.get_node("GameSettings").current_mode = 7
	var q = OS.get_environment("Q")
	if q != "": root.get_node("GameSettings").graphics_quality = int(q)
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
func _process(_d: float) -> bool:
	f += 1
	if f == 60:
		var meshes: int = scn.find_children("*", "MeshInstance3D", true, false).size()
		var nodes: int = scn.find_children("*", "", true, false).size()
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var objs := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("PERF nodes=%d meshes=%d draw_calls=%d objects=%d prims=%d fps=%d" % [nodes, meshes, dc, objs, prims, Engine.get_frames_per_second()])
		return true
	return false
