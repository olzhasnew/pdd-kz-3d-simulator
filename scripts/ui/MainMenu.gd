class_name MainMenu
extends Control

@export var cadet_input: LineEdit
@export var school_input: LineEdit
@export var mode_option: OptionButton
@export var route_option: OptionButton
@export var car_option: OptionButton
@export var season_option: OptionButton
@export var weather_option: OptionButton
@export var time_option: OptionButton
@export var traffic_option: OptionButton
@export var mirror_option: OptionButton
@export var quality_option: OptionButton
@export var lang_option: OptionButton
@export var trans_option: OptionButton
@export var steer_slider: HSlider
@export var steer_value_label: Label
@export var touch_check: CheckBox
@export var quiz_on_error_check: CheckBox
@export var guides_check: CheckBox
@export var auto_blinker_check: CheckBox
@export var engine_audio_check: CheckBox
@export var abs_check: CheckBox
@export var start_button: Button
@export var route_editor_button: Button
@export var theory_button: Button
@export var dashboard_button: Button
@export var theory_quiz_panel: TheoryQuizPanel

var _route_ids: Array[String] = []

func _ready() -> void:
	var credit := Label.new()
	credit.text = "3D-модель электромобиля: «Car Concept», Eric Chadwick / Darmstadt Graphics Group, Khronos glTF Sample Assets, CC BY 4.0"
	credit.add_theme_font_size_override("font_size", 11)
	credit.modulate = Color(1, 1, 1, 0.55)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	credit.position = Vector2(8, -20)
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(credit)
	if cadet_input: cadet_input.text = GameSettings.cadet_name
	if school_input: school_input.text = GameSettings.driving_school_name

	if mode_option:
		mode_option.clear()
		mode_option.add_item("Обучение с нуля: Интерактивная автошкола (10 шагов с подсказками)", GameSettings.GameMode.BEGINNER_TUTORIAL)
		mode_option.add_item("Экзамен СпецЦОН: Город Алматы (Маршрут + ПДД РК)", GameSettings.GameMode.CITY_EXAM)
		mode_option.add_item("Экзамен СпецЦОН: Автодром (4 упражнения + Парковка)", GameSettings.GameMode.AUTODROME_EXAM)
		mode_option.add_item("Тренировка: Подъем вверх по пр. Достык (Медеу 7.5°)", GameSettings.GameMode.DOSTYK_HILL_DRILL)
		mode_option.add_item("Тренировка: Параллельная парковка вдоль обочины (Сатпаева)", GameSettings.GameMode.PARALLEL_PARKING_DRILL)
		mode_option.add_item("Тренировка: Регулировщик на перекрестке (Раздел 5, п. 10 ПДД РК)", GameSettings.GameMode.REGULATOR_DRILL)
		mode_option.add_item("Тренировка: Ж/Д переезд со шлагбаумом и бело-лунным сигналом (Раздел 15)", GameSettings.GameMode.RAILWAY_DRILL)
		mode_option.add_item("Свободная практика (Весь Алматы + Достык + Автодром)", GameSettings.GameMode.FREE_DRIVE)
		mode_option.select(int(GameSettings.current_mode))

	if route_option:
		route_option.clear()
		_route_ids.clear()
		route_option.add_item("Маршрут: Динамический (Случайные команды инструктора)", 0)
		_route_ids.append("")
		var sel_idx := 0
		for i in range(CustomRouteManager.routes.size()):
			var r: Dictionary = CustomRouteManager.routes[i]
			var rid := str(r.get("id", ""))
			var scnt: int = (r.get("steps", []) as Array).size()
			route_option.add_item("Маршрут: %s (%d шагов)" % [r.get("name", ""), scnt], i + 1)
			_route_ids.append(rid)
			if rid == GameSettings.active_route_id:
				sel_idx = i + 1
		route_option.select(sel_idx)

	if car_option:
		car_option.clear()
		car_option.add_item("Авто: Современный электромобиль (реалистичная 3D-модель) — новинка", GameSettings.CarModel.MODERN_EV)
		car_option.add_item("Авто: Chevrolet Cobalt (Учебный СпецЦОН РК)", GameSettings.CarModel.CHEVROLET_COBALT)
		car_option.add_item("Авто: Hyundai Accent (Седан автошколы)", GameSettings.CarModel.HYUNDAI_ACCENT)
		car_option.add_item("Авто: Toyota Camry 70 (Городской седан)", GameSettings.CarModel.TOYOTA_CAMRY)
		car_option.select(car_option.get_item_index(int(GameSettings.selected_car_model)))

	if season_option:
		season_option.clear()
		season_option.add_item("Сезон: Весна", GameSettings.SeasonMode.SPRING)
		season_option.add_item("Сезон: Лето", GameSettings.SeasonMode.SUMMER)
		season_option.add_item("Сезон: Осень", GameSettings.SeasonMode.AUTUMN)
		season_option.add_item("Сезон: Зима", GameSettings.SeasonMode.WINTER)
		season_option.select(int(GameSettings.season_mode))

	if weather_option:
		weather_option.clear()
		weather_option.add_item("Погода: Ясно", GameSettings.WeatherMode.CLEAR)
		weather_option.add_item("Погода: Дождь", GameSettings.WeatherMode.RAIN)
		weather_option.add_item("Погода: Гололед", GameSettings.WeatherMode.WINTER_ICE)
		weather_option.select(int(GameSettings.weather_mode))

	if time_option:
		time_option.clear()
		time_option.add_item("Время: День", GameSettings.TimeOfDay.DAY)
		time_option.add_item("Время: Утро", GameSettings.TimeOfDay.MORNING)
		time_option.add_item("Время: Сумерки", GameSettings.TimeOfDay.DUSK)
		time_option.add_item("Время: Ночь", GameSettings.TimeOfDay.NIGHT)
		time_option.select(int(GameSettings.time_of_day))

	if traffic_option:
		traffic_option.clear()
		traffic_option.add_item("Трафик: Обычный (9 видов ТС)", GameSettings.TrafficDensity.NORMAL)
		traffic_option.add_item("Трафик: Час пик / Пробки", GameSettings.TrafficDensity.RUSH_HOUR)
		traffic_option.select(int(GameSettings.traffic_density))

	if mirror_option:
		mirror_option.clear()
		mirror_option.add_item("Зеркало [M]: АВТО (Наклон на R + Слепые зоны)", GameSettings.MirrorMode.AUTO_SMART)
		mirror_option.add_item("Зеркало [M]: Салонное заднего вида", GameSettings.MirrorMode.REAR_CENTER)
		mirror_option.add_item("Зеркало [M]: Правый бордюр (Парковка)", GameSettings.MirrorMode.RIGHT_CURB)
		mirror_option.add_item("Зеркало [M]: Левое боковое", GameSettings.MirrorMode.LEFT_SIDE)
		mirror_option.add_item("Зеркало [M]: Выкл", GameSettings.MirrorMode.OFF)
		mirror_option.select(int(GameSettings.mirror_mode))

	if quality_option:
		quality_option.clear()
		quality_option.add_item("Графика: Низкая", GameSettings.GraphicsQuality.LOW)
		quality_option.add_item("Графика: Средняя", GameSettings.GraphicsQuality.MEDIUM)
		quality_option.add_item("Графика: Высокая", GameSettings.GraphicsQuality.HIGH)
		quality_option.select(int(GameSettings.graphics_quality))

	if lang_option:
		lang_option.clear()
		lang_option.add_item("Инструктор: Русский (RU)", 0)
		lang_option.add_item("Нұсқаушы: Қазақша (KK)", 1)
		lang_option.select(0 if GameSettings.language == "ru" else 1)

	if trans_option:
		trans_option.clear()
		trans_option.add_item("КПП: АКПП", 0)
		trans_option.add_item("КПП: МКПП", 1)
		trans_option.select(1 if GameSettings.use_manual_transmission else 0)

	if steer_slider:
		steer_slider.value = GameSettings.steer_sensitivity
		steer_slider.value_changed.connect(_on_steer_changed)
		_on_steer_changed(steer_slider.value)

	if touch_check: touch_check.button_pressed = GameSettings.show_touch_controls
	if quiz_on_error_check: quiz_on_error_check.button_pressed = GameSettings.theory_quiz_on_violation
	if guides_check: guides_check.button_pressed = GameSettings.show_parking_guides
	if auto_blinker_check: auto_blinker_check.button_pressed = GameSettings.auto_cancel_blinkers
	if engine_audio_check: engine_audio_check.button_pressed = GameSettings.engine_audio_enabled
	if abs_check: abs_check.button_pressed = GameSettings.abs_enabled

	if start_button: start_button.pressed.connect(_on_start_pressed)
	_add_quick_start_button()
	_add_voice_row()
	if route_editor_button:
		route_editor_button.pressed.connect(func():
			_save_profile_inputs()
			get_tree().change_scene_to_file("res://scenes/RouteEditor.tscn")
		)
	if theory_button and theory_quiz_panel:
		theory_button.pressed.connect(func(): theory_quiz_panel.start_theory_drill())
	if dashboard_button:
		dashboard_button.pressed.connect(func():
			_save_profile_inputs()
			get_tree().change_scene_to_file("res://scenes/InstructorDashboard.tscn")
		)

# v8.1: большая понятная кнопка для новичков — не нужно разбираться в 15 настройках
func _add_quick_start_button() -> void:
	if not start_button or not start_button.get_parent():
		return
	var quick := Button.new()
	quick.name = "QuickTutorialButton"
	quick.text = "Первый раз? Начать «Обучение с нуля» — пошагово, без штрафов"
	quick.custom_minimum_size = Vector2(0, 52)
	quick.add_theme_font_size_override("font_size", 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.52, 0.30)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	quick.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.13, 0.62, 0.36)
	quick.add_theme_stylebox_override("hover", sb_h)
	quick.add_theme_stylebox_override("pressed", sb_h)
	quick.pressed.connect(func():
		if mode_option:
			var idx := mode_option.get_item_index(GameSettings.GameMode.BEGINNER_TUTORIAL)
			if idx >= 0:
				mode_option.select(idx)
		_on_start_pressed()
	)
	var parent := start_button.get_parent()
	parent.add_child(quick)
	parent.move_child(quick, start_button.get_index())
	start_button.text = "▶ Начать выбранный режим (настройки выше)"

var _voice_option: OptionButton = null
var _voice_ids: Array[String] = []

# v8.1: выбор голоса инструктора (или «Выкл») с кнопкой прослушивания
func _add_voice_row() -> void:
	if not engine_audio_check:
		return
	var row_parent := engine_audio_check.get_parent()
	if not row_parent or not row_parent.get_parent():
		return
	var row := HBoxContainer.new()
	row.name = "VoiceRow"
	row.add_theme_constant_override("separation", 10)
	_voice_option = OptionButton.new()
	_voice_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_voice_option.add_item("Голос инструктора: Выкл (только текст на экране)")
	_voice_ids = [""]
	for v in AudioVoiceManager.get_voice_list():
		_voice_option.add_item("Голос инструктора: " + str(v.get("name", "?")))
		_voice_ids.append(str(v.get("id", "")))
	var sel := 0
	if GameSettings.tts_enabled:
		sel = maxi(1, _voice_ids.find(GameSettings.tts_voice_id)) if _voice_ids.size() > 1 else 0
	_voice_option.select(sel)
	_voice_option.item_selected.connect(func(_i: int): _apply_voice_choice())
	row.add_child(_voice_option)
	var listen := Button.new()
	listen.text = "Прослушать"
	listen.pressed.connect(func():
		_apply_voice_choice()
		if GameSettings.tts_enabled:
			AudioVoiceManager.preview_voice()
	)
	row.add_child(listen)
	var outer := row_parent.get_parent()
	outer.add_child(row)
	outer.move_child(row, row_parent.get_index() + 1)

func _apply_voice_choice() -> void:
	if not _voice_option:
		return
	var i := _voice_option.selected
	GameSettings.tts_enabled = i > 0
	GameSettings.tts_voice_id = _voice_ids[i] if i > 0 and i < _voice_ids.size() else ""
	if not GameSettings.tts_enabled:
		DisplayServer.tts_stop()

func _on_steer_changed(val: float) -> void:
	GameSettings.steer_sensitivity = val
	if steer_value_label:
		steer_value_label.text = "Чувствительность руля: %.1fx" % val

func _save_profile_inputs() -> void:
	if cadet_input and cadet_input.text.strip_edges() != "":
		GameSettings.cadet_name = cadet_input.text.strip_edges()
	if school_input and school_input.text.strip_edges() != "":
		GameSettings.driving_school_name = school_input.text.strip_edges()

func _on_start_pressed() -> void:
	_save_profile_inputs()
	if mode_option: GameSettings.current_mode = mode_option.get_selected_id() as GameSettings.GameMode
	if route_option and route_option.selected >= 0 and route_option.selected < _route_ids.size():
		GameSettings.active_route_id = _route_ids[route_option.selected]
	if car_option: GameSettings.selected_car_model = car_option.get_selected_id() as GameSettings.CarModel
	if season_option: GameSettings.season_mode = season_option.get_selected_id() as GameSettings.SeasonMode
	if weather_option: GameSettings.weather_mode = weather_option.get_selected_id() as GameSettings.WeatherMode
	if time_option: GameSettings.time_of_day = time_option.get_selected_id() as GameSettings.TimeOfDay
	if traffic_option: GameSettings.traffic_density = traffic_option.get_selected_id() as GameSettings.TrafficDensity
	if mirror_option: GameSettings.mirror_mode = mirror_option.get_selected_id() as GameSettings.MirrorMode
	if quality_option: GameSettings.graphics_quality = quality_option.get_selected_id() as GameSettings.GraphicsQuality
	if lang_option: GameSettings.language = "ru" if lang_option.selected == 0 else "kk"
	if trans_option: GameSettings.use_manual_transmission = (trans_option.selected == 1)
	if touch_check: GameSettings.show_touch_controls = touch_check.button_pressed
	if quiz_on_error_check: GameSettings.theory_quiz_on_violation = quiz_on_error_check.button_pressed
	if guides_check: GameSettings.show_parking_guides = guides_check.button_pressed
	if auto_blinker_check: GameSettings.auto_cancel_blinkers = auto_blinker_check.button_pressed
	if engine_audio_check: GameSettings.engine_audio_enabled = engine_audio_check.button_pressed
	if abs_check: GameSettings.abs_enabled = abs_check.button_pressed
	_apply_voice_choice()
	GameSettings.save_settings()

	get_tree().change_scene_to_file("res://scenes/MainCity.tscn")
