class_name ParallelParkingTrigger
extends Area3D

@export var exercise_id: String = "PARALLEL_PARKING"
@export var exercise_name: String = "Параллельная парковка"
@export var max_curb_distance_m: float = 0.40 # Не более 40 см до бордюра
@export var max_angle_error_deg: float = 8.0  # Параллельность кузова <= 8 градусов
@export var curb_local_x: float = 1.35        # Положение бордюра в локальных координатах зоны
@export var car_half_width: float = 0.92

var guide_frame: MeshInstance3D = null
var _player: PlayerCarController = null
var _entered_in_reverse: bool = false
var _had_right_blinker: bool = false
var _hold_timer: float = 0.0
var _completed: bool = false

# Живая телеметрия для HUD-помощника парковки
var live_curb_cm: int = 99
var live_angle_deg: float = 90.0
var live_is_aligned: bool = false

func _ready() -> void:
	add_to_group("parking_zones")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or _completed:
		return

	if guide_frame:
		guide_frame.visible = GameSettings.show_parking_guides

	if not _player or not _player.telemetry:
		_set_guide_color(Color(0.15, 0.65, 1.0, 0.35))
		return

	if _player.telemetry.right_blinker:
		_had_right_blinker = true
	if _player.current_gear == -1:
		_entered_in_reverse = true

	# Вычисляем локальное положение, расстояние правого борта до бордюра и угол параллельности
	var local_pos := to_local(_player.global_position)
	var car_fwd_local := (global_transform.basis.inverse() * _player.global_transform.basis.z).normalized()
	# Идеальная ось кармана — вдоль локального +Z или -Z
	var abs_dot := clampf(absf(car_fwd_local.dot(Vector3.FORWARD)), 0.0, 1.0)
	live_angle_deg = rad_to_deg(acos(abs_dot))

	var dist_to_curb_edge := absf(curb_local_x - local_pos.x) - car_half_width
	live_curb_cm = maxi(0, int(round(dist_to_curb_edge * 100.0)))

	var angle_ok := live_angle_deg <= max_angle_error_deg
	var curb_ok := dist_to_curb_edge >= -0.05 and dist_to_curb_edge <= max_curb_distance_m
	var length_ok := absf(local_pos.z) <= 1.35
	live_is_aligned = angle_ok and curb_ok and length_ok

	if live_is_aligned:
		_set_guide_color(Color(0.15, 0.95, 0.35, 0.55))
	else:
		_set_guide_color(Color(1.0, 0.78, 0.12, 0.45))

	# Проверка фиксации парковки (полная остановка + ручник на 1.0 сек)
	if _player.telemetry.is_stopped and _player.handbrake_engaged:
		_hold_timer += delta
		if _hold_timer >= 1.0:
			_evaluate_parking()
			_hold_timer = 0.0
	else:
		_hold_timer = 0.0

func _evaluate_parking() -> void:
	if not _had_right_blinker:
		PddManager.register_violation(
			"PARALLEL_PARKING_NO_BLINKER",
			tr("п. 8.1 ПДД РК"),
			tr("Параллельная парковка без заблаговременного включения правого поворотника"),
			TrafficViolation.Severity.MINOR
		)

	if not _entered_in_reverse:
		PddManager.register_violation(
			"PARALLEL_PARKING_NOT_REVERSE",
			tr("Регламент СпецЦОНа (Парковка)"),
			tr("Заезд на параллельную парковку должен выполняться задним ходом"),
			TrafficViolation.Severity.MODERATE
		)
		return

	if live_angle_deg > max_angle_error_deg:
		PddManager.register_violation(
			"PARALLEL_PARKING_ANGLE",
			tr("п. 12.2 ПДД РК"),
			tr("Автомобиль поставлен не параллельно бордюру (отклонение %.1f° при норме ≤ 8°)") % live_angle_deg,
			TrafficViolation.Severity.MODERATE
		)
		return

	if float(live_curb_cm) > max_curb_distance_m * 100.0:
		PddManager.register_violation(
			"PARALLEL_PARKING_CURB",
			tr("п. 12.2 / Регламент СпецЦОНа"),
			tr("Большое расстояние до бордюра (%d см при норме ≤ 40 см)") % live_curb_cm,
			TrafficViolation.Severity.MODERATE
		)
		return

	_completed = true
	_set_guide_color(Color(0.1, 1.0, 0.3, 0.75))
	ProgressManager.complete_special_exercise(exercise_id, exercise_name)

func get_live_hint_text() -> String:
	if not _player:
		return ""
	var rev_str := tr("ДА") if _entered_in_reverse else tr("НЕТ (вкл. R)")
	var blk_str := tr("ДА") if _had_right_blinker else tr("НЕТ (вкл. E)")
	var status := tr("ПОСТАВЬТЕ НА РУЧНИК [Space]!") if live_is_aligned else tr("Выровняйте авто вдоль бордюра")
	return tr("ПАРКОВКА: Бордюр %d см (≤40) | Угол %.1f° (≤8°) | R: %s | Поворотник: %s — %s") % [
		live_curb_cm, live_angle_deg, rev_str, blk_str, status
	]

func _set_guide_color(c: Color) -> void:
	if guide_frame and guide_frame.material_override is StandardMaterial3D:
		var mat := guide_frame.material_override as StandardMaterial3D
		mat.albedo_color = c
		mat.emission = Color(c.r, c.g, c.b)

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerCarController:
		_player = body
		_hold_timer = 0.0
		_entered_in_reverse = (body.current_gear == -1)
		_had_right_blinker = body.telemetry.right_blinker if body.telemetry else false

func _on_body_exited(body: Node3D) -> void:
	if body == _player:
		_player = null
		_hold_timer = 0.0
