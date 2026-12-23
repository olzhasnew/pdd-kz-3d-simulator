class_name TrafficCarAI
extends PathFollow3D

enum LaneChangeState { NONE, SIGNALING, SHIFTING }

@export var sensor_ray: RayCast3D
@export var acceleration: float = 8.0
@export var braking: float = 18.0
@export var is_emergency: bool = false
@export var is_bus: bool = false
@export var desired_speed_factor: float = 0.80
@export var vehicle_type_name: String = "Автомобиль"

var brake_light_material: StandardMaterial3D = null
var siren_blue_mesh: MeshInstance3D = null
var siren_red_mesh: MeshInstance3D = null
var siren_light: OmniLight3D = null
var left_blinker_node: Node3D = null
var right_blinker_node: Node3D = null

var _current_speed_ms: float = 0.0
var _siren_timer: float = 0.0
var _siren_phase: bool = false

# Состояние динамического перестроения и обгона
var _lc_state: LaneChangeState = LaneChangeState.NONE
var _lc_target_lane: LanePath = null
var _lc_target_h_delta: float = 0.0
var _lc_timer: float = 0.0
var _lc_cooldown: float = 2.0
var _blocked_patience: float = 0.0
var _blink_accum: float = 0.0
# v8.8.2: игрок впереди — тормозим заранее, сигналим и объезжаем, а не таранить
var _blocked_by_player_time: float = 0.0
var _horn_cooldown: float = 0.0
var _bypass_phase: int = 0 # 0 нет, 1 уходим влево, 2 едем мимо, 3 возвращаемся
var _bypass_t: float = 0.0
var _bypass_end_progress: float = 0.0
const BYPASS_SHIFT_M := -3.4 # влево (по ходу движения) — объезд по встречной, как в жизни
const PLAYER_SCAN_RANGE_M := 26.0
const PLAYER_SCAN_HALF_WIDTH_M := 2.1

func _ready() -> void:
	loop = false
	rotation_mode = PathFollow3D.ROTATION_ORIENTED
	add_to_group("traffic")
	if is_emergency:
		add_to_group("emergency_vehicles")

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return

	if is_emergency:
		_update_emergency_siren(delta)

	if _lc_cooldown > 0.0:
		_lc_cooldown -= delta

	var lane := get_parent() as LanePath
	if not lane or not lane.curve:
		return

	var density_mult := 0.72 if (GameSettings.traffic_density == GameSettings.TrafficDensity.RUSH_HOUR and not is_emergency) else 1.0
	var base_target_ms := (lane.speed_limit_kmh * desired_speed_factor * density_mult) / 3.6
	var target_speed_ms := base_target_ms

	var sense := _scan_ahead()
	_update_player_horn(delta, sense)
	if _bypass_phase != 0:
		_process_bypass(delta, sense, base_target_ms)
		return
	if _blocked_by_player_time > 3.2 and _lc_state == LaneChangeState.NONE and _can_start_bypass(lane):
		_bypass_phase = 1
		_bypass_t = 0.0
		_bypass_end_progress = lane.curve.get_closest_offset(lane.to_local(PddManager.player_node.global_position)) + 8.0
		return
	if sense["stop_for_signal"]:
		target_speed_ms = 0.0
		_blocked_patience = 0.0
		if _lc_state == LaneChangeState.SIGNALING:
			_cancel_lane_change()
	elif sense["obstacle_ahead"]:
		var lead_speed: float = sense["lead_speed_ms"]
		var dist_m: float = sense["distance_m"]
		if dist_m < 4.5:
			target_speed_ms = 0.0
		elif lead_speed < 0.8:
			# к стоящей машине подкатываемся плавно и встаём в 4–5 м за ней, а не за 20 м
			target_speed_ms = minf(base_target_ms, sqrt(2.0 * 3.5 * maxf(0.0, dist_m - 4.5)))
		elif dist_m < 6.5:
			target_speed_ms = minf(lead_speed * 0.8, base_target_ms)
		else:
			target_speed_ms = minf(base_target_ms, lead_speed * 0.92)

		# Если впереди медленный транспорт или дорожные работы — пробуем безопасно перестроиться и обогнать!
		if sense["can_overtake"] and GameSettings.enable_dynamic_overtaking and _lc_state == LaneChangeState.NONE and _lc_cooldown <= 0.0:
			_blocked_patience += delta
			var patience_threshold := 0.35 if sense["is_roadworks"] else 1.15
			if sense.get("is_player", false) and float(sense["lead_speed_ms"]) < 2.0:
				patience_threshold = 1.6 # стоящего ученика объезжаем, но не сразу — сначала сигналим
			if _blocked_patience >= patience_threshold:
				_try_initiate_lane_change(lane)
	else:
		_blocked_patience = maxf(0.0, _blocked_patience - delta * 2.0)

	# Обработка фаз перестроения (мигание поворотником -> плавное смещение -> переход на целевую полосу)
	if _lc_state != LaneChangeState.NONE:
		_process_lane_change(delta, lane)
		# Во время самого смещения слегка ускоряемся для уверенного обгона
		if _lc_state == LaneChangeState.SHIFTING and not sense["stop_for_signal"] and target_speed_ms < base_target_ms * 0.5:
			target_speed_ms = maxf(target_speed_ms, base_target_ms * 0.75)

	var is_braking := target_speed_ms < _current_speed_ms - 0.5 or target_speed_ms == 0.0
	if brake_light_material:
		brake_light_material.emission_energy_multiplier = 4.2 if is_braking else (1.8 if GameSettings.is_dark_time() else 0.6)

	var rate := acceleration if target_speed_ms > _current_speed_ms else braking
	_current_speed_ms = move_toward(_current_speed_ms, target_speed_ms, rate * delta)
	progress += _current_speed_ms * delta

	if progress_ratio >= 0.99:
		if _lc_state != LaneChangeState.NONE:
			_cancel_lane_change()
		if lane.next_lanes.size() > 0:
			var next_lane: LanePath = lane.next_lanes.pick_random()
			reparent(next_lane, false)
			progress = 0.0
			h_offset = 0.0
		else:
			progress = 0.0
			h_offset = 0.0

func _try_initiate_lane_change(current_lane: LanePath) -> void:
	if current_lane.parallel_lanes.is_empty() or not current_lane.curve:
		return

	# Не перестраиваемся вплотную к перекрестку или на самом въезде
	var lane_len := current_lane.curve.get_baked_length()
	if progress < 10.0 or (lane_len - progress) < 20.0:
		return

	for candidate in current_lane.parallel_lanes:
		if not candidate or not candidate.curve:
			continue
		if candidate.lane_type == LanePath.LaneType.ONCOMING:
			continue
		# Обычные машины не выезжают на Bus Lane для обгона (только автобусы и спецтранспорт)
		if candidate.is_bus_lane_restricted_now() and not is_bus and not is_emergency:
			continue
		if not _is_target_lane_clear(candidate):
			continue

		var local_p := candidate.to_local(global_position)
		var off := candidate.curve.get_closest_offset(local_p)
		var target_world := candidate.to_global(candidate.curve.sample_baked(off))
		var lateral_vec := target_world - global_position
		var right_axis := global_transform.basis.x.normalized() # В PathFollow3D: -Z вперед, +X справа
		var signed_h := lateral_vec.dot(right_axis)
		if absf(signed_h) < 1.5 or absf(signed_h) > 6.0:
			continue

		_lc_target_lane = candidate
		_lc_target_h_delta = signed_h
		_lc_state = LaneChangeState.SIGNALING
		_lc_timer = 1.05 # Заблаговременно мигаем поворотником 1.05 сек перед маневром!
		_blocked_patience = 0.0
		return

func _is_target_lane_clear(target_lane: LanePath) -> bool:
	var local_self := target_lane.to_local(global_position)
	var self_off := target_lane.curve.get_closest_offset(local_self)
	var target_world := target_lane.to_global(target_lane.curve.sample_baked(self_off))

	# 1. Проверяем дистанцию до игрока (безопасный интервал 16 м сзади и 18 м спереди)
	var player := PddManager.player_node as Node3D
	if player and is_instance_valid(player):
		# Игрок мешает, только если он сам на целевой полосе (раньше учитывался и игрок на нашей полосе,
		# поэтому за стоящей машиной ученика бот не перестраивался никогда и упирался в неё)
		var p_local := target_lane.to_local(player.global_position)
		var p_on_lane := target_lane.to_global(target_lane.curve.sample_baked(target_lane.curve.get_closest_offset(p_local)))
		var player_in_target := Vector2(player.global_position.x - p_on_lane.x, player.global_position.z - p_on_lane.z).length() < 2.4
		if player_in_target and player.global_position.distance_to(target_world) < 17.5:
			return false

	# 2. Проверяем других ботов трафика на целевой полосе
	for node in get_tree().get_nodes_in_group("traffic"):
		# свой же кузов (StaticBody3D в группе traffic) — не помеха; раньше из-за него перестроение не срабатывало никогда
		if node == self or is_ancestor_of(node) or not (node is Node3D):
			continue
		var other := node as Node3D
		if other.global_position.distance_to(target_world) < 15.0:
			return false

	return true

func _process_lane_change(delta: float, _current_lane: LanePath) -> void:
	_blink_accum += delta
	var blink_on := fmod(_blink_accum, 0.55) < 0.28
	var going_right := (_lc_target_h_delta > 0.0)
	if right_blinker_node: right_blinker_node.visible = going_right and blink_on
	if left_blinker_node: left_blinker_node.visible = (not going_right) and blink_on

	if _lc_state == LaneChangeState.SIGNALING:
		_lc_timer -= delta
		if _lc_timer <= 0.0:
			if _lc_target_lane and _is_target_lane_clear(_lc_target_lane):
				_lc_state = LaneChangeState.SHIFTING
				_lc_timer = 0.0
			else:
				_cancel_lane_change()
				_lc_cooldown = 2.5

	elif _lc_state == LaneChangeState.SHIFTING:
		var shift_duration := 1.25
		_lc_timer += delta
		var t := clampf(_lc_timer / shift_duration, 0.0, 1.0)
		var smooth_t := t * t * (3.0 - 2.0 * t)
		h_offset = _lc_target_h_delta * smooth_t

		if t >= 1.0:
			var final_world := global_position
			var target := _lc_target_lane
			_cancel_lane_change()
			_lc_cooldown = 5.0
			if target and target.curve:
				reparent(target, false)
				h_offset = 0.0
				progress = target.curve.get_closest_offset(target.to_local(final_world))

func _cancel_lane_change() -> void:
	_lc_state = LaneChangeState.NONE
	_lc_target_lane = null
	_lc_target_h_delta = 0.0
	h_offset = 0.0
	if left_blinker_node: left_blinker_node.visible = false
	if right_blinker_node: right_blinker_node.visible = false

func _update_emergency_siren(delta: float) -> void:
	_siren_timer += delta
	if _siren_timer >= 0.28:
		_siren_timer = 0.0
		_siren_phase = not _siren_phase
		if siren_blue_mesh: siren_blue_mesh.visible = _siren_phase
		if siren_red_mesh: siren_red_mesh.visible = not _siren_phase
		if siren_light:
			siren_light.light_color = Color(0.15, 0.45, 1.0) if _siren_phase else Color(1.0, 0.12, 0.12)

		var player := PddManager.player_node as PlayerCarController
		if player and is_instance_valid(player):
			var dist := global_position.distance_to(player.global_position)
			if dist < 42.0 and AudioVoiceManager:
				AudioVoiceManager.play_siren_pulse(_siren_phase)
			if dist < 18.0 and player.telemetry and player.telemetry.speed_kmh > 14.0:
				var same_lane := (player.telemetry.current_lane == get_parent())
				if same_lane:
					PddManager.register_violation(
						"EMERGENCY_YIELD",
						tr("п. 3.2 ПДД РК"),
						tr("Не уступил дорогу спецтранспорту (%s) с включенными проблесковыми маячками и сиреной") % tr(vehicle_type_name),
						TrafficViolation.Severity.MODERATE,
						8.0
					)

func _scan_ahead() -> Dictionary:
	var ray := _scan_ray()
	var pl := {}
	_scan_player(pl)
	if pl.is_empty() or ray["stop_for_signal"]:
		return ray
	if ray["obstacle_ahead"] and float(ray["distance_m"]) <= float(pl["distance_m"]):
		return ray
	for k in pl.keys():
		ray[k] = pl[k]
	return ray

func _scan_ray() -> Dictionary:
	var result := {
		"stop_for_signal": false,
		"obstacle_ahead": false,
		"can_overtake": false,
		"is_roadworks": false,
		"lead_speed_ms": 0.0,
		"distance_m": 99.0,
		"is_player": false
	}
	if not sensor_ray or not sensor_ray.is_colliding():
		return result

	var collider := sensor_ray.get_collider()
	var hit_dist := sensor_ray.global_position.distance_to(sensor_ray.get_collision_point())
	result["distance_m"] = hit_dist

	if collider is StopLineTrigger:
		if is_emergency:
			return result
		var bot_fwd := -global_transform.basis.z.normalized()
		if collider.is_blocked_for_approach(bot_fwd):
			result["stop_for_signal"] = true
		return result

	if collider is Node:
		if collider.is_in_group("roadworks"):
			result["obstacle_ahead"] = true
			result["can_overtake"] = true
			result["is_roadworks"] = true
			return result

		if collider.is_in_group("pedestrians"):
			result["obstacle_ahead"] = true
			return result

		if collider is PlayerCarController:
			result["obstacle_ahead"] = true
			result["can_overtake"] = true
			result["is_player"] = true
			result["lead_speed_ms"] = (collider.telemetry.speed_kmh / 3.6) if collider.telemetry else 0.0
			return result

		if collider.is_in_group("traffic"):
			result["obstacle_ahead"] = true
			result["can_overtake"] = true
			var parent_bot := collider.get_parent() as TrafficCarAI
			if parent_bot:
				result["lead_speed_ms"] = parent_bot._current_speed_ms
			return result

	return result

# Машину ученика ищем не одним лучом по центру, а по всей ширине полосы впереди: луч проходил мимо,
# если ученик стоял чуть сбоку или на повороте, и бот въезжал в него сзади.
func _scan_player(result: Dictionary) -> void:
	var player := PddManager.player_node as Node3D
	if not player or not is_instance_valid(player):
		return
	var fwd := -global_transform.basis.z.normalized()
	var right := global_transform.basis.x.normalized()
	var rel := player.global_position - global_position
	var ahead := rel.dot(fwd)
	if ahead < 0.5 or ahead > PLAYER_SCAN_RANGE_M or absf(rel.y) > 3.0:
		return
	if absf(rel.dot(right)) > PLAYER_SCAN_HALF_WIDTH_M:
		return
	var gap := maxf(0.0, ahead - 4.6) # от нашего бампера до заднего бампера ученика
	var pv := Vector3.ZERO
	if player is RigidBody3D:
		pv = (player as RigidBody3D).linear_velocity
	result["obstacle_ahead"] = true
	result["can_overtake"] = true
	result["is_player"] = true
	result["distance_m"] = gap
	result["lead_speed_ms"] = maxf(0.0, pv.dot(fwd))

func _update_player_horn(delta: float, sense: Dictionary) -> void:
	if _horn_cooldown > 0.0:
		_horn_cooldown -= delta
	if sense["is_player"] and _current_speed_ms < 1.0 and float(sense["lead_speed_ms"]) < 0.5 and not sense["stop_for_signal"]:
		_blocked_by_player_time += delta
	else:
		_blocked_by_player_time = 0.0
		return
	# У стоп-линии (конец полосы) ученик стоит законно, например на красный — не сигналим
	var lane := get_parent() as LanePath
	if lane and lane.curve and lane.curve.get_baked_length() - progress - float(sense["distance_m"]) < 32.0:
		return
	# Стоим за учеником без причины 2.5 с — коротко сигналим, потом не чаще раза в 6 с
	if _blocked_by_player_time > 2.5 and _horn_cooldown <= 0.0:
		_horn_cooldown = 6.0
		if AudioVoiceManager:
			AudioVoiceManager.play_car_horn()

# v8.8.2: объезд стоящей машины ученика по соседней (в т.ч. встречной) полосе, когда перестроиться некуда
func _can_start_bypass(lane: LanePath) -> bool:
	var player := PddManager.player_node as Node3D
	if not player or not is_instance_valid(player):
		return false
	var lane_len := lane.curve.get_baked_length()
	var player_off := lane.curve.get_closest_offset(lane.to_local(player.global_position))
	if lane_len - player_off < 22.0 or progress < 3.0:
		return false # у перекрёстка не объезжаем
	# Свободен ли «коридор» слева: от 8 м сзади до 35 м вперёд по соседней полосе
	var fwd := -global_transform.basis.z.normalized()
	var left := -global_transform.basis.x.normalized()
	var shift := absf(BYPASS_SHIFT_M)
	for node in get_tree().get_nodes_in_group("traffic"):
		if node == self or is_ancestor_of(node) or not (node is Node3D):
			continue
		var rel := (node as Node3D).global_position - global_position
		var a := rel.dot(fwd)
		if a > -8.0 and a < 35.0 and absf(rel.dot(left) - shift) < 2.6:
			return false
	for node in get_tree().get_nodes_in_group("pedestrians"):
		if not (node is Node3D):
			continue
		var relp := (node as Node3D).global_position - global_position
		var ap := relp.dot(fwd)
		if ap > -2.0 and ap < 20.0 and absf(relp.dot(left) - shift) < 3.0:
			return false
	return true

func _process_bypass(delta: float, sense: Dictionary, base_target_ms: float) -> void:
	_blink_accum += delta
	var blink_on := fmod(_blink_accum, 0.55) < 0.28
	if left_blinker_node: left_blinker_node.visible = _bypass_phase == 1 and blink_on
	if right_blinker_node: right_blinker_node.visible = _bypass_phase == 3 and blink_on
	var target := minf(base_target_ms, 6.0)
	if sense["stop_for_signal"] or (sense["obstacle_ahead"] and not sense["is_player"] and float(sense["distance_m"]) < 5.0):
		target = 0.0
	match _bypass_phase:
		1:
			_bypass_t = minf(1.0, _bypass_t + delta / 1.6)
			if _bypass_t >= 1.0:
				_bypass_phase = 2
		2:
			if progress >= _bypass_end_progress:
				_bypass_phase = 3
		3:
			_bypass_t = maxf(0.0, _bypass_t - delta / 1.6)
	var k := _bypass_t * _bypass_t * (3.0 - 2.0 * _bypass_t)
	h_offset = BYPASS_SHIFT_M * k
	if _bypass_phase == 3 and _bypass_t <= 0.0:
		_bypass_phase = 0
		h_offset = 0.0
		_blocked_by_player_time = 0.0
		if left_blinker_node: left_blinker_node.visible = false
		if right_blinker_node: right_blinker_node.visible = false
	var rate := acceleration if target > _current_speed_ms else braking
	_current_speed_ms = move_toward(_current_speed_ms, target, rate * delta)
	if brake_light_material:
		brake_light_material.emission_energy_multiplier = 4.2 if target < _current_speed_ms - 0.5 else (1.8 if GameSettings.is_dark_time() else 0.6)
	var lane := get_parent() as LanePath
	progress = minf(progress + _current_speed_ms * delta, lane.curve.get_baked_length() - 0.5) if lane and lane.curve else progress + _current_speed_ms * delta
