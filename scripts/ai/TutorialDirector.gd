class_name TutorialDirector
extends Node

signal step_updated(step_index: int, total_steps: int, title: String, key_hint: String, instruction: String, progress_01: float)
signal tip_message(text: String)
signal tutorial_finished

@export var car: PlayerCarController
@export var telemetry: CarTelemetry

const TOTAL_STEPS := 10

var is_active: bool = false
var current_step: int = 0

var _step_origin: Vector3 = Vector3.ZERO
var _used_left_blinker: bool = false
var _used_right_blinker: bool = false
var _steered_left_ok: bool = false
var _steered_right_ok: bool = false
var _used_interior_cam: bool = false
var _used_mirror_switch: bool = false
var _initial_mirror_mode: int = 0
var _step_hold_timer: float = 0.0
var _nudge_cooldown: float = 0.0

func start_tutorial() -> void:
	if GameSettings.current_mode != GameSettings.GameMode.BEGINNER_TUTORIAL:
		is_active = false
		return
	is_active = true
	current_step = 0
	_begin_step(0)

func skip_current_step() -> void:
	if not is_active:
		return
	_advance_step()

func _begin_step(idx: int) -> void:
	current_step = idx
	_step_hold_timer = 0.0
	_nudge_cooldown = 2.0
	if car:
		_step_origin = car.global_position

	_used_left_blinker = false
	_used_right_blinker = false
	_steered_left_ok = false
	_steered_right_ok = false
	_used_interior_cam = false
	_used_mirror_switch = false
	_initial_mirror_mode = int(GameSettings.mirror_mode)

	var info := _get_step_meta(idx)
	emit_signal("step_updated", idx + 1, TOTAL_STEPS, info["title"], info["key"], info["desc"], 0.0)
	GameSettings.speak_instruction(info["voice_ru"], info["voice_kk"])
	ProgressManager.emit_signal("progress_updated", idx, TOTAL_STEPS, tr("Школа новичка"))

func _physics_process(delta: float) -> void:
	if not is_active or not car or not telemetry or PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return

	if _nudge_cooldown > 0.0:
		_nudge_cooldown -= delta

	var info := _get_step_meta(current_step)
	var progress := 0.0
	var done := false

	match current_step:
		0: # Шаг 1: Включить ближний свет фар [L] (п. 19.5 ПДД РК)
			progress = 1.0 if car.headlights_on else 0.0
			done = car.headlights_on
			if not done and Input.get_action_strength("throttle") > 0.2 and _nudge_cooldown <= 0.0:
				_nudge_cooldown = 4.0
				emit_signal("tip_message", tr("Подсказка: сначала включите ближний свет фар клавишей [L] (требование п. 19.5 ПДД РК)!"))

		1: # Шаг 2: Снять стояночный тормоз (ручник) [Space]
			progress = 1.0 if not car.handbrake_engaged else 0.0
			done = not car.handbrake_engaged
			if not done and Input.get_action_strength("throttle") > 0.2 and _nudge_cooldown <= 0.0:
				_nudge_cooldown = 4.0
				emit_signal("tip_message", tr("Машина стоит на ручнике! Нажмите [Space], чтобы отпустить стояночный тормоз."))

		2: # Шаг 3: Плавный старт и разгон (проехать 18 м со скоростью 15..35 км/ч)
			var dist := car.global_position.distance_to(_step_origin)
			progress = clampf(dist / 18.0, 0.0, 1.0)
			if telemetry.speed_kmh > 38.0 and _nudge_cooldown <= 0.0:
				_nudge_cooldown = 3.5
				emit_signal("tip_message", tr("Слишком быстро для учебной площадки! Отпустите газ и держите скорость около 20–25 км/ч."))
			done = dist >= 18.0

		3: # Шаг 4: Плавная остановка педалью тормоза [S]
			if telemetry.is_stopped:
				_step_hold_timer += delta
			else:
				_step_hold_timer = 0.0
			progress = clampf(_step_hold_timer / 0.8, 0.0, 1.0)
			done = _step_hold_timer >= 0.8

		4: # Шаг 5: Подача сигналов поворота [Q] и [E] (п. 8.1 ПДД РК)
			if telemetry.left_blinker: _used_left_blinker = true
			if telemetry.right_blinker: _used_right_blinker = true
			progress = (0.5 if _used_left_blinker else 0.0) + (0.5 if _used_right_blinker else 0.0)
			done = _used_left_blinker and _used_right_blinker

		5: # Шаг 6: Управление рулем в движении (повернуть влево [A] и вправо [D])
			var steer_deg := rad_to_deg(car.steering)
			if telemetry.speed_kmh > 4.0:
				# порог 5°: на скорости колёса поворачиваются меньше (зависимость руля от скорости)
				if steer_deg > 5.0: _steered_left_ok = true
				if steer_deg < -5.0: _steered_right_ok = true
			elif absf(steer_deg) > 10.0 and _nudge_cooldown <= 0.0:
				_nudge_cooldown = 4.0
				emit_signal("tip_message", tr("Нажмите [W], чтобы рулить именно в движении — так вырабатывается чувство габаритов."))
			progress = (0.5 if _steered_left_ok else 0.0) + (0.5 if _steered_right_ok else 0.0)
			done = _steered_left_ok and _steered_right_ok

		6: # Шаг 7: Обзор из 3D-салона [C] и умное зеркало [M]
			if car.smooth_camera and car.smooth_camera.mode == SmoothFollowCamera.CameraMode.INTERIOR:
				_used_interior_cam = true
			if int(GameSettings.mirror_mode) != _initial_mirror_mode:
				_used_mirror_switch = true
			progress = (0.5 if _used_interior_cam else 0.0) + (0.5 if _used_mirror_switch else 0.0)
			done = _used_interior_cam and _used_mirror_switch

		7: # Шаг 8: Задний ход [F] + контроль правого бордюра в зеркале (проехать 6 м назад)
			if car.current_gear == -1:
				var back_dist := car.global_position.distance_to(_step_origin)
				progress = clampf(back_dist / 6.0, 0.0, 1.0)
				done = back_dist >= 6.0
			else:
				_step_origin = car.global_position
				progress = 0.0

		8: # Шаг 9: Безопасная остановка и фиксация ручником [Space]
			if telemetry.is_stopped and car.handbrake_engaged:
				_step_hold_timer += delta
			else:
				_step_hold_timer = 0.0
				if car.handbrake_engaged and not telemetry.is_stopped and _nudge_cooldown <= 0.0:
					_nudge_cooldown = 3.0
					emit_signal("tip_message", tr("Сначала полностью остановитесь тормозом [S], потом ручник [Space]."))
				elif telemetry.is_stopped and not car.handbrake_engaged and _nudge_cooldown <= 0.0:
					_nudge_cooldown = 3.0
					emit_signal("tip_message", tr("Машина стоит — теперь поднимите ручник [Space]."))
			progress = clampf(_step_hold_timer / 1.0, 0.0, 1.0)
			done = _step_hold_timer >= 1.0

		9: # Шаг 10: Пробный маневр вперед с включенным правым поворотником (подготовка к городу)
			if car.current_gear == 1 and not car.handbrake_engaged and telemetry.right_blinker:
				var d2 := car.global_position.distance_to(_step_origin)
				progress = clampf(d2 / 12.0, 0.0, 1.0)
				done = d2 >= 12.0
			else:
				_step_origin = car.global_position
				progress = 0.25 if (car.current_gear == 1 and telemetry.right_blinker) else 0.0

	emit_signal("step_updated", current_step + 1, TOTAL_STEPS, info["title"], info["key"], info["desc"], progress)

	if done:
		_advance_step()

func _advance_step() -> void:
	if AudioVoiceManager:
		AudioVoiceManager.play_gear_shift_click()
	if current_step + 1 < TOTAL_STEPS:
		_begin_step(current_step + 1)
	else:
		is_active = false
		emit_signal("tutorial_finished")
		ProgressManager.complete_beginner_tutorial()

func _get_step_meta(idx: int) -> Dictionary:
	var steps: Array[Dictionary] = [
		{
			"title": tr("Подготовка: Ближний свет фар (п. 19.5 ПДД РК)"),
			"key": tr("Нажмите [L]"),
			"desc": tr("В Казахстане фары ближнего света или ДХО обязательны даже днем. Нажмите [L] — загорится зеленая лампа на приборке."),
			"voice_ru": tr("Урок один. Включите ближний свет фар клавишей L."),
			"voice_kk": "Бірінші сабақ. L пернесімен жақын жарық шамдарын қосыңыз."
		},
		{
			"title": tr("Снятие стояночного тормоза (Ручник)"),
			"key": tr("Нажмите [Space]"),
			"desc": tr("Перед началом движения отпустите ручник клавишей [Space]. Красный индикатор [P] на панели погаснет."),
			"voice_ru": tr("Отлично! Теперь снимите автомобиль с ручника клавишей Пробел."),
			"voice_kk": "Тамаша! Енді Пробел пернесімен тұрақ тежегішін босатыңыз."
		},
		{
			"title": tr("Плавный старт и контроль скорости"),
			"key": tr("Удерживайте [W]"),
			"desc": tr("Плавно нажмите газ [W] и проедьте 18 метров вперед со скоростью 15–25 км/ч, следя за спидометром."),
			"voice_ru": tr("Плавно нажмите газ и проедьте вперед около двадцати метров."),
			"voice_kk": "Газды баяу басып, алға жиырма метрдей жүріңіз."
		},
		{
			"title": tr("Плавная остановка педалью тормоза"),
			"key": tr("Нажмите [S]"),
			"desc": tr("Нажмите тормоз [S] и полностью остановите автомобиль до 0 км/ч."),
			"voice_ru": tr("Теперь плавно затормозите до полной остановки."),
			"voice_kk": "Енді толық тоқтағанша тежегішті баяу басыңыз."
		},
		{
			"title": tr("Указатели поворота (п. 8.1 ПДД РК)"),
			"key": tr("Нажмите [Q] и [E]"),
			"desc": tr("Перед любым маневром включайте поворотники! Проверьте сначала левый [Q], затем правый [E]."),
			"voice_ru": tr("Проверьте указатели поворота: включите левый Q, затем правый E."),
			"voice_kk": "Бұрылыс шамдарын тексеріңіз: сол жақ Q, сосын оң жақ E."
		},
		{
			"title": tr("Работа рулем и чувство габаритов"),
			"key": "[W] + [A] / [D]",
			"desc": tr("Двигаясь на малой скорости, поверните руль плавно влево [A], а затем вправо [D]. Поворотник выключится сам!"),
			"voice_ru": tr("На малой скорости поверните руль влево, затем вправо."),
			"voice_kk": "Аз жылдамдықпен рульді солға, содан кейін оңға бұрыңыз."
		},
		{
			"title": tr("3D-салон, вращающийся руль и Умное зеркало"),
			"key": tr("Нажмите [C] и [M]"),
			"desc": tr("Переключите камеру в 3D-салон клавишей [C] (видна приборка и руль) и смените режим зеркала клавишей [M]."),
			"voice_ru": tr("Оцените вид из салона клавишей C и переключите режим зеркала клавишей M."),
			"voice_kk": "C пернесімен салон ішінен қарап, M пернесімен айна режимін ауыстырыңыз."
		},
		{
			"title": tr("Задний ход и контроль бордюра"),
			"key": tr("[F] (передача R) + [W]"),
			"desc": tr("Включите заднюю передачу [F] (зеркало в режиме АВТО опустится на правый бордюр) и плавно сдайте назад 6 метров."),
			"voice_ru": tr("Включите заднюю передачу F и аккуратно проедьте шесть метров назад."),
			"voice_kk": "F пернесімен артқы берілісті қосып, алты метр артқа жүріңіз."
		},
		{
			"title": tr("Фиксация автомобиля на парковке"),
			"key": "[S] → [Space]",
			"desc": tr("Полностью остановитесь тормозом [S] и поставьте автомобиль на стояночный тормоз клавишей [Space]."),
			"voice_ru": tr("Остановитесь и зафиксируйте автомобиль стояночным тормозом."),
			"voice_kk": "Тоқтап, көлікті тұрақ тежегішіне қойыңыз."
		},
		{
			"title": tr("Выпускной маневр: старт с правым поворотником"),
			"key": "[R] (D) → [Space] → [E] → [W]",
			"desc": tr("Включите переднюю передачу [R], снимите ручник [Space], включите правый поворотник [E] и проедьте 12 м вперед!"),
			"voice_ru": tr("Финальный шаг! Включите переднюю передачу, снимите ручник, включите правый поворотник и начните движение."),
			"voice_kk": "Соңғы қадам! Алдыңғы берілісті қосып, ручникті босатып, оң бұрылыс шамымен алға жүріңіз."
		}
	]
	return steps[clampi(idx, 0, steps.size() - 1)]
