class_name SmoothFollowCamera
extends Camera3D

enum CameraMode { CHASE, INTERIOR, PARKING_OVERHEAD }

@export var target_car: PlayerCarController
@export var follow_smoothness: float = 6.5
@export var rotation_smoothness: float = 5.5

var mode: CameraMode = CameraMode.CHASE
var _current_pos: Vector3 = Vector3.ZERO
var _initialized: bool = false

func cycle_mode() -> void:
	mode = ((int(mode) + 1) % 3) as CameraMode
	_sync_cabin_visibility()

func set_mode(new_mode: CameraMode) -> void:
	mode = new_mode
	_sync_cabin_visibility()

func get_mode_name() -> String:
	match mode:
		CameraMode.INTERIOR: return tr("Салон 3D (1-е лицо)")
		CameraMode.PARKING_OVERHEAD: return tr("Парковка (Сверху)")
		_: return tr("Снаружи (Плавная)")

func snap_to_target() -> void:
	_initialized = false

func _sync_cabin_visibility() -> void:
	var show_ext_glass := (mode != CameraMode.INTERIOR) or PddManager.is_in_replay
	for node in get_tree().get_nodes_in_group("exterior_cabin_mesh"):
		if node is Node3D:
			node.visible = show_ext_glass
	# Салон (руль, стойки, приборы) нужен только при виде из кабины — снаружи он «торчал» сквозь крышу
	if target_car:
		var cockpit := target_car.get_node_or_null("CockpitInterior3D") as Node3D
		if cockpit:
			cockpit.visible = not show_ext_glass

func _physics_process(delta: float) -> void:
	if not target_car:
		return

	if PddManager.is_in_replay:
		_sync_cabin_visibility()
		return

	_sync_cabin_visibility()

	var basis := target_car.global_transform.basis
	var car_pos := target_car.global_position
	var fwd := basis.z.normalized()
	var up := Vector3.UP

	if mode == CameraMode.INTERIOR:
		# Вид с водительского кресла (левый руль РК — виден 3D-руль, стрелки приборки и дорога)
		global_position = target_car.to_global(Vector3(0.36, 1.24, 0.14))
		var look_target := target_car.to_global(Vector3(0.36, 1.08, 18.0))
		look_at(look_target, up)
		fov = lerpf(fov, ScreenLayout.camera_fov(74.0), delta * 6.0)
		_initialized = false
		return

	var desired_pos: Vector3
	var look_at_pt: Vector3
	var target_fov := 68.0

	if mode == CameraMode.PARKING_OVERHEAD:
		desired_pos = car_pos - fwd * 5.2 + up * 6.6
		look_at_pt = car_pos + fwd * 0.5 + up * 0.4
		target_fov = 62.0
	else:
		var speed_kmh := target_car.telemetry.speed_kmh if target_car.telemetry else 0.0
		var is_reversing := (target_car.current_gear == -1 and speed_kmh > 1.0)
		var back_dist := 6.0 + clampf(speed_kmh * 0.018, 0.0, 1.6)
		if is_reversing:
			desired_pos = car_pos + fwd * 5.8 + up * 3.1
			look_at_pt = car_pos - fwd * 3.0 + up * 0.8
		else:
			desired_pos = car_pos - fwd * back_dist + up * 2.65
			look_at_pt = car_pos + fwd * 4.5 + up * 1.0
		target_fov = clampf(66.0 + speed_kmh * 0.14, 66.0, 80.0)

	if not _initialized:
		_current_pos = desired_pos
		_initialized = true
	else:
		var pos_alpha := 1.0 - exp(-follow_smoothness * delta)
		_current_pos = _current_pos.lerp(desired_pos, pos_alpha)

	global_position = _current_pos
	var desired_xf := global_transform.looking_at(look_at_pt, up)
	var rot_alpha := 1.0 - exp(-rotation_smoothness * delta)
	global_transform.basis = global_transform.basis.slerp(desired_xf.basis, rot_alpha).orthonormalized()
	fov = lerpf(fov, ScreenLayout.camera_fov(target_fov), delta * 5.0)
