class_name ExamHUD
extends Control

@export var car: PlayerCarController
@export var telemetry: CarTelemetry
@export var instructor: DrivingInstructor
@export var tutorial_director: TutorialDirector
@export var replay_recorder: ViolationReplayRecorder
@export var mirror_container: Control
@export var mirror_camera: Camera3D
@export var mirror_label: Label
@export var theory_quiz_panel: TheoryQuizPanel

@export var speed_label: Label
@export var speed_limit_label: Label
@export var gear_label: Label
@export var rpm_label: Label
@export var blinkers_label: Label
@export var lights_label: Label
@export var systems_label: Label
@export var diagnostics_panel: PanelContainer
@export var diagnostics_label: Label
@export var slope_parking_label: Label
@export var points_label: Label
@export var maneuvers_label: Label
@export var instructor_label: Label
@export var violation_popup: PanelContainer
@export var violation_text: Label
@export var result_panel: PanelContainer
@export var result_title: Label
@export var restart_button: Button
@export var replay_result_button: Button
@export var dashboard_button: Button
@export var menu_button: Button

# Карточка интерактивного обучения с нуля (v7.0)
@export var tutorial_panel: PanelContainer
@export var tutorial_step_title: Label
@export var tutorial_key_badge: Label
@export var tutorial_desc: Label
@export var tutorial_progress: ProgressBar
@export var tutorial_skip_btn: Button

# Панель 3D-видеоразбора нарушений «Сергек» (v7.0)
@export var replay_panel: PanelContainer
@export var replay_header: Label
@export var replay_timeline: HSlider
@export var replay_status_label: Label
@export var replay_prev_btn: Button
@export var replay_play_btn: Button
@export var replay_slow_btn: Button
@export var replay_cam_btn: Button
@export var replay_next_btn: Button
@export var replay_close_btn: Button

var _popup_timer: float = 0.0
var _updating_slider: bool = false

# v8.1: стартовая карточка «Как поехать» и отложенный тест по билету
var _start_panel: PanelContainer = null
var _start_label: Label = null
var _start_dismissed: bool = false
var _moving_time: float = 0.0
var _pending_quiz_code: String = ""
var _pending_quiz_points: int = 0
# v8.4: «чистый» экран — подробности только по F1 или на пару секунд, когда что-то меняется
var _help_open: bool = false
var _f1_hint: Label = null
var _instr_timer: float = 9.0
var _cam_name_last: String = ""
var _cam_timer: float = 0.0
var _mirror_text_last: String = ""
var _mirror_timer: float = 3.0
# v8.11: карточка открытой достопримечательности
var _sight_panel: PanelContainer = null
var _sight_label: Label = null
var _sight_timer: float = 0.0
# v8.12: карточка проверки ПДД на улице
var _drill_panel: PanelContainer = null
var _drill_label: Label = null
var _drill_box: StyleBoxFlat = null
var _drill_timer: float = 0.0

func _ready() -> void:
	if violation_popup: violation_popup.visible = false
	if result_panel: result_panel.visible = false
	if tutorial_panel: tutorial_panel.visible = (GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL)
	if replay_panel: replay_panel.visible = false
	if diagnostics_panel: diagnostics_panel.visible = GameSettings.show_diagnostics
	# Keyboard hints make no sense on a phone: hide them when the touch UI is on
	var kb_help := get_node_or_null("BottomRightHelp") as Control
	if kb_help: kb_help.visible = not GameSettings.show_touch_controls

	if instructor_label:
		match GameSettings.current_mode:
			GameSettings.GameMode.BEGINNER_TUTORIAL:
				instructor_label.text = tr("Школа вождения с нуля: следуйте пошаговым подсказкам на карточке обучения (ошибки не прерывают урок)")
			GameSettings.GameMode.AUTODROME_EXAM:
				instructor_label.text = tr("Инструктор (Автодром): Выполните 4 упражнения — Эстакада, Змейка, Гараж и Параллельная парковка")
			GameSettings.GameMode.DOSTYK_HILL_DRILL:
				instructor_label.text = tr("Подъем по пр. Достык (Медеу): Остановитесь на склоне и поднимитесь без отката > 30 см ([Backspace] — повтор)")
			GameSettings.GameMode.PARALLEL_PARKING_DRILL:
				instructor_label.text = tr("Параллельная парковка (ул. Сатпаева): Вкл. правый поворотник [E], заезд задним ходом [↓], бордюр ≤ 40 см")
			GameSettings.GameMode.REGULATOR_DRILL:
				instructor_label.text = tr("Регулировщик (Абылай хана / Толе би): Следите за положением корпуса и жезла (Раздел 5, п. 10 ПДД РК)!")
			GameSettings.GameMode.RAILWAY_DRILL:
				instructor_label.text = tr("Ж/Д переезд Алматы-2 (Раздел 15 ПДД РК): Остановитесь на красный сигнал, пропустите поезд КТЖ и езжайте на БЕЛО-ЛУННЫЙ!")
			_:
				var active_route := CustomRouteManager.get_active_route()
				var route_tag := (tr(" • Маршрут: ") + tr(str(active_route.get("name", "")))) if not active_route.is_empty() else ""
				instructor_label.text = tr("Алматы (пр. Абылай хана%s): Снимите ручник [Space], вкл. ближний свет [L] и начинайте движение") % route_tag

	PddManager.violation_recorded.connect(_on_violation_recorded)
	PddManager.points_updated.connect(_on_points_updated)
	PddManager.exam_failed.connect(_on_exam_failed)
	ProgressManager.exam_passed.connect(_on_exam_passed)
	ProgressManager.progress_updated.connect(_on_progress_updated)

	if instructor:
		instructor.instruction_issued.connect(_on_instruction_issued)

	# Подключаем Интерактивное обучение с нуля
	if tutorial_director:
		tutorial_director.step_updated.connect(_on_tutorial_step_updated)
		tutorial_director.tip_message.connect(_on_tutorial_tip)
		tutorial_director.tutorial_finished.connect(func(): if tutorial_panel: tutorial_panel.visible = false)
	if tutorial_skip_btn and tutorial_director:
		tutorial_skip_btn.pressed.connect(func(): tutorial_director.skip_current_step())

	# Подключаем Видеорегистратор нарушений «Сергек»
	if replay_recorder:
		replay_recorder.replay_started.connect(_on_replay_started)
		replay_recorder.replay_frame_updated.connect(_on_replay_frame_updated)
		replay_recorder.replay_ended.connect(_on_replay_ended)
	if replay_prev_btn and replay_recorder:
		replay_prev_btn.pressed.connect(func(): replay_recorder.switch_clip(-1))
	if replay_next_btn and replay_recorder:
		replay_next_btn.pressed.connect(func(): replay_recorder.switch_clip(1))
	if replay_play_btn and replay_recorder:
		replay_play_btn.pressed.connect(func():
			var paused := replay_recorder.toggle_pause()
			replay_play_btn.text = tr("▶ Пуск") if paused else tr("⏸ Пауза")
		)
	if replay_slow_btn and replay_recorder:
		replay_slow_btn.pressed.connect(func():
			var spd := replay_recorder.toggle_slow_motion()
			replay_slow_btn.text = tr("Скорость: 0.5x") if spd < 0.75 else tr("Скорость: 1.0x")
		)
	if replay_cam_btn and replay_recorder:
		replay_cam_btn.pressed.connect(func():
			var cam_lbl := replay_recorder.cycle_replay_camera()
			replay_cam_btn.text = tr("Ракурс: ") + cam_lbl
		)
	if replay_close_btn and replay_recorder:
		replay_close_btn.pressed.connect(func(): replay_recorder.stop_replay())
	if replay_timeline and replay_recorder:
		replay_timeline.value_changed.connect(func(v: float):
			if not _updating_slider:
				replay_recorder.seek_normalized(v)
		)

	_disable_keyboard_focus(self)
	_build_start_panel()

	if restart_button: restart_button.pressed.connect(_on_restart_pressed)
	if replay_result_button: replay_result_button.pressed.connect(_on_open_replay_pressed)
	if dashboard_button: dashboard_button.pressed.connect(_on_dashboard_pressed)
	if menu_button: menu_button.pressed.connect(_on_menu_pressed)
	_build_city_drive_button()
	_connect_sights.call_deferred()
	_connect_drills.call_deferred()
	_build_f1_hint()
	if speed_label:
		speed_label.add_theme_font_size_override("font_size", 28)
	if slope_parking_label: # подсказка лежит прямо на дороге: без обводки её не прочитать
		slope_parking_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		slope_parking_label.add_theme_constant_override("outline_size", 6)

# Кнопки на экране не должны «перехватывать» клавиатуру: иначе после клика мышью
# пробел/Enter нажимали кнопку вместо ручника, и казалось, что управление не работает.
func _disable_keyboard_focus(node: Node) -> void:
	for child in node.get_children():
		if child is BaseButton or child is Slider:
			(child as Control).focus_mode = Control.FOCUS_NONE
		_disable_keyboard_focus(child)

func _build_start_panel() -> void:
	_start_panel = PanelContainer.new()
	_start_panel.name = "StartHowToPanel"
	_start_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_start_panel.offset_left = 16.0
	_start_panel.offset_right = 470.0
	_start_panel.offset_top = -180.0
	_start_panel.offset_bottom = 90.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.16, 0.86)
	sb.border_color = Color(0.25, 0.75, 1.0, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	_start_panel.add_theme_stylebox_override("panel", sb)
	_start_label = Label.new()
	_start_label.add_theme_font_size_override("font_size", 17)
	_start_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_start_panel.add_child(_start_label)
	add_child(_start_panel)
	# В режиме «Обучение с нуля» шаги объясняет карточка урока — не дублируем
	_start_dismissed = GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL
	_start_panel.visible = not _start_dismissed

func _update_start_panel(delta: float) -> void:
	if not _start_panel or not car:
		return
	if telemetry and telemetry.speed_kmh > 12.0:
		_moving_time += delta
		if _moving_time > 2.5:
			_start_dismissed = true
	var show := not _start_dismissed and not PddManager.is_in_replay and not PddManager.is_paused_for_quiz \
			and not (result_panel and result_panel.visible)
	_start_panel.visible = show
	if not show:
		return
	var ok := "✔"
	var no := "✖"
	var touch := GameSettings.show_touch_controls
	var lines: PackedStringArray = [tr("КАК ПОЕХАТЬ") if touch else tr("КАК ПОЕХАТЬ  (закрыть / открыть — [F1])"), ""]
	lines.append(tr("%s  Ремень безопасности — %s") % [ok if car.seatbelt_fastened else no, tr("кнопка РЕМ") if touch else "[B]"])
	lines.append(tr("%s  Ближний свет фар — %s") % [ok if car.headlights_on else no, tr("кнопка ФАРЫ") if touch else "[L]"])
	var in_d := car.current_gear > 0
	lines.append(tr("%s  Передача: %s — %s") % [ok if in_d else "•", tr("вперёд (D)") if in_d else tr("назад (R)"), tr("кнопка R/D") if touch else tr("назад: стоя нажмите [↓] ещё раз; вперёд: [↑]")])
	lines.append("")
	if touch:
		lines.append(tr("▶ Держите ГАЗ — машина поедет (ручник снимется сам). ТОРМОЗ — остановка, ВЛЕВО / ВПРАВО — руль."))
		if GameSettings.touch_drag_enabled:
			lines.append(tr("▶ Или ведите пальцем по экрану: вперёд — едет, назад — тормозит, а стоя сдаёт назад, вбок — руль."))
	else:
		lines.append(tr("▶ Держите [W] — машина поедет (ручник снимется сам)."))
		lines.append(tr("   [S] — тормоз,  [A]/[D] — руль,  [Space] — ручник,  [C] — камера"))
	if touch: # на телефоне место дорого: без пустых строк
		while lines.has(""):
			lines.remove_at(lines.find(""))
	_start_label.text = "\n".join(lines)

func _connect_sights() -> void:
	var tracker := get_tree().get_first_node_in_group("sights_tracker") as SightsTracker
	if tracker == null:
		return
	_sight_panel = PanelContainer.new()
	_sight_panel.name = "SightPanel"
	_sight_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.16, 0.88)
	sb.border_color = Color(1.0, 0.80, 0.20, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	_sight_panel.add_theme_stylebox_override("panel", sb)
	_sight_label = Label.new()
	_sight_label.add_theme_font_size_override("font_size", 16)
	_sight_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sight_panel.add_child(_sight_label)
	_sight_panel.visible = false
	add_child(_sight_panel)
	# на компьютере — внизу по центру, на телефоне место выбирает _layout_touch_hud
	_sight_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_sight_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sight_panel.offset_left = -210.0
	_sight_panel.offset_right = 350.0
	_sight_panel.offset_bottom = -70.0
	_sight_panel.offset_top = -160.0
	tracker.sight_opened.connect(_on_sight_opened)

func _on_sight_opened(sight: Dictionary, opened_count: int, total: int) -> void:
	var progress := tr("Вы открыли все достопримечательности Алматы!") if opened_count >= total else tr("Открыто мест: %d из %d") % [opened_count, total]
	_sight_label.text = "★ %s\n%s\n%s" % [tr(sight["title"]), tr(sight["fact"]), progress]
	_sight_timer = 9.0
	_sight_panel.visible = true

func _connect_drills() -> void:
	var drills := get_tree().get_first_node_in_group("street_drills") as StreetDrills
	if drills == null or GameSettings.current_mode != GameSettings.GameMode.FREE_DRIVE:
		return # на экзамене подсказок нет, только сами ситуации
	_drill_panel = PanelContainer.new()
	_drill_panel.name = "DrillPanel"
	_drill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drill_box = StyleBoxFlat.new()
	_drill_box.bg_color = Color(0.05, 0.09, 0.16, 0.88)
	_drill_box.set_border_width_all(2)
	_drill_box.set_corner_radius_all(10)
	_drill_box.set_content_margin_all(9)
	_drill_panel.add_theme_stylebox_override("panel", _drill_box)
	_drill_label = Label.new()
	_drill_label.add_theme_font_size_override("font_size", 16)
	_drill_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_drill_panel.add_child(_drill_label)
	_drill_panel.visible = false
	add_child(_drill_panel)
	# на компьютере — справа под баллами, на телефоне место выбирает _layout_touch_hud
	_drill_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_drill_panel.offset_left = -312.0
	_drill_panel.offset_right = -16.0
	_drill_panel.offset_top = -272.0
	_drill_panel.offset_bottom = -192.0
	drills.drill_started.connect(func(title: String, task: String):
		_show_drill(tr("Проверка: %s\n%s") % [title, task], Color(0.35, 0.70, 1.0), 7.0))
	drills.drill_finished.connect(func(passed: bool, title: String, done_count: int, total: int):
		if not passed:
			_show_drill(tr("✖ Не пройдено: %s\nБыло нарушение. Проедьте этот участок ещё раз.") % title, Color(1.0, 0.40, 0.32), 6.0)
		elif done_count >= total:
			_show_drill(tr("✔ Вы прошли все проверки ПДД в городе: %d из %d!") % [done_count, total], Color(0.30, 0.90, 0.45), 10.0)
		else:
			_show_drill(tr("✔ Пройдено: %s\nПроверки: %d из %d") % [title, done_count, total], Color(0.30, 0.90, 0.45), 4.5))

func _show_drill(text: String, color: Color, seconds: float) -> void:
	_drill_label.text = text
	_drill_box.border_color = color
	_drill_timer = seconds
	_drill_panel.visible = true

func _build_f1_hint() -> void:
	_f1_hint = Label.new()
	_f1_hint.name = "F1Hint"
	_f1_hint.text = tr("[F1] — управление и подсказки")
	_f1_hint.add_theme_font_size_override("font_size", 13)
	_f1_hint.modulate = Color(1, 1, 1, 0.6)
	_f1_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f1_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_f1_hint.offset_left = -240.0
	_f1_hint.offset_top = -30.0
	_f1_hint.offset_right = -14.0
	_f1_hint.offset_bottom = -10.0
	_f1_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_f1_hint)
	_apply_help_visibility()

func _apply_help_visibility() -> void:
	var help := get_node_or_null("BottomRightHelp") as Control
	if help:
		help.visible = _help_open
	if _f1_hint:
		_f1_hint.visible = not _help_open and not GameSettings.show_touch_controls

func _show_instructor_panel(seconds: float = 8.0) -> void:
	_instr_timer = seconds
	if instructor_label and instructor_label.get_parent() is Control:
		(instructor_label.get_parent() as Control).visible = true

func _update_compact_hud(delta: float) -> void:
	if _sight_panel and _sight_panel.visible:
		_sight_timer -= delta
		if _sight_timer <= 0.0 or PddManager.is_in_replay:
			_sight_panel.visible = false
	if _drill_panel and _drill_panel.visible:
		_drill_timer -= delta
		if _drill_timer <= 0.0 or PddManager.is_in_replay:
			_drill_panel.visible = false
	# Панель инструктора — только пока есть свежее указание
	if instructor_label and instructor_label.get_parent() is Control:
		_instr_timer -= delta
		var panel := instructor_label.get_parent() as Control
		panel.visible = _instr_timer > 0.0 or _help_open
	# Подпись зеркала — 2.5 с после смены режима
	if mirror_label:
		if mirror_label.text != _mirror_text_last:
			_mirror_text_last = mirror_label.text
			_mirror_timer = 2.5
		_mirror_timer -= delta
		mirror_label.visible = _mirror_timer > 0.0 or _help_open
	# Нижняя левая панель подстраивает высоту под видимые строки
	var bl := get_node_or_null("BottomLeftPanel") as Control
	if GameSettings.show_touch_controls or ScreenLayout.is_portrait():
		_layout_touch_hud()
	elif bl:
		bl.offset_top = bl.offset_bottom - bl.get_combined_minimum_size().y

func _place(node: Control, rect: Rect2) -> void:
	node.set_anchors_preset(Control.PRESET_TOP_LEFT, true)
	node.position = rect.position
	node.size = rect.size

# v8.9: на телефоне низ экрана занят кнопками, поэтому приборы и подсказки стоят сверху.
# Альбомный: карта и скорость слева, зеркало по центру. Книжный: всё столбиком во всю ширину.
func _layout_touch_hud() -> void:
	var ins := ScreenLayout.safe_insets()
	var scr := get_viewport_rect().size
	var portrait := ScreenLayout.is_portrait()
	var left := 16.0 + ins.x
	var right := scr.x - 16.0 - ins.z
	var top := 12.0 + ins.y
	var speed := get_node("BottomLeftPanel") as Control
	var points := get_node("TopRightPanel") as Control
	var instr := get_node("TopCenterPanel") as Control
	var overlay := get_node("TouchDriveOverlay") as TouchDriveOverlay
	var bottom := overlay.controls_top() if GameSettings.show_touch_controls else scr.y - ins.w

	_place(get_node("MiniMapRadar") as Control, Rect2(left, top, 170, 170))
	var x := left + 180.0
	var speed_size := speed.get_combined_minimum_size()
	var points_size := points.get_combined_minimum_size()
	var y := top # откуда начинаются сообщения
	var msg := Rect2(left, 0, right - left, 0)
	if portrait:
		if mirror_container.visible:
			_place(mirror_container, Rect2(x, y, right - x, 92))
			y += 100.0
		_place(mirror_label, Rect2(x, y - 30.0, right - x, 20))
		_place(speed, Rect2(Vector2(x, y), speed_size))
		if speed_size.x + points_size.x + 8.0 <= right - x:
			_place(points, Rect2(Vector2(right - points_size.x, y), points_size))
			y += maxf(speed_size.y, points_size.y)
		else: # узко: баллы под скоростью
			_place(points, Rect2(Vector2(x, y + speed_size.y + 6.0), points_size))
			y += speed_size.y + 6.0 + points_size.y
		y = maxf(y, top + 170.0) + 8.0
	else:
		_place(speed, Rect2(Vector2(x, top), speed_size))
		_place(points, Rect2(Vector2(right - points_size.x, top), points_size))
		y = 102.0 + ins.y
		var half := 345.0
		msg.position.x = maxf(scr.x * 0.5 - half, x + speed_size.x + 8.0)
		msg.size.x = minf(scr.x * 0.5 + half, right) - msg.position.x

	for panel: Control in [violation_popup, _drill_panel, instr, _sight_panel]:
		if panel and panel.visible:
			var h := maxf(44.0, panel.get_combined_minimum_size().y)
			_place(panel, Rect2(msg.position.x, y, msg.size.x, h))
			y += h + 8.0
	for card: Control in [tutorial_panel, _start_panel]:
		if card and card.visible:
			var w := msg.size.x if portrait else (360.0 if card == tutorial_panel else 500.0)
			var card_y := y if portrait else top + maxf(170.0, speed_size.y) + 10.0
			_place(card, Rect2(left, card_y, w, card.get_combined_minimum_size().y))
	if slope_parking_label:
		slope_parking_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var hint_h := maxf(44.0, slope_parking_label.get_combined_minimum_size().y)
		if portrait:
			_place(slope_parking_label, Rect2(left, bottom - hint_h - 10.0, right - left, hint_h))
		else:
			var hw := minf(340.0, scr.x * 0.5 - 330.0 - maxf(left, scr.x - right))
			_place(slope_parking_label, Rect2(scr.x * 0.5 - hw, scr.y - ins.w - 16.0 - hint_h, hw * 2.0, hint_h))
	if replay_panel and replay_panel.visible:
		var rw := minf(780.0, right - left)
		var rh := replay_panel.get_combined_minimum_size().y
		_place(replay_panel, Rect2(scr.x * 0.5 - rw * 0.5, scr.y - ins.w - 16.0 - rh, rw, rh))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_help"):
		_help_open = not _help_open
		_apply_help_visibility()
		_start_dismissed = not _help_open
		if GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL and not _help_open:
			_start_dismissed = true
		if _help_open:
			_moving_time = -999.0
			return
		return
	if event.is_action_pressed("open_replay") and replay_recorder and not PddManager.is_paused_for_quiz:
		if replay_recorder.is_playing_replay:
			replay_recorder.stop_replay()
		elif replay_recorder.has_clips():
			if result_panel: result_panel.visible = false
			replay_recorder.start_replay(-1)
		else:
			if violation_text and violation_popup:
				violation_text.text = tr("ВИДЕОРЕГИСТРАТОР «СЕРГЕК»: нарушений пока нет — клипы повтора появятся после первого замечания.")
				violation_popup.visible = true
				_popup_timer = 3.5

func _process(delta: float) -> void:
	if not PddManager.is_in_replay:
		_update_smart_mirror()

	if telemetry and speed_label:
		var cam_name := car.smooth_camera.get_mode_name() if (car and car.smooth_camera) else ""
		if cam_name != _cam_name_last:
			_cam_timer = 2.0 if _cam_name_last != "" else 0.0
			_cam_name_last = cam_name
		_cam_timer -= delta
		speed_label.text = tr("%d км/ч") % int(telemetry.speed_kmh)
		if _cam_timer > 0.0 or _help_open:
			speed_label.text += tr("   Камера [C]: %s") % cam_name

	if telemetry and speed_limit_label:
		if GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL:
			speed_limit_label.text = tr("Учебная площадка (Обучение с нуля)")
		elif GameSettings.current_mode == GameSettings.GameMode.AUTODROME_EXAM:
			speed_limit_label.text = tr("Автодром СпецЦОН (макс. 20 км/ч)")
		elif telemetry.current_lane and is_instance_valid(telemetry.current_lane):
			var limit := int(telemetry.current_lane.speed_limit_kmh)
			var bus_tag := " [BUS LANE!]" if telemetry.current_lane.is_bus_lane_restricted_now() else ""
			speed_limit_label.text = tr("%s • лимит %d%s") % [tr(telemetry.current_lane.street_name), limit, bus_tag]
		else:
			speed_limit_label.text = tr("Алматы • Перекресток (60 км/ч)")

	if car and gear_label:
		var mode_str := tr("АКПП") if car.transmission == PlayerCarController.TransmissionType.AUTOMATIC else tr("МКПП")
		var gear_str := ""
		if car.current_gear == -1:
			gear_str = "R"
		elif car.current_gear == 0:
			gear_str = "N"
		elif car.transmission == PlayerCarController.TransmissionType.AUTOMATIC:
			gear_str = "D%d" % car.auto_display_gear
		else:
			gear_str = str(car.current_gear)
		var hb_str := tr("   (P) ручник — [Space]") if car.handbrake_engaged else ""
		gear_label.text = ("%s: %s%s" % [mode_str, gear_str, hb_str]) if _help_open else ("%s%s" % [gear_str, hb_str])

	if car and rpm_label:
		var bar_count := clampi(int(car.current_rpm / 600.0), 0, 11)
		var bar := "▮".repeat(bar_count) + "▯".repeat(11 - bar_count)
		var shift_tip := tr("  [▲ ПЕРЕДАЧА R!]") if car.high_rpm_shift_hint else ""
		var engine_str := tr("%d об/мин") % int(car.current_rpm) if car.engine_running else tr("ЗАГЛОХ: [Shift]+[W]")
		rpm_label.text = tr("ДВС: %s %s%s") % [engine_str, bar, shift_tip]
		rpm_label.visible = _help_open or not car.engine_running or car.high_rpm_shift_hint \
				or car.transmission != PlayerCarController.TransmissionType.AUTOMATIC

	if car and lights_label:
		if car.high_beam_on:
			lights_label.text = tr("Фары [L/K]: ДАЛЬНИЙ СВЕТ (Осторожно п.19.2!)")
		elif car.headlights_on:
			lights_label.text = tr("Фары [L/K]: Ближний свет ВКЛ")
		else:
			lights_label.text = tr("Фары [L/K]: ВЫКЛ (%s)") % (tr("ОБЯЗАТЕЛЬНО НОЧЬЮ!") if GameSettings.is_dark_time() else tr("п.19.5!"))
		# показываем, только когда фары выключены (нужно включить) или горит дальний
		lights_label.visible = _help_open or car.high_beam_on or not car.headlights_on

	if telemetry and blinkers_label:
		if car and car.hazard_lights_on:
			blinkers_label.text = tr("⚠ АВАРИЙКА [Z]: ВКЛ   ◀  ▶")
		else:
			var left := "◀ [Q]" if telemetry.left_blinker else "◁ [Q]"
			var right := "[E] ▶" if telemetry.right_blinker else "[E] ▷"
			var auto_tag := tr(" (Авто)") if GameSettings.auto_cancel_blinkers else tr(" (Ручн.)")
			blinkers_label.text = tr("Поворотники%s: %s   %s") % [auto_tag, left, right]
		blinkers_label.visible = _help_open or telemetry.left_blinker or telemetry.right_blinker or (car != null and car.hazard_lights_on)

	if car and systems_label:
		var belt := tr("Ремень[B]: ОК") if car.seatbelt_fastened else tr("Ремень[B]: НЕТ!")
		var wip := tr("Дворн.[X]: ") + car.get_wiper_mode_name()
		var lim := (tr("Лимит[U]: %d") % car.speed_limiter_kmh) if car.speed_limiter_kmh > 0 else tr("Лимит[U]: Выкл")
		var abs_tag := " | ABS!" if car.abs_active else ""
		if _help_open:
			systems_label.text = "%s | %s | %s%s" % [belt, wip, lim, abs_tag]
		else:
			var parts: PackedStringArray = []
			if not car.seatbelt_fastened: parts.append(tr("Ремень не пристёгнут — [B]"))
			if car.abs_active: parts.append("ABS")
			if car.speed_limiter_kmh > 0: parts.append(tr("Лимит %d") % car.speed_limiter_kmh)
			systems_label.text = "  ".join(parts)
		systems_label.visible = _help_open or systems_label.text != ""

	_update_diagnostics_overlay()
	_update_compact_hud(delta)

	_update_slope_and_parking_hint()
	_update_start_panel(delta)

	# Тест по билету открываем только после остановки, а не посреди дороги
	if _pending_quiz_code != "" and telemetry and telemetry.speed_kmh < 1.5 \
			and not PddManager.is_paused_for_quiz and not PddManager.is_in_replay and PddManager.is_exam_active:
		var code := _pending_quiz_code
		_pending_quiz_code = ""
		if theory_quiz_panel:
			theory_quiz_panel.open_for_violation(code, _pending_quiz_points)

	if _popup_timer > 0.0:
		_popup_timer -= delta
		if _popup_timer <= 0.0 and violation_popup:
			violation_popup.visible = false

func _on_tutorial_step_updated(step_num: int, total: int, title: String, key_hint: String, desc: String, progress_01: float) -> void:
	if tutorial_panel: tutorial_panel.visible = true
	if tutorial_step_title: tutorial_step_title.text = tr("УРОК %d ИЗ %d • %s") % [step_num, total, title]
	if tutorial_key_badge: tutorial_key_badge.text = tr("▶ ДЕЙСТВИЕ: %s") % key_hint
	if tutorial_desc: tutorial_desc.text = desc
	if tutorial_progress: tutorial_progress.value = progress_01 * 100.0

func _on_tutorial_tip(text: String) -> void:
	if violation_text and violation_popup:
		violation_text.text = tr("ПОДСКАЗКА ИНСТРУКТОРА:\n%s") % text
		violation_popup.visible = true
		_popup_timer = 4.0

func _on_replay_started(clip: Dictionary, clip_idx: int, total_clips: int, _dur: float) -> void:
	if replay_panel: replay_panel.visible = true
	if mirror_container: mirror_container.visible = false
	if replay_header:
		replay_header.text = tr("🎥 ВИДЕОРАЗБОР «СЕРГЕК» (%d / %d) • %s (+%d б.)\n%s") % [
			clip_idx + 1, total_clips, clip.get("article", ""), int(clip.get("points", 0)), clip.get("description", "")
		]
	if replay_play_btn: replay_play_btn.text = tr("⏸ Пауза")
	if replay_slow_btn: replay_slow_btn.text = tr("Скорость: 1.0x")

func _on_replay_frame_updated(cur_sec: float, dur_sec: float, speed_kmh: float, is_moment: bool) -> void:
	if replay_timeline:
		_updating_slider = true
		replay_timeline.value = clampf(cur_sec / maxf(0.1, dur_sec), 0.0, 1.0)
		_updating_slider = false
	if replay_status_label:
		var badge := tr("  🔴 [МОМЕНТ ФИКСАЦИИ НАРУШЕНИЯ]") if is_moment else ""
		replay_status_label.text = tr("Время: %.1f / %.1f сек  |  Скорость ТС: %d км/ч%s") % [cur_sec, dur_sec, int(speed_kmh), badge]

func _on_replay_ended() -> void:
	if replay_panel: replay_panel.visible = false
	if diagnostics_panel: diagnostics_panel.visible = GameSettings.show_diagnostics

func _on_open_replay_pressed() -> void:
	if replay_recorder and replay_recorder.has_clips():
		if result_panel: result_panel.visible = false
		replay_recorder.start_replay(0)

func _update_smart_mirror() -> void:
	if not mirror_container or not mirror_camera or not car:
		return

	var mode := GameSettings.mirror_mode
	if mode == GameSettings.MirrorMode.OFF:
		mirror_container.visible = false
		if mirror_label:
			mirror_label.text = tr("Зеркало [M]: Выкл")
		return

	mirror_container.visible = true
	var effective := mode
	var auto_suffix := ""

	if mode == GameSettings.MirrorMode.AUTO_SMART:
		if car.current_gear == -1:
			effective = GameSettings.MirrorMode.RIGHT_CURB
			auto_suffix = tr(" → Правый бордюр (R)")
		elif telemetry and telemetry.left_blinker and telemetry.speed_kmh > 4.0:
			effective = GameSettings.MirrorMode.LEFT_SIDE
			auto_suffix = tr(" → Левая слепая зона")
		elif telemetry and telemetry.right_blinker and telemetry.speed_kmh > 4.0:
			effective = GameSettings.MirrorMode.RIGHT_CURB
			auto_suffix = tr(" → Правая слепая зона")
		else:
			effective = GameSettings.MirrorMode.REAR_CENTER
			auto_suffix = tr(" → Салонное заднее")

	if mirror_label:
		mirror_label.text = tr("Зеркало [M]: %s%s") % [GameSettings.get_mirror_mode_name(mode), auto_suffix]

	var fwd := car.global_transform.basis.z.normalized()
	var right_vec := -car.global_transform.basis.x.normalized()
	var origin: Vector3
	var target: Vector3

	match effective:
		GameSettings.MirrorMode.RIGHT_CURB:
			origin = car.global_position + right_vec * 1.02 + Vector3.UP * 1.05 + fwd * 0.55
			var dip := -1.85 if car.current_gear == -1 else -0.55
			target = origin - fwd * 10.0 + right_vec * 0.65 + Vector3.UP * dip
			mirror_camera.fov = 62.0
		GameSettings.MirrorMode.LEFT_SIDE:
			origin = car.global_position - right_vec * 1.02 + Vector3.UP * 1.05 + fwd * 0.55
			target = origin - fwd * 14.0 - right_vec * 2.2 + Vector3.DOWN * 0.45
			mirror_camera.fov = 66.0
		_:
			origin = car.global_position + Vector3.UP * 1.45 - fwd * 0.5
			target = origin - fwd * 16.0 + Vector3.DOWN * 0.45
			mirror_camera.fov = 65.0

	mirror_camera.global_position = origin
	mirror_camera.look_at(target, Vector3.UP)

func _update_slope_and_parking_hint() -> void:
	if not slope_parking_label or not car or PddManager.is_in_replay:
		if slope_parking_label: slope_parking_label.visible = false
		return

	if car.hint_text != "":
		slope_parking_label.text = car.hint_text
		slope_parking_label.visible = true
		return

	if car.horn_feedback_text != "":
		slope_parking_label.text = car.horn_feedback_text
		slope_parking_label.visible = true
		return

	if car.is_tailgating_warning:
		slope_parking_label.text = tr("⚠ ОПАСНАЯ ДИСТАНЦИЯ (п. 9.10 ПДД РК): %.1f м (%.1f сек) — увеличьте интервал!") % [car.front_obstacle_dist_m, car.front_headway_sec]
		slope_parking_label.visible = true
		return

	if car.is_on_black_ice:
		slope_parking_label.text = tr("⚠ ВНИМАНИЕ: ЧЕРНЫЙ ГОЛОЛЕД! Сцепление шин снижено — избегайте резкого торможения!")
		slope_parking_label.visible = true
		return

	for node in get_tree().get_nodes_in_group("emergency_vehicles"):
		var ev := node as Node3D
		if ev and ev.global_position.distance_to(car.global_position) < 34.0:
			slope_parking_label.text = tr("🚨 ПРИБЛИЖАЕТСЯ СПЕЦТРАНСПОРТ С МИГАЛКАМИ — УСТУПИТЕ ДОРОГУ (п. 3.2 ПДД РК)!")
			slope_parking_label.visible = true
			return

	# Проверка приближения к Ж/Д переезду (Раздел 15 ПДД РК)
	if GameSettings.show_parking_guides or GameSettings.current_mode == GameSettings.GameMode.RAILWAY_DRILL:
		for node in get_tree().get_nodes_in_group("railway_crossings"):
			var rc := node as RailwayCrossing3D
			if rc and rc.global_position.distance_to(car.global_position) < 52.0:
				slope_parking_label.text = rc.get_human_hint()
				slope_parking_label.visible = true
				return

	# Проверка приближения к 3D-регулировщику полиции РК (подсказка жеста при включенных 3D-подсказках или в тренировке)
	if GameSettings.show_parking_guides or GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
		for node in get_tree().get_nodes_in_group("traffic_regulators"):
			var reg := node as TrafficRegulator3D
			if reg and reg.global_position.distance_to(car.global_position) < 48.0:
				var car_fwd := car.global_transform.basis.z.normalized()
				slope_parking_label.text = reg.get_human_hint_for_approach(car_fwd)
				slope_parking_label.visible = true
				return

	if GameSettings.show_parking_guides:
		for node in get_tree().get_nodes_in_group("parking_zones"):
			var pz := node as ParallelParkingTrigger
			if pz:
				var hint := pz.get_live_hint_text()
				if hint != "":
					slope_parking_label.text = hint
					slope_parking_label.visible = true
					return

	if absf(car.current_slope_deg) > 2.5:
		slope_parking_label.text = tr("Уклон: %+.1f° | Откат: %d см (допуск ≤ 30 см)") % [car.current_slope_deg, car.live_rollback_cm]
		slope_parking_label.visible = true
		return

	slope_parking_label.visible = false

func _on_points_updated(total_points: int) -> void:
	if points_label:
		if GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL:
			points_label.text = tr("Режим обучения (Без вылета)")
		elif GameSettings.current_mode == GameSettings.GameMode.FREE_DRIVE:
			points_label.text = tr("Ошибок зафиксировано: %d") % PddManager.violation_log.size()
		else:
			points_label.text = tr("Штрафные баллы: %d / %d") % [total_points, PddManager.MAX_PENALTY_POINTS]

func _on_violation_recorded(code: String, article: String, description: String, points: int, _total_points: int) -> void:
	if violation_text and violation_popup:
		violation_text.text = tr("Нарушение: %s\n%s, +%d б.   [V] — повтор") % [description, article, points]
		violation_popup.visible = true
		_popup_timer = 5.5

	if GameSettings.theory_quiz_on_violation and PddManager.is_exam_active \
			and GameSettings.current_mode != GameSettings.GameMode.BEGINNER_TUTORIAL \
			and GameSettings.current_mode != GameSettings.GameMode.FREE_DRIVE \
			and code != "CURB_HIT" \
			and points < TrafficViolation.Severity.CRITICAL and theory_quiz_panel:
		# Раньше тест всплывал сразу и машина замирала посреди дороги. Теперь — после остановки.
		_pending_quiz_code = code
		_pending_quiz_points = points
		if violation_text:
			violation_text.text += tr("\nВопрос по билету — после остановки")

func _on_progress_updated(completed: int, required: int, task_label: String) -> void:
	if maneuvers_label:
		if GameSettings.current_mode == GameSettings.GameMode.FREE_DRIVE:
			maneuvers_label.text = tr("Режим: Свободная практика")
		else:
			maneuvers_label.text = "%s: %d / %d" % [task_label, completed, required]

func _on_instruction_issued(text_ru: String, _text_kk: String, _dir: int) -> void:
	if instructor_label:
		instructor_label.text = tr("Инструктор: %s") % text_ru
		_show_instructor_panel(8.0)

func _on_exam_failed(reason: String) -> void:
	if result_title and result_panel:
		result_title.text = tr("ЭКЗАМЕН НЕ СДАН\nПричина: %s\n\n%s") % [
			reason,
			_format_violation_report()
		]
		if replay_result_button:
			replay_result_button.visible = (replay_recorder != null and replay_recorder.has_clips())
		result_panel.visible = true

func _on_exam_passed(tasks: int, points: int) -> void:
	if result_title and result_panel:
		var title := tr("КУРС «ОБУЧЕНИЕ С НУЛЯ» ПРОЙДЕН!") if GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL else tr("ЭКЗАМЕН СДАН!")
		result_title.text = tr("%s\nВыполнено заданий: %d | Штрафные баллы: %d / 100\n\n%s") % [
			title,
			tasks,
			points,
			_format_violation_report()
		]
		if replay_result_button:
			replay_result_button.visible = (replay_recorder != null and replay_recorder.has_clips())
		result_panel.visible = true

func _format_violation_report() -> String:
	if PddManager.violation_log.is_empty():
		return tr("Замечаний нет. Штрафы КоАП РК: 0 ₸. Отличное вождение!")
	var fine_sum := FineCalculatorKZ.sum_violations_kzt(PddManager.violation_log)
	var lines: PackedStringArray = [
		tr("Штрафы КоАП РК: %d МРП = %s (со скидкой 50%%: %s)") % [
			int(fine_sum["mrp"]),
			FineCalculatorKZ.format_kzt(int(fine_sum["kzt"])),
			FineCalculatorKZ.format_kzt(int(fine_sum["kzt_50"]))
		],
		tr("Разбор замечаний:")
	]
	for entry in PddManager.violation_log:
		var kzt_lbl := FineCalculatorKZ.format_kzt(int(entry.get("fine_kzt", 0)))
		lines.append(tr("• [%s] %s (+%d б., %s)") % [entry["article"], entry["description"], entry["points"], kzt_lbl])
	return "\n".join(lines)

func _update_diagnostics_overlay() -> void:
	if not diagnostics_panel or not diagnostics_label:
		return
	diagnostics_panel.visible = GameSettings.show_diagnostics
	if not diagnostics_panel.visible:
		return
	var fps := Engine.get_frames_per_second()
	var frame_ms := 1000.0 / maxf(1.0, float(fps))
	var pos := car.global_position if car else Vector3.ZERO
	var slip := car.current_tire_slip if car else 0.0
	var rad_txt := (tr("%.1f м (%.1f с)") % [car.front_obstacle_dist_m, car.front_headway_sec]) if (car and car.front_obstacle_dist_m < 28.0) else tr("Свободно (>28 м)")
	var npc_cnt := get_tree().get_nodes_in_group("pedestrians").size()
	var bot_cnt := get_tree().get_nodes_in_group("traffic").size()
	diagnostics_label.text = tr("[F3] ДИАГНОСТИКА v%s\nFPS: %d (%.1f мс) | Сцепление: %.2f | ABS: %s\nКоорд: X=%.1f Y=%.1f Z=%.1f\nРадар дистанции: %s\nНПС: %d | Трафик: %d | Штрафы: %s") % [
		ProjectSettings.get_setting("application/config/version", ""), fps, frame_ms, slip, (tr("ВКЛ") if GameSettings.abs_enabled else tr("ВЫКЛ")),
		pos.x, pos.y, pos.z, rad_txt, npc_cnt, bot_cnt,
		FineCalculatorKZ.format_kzt(PddManager.total_fine_kzt)
	]

func _on_restart_pressed() -> void:
	DisplayServer.tts_stop()
	LoadingScreen.go_to_city(get_tree())

# v8.1.4: после обучения/экзамена машина раньше просто замирала. Теперь можно сразу поехать по городу.
var _city_drive_btn: Button = null

func _build_city_drive_button() -> void:
	if not result_panel or not restart_button:
		return
	_city_drive_btn = Button.new()
	_city_drive_btn.text = tr("🚗 Поехать по городу Алматы (свободная езда) [Enter]")
	_city_drive_btn.focus_mode = Control.FOCUS_NONE
	_city_drive_btn.add_theme_color_override("font_color", Color(0.75, 1.0, 0.75))
	_city_drive_btn.add_theme_font_size_override("font_size", 18)
	_city_drive_btn.pressed.connect(_on_city_drive_pressed)
	var box := restart_button.get_parent()
	box.add_child(_city_drive_btn)
	box.move_child(_city_drive_btn, restart_button.get_index())

func _on_city_drive_pressed() -> void:
	DisplayServer.tts_stop()
	GameSettings.current_mode = GameSettings.GameMode.FREE_DRIVE
	LoadingScreen.go_to_city(get_tree())

func _unhandled_key_input(event: InputEvent) -> void:
	if result_panel and result_panel.visible and event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		_on_city_drive_pressed()

func _on_dashboard_pressed() -> void:
	DisplayServer.tts_stop()
	get_tree().change_scene_to_file("res://scenes/InstructorDashboard.tscn")

func _on_menu_pressed() -> void:
	DisplayServer.tts_stop()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
