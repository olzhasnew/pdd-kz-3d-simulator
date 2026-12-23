class_name PlayerCarController
extends VehicleBody3D

enum TransmissionType { AUTOMATIC, MANUAL }

@export var telemetry: CarTelemetry
@export var smooth_camera: SmoothFollowCamera
@export var transmission: TransmissionType = TransmissionType.AUTOMATIC
@export var max_engine_force: float = 1450.0
@export var max_brake_force: float = 92.0
@export var max_steer_angle_deg: float = 32.0
@export var steer_speed: float = 3.6

var current_gear: int = 1
var auto_display_gear: int = 1
var current_rpm: float = 820.0
var current_throttle_load: float = 0.0
var clutch_value: float = 0.0
var handbrake_engaged: bool = true
var headlights_on: bool = false
var high_beam_on: bool = false
var engine_running: bool = true

# Технические системы v8.0
var seatbelt_fastened: bool = false
var hazard_lights_on: bool = false
var wiper_mode: int = 0 # 0: Выкл, 1: Прерывистый, 2: Быстрый
var speed_limiter_kmh: int = 0 # 0: Выкл, 40 или 60 км/ч
var abs_active: bool = false
var current_tire_slip: float = 3.2
var front_obstacle_dist_m: float = 99.0
var front_headway_sec: float = 9.9
var is_tailgating_warning: bool = false
var horn_feedback_text: String = ""
var horn_feedback_timer: float = 0.0

var current_slope_deg: float = 0.0
var live_rollback_cm: int = 0
var is_on_black_ice: bool = false
var high_rpm_shift_hint: bool = false

var spawn_position: Vector3 = Vector3(-93.125, 0.65, 79.0)
var spawn_rotation_deg: Vector3 = Vector3(0.0, 180.0, 0.0)

var _front_radar_ray: RayCast3D = null
var _current_steer: float = 0.0
var _uphill_check_origin: Vector3 = Vector3.ZERO
var _tracking_rollback: bool = false
var _light_violation_reported: bool = false
var _seatbelt_violation_reported: bool = false
var _seatbelt_chime_timer: float = 0.0
var _hazard_drive_dist: float = 0.0
var _wipers_missing_timer: float = 0.0
var _tailgate_timer: float = 0.0
var _screech_cooldown: float = 0.0
var _blink_timer: float = 0.0
var _last_blink_on: bool = false
var _blinker_armed_for_cancel: bool = false
var _blinker_straight_distance: float = 0.0

# v8.1: подсказки для игрока и «мягкий старт»
var hint_text: String = ""
var hint_timer: float = 0.0
var _unbelted_dist: float = 0.0
var _no_lights_dist: float = 0.0
const GRACE_DISTANCE_M := 35.0

# v8.1.3: страховка от вылета за карту и переворота
const MAP_MIN := CityMap.MAP_MIN - Vector2(4.0, 4.0) # (x, z)
const MAP_MAX := CityMap.MAP_MAX + Vector2(4.0, 4.0)
var _safe_xform: Transform3D = Transform3D.IDENTITY
var _has_safe_xform: bool = false
var _safe_timer: float = 0.0
var _flipped_timer: float = 0.0 # сколько метров даём проехать, прежде чем засчитать забытый ремень/фары

func show_hint(text: String, seconds: float = 3.5) -> void:
	hint_text = text
	hint_timer = seconds

func _ready() -> void:
	_ensure_input_actions()
	PddManager.player_node = self
	add_to_group("player_car")
	VehicleModelFactory.apply_car_model(self, GameSettings.selected_car_model)
	_raise_chassis_collision()

	var cockpit := CockpitInteriorBuilder.new()
	cockpit.name = "CockpitInterior3D"
	add_child(cockpit)
	cockpit.setup_for_car(self)

	_setup_front_radar()

	transmission = TransmissionType.MANUAL if GameSettings.use_manual_transmission else TransmissionType.AUTOMATIC
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	PddManager.exam_started.connect(_reset_vehicle_state)
	_apply_weather_tire_friction()
	_update_headlights_visual()

func _setup_front_radar() -> void:
	_front_radar_ray = RayCast3D.new()
	_front_radar_ray.name = "FrontDistanceRadar"
	_front_radar_ray.position = Vector3(0.0, 0.72, 2.30)
	_front_radar_ray.target_position = Vector3(0.0, 0.0, 28.0) # Вперед по +Z
	_front_radar_ray.collide_with_areas = false
	_front_radar_ray.collide_with_bodies = true
	add_child(_front_radar_ray)

func set_spawn_transform(pos: Vector3, rot_deg: Vector3) -> void:
	spawn_position = pos
	spawn_rotation_deg = rot_deg
	global_position = pos
	rotation_degrees = rot_deg
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if smooth_camera:
		smooth_camera.snap_to_target()

func quick_retry_scenario() -> void:
	set_spawn_transform(spawn_position, spawn_rotation_deg)
	_reset_vehicle_state()
	PddManager.start_exam()

# v8.7.1: коробка столкновений кузова начиналась почти у земли (17 см), а бордюр — 22 см.
# Машина «садилась днищем» на бордюр: колёса висели, задний ход почти не помогал.
# Поднимаем низ коробки до уровня порогов — бордюр проходит под кузовом, колёса его переезжают.
const CHASSIS_BOTTOM_Y := 0.42

func _raise_chassis_collision() -> void:
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null or not (col.shape is BoxShape3D):
		return
	var box := (col.shape as BoxShape3D).duplicate() as BoxShape3D
	var top := col.position.y + box.size.y * 0.5
	if top - CHASSIS_BOTTOM_Y < 0.4:
		return
	box.size.y = top - CHASSIS_BOTTOM_Y
	col.shape = box
	col.position.y = (top + CHASSIS_BOTTOM_Y) * 0.5

# Наезд колесом на бордюр (кузов теперь его не касается)
var _curb_wheel_cd := 0.0

func _check_wheels_on_curb(delta: float) -> void:
	_curb_wheel_cd = maxf(0.0, _curb_wheel_cd - delta)
	if _curb_wheel_cd > 0.0 or telemetry == null or telemetry.speed_kmh < 5.0:
		return
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w := get_node_or_null(wheel_name) as VehicleWheel3D
		if w and w.is_in_contact():
			var b := w.get_contact_body()
			if b and b.is_in_group("curbs"):
				_curb_wheel_cd = 6.0
				_on_body_entered(b)
				return

func set_black_ice_state(active: bool, target_slip: float) -> void:
	is_on_black_ice = active
	current_tire_slip = target_slip
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w := get_node_or_null(wheel_name) as VehicleWheel3D
		if w:
			w.wheel_friction_slip = target_slip

func _apply_weather_tire_friction() -> void:
	var slip := GameSettings.get_road_friction_slip()
	current_tire_slip = slip
	for wheel_name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var w := get_node_or_null(wheel_name) as VehicleWheel3D
		if w:
			w.wheel_friction_slip = slip

func _reset_vehicle_state() -> void:
	current_gear = 1
	auto_display_gear = 1
	current_rpm = 820.0
	current_throttle_load = 0.0
	handbrake_engaged = true
	headlights_on = false
	high_beam_on = false
	seatbelt_fastened = false
	hazard_lights_on = false
	wiper_mode = 0
	speed_limiter_kmh = 0
	abs_active = false
	engine_running = true
	_light_violation_reported = false
	_seatbelt_violation_reported = false
	_unbelted_dist = 0.0
	_no_lights_dist = 0.0
	_tracking_rollback = false
	_blinker_armed_for_cancel = false
	_blinker_straight_distance = 0.0
	_hazard_drive_dist = 0.0
	_wipers_missing_timer = 0.0
	_tailgate_timer = 0.0
	live_rollback_cm = 0
	_update_headlights_visual()
	if telemetry:
		telemetry.left_blinker = false
		telemetry.right_blinker = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_menu"):
		DisplayServer.tts_stop()
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
		return

	if event.is_action_pressed("toggle_diagnostics"):
		GameSettings.show_diagnostics = not GameSettings.show_diagnostics
		return

	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return

	if event.is_action_pressed("quick_retry"):
		quick_retry_scenario()
	elif event.is_action_pressed("toggle_voice"):
		GameSettings.tts_enabled = not GameSettings.tts_enabled
		if not GameSettings.tts_enabled:
			DisplayServer.tts_stop()
		GameSettings.save_settings()
		show_hint(tr("Голос инструктора: %s [N]") % (tr("ВКЛ") if GameSettings.tts_enabled else tr("ВЫКЛ")), 2.0)
	elif event.is_action_pressed("toggle_seatbelt"):
		toggle_seatbelt()
	elif event.is_action_pressed("toggle_hazard"):
		toggle_hazard_lights()
	elif event.is_action_pressed("horn"):
		honk_horn()
	elif event.is_action_pressed("toggle_wipers"):
		cycle_wipers()
	elif event.is_action_pressed("toggle_limiter"):
		cycle_speed_limiter()
	elif event.is_action_pressed("blinker_left"):
		toggle_left_blinker()
	elif event.is_action_pressed("blinker_right"):
		toggle_right_blinker()
	elif event.is_action_pressed("handbrake"):
		toggle_handbrake()
	elif event.is_action_pressed("toggle_lights"):
		toggle_headlights()
	elif event.is_action_pressed("toggle_high_beam"):
		toggle_high_beam()
	elif event.is_action_pressed("toggle_mirror"):
		cycle_mirror_mode()
	elif event.is_action_pressed("gear_up"):
		shift_gear_up()
	elif event.is_action_pressed("gear_down"):
		shift_gear_down()
	elif event.is_action_pressed("toggle_transmission"):
		transmission = TransmissionType.MANUAL if transmission == TransmissionType.AUTOMATIC else TransmissionType.AUTOMATIC
		current_gear = 1
		if AudioVoiceManager: AudioVoiceManager.play_gear_shift_click()
	elif event.is_action_pressed("toggle_camera"):
		switch_camera()

func toggle_seatbelt() -> void:
	seatbelt_fastened = not seatbelt_fastened
	if AudioVoiceManager:
		AudioVoiceManager.play_gear_shift_click()

func toggle_hazard_lights() -> void:
	hazard_lights_on = not hazard_lights_on
	if hazard_lights_on and telemetry:
		telemetry.left_blinker = false
		telemetry.right_blinker = false
	_hazard_drive_dist = 0.0

func cycle_wipers() -> void:
	wiper_mode = (wiper_mode + 1) % 3
	_wipers_missing_timer = 0.0

func cycle_speed_limiter() -> void:
	match speed_limiter_kmh:
		0: speed_limiter_kmh = 40
		40: speed_limiter_kmh = 60
		_: speed_limiter_kmh = 0

func get_wiper_mode_name() -> String:
	match wiper_mode:
		1: return tr("Прерывист.")
		2: return tr("Быстро")
		_: return tr("ВЫКЛ")

func honk_horn() -> void:
	if AudioVoiceManager:
		AudioVoiceManager.play_car_horn()

	# Проверка Раздела 19, п. 19.10 ПДД РК: в населенном пункте звуковой сигнал разрешен ТОЛЬКО для предотвращения ДТП!
	var fwd := global_transform.basis.z.normalized()
	var danger_ahead := false
	for grp in ["traffic", "pedestrians"]:
		for node in get_tree().get_nodes_in_group(grp):
			if not (node is Node3D) or node == self:
				continue
			var n3 := node as Node3D
			var diff := n3.global_position - global_position
			var dist := diff.length()
			if dist > 0.5 and dist < 24.0 and fwd.dot(diff.normalized()) > 0.72:
				danger_ahead = true
				break
		if danger_ahead:
			break

	if danger_ahead:
		horn_feedback_text = tr("📢 Звуковой сигнал подан для предотвращения ДТП (Раздел 19, п. 19.10 ПДД РК — разрешено)")
		horn_feedback_timer = 3.0
	else:
		PddManager.register_violation(
			"ILLEGAL_HORN_IN_CITY",
			tr("Раздел 19, п. 19.10 ПДД РК"),
			tr("Подача звукового сигнала в населенном пункте без угрозы ДТП запрещена"),
			TrafficViolation.Severity.MINOR,
			5.0
		)

func cycle_mirror_mode() -> void:
	GameSettings.mirror_mode = ((int(GameSettings.mirror_mode) + 1) % 5) as GameSettings.MirrorMode

func toggle_left_blinker() -> void:
	hazard_lights_on = false
	telemetry.left_blinker = not telemetry.left_blinker
	if telemetry.left_blinker:
		telemetry.right_blinker = false
	_blinker_armed_for_cancel = false
	_blinker_straight_distance = 0.0

func toggle_right_blinker() -> void:
	hazard_lights_on = false
	telemetry.right_blinker = not telemetry.right_blinker
	if telemetry.right_blinker:
		telemetry.left_blinker = false
	_blinker_armed_for_cancel = false
	_blinker_straight_distance = 0.0

func toggle_handbrake() -> void:
	handbrake_engaged = not handbrake_engaged
	show_hint(tr("Ручник ПОДНЯТ [Space]") if handbrake_engaged else tr("Ручник опущен — можно ехать [W]"), 2.0)

func toggle_headlights() -> void:
	headlights_on = not headlights_on
	if not headlights_on:
		high_beam_on = false
	_update_headlights_visual()

func toggle_high_beam() -> void:
	high_beam_on = not high_beam_on
	if high_beam_on:
		headlights_on = true
	_update_headlights_visual()

func shift_gear_up() -> void:
	var prev := current_gear
	if transmission == TransmissionType.AUTOMATIC:
		current_gear = 1
	else:
		current_gear = clampi(current_gear + 1, -1, 5)
	engine_running = true
	if current_gear != prev and AudioVoiceManager:
		AudioVoiceManager.play_gear_shift_click()
	if current_gear != prev:
		show_hint(tr("Передача: %s") % _gear_hint_name(), 1.6)

func _gear_hint_name() -> String:
	if current_gear == -1:
		if transmission == TransmissionType.AUTOMATIC and _pedal_reverse:
			return tr("R (задний ход) — держите [↓]/[S], вперёд — [↑]/[W]")
		return tr("R (задний ход) — газ [W] везёт назад, вперёд — [R]")
	if current_gear == 0:
		return tr("N (нейтраль)")
	if transmission == TransmissionType.AUTOMATIC:
		return tr("D (вперёд)")
	return str(current_gear)

func shift_gear_down() -> void:
	var prev := current_gear
	if transmission == TransmissionType.AUTOMATIC:
		current_gear = -1
	else:
		current_gear = clampi(current_gear - 1, -1, 5)
	engine_running = true
	if current_gear != prev and AudioVoiceManager:
		AudioVoiceManager.play_gear_shift_click()
	if current_gear != prev:
		show_hint(tr("Передача: %s") % _gear_hint_name(), 2.2)

func switch_camera() -> void:
	if smooth_camera:
		smooth_camera.cycle_mode()

func _physics_process(delta: float) -> void:
	if horn_feedback_timer > 0.0:
		horn_feedback_timer -= delta
		if horn_feedback_timer <= 0.0:
			horn_feedback_text = ""

	if _screech_cooldown > 0.0:
		_screech_cooldown -= delta

	if hint_timer > 0.0:
		hint_timer -= delta
		if hint_timer <= 0.0:
			hint_text = ""

	if not PddManager.is_in_replay:
		_check_out_of_bounds(delta)
		_check_wheels_on_curb(delta)

	if PddManager.is_paused_for_quiz or PddManager.is_in_replay or not PddManager.is_exam_active:
		engine_force = 0.0
		brake = max_brake_force
		abs_active = false
		current_throttle_load = 0.0
		current_rpm = move_toward(current_rpm, 800.0 if engine_running else 0.0, 2200.0 * delta)
		return

	_update_blinker_visuals(delta)

	var throttle_input := maxf(Input.get_action_strength("throttle"), GameSettings.touch_throttle)
	var brake_input := maxf(Input.get_action_strength("brake"), GameSettings.touch_brake)
	clutch_value = maxf(Input.get_action_strength("clutch"), GameSettings.touch_clutch)
	var pedals := _auto_reverse_pedals(throttle_input, brake_input)
	throttle_input = pedals.x
	brake_input = pedals.y
	current_throttle_load = throttle_input

	# Электронный стояночный тормоз (как в современных авто): нажали газ на передаче — ручник снимается сам.
	# Раньше машина просто стояла на месте, и игрок не понимал почему.
	if handbrake_engaged and throttle_input > 0.15 and current_gear != 0 and engine_running and brake_input < 0.1:
		handbrake_engaged = false
		show_hint(tr("Ручник снят автоматически. Поставить/снять вручную — [Space]"), 3.0)

	# Заглохший двигатель (МКПП): выжмите сцепление [Shift] и дайте газ — мотор заведётся снова
	if not engine_running and throttle_input > 0.15:
		if transmission == TransmissionType.AUTOMATIC or clutch_value > 0.6 or current_gear == 0:
			engine_running = true
			show_hint(tr("Двигатель снова заведён"), 2.0)
		elif hint_timer <= 0.0:
			show_hint(tr("Двигатель заглох! Выжмите сцепление [Shift] и нажмите газ [W] (или [F] — понизить передачу)"), 3.0)

	# Электронный ограничитель скорости [U] (40 или 60 км/ч)
	var eff_throttle := throttle_input
	if speed_limiter_kmh > 0 and telemetry and current_gear > 0:
		var margin := float(speed_limiter_kmh) - telemetry.speed_kmh
		if margin <= 0.0:
			eff_throttle = 0.0
		elif margin < 3.0:
			eff_throttle *= clampf(margin / 3.0, 0.0, 1.0)

	var axis_steer := Input.get_axis("steer_right", "steer_left")
	if absf(GameSettings.touch_steer) > 0.01:
		axis_steer = -GameSettings.touch_steer

	# Работа ABS / ESP при резком торможении на мокром или обледенелом покрытии
	abs_active = false
	var applied_brake := brake_input * max_brake_force
	var steer_authority := 1.0
	var spd := telemetry.speed_kmh if telemetry else 0.0
	var low_grip := is_on_black_ice or (GameSettings.weather_mode != GameSettings.WeatherMode.CLEAR)

	if not handbrake_engaged and brake_input > 0.72 and spd > 18.0:
		if low_grip or brake_input > 0.92:
			if GameSettings.abs_enabled:
				abs_active = true
				# Импульсная модуляция ABS (12 Гц): сохраняет рулевое управление и не дает колесам заблокироваться
				var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.075)
				applied_brake *= pulse
			else:
				# Без ABS при юзе теряется управляемость и слышен визг шин!
				steer_authority = 0.28 if low_grip else 0.55
				if _screech_cooldown <= 0.0 and AudioVoiceManager:
					_screech_cooldown = 0.26
					AudioVoiceManager.play_tire_screech()

	# Руль зависит от скорости: на парковке — полный угол, на 80+ км/ч — около трети, чтобы машину не «бросало»
	# v8.1.3: как у настоящей машины — на скорости поворот руля даёт гораздо меньший угол колёс
	var speed_steer_factor := 1.0 / (1.0 + pow(spd / 24.0, 2.0))
	var target_steer := deg_to_rad(max_steer_angle_deg) * axis_steer * steer_authority * speed_steer_factor
	var eff_steer_speed := steer_speed * clampf(GameSettings.steer_sensitivity, 0.5, 1.8)
	if absf(axis_steer) < 0.05:
		eff_steer_speed *= 1.7 # руль быстрее возвращается в центр, когда клавиши отпущены
	_current_steer = move_toward(_current_steer, target_steer, eff_steer_speed * delta)
	steering = _current_steer

	_process_blinker_auto_cancel(delta)
	_check_lighting_rules()
	_check_safety_systems(delta)
	_check_front_safe_distance(delta)

	if handbrake_engaged:
		engine_force = 0.0
		brake = max_brake_force
	else:
		brake = applied_brake
		engine_force = _calculate_drive_force(eff_throttle)

	# v8.1.4: машина на тормозе/ручнике стоит намертво, без «ползания» и дрожания
	if (handbrake_engaged or brake_input > 0.3) and eff_throttle < 0.05 and spd < 1.5:
		# держим машину тормозами (без вмешательства в скорость — иначе подвеска раскачивается)
		engine_force = 0.0
		brake = maxf(brake, 40.0)

	_update_engine_rpm(delta, eff_throttle)
	_check_hill_rollback()
	_apply_stability(delta)

# v8.1.3: стабилизатор поперечной устойчивости и прижим — машина не раскачивается и не «плавает»
func _apply_stability(_delta: float) -> void:
	var b := global_transform.basis
	var fwd := b.z.normalized()
	var roll_rate := angular_velocity.dot(fwd)
	var roll := asin(clampf(b.x.y, -1.0, 1.0)) # наклон поперечной оси
	apply_torque(fwd * (roll * mass * 9.0 - roll_rate * mass * 1.6))
	var pitch_axis := b.x.normalized()
	var pitch_rate := angular_velocity.dot(pitch_axis)
	apply_torque(-pitch_axis * pitch_rate * mass * 0.8)
	# Лёгкий прижим, растущий со скоростью
	var v := linear_velocity.length()
	apply_central_force(-b.y * mass * 0.004 * v * v)

# v8.7.2: задний ход на АКПП «как в игре»: остановились → отпустили и снова нажали «тормоз/вниз» —
# включается R и та же клавиша везёт назад; «газ/вверх» на R тормозит, а после остановки включает D.
# Тормоз, зажатый с ходу до полной остановки, остаётся тормозом — у светофора машина назад не покатится.
var _prev_down_pressed := false
var _pedal_reverse := false # R включён педалью «вниз» (а не клавишей [F]) — педали меняются местами
# Есть ли препятствие вплотную спереди/сзади (стена здания, машина, столб) — три луча на высоте бампера
func _front_blocked() -> bool:
	return _probe_bumper(1.0)

func _rear_blocked() -> bool:
	return _probe_bumper(-1.0)

func _probe_bumper(dir_sign: float) -> bool:
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	var half_len := 2.2
	var half_w := 0.8
	if col and col.shape is BoxShape3D:
		half_len = (col.shape as BoxShape3D).size.z * 0.5
		half_w = (col.shape as BoxShape3D).size.x * 0.5 - 0.1
	var space := get_world_3d().direct_space_state
	for x in [-half_w, 0.0, half_w]:
		var from := to_global(Vector3(x, 0.65, dir_sign * (half_len - 0.3)))
		var to := to_global(Vector3(x, 0.65, dir_sign * (half_len + 0.55)))
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.6:
			return true # вертикальная поверхность, а не дорога/склон
	return false

func _auto_reverse_pedals(up: float, down: float) -> Vector2:
	var down_pressed := down > 0.3
	var down_edge := down_pressed and not _prev_down_pressed
	_prev_down_pressed = down_pressed
	if current_gear != -1:
		_pedal_reverse = false
	if transmission != TransmissionType.AUTOMATIC or not engine_running or current_gear == 0:
		return Vector2(up, down)
	if current_gear == -1 and not _pedal_reverse:
		return Vector2(up, down) # R по клавише [F]: газ [W] везёт назад, как раньше
	var standing := telemetry != null and telemetry.speed_kmh < 1.5
	if current_gear > 0:
		# v8.10.1: упёрлись в здание/машину — [↓] сразу везёт назад, без отпускания и повторного нажатия.
		# Прижатая к стене машина ещё «дрожит» (1–3 км/ч), поэтому раньше R не включалась вовсе.
		var against_wall := down_pressed and up < 0.1 and telemetry != null and telemetry.speed_kmh < 4.0 and _front_blocked()
		if (standing and down_edge and up < 0.1) or against_wall:
			current_gear = -1
			auto_display_gear = -1
			_pedal_reverse = true
			if AudioVoiceManager:
				AudioVoiceManager.play_gear_shift_click()
			show_hint(tr("Передача R — задний ход: держите [↓]/[S]. Вперёд — [↑]/[W]"), 2.5)
		else:
			return Vector2(up, down)
	elif (standing or (telemetry != null and telemetry.speed_kmh < 4.0 and _rear_blocked())) and up > 0.3 and down < 0.1:
		current_gear = 1
		auto_display_gear = 1
		if AudioVoiceManager:
			AudioVoiceManager.play_gear_shift_click()
		show_hint(tr("Передача D — вперёд"), 1.6)
		return Vector2(up, down)
	# На R педали меняются местами: «вниз» — газ назад, «вверх» — тормоз
	return Vector2(down, up)

# Управление пальцем: «вперёд» всегда везёт вперёд, даже если R включили кнопкой R/D
func use_direction_pedals() -> void:
	if transmission == TransmissionType.AUTOMATIC and current_gear == -1:
		_pedal_reverse = true

func _check_out_of_bounds(delta: float) -> void:
	var pos := global_position
	var upright := global_transform.basis.y.y
	# Запоминаем последнее «хорошее» положение: на дороге, колёсами вниз, в пределах карты
	_safe_timer += delta
	if _safe_timer >= 0.5:
		_safe_timer = 0.0
		var on_road := telemetry != null and is_instance_valid(telemetry.current_lane)
		if on_road and upright > 0.9 and pos.y > -1.0 and _inside_map(pos):
			_safe_xform = global_transform
			_has_safe_xform = true

	var lost := pos.y < -3.0 or not _inside_map(pos)
	if upright < 0.35:
		_flipped_timer += delta
	else:
		_flipped_timer = 0.0
	if lost or _flipped_timer > 2.0:
		_flipped_timer = 0.0
		_recover_to_road(tr("Машина за пределами карты — возвращаем на дорогу") if lost else tr("Машина перевернулась — ставим обратно на колёса"))

func _inside_map(pos: Vector3) -> bool:
	return pos.x > MAP_MIN.x and pos.x < MAP_MAX.x and pos.z > MAP_MIN.y and pos.z < MAP_MAX.y

func _recover_to_road(reason: String) -> void:
	var xf := _safe_xform if _has_safe_xform else Transform3D(Basis.from_euler(spawn_rotation_deg * PI / 180.0), spawn_position)
	# Только поворот вокруг вертикали, без крена
	var fwd := xf.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3.FORWARD
	var yaw := atan2(fwd.x, fwd.z)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), xf.origin + Vector3.UP * 0.6)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_current_steer = 0.0
	if smooth_camera:
		smooth_camera.snap_to_target()
	show_hint(reason, 3.0)

func _check_safety_systems(delta: float) -> void:
	if not telemetry:
		return

	# 1. Контроль ремня безопасности (Раздел 2, п. 2.1.2 ПДД РК)
	if not seatbelt_fastened and telemetry.speed_kmh > 3.0:
		_unbelted_dist += (telemetry.speed_kmh / 3.6) * delta
	else:
		_unbelted_dist = 0.0
	if not seatbelt_fastened and telemetry.speed_kmh > 3.0 and _unbelted_dist < GRACE_DISTANCE_M:
		if hint_timer <= 0.0:
			show_hint(tr("Пристегните ремень — нажмите [B]"), 1.5)
	if not seatbelt_fastened and telemetry.speed_kmh > 8.5 and _unbelted_dist >= GRACE_DISTANCE_M:
		if not _seatbelt_violation_reported:
			_seatbelt_violation_reported = true
			PddManager.register_violation(
				"NO_SEATBELT",
				tr("Раздел 2, п. 2.1.2 ПДД РК"),
				tr("Движение с непристегнутым ремнем безопасности — пристегнитесь клавишей [B]"),
				TrafficViolation.Severity.MINOR
			)
		_seatbelt_chime_timer += delta
		if _seatbelt_chime_timer >= 2.2:
			_seatbelt_chime_timer = 0.0
			if AudioVoiceManager:
				AudioVoiceManager.play_seatbelt_chime()
	else:
		_seatbelt_chime_timer = 0.0

	# 1b. Предупреждение о скорости ДО штрафа (штраф — при превышении на 10+ км/ч)
	if is_instance_valid(telemetry.current_lane) and telemetry.speed_kmh > telemetry.current_lane.speed_limit_kmh + 2.0:
		show_hint(tr("⚠ Скорость %d км/ч — лимит %d! Отпустите газ [W]") % [int(telemetry.speed_kmh), int(telemetry.current_lane.speed_limit_kmh)], 0.6)

	# 2. Контроль стеклоочистителей в дождь / снегопад [X]
	if GameSettings.weather_mode != GameSettings.WeatherMode.CLEAR and wiper_mode == 0 and telemetry.speed_kmh > 16.0:
		_wipers_missing_timer += delta
		if _wipers_missing_timer >= 6.5:
			_wipers_missing_timer = 0.0
			PddManager.register_violation(
				"NO_WIPERS_IN_RAIN",
				tr("ПДД РК (Стеклоочистители)"),
				tr("Движение в дождь / снегопад без включенных стеклоочистителей — включите [X]"),
				TrafficViolation.Severity.MINOR,
				12.0
			)
	else:
		_wipers_missing_timer = 0.0

	# 3. Контроль неправомерного движения с включенной аварийной сигнализацией (Раздел 7, п. 7.1 ПДД РК)
	if hazard_lights_on and telemetry.speed_kmh > 15.0:
		_hazard_drive_dist += (telemetry.speed_kmh / 3.6) * delta
		if _hazard_drive_dist > 140.0:
			_hazard_drive_dist = 0.0
			PddManager.register_violation(
				"MISUSE_HAZARD_LIGHTS",
				tr("Раздел 7, п. 7.1 ПДД РК"),
				tr("Длительное движение с включенной аварийной сигнализацией без неисправности ТС"),
				TrafficViolation.Severity.MINOR,
				12.0
			)
	else:
		_hazard_drive_dist = 0.0

func _check_front_safe_distance(delta: float) -> void:
	front_obstacle_dist_m = 99.0
	front_headway_sec = 9.9
	is_tailgating_warning = false

	if not _front_radar_ray or not telemetry or current_gear <= 0:
		_tailgate_timer = 0.0
		return

	if _front_radar_ray.is_colliding():
		var col := _front_radar_ray.get_collider()
		if col is Node and col.is_in_group("traffic"):
			var dist := _front_radar_ray.global_position.distance_to(_front_radar_ray.get_collision_point())
			front_obstacle_dist_m = dist
			var speed_ms := maxf(0.1, telemetry.speed_kmh / 3.6)
			front_headway_sec = dist / speed_ms

			# Если скорость > 25 км/ч и интервал < 0.95 сек («висение на бампере») -> предупреждение и штраф п. 9.10 ПДД РК!
			if telemetry.speed_kmh > 25.0 and front_headway_sec < 0.95:
				is_tailgating_warning = true
				_tailgate_timer += delta
				if _tailgate_timer >= 2.6:
					_tailgate_timer = 0.0
					PddManager.register_violation(
						"UNSAFE_FOLLOWING_DISTANCE",
						tr("Раздел 9, п. 9.10 ПДД РК"),
						tr("Несоблюдение безопасной дистанции до впереди идущего ТС (%.1f м / %.1f сек)") % [dist, front_headway_sec],
						TrafficViolation.Severity.MINOR,
						8.0
					)
				return

	_tailgate_timer = maxf(0.0, _tailgate_timer - delta * 2.0)

func _update_engine_rpm(delta: float, throttle: float) -> void:
	if not engine_running:
		current_rpm = move_toward(current_rpm, 0.0, 3000.0 * delta)
		high_rpm_shift_hint = false
		return

	var spd_kmh := telemetry.speed_kmh if telemetry else 0.0
	var target_rpm := 820.0

	if transmission == TransmissionType.AUTOMATIC:
		var new_auto_gear := 1
		if current_gear == -1:
			new_auto_gear = -1
		elif spd_kmh > 64.0:
			new_auto_gear = 5
		elif spd_kmh > 46.0:
			new_auto_gear = 4
		elif spd_kmh > 30.0:
			new_auto_gear = 3
		elif spd_kmh > 15.0:
			new_auto_gear = 2

		if new_auto_gear != auto_display_gear and new_auto_gear > 0 and auto_display_gear > 0:
			auto_display_gear = new_auto_gear
			if AudioVoiceManager:
				AudioVoiceManager.play_gear_shift_click()
		else:
			auto_display_gear = new_auto_gear

		var auto_factors := {-1: 115.0, 1: 135.0, 2: 92.0, 3: 66.0, 4: 50.0, 5: 39.0}
		if handbrake_engaged or current_gear == 0:
			target_rpm = 820.0 + throttle * 2600.0
		else:
			target_rpm = maxf(840.0, spd_kmh * auto_factors.get(auto_display_gear, 60.0) + throttle * 780.0)
		high_rpm_shift_hint = false
	else:
		var manual_factors := {-1: 120.0, 1: 145.0, 2: 96.0, 3: 68.0, 4: 52.0, 5: 40.0}
		if current_gear == 0 or clutch_value > 0.72:
			target_rpm = 820.0 + throttle * 4600.0
		else:
			var wheel_rpm: float = spd_kmh * manual_factors.get(current_gear, 65.0)
			target_rpm = lerpf(maxf(820.0, wheel_rpm + throttle * 450.0), 820.0 + throttle * 4400.0, clutch_value)
		high_rpm_shift_hint = (current_gear >= 1 and current_gear < 5 and current_rpm > 4750.0)

	target_rpm = clampf(target_rpm, 760.0, 6600.0)
	var rpm_rate := 4200.0 if target_rpm > current_rpm else 2600.0
	current_rpm = move_toward(current_rpm, target_rpm, rpm_rate * delta)

func _process_blinker_auto_cancel(delta: float) -> void:
	if not telemetry or hazard_lights_on or (not telemetry.left_blinker and not telemetry.right_blinker):
		_blinker_armed_for_cancel = false
		_blinker_straight_distance = 0.0
		return

	var steer_deg := rad_to_deg(_current_steer)
	if GameSettings.auto_cancel_blinkers:
		# угол колёс на скорости теперь меньше, поэтому порог тоже ниже
		if telemetry.left_blinker and steer_deg > 6.0:
			_blinker_armed_for_cancel = true
		elif telemetry.right_blinker and steer_deg < -6.0:
			_blinker_armed_for_cancel = true

		if _blinker_armed_for_cancel and absf(steer_deg) < 2.0:
			telemetry.left_blinker = false
			telemetry.right_blinker = false
			_blinker_armed_for_cancel = false
			_blinker_straight_distance = 0.0
			if AudioVoiceManager:
				AudioVoiceManager.play_blinker_click(false)
			return

	if absf(steer_deg) < 4.0 and telemetry.speed_kmh > 10.0:
		_blinker_straight_distance += (telemetry.speed_kmh / 3.6) * delta
		if not GameSettings.auto_cancel_blinkers and _blinker_straight_distance > 130.0:
			_blinker_straight_distance = 0.0
			PddManager.register_violation(
				"FORGOT_BLINKER_OFF",
				tr("п. 8.2 ПДД РК"),
				tr("Указатель поворота не выключен после завершения маневра"),
				TrafficViolation.Severity.MINOR,
				10.0
			)
	else:
		_blinker_straight_distance = 0.0

func _check_lighting_rules() -> void:
	if not telemetry:
		return

	if not headlights_on and telemetry.speed_kmh > 3.0:
		_no_lights_dist += (telemetry.speed_kmh / 3.6) * get_physics_process_delta_time()
		if _no_lights_dist < GRACE_DISTANCE_M and hint_timer <= 0.0 and seatbelt_fastened:
			show_hint(tr("Включите ближний свет — нажмите [L]"), 1.5)
	elif headlights_on:
		_no_lights_dist = 0.0

	if telemetry.speed_kmh > 5.5 and not headlights_on and not _light_violation_reported and _no_lights_dist >= GRACE_DISTANCE_M:
		_light_violation_reported = true
		if GameSettings.is_dark_time():
			PddManager.register_violation(
				"NO_HEADLIGHTS_NIGHT",
				tr("п. 19.1 ПДД РК"),
				tr("Движение в темное время суток / сумерках без включенного ближнего света фар"),
				TrafficViolation.Severity.MODERATE
			)
		else:
			PddManager.register_violation(
				"NO_HEADLIGHTS",
				tr("п. 19.5 ПДД РК"),
				tr("Движение без включенного ближнего света фар или ДХО"),
				TrafficViolation.Severity.MINOR
			)

	if high_beam_on and telemetry.speed_kmh > 8.0:
		var fwd := global_transform.basis.z.normalized()
		for node in get_tree().get_nodes_in_group("traffic"):
			var t_car := node as Node3D
			if not t_car:
				continue
			var to_other := t_car.global_position - global_position
			var dist := to_other.length()
			if dist < 145.0 and fwd.dot(to_other.normalized()) > 0.72:
				PddManager.register_violation(
					"HIGH_BEAM_DAZZLE",
					tr("п. 19.2 ПДД РК"),
					tr("Ослепление встречного/попутного ТС дальним светом фар на дистанции менее 150 м"),
					TrafficViolation.Severity.MODERATE,
					6.0
				)
				break

func _calculate_drive_force(throttle: float) -> float:
	if not engine_running or current_gear == 0:
		return 0.0

	if transmission == TransmissionType.AUTOMATIC:
		var creep := 0.14 if brake < 1.0 and telemetry.speed_kmh < 7.0 else 0.0
		var power := maxf(throttle, creep)
		# Задний ход ограничен ~12 км/ч, как у реальной АКПП на учебной машине
		if current_gear < 0 and telemetry.speed_kmh > 12.0:
			power = 0.0
		return power * max_engine_force * (1.0 if current_gear > 0 else -0.65)

	var clutch_coupling := clampf(1.0 - clutch_value, 0.0, 1.0)
	if current_gear >= 3 and telemetry.speed_kmh < 5.0 and throttle > 0.35 and clutch_coupling > 0.6:
		engine_running = false
		PddManager.register_violation(
			"ENGINE_STALL",
			tr("Регламент СпецЦОНа"),
			tr("Допущена остановка двигателя (заглох при трогании с повышенной передачи)"),
			TrafficViolation.Severity.MINOR
		)
		return 0.0

	var gear_ratios := {-1: -0.7, 1: 1.0, 2: 0.78, 3: 0.58, 4: 0.42, 5: 0.32}
	return throttle * max_engine_force * gear_ratios.get(current_gear, 0.0) * clutch_coupling

func _check_hill_rollback() -> void:
	var forward_dir := global_transform.basis.z.normalized()
	current_slope_deg = rad_to_deg(asin(clampf(forward_dir.y, -1.0, 1.0)))

	if current_slope_deg > 3.2 and current_gear > 0 and not handbrake_engaged:
		if not _tracking_rollback:
			_tracking_rollback = true
			_uphill_check_origin = global_position
			live_rollback_cm = 0
		else:
			var displacement := global_position - _uphill_check_origin
			var fwd_delta := displacement.dot(forward_dir)
			if fwd_delta > 0.0:
				_uphill_check_origin = global_position
				live_rollback_cm = 0
			else:
				live_rollback_cm = int(round(absf(fwd_delta) * 100.0))
				if fwd_delta < -0.32:
					_uphill_check_origin = global_position
					live_rollback_cm = 0
					PddManager.register_violation(
						"HILL_ROLLBACK",
						tr("Регламент СпецЦОНа (Подъем)"),
						tr("Откат назад более чем на 30 см при трогании на подъеме"),
						TrafficViolation.Severity.MODERATE
					)
	else:
		_tracking_rollback = false
		live_rollback_cm = 0

func _on_body_entered(body: Node) -> void:
	# v8.5: касание бордюра — не ДТП. Раньше любое касание = «Столкновение» (100 баллов),
	# экзамен заканчивался и машина замирала, будто застряла.
	if body.is_in_group("curbs"):
		if telemetry and telemetry.speed_kmh > 5.0:
			PddManager.register_violation(
				"CURB_HIT",
				tr("п. 10.1 ПДД РК"),
				tr("Наезд на бордюр — держите безопасный боковой интервал"),
				TrafficViolation.Severity.MINOR,
				6.0
			)
			show_hint(tr("Наезд на бордюр — держитесь дальше от края дороги"), 3.0)
		return
	if body.is_in_group("traffic") or body.is_in_group("obstacles"):
		PddManager.register_violation(
			"COLLISION",
			tr("ДТП / Наезд на препятствие"),
			tr("Столкновение с другим ТС или элементом дорожной инфраструктуры"),
			TrafficViolation.Severity.CRITICAL
		)

func _update_headlights_visual() -> void:
	for s_name in ["HeadlightLeft", "HeadlightRight"]:
		var spot := get_node_or_null(s_name) as SpotLight3D
		if spot:
			spot.visible = headlights_on
			if high_beam_on:
				spot.light_energy = 8.5
				spot.spot_range = 78.0
				spot.spot_angle = 40.0
			else:
				spot.light_energy = 4.6
				spot.spot_range = 40.0
				spot.spot_angle = 32.0

func _update_blinker_visuals(delta: float) -> void:
	var left_mesh := get_node_or_null("BlinkerLeftMesh") as MeshInstance3D
	var right_mesh := get_node_or_null("BlinkerRightMesh") as MeshInstance3D

	var any_active := hazard_lights_on or (telemetry != null and (telemetry.left_blinker or telemetry.right_blinker))
	if not any_active:
		_last_blink_on = false
		if left_mesh: left_mesh.visible = false
		if right_mesh: right_mesh.visible = false
		return

	_blink_timer += delta
	var blink_on := fmod(_blink_timer, 0.7) < 0.35
	if blink_on != _last_blink_on:
		_last_blink_on = blink_on
		if AudioVoiceManager:
			AudioVoiceManager.play_blinker_click(blink_on)

	if left_mesh:
		left_mesh.visible = (hazard_lights_on or (telemetry != null and telemetry.left_blinker)) and blink_on
	if right_mesh:
		right_mesh.visible = (hazard_lights_on or (telemetry != null and telemetry.right_blinker)) and blink_on

func _ensure_input_actions() -> void:
	var bindings := {
		"throttle": [KEY_W, KEY_UP],
		"brake": [KEY_S, KEY_DOWN],
		"clutch": [KEY_SHIFT],
		"steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT],
		"handbrake": [KEY_SPACE],
		"blinker_left": [KEY_Q],
		"blinker_right": [KEY_E],
		"toggle_lights": [KEY_L],
		"toggle_high_beam": [KEY_K],
		"toggle_mirror": [KEY_M],
		"toggle_seatbelt": [KEY_B],
		"toggle_hazard": [KEY_Z],
		"horn": [KEY_H],
		"toggle_wipers": [KEY_X],
		"toggle_limiter": [KEY_U],
		"toggle_diagnostics": [KEY_F3],
		"toggle_help": [KEY_F1],
		"toggle_voice": [KEY_N],
		"gear_up": [KEY_R],
		"gear_down": [KEY_F],
		"toggle_camera": [KEY_C],
		"toggle_transmission": [KEY_T],
		"quick_retry": [KEY_BACKSPACE],
		"open_replay": [KEY_V],
		"open_menu": [KEY_ESCAPE]
	}
	for action in bindings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			for key_code in bindings[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = key_code
				InputMap.action_add_event(action, ev)
