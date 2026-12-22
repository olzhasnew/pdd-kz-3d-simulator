class_name TrafficVehicleFactory
extends RefCounted

enum VehicleType {
	SEDAN,
	HATCHBACK,
	SUV,
	TAXI_ALMATY,
	GAZEL_VAN,
	DUMP_TRUCK,
	ALMATY_BUS,
	AMBULANCE_103,
	POLICE_102
}

static func spawn_traffic_vehicle(lane: LanePath, start_ratio: float, v_type: VehicleType, custom_color: Color = Color(-1, 0, 0)) -> TrafficCarAI:
	var bot := TrafficCarAI.new()
	bot.vehicle_type_name = _type_name(v_type)
	bot.is_emergency = (v_type == VehicleType.AMBULANCE_103 or v_type == VehicleType.POLICE_102)
	bot.is_bus = (v_type == VehicleType.ALMATY_BUS)
	bot.desired_speed_factor = _speed_factor_for_type(v_type)
	lane.add_child(bot)
	bot.progress_ratio = start_ratio

	# Проверка внешней 3D-модели .glb из Blender в res://assets/models/traffic/
	var glb_file := "res://assets/models/traffic/%s.glb" % _type_slug(v_type)
	var body_len := 4.4
	if ResourceLoader.exists(glb_file):
		var packed := load(glb_file) as PackedScene
		if packed:
			bot.add_child(packed.instantiate())
	else:
		body_len = _build_detailed_mesh(bot, v_type, custom_color)

	# Фронтальный сенсор дистанции и светофоров
	var ray := RayCast3D.new()
	ray.position = Vector3(0.0, 0.72, -body_len * 0.5 - 0.15)
	ray.target_position = Vector3(0.0, 0.0, -13.5)
	ray.collide_with_areas = true
	bot.add_child(ray)
	bot.sensor_ray = ray

	# Коллизия кузова для фиксации ДТП
	var sb := StaticBody3D.new()
	sb.add_to_group("traffic")
	bot.add_child(sb)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2 if v_type in [VehicleType.ALMATY_BUS, VehicleType.DUMP_TRUCK] else 1.82, 1.5, body_len)
	col.shape = box
	col.position.y = 0.85
	sb.add_child(col)

	return bot

static func _build_detailed_mesh(bot: TrafficCarAI, v_type: VehicleType, custom_color: Color) -> float:
	var visual := Node3D.new()
	bot.add_child(visual)

	var paint_col := custom_color
	if paint_col.r < 0.0:
		match v_type:
			VehicleType.SEDAN: paint_col = [Color(0.88, 0.90, 0.93), Color(0.18, 0.28, 0.46), Color(0.55, 0.58, 0.62)].pick_random()
			VehicleType.HATCHBACK: paint_col = [Color(0.76, 0.18, 0.20), Color(0.18, 0.54, 0.78), Color(0.92, 0.92, 0.94)].pick_random()
			VehicleType.SUV: paint_col = [Color(0.12, 0.13, 0.16), Color(0.92, 0.93, 0.95), Color(0.32, 0.34, 0.36)].pick_random()
			VehicleType.TAXI_ALMATY: paint_col = Color(0.96, 0.78, 0.08)
			VehicleType.GAZEL_VAN: paint_col = Color(0.92, 0.93, 0.94)
			VehicleType.DUMP_TRUCK: paint_col = Color(0.92, 0.46, 0.08)
			VehicleType.ALMATY_BUS: paint_col = Color(0.10, 0.64, 0.58)
			VehicleType.AMBULANCE_103: paint_col = Color(0.96, 0.97, 0.99)
			VehicleType.POLICE_102: paint_col = Color(0.95, 0.96, 0.98)

	var paint_m := _mat(paint_col, 0.28, 0.38)
	var glass_m := _mat(Color(0.12, 0.18, 0.25), 0.10, 0.65)
	var dark_m := _mat(Color(0.10, 0.11, 0.12), 0.80)
	var wheel_m := _mat(Color(0.08, 0.08, 0.09), 0.90)

	var w := 1.82
	var l := 4.45
	var wheel_r := 0.34
	var wheelbase_half := 1.35
	var sedan_body := false

	match v_type:
		VehicleType.SEDAN, VehicleType.TAXI_ALMATY, VehicleType.POLICE_102:
			w = 1.80; l = 4.50
			# v8.1: тот же процедурный кузов седана, что и у машины игрока (перед у трафика — это -Z)
			sedan_body = true
			var body := Node3D.new()
			body.rotation_degrees.y = 180.0
			body.position.y = 0.15
			visual.add_child(body)
			var is_police := v_type == VehicleType.POLICE_102
			VehicleModelFactory.build_sedan_body(body, paint_col, l, w, is_police, Color(0.08, 0.34, 0.82), false)
			if v_type == VehicleType.TAXI_ALMATY:
				_box(visual, Vector3(0, 1.74, 0.3), Vector3(0.55, 0.18, 0.24), _mat(Color(0.12, 0.12, 0.14)))
				_box(visual, Vector3(0, 1.74, 0.3), Vector3(0.28, 0.20, 0.26), _mat(Color(0.98, 0.82, 0.10)))
			elif is_police:
				_add_emergency_bar(bot, visual, Vector3(0, 1.72, 0.3))

		VehicleType.HATCHBACK:
			w = 1.72; l = 3.85; wheelbase_half = 1.18
			_box(visual, Vector3(0, 0.54, 0), Vector3(w, 0.50, l), paint_m)
			_box(visual, Vector3(0, 1.04, 0.25), Vector3(w * 0.86, 0.48, 2.15), glass_m)
			_box(visual, Vector3(0, 1.29, 0.25), Vector3(w * 0.82, 0.06, 1.90), paint_m)

		VehicleType.SUV:
			w = 1.98; l = 4.85; wheel_r = 0.42; wheelbase_half = 1.48
			_box(visual, Vector3(0, 0.68, 0), Vector3(w, 0.62, l), paint_m)
			_box(visual, Vector3(0, 1.28, 0.22), Vector3(w * 0.88, 0.58, 2.85), glass_m)
			_box(visual, Vector3(0, 1.58, 0.22), Vector3(w * 0.85, 0.08, 2.65), paint_m)

		VehicleType.GAZEL_VAN, VehicleType.AMBULANCE_103:
			w = 2.05; l = 5.45; wheel_r = 0.38; wheelbase_half = 1.65
			# Кабина спереди (-Z) + фургон сзади (+Z)
			_box(visual, Vector3(0, 0.80, -1.65), Vector3(w * 0.94, 0.92, 1.95), paint_m)
			_box(visual, Vector3(0, 1.42, -1.55), Vector3(w * 0.88, 0.56, 1.45), glass_m)
			_box(visual, Vector3(0, 1.38, 0.95), Vector3(w, 1.85, 3.35), paint_m)
			if v_type == VehicleType.AMBULANCE_103:
				var red_m := _mat(Color(0.92, 0.10, 0.12), 0.3)
				_box(visual, Vector3(0, 1.05, 0.95), Vector3(w + 0.04, 0.22, 3.30), red_m)
				_box(visual, Vector3(0, 1.68, 0.95), Vector3(w + 0.05, 0.54, 0.16), red_m)
				_box(visual, Vector3(0, 1.68, 0.95), Vector3(w + 0.05, 0.16, 0.54), red_m)
				_add_emergency_bar(bot, visual, Vector3(0, 2.40, -0.65))

		VehicleType.DUMP_TRUCK:
			w = 2.35; l = 6.60; wheel_r = 0.48; wheelbase_half = 2.05
			_box(visual, Vector3(0, 1.32, -2.05), Vector3(w * 0.92, 1.55, 2.05), paint_m)
			_box(visual, Vector3(0, 1.62, -2.10), Vector3(w * 0.86, 0.58, 1.55), glass_m)
			_box(visual, Vector3(0, 1.48, 1.15), Vector3(w, 1.55, 4.10), _mat(Color(0.36, 0.40, 0.44), 0.65, 0.3))

		VehicleType.ALMATY_BUS:
			w = 2.42; l = 9.80; wheel_r = 0.46; wheelbase_half = 3.10
			_box(visual, Vector3(0, 1.45, 0), Vector3(w, 2.45, l), paint_m)
			_box(visual, Vector3(0, 1.72, -0.1), Vector3(w + 0.03, 0.88, l - 0.6), glass_m)
			_box(visual, Vector3(0, 2.72, 0), Vector3(w * 0.82, 0.18, l * 0.72), _mat(Color(0.88, 0.90, 0.92)))

	# 4 колеса
	for sx in [-w * 0.48, w * 0.48]:
		for sz in [-wheelbase_half, wheelbase_half]:
			var wh := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = wheel_r
			cm.bottom_radius = wheel_r
			cm.height = 0.24
			cm.material = wheel_m
			wh.mesh = cm
			wh.position = Vector3(sx, wheel_r, sz)
			wh.rotation_degrees.z = 90.0
			visual.add_child(wh)

	# Радиаторная решетка и фары (перед — это -Z в PathFollow3D!)
	if not sedan_body:
		_box(visual, Vector3(0, 0.56, -l * 0.5 - 0.02), Vector3(w * 0.52, 0.24, 0.06), dark_m)
	var head_m := StandardMaterial3D.new()
	head_m.albedo_color = Color(1.0, 0.96, 0.85)
	head_m.emission_enabled = true
	head_m.emission = Color(1.0, 0.95, 0.82)
	head_m.emission_energy_multiplier = 3.0 if GameSettings.is_dark_time() else 0.8

	var brake_m := StandardMaterial3D.new()
	brake_m.albedo_color = Color(0.95, 0.1, 0.1)
	brake_m.emission_enabled = true
	brake_m.emission = Color(0.95, 0.1, 0.1)
	brake_m.emission_energy_multiplier = 2.0 if GameSettings.is_dark_time() else 0.6
	bot.brake_light_material = brake_m

	for sx in [-w * 0.36, w * 0.36]:
		if sedan_body:
			# стоп-сигналы поверх задних фонарей кузова седана
			_box(visual, Vector3(sx * 0.95, 0.95, l * 0.5 + 0.01), Vector3(0.36, 0.12, 0.05), brake_m)
			continue
		_box(visual, Vector3(sx, 0.66, -l * 0.5 - 0.03), Vector3(0.32, 0.16, 0.06), head_m)
		_box(visual, Vector3(sx, 0.70, l * 0.5 + 0.03), Vector3(0.36, 0.16, 0.06), brake_m)

	# Указатели поворота ИИ-трафика (в PathFollow3D: -Z вперед, +X справа, -X слева)
	var blk_m := StandardMaterial3D.new()
	blk_m.albedo_color = Color(1.0, 0.58, 0.05)
	blk_m.emission_enabled = true
	blk_m.emission = Color(1.0, 0.58, 0.05)
	blk_m.emission_energy_multiplier = 3.2

	var left_blk := Node3D.new()
	visual.add_child(left_blk)
	_box(left_blk, Vector3(-w * 0.46, 0.66, -l * 0.5 - 0.03), Vector3(0.16, 0.14, 0.08), blk_m)
	_box(left_blk, Vector3(-w * 0.46, 0.70, l * 0.5 + 0.03), Vector3(0.16, 0.14, 0.08), blk_m)
	left_blk.visible = false
	bot.left_blinker_node = left_blk

	var right_blk := Node3D.new()
	visual.add_child(right_blk)
	_box(right_blk, Vector3(w * 0.46, 0.66, -l * 0.5 - 0.03), Vector3(0.16, 0.14, 0.08), blk_m)
	_box(right_blk, Vector3(w * 0.46, 0.70, l * 0.5 + 0.03), Vector3(0.16, 0.14, 0.08), blk_m)
	right_blk.visible = false
	bot.right_blinker_node = right_blk

	# v8.7: кузов, колёса, стёкла — одной сеткой (поворотники и мигалки остаются отдельно)
	StaticMeshMerger.merge_direct(visual, 220.0)
	return l

static func _add_emergency_bar(bot: TrafficCarAI, parent: Node3D, pos: Vector3) -> void:
	var blue_m := StandardMaterial3D.new()
	blue_m.albedo_color = Color(0.1, 0.45, 1.0)
	blue_m.emission_enabled = true
	blue_m.emission = Color(0.1, 0.45, 1.0)
	blue_m.emission_energy_multiplier = 4.0

	var red_m := StandardMaterial3D.new()
	red_m.albedo_color = Color(1.0, 0.1, 0.12)
	red_m.emission_enabled = true
	red_m.emission = Color(1.0, 0.1, 0.12)
	red_m.emission_energy_multiplier = 4.0

	var b_mi := _box(parent, pos + Vector3(-0.30, 0, 0), Vector3(0.45, 0.18, 0.24), blue_m)
	var r_mi := _box(parent, pos + Vector3(0.30, 0, 0), Vector3(0.45, 0.18, 0.24), red_m)
	b_mi.set_meta("no_merge", true)
	r_mi.set_meta("no_merge", true)
	bot.siren_blue_mesh = b_mi
	bot.siren_red_mesh = r_mi

	if GameSettings.graphics_quality != GameSettings.GraphicsQuality.LOW:
		var omni := OmniLight3D.new()
		omni.position = pos + Vector3(0, 0.25, 0)
		omni.omni_range = 14.0
		omni.light_energy = 2.4
		omni.light_color = Color(0.15, 0.45, 1.0)
		parent.add_child(omni)
		bot.siren_light = omni

static func _type_name(t: VehicleType) -> String:
	match t:
		VehicleType.HATCHBACK: return "Хэтчбек"
		VehicleType.SUV: return "Внедорожник"
		VehicleType.TAXI_ALMATY: return "Такси Алматы"
		VehicleType.GAZEL_VAN: return "Фургон Газель"
		VehicleType.DUMP_TRUCK: return "Самосвал"
		VehicleType.ALMATY_BUS: return "Автобус Алматы"
		VehicleType.AMBULANCE_103: return "Скорая помощь 103"
		VehicleType.POLICE_102: return "Полиция РК 102"
		_: return "Седан"

static func _type_slug(t: VehicleType) -> String:
	match t:
		VehicleType.HATCHBACK: return "hatchback"
		VehicleType.SUV: return "suv"
		VehicleType.TAXI_ALMATY: return "taxi"
		VehicleType.GAZEL_VAN: return "gazel"
		VehicleType.DUMP_TRUCK: return "truck"
		VehicleType.ALMATY_BUS: return "bus"
		VehicleType.AMBULANCE_103: return "ambulance"
		VehicleType.POLICE_102: return "police"
		_: return "sedan"

static func _mat(c: Color, rough: float = 0.5, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _box(parent: Node3D, pos: Vector3, sz: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _speed_factor_for_type(t: VehicleType) -> float:
	match t:
		VehicleType.DUMP_TRUCK: return 0.56
		VehicleType.ALMATY_BUS: return 0.64
		VehicleType.GAZEL_VAN: return 0.68
		VehicleType.HATCHBACK: return 0.78
		VehicleType.SEDAN: return 0.84
		VehicleType.SUV: return 0.90
		VehicleType.TAXI_ALMATY: return 0.94
		VehicleType.AMBULANCE_103, VehicleType.POLICE_102: return 1.08
		_: return 0.80
