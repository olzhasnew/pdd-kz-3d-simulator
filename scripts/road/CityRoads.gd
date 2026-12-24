class_name CityRoads
extends RefCounted
# v8.11: строит улицы и перекрёстки по плану CityMap и связывает полосы в граф.
# Направления движения: 0 — север (−Z), 1 — восток (+X), 2 — юг (+Z), 3 — запад (−X).

const STEP := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const D := LanePath.TurnDirection
const Ctl := StopLineTrigger.ControlType

var parent: CityBootstrap
var instructor: DrivingInstructor
var roads := {}        # имя участка → словарь build_straight_road
var arriving := {}     # [перекрёсток, направление] → половина улицы, которая сюда приводит
var leaving := {}      # [перекрёсток, направление] → половина улицы, которая отсюда уходит
var junctions := {}    # Vector2i → IntersectionController

func _init(p: CityBootstrap, instr: DrivingInstructor) -> void:
	parent = p
	instructor = instr

func has_exit(node: Vector2i, dir: int) -> bool:
	var n: Vector2i = node + STEP[dir]
	return CityMap.has_node(n.x, n.y) or CityMap.is_extra_exit(node, dir)

# Разрешённые направления [правая полоса, левая полоса] на подъезде к перекрёстку
func turns_at(node: Vector2i, dir: int) -> Array:
	var s: int = D.STRAIGHT if has_exit(node, dir) else 0
	var r: int = D.RIGHT if has_exit(node, (dir + 1) % 4) else 0
	var l: int = D.LEFT if has_exit(node, (dir + 3) % 4) else 0
	var right_mask := s | r
	var left_mask := s | l
	if right_mask == 0: right_mask = l
	if left_mask == 0: left_mask = r
	return [right_mask, left_mask | D.U_TURN]

func control_at(node: Vector2i, dir: int) -> int:
	if node in CityMap.STOP_NODES:
		return Ctl.STOP_SIGN if dir % 2 == 0 else Ctl.MAIN_ROAD
	if node in CityMap.GIVE_WAY_NODES:
		return Ctl.GIVE_WAY if dir % 2 == 0 else Ctl.MAIN_ROAD
	if node in CityMap.EQUAL_NODES:
		return Ctl.EQUAL_ROADS
	return Ctl.TRAFFIC_LIGHT

func build_junctions() -> void:
	for ix in range(CityMap.XS.size()):
		for iz in range(CityMap.ZS.size()):
			if not CityMap.has_node(ix, iz):
				continue
			var n := Vector2i(ix, iz)
			var mode := IntersectionController.PriorityMode.SIGNALIZED
			if n == CityMap.ROUNDABOUT:
				mode = IntersectionController.PriorityMode.ROUNDABOUT_ENTRY
			elif n in CityMap.STOP_NODES or n in CityMap.GIVE_WAY_NODES:
				mode = IntersectionController.PriorityMode.GIVE_WAY
			elif n in CityMap.EQUAL_NODES:
				mode = IntersectionController.PriorityMode.EQUAL_ROADS
			var waffle := n in [Vector2i(4, 3), Vector2i(3, 2), Vector2i(1, 4), Vector2i(3, 1)]
			var c := RoadTileGenerator.build_intersection(parent, "Inter_%d_%d" % [ix, iz], CityMap.node_pos(ix, iz), instructor, mode, waffle)
			c.main_road_is_ew = n in CityMap.STOP_NODES or n in CityMap.GIVE_WAY_NODES
			junctions[n] = c

# Особенности отдельных участков: лимит, автобусная полоса, парковочный карман
static func _spec(axis: String, ix: int, iz: int) -> Dictionary:
	var s := {"title": CityMap.NS_NAMES[ix] if axis == "ns" else CityMap.EW_NAMES[iz], "limit": 60.0, "bus": false, "parking": false, "flip": false}
	if axis == "ns":
		s["bus"] = ix in [CityMap.COL_NAZARBAYEV, CityMap.COL_DOSTYK] or (ix == 1 and iz >= 3)
		if ix == 0:
			s["limit"] = 50.0
	else:
		match iz:
			0:
				s["bus"] = true
			CityMap.ROW_TOLE_BI:
				if ix == CityMap.COL_ABYLAI:
					s["title"] = "ул. Толе би (Зона школы)"
					s["limit"] = 40.0
			CityMap.ROW_ABAY:
				if ix >= CityMap.COL_ABYLAI:
					s["limit"] = 40.0
			CityMap.ROW_SATPAYEV:
				s["limit"] = 40.0 if ix >= CityMap.COL_ABYLAI else 60.0
				s["flip"] = true # парковочный карман — на северной стороне, как в задании
				s["parking"] = ix == CityMap.COL_ABYLAI
			5:
				s["limit"] = 80.0
	s["drill"] = CityMap.drill_at(axis, ix, iz)
	if s["drill"] == "school":
		s["limit"] = 40.0
	return s

func build_streets() -> void:
	var segments := CityMap.segments()
	for i in range(segments.size()):
		var seg: Array = segments[i]
		var axis: String = seg[0]
		var a := Vector2i(seg[1], seg[2])
		var b := a + (Vector2i(0, 1) if axis == "ns" else Vector2i(1, 0))
		var spec := _spec(axis, a.x, a.y)
		# основное направление: север или восток; flip — наоборот
		var dir := 0 if axis == "ns" else 1
		if spec["flip"]:
			dir = (dir + 2) % 4
		var yaw: float = [0.0, -90.0, 180.0, 90.0][dir]
		var to_node := b if dir == 1 or dir == 2 else a
		var from_node := a if to_node == b else b
		var back := (dir + 2) % 4
		var mid := (CityMap.node_pos(a.x, a.y) + CityMap.node_pos(b.x, b.y)) * 0.5
		var tile := "Road_%s_%d_%d" % [axis, a.x, a.y]
		var r := RoadTileGenerator.build_straight_road(parent, tile, spec["title"], mid, yaw, CityMap.ROAD_LEN,
			spec["bus"], spec["limit"], control_at(to_node, dir), true, spec["parking"], {
				"back_control": control_at(from_node, back),
				"turns": turns_at(to_node, dir),
				"back_turns": turns_at(from_node, back),
				"drill": spec["drill"],
			})
		roads[tile] = r
		register(r, to_node, dir)
		register(r["back"], from_node, back)
		leaving[[from_node, dir]] = r
		leaving[[to_node, back]] = r["back"]
		await parent.built(0.05 + 0.45 * float(i + 1) / segments.size())

func register(half: Dictionary, node: Vector2i, dir: int) -> void:
	arriving[[node, dir]] = half

# Связи полос: правая полоса — прямо и направо, левая — прямо и налево
func link_all() -> void:
	for key in arriving:
		var node: Vector2i = key[0]
		var dir: int = key[1]
		var half: Dictionary = arriving[key]
		var masks := turns_at(node, dir)
		for side in ["right", "left"]:
			var lane: LanePath = half[side]
			var mask: int = masks[0 if side == "right" else 1]
			var targets: Array[LanePath] = []
			for t in [[D.STRAIGHT, dir], [D.RIGHT, (dir + 1) % 4], [D.LEFT, (dir + 3) % 4]]:
				if mask & int(t[0]) and leaving.has([node, t[1]]):
					var next: LanePath = leaving[[node, t[1]]][side]
					targets.append(next)
					if t[0] == D.LEFT:
						lane.next_is_left[next] = true
			lane.next_lanes = targets
			lane.end_node_center = CityMap.node_pos(node.x, node.y)
			lane.end_is_roundabout = node == CityMap.ROUNDABOUT
			var ctl := control_at(node, dir)
			lane.end_must_yield = ctl == Ctl.STOP_SIGN or ctl == Ctl.GIVE_WAY
			lane.end_full_stop = ctl == Ctl.STOP_SIGN
			lane.end_equal = ctl == Ctl.EQUAL_ROADS

func traffic_lights() -> TrafficLightController:
	var lights := TrafficLightController.new()
	lights.name = "CityTrafficLights"
	for key in arriving:
		var half: Dictionary = arriving[key]
		if not half["signal"]:
			continue
		var ns: bool = int(key[1]) % 2 == 0
		(lights.ns_stop_lines if ns else lights.ew_stop_lines).append(half["stop_line"])
		(lights.ns_signals if ns else lights.ew_signals).append(half["signal"])
		if half["crosswalk"]:
			(lights.ns_crosswalks if ns else lights.ew_crosswalks).append(half["crosswalk"])
	return lights

func half_at(node: Vector2i, dir: int) -> Dictionary:
	return arriving.get([node, dir], {})
