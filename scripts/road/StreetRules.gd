class_name StreetRules
extends Node
# v8.12: проверки водителя, которые действуют на каждой улице, а не только у перекрёстков и камер:
# остановка в запрещённом месте, разворот вне перекрёстка, задний ход там, где он запрещён, левый поворот
# без уступки встречным, езда по тротуару, помеха движению.
# Номера пунктов — по действующим ПДД РК (приказ МВД РК № 534 от 30.06.2023, редакция от 20.11.2026).

const Sev := TrafficViolation.Severity
const HINT_S := 3.0     # через столько секунд стоянки подсказываем
const REPORT_S := 8.0   # а через столько засчитываем нарушение
const BUS_STOP_ZONE := 15.0
const JUNCTION_ZONE := 30.0
const BUS_STOP_P := 32.0 # остановка: метров от начала участка по ходу движения

var roads: CityRoads
var instructor: DrivingInstructor

var _car: PlayerCarController
var _last_pos := Vector3.INF
var _moved := 0.0
var _stop_t := 0.0
var _jam_t := 0.0
var _reverse_m := 0.0
var _sidewalk_m := 0.0
var _slow_t := 0.0
var _went := []             # [участок, направление], по которому ехали последним
var _turn_at := {}          # где машина стояла поперёк дороги
var _entry_fwd := Vector3.ZERO
var _in_junction := false
var _left_checked := false
var _oncoming_age := 99.0

func _ready() -> void:
	PddManager.violation_recorded.connect(func(code, _a, _d, _p, _t): if code == "ONCOMING_LANE": _oncoming_age = 0.0)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay or not PddManager.is_exam_active:
		return
	_car = PddManager.player_node as PlayerCarController
	if _car == null or not is_instance_valid(_car) or _car.telemetry == null:
		return
	if _car.global_position.distance_to(_last_pos) > 5.0: # машину вернули на дорогу или переставили
		_went = []
		_turn_at = {}
		_in_junction = false
	_last_pos = _car.global_position
	var tel := _car.telemetry
	var step := tel.speed_kmh / 3.6 * delta if not tel.is_stopped else 0.0
	_moved += step
	_oncoming_age += delta
	var loc := CityMap.locate(_car.global_position)
	var fwd := heading()
	var way := describe(loc, fwd)
	_check_junction_left_turn(loc, fwd)
	_check_u_turn(loc, way, fwd)
	_check_reverse(loc, way, step)
	_check_sidewalk(loc, fwd, step)
	_check_stop(delta, loc, way)
	_check_slow(delta, way)

func heading() -> Vector3:
	var f := _car.global_transform.basis.z
	f.y = 0.0
	return f.normalized()

# Как машина стоит на участке: {"dir", "p", "ahead", "right", "node", "tile"}.
# p — метров от начала участка по ходу движения, ahead — до края перекрёстка, right — от осевой вправо.
# Пусто, если машина стоит поперёк или не на улице.
static func describe(loc: Dictionary, fwd: Vector3) -> Dictionary:
	if loc.get("kind", "") != "street":
		return {}
	var ns: bool = loc["axis"] == "ns"
	var f := fwd.z if ns else fwd.x
	if absf(f) < 0.7:
		return {}
	var s := signf(f)
	var p: float = CityMap.ROAD_LEN * 0.5 + float(loc["along"]) * s
	var a := Vector2i(loc["ix"], loc["iz"])
	var b := a + (Vector2i(0, 1) if ns else Vector2i(1, 0))
	return {
		"dir": (2 if s > 0.0 else 0) if ns else (1 if s > 0.0 else 3),
		"p": p, "ahead": CityMap.ROAD_LEN - p,
		"right": float(loc["side"]) * (-s if ns else s),
		"node": b if s > 0.0 else a,
		"tile": tile_name(loc),
	}

static func tile_name(loc: Dictionary) -> String:
	return "Road_%s_%d_%d" % [loc["axis"], loc["ix"], loc["iz"]]

func _report(code: String, article: String, text: String, points: int, cooldown: float = 8.0) -> void:
	PddManager.register_violation(code, article, text, points, cooldown)

# --- где что стоит -----------------------------------------------------------------------

# «Зебры» участка: метров от начала участка по ходу движения
func _crossings(way: Dictionary) -> Array[float]:
	var out: Array[float] = [2.0, CityMap.ROAD_LEN - 2.0]
	var cw: CrosswalkTrigger = roads.roads[way["tile"]]["mid_crosswalk"]
	if cw:
		out.append(float(describe(CityMap.locate(cw.global_position), heading()).get("p", -99.0)))
	return out

func _has_bus_stop(way: Dictionary) -> bool:
	return (roads.roads[way["tile"]]["right"] as LanePath).lane_type == LanePath.LaneType.BUS_LANE

func _drill(loc: Dictionary) -> String:
	return CityMap.drill_at(loc["axis"], loc["ix"], loc["iz"])

# Почему машина законно стоит или едет медленно: "signal", "car", "person", "yield", "obstacle" или ""
func _reason(way: Dictionary, look: float) -> String:
	if not way.is_empty():
		var half := roads.half_at(way["node"], way["dir"])
		var line: StopLineTrigger = half.get("stop_line")
		# стоять далеко от красного без машин впереди незачем, а подъезжать к нему медленно можно
		if line and way["ahead"] < (20.0 if look < 20.0 else 60.0) and line.is_blocked_for_approach(heading()):
			return "signal"
		if roads.control_at(way["node"], way["dir"]) != CityRoads.Ctl.TRAFFIC_LIGHT and way["ahead"] < 16.0:
			return "yield"
	var fwd := heading()
	var right := fwd.cross(Vector3.UP)
	for n in get_tree().get_nodes_in_group("city_bots"):
		var bot := n as TrafficCarAI
		var rel := bot.global_position - _car.global_position
		var along := rel.dot(fwd)
		if bot.is_emergency and rel.length() < 40.0:
			return "yield"
		if along > 0.0 and along < look and absf(rel.dot(right)) < 2.4:
			return "car"
	for n in get_tree().get_nodes_in_group("pedestrians"):
		var rel := (n as Node3D).global_position - _car.global_position
		if (n as Node3D).visible and rel.dot(fwd) > -1.0 and rel.dot(fwd) < look and absf(rel.dot(right)) < 9.0:
			return "person"
	for n in get_tree().get_nodes_in_group("roadworks"):
		var rel := (n as Node3D).global_position - _car.global_position
		if rel.dot(fwd) > 0.0 and rel.dot(fwd) < look + 6.0 and absf(rel.dot(right)) < 2.4:
			return "obstacle"
	return ""

# --- остановка (п. 84, 87, 92, 109) --------------------------------------------------------

func _check_stop(delta: float, loc: Dictionary, way: Dictionary) -> void:
	if not _car.telemetry.is_stopped:
		_stop_t = 0.0
		_jam_t = 0.0
		return
	# только что начали поездку, задний ход, заглохли или инструктор сам попросил остановиться
	if _moved < 15.0 or _car.current_gear < 0 or not _car.engine_running:
		return
	if instructor and instructor.has_active_task and instructor.expected_turn == LanePath.TurnDirection.PULL_OVER:
		return
	if way.is_empty():
		return
	var why := _reason(way, 14.0)
	if why == "car":
		_check_jam(delta, way)
	if why != "":
		_stop_t = 0.0
		return
	var place := stop_place(loc, way)
	if place.is_empty():
		return
	_stop_t += delta
	if _stop_t > HINT_S and _stop_t < REPORT_S:
		_car.show_hint(tr("⚠ Здесь остановка запрещена: %s. Проезжайте дальше") % place["where"], 0.5)
	elif _stop_t >= REPORT_S:
		_stop_t = 0.0
		_moved = 0.0
		_report(place["code"], place["article"], tr("Остановка запрещена: %s") % place["where"], place["points"])

# Запрещено ли здесь останавливаться. Пусто — можно.
func stop_place(loc: Dictionary, way: Dictionary) -> Dictionary:
	for z in _crossings(way):
		# центр машины: на самой «зебре» или бампером ближе 5 м перед ней
		if way["p"] > z - 8.6 and way["p"] < z + 3.4:
			return {"code": "STOP_ON_CROSSWALK", "article": tr("п. 87 ПДД РК"), "where": tr("пешеходный переход или ближе 5 м перед ним"), "points": Sev.MODERATE}
	if _has_bus_stop(way) and way["right"] > CityMap.HALF_NODE * 0.5 and absf(way["p"] - BUS_STOP_P) < BUS_STOP_ZONE:
		return {"code": "STOP_AT_BUS_STOP", "article": tr("п. 87 ПДД РК"), "where": tr("ближе 15 м от автобусной остановки"), "points": Sev.MINOR}
	if _drill(loc) == "no_stopping" and way["p"] > 12.0:
		return {"code": "STOP_UNDER_SIGN", "article": tr("Знак 3.27 ПДД РК"), "where": tr("действует знак «Остановка запрещена»"), "points": Sev.MINOR}
	if minf(way["p"], way["ahead"]) < JUNCTION_ZONE:
		return {"code": "STOP_NEAR_JUNCTION", "article": tr("п. 87 ПДД РК"), "where": tr("ближе 30 м от перекрёстка"), "points": Sev.MINOR}
	if way["right"] < CityMap.HALF_NODE * 0.5:
		return {"code": "STOP_IN_LEFT_LANE", "article": tr("п. 84 ПДД РК"), "where": tr("останавливаться можно только у правого края"), "points": Sev.MINOR}
	return {}

# Встали на «зебре» в заторе: на переход нельзя въезжать, если за ним нет места
func _check_jam(delta: float, way: Dictionary) -> void:
	for z in _crossings(way):
		if absf(way["p"] - z) < 2.3:
			_jam_t += delta
			if _jam_t > HINT_S:
				_jam_t = -20.0
				_report("CROSSWALK_JAM", tr("п. 109 ПДД РК"), tr("Въезд на пешеходный переход, за которым образовался затор"), Sev.MINOR)

# --- разворот (п. 58, 61) -------------------------------------------------------------------

func _check_u_turn(loc: Dictionary, way: Dictionary, fwd: Vector3) -> void:
	if loc.get("kind", "") != "street":
		_went = []
		_turn_at = {}
		return
	if way.is_empty():
		_turn_at = loc
		return
	if way["right"] < 0.3 or _car.current_gear < 0:
		return # ещё не на своей стороне
	var now := [way["tile"], way["dir"]]
	if _went.size() == 2 and _went[0] == now[0] and _went[1] != now[1]:
		var at := describe(_turn_at, fwd) if not _turn_at.is_empty() else way
		if at.is_empty():
			at = way
		var on_zebra := false
		for z in _crossings(at):
			on_zebra = on_zebra or absf(at["p"] - z) < 3.4
		var opposite_p: float = CityMap.ROAD_LEN - at["p"]
		if on_zebra:
			_report("U_TURN_CROSSWALK", tr("п. 58 ПДД РК"), tr("Разворот на пешеходном переходе запрещён"), Sev.CRITICAL)
		elif _has_bus_stop(at) and (absf(at["p"] - BUS_STOP_P) < BUS_STOP_ZONE or absf(opposite_p - BUS_STOP_P) < BUS_STOP_ZONE):
			_report("U_TURN_BUS_STOP", tr("п. 58 ПДД РК"), tr("Разворот у остановки автобуса запрещён"), Sev.CRITICAL)
		elif _oncoming_age > 12.0: # тот же манёвр уже засчитан как выезд на встречную
			_report("U_TURN_SOLID", tr("п. 61 ПДД РК, разметка 1.3"), tr("Разворот через двойную сплошную: разворачивайтесь на перекрёстке"), Sev.CRITICAL)
	_went = now
	_turn_at = {}

# --- задний ход (п. 59) ----------------------------------------------------------------------

func _check_reverse(loc: Dictionary, way: Dictionary, step: float) -> void:
	var back := _car.current_gear < 0 and _car.linear_velocity.dot(_car.global_transform.basis.z) < -0.3
	var where := ""
	if back:
		if loc.get("kind", "") == "junction":
			where = tr("на перекрёстке")
		elif not way.is_empty():
			for z in _crossings(way):
				if absf(way["p"] - z) < 3.4:
					where = tr("на пешеходном переходе")
			if where == "" and _has_bus_stop(way) and way["right"] > CityMap.HALF_NODE * 0.5 and absf(way["p"] - BUS_STOP_P) < 6.0:
				where = tr("у остановки автобуса")
	if where == "":
		if not back:
			_reverse_m = 0.0
		return
	_reverse_m += step
	if _reverse_m < 3.0:
		_car.show_hint(tr("⚠ Задний ход здесь запрещён: %s") % where, 1.0)
	else:
		_reverse_m = -25.0 # один манёвр — одно замечание
		_report("REVERSE_FORBIDDEN", tr("п. 59 ПДД РК"), tr("Движение задним ходом %s запрещено") % where, Sev.MODERATE)

# --- левый поворот (п. 95, 104) ----------------------------------------------------------------

func _check_junction_left_turn(loc: Dictionary, fwd: Vector3) -> void:
	if loc.get("kind", "") != "junction":
		_in_junction = false
		return
	if not _in_junction:
		_in_junction = true
		_entry_fwd = fwd
		_left_checked = false
	if _left_checked or loc["node"] == CityMap.ROUNDABOUT or _car.telemetry.speed_kmh < 5.0:
		return
	# руль уже повёрнут влево, и машина пересекает путь встречным
	if _entry_fwd.cross(fwd).y < 0.3:
		return
	var left := Vector3.UP.cross(_entry_fwd)
	for n in get_tree().get_nodes_in_group("city_bots"):
		var bot := n as TrafficCarAI
		var speed := bot.get_speed_ms()
		if speed < 3.0 or bot.is_turning() or (-bot.global_transform.basis.z).dot(_entry_fwd) > -0.7:
			continue
		var rel := bot.global_position - _car.global_position
		var along := rel.dot(_entry_fwd)
		var side := rel.dot(left)
		if along > 1.0 and side > 0.5 and side < 8.0 and along / speed < 1.8:
			_left_checked = true
			_report("LEFT_TURN_YIELD", tr("п. 95 ПДД РК") if not loc["node"] in CityMap.EQUAL_NODES else tr("п. 104 ПДД РК"),
				tr("При повороте налево не уступил дорогу встречному транспорту"), Sev.CRITICAL)
			return

# --- тротуар (п. 68) -----------------------------------------------------------------------------

func _check_sidewalk(loc: Dictionary, fwd: Vector3, step: float) -> void:
	var at := {}
	if loc.is_empty():
		at = CityMap.locate(_car.global_position, 13.0)
	if at.get("kind", "") != "street" or absf(at["side"]) < 8.6 or describe(at, fwd).is_empty() \
			or (at["axis"] == "ew" and at["iz"] == CityMap.ROW_SATPAYEV and at["ix"] == CityMap.COL_ABYLAI and absf(at["along"]) < 14.0): # парковочный карман
		_sidewalk_m = 0.0
		return
	_sidewalk_m += step
	if _sidewalk_m > 7.0:
		_sidewalk_m = -40.0
		_report("SIDEWALK_DRIVE", tr("п. 68 ПДД РК"), tr("Движение по тротуару запрещено"), Sev.MODERATE)

# --- помеха движению (п. 76) ----------------------------------------------------------------------

func _check_slow(delta: float, way: Dictionary) -> void:
	var v := _car.telemetry.speed_kmh
	if way.is_empty() or v < 3.0 or v > 15.0 or _car.current_gear < 0 or not _someone_behind() or _reason(way, 30.0) != "":
		_slow_t = maxf(0.0, _slow_t - delta * 2.0)
		return
	_slow_t += delta
	if _slow_t > 6.0 and _slow_t < 12.0:
		_car.show_hint(tr("⚠ Вы задерживаете машины сзади. Прибавьте скорость, если дорога свободна"), 0.5)
	elif _slow_t >= 12.0:
		_slow_t = 0.0
		_report("OBSTRUCT_TRAFFIC", tr("п. 76 ПДД РК"), tr("Слишком медленная езда без причины мешает другим водителям"), Sev.MINOR, 20.0)

func _someone_behind() -> bool:
	var fwd := heading()
	var right := fwd.cross(Vector3.UP)
	for n in get_tree().get_nodes_in_group("city_bots"):
		var rel := (n as Node3D).global_position - _car.global_position
		if rel.dot(fwd) < 0.0 and rel.dot(fwd) > -16.0 and absf(rel.dot(right)) < 2.4:
			return true
	return false
