class_name DostykHillBuilder
extends Node3D

const LANE_WIDTH := 3.75

# Строит 2-ступенчатый рельефный подъем вверх по пр. Достык (от перекрестка Сатпаева/Достык на юг к Медеу)
static func build_dostyk_hill_route(parent: Node3D, start_origin: Vector3, instructor: DrivingInstructor) -> Dictionary:
	var root := Node3D.new()
	root.name = "DostykHill_MedeuRoute"
	parent.add_child(root)

	# 1. Нижний подъем пр. Достык (длина 68 м, уклон 7.5°, подъем +8.88 м)
	var pitch_1 := 7.5
	var len_1 := 68.0
	var seg_1 := _build_sloped_road_segment(
		root,
		"Dostyk_Uphill_Lower",
		"пр. Достык (Подъем 7.5° → Медеу)",
		start_origin,
		pitch_1,
		len_1,
		true,
		50.0,
		true
	)

	var end_1 := start_origin + Vector3(0.0, len_1 * sin(deg_to_rad(pitch_1)), len_1 * cos(deg_to_rad(pitch_1)))

	# 2. Перекресток-площадка на склоне (пр. Достык / пр. Аль-Фараби)
	var mid_len := 18.0
	var mid_origin := end_1 + Vector3(0.0, 0.0, mid_len * 0.5)
	_build_flat_platform(root, "Dostyk_AlFarabi_Junction", mid_origin, LANE_WIDTH * 4.0, mid_len)

	# Триггер проверки остановки и безоткатного трогания на светофоре в горку
	var slope_check := EstakadaTrigger.new()
	slope_check.name = "DostykSlopeStopTrigger"
	slope_check.exercise_id = "DOSTYK_SLOPE_STOP"
	slope_check.exercise_name = "Остановка на подъеме Достык"
	slope_check.position = end_1 + Vector3(-LANE_WIDTH, 1.2, -7.5)
	root.add_child(slope_check)
	var sc_col := CollisionShape3D.new()
	var sc_box := BoxShape3D.new()
	sc_box.size = Vector3(LANE_WIDTH * 2.0, 2.2, 6.0)
	sc_col.shape = sc_box
	slope_check.add_child(sc_col)

	# 3. Верхний подъем пр. Достык к смотровой площадке «Медеу» (длина 58 м, уклон 6.0°)
	var start_2 := end_1 + Vector3(0.0, 0.0, mid_len)
	var pitch_2 := 6.0
	var len_2 := 58.0
	var seg_2 := _build_sloped_road_segment(
		root,
		"Dostyk_Uphill_Upper",
		"пр. Достык (Верхний подъем → Медеу)",
		start_2,
		pitch_2,
		len_2,
		false,
		50.0,
		false
	)

	var end_2 := start_2 + Vector3(0.0, len_2 * sin(deg_to_rad(pitch_2)), len_2 * cos(deg_to_rad(pitch_2)))

	# 4. Верхняя смотровая / разворотная площадка «Медеу» (30 x 30 м)
	var top_center := end_2 + Vector3(0.0, 0.0, 15.0)
	_build_flat_platform(root, "Medeu_Summit_Turnaround", top_center, 30.0, 30.0)
	RoadSignFactory.spawn_sign(root, top_center + Vector3(-12.0, 0.0, 0.0), RoadSignFactory.SignType.ROUNDABOUT_4_3)

	# Финишный триггер прохождения подъема пр. Достык
	var summit_zone := ParkingBoxTrigger.new()
	summit_zone.exercise_id = "DOSTYK_SUMMIT"
	summit_zone.exercise_name = "Подъем по пр. Достык (Медеу)"
	summit_zone.require_reverse = false
	summit_zone.position = top_center + Vector3(0.0, 1.0, 0.0)
	root.add_child(summit_zone)
	var sz_col := CollisionShape3D.new()
	var sz_box := BoxShape3D.new()
	sz_box.size = Vector3(24.0, 2.5, 24.0)
	sz_col.shape = sz_box
	summit_zone.add_child(sz_col)

	# Соединяем сплайны подъема
	seg_1["left"].next_lanes = [seg_2["left"]]
	seg_1["right"].next_lanes = [seg_2["right"]]

	return {
		"root": root,
		"seg_1": seg_1,
		"seg_2": seg_2,
		"stop_line": seg_1["stop_line"],
		"lamp": seg_1["lamp"]
	}

static func _build_sloped_road_segment(
	parent: Node3D,
	seg_name: String,
	street_title: String,
	start_pos: Vector3,
	pitch_deg: float,
	length: float,
	has_bus_lane: bool,
	speed_limit: float,
	with_traffic_light: bool
) -> Dictionary:
	# Корневой узел привязан к началу подъема; поворот вокруг X на -pitch_deg направляет локальный +Z вверх в гору!
	var ramp := Node3D.new()
	ramp.name = seg_name
	ramp.position = start_pos
	ramp.rotation_degrees.x = -pitch_deg
	parent.add_child(ramp)

	var total_width := LANE_WIDTH * 4.0

	# Асфальт + физический коллайдер
	var sb := StaticBody3D.new()
	ramp.add_child(sb)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(total_width, 0.4, length)
	col.shape = box
	col.position = Vector3(0.0, -0.2, length * 0.5)
	sb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(total_width, 0.08, length)
	var mat := StandardMaterial3D.new()
	match GameSettings.weather_mode:
		GameSettings.WeatherMode.RAIN:
			mat.albedo_color = Color(0.09, 0.10, 0.12)
			mat.roughness = 0.22
		GameSettings.WeatherMode.WINTER_ICE:
			mat.albedo_color = Color(0.58, 0.64, 0.72)
			mat.roughness = 0.28
		_:
			mat.albedo_color = Color(0.16, 0.17, 0.19)
			mat.roughness = 0.85
	bm.material = mat
	mi.mesh = bm
	mi.position = Vector3(0.0, -0.04, length * 0.5)
	ramp.add_child(mi)

	# Двойная сплошная и разметка полос
	_line(ramp, Vector3(-0.18, 0.015, length * 0.5), 0.14, length, Color(0.95, 0.85, 0.2))
	_line(ramp, Vector3(0.18, 0.015, length * 0.5), 0.14, length, Color(0.95, 0.85, 0.2))
	if has_bus_lane:
		_line(ramp, Vector3(-LANE_WIDTH, 0.018, length * 0.5), 0.24, length, Color(1.0, 0.65, 0.0))

	# Бордюры + арыки вдоль склона + фонари освещения
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color(0.56, 0.58, 0.60)
	for side in [-1.0, 1.0]:
		var curb := StaticBody3D.new()
		curb.add_to_group("obstacles")
		ramp.add_child(curb)
		var c_col := CollisionShape3D.new()
		var c_box := BoxShape3D.new()
		c_box.size = Vector3(0.4, 0.26, length)
		c_col.shape = c_box
		c_col.position = Vector3(side * (total_width * 0.5 + 0.2), 0.13, length * 0.5)
		curb.add_child(c_col)
		var c_mi := MeshInstance3D.new()
		var c_bm := BoxMesh.new()
		c_bm.size = c_box.size
		c_bm.material = curb_mat
		c_mi.mesh = c_bm
		c_mi.position = c_col.position
		curb.add_child(c_mi)

		# Ночные фонари на подъеме
		for z_lamp in [14.0, 34.0, 54.0]:
			if z_lamp < length - 4.0:
				RoadTileGenerator.spawn_single_lamp(ramp, Vector3(side * (total_width * 0.5 + 0.9), 0.0, z_lamp), side, z_lamp == 34.0)

	# Полосы движения (при движении на юг +Z правая сторона — это -X!)
	var right_up := _make_lane(
		ramp, seg_name + "_right_up", street_title,
		Vector3(-LANE_WIDTH * 1.5, 0.06, 0.0), Vector3(-LANE_WIDTH * 1.5, 0.06, length),
		LanePath.LaneType.BUS_LANE if has_bus_lane else LanePath.LaneType.REGULAR,
		LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.RIGHT, speed_limit, true
	)
	var left_up := _make_lane(
		ramp, seg_name + "_left_up", street_title,
		Vector3(-LANE_WIDTH * 0.5, 0.06, 0.0), Vector3(-LANE_WIDTH * 0.5, 0.06, length),
		LanePath.LaneType.REGULAR,
		LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.LEFT, speed_limit, false
	)
	var down_1 := _make_lane(
		ramp, seg_name + "_down_1", street_title,
		Vector3(LANE_WIDTH * 0.5, 0.06, length), Vector3(LANE_WIDTH * 0.5, 0.06, 0.0),
		LanePath.LaneType.ONCOMING, LanePath.TurnDirection.STRAIGHT, speed_limit, false
	)
	var down_2 := _make_lane(
		ramp, seg_name + "_down_2", street_title,
		Vector3(LANE_WIDTH * 1.5, 0.06, length), Vector3(LANE_WIDTH * 1.5, 0.06, 0.0),
		LanePath.LaneType.ONCOMING, LanePath.TurnDirection.STRAIGHT, speed_limit, false
	)
	right_up.parallel_lanes = [left_up]
	left_up.parallel_lanes = [right_up]

	# Знак крутого подъема (1.14) и Bus Lane на старте подъема
	RoadSignFactory.spawn_sign(ramp, Vector3(-total_width * 0.5 - 0.9, 0.0, 6.0), RoadSignFactory.SignType.STEEP_HILL_1_14)

	var stop_trigger: StopLineTrigger = null
	var lamp_mesh: MeshInstance3D = null
	if with_traffic_light:
		var stop_z := length - 4.0
		_line(ramp, Vector3(-LANE_WIDTH, 0.02, stop_z), LANE_WIDTH * 2.0, 0.45, Color.WHITE)
		stop_trigger = StopLineTrigger.new()
		stop_trigger.position = Vector3(-LANE_WIDTH, 0.6, stop_z)
		ramp.add_child(stop_trigger)
		var st_col := CollisionShape3D.new()
		var st_box := BoxShape3D.new()
		st_box.size = Vector3(LANE_WIDTH * 2.0, 1.8, 0.7)
		st_col.shape = st_box
		stop_trigger.add_child(st_col)
		lamp_mesh = RoadTileGenerator.create_traffic_light_pole(ramp, Vector3(-total_width * 0.5 - 0.85, 0.0, stop_z))

	return {
		"root": ramp,
		"right": right_up,
		"left": left_up,
		"oncoming": [down_1, down_2],
		"stop_line": stop_trigger,
		"lamp": lamp_mesh
	}

static func _build_flat_platform(parent: Node3D, pname: String, center: Vector3, width: float, length: float) -> void:
	var sb := StaticBody3D.new()
	sb.name = pname
	sb.position = center
	parent.add_child(sb)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.4, length)
	col.shape = box
	col.position.y = -0.2
	sb.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.08, length)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.17, 0.19)
	bm.material = mat
	mi.mesh = bm
	mi.position.y = -0.04
	sb.add_child(mi)

static func _line(parent: Node3D, pos: Vector3, w: float, l: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 0.02, l)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)

static func _make_lane(parent: Node3D, id: String, title: String, p0: Vector3, p1: Vector3, ltype: LanePath.LaneType, turns: int, spd: float, rightmost: bool) -> LanePath:
	var lane := LanePath.new()
	lane.name = id
	lane.lane_id = id
	lane.street_name = title
	lane.lane_type = ltype
	lane.allowed_turns = turns
	lane.speed_limit_kmh = spd
	lane.is_rightmost_curb_lane = rightmost
	lane.add_to_group("lanes")
	var c := Curve3D.new()
	c.add_point(p0)
	c.add_point(p1)
	lane.curve = c
	parent.add_child(lane)
	return lane
