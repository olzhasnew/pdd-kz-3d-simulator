class_name DostykHillBuilder
extends Node3D

const LANE_WIDTH := 3.75

# Строит 2-ступенчатый рельефный подъем вверх по пр. Достык (от перекрестка Сатпаева/Достык на юг к Медеу)
static func build_dostyk_hill_route(parent: Node3D, start_origin: Vector3, instructor: DrivingInstructor, down_turns: Array) -> Dictionary:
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
		true,
		down_turns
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
	RoadSignFactory.spawn_sign(root, top_center + Vector3(-12.0, 0.0, 0.0), RoadSignFactory.SignType.ROUNDABOUT_4_3, false, 180.0)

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

	# v8.6: подъём стоит на насыпи (без обрыва) и огорожен отбойником — съехать вниз нельзя
	var z0 := start_origin.z
	var z1 := end_1.z
	var z2 := z1 + mid_len
	var z3 := end_2.z
	var z4 := z3 + 30.0
	var half := LANE_WIDTH * 2.0
	var profile := [
		[z0, 0.0, half], [z1, end_1.y - start_origin.y, half], [z2, end_1.y - start_origin.y, half],
		[z3 - 0.01, end_2.y - start_origin.y, half], [z3, end_2.y - start_origin.y, 15.0], [z4, end_2.y - start_origin.y, 15.0]
	]
	var wall_z := start_origin.z + 82.0  # квартал у подножия
	_build_embankment(root, start_origin, profile, wall_z)
	var rail_x := half + 2.6
	var y_base := start_origin.y
	for side in [-1.0, 1.0]:
		var cx := start_origin.x
		rail_x = half + (1.25 if side < 0.0 else 2.6)
		# Вдоль нижнего подъёма, площадки и верхнего подъёма
		_guardrail(root, Vector3(cx + side * rail_x, y_base + 6.0 * tan(deg_to_rad(pitch_1)), z0 + 6.0), Vector3(cx + side * rail_x, end_1.y, z1))
		_guardrail(root, Vector3(cx + side * rail_x, end_1.y, z1), Vector3(cx + side * rail_x, end_1.y, z2))
		_guardrail(root, Vector3(cx + side * rail_x, end_1.y, z2), Vector3(cx + side * rail_x, end_2.y, z3))
		# Смотровая площадка: ближний край, бока
		_guardrail(root, Vector3(cx + side * rail_x, end_2.y, z3), Vector3(cx + side * 17.6, end_2.y, z3))
		_guardrail(root, Vector3(cx + side * 17.6, end_2.y, z3), Vector3(cx + side * 17.6, end_2.y, z4 + 2.6))
	_guardrail(root, Vector3(start_origin.x - 17.6, end_2.y, z4 + 2.6), Vector3(start_origin.x + 17.6, end_2.y, z4 + 2.6))

	# Соединяем сплайны подъема
	(seg_1["left"] as LanePath).next_lanes.assign([seg_2["left"]])
	(seg_1["right"] as LanePath).next_lanes.assign([seg_2["right"]])

	(seg_2["oncoming"][0] as LanePath).next_lanes.assign([seg_1["oncoming"][0]])
	(seg_2["oncoming"][1] as LanePath).next_lanes.assign([seg_1["oncoming"][1]])

	# v8.11: спуск тоже заканчивается светофором — внизу перекрёсток с ул. Сатпаева
	var down_line := RoadTileGenerator._create_stop_line(seg_1["root"], Vector3(LANE_WIDTH, 0.5, 4.5), LANE_WIDTH * 2.0, StopLineTrigger.ControlType.TRAFFIC_LIGHT)
	var down_signal := TrafficSignal3D.create(root, start_origin + Vector3(LANE_WIDTH * 2.0 + 1.0, 0.35, 4.5), 0.0, 0.0, 0.0)

	return {
		"root": root,
		"down": {"right": seg_1["oncoming"][1], "left": seg_1["oncoming"][0], "stop_line": down_line, "crosswalk": null, "signal": down_signal},
		"seg_1": seg_1,
		"seg_2": seg_2,
		"stop_line": seg_1["stop_line"],
		"signal": seg_1["signal"]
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
	with_traffic_light: bool,
	down_turns: Array = [LanePath.TurnDirection.STRAIGHT, LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.U_TURN]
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
	var mat := VisualMaterials.asphalt()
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
	var curb_mat := VisualMaterials.concrete(Color(0.58, 0.60, 0.61))
	for side in [-1.0, 1.0]:
		var curb := StaticBody3D.new()
		curb.add_to_group("curbs")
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
		LanePath.LaneType.REGULAR, down_turns[1], speed_limit, false
	)
	var down_2 := _make_lane(
		ramp, seg_name + "_down_2", street_title,
		Vector3(LANE_WIDTH * 1.5, 0.06, length), Vector3(LANE_WIDTH * 1.5, 0.06, 0.0),
		LanePath.LaneType.REGULAR, down_turns[0], speed_limit, true
	)
	right_up.parallel_lanes = [left_up]
	left_up.parallel_lanes = [right_up]
	down_1.parallel_lanes = [down_2]
	down_2.parallel_lanes = [down_1]

	# Знак крутого подъема (1.14) и Bus Lane на старте подъема
	RoadSignFactory.spawn_sign(ramp, Vector3(-total_width * 0.5 - 0.9, 0.0, 6.0), RoadSignFactory.SignType.STEEP_HILL_1_14, false, 180.0)

	var stop_trigger: StopLineTrigger = null
	var signal_node: TrafficSignal3D = null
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
		signal_node = TrafficSignal3D.create(ramp, Vector3(-total_width * 0.5 - 1.2, 0.0, stop_z), 180.0, 0.0, 0.0)

	return {
		"root": ramp,
		"right": right_up,
		"left": left_up,
		"oncoming": [down_1, down_2],
		"stop_line": stop_trigger,
		"signal": signal_node
	}

# Насыпь под подъёмом: ровная обочина 3 м за бордюром и пологий травяной откос до земли.
# profile: [[z, высота над стартом, полуширина дороги], ...] в мировых координатах.
const EMB_SHOULDER := 3.0
const EMB_SLOPE := 0.55  # уклон откоса (≈29°)

static func _profile_at(profile: Array, z: float) -> Vector2:
	if z <= profile[0][0]:
		return Vector2(profile[0][1], profile[0][2])
	for i in range(profile.size() - 1):
		var a: Array = profile[i]
		var b: Array = profile[i + 1]
		if z <= b[0]:
			var t := (z - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0]))
			return Vector2(lerpf(a[1], b[1], t), float(a[2]) if t < 1.0 else float(b[2]))
	var last: Array = profile[profile.size() - 1]
	return Vector2(last[1], last[2])

# С запада к подъёму вплотную примыкает квартал: там вместо откоса — подпорная стенка
const WEST_SHOULDER := 1.4

static func _emb_height(profile: Array, x: float, z: float, wall_z: float = -INF) -> float:
	var z_end: float = profile[profile.size() - 1][0]
	var p := _profile_at(profile, minf(z, z_end))
	var top := p.x
	var hw := p.y
	var ax := absf(x)
	var h: float
	if z > z_end:
		# за дальним краем площадки — откос вниз
		top -= maxf(0.0, z - z_end - EMB_SHOULDER) * EMB_SLOPE
		h = top - maxf(0.0, ax - hw - EMB_SHOULDER) * EMB_SLOPE
	elif ax < hw:
		h = top - 0.35  # под асфальтом
	elif x < 0.0 and z < wall_z:
		h = top if ax <= hw + WEST_SHOULDER + 0.01 else -0.2
	else:
		h = top - maxf(0.0, ax - hw - EMB_SHOULDER) * EMB_SLOPE
	return maxf(h, -0.2)

static func _build_embankment(parent: Node3D, origin: Vector3, profile: Array, wall_z: float = -INF) -> void:
	var max_top := 0.0
	for p in profile:
		max_top = maxf(max_top, float(p[1]))
	var span_x := 15.0 + EMB_SHOULDER + max_top / EMB_SLOPE + 2.0
	var z_a: float = profile[0][0]
	var z_b: float = float(profile[profile.size() - 1][0]) + EMB_SHOULDER + max_top / EMB_SLOPE + 2.0
	var step := 1.0
	var nx := int(ceil(span_x * 2.0 / step)) + 1
	var nz := int(ceil((z_b - z_a) / step)) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array[Vector3] = []
	for iz in range(nz):
		var z := z_a + float(iz) * step
		for ix in range(nx):
			var x := -span_x + float(ix) * step
			verts.append(Vector3(origin.x + x, origin.y + _emb_height(profile, x, z, wall_z), z))
	for iz in range(nz - 1):
		for ix in range(nx - 1):
			var i0 := iz * nx + ix
			var i1 := i0 + 1
			var i2 := i0 + nx
			var i3 := i2 + 1
			for idx in [i0, i1, i2, i1, i3, i2]:
				var v: Vector3 = verts[idx]
				st.set_uv(Vector2(v.x, v.z) * 0.25)
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "DostykEmbankment"
	mi.mesh = mesh
	var col := AlmatyArchitectureFactory._season_ground_color()
	mi.material_override = VisualMaterials.grass(col.darkened(0.05))
	parent.add_child(mi)
	var sb := StaticBody3D.new()
	sb.name = "DostykEmbankmentCollision"
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	parent.add_child(sb)

	# Бетонная подпорная стенка с западной стороны
	if wall_z > z_a:
		var ws := SurfaceTool.new()
		ws.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := z_a
		while z < wall_z:
			var z_n := minf(z + 2.0, wall_z)
			var pa := _profile_at(profile, z)
			var pb := _profile_at(profile, z_n)
			var xa := origin.x - (pa.y + WEST_SHOULDER + 1.0)
			var xb := origin.x - (pb.y + WEST_SHOULDER + 1.0)
			var a0 := Vector3(xa, origin.y - 0.2, z)
			var a1 := Vector3(xa, origin.y + pa.x + 0.15, z)
			var b0 := Vector3(xb, origin.y - 0.2, z_n)
			var b1 := Vector3(xb, origin.y + pb.x + 0.15, z_n)
			for v in [a0, a1, b0, a1, b1, b0]:
				ws.set_uv(Vector2(v.z, v.y) * 0.3)
				ws.add_vertex(v)
			z = z_n
		ws.generate_normals()
		var wall := MeshInstance3D.new()
		wall.name = "DostykRetainingWall"
		wall.mesh = ws.commit()
		var wm := VisualMaterials.concrete(Color(0.66, 0.66, 0.64))
		wm.cull_mode = BaseMaterial3D.CULL_DISABLED
		wall.material_override = wm
		parent.add_child(wall)

# Металлический дорожный отбойник (как на трассах РК): столбики + двойная волна
static func _guardrail(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.5:
		return
	var body := StaticBody3D.new()
	body.add_to_group("curbs")
	body.position = (a + b) * 0.5
	parent.add_child(body)
	body.look_at_from_position(body.position, b, Vector3.UP)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.35, 1.2, length)
	cs.shape = box
	cs.position.y = 0.45
	body.add_child(cs)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.74, 0.77, 0.80)
	steel.metallic = 0.6
	steel.roughness = 0.35
	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.06, 0.34, length)
	rm.material = steel
	rail.mesh = rm
	rail.position.y = 0.62
	body.add_child(rail)
	var post_m := StandardMaterial3D.new()
	post_m.albedo_color = Color(0.32, 0.34, 0.36)
	var n := int(length / 2.5) + 1
	for i in range(n + 1):
		var t := -length * 0.5 + length * float(i) / float(n)
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.12, 0.95, 0.12)
		pm.material = post_m
		post.mesh = pm
		post.position = Vector3(0.1, 0.2, t)
		body.add_child(post)
		if i % 2 == 0:
			var refl := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(0.02, 0.08, 0.12)
			var rmat := StandardMaterial3D.new()
			rmat.albedo_color = Color(1.0, 0.35, 0.1)
			rmat.emission_enabled = true
			rmat.emission = Color(1.0, 0.35, 0.1)
			rmat.emission_energy_multiplier = 0.8
			fm.material = rmat
			refl.mesh = fm
			refl.position = Vector3(-0.04, 0.62, t)
			body.add_child(refl)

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
	var mat := VisualMaterials.asphalt()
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
