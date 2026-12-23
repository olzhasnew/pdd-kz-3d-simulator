class_name IntersectionController
extends Area3D

enum PriorityMode {
	SIGNALIZED,
	MAIN_ROAD,
	GIVE_WAY,
	EQUAL_ROADS,
	ROUNDABOUT_ENTRY
}

@export var priority_mode: PriorityMode = PriorityMode.SIGNALIZED
@export var instructor: DrivingInstructor
@export var has_waffle_marking: bool = false
# Для GIVE_WAY: главная дорога идёт с запада на восток, уступают только те, кто едет поперёк
@export var main_road_is_ew: bool = false
@export var active_regulator: TrafficRegulator3D = null
var _regulator_allowed_at_entry: int = -1

var _player_inside_body: PlayerCarController = null
var _waffle_stopped_timer: float = 0.0

var _entry_lane: LanePath = null
var _entry_forward: Vector3 = Vector3.ZERO
var _had_left_blinker: bool = false
var _had_right_blinker: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay or not has_waffle_marking or not _player_inside_body or not _player_inside_body.telemetry:
		return
	if _player_inside_body.telemetry.is_stopped:
		_waffle_stopped_timer += delta
		if _waffle_stopped_timer >= 3.5:
			_waffle_stopped_timer = 0.0
			PddManager.register_violation(
				"WAFFLE_BOX_BLOCK",
				tr("п. 13.2 ПДД РК"),
				tr("Выезд и остановка на перекрестке с «вафельной» разметкой (1.26) при заторе"),
				TrafficViolation.Severity.MODERATE,
				8.0
			)
	else:
		_waffle_stopped_timer = 0.0

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerCarController:
		_player_inside_body = body
		_waffle_stopped_timer = 0.0
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if not telemetry:
		return

	_entry_lane = telemetry.current_lane
	_entry_forward = body.global_transform.basis.z.normalized()
	_had_left_blinker = telemetry.left_blinker
	_had_right_blinker = telemetry.right_blinker
	if active_regulator != null:
		_regulator_allowed_at_entry = active_regulator.get_allowed_turns_for_approach(_entry_forward)
	else:
		_regulator_allowed_at_entry = -1

	_check_right_of_way(body, telemetry)

func _on_body_exited(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if not telemetry or not _entry_lane:
		return

	var exit_forward := body.global_transform.basis.z.normalized()
	var actual_turn := _detect_actual_turn(_entry_forward, exit_forward)

	# Проверка соответствия направления маневра жесту регулировщика (Раздел 5, п. 10 ПДД РК)
	if active_regulator != null and _regulator_allowed_at_entry >= 0:
		if (_regulator_allowed_at_entry & int(actual_turn)) == 0:
			PddManager.register_violation(
				"REGULATOR_WRONG_DIRECTION",
				tr("Раздел 5, п. 10 ПДД РК"),
				tr("Выполнен маневр в направлении, запрещенном текущим жестом регулировщика"),
				TrafficViolation.Severity.CRITICAL
			)
		elif GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
			ProgressManager.complete_special_exercise("REGULATOR_PASS", tr("Проезд под регулировщика (5.10)"))

	if priority_mode != PriorityMode.ROUNDABOUT_ENTRY and not _entry_lane.is_turn_allowed(actual_turn):
		PddManager.register_violation(
			"WRONG_TURN_LANE",
			tr("п. 8.5 ПДД РК"),
			tr("Поворот или разворот не из крайнего положения / нарушение разметки"),
			TrafficViolation.Severity.MODERATE
		)

	if actual_turn == LanePath.TurnDirection.RIGHT and not (_had_right_blinker or telemetry.right_blinker):
		PddManager.register_violation(
			"NO_RIGHT_BLINKER",
			tr("п. 8.1 ПДД РК"),
			tr("Не включен правый указатель поворота перед маневром"),
			TrafficViolation.Severity.MINOR
		)
	elif (actual_turn == LanePath.TurnDirection.LEFT or actual_turn == LanePath.TurnDirection.U_TURN) 		and not (_had_left_blinker or telemetry.left_blinker):
		PddManager.register_violation(
			"NO_LEFT_BLINKER",
			tr("п. 8.1 ПДД РК"),
			tr("Не включен левый указатель поворота перед маневром"),
			TrafficViolation.Severity.MINOR
		)

	if instructor and instructor.has_active_task and instructor.expected_turn != LanePath.TurnDirection.PULL_OVER:
		if actual_turn != instructor.expected_turn:
			instructor.has_active_task = false
			instructor.emit_signal("maneuver_completed", false)
			# в свободной практике указания — только подсказки, не ошибка
			if GameSettings.current_mode != GameSettings.GameMode.FREE_DRIVE:
				PddManager.register_violation(
					"MISSED_INSTRUCTION",
					tr("Регламент СпецЦОНа"),
					tr("Невыполнение указания экзаменатора на перекрестке"),
					TrafficViolation.Severity.MODERATE
				)
		else:
			instructor.has_active_task = false
			instructor.emit_signal("maneuver_completed", true)

	if body == _player_inside_body:
		_player_inside_body = null
		_waffle_stopped_timer = 0.0
	_regulator_allowed_at_entry = -1
	_entry_lane = null

func _check_right_of_way(player_body: Node3D, telemetry: CarTelemetry) -> void:
	if priority_mode == PriorityMode.MAIN_ROAD or priority_mode == PriorityMode.SIGNALIZED:
		return
	if priority_mode == PriorityMode.GIVE_WAY and main_road_is_ew and absf(_entry_forward.x) > 0.7:
		return

	for node in get_tree().get_nodes_in_group("traffic"):
		var traffic_car := node as Node3D
		if not traffic_car or traffic_car == player_body:
			continue

		var to_traffic := traffic_car.global_position - player_body.global_position
		var dist := to_traffic.length()
		if dist > 24.0:
			continue

		# п. 13.11-1: уступать только тем, кто уже едет по кольцу рядом с нами,
		# а не любой машине в 24 м (раньше это была мгновенная ошибка экзамена)
		var on_circle := traffic_car.global_position.distance_to(global_position) < 13.0 and dist < 15.0
		if priority_mode == PriorityMode.ROUNDABOUT_ENTRY and on_circle and not telemetry.is_stopped and telemetry.speed_kmh > 8.0:
			PddManager.register_violation(
				"ROUNDABOUT_YIELD",
				tr("п. 13.11-1 ПДД РК"),
				tr("Не уступил дорогу ТС, движущемуся по перекрестку с круговым движением"),
				TrafficViolation.Severity.CRITICAL
			)
			break

		# тот, кто сам стоит и пропускает нас, помехой не считается
		var bot := (traffic_car if traffic_car is TrafficCarAI else traffic_car.get_parent()) as TrafficCarAI
		if bot and bot.get_speed_ms() < 1.5:
			continue

		var traffic_forward := -traffic_car.global_transform.basis.z.normalized()
		# встречная машина на той же второстепенной дороге преимущества не имеет
		var opposite := main_road_is_ew and absf(traffic_forward.x) < 0.7
		if not opposite and traffic_forward.dot(-to_traffic.normalized()) > 0.5 and not telemetry.is_stopped:
			var right_side := _entry_forward.cross(Vector3.UP).normalized()
			var is_on_right := to_traffic.normalized().dot(right_side) > 0.35

			if priority_mode == PriorityMode.GIVE_WAY:
				PddManager.register_violation(
					"FAILED_GIVE_WAY",
					tr("п. 101 ПДД РК"),
					tr("Не уступил дорогу ТС на главной дороге"),
					TrafficViolation.Severity.CRITICAL
				)
				break
			elif priority_mode == PriorityMode.EQUAL_ROADS and is_on_right:
				PddManager.register_violation(
					"RIGHT_HAND_RULE",
					tr("п. 103 ПДД РК"),
					tr("Не уступил дорогу ТС справа («помеха справа»)"),
					TrafficViolation.Severity.CRITICAL
				)
				break

func _detect_actual_turn(dir_in: Vector3, dir_out: Vector3) -> LanePath.TurnDirection:
	var cross_y := dir_in.cross(dir_out).y
	var dot := dir_in.dot(dir_out)
	if dot < -0.65:
		return LanePath.TurnDirection.U_TURN
	elif cross_y < -0.45:
		return LanePath.TurnDirection.RIGHT
	elif cross_y > 0.45:
		return LanePath.TurnDirection.LEFT
	return LanePath.TurnDirection.STRAIGHT
