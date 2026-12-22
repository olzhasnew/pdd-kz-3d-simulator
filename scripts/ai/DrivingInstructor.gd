class_name DrivingInstructor
extends Node

signal instruction_issued(text_ru: String, text_kk: String, direction: LanePath.TurnDirection)
signal maneuver_completed(success: bool)

@export var telemetry: CarTelemetry
@export var announce_distance_m: float = 85.0

var has_active_task: bool = false
var expected_turn: LanePath.TurnDirection = LanePath.TurnDirection.STRAIGHT
var valid_exit_lanes: Array[LanePath] = []

var _last_announced_segment_id: int = -1
var _maneuver_counter: int = 0
var _scripted_steps: Array[int] = []
var _scripted_step_index: int = 0

func _ready() -> void:
	_load_active_route()
	PddManager.exam_started.connect(_on_exam_started)

func _on_exam_started() -> void:
	has_active_task = false
	valid_exit_lanes.clear()
	_last_announced_segment_id = -1
	_maneuver_counter = 0
	_load_active_route()

func _load_active_route() -> void:
	_scripted_steps.clear()
	_scripted_step_index = 0
	var active_route := CustomRouteManager.get_active_route()
	if not active_route.is_empty():
		var raw_steps: Array = active_route.get("steps", [])
		for s in raw_steps:
			_scripted_steps.append(int(s))

func _physics_process(_delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return
	if GameSettings.current_mode in [
		GameSettings.GameMode.BEGINNER_TUTORIAL,
		GameSettings.GameMode.AUTODROME_EXAM,
		GameSettings.GameMode.DOSTYK_HILL_DRILL,
		GameSettings.GameMode.PARALLEL_PARKING_DRILL,
		GameSettings.GameMode.REGULATOR_DRILL,
		GameSettings.GameMode.RAILWAY_DRILL
	]:
		return
	if not telemetry or not telemetry.current_lane or not PddManager.is_exam_active:
		return

	var lane := telemetry.current_lane
	if lane.lane_type == LanePath.LaneType.ONCOMING:
		return

	if has_active_task and expected_turn == LanePath.TurnDirection.PULL_OVER:
		var car := telemetry.car_body as PlayerCarController
		if telemetry.is_stopped and car and car.handbrake_engaged:
			if lane.is_bus_lane_restricted_now():
				PddManager.register_violation(
					"STOP_ON_BUS_LANE",
					tr("п. 12.4 / п. 18.2 ПДД РК"),
					tr("Остановка на выделенной полосе для маршрутных ТС (Bus Lane) запрещена"),
					TrafficViolation.Severity.MODERATE
				)
			elif not lane.is_rightmost_curb_lane:
				PddManager.register_violation(
					"STOP_NOT_AT_CURB",
					tr("п. 12.1 ПДД РК"),
					tr("Остановка выполнена не у правого края проезжей части"),
					TrafficViolation.Severity.MODERATE
				)
			else:
				has_active_task = false
				emit_signal("maneuver_completed", true)
		return

	var local_pos := lane.to_local(telemetry.car_body.global_position)
	var offset := lane.curve.get_closest_offset(local_pos)
	var remaining_dist := lane.curve.get_baked_length() - offset

	if has_active_task:
		if lane in valid_exit_lanes:
			has_active_task = false
			emit_signal("maneuver_completed", true)
		return

	if remaining_dist <= announce_distance_m and remaining_dist > 18.0:
		var segment_uid := lane.get_instance_id()
		if segment_uid == _last_announced_segment_id:
			return
		_plan_next_maneuver(lane)

func _plan_next_maneuver(current_lane: LanePath) -> void:
	var road_lanes: Array[LanePath] = [current_lane]
	road_lanes.append_array(current_lane.parallel_lanes)

	var available_directions: Array[LanePath.TurnDirection] = []
	for dir in [
		LanePath.TurnDirection.STRAIGHT,
		LanePath.TurnDirection.RIGHT,
		LanePath.TurnDirection.LEFT,
		LanePath.TurnDirection.U_TURN
	]:
		for l in road_lanes:
			if l.is_turn_allowed(dir) and not (dir in available_directions):
				for next_l in l.next_lanes:
					if _classify_turn(l, next_l) == dir:
						available_directions.append(dir)
						break

	var has_safe_curb := false
	for l in road_lanes:
		if l.is_rightmost_curb_lane and not l.is_bus_lane_restricted_now():
			has_safe_curb = true
			break

	# 1. Если выбран маршрут из Редактора маршрутов инструктора — следуем строго его шагам!
	if not _scripted_steps.is_empty() and _scripted_step_index < _scripted_steps.size():
		var scripted_dir := _scripted_steps[_scripted_step_index] as LanePath.TurnDirection
		if scripted_dir == LanePath.TurnDirection.PULL_OVER:
			if has_safe_curb:
				_scripted_step_index += 1
				_assign_pull_over(road_lanes)
				return
		elif scripted_dir in available_directions:
			_scripted_step_index += 1
			_assign_turn(road_lanes, scripted_dir)
			return
		# Если на данном перекрестке запрошенного поворота физически нет (например, угол карты) — выбираем доступный выход, не сдвигая индекс маршрута

	# 2. Динамический режим инструктора (случайная генерация заданий)
	if _scripted_steps.is_empty() and _maneuver_counter > 0 and _maneuver_counter % 3 == 0 and has_safe_curb:
		_assign_pull_over(road_lanes)
		return

	if available_directions.is_empty():
		return

	_assign_turn(road_lanes, available_directions.pick_random())

func _assign_pull_over(road_lanes: Array[LanePath]) -> void:
	for l in road_lanes:
		_last_announced_segment_id = l.get_instance_id()
	_maneuver_counter += 1
	expected_turn = LanePath.TurnDirection.PULL_OVER
	valid_exit_lanes.clear()
	has_active_task = true
	_announce_command(expected_turn)

func _assign_turn(road_lanes: Array[LanePath], chosen_dir: LanePath.TurnDirection) -> void:
	_maneuver_counter += 1
	expected_turn = chosen_dir
	valid_exit_lanes.clear()
	for l in road_lanes:
		_last_announced_segment_id = l.get_instance_id()
		if l.is_turn_allowed(expected_turn):
			for next_l in l.next_lanes:
				if _classify_turn(l, next_l) == expected_turn:
					valid_exit_lanes.append(next_l)
	has_active_task = true
	_announce_command(expected_turn)

func _classify_turn(from_lane: LanePath, to_lane: LanePath) -> LanePath.TurnDirection:
	var from_pts := from_lane.curve.get_baked_points()
	var to_pts := to_lane.curve.get_baked_points()
	if from_pts.size() < 2 or to_pts.size() < 2:
		return LanePath.TurnDirection.STRAIGHT

	var dir_in := (from_lane.to_global(from_pts[-1]) - from_lane.to_global(from_pts[0])).normalized()
	var dir_out := (to_lane.to_global(to_pts[-1]) - to_lane.to_global(to_pts[0])).normalized()
	var cross_y := dir_in.cross(dir_out).y
	var dot := dir_in.dot(dir_out)

	if dot < -0.7:
		return LanePath.TurnDirection.U_TURN
	elif cross_y < -0.45:
		return LanePath.TurnDirection.RIGHT
	elif cross_y > 0.45:
		return LanePath.TurnDirection.LEFT
	return LanePath.TurnDirection.STRAIGHT

func _announce_command(dir: LanePath.TurnDirection) -> void:
	var texts := {
		LanePath.TurnDirection.STRAIGHT: [tr("На ближайшем перекрестке двигайтесь прямо"), "Жақын маңдағы қиылыста тура жүріңіз", "go_straight"],
		LanePath.TurnDirection.RIGHT: [tr("На ближайшем перекрестке поверните направо"), "Жақын маңдағы қиылыста оңға бұрылыңыз", "turn_right"],
		LanePath.TurnDirection.LEFT: [tr("На ближайшем перекрестке поверните налево"), "Жақын маңдағы қиылыста солға бұрылыңыз", "turn_left"],
		LanePath.TurnDirection.U_TURN: [tr("На ближайшем перекрестке выполните разворот"), "Жақын маңдағы қиылыста кері бұрылыңыз", "u_turn"],
		LanePath.TurnDirection.PULL_OVER: [tr("Выберите место и остановитесь у правого края проезжей части"), "Жолдың оң жақ шетіне тоқтаңыз", "pull_over"]
	}

	var trio: Array = texts[dir]
	var step_prefix := ""
	if not _scripted_steps.is_empty():
		step_prefix = tr("[Шаг %d/%d] ") % [mini(_scripted_step_index, _scripted_steps.size()), _scripted_steps.size()]
	emit_signal("instruction_issued", step_prefix + trio[0], trio[1], dir)
	GameSettings.speak_instruction(trio[0], trio[1], trio[2])
