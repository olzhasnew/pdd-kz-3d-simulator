class_name CockpitInteriorBuilder
extends Node3D

var car: PlayerCarController = null
var steering_wheel_pivot: Node3D = null
var speed_needle_pivot: Node3D = null
var rpm_needle_pivot: Node3D = null
var gear_shifter_pivot: Node3D = null

var lamp_left_blinker: StandardMaterial3D = null
var lamp_right_blinker: StandardMaterial3D = null
var lamp_low_beam: StandardMaterial3D = null
var lamp_high_beam: StandardMaterial3D = null
var lamp_handbrake: StandardMaterial3D = null
var lamp_ice_warning: StandardMaterial3D = null
var lamp_seatbelt: StandardMaterial3D = null
var lamp_abs: StandardMaterial3D = null
var wiper_left_pivot: Node3D = null
var wiper_right_pivot: Node3D = null
var windshield_rain_mist: MeshInstance3D = null
var _wiper_phase: float = 0.0

var _blink_accum: float = 0.0

func setup_for_car(target_car: PlayerCarController) -> void:
	car = target_car
	_build_cockpit_geometry()

func _build_cockpit_geometry() -> void:
	var dash_dark := _mat(Color(0.09, 0.10, 0.12), 0.78)
	var dash_trim := _mat(Color(0.18, 0.20, 0.23), 0.45, 0.35)
	var pillar_m := _mat(Color(0.14, 0.15, 0.17), 0.85)
	var dial_bg := _mat(Color(0.04, 0.05, 0.07), 0.3)
	dial_bg.emission_enabled = true
	dial_bg.emission = Color(0.08, 0.14, 0.22)
	dial_bg.emission_energy_multiplier = 0.8

	# Торпедо (передняя панель, левый руль — водитель сидит на +X = +0.36, смотрит вдоль +Z!)
	_box(self, Vector3(0.0, 0.90, 0.88), Vector3(1.56, 0.26, 0.46), dash_dark)
	# Декоративная серебристая вставка по ширине торпедо
	_box(self, Vector3(0.0, 0.95, 0.64), Vector3(1.50, 0.035, 0.03), dash_trim)
	# Козырек щитка приборов перед водителем (+X = +0.36)
	_box(self, Vector3(0.36, 1.07, 0.82), Vector3(0.52, 0.06, 0.28), dash_dark)
	_box(self, Vector3(0.11, 0.99, 0.82), Vector3(0.04, 0.18, 0.26), dash_dark)
	_box(self, Vector3(0.61, 0.99, 0.82), Vector3(0.04, 0.18, 0.26), dash_dark)

	# Передние стойки кузова и рамка лобового стекла (для реалистичного ощущения салона)
	_box(self, Vector3(0.75, 1.24, 0.72), Vector3(0.06, 0.56, 0.08), pillar_m, Vector3(-28.0, 0, 0))
	_box(self, Vector3(-0.75, 1.24, 0.72), Vector3(0.06, 0.56, 0.08), pillar_m, Vector3(-28.0, 0, 0))
	_box(self, Vector3(0.0, 1.48, 0.56), Vector3(1.52, 0.06, 0.10), pillar_m)

	# Центральный экран мультимедиа / навигации Алматы
	var nav_mat := _mat(Color(0.08, 0.16, 0.24), 0.2)
	nav_mat.emission_enabled = true
	nav_mat.emission = Color(0.12, 0.34, 0.54)
	nav_mat.emission_energy_multiplier = 0.7
	_box(self, Vector3(-0.08, 0.96, 0.66), Vector3(0.28, 0.16, 0.03), dash_trim)
	_box(self, Vector3(-0.08, 0.96, 0.64), Vector3(0.25, 0.13, 0.02), nav_mat)

	# Центральный тоннель и анимированный рычаг КПП
	_box(self, Vector3(0.0, 0.64, 0.44), Vector3(0.24, 0.28, 0.68), dash_dark)
	gear_shifter_pivot = Node3D.new()
	gear_shifter_pivot.name = "GearShifterPivot"
	gear_shifter_pivot.position = Vector3(0.0, 0.78, 0.46)
	add_child(gear_shifter_pivot)
	_cyl(gear_shifter_pivot, Vector3(0.0, 0.09, 0.0), 0.012, 0.016, 0.18, dash_trim)
	_box(gear_shifter_pivot, Vector3(0.0, 0.19, 0.0), Vector3(0.055, 0.065, 0.055), _mat(Color(0.12, 0.12, 0.14), 0.3, 0.4))

	# --- ЩИТОК ПРИБОРОВ (Спидометр слева, Тахометр справа в поле зрения водителя) ---
	var cluster_panel := Node3D.new()
	cluster_panel.position = Vector3(0.36, 0.98, 0.72)
	cluster_panel.rotation_degrees.x = 14.0
	add_child(cluster_panel)
	_box(cluster_panel, Vector3(0.0, 0.0, 0.02), Vector3(0.46, 0.16, 0.02), dial_bg)

	# Циферблат спидометра (+0.12 слева от центра щитка, т.к. +X слева при взгляде на +Z)
	_build_dial(cluster_panel, Vector3(0.12, 0.0, 0.0), 0.065, Color(0.12, 0.72, 1.0))
	speed_needle_pivot = _build_needle(cluster_panel, Vector3(0.12, 0.0, -0.008), 0.055, Color(1.0, 0.22, 0.12))

	# Циферблат тахометра (-0.12 справа от центра щитка)
	_build_dial(cluster_panel, Vector3(-0.12, 0.0, 0.0), 0.065, Color(0.95, 0.55, 0.12))
	rpm_needle_pivot = _build_needle(cluster_panel, Vector3(-0.12, 0.0, -0.008), 0.055, Color(1.0, 0.35, 0.10))

	# 3D-контрольные лампы на приборной панели
	lamp_left_blinker = _add_dash_lamp(cluster_panel, Vector3(0.035, 0.052, -0.006), Vector3(0.024, 0.016, 0.006))
	lamp_right_blinker = _add_dash_lamp(cluster_panel, Vector3(-0.035, 0.052, -0.006), Vector3(0.024, 0.016, 0.006))
	lamp_low_beam = _add_dash_lamp(cluster_panel, Vector3(0.025, 0.015, -0.006), Vector3(0.020, 0.014, 0.006))
	lamp_high_beam = _add_dash_lamp(cluster_panel, Vector3(-0.025, 0.015, -0.006), Vector3(0.020, 0.014, 0.006))
	lamp_handbrake = _add_dash_lamp(cluster_panel, Vector3(0.025, -0.025, -0.006), Vector3(0.020, 0.014, 0.006))
	lamp_ice_warning = _add_dash_lamp(cluster_panel, Vector3(-0.025, -0.025, -0.006), Vector3(0.020, 0.014, 0.006))
	lamp_seatbelt = _add_dash_lamp(cluster_panel, Vector3(0.025, -0.055, -0.006), Vector3(0.022, 0.014, 0.006))
	lamp_abs = _add_dash_lamp(cluster_panel, Vector3(-0.025, -0.055, -0.006), Vector3(0.022, 0.014, 0.006))

	# Анимированные 3D-стеклоочистители (дворники [X]) на нижней кромке лобового стекла!
	var wiper_m := _mat(Color(0.06, 0.06, 0.07), 0.5)
	wiper_left_pivot = Node3D.new()
	wiper_left_pivot.position = Vector3(0.55, 1.04, 1.06)
	wiper_left_pivot.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	add_child(wiper_left_pivot)
	_box(wiper_left_pivot, Vector3(-0.22, 0.02, 0.0), Vector3(0.46, 0.018, 0.018), wiper_m)

	wiper_right_pivot = Node3D.new()
	wiper_right_pivot.position = Vector3(-0.05, 1.04, 1.06)
	wiper_right_pivot.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	add_child(wiper_right_pivot)
	_box(wiper_right_pivot, Vector3(-0.22, 0.02, 0.0), Vector3(0.44, 0.018, 0.018), wiper_m)

	# Легкий полупрозрачный эффект капель на лобовом стекле, когда идет дождь/снег и дворники выключены
	windshield_rain_mist = MeshInstance3D.new()
	var rm_box := BoxMesh.new()
	rm_box.size = Vector3(1.42, 0.48, 0.01)
	var rm_mat := StandardMaterial3D.new()
	rm_mat.albedo_color = Color(0.74, 0.84, 0.94, 0.24)
	rm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm_mat.roughness = 0.15
	rm_box.material = rm_mat
	windshield_rain_mist.mesh = rm_box
	windshield_rain_mist.position = Vector3(0.0, 1.24, 0.88)
	windshield_rain_mist.rotation_degrees.x = -28.0
	windshield_rain_mist.visible = false
	add_child(windshield_rain_mist)

	# --- ВРАЩАЮЩИЙСЯ 3D-РУЛЬ ---
	var column := Node3D.new()
	column.position = Vector3(0.36, 0.94, 0.56)
	column.rotation_degrees.x = 18.0
	add_child(column)
	_cyl(column, Vector3(0, 0, 0.12), 0.042, 0.048, 0.24, dash_dark, Vector3(90.0, 0, 0))

	steering_wheel_pivot = Node3D.new()
	steering_wheel_pivot.name = "SteeringWheelPivot"
	column.add_child(steering_wheel_pivot)

	var wheel_grip := _mat(Color(0.07, 0.07, 0.08), 0.65)
	var wheel_accent := _mat(Color(0.75, 0.78, 0.82), 0.3, 0.6)
	var red_marker := _mat(Color(0.95, 0.16, 0.14), 0.4)
	red_marker.emission_enabled = true
	red_marker.emission = Color(0.95, 0.16, 0.14)
	red_marker.emission_energy_multiplier = 0.7

	# Ступица (подушка безопасности + эмблема)
	_cyl(steering_wheel_pivot, Vector3(0, 0, -0.01), 0.072, 0.076, 0.04, wheel_grip, Vector3(90.0, 0, 0))
	_box(steering_wheel_pivot, Vector3(0, 0, -0.032), Vector3(0.045, 0.022, 0.01), wheel_accent)

	# 3 спицы руля
	_box(steering_wheel_pivot, Vector3(0.095, -0.01, 0.0), Vector3(0.14, 0.032, 0.024), wheel_accent)
	_box(steering_wheel_pivot, Vector3(-0.095, -0.01, 0.0), Vector3(0.14, 0.032, 0.024), wheel_accent)
	_box(steering_wheel_pivot, Vector3(0.0, -0.095, 0.0), Vector3(0.038, 0.14, 0.024), wheel_accent)

	# 12-сегментный круглый обод руля радиуса 0.18 м
	var rim_radius := 0.18
	var segments := 12
	for i in range(segments):
		var a := (TAU / float(segments)) * float(i)
		var seg_pos := Vector3(sin(a) * rim_radius, cos(a) * rim_radius, 0.0)
		var seg_mat := red_marker if i == 0 else wheel_grip
		var seg_rot := Vector3(0.0, 0.0, -rad_to_deg(a))
		_box(steering_wheel_pivot, seg_pos, Vector3(0.102, 0.032, 0.032), seg_mat, seg_rot)

func _process(delta: float) -> void:
	if not car:
		return

	# 1. Вращение 3D-руля (±450° = 1.25 оборота в каждую сторону)
	if steering_wheel_pivot:
		var max_rad := deg_to_rad(maxf(1.0, car.max_steer_angle_deg))
		var steer_norm := clampf(car.steering / max_rad, -1.0, 1.0)
		# В Godot +steering = поворот влево; при взгляде на +Z поворот вокруг +Z против часовой = влево
		var target_z_deg := -steer_norm * 420.0
		steering_wheel_pivot.rotation_degrees.z = lerpf(steering_wheel_pivot.rotation_degrees.z, target_z_deg, clampf(delta * 14.0, 0.0, 1.0))

	# 2. Стрелка спидометра (0..140 км/ч -> угол от +125° до -125°)
	if speed_needle_pivot and car.telemetry:
		var spd_t := clampf(car.telemetry.speed_kmh / 140.0, 0.0, 1.0)
		var spd_deg := lerpf(125.0, -125.0, spd_t)
		speed_needle_pivot.rotation_degrees.z = lerpf(speed_needle_pivot.rotation_degrees.z, spd_deg, clampf(delta * 10.0, 0.0, 1.0))

	# 3. Стрелка тахометра (0..7000 об/мин -> угол от +125° до -125°)
	if rpm_needle_pivot:
		var rpm_t := clampf(car.current_rpm / 7000.0, 0.0, 1.0)
		var rpm_deg := lerpf(125.0, -125.0, rpm_t)
		rpm_needle_pivot.rotation_degrees.z = lerpf(rpm_needle_pivot.rotation_degrees.z, rpm_deg, clampf(delta * 12.0, 0.0, 1.0))

	# 4. Рычаг КПП (наклон по передаче R / N / D / 1-5)
	if gear_shifter_pivot:
		var target_pitch := 0.0
		if car.current_gear == -1:
			target_pitch = 16.0
		elif car.current_gear > 0:
			target_pitch = -12.0 - float(car.current_gear) * 2.0
		gear_shifter_pivot.rotation_degrees.x = lerpf(gear_shifter_pivot.rotation_degrees.x, target_pitch, clampf(delta * 12.0, 0.0, 1.0))

	# 5. Светящиеся контрольные лампы на 3D-приборке
	_blink_accum += delta
	var blink_on := fmod(_blink_accum, 0.7) < 0.35
	var left_on := car.telemetry != null and (car.telemetry.left_blinker or car.hazard_lights_on) and blink_on
	var right_on := car.telemetry != null and (car.telemetry.right_blinker or car.hazard_lights_on) and blink_on

	_set_lamp(lamp_left_blinker, left_on, Color(0.12, 0.96, 0.28))
	_set_lamp(lamp_right_blinker, right_on, Color(0.12, 0.96, 0.28))
	_set_lamp(lamp_low_beam, car.headlights_on, Color(0.12, 0.92, 0.36))
	_set_lamp(lamp_high_beam, car.high_beam_on, Color(0.14, 0.48, 1.0))
	_set_lamp(lamp_handbrake, car.handbrake_engaged, Color(0.98, 0.16, 0.14))
	_set_lamp(lamp_ice_warning, car.is_on_black_ice, Color(1.0, 0.76, 0.08))
	_set_lamp(lamp_seatbelt, (not car.seatbelt_fastened) and blink_on, Color(1.0, 0.12, 0.12))
	_set_lamp(lamp_abs, car.abs_active or (not GameSettings.abs_enabled), Color(1.0, 0.68, 0.06))

	# 6. Анимация 3D-дворников (0 = Выкл, 1 = Прерывистый, 2 = Быстрый)
	var target_wiper_deg := 0.0
	if car.wiper_mode == 1:
		_wiper_phase += delta * 2.4
		target_wiper_deg = (sin(_wiper_phase) * 0.5 + 0.5) * -68.0
	elif car.wiper_mode == 2:
		_wiper_phase += delta * 6.2
		target_wiper_deg = (sin(_wiper_phase) * 0.5 + 0.5) * -74.0
	else:
		_wiper_phase = -PI * 0.5
		target_wiper_deg = 0.0

	if wiper_left_pivot:
		wiper_left_pivot.rotation_degrees.z = lerpf(wiper_left_pivot.rotation_degrees.z, target_wiper_deg, clampf(delta * 12.0, 0.0, 1.0))
	if wiper_right_pivot:
		wiper_right_pivot.rotation_degrees.z = lerpf(wiper_right_pivot.rotation_degrees.z, target_wiper_deg, clampf(delta * 12.0, 0.0, 1.0))

	if windshield_rain_mist:
		var is_bad_weather := (GameSettings.weather_mode != GameSettings.WeatherMode.CLEAR)
		var in_interior := (car.smooth_camera != null and car.smooth_camera.mode == SmoothFollowCamera.CameraMode.INTERIOR)
		windshield_rain_mist.visible = is_bad_weather and in_interior and (car.wiper_mode == 0)

func _build_dial(parent: Node3D, pos: Vector3, radius: float, ring_col: Color) -> void:
	var ring_m := _mat(ring_col, 0.3)
	ring_m.emission_enabled = true
	ring_m.emission = ring_col
	ring_m.emission_energy_multiplier = 1.1
	_cyl(parent, pos, radius, radius, 0.008, ring_m, Vector3(90.0, 0, 0))
	_cyl(parent, pos + Vector3(0, 0, -0.002), radius * 0.86, radius * 0.86, 0.008, _mat(Color(0.03, 0.04, 0.06), 0.4), Vector3(90.0, 0, 0))

func _build_needle(parent: Node3D, pos: Vector3, length: float, col: Color) -> Node3D:
	var piv := Node3D.new()
	piv.position = pos
	parent.add_child(piv)
	var m := _mat(col, 0.2)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 2.0
	_box(piv, Vector3(0, length * 0.42, 0), Vector3(0.007, length, 0.004), m)
	return piv

func _add_dash_lamp(parent: Node3D, pos: Vector3, sz: Vector3) -> StandardMaterial3D:
	var m := _mat(Color(0.10, 0.12, 0.14), 0.3)
	_box(parent, pos, sz, m)
	return m

func _set_lamp(mat: StandardMaterial3D, active: bool, col: Color) -> void:
	if not mat:
		return
	if active:
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.6
	else:
		mat.albedo_color = Color(0.10, 0.11, 0.13)
		mat.emission_enabled = false

func _mat(c: Color, rough: float = 0.7, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _box(parent: Node3D, pos: Vector3, sz: Vector3, m: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)

func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
