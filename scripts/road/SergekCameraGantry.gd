class_name SergekCameraGantry
extends Node3D

@export var gantry_title: String = "Сергек (Алматы)"
@export var speed_limit_kmh: float = 60.0
@export var monitors_bus_lane: bool = false

var _flash_light: OmniLight3D = null
var _flash_mat: StandardMaterial3D = null
var _flash_timer: float = 0.0

func _ready() -> void:
	add_to_group("sergek_gantries")
	_build_gantry_mesh()
	_build_detection_zone()

func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			if _flash_light: _flash_light.visible = false
			if _flash_mat:
				_flash_mat.albedo_color = Color(0.85, 0.12, 0.12)
				_flash_mat.emission = Color(0.85, 0.12, 0.12)
				_flash_mat.emission_energy_multiplier = 1.6

func trigger_flash() -> void:
	_flash_timer = 0.28
	if _flash_light:
		_flash_light.visible = true
	if _flash_mat:
		_flash_mat.albedo_color = Color.WHITE
		_flash_mat.emission = Color.WHITE
		_flash_mat.emission_energy_multiplier = 8.0
	if AudioVoiceManager:
		AudioVoiceManager.play_sergek_camera_flash()

func _on_vehicle_passed(body: Node3D) -> void:
	var car := body as PlayerCarController
	if not car or not car.telemetry or PddManager.is_in_replay or PddManager.is_paused_for_quiz:
		return

	var caught := false
	# 1. Контроль скорости (+10 км/ч порог фиксации «Сергек» в РК)
	if car.telemetry.speed_kmh > speed_limit_kmh + 10.0:
		caught = true
		PddManager.register_violation(
			FineCalculatorKZ.speeding_code("SERGEK_SPEEDING", car.telemetry.speed_kmh - speed_limit_kmh),
			tr("п. 10.2 ПДД РК (Камера «Сергек»)"),
			tr("%s: превышение скорости %d км/ч при лимите %d км/ч") % [tr(gantry_title), int(car.telemetry.speed_kmh), int(speed_limit_kmh)],
			TrafficViolation.Severity.MODERATE,
			6.0
		)

	# 2. Контроль выделенной полосы Bus Lane
	if monitors_bus_lane and car.telemetry.current_lane and car.telemetry.current_lane.is_bus_lane_restricted_now():
		caught = true
		PddManager.register_violation(
			"SERGEK_BUS_LANE",
			tr("п. 18.2 ПДД РК (Камера «Сергек»)"),
			tr("%s: фиксация движения по выделенной полосе Bus Lane") % tr(gantry_title),
			TrafficViolation.Severity.MODERATE,
			6.0
		)

	# 3. Фотофиксация непристегнутого ремня безопасности (Раздел 2, п. 2.1.2 ПДД РК)
	if not car.seatbelt_fastened and car.telemetry.speed_kmh > 10.0:
		caught = true
		PddManager.register_violation(
			"NO_SEATBELT",
			tr("Раздел 2, п. 2.1.2 ПДД РК (Камера «Сергек»)"),
			tr("%s: зафиксировано движение с непристегнутым ремнем безопасности [B]") % tr(gantry_title),
			TrafficViolation.Severity.MINOR,
			8.0
		)

	if caught:
		trigger_flash()

func _build_detection_zone() -> void:
	var zone := Area3D.new()
	zone.name = "SergekScanArea"
	add_child(zone)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(15.5, 3.0, 2.2)
	col.shape = box
	col.position.y = 1.5
	zone.add_child(col)
	zone.body_entered.connect(_on_vehicle_passed)

func _build_gantry_mesh() -> void:
	var steel_m := StandardMaterial3D.new()
	steel_m.albedo_color = Color(0.66, 0.70, 0.74)
	steel_m.metallic = 0.65
	steel_m.roughness = 0.35

	var cam_box_m := StandardMaterial3D.new()
	cam_box_m.albedo_color = Color(0.92, 0.94, 0.96)
	cam_box_m.roughness = 0.3

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(0.85, 0.12, 0.12)
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(0.85, 0.12, 0.12)
	_flash_mat.emission_energy_multiplier = 1.6

	# П-образная опора портала «Сергек» над 4-полосной проезжей частью
	_cyl(Vector3(-8.2, 3.3, 0), 0.16, 0.20, 6.6, steel_m)
	_cyl(Vector3(8.2, 3.3, 0), 0.16, 0.20, 6.6, steel_m)
	_box(Vector3(0, 6.45, 0), Vector3(16.8, 0.34, 0.34), steel_m)

	# 3 камеры фотовидеофиксации с ИК-диодами
	for cx in [-4.0, 1.8, 5.5]:
		_box(Vector3(cx, 6.08, 0.25), Vector3(0.45, 0.32, 0.62), cam_box_m)
		_box(Vector3(cx, 6.08, 0.58), Vector3(0.28, 0.16, 0.05), _flash_mat)

	# Реальная вспышка света при фиксации нарушения!
	_flash_light = OmniLight3D.new()
	_flash_light.position = Vector3(2.0, 5.6, 0.6)
	_flash_light.light_color = Color(1.0, 0.96, 0.92)
	_flash_light.light_energy = 10.0
	_flash_light.omni_range = 24.0
	_flash_light.visible = false
	add_child(_flash_light)

func _box(pos: Vector3, sz: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	add_child(mi)

func _cyl(pos: Vector3, rt: float, rb: float, h: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	add_child(mi)
