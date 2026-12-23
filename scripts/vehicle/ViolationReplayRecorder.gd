class_name ViolationReplayRecorder
extends Node

signal clip_saved(total_clips: int)
signal replay_started(clip_meta: Dictionary, clip_index: int, total_clips: int, duration_sec: float)
signal replay_frame_updated(current_sec: float, duration_sec: float, speed_kmh: float, is_violation_moment: bool)
signal replay_ended

@export var car: PlayerCarController
@export var camera: SmoothFollowCamera

const SAMPLE_HZ := 20.0
const BUFFER_SECONDS := 7.0
const MAX_BUFFER_FRAMES := int(SAMPLE_HZ * BUFFER_SECONDS)

var clips: Array[Dictionary] = []
var is_playing_replay: bool = false
var is_paused: bool = false
var playback_speed: float = 1.0
var current_clip_index: int = 0
var replay_camera_angle: int = 0 # 0: Камера Сергек (сверху-спереди), 1: Вид сзади, 2: Салон

var _ring_buffer: Array[Dictionary] = []
var _sample_accum: float = 0.0
var _playback_time: float = 0.0
var _saved_car_transform: Transform3D
var _saved_linear_vel: Vector3
var _saved_angular_vel: Vector3
var _saved_freeze: bool = false
var _saved_gravity: float = 1.0
var _marker_node: Node3D = null

func _ready() -> void:
	PddManager.exam_started.connect(_on_exam_started)
	PddManager.violation_entry_added.connect(_on_violation_entry_added)

func _on_exam_started() -> void:
	if is_playing_replay:
		stop_replay()
	_ring_buffer.clear()
	clips.clear()

func _physics_process(delta: float) -> void:
	if not car or not car.telemetry:
		return

	if is_playing_replay:
		_process_replay_playback(delta)
		return

	if PddManager.is_paused_for_quiz or not PddManager.is_exam_active:
		return

	_sample_accum += delta
	var interval := 1.0 / SAMPLE_HZ
	if _sample_accum >= interval:
		_sample_accum -= interval
		_record_snapshot()

func _record_snapshot() -> void:
	var snap := {
		"transform": car.global_transform,
		"speed_kmh": car.telemetry.speed_kmh,
		"steering": car.steering,
		"rpm": car.current_rpm,
		"gear": car.current_gear,
		"left_blinker": car.telemetry.left_blinker,
		"right_blinker": car.telemetry.right_blinker,
		"headlights": car.headlights_on,
		"high_beam": car.high_beam_on
	}
	_ring_buffer.append(snap)
	if _ring_buffer.size() > MAX_BUFFER_FRAMES:
		_ring_buffer.pop_front()

func _on_violation_entry_added(entry: Dictionary) -> void:
	if _ring_buffer.is_empty():
		_record_snapshot()
	var clip := {
		"article": entry.get("article", tr("ПДД РК")),
		"description": entry.get("description", tr("Нарушение")),
		"points": int(entry.get("points", 0)),
		"elapsed_sec": int(entry.get("elapsed_sec", 0)),
		"violation_pos": car.global_position if car else Vector3.ZERO,
		"frames": _ring_buffer.duplicate(true)
	}
	clips.append(clip)
	if clips.size() > 15:
		clips.pop_front()
	emit_signal("clip_saved", clips.size())

func has_clips() -> bool:
	return not clips.is_empty()

func start_replay(clip_idx: int = -1) -> bool:
	if clips.is_empty() or not car:
		return false

	if not is_playing_replay:
		_saved_car_transform = car.global_transform
		_saved_linear_vel = car.linear_velocity
		_saved_angular_vel = car.angular_velocity
		_saved_freeze = car.freeze
		# v8.7.2: НЕ замораживаем VehicleBody3D — у замороженного тела Godot считает обороты колёс
		# делением на нулевой шаг (NaN), и после «✕ Выйти» машина улетала в NaN, экран заливало
		# цветом неба. Вместо этого держим тело без гравитации и обнуляем скорость каждый кадр.
		_saved_gravity = car.gravity_scale
		car.gravity_scale = 0.0
		PddManager.is_in_replay = true
		is_playing_replay = true

	current_clip_index = (clips.size() - 1) if clip_idx < 0 else clampi(clip_idx, 0, clips.size() - 1)
	_playback_time = 0.0
	is_paused = false
	playback_speed = 1.0

	var clip: Dictionary = clips[current_clip_index]
	_spawn_violation_marker(clip.get("violation_pos", Vector3.ZERO))
	var duration := _get_clip_duration(clip)
	emit_signal("replay_started", clip, current_clip_index, clips.size(), duration)
	_apply_replay_frame(clip, 0.0)
	return true

func stop_replay() -> void:
	if not is_playing_replay:
		return
	is_playing_replay = false
	PddManager.is_in_replay = false
	_clear_violation_marker()
	if car:
		car.global_transform = _saved_car_transform
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		car.gravity_scale = _saved_gravity
		car.freeze = _saved_freeze
		car.sleeping = false
	if camera:
		camera.snap_to_target()
	emit_signal("replay_ended")

func toggle_pause() -> bool:
	is_paused = not is_paused
	return is_paused

func toggle_slow_motion() -> float:
	playback_speed = 0.5 if playback_speed > 0.75 else 1.0
	return playback_speed

func cycle_replay_camera() -> String:
	replay_camera_angle = (replay_camera_angle + 1) % 3
	if is_playing_replay and current_clip_index < clips.size():
		_apply_replay_frame(clips[current_clip_index], _playback_time)
	match replay_camera_angle:
		1: return tr("Вид сзади")
		2: return tr("Вид из 3D-салона")
		_: return tr("Камера «Сергек»")

func seek_normalized(t01: float) -> void:
	if not is_playing_replay or clips.is_empty():
		return
	var clip: Dictionary = clips[current_clip_index]
	var dur := _get_clip_duration(clip)
	_playback_time = clampf(t01, 0.0, 1.0) * dur
	_apply_replay_frame(clip, _playback_time)

func switch_clip(delta_idx: int) -> void:
	if clips.is_empty():
		return
	var next_idx := (current_clip_index + delta_idx + clips.size()) % clips.size()
	start_replay(next_idx)

func _get_clip_duration(clip: Dictionary) -> float:
	var frames: Array = clip.get("frames", [])
	return maxf(0.1, float(frames.size() - 1) / SAMPLE_HZ)

func _process_replay_playback(delta: float) -> void:
	if clips.is_empty():
		stop_replay()
		return
	var clip: Dictionary = clips[current_clip_index]
	var duration := _get_clip_duration(clip)
	if not is_paused:
		_playback_time += delta * playback_speed
		if _playback_time > duration + 1.0:
			_playback_time = 0.0
	_apply_replay_frame(clip, minf(_playback_time, duration))

func _apply_replay_frame(clip: Dictionary, t_sec: float) -> void:
	var frames: Array = clip.get("frames", [])
	if frames.is_empty():
		return
	var idx := clampi(int(round(t_sec * SAMPLE_HZ)), 0, frames.size() - 1)
	var snap: Dictionary = frames[idx]

	car.global_transform = snap["transform"]
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.steering = float(snap.get("steering", 0.0))
	car.current_rpm = float(snap.get("rpm", 820.0))
	car.current_gear = int(snap.get("gear", 1))
	if car.telemetry:
		car.telemetry.speed_kmh = float(snap.get("speed_kmh", 0.0))
		car.telemetry.left_blinker = bool(snap.get("left_blinker", false))
		car.telemetry.right_blinker = bool(snap.get("right_blinker", false))

	_position_replay_camera(clip.get("violation_pos", car.global_position))
	var dur := _get_clip_duration(clip)
	var is_violation_moment := (t_sec >= dur - 0.65)
	emit_signal("replay_frame_updated", t_sec, dur, float(snap.get("speed_kmh", 0.0)), is_violation_moment)

func _position_replay_camera(violation_pos: Vector3) -> void:
	if not camera or not car:
		return
	var fwd := car.global_transform.basis.z.normalized()
	var right_v := -car.global_transform.basis.x.normalized()

	match replay_camera_angle:
		1: # Сзади авто
			camera.global_position = car.global_position - fwd * 7.2 + Vector3.UP * 3.2
			camera.look_at(car.global_position + Vector3.UP * 0.9, Vector3.UP)
			camera.fov = ScreenLayout.camera_fov(66.0)
		2: # 3D-салон (смотрим, что видел курсант!)
			for node in get_tree().get_nodes_in_group("exterior_cabin_mesh"):
				if node is Node3D: node.visible = false
			camera.global_position = car.to_global(Vector3(0.36, 1.24, 0.14))
			camera.look_at(car.to_global(Vector3(0.36, 1.08, 18.0)), Vector3.UP)
			camera.fov = ScreenLayout.camera_fov(74.0)
		_: # Стационарная камера фиксации «Сергек» сверху-спереди
			var cam_pos := violation_pos + fwd * 11.5 + right_v * 6.5 + Vector3.UP * 6.2
			camera.global_position = cam_pos
			camera.look_at(car.global_position + Vector3.UP * 0.8, Vector3.UP)
			camera.fov = ScreenLayout.camera_fov(56.0)

func _spawn_violation_marker(pos: Vector3) -> void:
	_clear_violation_marker()
	_marker_node = Node3D.new()
	_marker_node.position = pos
	var host: Node = get_tree().current_scene if get_tree().current_scene else car.get_parent()
	host.add_child(_marker_node)

	var ring_m := StandardMaterial3D.new()
	ring_m.albedo_color = Color(1.0, 0.12, 0.12, 0.55)
	ring_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_m.emission_enabled = true
	ring_m.emission = Color(1.0, 0.12, 0.12)
	ring_m.emission_energy_multiplier = 2.5

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.4
	cm.bottom_radius = 2.6
	cm.height = 0.16
	cm.material = ring_m
	mi.mesh = cm
	mi.position.y = 0.12
	_marker_node.add_child(mi)

func _clear_violation_marker() -> void:
	if _marker_node and is_instance_valid(_marker_node):
		_marker_node.queue_free()
	_marker_node = null
