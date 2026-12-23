class_name SightsTracker
extends Node
# v8.11: достопримечательности. Подъезжаете к зданию в свободной поездке — открывается карточка с его историей.
# Открытые места запоминаются между запусками и отмечены на мини-карте.

signal sight_opened(sight: Dictionary, opened_count: int, total: int)

const SAVE_PATH := "user://sights.json"

static var opened := {}

var _timer := 1.5
var _sights: Array[Dictionary] = []

static func load_opened() -> void:
	opened.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Array:
		for s in CityMap.sights():
			if s["id"] in parsed:
				opened[s["id"]] = true

static func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(opened.keys()))

func _ready() -> void:
	add_to_group("sights_tracker")
	_sights = CityMap.sights()
	load_opened()

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.4
	var car := PddManager.player_node as Node3D
	if car == null or not is_instance_valid(car):
		return
	var at := Vector2(car.global_position.x, car.global_position.z)
	for s in _sights:
		if not opened.has(s["id"]) and at.distance_to(s["pos"]) < float(s["radius"]):
			opened[s["id"]] = true
			_save()
			_timer = 8.0 # соседнее место подождёт, пока читают карточку
			sight_opened.emit(s, opened.size(), _sights.size())
			return
