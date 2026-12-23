extends SceneTree
# Скриншоты телефона в книжном и альбомном положении (глазами проверить раскладку).
#   xvfb-run -a -s "-screen 0 2400x2400x24" godot --path . --rendering-method gl_compatibility \
#     --script res://tests/phone_shots.gd
# SHOTS_DIR — куда сохранить, SHOTS_SIZE — размер окна (1080x2400), SHOTS_ONLY — имена кадров через запятую.
var shots := [
	{"name": "drive", "mode": 7},
	{"name": "finger", "mode": 7, "finger": true},
	{"name": "cockpit", "mode": 1, "cam": 1, "violation": true},
	{"name": "tutorial", "mode": 0},
	{"name": "result", "mode": 1, "result": true},
	{"name": "menu", "scene": "MainMenu"},
	{"name": "settings", "scene": "MainMenu", "settings": true},
	{"name": "quiz", "scene": "MainMenu", "quiz": true},
	{"name": "editor", "scene": "RouteEditor"},
	{"name": "dashboard", "scene": "InstructorDashboard"},
]
var i := -1
var f := 0
var n: Node
var dir := OS.get_environment("SHOTS_DIR")
var only := OS.get_environment("SHOTS_ONLY")

func _next() -> void:
	if n:
		n.free()
		n = null
	i += 1
	while i < shots.size() and only != "" and not shots[i]["name"] in only.split(","):
		i += 1
	f = 0
	if i >= shots.size():
		return
	var s: Dictionary = shots[i]
	var gs := root.get_node("GameSettings")
	gs.show_touch_controls = true
	gs.graphics_quality = 0
	gs.language = "en" if OS.get_environment("SHOTS_LANG") == "en" else "ru"
	gs.apply_locale()
	gs.current_mode = s.get("mode", 7)
	root.get_node("ScreenLayout").refresh()
	n = load("res://scenes/%s.tscn" % s.get("scene", "MainCity")).instantiate()
	root.add_child(n)

func _process(_d: float) -> bool:
	if i < 0:
		var wh := OS.get_environment("SHOTS_SIZE").split("x")
		if wh.size() == 2:
			root.size = Vector2i(int(wh[0]), int(wh[1]))
		_next()
		return false
	if i >= shots.size():
		return true
	f += 1
	var s: Dictionary = shots[i]
	if f == 4:
		if s.has("cam"): n.get_node("SmoothFollowCamera").set_mode(s["cam"])
		if s.has("quiz"): n.theory_quiz_panel.start_theory_drill()
		if s.has("settings"):
			for b in n.find_children("*", "Button", true, false):
				if b.toggle_mode and b.text == n.tr("Настройки и другие режимы"): b.button_pressed = true
		if s.has("result"): root.get_node("PddManager").register_violation("RED_LIGHT", "п. 6.13", "Проезд на красный", 100)
	if f == 8 and s.has("violation"):
		root.get_node("PddManager").register_violation("CURB_HIT", "п. 9.9", "Наезд на бордюр", 25)
	if f == 8 and s.has("finger"):
		n.get_node("CanvasLayer/ExamHUD")._start_dismissed = true
		var ui: Control = n.get_node("CanvasLayer/ExamHUD/TouchDriveOverlay")
		var p: Vector2 = ui.size * Vector2(0.5, 0.6)
		ui._finger_down(0, p)
		ui._finger_move(0, p + Vector2(50, -100))
	if f == (24 if n is Node3D else 12):
		root.get_viewport().get_texture().get_image().save_jpg(dir.path_join("%s.jpg" % s["name"]), 0.85)
		_next()
	return false
