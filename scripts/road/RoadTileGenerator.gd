class_name RoadTileGenerator
extends Node3D

const LANE_WIDTH := 3.75

# v8.11: улица двусторонняя. Каждое направление — своя половина (узел, повёрнутый на 180° для встречного):
# полосы, стоп-линия, светофор, «зебра», стрелы и знаки. Раньше ехать можно было только в одну сторону.
# opts: back_control — чем регулируется дальний конец встречного направления; turns / back_turns — [правая, левая]
# полоса: разрешённые направления; back_crosswalk — «зебра» на встречном конце.
static func build_straight_road(
	parent: Node3D,
	tile_name: String,
	street_title: String,
	origin: Vector3,
	yaw_deg: float,
	length: float = 80.0,
	has_bus_lane: bool = false,
	speed_limit: float = 60.0,
	stop_control: StopLineTrigger.ControlType = StopLineTrigger.ControlType.TRAFFIC_LIGHT,
	has_crosswalk: bool = true,
	has_parallel_parking_bay: bool = false,
	opts: Dictionary = {}
) -> Dictionary:
	var root := Node3D.new()
	root.name = tile_name
	root.position = origin
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var total_width := LANE_WIDTH * 4.0
	_create_asphalt_and_collision(root, total_width, length)
	_create_curbs_and_aryks(root, total_width, length, has_parallel_parking_bay)
	_create_street_lamps(root, total_width, length)

	# Двойная сплошная 1.3 — в Казахстане постоянная разметка белая (жёлтая — только временная)
	# v8.10: у перекрёстка разметка обрывается у стоп-линии, а не идёт поперёк «зебры»
	var mark_len := length - 9.0
	var drill: String = opts.get("drill", "")
	var center := [[0.0, mark_len]] # [середина, длина] отрезков осевой
	if drill == "crossing": # у «зебры» между перекрёстками осевая прерывается
		var gap := CityMap.MID_CROSSING_Z
		var n := gap - 1.7 + mark_len * 0.5
		var s := mark_len * 0.5 - gap - 1.7
		center = [[gap - 1.7 - n * 0.5, n], [gap + 1.7 + s * 0.5, s]]
	for c in center:
		for x in [-0.18, 0.18]:
			_create_marking_line(root, Vector3(x, 0.015, c[0]), 0.12, c[1], Color(0.96, 0.96, 0.94))
	# Сплошная по краю проезжей части (1.2)
	_create_marking_line(root, Vector3(total_width * 0.5 - 0.25, 0.015, 0.0), 0.12, length, Color(0.96, 0.96, 0.94))
	_create_marking_line(root, Vector3(-total_width * 0.5 + 0.25, 0.015, 0.0), 0.12, length, Color(0.96, 0.96, 0.94))
	_create_roadside_trees(root, total_width, length, has_bus_lane, has_parallel_parking_bay)
	_create_dashed_line(root, LANE_WIDTH, length, Color.WHITE)
	_create_dashed_line(root, -LANE_WIDTH, length, Color.WHITE)

	if has_parallel_parking_bay:
		_build_recessed_parallel_parking(root, total_width * 0.5, 0.0)

	var main := _build_direction(root, tile_name, street_title, length, has_bus_lane, speed_limit, stop_control,
		has_crosswalk, has_parallel_parking_bay, opts.get("turns", DEFAULT_TURNS))
	var back_half := Node3D.new()
	back_half.name = "Back"
	back_half.rotation_degrees.y = 180.0
	root.add_child(back_half)
	var back := _build_direction(back_half, tile_name + "_back", street_title, length, has_bus_lane, speed_limit,
		opts.get("back_control", stop_control), opts.get("back_crosswalk", has_crosswalk), false, opts.get("back_turns", DEFAULT_TURNS))

	StreetDetailFactory.dress_street(root, total_width, length, has_parallel_parking_bay)
	main["mid_crosswalk"] = StreetDrillBuilder.build(root, back_half, drill, total_width)

	main["root"] = root
	main["back"] = back
	back["root"] = back_half
	back["back"] = main
	main["oncoming"] = [back["left"], back["right"]]
	return main

const DEFAULT_TURNS := [
	LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.RIGHT,
	LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.LEFT | LanePath.TurnDirection.U_TURN
]

# Половина улицы: движение от локального +Z к −Z, правая сторона — +X
static func _build_direction(half: Node3D, tile_name: String, street_title: String, length: float, has_bus_lane: bool,
		speed_limit: float, stop_control: StopLineTrigger.ControlType, has_crosswalk: bool, has_parking: bool, turns: Array) -> Dictionary:
	var total_width := LANE_WIDTH * 4.0
	var right_lane := _create_lane(half, tile_name + "_right", street_title,
		Vector3(LANE_WIDTH * 1.5, 0.05, length * 0.5), Vector3(LANE_WIDTH * 1.5, 0.05, -length * 0.5),
		LanePath.LaneType.BUS_LANE if has_bus_lane else LanePath.LaneType.REGULAR, turns[0], speed_limit, true)
	var left_lane := _create_lane(half, tile_name + "_left", street_title,
		Vector3(LANE_WIDTH * 0.5, 0.05, length * 0.5), Vector3(LANE_WIDTH * 0.5, 0.05, -length * 0.5),
		LanePath.LaneType.REGULAR, turns[1], speed_limit, false)
	right_lane.parallel_lanes = [left_lane]
	left_lane.parallel_lanes = [right_lane]

	if has_bus_lane:
		_create_marking_line(half, Vector3(LANE_WIDTH, 0.018, 0.0), 0.25, length - 9.0, Color(1.0, 0.65, 0.0))
		RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 1.0, 0.0, length * 0.35), RoadSignFactory.SignType.BUS_LANE_5_9, true)
		AlmatyArchitectureFactory.spawn_bus_stop(half, Vector3(total_width * 0.5 + 1.8, 0.05, 8.0))
	if speed_limit <= 40.0:
		RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 1.0, 0.0, length * 0.28), RoadSignFactory.SignType.SPEED_40)
	elif speed_limit <= 50.0:
		RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 1.0, 0.0, length * 0.28), RoadSignFactory.SignType.SPEED_50)
	elif speed_limit >= 80.0:
		RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 1.0, 0.0, length * 0.28), RoadSignFactory.SignType.SPEED_80)

	var stop_z := -length * 0.5 + 4.5
	var stop_trigger: StopLineTrigger = null
	var signal_node: TrafficSignal3D = null
	match stop_control:
		StopLineTrigger.ControlType.TRAFFIC_LIGHT:
			stop_trigger = _create_stop_line(half, Vector3(LANE_WIDTH, 0.5, stop_z), LANE_WIDTH * 2.0, stop_control)
			# дублёр — за перекрёстком: 4,5 м до края улицы + 15 м перекрёсток + 1,4 м
			signal_node = TrafficSignal3D.create(half, Vector3(total_width * 0.5 + 1.3, 0.0, stop_z), 0.0, -20.9, total_width if has_crosswalk else 0.0)
		StopLineTrigger.ControlType.STOP_SIGN:
			stop_trigger = _create_stop_line(half, Vector3(LANE_WIDTH, 0.5, stop_z), LANE_WIDTH * 2.0, stop_control)
			RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 0.9, 0.0, stop_z), RoadSignFactory.SignType.STOP_2_5)
		StopLineTrigger.ControlType.MAIN_ROAD:
			RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 0.9, 0.0, stop_z), RoadSignFactory.SignType.MAIN_ROAD_2_1)
		StopLineTrigger.ControlType.GIVE_WAY:
			_create_yield_line(half, stop_z)
			RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 0.9, 0.0, stop_z), RoadSignFactory.SignType.GIVE_WAY_2_4)
		StopLineTrigger.ControlType.EQUAL_ROADS:
			RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 0.9, 0.0, stop_z), RoadSignFactory.SignType.EQUAL_ROADS_1_6)

	var cw_trigger: CrosswalkTrigger = null
	if has_crosswalk:
		cw_trigger = _create_crosswalk(half, Vector3(0.0, 0.018, -length * 0.5 + 2.0), total_width, stop_control == StopLineTrigger.ControlType.TRAFFIC_LIGHT)
		RoadSignFactory.spawn_sign(half, Vector3(total_width * 0.5 + 0.95, 0.0, -length * 0.5 + 2.0), RoadSignFactory.SignType.CROSSWALK_5_19)

	StreetDetailFactory.dress_direction(half, total_width, length, has_bus_lane, has_crosswalk, turns, stop_control != StopLineTrigger.ControlType.NONE)
	return {"right": right_lane, "left": left_lane, "stop_line": stop_trigger, "crosswalk": cw_trigger, "signal": signal_node}

# Строит парковочный карман вдоль правой обочины между двумя припаркованными автомобилями
static func _build_recessed_parallel_parking(parent: Node3D, road_half_w: float, center_z: float) -> void:
	var pocket_w := 3.0
	var pocket_len := 22.0
	var pocket_x := road_half_w + pocket_w * 0.5

	# Дополнительный асфальт и физика кармана
	var pad := StaticBody3D.new()
	pad.position = Vector3(pocket_x, 0.0, center_z)
	parent.add_child(pad)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(pocket_w, 0.4, pocket_len)
	col.shape = box
	col.position.y = -0.2
	pad.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(pocket_w, 0.05, pocket_len)
	var am := VisualMaterials.asphalt()
	bm.material = am
	mi.mesh = bm
	mi.position.y = -0.025
	pad.add_child(mi)

	# Внешний бордюр кармана (x = road_half_w + pocket_w)
	var outer_curb := StaticBody3D.new()
	outer_curb.add_to_group("curbs")
	parent.add_child(outer_curb)
	var oc_col := CollisionShape3D.new()
	var oc_box := BoxShape3D.new()
	oc_box.size = Vector3(0.35, 0.22, pocket_len)
	oc_col.shape = oc_box
	oc_col.position = Vector3(road_half_w + pocket_w + 0.18, 0.11, center_z)
	outer_curb.add_child(oc_col)
	var oc_mi := MeshInstance3D.new()
	var oc_bm := BoxMesh.new()
	oc_bm.size = oc_box.size
	var cm := VisualMaterials.concrete(Color(0.60, 0.61, 0.62))
	oc_bm.material = cm
	oc_mi.mesh = oc_bm
	oc_mi.position = oc_col.position
	outer_curb.add_child(oc_mi)

	# Знак 5.15 «Место стоянки»
	RoadSignFactory.spawn_sign(parent, Vector3(road_half_w + pocket_w + 0.6, 0.0, center_z + 9.0), RoadSignFactory.SignType.PARKING_5_15)

	# Два припаркованных авто спереди и сзади (зазор между ними = 7.6 м)
	_spawn_parked_obstacle_car(parent, Vector3(pocket_x + 0.1, 0.0, center_z - 6.2), Color(0.24, 0.36, 0.56))
	_spawn_parked_obstacle_car(parent, Vector3(pocket_x + 0.1, 0.0, center_z + 6.2), Color(0.62, 0.22, 0.22))

	# Белая разметка парковочного места (7.4 м х 2.6 м)
	_create_marking_line(parent, Vector3(road_half_w + 0.15, 0.02, center_z), 0.14, 7.6, Color(0.95, 0.95, 0.95))
	_create_marking_line(parent, Vector3(pocket_x, 0.02, center_z - 3.8), pocket_w - 0.2, 0.14, Color(0.95, 0.95, 0.95))
	_create_marking_line(parent, Vector3(pocket_x, 0.02, center_z + 3.8), pocket_w - 0.2, 0.14, Color(0.95, 0.95, 0.95))

	# Триггер точной проверки параллельной парковки + 3D-подсказка
	var trigger := ParallelParkingTrigger.new()
	trigger.exercise_id = "STREET_PARALLEL_PARKING"
	trigger.exercise_name = "Параллельная парковка (ул. Сатпаева)"
	trigger.position = Vector3(pocket_x, 0.9, center_z)
	trigger.curb_local_x = pocket_w * 0.5
	parent.add_child(trigger)

	var t_col := CollisionShape3D.new()
	var t_box := BoxShape3D.new()
	t_box.size = Vector3(2.6, 1.8, 6.8)
	t_col.shape = t_box
	trigger.add_child(t_col)

	var guide := MeshInstance3D.new()
	var g_bm := BoxMesh.new()
	g_bm.size = Vector3(2.5, 0.08, 6.8)
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.15, 0.65, 1.0, 0.38)
	g_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g_mat.emission_enabled = true
	g_mat.emission = Color(0.15, 0.65, 1.0)
	guide.material_override = g_mat
	guide.mesh = g_bm
	guide.position = Vector3(0.0, -0.84, 0.0)
	trigger.add_child(guide)
	trigger.guide_frame = guide

static func _spawn_parked_obstacle_car(parent: Node3D, pos: Vector3, col_paint: Color) -> void:
	var car_sb := StaticBody3D.new()
	car_sb.add_to_group("obstacles")
	car_sb.position = pos
	parent.add_child(car_sb)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.85, 1.4, 4.35)
	col.shape = box
	col.position.y = 0.72
	car_sb.add_child(col)

	var body := VehicleModelFactory.parked_body("sedan" if col_paint.b > col_paint.r else "hatch", col_paint)
	body.set_meta("no_merge", true)
	car_sb.add_child(body)

static func build_intersection(
	parent: Node3D,
	tile_name: String,
	origin: Vector3,
	instructor: DrivingInstructor,
	priority: IntersectionController.PriorityMode = IntersectionController.PriorityMode.SIGNALIZED,
	has_waffle: bool = false
) -> IntersectionController:
	var size := LANE_WIDTH * 4.0
	var root := Node3D.new()
	root.name = tile_name
	root.position = origin
	parent.add_child(root)

	_create_asphalt_and_collision(root, size, size)

	if priority == IntersectionController.PriorityMode.ROUNDABOUT_ENTRY:
		var island := StaticBody3D.new()
		island.add_to_group("curbs")
		root.add_child(island)

		var col := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 3.2
		cyl.height = 0.6
		col.shape = cyl
		col.position.y = 0.3
		island.add_child(col)

		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 3.2
		cm.bottom_radius = 3.4
		cm.height = 0.45
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.88, 0.92) if GameSettings.weather_mode == GameSettings.WeatherMode.WINTER_ICE else Color(0.22, 0.55, 0.25)
		cm.material = mat
		mi.mesh = cm
		mi.position.y = 0.22
		island.add_child(mi)

		RoadSignFactory.spawn_sign(root, Vector3(0.0, 0.4, 0.0), RoadSignFactory.SignType.ROUNDABOUT_4_3)

	if has_waffle:
		_draw_waffle_box(root, size * 0.82)

	var controller := IntersectionController.new()
	controller.name = "IntersectionController"
	controller.priority_mode = priority
	controller.instructor = instructor
	controller.has_waffle_marking = has_waffle
	root.add_child(controller)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size * 0.85, 2.5, size * 0.85)
	shape.shape = box
	shape.position.y = 1.0
	controller.add_child(shape)

	return controller

static func _create_curbs_and_aryks(parent: Node3D, road_width: float, length: float, open_right_parking: bool = false) -> void:
	var curb_mat := VisualMaterials.concrete(Color(0.60, 0.61, 0.62))
	var aryk_water_mat := StandardMaterial3D.new()
	aryk_water_mat.albedo_color = Color(0.12, 0.17, 0.18)
	aryk_water_mat.roughness = 0.55

	for side in [-1.0, 1.0]:
		if open_right_parking and side > 0.0:
			# Оставляем проем 22 м в правом бордюре для заезда в парковочный карман
			var seg_len := (length - 22.0) * 0.5
			for dir_z in [-1.0, 1.0]:
				var z_mid: float = dir_z * (11.0 + seg_len * 0.5)
				_add_curb_segment(parent, Vector3(road_width * 0.5 + 0.18, 0.11, z_mid), seg_len, curb_mat)
		else:
			_add_curb_segment(parent, Vector3(side * (road_width * 0.5 + 0.18), 0.11, 0.0), length, curb_mat)
			# Арык: бетонный лоток с тёмной водой (раньше была яркая синяя полоса)
			var gutter := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.7, 0.1, length)
			gm.material = VisualMaterials.concrete(Color(0.5, 0.5, 0.49))
			gutter.mesh = gm
			gutter.position = Vector3(side * (road_width * 0.5 + 0.72), 0.05, 0.0)
			parent.add_child(gutter)
			var aryk_trough := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(0.42, 0.02, length)
			am.material = aryk_water_mat
			aryk_trough.mesh = am
			aryk_trough.position = Vector3(side * (road_width * 0.5 + 0.72), 0.105, 0.0)
			parent.add_child(aryk_trough)

# Алматинские аллеи: тополя и карагачи вдоль арыков по обеим сторонам улицы
static func _create_roadside_trees(parent: Node3D, road_width: float, length: float, has_bus_stop: bool, has_parking: bool) -> void:
	var half := length * 0.5
	for side in [-1.0, 1.0]:
		var z := -half + 14.0
		var i := 0
		while z < half - 11.0:
			var skip := false
			for lamp_z in [-24.0, 0.0, 24.0]:
				if absf(z - lamp_z) < 2.5: skip = true
			if side > 0.0 and has_parking and absf(z) < 13.0: skip = true
			# остановка и знаки стоят справа по ходу движения на каждой стороне
			var along: float = z * side
			if has_bus_stop and absf(along - 8.0) < 5.0: skip = true
			if absf(along - length * 0.28) < 2.5 or absf(along - length * 0.35) < 2.5: skip = true
			if not skip:
				AlmatyArchitectureFactory._spawn_tree(parent, Vector3(side * (road_width * 0.5 + 2.0), 0.1, z), 0 if i % 3 != 2 else 1)
			z += 9.5
			i += 1

static func _add_curb_segment(parent: Node3D, pos: Vector3, seg_len: float, mat: Material) -> void:
	var curb_body := StaticBody3D.new()
	curb_body.add_to_group("curbs")
	parent.add_child(curb_body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.35, 0.22, seg_len)
	col.shape = box
	col.position = pos
	curb_body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.35, 0.22, seg_len)
	mesh.material = mat
	mesh_inst.mesh = mesh
	mesh_inst.position = pos
	curb_body.add_child(mesh_inst)

static func _create_street_lamps(parent: Node3D, road_width: float, _length: float) -> void:
	for side in [-1.0, 1.0]:
		for z_pos in [-24.0, 0.0, 24.0]:
			var spawn_real_light: bool = (z_pos == 0.0 and side > 0.0)
			spawn_single_lamp(parent, Vector3(side * (road_width * 0.5 + 1.05), 0.0, z_pos), side, spawn_real_light)

static func spawn_single_lamp(parent: Node3D, base_pos: Vector3, side: float, with_omni_at_night: bool) -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.30, 0.33, 0.37)
	pole_mat.metallic = 0.5
	var glow_mat := StandardMaterial3D.new()
	var is_dark := GameSettings.is_dark_time()
	glow_mat.albedo_color = Color(1.0, 0.92, 0.72)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.88, 0.62)
	glow_mat.emission_energy_multiplier = 3.2 if is_dark else 0.4

	# v8.10: гранёная опора с фланцем, изогнутый кронштейн и плоский светодиодный светильник
	AlmatyArchitectureFactory._cyl8(parent, base_pos + Vector3(0.0, 3.1, 0.0), 0.055, 0.10, 6.2, pole_mat)
	AlmatyArchitectureFactory._cyl8(parent, base_pos + Vector3(0.0, 0.22, 0.0), 0.14, 0.17, 0.44, pole_mat)
	var prev := Vector3(0.0, 6.15, 0.0)
	for k in range(1, 5):
		var t := float(k) / 4.0
		var next := Vector3(-side * 1.25 * sin(t * PI * 0.5), 6.15 + 0.75 * (1.0 - cos(t * PI * 0.5)) * 0.4 + 0.45 * sin(t * PI * 0.5), 0.0)
		var pipe := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, prev.distance_to(next) + 0.04, 0.07)
		bm.material = pole_mat
		pipe.mesh = bm
		pipe.position = base_pos + (prev + next) * 0.5
		pipe.rotation.z = atan2(prev.x - next.x, next.y - prev.y)
		parent.add_child(pipe)
		prev = next
	var head := base_pos + prev + Vector3(-side * 0.32, 0.0, 0.0)
	CityDetailFactory._thin(parent, head + Vector3(0, 0.03, 0), Vector3(0.85, 0.09, 0.27), pole_mat)
	CityDetailFactory._thin(parent, head + Vector3(0, -0.03, 0), Vector3(0.72, 0.05, 0.21), glow_mat)

	# Реальный источник ночного уличного освещения (отключается на LOW графике для макс. FPS)
	if is_dark and with_omni_at_night and GameSettings.graphics_quality != GameSettings.GraphicsQuality.LOW:
		var omni := OmniLight3D.new()
		omni.position = head + Vector3(0.0, -0.35, 0.0)
		omni.light_color = Color(1.0, 0.86, 0.60)
		omni.light_energy = 2.6 if GameSettings.time_of_day == GameSettings.TimeOfDay.NIGHT else 1.4
		omni.omni_range = 28.0
		omni.shadow_enabled = false
		parent.add_child(omni)

static func _create_crosswalk(parent: Node3D, pos: Vector3, total_width: float, regulated: bool) -> CrosswalkTrigger:
	var stripe_x := -total_width * 0.5 + 0.9
	while stripe_x < total_width * 0.5 - 0.5:
		_create_marking_line(parent, Vector3(stripe_x, pos.y, pos.z), 0.55, 2.6, Color(0.95, 0.95, 0.95))
		stripe_x += 1.25

	var cw := CrosswalkTrigger.new()
	cw.is_regulated_by_traffic_light = regulated
	cw.pedestrian_light_is_green = not regulated
	cw.position = Vector3(pos.x, 0.8, pos.z)
	parent.add_child(cw)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(total_width, 1.8, 2.8)
	col.shape = box
	cw.add_child(col)
	return cw

static func _create_asphalt_and_collision(parent: Node3D, width: float, length: float) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.4, length)
	col.shape = box
	col.position.y = -0.2
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.05, length)
	var mat := VisualMaterials.asphalt()
	mesh.material = mat
	mesh_inst.mesh = mesh
	mesh_inst.position.y = -0.025
	body.add_child(mesh_inst)

static func _create_marking_line(parent: Node3D, pos: Vector3, width: float, length: float, color: Color) -> void:
	var mesh_inst := MeshInstance3D.new()
	var mat: StandardMaterial3D = VisualMaterials.road_paint(color) if color.a > 0.99 else StandardMaterial3D.new()
	if color.a <= 0.99:
		mat.albedo_color = color
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_inst.mesh = SharedMeshes.box(Vector3(width, 0.02, length))
	mesh_inst.set_surface_override_material(0, mat)
	mesh_inst.position = pos
	parent.add_child(mesh_inst)

static func _create_dashed_line(parent: Node3D, x_offset: float, length: float, color: Color) -> void:
	var z := -length * 0.5 + 7.5
	while z < length * 0.5 - 2.0:
		_create_marking_line(parent, Vector3(x_offset, 0.015, z), 0.14, 3.0, color)
		z += 7.0

static func _create_lane(
	parent: Node3D,
	id: String,
	street_title: String,
	start_pt: Vector3,
	end_pt: Vector3,
	type: LanePath.LaneType,
	turns: int,
	speed: float,
	rightmost: bool
) -> LanePath:
	var lane := LanePath.new()
	lane.name = id
	lane.lane_id = id
	lane.street_name = street_title
	lane.lane_type = type
	lane.allowed_turns = turns
	lane.speed_limit_kmh = speed
	lane.is_rightmost_curb_lane = rightmost
	lane.add_to_group("lanes")

	var curve := Curve3D.new()
	curve.add_point(start_pt)
	curve.add_point(end_pt)
	lane.curve = curve
	parent.add_child(lane)
	return lane

static func _create_stop_line(parent: Node3D, pos: Vector3, width: float, c_type: StopLineTrigger.ControlType) -> StopLineTrigger:
	_create_marking_line(parent, Vector3(pos.x, 0.018, pos.z), width, 0.45, Color.WHITE)

	var trigger := StopLineTrigger.new()
	trigger.control_type = c_type
	trigger.position = pos
	parent.add_child(trigger)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.5, 0.6)
	if c_type == StopLineTrigger.ControlType.STOP_SIGN:
		# зона остановки перед знаком STOP: 9 м до линии (машина подъезжает со стороны +z)
		box.size = Vector3(width, 1.5, 9.0)
		col.position = Vector3(0.0, 0.0, 4.2)
	col.shape = box
	trigger.add_child(col)
	return trigger

# Прерывистая линия 1.13 «уступить дорогу» перед знаком 2.4
static func _create_yield_line(parent: Node3D, z: float) -> void:
	for i in range(6):
		_create_marking_line(parent, Vector3(0.95 + i * 1.18, 0.018, z), 0.6, 0.45, Color.WHITE)

static func _draw_waffle_box(parent: Node3D, box_size: float) -> void:
	var yellow := Color(0.98, 0.82, 0.08)
	var half := box_size * 0.5
	# Рамка вафельной разметки 1.26
	_create_marking_line(parent, Vector3(0, 0.02, -half), box_size, 0.22, yellow)
	_create_marking_line(parent, Vector3(0, 0.02, half), box_size, 0.22, yellow)
	_create_marking_line(parent, Vector3(-half, 0.02, 0), 0.22, box_size, yellow)
	_create_marking_line(parent, Vector3(half, 0.02, 0), 0.22, box_size, yellow)
	# Диагональная сетка
	for i in range(-2, 3):
		var offset := float(i) * 2.2
		for rot in [45.0, -45.0]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.16, 0.02, box_size * 0.92)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = yellow
			bm.material = mat
			mi.mesh = bm
			mi.position = Vector3(offset * 0.5, 0.02, 0.0)
			mi.rotation_degrees.y = rot
			parent.add_child(mi)
