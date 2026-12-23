class_name CarTelemetry
extends Node

signal lane_changed(old_lane: LanePath, new_lane: LanePath)

@export var car_body: PhysicsBody3D

var current_lane: LanePath = null
var speed_kmh: float = 0.0
var left_blinker: bool = false
var right_blinker: bool = false
var is_stopped: bool = true

var _speed_violation_cooldown: float = 0.0
var _against_time: float = 0.0
var _against_reported: bool = false

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or not car_body:
		return

	speed_kmh = car_body.linear_velocity.length() * 3.6
	# v8.1.4: подвеска даёт микродрожание ~0.5–1 км/ч, из-за этого «остановка» раньше не засчитывалась
	is_stopped = speed_kmh < 1.5

	if _speed_violation_cooldown > 0.0:
		_speed_violation_cooldown -= delta

	_check_speed_limit()
	_check_wrong_way(delta)

# v8.11: улицы двусторонние, поэтому «встречка» — это не тип полосы, а езда против её направления
func is_against_traffic() -> bool:
	if current_lane == null or not is_instance_valid(current_lane) or not car_body:
		return false
	if current_lane.lane_type == LanePath.LaneType.ONCOMING:
		return true
	return car_body.global_transform.basis.z.dot(current_lane.get_lane_direction_at(car_body.global_position)) < -0.35

# Повернул на встречную сторону и едет по ней: перехода из полосы в полосу не было, но это та же ошибка
func _check_wrong_way(delta: float) -> void:
	if not is_against_traffic():
		_against_time = 0.0
		if current_lane != null:
			_against_reported = false
		return
	if speed_kmh < 6.0 or _against_reported:
		return
	_against_time += delta
	if _against_time > 1.6:
		_against_reported = true
		_report_oncoming()

func _report_oncoming() -> void:
	PddManager.register_violation(
		"ONCOMING_LANE",
		tr("п. 9.2 ПДД РК"),
		tr("Выезд на полосу встречного движения"),
		TrafficViolation.Severity.CRITICAL
	)

func set_current_lane(new_lane: LanePath) -> void:
	if new_lane == current_lane:
		return
	var previous := current_lane
	current_lane = new_lane
	if previous != null and new_lane != null:
		emit_signal("lane_changed", previous, new_lane)
		_validate_lane_change(previous, new_lane)

func _validate_lane_change(old_lane: LanePath, new_lane: LanePath) -> void:
	if is_against_traffic():
		if not _against_reported:
			_against_reported = true
			_report_oncoming()
		return

	if new_lane.is_bus_lane_restricted_now():
		PddManager.register_violation(
			"BUS_LANE",
			tr("п. 18.2 ПДД РК"),
			tr("Выезд на выделенную полосу для маршрутных ТС (Bus Lane) в часы ее действия"),
			TrafficViolation.Severity.MODERATE
		)

	if new_lane in old_lane.parallel_lanes and not left_blinker and not right_blinker:
		PddManager.register_violation(
			"NO_BLINKER_LANE_CHANGE",
			tr("п. 8.1 ПДД РК"),
			tr("Перестроение без подачи сигнала указателями поворота"),
			TrafficViolation.Severity.MINOR
		)

func _check_speed_limit() -> void:
	if current_lane == null or not is_instance_valid(current_lane) or _speed_violation_cooldown > 0.0:
		return

	if speed_kmh > current_lane.speed_limit_kmh + 10.0:
		_speed_violation_cooldown = 8.0
		PddManager.register_violation(
			FineCalculatorKZ.speeding_code("SPEEDING", speed_kmh - current_lane.speed_limit_kmh),
			tr("п. 10.2 ПДД РК"),
			tr("Превышение скорости (%d км/ч при лимите %d км/ч)") % [int(speed_kmh), int(current_lane.speed_limit_kmh)],
			TrafficViolation.Severity.MODERATE
		)
