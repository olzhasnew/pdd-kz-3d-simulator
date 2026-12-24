extends SceneTree
# Renders Google Play store screenshots (1920x1080) into store/google-play/screenshots/.
# Needs a display, for example:
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-method gl_compatibility \
#     --resolution 1920x1080 --script res://tests/store_screenshots.gd
# Output folder can be overridden with the STORE_SHOTS_DIR environment variable.
# STORE_SHOTS_LANG=en renders the English version (default: ru).
# STORE_SHOTS_ONLY=03,08 renders only the shots whose file names start with those prefixes.

const SETTLE_FRAMES := 150

var shots := [
	{"file": "01_city_exam", "mode": 1, "cam": 0, "tod": 1},
	{"file": "02_cockpit", "mode": 1, "cam": 1, "tod": 0},
	{"file": "03_city_aerial", "mode": 7, "aerial": true, "tod": 1, "pos": Vector3(-25.0, 55.0, -45.0), "look": Vector3(0.0, 0.0, 70.0)},
	{"file": "04_autodrome", "mode": 2, "cam": 0, "tod": 1},
	{"file": "05_railway", "mode": 6, "cam": 0, "tod": 2},
	{"file": "06_regulator", "mode": 5, "cam": 0, "tod": 1},
	{"file": "07_winter", "mode": 7, "cam": 0, "tod": 0, "season": 3, "weather": 2},
	{"file": "08_theory_quiz", "scene": "res://scenes/MainMenu.tscn", "quiz": true},
	{"file": "09_main_menu", "scene": "res://scenes/MainMenu.tscn"},
	# Clean background for the 1024x500 feature graphic (no HUD)
	{"file": "feature_bg", "mode": 7, "tod": 0, "pos": Vector3(4.2, 1.3, 6.5), "look": Vector3(-1.5, 0.9, 0.0)},
]

var out_dir := ""
var idx := -1
var frames := 0
var current: Node

func _initialize() -> void:
	out_dir = OS.get_environment("STORE_SHOTS_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://store/google-play/screenshots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var only := OS.get_environment("STORE_SHOTS_ONLY")
	if only != "":
		var prefixes := Array(only.split(",", false))
		shots = shots.filter(func(s: Dictionary) -> bool:
			return prefixes.any(func(p: String) -> bool: return s["file"].begins_with(p)))

func _next() -> void:
	if current:
		current.queue_free()
		current = null
	idx += 1
	frames = 0
	if idx >= shots.size():
		return
	var s: Dictionary = shots[idx]
	var gs := root.get_node("GameSettings")
	gs.selected_car_model = 3
	gs.show_touch_controls = true
	gs.season_mode = s.get("season", 1)
	gs.weather_mode = s.get("weather", 0)
	gs.time_of_day = s.get("tod", 1)
	if s.has("mode"):
		gs.current_mode = s["mode"]
	current = load(s.get("scene", "res://scenes/MainCity.tscn")).instantiate()
	root.add_child(current)

func _setup_camera(s: Dictionary) -> void:
	var hud = current.get_node_or_null("CanvasLayer/ExamHUD")
	if hud:
		hud.set("_start_dismissed", true)
	var cam = current.get_node_or_null("SmoothFollowCamera")
	if cam == null:
		return
	if s.get("aerial", false) or s.has("pos"):
		var car: Node3D = current.get_node("PlayerCar")
		var c := Camera3D.new()
		current.add_child(c)
		cam.set_process(false)
		cam.set_physics_process(false)
		c.global_position = car.to_global(s.get("pos", Vector3(30.0, 45.0, -60.0)))
		c.look_at(car.to_global(s.get("look", Vector3(0.0, 0.0, 40.0))), Vector3.UP)
		c.current = true
		current.get_node("CanvasLayer").visible = false
	else:
		cam.set_mode(s.get("cam", 0))
		cam.snap_to_target()

func _process(_d: float) -> bool:
	if idx >= shots.size():
		return true
	if idx < 0:
		# Here and not in _initialize(): autoloads load the saved language in their _ready()
		var gs := root.get_node("GameSettings")
		gs.language = "en" if OS.get_environment("STORE_SHOTS_LANG") == "en" else "ru"
		gs.apply_locale()
		_next()
		return false
	frames += 1
	var s: Dictionary = shots[idx]
	if frames == 5 and current is Node3D:
		_setup_camera(s)
	elif frames == 5 and s.get("quiz", false) and current.get("theory_quiz_panel"):
		current.theory_quiz_panel.start_theory_drill()
	if frames == SETTLE_FRAMES:
		var img := root.get_viewport().get_texture().get_image()
		var path := out_dir.path_join("%s.png" % s["file"])
		img.save_png(path)
		print("saved ", path)
		_next()
	return idx >= shots.size()
