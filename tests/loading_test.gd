extends SceneTree
# Loads the city the way the game does (menu -> loading screen -> city) in several modes:
# the game must keep drawing frames while the city is built, and must be playable afterwards.
#   godot --headless --path . -s res://tests/loading_test.gd
# With a display it also checks the real renderer: xvfb-run godot --rendering-method mobile -s ...

# Longest allowed pause between two frames while the city is built, ms (the first frame, which loads the
# scene file and compiles scripts, is not counted)
const MAX_GAP_MS := 1500

var fails := 0

func _initialize() -> void:
	_run.call_deferred()

func _fail(msg: String) -> void:
	fails += 1
	printerr("FAIL ", msg)

func _run() -> void:
	var gs := root.get_node("GameSettings")
	gs.graphics_quality = 0
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await _frames(5)
	for mode in [7, 2, 0, 1]: # the four big buttons of the main menu
		await _load_city(gs, mode)
	# leaving in the middle of loading must not leave the game paused
	LoadingScreen.go_to_city(self)
	while current_scene == null or current_scene.name != "MainCity" or current_scene.is_ready:
		await process_frame
	await _frames(2)
	if not paused:
		_fail("city is not built in parts")
	LoadingScreen.current.close()
	change_scene_to_file("res://scenes/MainMenu.tscn")
	await _frames(5)
	if paused or root.disable_3d:
		_fail("game stays paused after leaving during loading")
	print("loading_test: ", "OK" if fails == 0 else "%d failures" % fails)
	quit(1 if fails > 0 else 0)

func _frames(n: int) -> void:
	for i in range(n):
		await process_frame

func _load_city(gs: Node, mode: int) -> void:
	gs.current_mode = mode
	var start := Time.get_ticks_msec()
	LoadingScreen.go_to_city(self)
	LoadingScreen.go_to_city(self) # a second tap must not break anything
	var prev := current_scene
	while current_scene == prev or current_scene == null:
		await process_frame
	var last := Time.get_ticks_msec()
	var gap := 0
	var frames := 0
	while LoadingScreen.current != null:
		await process_frame
		frames += 1
		gap = maxi(gap, Time.get_ticks_msec() - last)
		last = Time.get_ticks_msec()
		if last - start > 120000:
			_fail("mode %d: loading never ends" % mode)
			return
	print("mode %d: %d ms, %d frames, longest pause %d ms, memory peak %d MB" % [mode, last - start, frames, gap, OS.get_static_memory_peak_usage() / 1048576])
	if frames < 10:
		_fail("mode %d: only %d frames while loading" % [mode, frames])
	if gap > MAX_GAP_MS:
		_fail("mode %d: froze for %d ms" % [mode, gap])
	if paused or root.disable_3d:
		_fail("mode %d: still paused after loading" % mode)
	await _frames(30)
	var car := current_scene.get("player_car") as Node3D
	if car == null or car.global_position.y < -1.0:
		_fail("mode %d: the car is missing or fell through the road" % mode)
