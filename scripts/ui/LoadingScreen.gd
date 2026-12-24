class_name LoadingScreen
extends CanvasLayer
## Экран загрузки города. Город строится частями, между частями игра успевает нарисовать кадр и ответить системе:
## раньше всё строилось за один кадр, меню замирало, а Android показывал чёрный экран.

static var current: LoadingScreen = null

const CITY_SCENE := "res://scenes/MainCity.tscn"
const FRAME_BUDGET_MS := 50 # сколько строить без перерыва

var _bar: ProgressBar
var _frame_start := 0

## Единственный вход в город: из меню, редактора маршрутов и при перезапуске поездки
static func go_to_city(tree: SceneTree) -> void:
	if current != null:
		return # второе нажатие, пока город уже загружается
	current = LoadingScreen.new()
	tree.root.add_child(current)
	# Два кадра, чтобы экран загрузки точно появился до тяжёлой работы
	await tree.process_frame
	await tree.process_frame
	if tree.change_scene_to_file(CITY_SCENE) != OK:
		current.close()

func _init() -> void:
	name = "LoadingScreen"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color(0.0588235, 0.0980392, 0.160784)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var title := Label.new()
	title.text = TranslationServer.translate("Загружаем Алматы…")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(420, 26)
	box.add_child(_bar)

func _exit_tree() -> void:
	if current == self:
		current = null

func set_progress(ratio: float) -> void:
	_bar.value = maxf(_bar.value, ratio * 100.0)

## true — пора отдать кадр. Отсчёт идёт от начала текущего кадра
func frame_is_over() -> bool:
	return Time.get_ticks_msec() - _frame_start >= FRAME_BUDGET_MS

func begin_frame() -> void:
	_frame_start = Time.get_ticks_msec()

func close() -> void:
	queue_free()
	current = null
