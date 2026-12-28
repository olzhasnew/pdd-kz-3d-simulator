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

const LANGUAGES: Array[String] = ["ru", "kk", "en"] # порядок пунктов lang_option

var _route_ids: Array[String] = []

func _ready() -> void:
	if cadet_input: cadet_input.text = tr(GameSettings.cadet_name)
	if school_input: school_input.text = tr(GameSettings.driving_school_name)

	if mode_option:
		mode_option.clear()
		mode_option.add_item(tr("Обучение с нуля"), GameSettings.GameMode.BEGINNER_TUTORIAL)
		mode_option.add_item(tr("Экзамен в городе"), GameSettings.GameMode.CITY_EXAM)
		mode_option.add_item(tr("Экзамен на автодроме"), GameSettings.GameMode.AUTODROME_EXAM)
		mode_option.add_item(tr("Подъём в гору (Достык)"), GameSettings.GameMode.DOSTYK_HILL_DRILL)
		mode_option.add_item(tr("Параллельная парковка"), GameSettings.GameMode.PARALLEL_PARKING_DRILL)
		mode_option.add_item(tr("Регулировщик"), GameSettings.GameMode.REGULATOR_DRILL)
		mode_option.add_item(tr("Ж/Д переезд"), GameSettings.GameMode.RAILWAY_DRILL)
		mode_option.add_item(tr("Свободная езда по Алматы"), GameSettings.GameMode.FREE_DRIVE)
		mode_option.select(int(GameSettings.current_mode))

	if route_option:
		route_option.clear()
		_route_ids.clear()
		route_option.add_item(tr("Маршрут: случайный"), 0)
		_route_ids.append("")
		var sel_idx := 0
		for i in range(CustomRouteManager.routes.size()):
			var r: Dictionary = CustomRouteManager.routes[i]
			var rid := str(r.get("id", ""))
			var scnt: int = (r.get("steps", []) as Array).size()
			route_option.add_item(tr("Маршрут: %s (%d шагов)") % [tr(str(r.get("name", ""))), scnt], i + 1)
			_route_ids.append(rid)
			if rid == GameSettings.active_route_id:
				sel_idx = i + 1
		route_option.select(sel_idx)

	if car_option:
		car_option.clear()
		car_option.add_item(tr("Электромобиль"), GameSettings.CarModel.MODERN_EV)
		car_option.add_item("Chevrolet Cobalt", GameSettings.CarModel.CHEVROLET_COBALT)
		car_option.add_item("Hyundai Accent", GameSettings.CarModel.HYUNDAI_ACCENT)
		car_option.add_item("Toyota Camry", GameSettings.CarModel.TOYOTA_CAMRY)
		car_option.select(car_option.get_item_index(int(GameSettings.selected_car_model)))

	if season_option:
		season_option.clear()
		season_option.add_item(tr("Сезон: Весна"), GameSettings.SeasonMode.SPRING)
		season_option.add_item(tr("Сезон: Лето"), GameSettings.SeasonMode.SUMMER)
		season_option.add_item(tr("Сезон: Осень"), GameSettings.SeasonMode.AUTUMN)
		season_option.add_item(tr("Сезон: Зима"), GameSettings.SeasonMode.WINTER)
		season_option.select(int(GameSettings.season_mode))

	if weather_option:
		weather_option.clear()
		weather_option.add_item(tr("Погода: Ясно"), GameSettings.WeatherMode.CLEAR)
		weather_option.add_item(tr("Погода: Дождь"), GameSettings.WeatherMode.RAIN)
		weather_option.add_item(tr("Погода: Гололед"), GameSettings.WeatherMode.WINTER_ICE)
		weather_option.select(int(GameSettings.weather_mode))

	if time_option:
		time_option.clear()
		time_option.add_item(tr("Время: День"), GameSettings.TimeOfDay.DAY)
		time_option.add_item(tr("Время: Утро"), GameSettings.TimeOfDay.MORNING)
		time_option.add_item(tr("Время: Сумерки"), GameSettings.TimeOfDay.DUSK)
		time_option.add_item(tr("Время: Ночь"), GameSettings.TimeOfDay.NIGHT)
		time_option.select(int(GameSettings.time_of_day))

	if traffic_option:
		traffic_option.clear()
		traffic_option.add_item(tr("Трафик: обычный"), GameSettings.TrafficDensity.NORMAL)
		traffic_option.add_item(tr("Трафик: час пик"), GameSettings.TrafficDensity.RUSH_HOUR)
		traffic_option.select(int(GameSettings.traffic_density))

	if mirror_option:
		mirror_option.clear()
		mirror_option.add_item(tr("Зеркало: авто"), GameSettings.MirrorMode.AUTO_SMART)
		mirror_option.add_item(tr("Зеркало: салонное"), GameSettings.MirrorMode.REAR_CENTER)
		mirror_option.add_item(tr("Зеркало: правое"), GameSettings.MirrorMode.RIGHT_CURB)
		mirror_option.add_item(tr("Зеркало: левое"), GameSettings.MirrorMode.LEFT_SIDE)
		mirror_option.add_item(tr("Зеркало: выкл"), GameSettings.MirrorMode.OFF)
		mirror_option.select(int(GameSettings.mirror_mode))

	if quality_option:
		quality_option.clear()
		quality_option.add_item(tr("Графика: Низкая"), GameSettings.GraphicsQuality.LOW)
		quality_option.add_item(tr("Графика: Средняя"), GameSettings.GraphicsQuality.MEDIUM)
		quality_option.add_item(tr("Графика: Высокая"), GameSettings.GraphicsQuality.HIGH)
		quality_option.select(int(GameSettings.graphics_quality))

	if lang_option:
		lang_option.clear()
		lang_option.add_item("Язык: Русский (RU)", 0)
		lang_option.add_item("Нұсқаушы: Қазақша (KK)", 1)
		lang_option.add_item("Language: English (EN)", 2)
		lang_option.select(maxi(0, LANGUAGES.find(GameSettings.language)))
		lang_option.item_selected.connect(func(i: int): _switch_language(LANGUAGES[i]))

	if trans_option:
		trans_option.clear()
		trans_option.add_item(tr("КПП: АКПП"), 0)
		trans_option.add_item(tr("КПП: МКПП"), 1)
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
	_add_voice_row()
	_add_touch_row()
	_build_minimal_menu()
	get_viewport().size_changed.connect(_fit_panel)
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

# v8.5: минималистичное меню — только главные кнопки; всё остальное спрятано в «Настройки»
var _settings_box: Control = null

func _build_minimal_menu() -> void:
	var vbox := get_node_or_null("CenterPanel/Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	var title := vbox.get_node_or_null("TitleLabel") as Label
	if title:
		title.text = tr("ПДД РК 3D")
		title.add_theme_font_size_override("font_size", 34)
	var sub := Label.new()
	sub.text = tr("Тренажёр вождения • Алматы")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.6)
	vbox.add_child(sub)
	vbox.move_child(sub, 1)

	# Все прежние поля и кнопки уходят в скрытый блок настроек с прокруткой
	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.custom_minimum_size = Vector2(0, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	scroll.add_child(inner)
	for c in vbox.get_children():
		if c == title or c == sub:
			continue
		vbox.remove_child(c)
		inner.add_child(c)
	if start_button:
		start_button.text = tr("▶ Начать выбранный режим")
	var credit := Label.new()
	credit.text = tr("3D-модель электромобиля: «Car Concept», Eric Chadwick / Darmstadt Graphics Group, Khronos glTF Sample Assets, CC BY 4.0")
	credit.add_theme_font_size_override("font_size", 11)
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.modulate = Color(1, 1, 1, 0.5)
	inner.add_child(credit)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	vbox.add_child(spacer)
	var big: Array[Control] = [spacer,
		_big_button(tr("Поездить по Алматы"), Color(0.10, 0.52, 0.30), GameSettings.GameMode.FREE_DRIVE),
		_big_button(tr("Автодром"), Color(0.16, 0.36, 0.62), GameSettings.GameMode.AUTODROME_EXAM),
		_big_button(tr("Обучение с нуля"), Color(0.20, 0.27, 0.36), GameSettings.GameMode.BEGINNER_TUTORIAL),
		_big_button(tr("Экзамен в городе"), Color(0.20, 0.27, 0.36), GameSettings.GameMode.CITY_EXAM)]
	for b in big.slice(1):
		vbox.add_child(b)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	if theory_button:
		theory_button.get_parent().remove_child(theory_button)
		theory_button.text = tr("Билеты ПДД")
		theory_button.custom_minimum_size = Vector2(200, 40)
		row.add_child(theory_button)
	var settings_btn := Button.new()
	settings_btn.text = tr("Настройки и другие режимы")
	settings_btn.custom_minimum_size = Vector2(260, 40)
	settings_btn.toggle_mode = true
	row.add_child(settings_btn)
	var english := GameSettings.language == "en"
	var lang_btn := Button.new()
	lang_btn.name = "LanguageButton"
	lang_btn.text = "Русский" if english else "English"
	lang_btn.custom_minimum_size = Vector2(110, 40)
	lang_btn.pressed.connect(func(): _switch_language("ru" if english else "en"))
	row.add_child(lang_btn)
	vbox.add_child(row)
	var disclaimer := Label.new()
	disclaimer.name = "DisclaimerLabel"
	disclaimer.text = tr("Неофициальное учебное приложение. Не связано с госорганами РК, СпецЦОН и МВД.")
	disclaimer.add_theme_font_size_override("font_size", 13)
	disclaimer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disclaimer.modulate = Color(1, 1, 1, 0.65)
	vbox.add_child(disclaimer)
	var sources_btn := Button.new()
	sources_btn.name = "SourcesButton"
	sources_btn.text = tr("Источники правил и оговорка")
	sources_btn.flat = true
	sources_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sources_btn.pressed.connect(func(): SourcesDialog.open(self))
	vbox.add_child(sources_btn)
	vbox.add_child(scroll)
	scroll.visible = false
	_settings_box = scroll
	settings_btn.toggled.connect(func(on: bool):
		scroll.visible = on
		for b in big:
			b.visible = not on
		settings_btn.text = tr("← Главное меню") if on else tr("Настройки и другие режимы")
		_fit_panel()
	)
	_fit_panel()

func _big_button(text: String, col: Color, mode: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = col.lightened(0.15)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	b.add_theme_stylebox_override("focus", sb_h)
	b.pressed.connect(func():
		if mode_option:
			var idx := mode_option.get_item_index(mode)
			if idx >= 0:
				mode_option.select(idx)
		_on_start_pressed()
	)
	return b

# Панель по размеру содержимого, по центру экрана
func _fit_panel() -> void:
	var panel := get_node_or_null("CenterPanel") as Control
	if panel == null:
		return
	var screen := get_viewport_rect().size
	var w := minf(870.0 if (_settings_box and _settings_box.visible) else 560.0, screen.x - 24.0)
	if _settings_box:
		_settings_box.custom_minimum_size.y = 900.0 if ScreenLayout.is_portrait() else 380.0
	panel.offset_left = -w * 0.5
	panel.offset_right = w * 0.5
	panel.offset_top = 0.0
	panel.offset_bottom = 0.0
	panel.reset_size()
	await get_tree().process_frame
	var h := panel.get_combined_minimum_size().y
	# reset_size() мог сузить панель, если тексты короче (английский), — возвращаем ширину и центр
	panel.offset_left = -w * 0.5
	panel.offset_right = w * 0.5
	panel.offset_top = -h * 0.5
	panel.offset_bottom = h * 0.5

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
	_voice_option.add_item(tr("Голос: выкл"))
	_voice_ids = [""]
	for v in AudioVoiceManager.get_voice_list():
		_voice_option.add_item(tr("Голос: ") + str(v.get("name", "?")))
		_voice_ids.append(str(v.get("id", "")))
	var sel := 0
	if GameSettings.tts_enabled:
		sel = maxi(1, _voice_ids.find(GameSettings.tts_voice_id)) if _voice_ids.size() > 1 else 0
	_voice_option.select(sel)
	_voice_option.item_selected.connect(func(_i: int): _apply_voice_choice())
	row.add_child(_voice_option)
	var listen := Button.new()
	listen.text = tr("Прослушать")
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

var _drag_check: CheckBox = null
var _screen_option: OptionButton = null

# v8.9: телефон — управление пальцем и положение экрана
func _add_touch_row() -> void:
	if not touch_check:
		return
	var checks := touch_check.get_parent()
	var row := HFlowContainer.new()
	row.name = "TouchRow"
	row.add_theme_constant_override("h_separation", 12)
	_drag_check = CheckBox.new()
	_drag_check.text = tr("Вести машину пальцем по экрану")
	_drag_check.button_pressed = GameSettings.touch_drag_enabled
	row.add_child(_drag_check)
	_screen_option = OptionButton.new()
	_screen_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_option.add_item(tr("Экран: авто"), ScreenLayout.Mode.AUTO)
	_screen_option.add_item(tr("Экран: вертикально"), ScreenLayout.Mode.PORTRAIT)
	_screen_option.add_item(tr("Экран: горизонтально"), ScreenLayout.Mode.LANDSCAPE)
	_screen_option.select(GameSettings.screen_mode)
	_screen_option.visible = OS.has_feature("mobile")
	_screen_option.item_selected.connect(func(i: int):
		GameSettings.screen_mode = i
		ScreenLayout.apply_orientation()
	)
	row.add_child(_screen_option)
	checks.get_parent().add_child(row)
	checks.get_parent().move_child(row, checks.get_index() + 1)

func _on_steer_changed(val: float) -> void:
	GameSettings.steer_sensitivity = val
	if steer_value_label:
		steer_value_label.text = tr("Чувствительность руля: %.1fx") % val

func _save_profile_inputs() -> void:
	if cadet_input and cadet_input.text.strip_edges() != "":
		GameSettings.cadet_name = _untranslated(cadet_input.text.strip_edges(), GameSettings.cadet_name)
	if school_input and school_input.text.strip_edges() != "":
		GameSettings.driving_school_name = _untranslated(school_input.text.strip_edges(), GameSettings.driving_school_name)

# Имя по умолчанию показано в переводе: пока его не изменили, храним исходное
func _untranslated(typed: String, stored: String) -> String:
	return stored if typed == tr(stored) else typed

func _switch_language(lang: String) -> void:
	_save_options()
	GameSettings.language = lang
	GameSettings.save_settings()
	GameSettings.apply_locale()
	get_tree().reload_current_scene()

func _save_options() -> void:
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
	if lang_option: GameSettings.language = LANGUAGES[lang_option.selected]
	if trans_option: GameSettings.use_manual_transmission = (trans_option.selected == 1)
	if touch_check: GameSettings.show_touch_controls = touch_check.button_pressed
	if _drag_check: GameSettings.touch_drag_enabled = _drag_check.button_pressed
	if quiz_on_error_check: GameSettings.theory_quiz_on_violation = quiz_on_error_check.button_pressed
	if guides_check: GameSettings.show_parking_guides = guides_check.button_pressed
	if auto_blinker_check: GameSettings.auto_cancel_blinkers = auto_blinker_check.button_pressed
	if engine_audio_check: GameSettings.engine_audio_enabled = engine_audio_check.button_pressed
	if abs_check: GameSettings.abs_enabled = abs_check.button_pressed
	_apply_voice_choice()
	GameSettings.save_settings()
	ScreenLayout.refresh()

func _on_start_pressed() -> void:
	_save_options()
	# Android: режимы кроме бесплатных открываются подпиской Google Play
	if not Subscription.can_play(GameSettings.current_mode):
		PaywallDialog.open(self, GameSettings.current_mode, _on_start_pressed)
		return
	LoadingScreen.go_to_city(get_tree())
