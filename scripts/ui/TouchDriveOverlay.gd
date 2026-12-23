class_name TouchDriveOverlay
extends Control
## Управление на телефоне: кнопки и «джойстик» под пальцем в любом свободном месте экрана.
## Касания разбираются здесь по номеру пальца: обычные Button в Godot слышат только первый палец,
## и нельзя было одновременно держать ГАЗ и рулить.

@export var car: PlayerCarController

const GAS_COL := Color(0.08, 0.58, 0.27)
const BRAKE_COL := Color(0.78, 0.14, 0.14)
const STEER_COL := Color(0.10, 0.38, 0.78)
const ACTION_COL := Color(0.10, 0.14, 0.21)
const ON_COL := Color(0.86, 0.58, 0.06)

const GAP := 10.0
const PAD := 16.0
const STICK_RADIUS := 130.0
const STICK_ON := 0.20 # порог включения оси; отпускание ниже — чтобы палец не «дребезжал» на границе
const STICK_OFF := 0.10
const MOUSE_ID := -100

enum Icon { NONE, UP, DOWN, LEFT, RIGHT }

class TouchKey extends Control:
	var label := ""
	var icon: Icon = Icon.NONE
	var color := ACTION_COL
	var font_size := 17
	var on_change := Callable() # удержание: вызывается с true / false
	var on_tap := Callable()    # одиночное нажатие
	var is_on := Callable()     # подсветка включённого состояния
	var fingers := {}
	var _lit := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		var lit: bool = is_on.is_valid() and is_on.call()
		if lit != _lit:
			_lit = lit
			queue_redraw()

	func press(id: int) -> void:
		fingers[id] = true
		if fingers.size() == 1:
			if on_change.is_valid(): on_change.call(true)
			if on_tap.is_valid(): on_tap.call()
		queue_redraw()

	func release(id: int) -> void:
		if fingers.erase(id) and fingers.is_empty() and on_change.is_valid():
			on_change.call(false)
		queue_redraw()

	func _draw() -> void:
		var down := not fingers.is_empty()
		var sb := StyleBoxFlat.new()
		sb.bg_color = ON_COL if _lit else color
		if down:
			sb.bg_color = sb.bg_color.lightened(0.35)
		sb.bg_color.a = 0.95 if down else 0.82
		sb.border_color = Color(1, 1, 1, 1.0 if down else 0.85)
		sb.set_border_width_all(4 if on_change.is_valid() else 2)
		sb.set_corner_radius_all(22 if on_change.is_valid() else 12)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 6
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var font := get_theme_default_font()
		var text := tr(label)
		var text_y := size.y * 0.5 + font_size * 0.36
		if icon != Icon.NONE:
			text_y = size.y - 18.0
			var c := Vector2(size.x * 0.5, (size.y - font_size) * 0.46)
			var r := minf(size.x, size.y) * 0.25
			var angle: float = {Icon.UP: 0.0, Icon.RIGHT: PI * 0.5, Icon.DOWN: PI, Icon.LEFT: -PI * 0.5}[icon]
			var pts := PackedVector2Array()
			for p: Vector2 in [Vector2(0, -1), Vector2(1, 0.75), Vector2(-1, 0.75)]:
				pts.append(c + p.rotated(angle) * r)
			draw_colored_polygon(pts, Color.WHITE)
		draw_string_outline(font, Vector2(0, text_y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 5, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(0, text_y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color.WHITE)

var _keys: Array[TouchKey] = []
var _steer_keys: Array[TouchKey] = []
var _blinker_keys: Array[TouchKey] = []
var _pedal_keys: Array[TouchKey] = []
var _action_keys: Array[TouchKey] = []
var _finger_key := {} # номер пальца -> TouchKey

var _btn_gas := false
var _btn_brake := false
var _btn_left := false
var _btn_right := false

var _stick_finger := -1
var _stick_active := false
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _stick := Vector2.ZERO # x: руль -1..1, y: вперёд +, назад -
var _axis_x_on := false
var _axis_y_on := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = GameSettings.show_touch_controls
	set_process(visible)
	set_process_input(visible)
	_release_all_touch_inputs()
	_build_touch_ui()
	_layout()
	get_viewport().size_changed.connect(_on_screen_changed)

func _exit_tree() -> void:
	_release_all_touch_inputs()

func _notification(what: int) -> void:
	# Защита от залипания сенсорных педалей/руля при входящем звонке или сворачивании на Android
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_touch_inputs()

func _on_screen_changed() -> void:
	_release_all_touch_inputs()
	_layout()

func _release_all_touch_inputs() -> void:
	for id in _finger_key.keys():
		_finger_key[id].release(id)
	_finger_key.clear()
	_end_stick()
	_btn_gas = false
	_btn_brake = false
	_btn_left = false
	_btn_right = false
	GameSettings.touch_clutch = 0.0
	_apply()

func _process(_delta: float) -> void:
	# Поверх результата экзамена, билета и видеоразбора кнопок вождения быть не должно
	var free := not _has_modal()
	if visible != free:
		visible = free
		if not free:
			_release_all_touch_inputs()

func _has_modal() -> bool:
	var hud := get_parent() as ExamHUD
	if hud == null:
		return false
	for panel: Control in [hud.result_panel, hud.theory_quiz_panel, hud.replay_panel]:
		if panel and panel.visible:
			return true
	return false

# --- Касания ---

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_finger_down(event.index, event.position)
		else:
			_finger_up(event.index)
	elif event is InputEventScreenDrag:
		_finger_move(event.index, event.position)
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		# Настоящая мышь: чтобы сенсорный режим работал и на ПК
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_finger_down(MOUSE_ID, event.position)
			else:
				_finger_up(MOUSE_ID)
		elif event is InputEventMouseMotion:
			_finger_move(MOUSE_ID, event.position)

func _finger_down(id: int, pos: Vector2) -> void:
	if not visible or _has_modal():
		return
	_finger_up(id)
	for key in _keys:
		if key.get_rect().grow(GAP * 0.5).has_point(pos):
			_finger_key[id] = key
			key.press(id)
			return
	if not GameSettings.touch_drag_enabled or _stick_active:
		return
	var hud := get_parent() as ExamHUD
	if hud and hud.tutorial_panel and hud.tutorial_panel.visible and hud.tutorial_panel.get_global_rect().has_point(pos):
		return # на карточке урока есть своя кнопка
	_stick_active = true
	_stick_finger = id
	_stick_origin = pos
	_stick_pos = pos
	if car:
		car.use_direction_pedals()
	queue_redraw()

func _finger_move(id: int, pos: Vector2) -> void:
	if not _stick_active or id != _stick_finger:
		return
	_stick_pos = pos
	var raw := (pos - _stick_origin) / STICK_RADIUS
	# Палец ушёл за круг — центр тянется следом, и обратное движение срабатывает сразу
	if raw.length() > 1.25:
		_stick_origin = pos - raw.normalized() * STICK_RADIUS * 1.25
	raw = raw.limit_length(1.0)
	_axis_x_on = absf(raw.x) > (STICK_OFF if _axis_x_on else STICK_ON)
	_axis_y_on = absf(raw.y) > (STICK_OFF if _axis_y_on else STICK_ON)
	_stick.x = signf(raw.x) * clampf(inverse_lerp(STICK_OFF, 0.9, absf(raw.x)), 0.0, 1.0) if _axis_x_on else 0.0
	# От 0.35: слабее 0.3 машина не считает нажатием тормоза и не включит задний ход
	_stick.y = -signf(raw.y) * lerpf(0.35, 1.0, clampf(inverse_lerp(STICK_OFF, 0.9, absf(raw.y)), 0.0, 1.0)) if _axis_y_on else 0.0
	_apply()
	queue_redraw()

func _finger_up(id: int) -> void:
	if _finger_key.has(id):
		_finger_key[id].release(id)
		_finger_key.erase(id)
	if _stick_active and id == _stick_finger:
		_end_stick()
		_apply()

func _end_stick() -> void:
	_stick_active = false
	_stick = Vector2.ZERO
	_axis_x_on = false
	_axis_y_on = false
	queue_redraw()

func _apply() -> void:
	GameSettings.touch_throttle = maxf(1.0 if _btn_gas else 0.0, _stick.y)
	GameSettings.touch_brake = maxf(1.0 if _btn_brake else 0.0, -_stick.y)
	GameSettings.touch_steer = clampf(float(_btn_right) - float(_btn_left) + _stick.x, -1.0, 1.0)

func _draw() -> void:
	if not _stick_active:
		return
	var knob := _stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_RADIUS)
	draw_circle(_stick_origin, STICK_RADIUS, Color(0.05, 0.08, 0.14, 0.28))
	draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 64, Color(1, 1, 1, 0.75), 4.0, true)
	var col := STEER_COL
	if _stick.y > 0.0:
		col = GAS_COL
	elif _stick.y < 0.0:
		col = BRAKE_COL
	draw_circle(knob, 46.0, Color(col, 0.9))
	draw_arc(knob, 46.0, 0.0, TAU, 40, Color.WHITE, 4.0, true)

# --- Кнопки ---

func _build_touch_ui() -> void:
	var left := _make_hold_button("ВЛЕВО", func(on: bool): _btn_left = on; _apply())
	var right := _make_hold_button("ВПРАВО", func(on: bool): _btn_right = on; _apply())
	var brake := _make_hold_button("ТОРМОЗ", func(on: bool): _btn_brake = on; _apply())
	var gas := _make_hold_button("ГАЗ", func(on: bool): _btn_gas = on; _apply())
	_style(left, Icon.LEFT, STEER_COL)
	_style(right, Icon.RIGHT, STEER_COL)
	_style(brake, Icon.DOWN, BRAKE_COL)
	_style(gas, Icon.UP, GAS_COL)
	_steer_keys = [left, right]
	_pedal_keys = [brake, gas]

	var blink_l := _make_tap_button("◀ ПОВОРОТ", func(): if car: car.toggle_left_blinker())
	var blink_r := _make_tap_button("ПОВОРОТ ▶", func(): if car: car.toggle_right_blinker())
	blink_l.is_on = func(): return car and car.telemetry and car.telemetry.left_blinker
	blink_r.is_on = func(): return car and car.telemetry and car.telemetry.right_blinker
	_blinker_keys = [blink_l, blink_r]

	var lights := _make_tap_button("ФАРЫ", func(): if car: car.toggle_headlights())
	lights.is_on = func(): return car and car.headlights_on
	var belt := _make_tap_button("РЕМ", func(): if car: car.toggle_seatbelt())
	belt.is_on = func(): return car and car.seatbelt_fastened
	var cam := _make_tap_button("КАМ", func(): if car: car.switch_camera())
	var mirror := _make_tap_button("ЗЕРК", func(): if car: car.cycle_mirror_mode())
	var menu := _make_tap_button("МЕНЮ", _open_menu)
	var horn := _make_tap_button("СИГН", func(): if car: car.honk_horn())
	var hand := _make_tap_button("(P)", func(): if car: car.toggle_handbrake())
	hand.is_on = func(): return car and car.handbrake_engaged
	var gear := _make_tap_button("R/D", func(): if car:
		if car.current_gear > 0: car.shift_gear_down()
		else: car.shift_gear_up())
	gear.is_on = func(): return car and car.current_gear == -1
	_action_keys = [menu, cam, mirror, lights, horn, belt, hand, gear]

func _open_menu() -> void:
	DisplayServer.tts_stop()
	get_tree().change_scene_to_file.call_deferred("res://scenes/MainMenu.tscn")

func _style(key: TouchKey, icon: Icon, col: Color) -> void:
	key.icon = icon
	key.color = col
	key.font_size = 21

func _make_hold_button(label_text: String, on_state: Callable) -> TouchKey:
	var key := _add_key(label_text)
	key.on_change = on_state
	return key

func _make_tap_button(label_text: String, on_tap: Callable) -> TouchKey:
	var key := _add_key(label_text)
	key.on_tap = on_tap
	return key

func _add_key(label_text: String) -> TouchKey:
	var key := TouchKey.new()
	key.label = label_text
	add_child(key)
	_keys.append(key)
	return key

# --- Раскладка: слева руль, справа педали, над ними мелкие кнопки ---

func _layout() -> void:
	var ins := ScreenLayout.safe_insets()
	var scr := get_viewport_rect().size
	var left := PAD + ins.x
	var right := scr.x - PAD - ins.z
	var bottom := scr.y - PAD - ins.w
	var portrait := ScreenLayout.is_portrait()
	var main := Vector2(156, 176) if portrait else Vector2(150, 156)
	var small_h := 60.0 if portrait else 54.0
	var block_w := main.x * 2.0 + GAP
	var main_top := bottom - main.y
	_place_row(_steer_keys, Rect2(left, main_top, block_w, main.y))
	_place_row(_pedal_keys, Rect2(right - block_w, main_top, block_w, main.y))
	_place_row(_blinker_keys, Rect2(left, main_top - GAP - small_h, block_w, small_h))
	var row2 := main_top - GAP - small_h
	_place_row(_action_keys.slice(0, 4), Rect2(right - block_w, row2 - GAP - small_h, block_w, small_h))
	_place_row(_action_keys.slice(4, 8), Rect2(right - block_w, row2, block_w, small_h))

func _place_row(keys: Array[TouchKey], area: Rect2) -> void:
	var w := (area.size.x - GAP * (keys.size() - 1)) / keys.size()
	for i in keys.size():
		keys[i].position = area.position + Vector2((w + GAP) * i, 0)
		keys[i].size = Vector2(w, area.size.y)
		keys[i].queue_redraw()

## Верхняя граница блока кнопок — HUD ставит свои подсказки выше неё
func controls_top() -> float:
	return _action_keys[0].position.y if not _action_keys.is_empty() else size.y
