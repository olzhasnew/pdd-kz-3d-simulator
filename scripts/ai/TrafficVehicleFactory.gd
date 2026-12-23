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

	bot.body_half = body_len * 0.5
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

	var w := 1.82
	var l := 4.45
	var wheel_r := 0.35
	var wheels_z := [-1.35, 1.35]
	var steel_rims := false
	var car_shape := ""
	var car_scale_y := 1.0
	var body: Node3D = null

	match v_type:
		VehicleType.SEDAN, VehicleType.TAXI_ALMATY, VehicleType.POLICE_102:
			w = 1.80; l = 4.50
			car_shape = "sedan"
		VehicleType.HATCHBACK:
			w = 1.74; l = 4.00; wheel_r = 0.335
			car_shape = "hatch"
		VehicleType.SUV:
			w = 1.94; l = 4.75; wheel_r = 0.40
			car_shape = "suv"; car_scale_y = 1.15

		VehicleType.GAZEL_VAN, VehicleType.AMBULANCE_103:
			w = 2.05; l = 5.45; wheel_r = 0.38; steel_rims = true
			wheels_z = [-1.72, 1.62]
			_build_van(visual, w, wheels_z, paint_m, glass_m, dark_m)
			if v_type == VehicleType.AMBULANCE_103:
				var red_m := _mat(Color(0.88, 0.06, 0.08), 0.35)
				for side in [-1.0, 1.0]:
					var sx: float = side * (w * 0.5 + 0.004)
					_box(visual, Vector3(sx, 1.10, 0.35), Vector3(0.012, 0.17, 4.5), red_m)
					_box(visual, Vector3(sx, 1.62, 1.95), Vector3(0.012, 0.52, 0.17), red_m)
					_box(visual, Vector3(sx, 1.62, 1.95), Vector3(0.012, 0.17, 0.52), red_m)
					VehicleModelFactory.add_text(visual, "103", Vector3(sx * 1.012, 1.60, 0.55), 90.0 * side, 0.46, red_m)
					VehicleModelFactory.add_text(visual, "ЖЕДЕЛ ЖӘРДЕМ", Vector3(sx * 1.012, 0.86, 0.75), 90.0 * side, 0.20, red_m)
				VehicleModelFactory.add_text(visual, "103", Vector3(0, 1.02, -2.66), 180.0, 0.20, red_m)
				_add_emergency_bar(bot, visual, Vector3(0, 2.34, -0.72))
			else:
				for side in [-1.0, 1.0]:
					VehicleModelFactory.add_text(visual, "ЖҮК ТАСЫМАЛЫ", Vector3(side * (w * 0.5 + 0.006), 1.50, 1.72), 90.0 * side, 0.20, _mat(Color(0.05, 0.32, 0.68), 0.5))

		VehicleType.DUMP_TRUCK:
			w = 2.35; l = 6.60; wheel_r = 0.50; steel_rims = true
			wheels_z = [-2.10, 1.25, 2.38]
			_build_dump_truck(visual, w, wheels_z, paint_m, glass_m, dark_m)

		VehicleType.ALMATY_BUS:
			w = 2.42; l = 9.80; wheel_r = 0.47; steel_rims = true
			wheels_z = [-3.10, 2.85]
			_build_bus(visual, w, l, wheels_z, paint_m, glass_m, dark_m)

	if car_shape != "":
		# Тот же процедурный кузов, что и у машины игрока (перед у трафика — это -Z)
		body = Node3D.new()
		body.rotation_degrees.y = 180.0
		body.position.y = 0.15 if car_shape != "suv" else 0.17
		body.scale.y = car_scale_y
		visual.add_child(body)
		var is_police := v_type == VehicleType.POLICE_102
		VehicleModelFactory.build_sedan_body(body, paint_col, l, w, is_police, Color(0.08, 0.34, 0.82), false, car_shape, 1)
		wheels_z = [-1.35 * l / 4.48, 1.35 * l / 4.48]
		if v_type == VehicleType.TAXI_ALMATY:
			var ink := _mat(Color(0.05, 0.05, 0.06), 0.5)
			var lamp_m := _mat(Color(0.98, 0.86, 0.30), 0.4)
			lamp_m.emission_enabled = true
			lamp_m.emission = Color(1.0, 0.80, 0.2)
			lamp_m.emission_energy_multiplier = 1.6 if GameSettings.is_dark_time() else 0.25
			_box(visual, Vector3(0, 1.735, 0.25), Vector3(0.58, 0.17, 0.20), lamp_m)
			_box(visual, Vector3(0, 1.655, 0.25), Vector3(0.62, 0.03, 0.24), ink)
			VehicleModelFactory.add_text(visual, "TAXI", Vector3(0, 1.735, 0.146), 180.0, 0.135, ink)
			VehicleModelFactory.add_text(visual, "TAXI", Vector3(0, 1.735, 0.354), 0.0, 0.135, ink)
			# шашечки вдоль дверей
			for side in [-1.0, 1.0]:
				for k in range(22):
					_box(visual, Vector3(side * (w * 0.5 + 0.001), 0.90 + (0.035 if k % 2 == 0 else -0.035), -1.05 + 0.1 * k), Vector3(0.008, 0.07, 0.1), ink)
		elif is_police:
			var blue := _mat(Color(0.06, 0.25, 0.68), 0.4)
			for side in [-1.0, 1.0]:
				VehicleModelFactory.add_text(visual, "ПОЛИЦИЯ", Vector3(side * (w * 0.5 + 0.004), 0.66, 0.1), 90.0 * side, 0.22, blue)
			_add_emergency_bar(bot, visual, Vector3(0, 1.72, 0.3))

	# Колёса: шина, диск, спицы
	var tire_w := 0.22 if car_shape != "" else 0.30
	for sx in [-(w * 0.5 - tire_w * 0.5 - 0.01), w * 0.5 - tire_w * 0.5 - 0.01]:
		for wz in wheels_z:
			VehicleModelFactory.add_wheel(visual, Vector3(sx, wheel_r, wz), wheel_r, tire_w, steel_rims)

	# Фары (перед — это -Z в PathFollow3D!)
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

	var tail_y := 0.70
	for side in [-1.0, 1.0]:
		match car_shape:
			"sedan":
				_box(visual, Vector3(side * w * 0.34, 0.95, l * 0.5 + 0.01), Vector3(0.34, 0.09, 0.05), brake_m)
				tail_y = 0.95
			"hatch", "suv":
				tail_y = 0.15 + 0.92 * car_scale_y
				_box(visual, Vector3(side * w * 0.37, tail_y + 0.03, l * 0.489 + 0.045), Vector3(0.17, 0.12, 0.03), brake_m)
			_:
				var bus := v_type == VehicleType.ALMATY_BUS
				var hy := 0.72 if v_type != VehicleType.DUMP_TRUCK else 0.86
				_box(visual, Vector3(side * w * 0.38, hy, -l * 0.5 - 0.012), Vector3(0.30, 0.17, 0.05), head_m)
				_box(visual, Vector3(side * w * 0.38, hy - 0.16, -l * 0.5 - 0.008), Vector3(0.16, 0.09, 0.04), head_m)
				tail_y = 1.02 if not bus else 0.95
				if v_type == VehicleType.DUMP_TRUCK:
					tail_y = 0.62
				_box(visual, Vector3(side * w * 0.43, tail_y, l * 0.5 + 0.02), Vector3(0.14, 0.34 if v_type != VehicleType.DUMP_TRUCK else 0.12, 0.04), brake_m)

	# Указатели поворота ИИ-трафика (в PathFollow3D: -Z вперед, +X справа, -X слева)
	var blk_m := StandardMaterial3D.new()
	blk_m.albedo_color = Color(1.0, 0.58, 0.05)
	blk_m.emission_enabled = true
	blk_m.emission = Color(1.0, 0.58, 0.05)
	blk_m.emission_energy_multiplier = 3.2

	var left_blk := Node3D.new()
	visual.add_child(left_blk)
	_box(left_blk, Vector3(-w * 0.46, 0.70, -l * 0.5 - 0.0), Vector3(0.12, 0.10, 0.10), blk_m)
	_box(left_blk, Vector3(-w * 0.45, tail_y - 0.02, l * 0.5 + 0.03), Vector3(0.14, 0.10, 0.06), blk_m)
	left_blk.visible = false
	bot.left_blinker_node = left_blk

	var right_blk := Node3D.new()
	visual.add_child(right_blk)
	_box(right_blk, Vector3(w * 0.46, 0.70, -l * 0.5 - 0.0), Vector3(0.12, 0.10, 0.10), blk_m)
	_box(right_blk, Vector3(w * 0.45, tail_y - 0.02, l * 0.5 + 0.03), Vector3(0.14, 0.10, 0.06), blk_m)
	right_blk.visible = false
	bot.right_blinker_node = right_blk

	# v8.7: кузов, колёса, стёкла — одной сеткой (поворотники и мигалки остаются отдельно)
	if body:
		VehicleModelFactory.bake_overrides(body)
		StaticMeshMerger.merge_direct(body, 220.0)
	StaticMeshMerger.merge_direct(visual, 220.0)
	return l

# Наклонная прямоугольная панель (стекло, решётка) между двумя точками бокового профиля (z, y)
static func _slab(parent: Node3D, a: Vector2, b: Vector2, hw_a: float, hw_b: float, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := (b - a).normalized()
	var n := Vector3(0, d.x, -d.y)
	if n.z * signf(a.x) < 0.0:
		n = -n
	var p := [Vector3(-hw_a, a.y, a.x), Vector3(hw_a, a.y, a.x), Vector3(hw_b, b.y, b.x), Vector3(-hw_b, b.y, b.x)]
	VehicleModelFactory._tri(st, p[0], p[1], p[2], n, n, n)
	VehicleModelFactory._tri(st, p[0], p[2], p[3], n, n, n)
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	parent.add_child(mi)

# Плоская боковая панель на обоих бортах (side = 0) или на одном (±1)
static func _side(parent: Node3D, z0: float, z1: float, y0: float, y1: float, half_w: float, m: Material, side: float = 0.0) -> void:
	for s in [-1.0, 1.0]:
		if side == 0.0 or side == s:
			_box(parent, Vector3(s * half_w, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(0.012, y1 - y0, absf(z1 - z0)), m)

static func _hull(parent: Node3D, top: PackedVector2Array, wheels_z: Array, arch_r: float, wheel_y: float, half_w: Callable, bevel: float, paint: Material, dark: Material, smooth: int = 1) -> void:
	var prof := VehicleModelFactory._chaikin(top, smooth)
	for z in wheels_z:
		VehicleModelFactory._append_arch(prof, z, wheel_y, arch_r, top[0].y)
	var in_arch := func(m: Vector2) -> bool:
		for z in wheels_z:
			if m.distance_to(Vector2(z, wheel_y)) < arch_r + 0.015:
				return true
		return false
	var mesh := VehicleModelFactory._extrude_profile(prof, half_w, bevel, 3, in_arch)
	mesh.surface_set_material(0, paint)
	if mesh.get_surface_count() > 1:
		mesh.surface_set_material(1, dark)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	parent.add_child(mi)

static func _mirrors(parent: Node3D, half_w: float, y: float, z: float, m: Material) -> void:
	for side in [-1.0, 1.0]:
		_box(parent, Vector3(side * (half_w + 0.10), y + 0.16, z), Vector3(0.22, 0.03, 0.03), m)
		_box(parent, Vector3(side * (half_w + 0.19), y, z), Vector3(0.13, 0.34, 0.07), m)

# Цельнометаллический фургон (силуэт «Газель Next»): капот, наклонное лобовое, сдвижная дверь
static func _build_van(v: Node3D, w: float, wheels_z: Array, paint: Material, glass: Material, dark: Material) -> void:
	var hw := w * 0.5
	var top := PackedVector2Array([
		Vector2(2.70, 0.34), Vector2(2.72, 2.12), Vector2(2.60, 2.25), Vector2(-0.70, 2.22), Vector2(-1.12, 2.12),
		Vector2(-1.95, 1.24), Vector2(-2.45, 1.08), Vector2(-2.66, 0.92), Vector2(-2.72, 0.62), Vector2(-2.68, 0.34)])
	var hwf := func(y: float, z: float) -> float:
		return hw - maxf(0.0, y - 1.2) * 0.07 - maxf(0.0, -z - 1.9) * 0.10
	_hull(v, top, wheels_z, 0.50, 0.38, hwf, 0.08, paint, dark, 1)
	_slab(v, Vector2(-1.95, 1.29), Vector2(-1.21, 2.075), 0.86, 0.80, glass)
	var win := PackedVector2Array([Vector2(-1.62, 1.27), Vector2(-0.98, 1.95), Vector2(-0.52, 1.97), Vector2(-0.52, 1.27)])
	var mi := MeshInstance3D.new()
	var pm := VehicleModelFactory._side_panels(win, func(y: float, z: float) -> float: return float(hwf.call(y, z)) + 0.006)
	pm.surface_set_material(0, glass)
	mi.mesh = pm
	v.add_child(mi)
	# швы дверей, молдинги, ручки
	for z in [-0.44, 0.78]:
		_side(v, z, z + 0.012, 0.5, 2.0, hw - 0.02, dark)
	_side(v, -1.1, 2.6, 0.62, 0.72, hw + 0.002, dark)
	_side(v, -0.62, -0.50, 1.12, 1.16, hw + 0.01, dark)
	_side(v, 0.62, 0.74, 1.12, 1.16, hw + 0.01, dark)
	_box(v, Vector3(0, 0.80, -2.70), Vector3(1.05, 0.20, 0.06), dark)
	_box(v, Vector3(0, 0.42, -2.70), Vector3(1.86, 0.20, 0.10), dark)
	_box(v, Vector3(0, 0.40, 2.72), Vector3(1.90, 0.16, 0.12), dark)
	# задние распашные двери
	_box(v, Vector3(0, 1.30, 2.722), Vector3(0.015, 1.65, 0.012), dark)
	for sx in [-0.46, 0.46]:
		_box(v, Vector3(sx, 1.72, 2.722), Vector3(0.62, 0.48, 0.012), glass)
	_mirrors(v, hw - 0.06, 1.42, -1.62, dark)
	VehicleModelFactory.add_plate(v, Vector3(0, 0.44, -2.76), 180.0)
	VehicleModelFactory.add_plate(v, Vector3(0, 0.62, 2.735), 0.0)

# Самосвал: кабина, рама, кузов со рёбрами и щебнем
static func _build_dump_truck(v: Node3D, w: float, wheels_z: Array, paint: Material, glass: Material, dark: Material) -> void:
	var hw := w * 0.5
	var cab := PackedVector2Array([
		Vector2(-1.12, 0.66), Vector2(-1.12, 2.52), Vector2(-1.35, 2.68), Vector2(-2.85, 2.64), Vector2(-3.12, 2.46),
		Vector2(-3.24, 1.55), Vector2(-3.29, 1.10), Vector2(-3.29, 0.66)])
	_hull(v, cab, [wheels_z[0]], 0.62, 0.50, func(y: float, _z: float) -> float: return hw * 0.97 - maxf(0.0, y - 1.5) * 0.05, 0.08, paint, dark, 1)
	_slab(v, Vector2(-3.255, 1.62), Vector2(-3.155, 2.36), 1.0, 0.95, glass)
	_side(v, -2.92, -1.75, 1.60, 2.32, hw * 0.97 + 0.002, glass)
	_side(v, -1.66, -1.65, 0.85, 2.4, hw * 0.97, dark)
	_box(v, Vector3(0, 1.22, -3.30), Vector3(1.5, 0.46, 0.05), dark)
	for k in range(4):
		_box(v, Vector3(0, 1.06 + 0.11 * k, -3.33), Vector3(1.4, 0.025, 0.02), paint)
	_box(v, Vector3(0, 0.62, -3.27), Vector3(w * 0.98, 0.30, 0.16), dark)
	_box(v, Vector3(0, 2.72, -2.98), Vector3(1.9, 0.05, 0.34), dark)
	_mirrors(v, hw * 0.97, 1.92, -3.05, dark)
	# рама, бак, брызговики
	_box(v, Vector3(0, 0.80, 1.0), Vector3(0.90, 0.24, 4.6), dark)
	var steel := _mat(Color(0.55, 0.57, 0.60), 0.45, 0.4)
	_box(v, Vector3(-hw + 0.30, 0.74, -0.30), Vector3(0.52, 0.46, 0.95), steel)
	_box(v, Vector3(hw - 0.28, 0.74, -0.30), Vector3(0.46, 0.40, 0.70), dark)
	# кузов: дно, борта, козырёк над кабиной, рёбра жёсткости
	_box(v, Vector3(0, 1.06, 1.18), Vector3(w, 0.14, 4.15), paint)
	_box(v, Vector3(0, 1.62, -0.88), Vector3(w, 1.10, 0.08), paint)
	_box(v, Vector3(0, 2.76, -1.55), Vector3(w * 0.98, 0.06, 1.3), paint).rotation_degrees.x = 3.0
	_box(v, Vector3(0, 2.45, -0.90), Vector3(w, 0.62, 0.08), paint)
	_box(v, Vector3(0, 1.55, 3.24), Vector3(w * 0.97, 0.90, 0.08), paint)
	for side in [-1.0, 1.0]:
		_box(v, Vector3(side * (hw - 0.03), 1.62, 1.18), Vector3(0.06, 1.05, 4.15), paint)
		_box(v, Vector3(side * hw, 2.15, 1.18), Vector3(0.10, 0.08, 4.18), paint)
		for k in range(6):
			_box(v, Vector3(side * (hw + 0.02), 1.60, -0.72 + 0.76 * k), Vector3(0.05, 0.98, 0.09), paint)
		_box(v, Vector3(side * (hw - 0.17), 0.62, 3.05), Vector3(0.32, 0.42, 0.02), dark)
	var gravel := _mat(Color(0.47, 0.44, 0.40), 0.95)
	for k in range(9):
		var gx := -0.7 + 0.7 * float(k % 3)
		var gz := -0.1 + 1.25 * float(k / 3)
		_ball(v, Vector3(gx, 1.85, gz), Vector3(0.62, 0.42 + 0.07 * float((k * 7) % 3), 0.85), gravel)
	VehicleModelFactory.add_plate(v, Vector3(0, 0.60, -3.36), 180.0)
	VehicleModelFactory.add_plate(v, Vector3(0, 0.78, 3.31), 0.0)

# Городской низкопольный автобус Алматы: сплошное остекление, три двери справа, табло маршрута
static func _build_bus(v: Node3D, w: float, l: float, wheels_z: Array, paint: Material, glass: Material, dark: Material) -> void:
	var hw := w * 0.5
	var hl := l * 0.5
	var top := PackedVector2Array([
		Vector2(hl - 0.02, 0.30), Vector2(hl, 2.62), Vector2(hl - 0.18, 2.88), Vector2(-hl + 0.30, 2.88),
		Vector2(-hl + 0.06, 2.70), Vector2(-hl, 1.05), Vector2(-hl + 0.02, 0.30)])
	_hull(v, top, wheels_z, 0.60, 0.47, func(y: float, _z: float) -> float: return hw - maxf(0.0, y - 2.2) * 0.08, 0.09, paint, dark, 1)
	var white := _mat(Color(0.94, 0.95, 0.96), 0.35)
	var amber := _mat(Color(1.0, 0.62, 0.08), 0.5)
	amber.emission_enabled = true
	amber.emission = Color(1.0, 0.55, 0.05)
	amber.emission_energy_multiplier = 1.5
	var side_w := hw + 0.003
	_side(v, -hl + 0.42, hl - 0.35, 1.18, 2.34, side_w, glass)
	for k in range(6):
		var pz := -hl + 1.55 + 1.42 * float(k)
		_side(v, pz, pz + 0.07, 1.18, 2.34, side_w + 0.004, dark)
		_side(v, pz + 0.10, pz + 1.36, 1.98, 2.0, side_w + 0.004, dark)
	_side(v, -hl + 0.25, hl - 0.2, 0.98, 1.10, side_w, white)
	_side(v, -hl + 0.6, hl - 0.6, 2.46, 2.52, side_w - 0.01, white)
	# двери на правом борту (+X)
	for dz in [-hl + 0.98, -0.15, hl - 1.15]:
		_side(v, dz - 0.62, dz + 0.62, 0.42, 2.38, side_w + 0.008, dark, 1.0)
		_side(v, dz - 0.56, dz - 0.03, 0.55, 2.30, side_w + 0.014, glass, 1.0)
		_side(v, dz + 0.03, dz + 0.56, 0.55, 2.30, side_w + 0.014, glass, 1.0)
	# нос: панорамное стекло, табло, бампер, дворники
	_slab(v, Vector2(-hl - 0.012, 1.02), Vector2(-hl + 0.030, 2.30), 1.10, 1.06, glass)
	_slab(v, Vector2(-hl + 0.022, 2.32), Vector2(-hl + 0.050, 2.66), 1.05, 1.0, dark)
	VehicleModelFactory.add_text(v, "12  АЛАТАУ", Vector3(0, 2.48, -hl + 0.018), 180.0, 0.24, amber)
	VehicleModelFactory.add_text(v, "12", Vector3(hw + 0.02, 2.16, -hl + 2.35), 90.0, 0.22, amber)
	_box(v, Vector3(0, 0.46, -hl - 0.01), Vector3(w * 0.96, 0.20, 0.08), dark)
	for sx in [-0.42, 0.42]:
		_box(v, Vector3(sx, 1.12, -hl - 0.035), Vector3(0.72, 0.02, 0.02), dark).rotation_degrees.z = 8.0
	for side in [-1.0, 1.0]:
		_box(v, Vector3(side * (hw + 0.10), 2.42, -hl - 0.10), Vector3(0.05, 0.05, 0.34), dark)
		_box(v, Vector3(side * (hw + 0.10), 2.10, -hl - 0.24), Vector3(0.20, 0.50, 0.08), dark)
	# корма: окно, люк двигателя, номер маршрута
	_box(v, Vector3(0, 1.86, hl + 0.004), Vector3(1.9, 0.78, 0.012), glass)
	_box(v, Vector3(0, 0.98, hl + 0.004), Vector3(1.5, 0.52, 0.012), dark)
	VehicleModelFactory.add_text(v, "12", Vector3(0.62, 2.05, hl + 0.014), 0.0, 0.26, amber)
	_box(v, Vector3(0, 0.46, hl + 0.01), Vector3(w * 0.96, 0.18, 0.08), dark)
	# крыша: кондиционер и люки
	_box(v, Vector3(0, 2.98, -1.3), Vector3(1.7, 0.24, 2.4), white)
	_box(v, Vector3(0, 2.95, 2.0), Vector3(1.5, 0.16, 1.5), white)
	VehicleModelFactory.add_plate(v, Vector3(0, 0.62, -hl - 0.03), 180.0)
	VehicleModelFactory.add_plate(v, Vector3(0, 0.66, hl + 0.02), 0.0)

static func _ball(parent: Node3D, pos: Vector3, radii: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 9
	sm.rings = 5
	sm.material = m
	mi.mesh = sm
	mi.position = pos
	mi.scale = radii
	parent.add_child(mi)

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
