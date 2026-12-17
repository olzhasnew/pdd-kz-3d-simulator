class_name TouchDriveOverlay
extends Control

@export var car: PlayerCarController

var _left_box: HBoxContainer = null
var _actions_box: HBoxContainer = null
var _pedals_box: HBoxContainer = null

func _ready() -> void:
	visible = GameSettings.show_touch_controls
	_build_touch_ui()
	_apply_safe_area_insets()
	get_viewport().size_changed.connect(_apply_safe_area_insets)

func _notification(what: int) -> void:
	# Защита от залипания сенсорных педалей/руля при входящем звонке или сворачивании на Android
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_touch_inputs()

func _release_all_touch_inputs() -> void:
	GameSettings.touch_throttle = 0.0
	GameSettings.touch_brake = 0.0
	GameSettings.touch_steer = 0.0
	GameSettings.touch_clutch = 0.0

func _build_touch_ui() -> void:
	_left_box = HBoxContainer.new()
	_left_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_left_box.add_theme_constant_override("separation", 10)
	add_child(_left_box)

	var btn_left := _make_hold_button("◀ РУЛЬ", func(pressed: bool): GameSettings.touch_steer = -1.0 if pressed else 0.0)
	var btn_right := _make_hold_button("РУЛЬ ▶", func(pressed: bool): GameSettings.touch_steer = 1.0 if pressed else 0.0)
	_left_box.add_child(btn_left)
	_left_box.add_child(btn_right)

	_actions_box = HBoxContainer.new()
	_actions_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_actions_box.add_theme_constant_override("separation", 6)
	add_child(_actions_box)

	_actions_box.add_child(_make_tap_button("◁ Q", func(): if car: car.toggle_left_blinker()))
	_actions_box.add_child(_make_tap_button("E ▷", func(): if car: car.toggle_right_blinker()))
	_actions_box.add_child(_make_tap_button("ФАРЫ", func(): if car: car.toggle_headlights()))
	_actions_box.add_child(_make_tap_button("КАМ", func(): if car: car.switch_camera()))
	_actions_box.add_child(_make_tap_button("ЗЕРК", func(): if car: car.cycle_mirror_mode()))
	_actions_box.add_child(_make_tap_button("РЕМ", func(): if car: car.toggle_seatbelt()))
	_actions_box.add_child(_make_tap_button("СИГН", func(): if car: car.honk_horn()))
	_actions_box.add_child(_make_tap_button("[P]", func(): if car: car.toggle_handbrake()))
	_actions_box.add_child(_make_tap_button("R/D", func(): if car:
		if car.current_gear > 0: car.shift_gear_down()
		else: car.shift_gear_up()))

	_pedals_box = HBoxContainer.new()
	_pedals_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_pedals_box.add_theme_constant_override("separation", 12)
	add_child(_pedals_box)

	var btn_brake := _make_hold_button("ТОРМОЗ", func(pressed: bool): GameSettings.touch_brake = 1.0 if pressed else 0.0)
	var btn_gas := _make_hold_button("ГАЗ", func(pressed: bool): GameSettings.touch_throttle = 1.0 if pressed else 0.0)
	_pedals_box.add_child(btn_brake)
	_pedals_box.add_child(btn_gas)

func _apply_safe_area_insets() -> void:
	# Учет выреза камеры и нижней полосы жестов Android 15/16 (API 36 Edge-to-Edge)
	var safe := DisplayServer.get_display_safe_area()
	var win_sz := DisplayServer.window_get_size()
	var pad_left := 20.0
	var pad_right := 20.0
	var pad_bottom := 20.0

	if win_sz.x > 0 and win_sz.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var ui_sz := get_viewport_rect().size
		var sx := ui_sz.x / float(win_sz.x)
		var sy := ui_sz.y / float(win_sz.y)
		pad_left = maxf(20.0, float(safe.position.x) * sx + 12.0)
		pad_right = maxf(20.0, float(win_sz.x - (safe.position.x + safe.size.x)) * sx + 12.0)
		pad_bottom = maxf(20.0, float(win_sz.y - (safe.position.y + safe.size.y)) * sy + 12.0)

	if _left_box:
		_left_box.offset_left = pad_left
		_left_box.offset_right = pad_left + 270.0
		_left_box.offset_bottom = -pad_bottom - 145.0
		_left_box.offset_top = _left_box.offset_bottom - 80.0

	if _actions_box:
		_actions_box.offset_right = -pad_right
		_actions_box.offset_left = -pad_right - 560.0
		_actions_box.offset_bottom = -pad_bottom - 175.0
		_actions_box.offset_top = _actions_box.offset_bottom - 48.0

	if _pedals_box:
		_pedals_box.offset_right = -pad_right
		_pedals_box.offset_left = -pad_right - 265.0
		_pedals_box.offset_bottom = -pad_bottom - 75.0
		_pedals_box.offset_top = _pedals_box.offset_bottom - 90.0

func _make_hold_button(label_text: String, on_state: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.button_down.connect(func(): on_state.call(true))
	btn.button_up.connect(func(): on_state.call(false))
	return btn

func _make_tap_button(label_text: String, on_tap: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(on_tap)
	return btn
