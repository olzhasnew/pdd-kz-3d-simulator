extends SceneTree
# Checks the English translation: every Russian text in scripts and scenes has an English entry
# with the same placeholders, and the main menu and the city show no Cyrillic in English mode.
#   godot --headless --path . -s res://tests/i18n_test.gd

# Texts that are Russian on purpose: language names and the "У" (learner) roof sign
const KEEP := ["Язык: Русский (RU)", "Русский", "У"]

var fails := 0
var frames := 0
var mode := -1
var scn: Node = null

# Not in _initialize(): autoloads get _ready() later and would load the saved language over this one
func _start() -> void:
	var gs := root.get_node("GameSettings")
	gs.language = "en"
	gs.apply_locale()
	_check_sources()
	_next_scene()

func _fail(msg: String) -> void:
	fails += 1
	printerr("FAIL ", msg)

func _has_cyrillic(s: String) -> bool:
	return RegEx.create_from_string("[\\x{0400}-\\x{04FF}]").search(s) != null

func _check_key(key: String, where: String) -> void:
	if not _has_cyrillic(key) or key in KEEP:
		return
	var en: String = EnglishStrings.MAP.get(key, "")
	if en == "":
		_fail("no translation in %s: %s" % [where, key])
		return
	if _placeholders(key) != _placeholders(en):
		_fail("placeholders differ: %s -> %s" % [key, en])

func _placeholders(s: String) -> Array:
	return RegEx.create_from_string("%%|%[+]?[0-9.]*[dfs]").search_all(s).map(func(m): return m.get_string())

func _files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(d), ext))
	return out

func _check_sources() -> void:
	var str_re := "\"((?:\\\\.|[^\"\\\\])*)\""
	# tr("…"), names that are translated where they are shown, and on-screen button labels
	var gd_re := RegEx.create_from_string("(?:\\btr\\(|exercise_name(?:: String)? = |street_name: String = |gantry_title: String = |vehicle_type_name: String = |_make_hold_button\\(|_make_tap_button\\(|_spawn_sergek_gantry\\(|build_straight_road\\(self, \"\\w+\", |complete_special_exercise\\(\"\\w+\", )" + str_re)
	for f in _files("res://scripts", ".gd"):
		for m in gd_re.search_all(FileAccess.get_file_as_string(f)):
			_check_key(m.get_string(1).c_unescape(), f)
	var scene_re := RegEx.create_from_string("(?m)^(?:text|placeholder_text|tooltip_text) = " + str_re)
	for f in _files("res://scenes", ".tscn"):
		for m in scene_re.search_all(FileAccess.get_file_as_string(f)):
			_check_key(m.get_string(1).c_unescape(), f)
	for q in TheoryQuizDB.get_all_questions():
		for key in [q["article"], q["question"], q["explanation"]] + q["options"]:
			_check_key(key, "TheoryQuizDB")
	for name in CityMap.NS_NAMES + CityMap.EW_NAMES:
		_check_key(name, "CityMap")
	for s in CityMap.sights():
		_check_key(s["title"], "CityMap.sights")
		_check_key(s["fact"], "CityMap.sights")
	for t in load("res://scripts/road/StreetDrills.gd").texts().values():
		_check_key(t[0], "StreetDrills")
		_check_key(t[1], "StreetDrills")
	for label in root.get_node("ProgressManager").PROTOCOL_LABELS:
		_check_key(label, "ProgressManager.PROTOCOL_LABELS")

func _next_scene() -> void:
	if scn:
		scn.queue_free()
	mode += 1
	frames = 0
	var gs := root.get_node("GameSettings")
	var modes: int = gs.GameMode.size()
	if mode < modes:
		gs.current_mode = mode
		scn = load("res://scenes/MainCity.tscn").instantiate()
	elif mode < modes + 3:
		scn = load("res://scenes/%s.tscn" % ["MainMenu", "RouteEditor", "InstructorDashboard"][mode - modes]).instantiate()
	else:
		scn = null
		return
	root.add_child(scn)

func _check_screen(n: Node) -> void:
	var shown := ""
	if n is Label or n is Button or n is Label3D:
		shown = n.tr(n.text)
	elif n is LineEdit:
		shown = n.text + n.tr(n.placeholder_text)
	elif n is ItemList:
		for i in n.item_count:
			shown += n.tr(n.get_item_text(i)) + "\n"
	if n is OptionButton:
		for i in n.item_count:
			_check_shown(n.tr(n.get_item_text(i)), n)
	_check_shown(shown, n)
	for c in n.get_children():
		_check_screen(c)

func _check_shown(text: String, n: Node) -> void:
	if _has_cyrillic(text) and not text in KEEP and not text.begins_with("Нұсқаушы"):
		_fail("Cyrillic on screen, mode %d, %s: %s" % [mode, n.get_path(), text])

func _process(_d: float) -> bool:
	if mode < 0:
		_start()
		return false
	if scn == null:
		print("i18n: %s (%d failures)" % ["OK" if fails == 0 else "FAILED", fails])
		quit(1 if fails > 0 else 0)
		return true
	frames += 1
	if frames == 20 and scn.has_node("CanvasLayer/ExamHUD"):
		scn.get_node("CanvasLayer/ExamHUD")._help_open = true
		root.get_node("PddManager").register_violation("NO_SEATBELT", "x", "x", 5)
	if frames == 40:
		_check_screen(scn)
		_next_scene()
	return false
