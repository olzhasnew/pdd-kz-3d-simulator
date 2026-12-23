extends SceneTree
# Проверки ПДД на улицах: каждое новое нарушение засчитывается, езда по правилам замечаний не даёт,
# все 47 участков проходятся в обе стороны, пешеход выходит на переход перед учеником.
#   godot --headless --fixed-fps 60 --path . -s res://tests/street_rules_test.gd

const IGNORE := ["NO_SEATBELT", "NO_HEADLIGHTS", "NO_BLINKER_LANE_CHANGE", "CURB_HIT"]

var scn: Node
var car
var pdd
var rules
var drills
var codes := []
var results := []
var fails := 0
var t := 0.0
var i := -1
var frame := 0
var cases := []
var bot

func _initialize() -> void:
	var gs := root.get_node("GameSettings")
	gs.current_mode = gs.GameMode.FREE_DRIVE
	seed(5)
	scn = load("res://scenes/MainCity.tscn").instantiate()
	root.add_child(scn)
	car = scn.get_node("PlayerCar")
	pdd = root.get_node("PddManager")

func _fail(msg: String) -> void:
	fails += 1
	printerr("FAIL ", msg)

# Точка на участке: p метров от начала, side — вправо от осевой
func _at(half: Dictionary, p: float, side: float) -> Vector3:
	var lane = half["left"]
	var a: Vector3 = lane.to_global(lane.curve.sample_baked(0.0))
	var f := _dir(half)
	return a + f * p + f.cross(Vector3.UP) * (side - 1.875) + Vector3(0, 0.4, 0)

func _dir(half: Dictionary) -> Vector3:
	var lane = half["left"]
	return (lane.to_global(lane.curve.sample_baked(40.0)) - lane.to_global(lane.curve.sample_baked(0.0))).normalized()

func _put(pos: Vector3, fwd: Vector3, speed: float) -> void:
	car.global_transform = Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)), pos)
	car.linear_velocity = fwd * speed
	car.angular_velocity = Vector3.ZERO

func _go(v: Vector3) -> void:
	car.linear_velocity = Vector3(v.x, car.linear_velocity.y, v.z)
	car.angular_velocity = Vector3.ZERO

func _half(tile: String, back: bool = false) -> Dictionary:
	var r: Dictionary = rules.roads.roads["Road_" + tile]
	return r["back"] if back else r

# Стоим на месте s секунд; hold=false — чуть-чуть, меньше нормы
func _stand(tile: String, p: float, side: float, want: String, s: float = 9.5) -> void:
	cases.append({"name": "stop %s p=%d" % [tile, p], "want": want, "time": s,
		"start": func(): rules._moved = 50.0; _put(_at(_half(tile), p, side), _dir(_half(tile)), 0.0),
		"run": func(_t): _go(Vector3.ZERO)})

func _build() -> void:
	_stand("ns_0_0", 42.0, 5.6, "STOP_ON_CROSSWALK")
	_stand("ns_0_0", 38.5, 5.6, "STOP_ON_CROSSWALK")
	_stand("ns_0_0", 38.5, 5.6, "", 6.0)
	_stand("ns_3_1", 32.0, 5.6, "STOP_AT_BUS_STOP")
	_stand("ns_0_3", 40.0, 5.6, "STOP_UNDER_SIGN")
	_stand("ew_1_4", 20.0, 5.6, "STOP_NEAR_JUNCTION")
	_stand("ew_1_4", 40.0, 1.9, "STOP_IN_LEFT_LANE")
	_stand("ew_1_4", 40.0, 5.6, "") # у правого края, далеко от перекрёстка — можно
	for q in [["ew_1_4", 40.0, "U_TURN_SOLID"], ["ns_0_0", 44.0, "U_TURN_CROSSWALK"], ["ns_3_1", 40.0, "U_TURN_BUS_STOP"]]:
		cases.append({"name": "u-turn " + q[0], "want": q[2], "time": 3.0,
			"start": func(): _put(_at(_half(q[0]), q[1], 5.0), _dir(_half(q[0])), 0.0),
			"run": func(s):
				var f := _dir(_half(q[0]))
				var a := clampf(s / 1.8, 0.0, 1.0) * PI
				var pos := _at(_half(q[0]), q[1], 5.0 * cos(a)) + f * 2.0 * sin(a)
				_put(pos, f.rotated(Vector3.UP, a), 0.0)})
	for q in [["ns_1_1", 44.0, "REVERSE_FORBIDDEN"], ["ns_1_1", 25.0, ""]]:
		cases.append({"name": "reverse p=%d" % q[1], "want": q[2], "time": 2.2,
			"start": func(): car.current_gear = -1; _put(_at(_half(q[0]), q[1] + 2.5, 5.6), _dir(_half(q[0])), 0.0),
			"run": func(_s): _go(_dir(_half(q[0])) * -2.2)})
	cases.append({"name": "sidewalk", "want": "SIDEWALK_DRIVE", "time": 2.0,
		"start": func(): _put(_at(_half("ns_0_3"), 20.0, 10.4), _dir(_half("ns_0_3")), 5.0),
		"run": func(_s): car.global_position = _at(_half("ns_0_3"), 20.0 + 6.0 * _s, 10.4); _go(_dir(_half("ns_0_3")) * 6.0)})
	for q in [[4.0, "LEFT_TURN_YIELD"], [40.0, ""]]:
		cases.append({"name": "left turn, oncoming at %d m" % q[0], "want": q[1], "time": 1.0,
			"start": func():
				var f := Vector3(0, 0, -1)
				_put(Vector3(-285.0 + 1.875, 0.4, -285.0 + 95.0 * 3 + 5.0), f, 4.0) # Байтурсынова / Абая
				bot = _bot(_half("ns_0_2", true), 80.0 - q[0]),
			"run": func(s):
				if s < 0.3:
					bot.progress = 80.0 - q[0]
				bot._next_lane = _straight(bot)
				bot._current_speed_ms = 9.0
				if s > 0.3:
					var g := Vector3(0, 0, -1).rotated(Vector3.UP, 0.7)
					car.global_transform.basis = Basis(Vector3.UP, atan2(g.x, g.z))
					_go(g * 4.0)
				else:
					_go(Vector3(0, 0, -4.0))})
	# помеха справа на равнозначном перекрёстке: едем на север, справа (с востока) или слева идёт машина
	for q in [["ew_1_1", true, "RIGHT_HAND_RULE"], ["ew_0_1", false, ""]]:
		cases.append({"name": "equal junction " + q[0], "want": q[2], "time": 1.2,
			"start": func(): _put(Vector3(-190.0 + 1.875, 0.4, -190.0 + 12.5), Vector3(0, 0, -1), 7.0); bot = _bot(_half(q[0], q[1]), 68.0),
			"run": func(_s): _go(Vector3(0, 0, -7.0))})
	cases.append({"name": "slow", "want": "OBSTRUCT_TRAFFIC", "time": 14.0, "start": func():
			_put(_at(_half("ew_0_1"), 10.0, 1.9), _dir(_half("ew_0_1")), 1.5); bot = _bot(_half("ew_0_1"), 0.5),
		"run": func(s): _go(_dir(_half("ew_0_1")) * 1.6); bot.progress = 1.0 + 1.6 * s; bot._bypass_phase = 0; bot._lc_state = 0; bot.h_offset = 0.0})
	# проезд каждого участка по левой полосе в обе стороны: без замечаний и с зачётом
	for s in CityMap.segments():
		var tile := "%s_%d_%d" % s
		for back in [false, true]:
			cases.append({"name": "drive %s%s" % [tile, " back" if back else ""], "want": "", "time": 7.0, "drill": true,
				"start": func(): _put(_at(_half(tile, back), 1.0, 1.875), _dir(_half(tile, back)), 10.0),
				"run": func(_s): _go(_dir(_half(tile, back)) * 10.0)})

# следующая полоса прямо, а не налево
func _straight(b):
	var lane = b.get_parent()
	for n in lane.next_lanes:
		if not lane.next_is_left.has(n):
			return n
	return null

func _bot(half: Dictionary, at: float):
	var b = load("res://scripts/ai/TrafficVehicleFactory.gd").spawn_traffic_vehicle(half["left"], 0.0, 0)
	b.progress = at
	b._current_speed_ms = 9.0
	return b

func _next() -> void:
	i += 1
	t = 0.0
	codes.clear()
	results.clear()
	pdd._cooldowns.clear()
	car.current_gear = 1
	if bot and is_instance_valid(bot):
		bot.free()
	bot = null
	if i < cases.size():
		drills._street = {}
		drills._skip = []
		rules._went = []
		rules._turn_at = {}
		rules._in_junction = false
		rules._stop_t = 0.0
		rules._reverse_m = 0.0
		rules._sidewalk_m = 0.0
		rules._slow_t = 0.0
		rules._oncoming_age = 99.0
		drills.done.clear()
		cases[i]["start"].call()

func _physics_process(delta: float) -> bool:
	frame += 1
	if frame < 20:
		return false
	if frame == 20:
		rules = scn.get_node("StreetRules")
		drills = scn.get_node("StreetDrills")
		pdd.violation_recorded.connect(func(c, _a, _b, _c, _d): codes.append(c))
		drills.drill_finished.connect(func(ok, _a, _b, _c): results.append(ok))
		_check_people()
		return false
	if frame < 60 * 9:
		return _people_step()
	if frame == 60 * 9:
		for g in ["city_bots", "pedestrians"]:
			for n in get_nodes_in_group(g):
				n.free()
		_build()
		_next()
		return false
	if i >= cases.size():
		print("street_rules_test: %s, %d cases (%d failures)" % ["OK" if fails == 0 else "FAILED", cases.size(), fails])
		quit(1 if fails > 0 else 0)
		return true
	t += delta
	var c: Dictionary = cases[i]
	if t < 0.06: # замечания от самой перестановки машины не считаем
		codes.clear()
	c["run"].call(t)
	if t >= c["time"]:
		var got := codes.filter(func(x): return not x in IGNORE)
		var want: String = c["want"]
		if want == "" and not got.is_empty():
			_fail("%s: unexpected %s" % [c["name"], got])
		elif want != "" and not want in got:
			_fail("%s: expected %s, got %s" % [c["name"], want, codes])
		elif c.has("drill") and results.is_empty():
			_fail("%s: the check did not finish" % c["name"])
		_next()
	return false

# Едем к «зебре» 36 км/ч: человек должен выйти, а проезд мимо него — дать нарушение
var _crossed := false
func _check_people() -> void:
	for n in get_nodes_in_group("city_bots"):
		n.free()
	var half := _half("ns_0_0")
	_put(_at(half, -30.0, 1.875), _dir(half), 0.0)

func _people_step() -> bool:
	var half := _half("ns_0_0")
	if frame < 60:
		_go(Vector3.ZERO)
	else:
		_go(_dir(half) * 10.0)
	var cw = half["mid_crosswalk"]
	for p in get_nodes_in_group("pedestrians"):
		if p.crosswalk == cw and p.phase == 1:
			if not _crossed:
				print("pedestrian steps out %.0f m ahead of the car" % (cw.global_position - car.global_position).length())
			_crossed = true
	if frame == 60 * 9 - 1:
		if not _crossed: _fail("nobody crosses in front of the player")
		if not "PEDESTRIAN_YIELD" in codes and not "BLIND_PEDESTRIAN_YIELD" in codes: _fail("driving past the pedestrian is not reported: %s" % [codes])
	return false
