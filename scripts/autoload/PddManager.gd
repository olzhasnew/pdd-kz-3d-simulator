extends Node

signal violation_recorded(code: String, article: String, description: String, points: int, total_points: int)
signal violation_entry_added(entry: Dictionary)
signal points_updated(total_points: int)
signal exam_failed(reason: String)
signal exam_started

const MAX_PENALTY_POINTS := 100

var total_penalty_points: int = 0
var total_fine_kzt: int = 0
var total_fine_mrp: int = 0
var violation_log: Array[Dictionary] = []
var is_exam_active: bool = true
var is_paused_for_quiz: bool = false
var is_in_replay: bool = false
var player_node: Node3D = null
var _session_start_msec: int = 0
var _cooldowns: Dictionary = {}

func _process(delta: float) -> void:
	if is_paused_for_quiz or is_in_replay:
		return
	for key in _cooldowns.keys():
		_cooldowns[key] -= delta
		if _cooldowns[key] <= 0.0:
			_cooldowns.erase(key)

func start_exam() -> void:
	total_penalty_points = 0
	total_fine_kzt = 0
	total_fine_mrp = 0
	violation_log.clear()
	_cooldowns.clear()
	is_exam_active = true
	is_paused_for_quiz = false
	is_in_replay = false
	_session_start_msec = Time.get_ticks_msec()
	emit_signal("exam_started")
	emit_signal("points_updated", total_penalty_points)

func refund_points(amount: int) -> void:
	total_penalty_points = maxi(0, total_penalty_points - amount)
	emit_signal("points_updated", total_penalty_points)

func register_violation(code: String, article: String, description: String, points: int, cooldown_sec: float = 4.5) -> void:
	if not is_exam_active or is_paused_for_quiz or is_in_replay:
		return

	if _cooldowns.has(code):
		return
	_cooldowns[code] = cooldown_sec

	var is_safe_mode := (
		GameSettings.current_mode == GameSettings.GameMode.FREE_DRIVE
		or GameSettings.current_mode == GameSettings.GameMode.BEGINNER_TUTORIAL
	)
	if not is_safe_mode:
		total_penalty_points += points

	var fine_info := FineCalculatorKZ.get_fine_info(code)
	total_fine_mrp += int(fine_info["mrp"])
	total_fine_kzt += int(fine_info["kzt"])

	var pos_x := 0.0
	var pos_z := 0.0
	if player_node and is_instance_valid(player_node):
		pos_x = snappedf(player_node.global_position.x, 0.1)
		pos_z = snappedf(player_node.global_position.z, 0.1)

	var elapsed_sec := int((Time.get_ticks_msec() - _session_start_msec) / 1000.0)
	var entry := {
		"code": code,
		"article": article,
		"koap": str(fine_info["koap"]),
		"fine_mrp": int(fine_info["mrp"]),
		"fine_kzt": int(fine_info["kzt"]),
		"description": description,
		"points": points,
		"elapsed_sec": elapsed_sec,
		"pos_x": pos_x,
		"pos_z": pos_z
	}
	violation_log.append(entry)

	if AudioVoiceManager:
		AudioVoiceManager.play_sergek_alert()

	emit_signal("violation_entry_added", entry)
	emit_signal("violation_recorded", code, article, description, points, total_penalty_points)
	emit_signal("points_updated", total_penalty_points)

	if not is_safe_mode and total_penalty_points >= MAX_PENALTY_POINTS:
		is_exam_active = false
		emit_signal("exam_failed", description)
