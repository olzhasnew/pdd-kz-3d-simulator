class_name StreetDrills
extends Node
# v8.12: на каждом участке улицы своя проверка ПДД, и ещё несколько — на особых перекрёстках и ж/д переезде.
# Проехали участок без нарушений — проверка пройдена и отмечена на мини-карте. Пройденное запоминается.

signal drill_started(title: String, task: String)
signal drill_finished(passed: bool, title: String, done_count: int, total: int)

const SAVE_PATH := "user://drills.json"
const START_P := 25.0   # проверка начинается, если въехали на участок не дальше этого
const FINISH_P := 58.0  # ситуация позади, до следующего перекрёстка ещё далеко
const NODE_NEAR := 18.0

static var done := {}

var roads: CityRoads
var _street := {}      # {"key", "tile", "dir", "bad"}
var _node := {}        # {"key", "inside", "bad", ...}
var _skip := []        # участок и направление, где проверка уже закончилась
var _timer := 0.0
var _called := {}      # «зебра» → {"until", "people"}
var _clock := 0.0

# Ключ → [место на карте, вид]
static func all_drills() -> Dictionary:
	var out := {}
	for s in CityMap.segments():
		var a := CityMap.node_pos(s[1], s[2])
		var b := CityMap.node_pos(s[1], s[2] + 1) if s[0] == "ns" else CityMap.node_pos(s[1] + 1, s[2])
		out["%s_%d_%d" % s] = [Vector2(a.x + b.x, a.z + b.z) * 0.5, CityMap.drill_at(s[0], s[1], s[2])]
	for n in special_nodes():
		out["node_%d_%d" % [n.x, n.y]] = [Vector2(CityMap.XS[n.x], CityMap.ZS[n.y]), special_nodes()[n]]
	out["rail"] = [Vector2(CityMap.XS[CityMap.COL_NAZARBAYEV], CityMap.RAIL_Z), "rail"]
	return out

static func special_nodes() -> Dictionary:
	var out := {CityMap.ROUNDABOUT: "roundabout"}
	for n in CityMap.STOP_NODES: out[n] = "stop"
	for n in CityMap.GIVE_WAY_NODES: out[n] = "give_way"
	for n in CityMap.EQUAL_NODES: out[n] = "equal"
	if GameSettings.enable_regulator_in_city:
		out[Vector2i(CityMap.COL_ABYLAI, CityMap.ROW_TOLE_BI)] = "regulator"
	return out

# [название, что сделать]
static func texts() -> Dictionary:
	return {
		"crossing": ["Пешеходный переход без светофора", "Сбавьте скорость и пропустите пешехода, который переходит дорогу (п. 106)."],
		"obstacle": ["Препятствие в правой полосе", "Включите левый поворотник, убедитесь, что слева свободно, и объезжайте (п. 47)."],
		"school": ["Школа", "Не быстрее 40 км/ч. Впереди лежачий полицейский, рядом дети."],
		"no_stopping": ["Знак «Остановка запрещена»", "Проезжайте участок без остановки (знак 3.27)."],
		"bus_lane": ["Полоса для автобусов", "Держитесь левой полосы: правая занята маршрутным транспортом (п. 126)."],
		"camera": ["Камера «Сергек»", "Соблюдайте лимит скорости и свою полосу (п. 72)."],
		"limit": ["Ограничение скорости", "Не быстрее 40 км/ч. Справа паркуются машины (п. 72)."],
		"stop": ["Знак STOP", "На поперечной улице полностью остановитесь у стоп-линии и уступите главной дороге."],
		"give_way": ["Знак «Уступите дорогу»", "С поперечной улицы уступите машинам на главной дороге (п. 101)."],
		"equal": ["Равнозначный перекрёсток", "Светофора нет. Уступите тем, кто приближается справа (п. 103)."],
		"roundabout": ["Круговое движение", "Уступите машинам, которые уже едут по кольцу."],
		"regulator": ["Регулировщик", "Его жесты важнее светофора."],
		"rail": ["Железнодорожный переезд", "Не выезжайте на красный сигнал и не останавливайтесь на рельсах (п. 113–117)."],
	}

static func load_done() -> void:
	done.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Array:
		for key in all_drills():
			if key in parsed:
				done[key] = true

func _ready() -> void:
	add_to_group("street_drills")
	load_done()
	PddManager.violation_recorded.connect(_on_violation)

func _on_violation(_code: String, _a: String, _d: String, _p: int, _t: int) -> void:
	for d in [_street, _node]:
		if not d.is_empty():
			d["bad"] = true

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay or not PddManager.is_exam_active:
		return
	_clock += delta
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.1
	var car := PddManager.player_node as Node3D
	if car == null or not is_instance_valid(car):
		return
	var fwd := car.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var loc := CityMap.locate(car.global_position)
	var way := StreetRules.describe(loc, fwd)
	_track_street(loc, way)
	_track_node(car.global_position, loc)
	_track_people(car as RigidBody3D, fwd, way)

func _track_street(loc: Dictionary, way: Dictionary) -> void:
	if loc.get("kind", "") != "street":
		_street = {}
		_skip = []
		return
	if way.is_empty() or way["right"] < 0.0:
		return
	var here := [way["tile"], way["dir"]]
	if not _street.is_empty() and [_street["tile"], _street["dir"]] != here:
		_street = {}
	if _street.is_empty():
		if way["p"] < START_P and _skip != here:
			_street = {"key": String(way["tile"]).trim_prefix("Road_"), "tile": way["tile"], "dir": way["dir"], "bad": false,
				"kind": CityMap.drill_at(loc["axis"], loc["ix"], loc["iz"])}
			_announce(_street)
	elif way["p"] > FINISH_P:
		_skip = here
		_finish(_street)
		_street = {}

func _track_node(pos: Vector3, loc: Dictionary) -> void:
	if _node.is_empty():
		if absf(pos.x - CityMap.XS[CityMap.COL_NAZARBAYEV]) < 8.0 and absf(pos.z - CityMap.RAIL_Z) < 30.0:
			_node = {"key": "rail", "kind": "rail", "bad": false, "from": signf(pos.z - CityMap.RAIL_Z)}
			_announce(_node)
			return
		var special := special_nodes()
		for n: Vector2i in special:
			if loc.is_empty() or _to_node(pos, n) > NODE_NEAR:
				continue
			_node = {"key": "node_%d_%d" % [n.x, n.y], "kind": special[n], "bad": false, "at": n, "inside": false}
			_announce(_node)
		return
	if _node["key"] == "rail":
		var z := pos.z - CityMap.RAIL_Z
		if signf(z) != _node["from"] and absf(z) > 14.0:
			_finish(_node)
			_node = {}
		elif absf(z) > 36.0:
			_node = {}
		return
	if loc.get("kind", "") == "junction":
		_node["inside"] = true
	elif _to_node(pos, _node["at"]) > (15.0 if _node["inside"] else NODE_NEAR + 2.0):
		if _node["inside"]:
			_finish(_node)
		_node = {}

func _to_node(pos: Vector3, n: Vector2i) -> float:
	return Vector2(pos.x - CityMap.XS[n.x], pos.z - CityMap.ZS[n.y]).length()

func _announce(d: Dictionary) -> void:
	if not done.has(d["key"]):
		var t: Array = texts()[d["kind"]]
		drill_started.emit(tr(t[0]), tr(t[1]))

func _finish(d: Dictionary) -> void:
	var title := tr(texts()[d["kind"]][0])
	var total := all_drills().size()
	if d["bad"]:
		drill_finished.emit(false, title, done.size(), total)
	elif not done.has(d["key"]):
		done[d["key"]] = true
		if GameSettings.current_mode == GameSettings.GameMode.FREE_DRIVE:
			var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			if file:
				file.store_string(JSON.stringify(done.keys()))
		drill_finished.emit(true, title, done.size(), total)

# --- пешеходы на переходах без светофора --------------------------------------------------------

# Заранее ставим людей у ближайших «зебр», а когда ученик выехал на эту улицу — один выходит на дорогу.
func _track_people(car: RigidBody3D, fwd: Vector3, way: Dictionary) -> void:
	if CityLife.instance == null:
		return
	for tile in roads.roads:
		var cw: CrosswalkTrigger = roads.roads[tile]["mid_crosswalk"]
		if cw == null:
			continue
		var d := cw.global_position.distance_to(car.global_position)
		var call: Dictionary = _called.get(cw, {})
		if call.is_empty():
			if d > 60.0 and d < 100.0:
				var people := CityLife.instance.bring_pedestrians(cw)
				if not people.is_empty():
					_called[cw] = {"until": _clock + 45.0, "people": people}
			continue
		if _clock > call["until"] or d > 170.0:
			_release(call)
			if d > 100.0 or d < 60.0 or _clock > call["until"] + 20.0:
				_called.erase(cw)
			continue
		if way.is_empty() or way["tile"] != tile or call["people"].is_empty():
			continue
		var rel := cw.global_position - car.global_position
		var ahead := rel.dot(fwd)
		var v := maxf(car.linear_velocity.dot(fwd), 0.0)
		# успеет ли ученик спокойно остановиться: секунда на реакцию и торможение 4 м/с²
		if ahead < 12.0 + v + v * v / 8.0:
			_release(call)
		elif ahead / maxf(v, 4.0) < 5.5:
			for p: PedestrianWalker in call["people"]:
				if is_instance_valid(p) and p.held and (p.global_position - car.global_position).dot(fwd.cross(Vector3.UP)) > 0.0:
					p.cross_now()
			_release(call)

func _release(call: Dictionary) -> void:
	for p in call["people"]:
		if is_instance_valid(p):
			p.held = false
	call["people"] = []
