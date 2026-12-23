class_name CityLife
extends Node
# v8.11: город в четыре с лишним раза больше, а телефон тот же. Машин и пешеходов столько же, но они всегда
# рядом с игроком: кто остался далеко позади, появляется на соседних улицах, за пределами обзора.

static var instance: CityLife = null

const BOT_FAR := 175.0
const BOT_NEAR_MIN := 70.0
const BOT_NEAR_MAX := 150.0
const PED_FAR := 150.0
const PED_NEAR_MIN := 35.0
const PED_NEAR_MAX := 100.0

var _lanes: Array[LanePath] = []
var _routes: Array = []  # [a, b, «зебра» или null]
var _timer := 1.0

func _enter_tree() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null

func add_road(half: Dictionary) -> void:
	for side in ["right", "left"]:
		_lanes.append(half[side])

func add_crosswalk(cw: CrosswalkTrigger) -> void:
	# концы перехода — у бордюров, с каждой стороны улицы
	var a := cw.to_global(Vector3(-8.5, 0, 0))
	var b := cw.to_global(Vector3(8.5, 0, 0))
	a.y = 0.08
	b.y = 0.08
	_routes.append([a, b, cw])

func add_sidewalk(a: Vector3, b: Vector3) -> void:
	_routes.append([a, b, null])

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	var player := PddManager.player_node as Node3D
	if not player or not is_instance_valid(player):
		return
	for n in get_tree().get_nodes_in_group("city_bots"):
		if (n as Node3D).global_position.distance_to(player.global_position) > BOT_FAR:
			relocate_bot(n)
	for n in get_tree().get_nodes_in_group("pedestrians"):
		var p := n as PedestrianWalker
		if p and not p.held and p.global_position.distance_to(player.global_position) > PED_FAR:
			_relocate_ped(p, player.global_position)

func _hidden(pos: Vector3, from: Vector3, min_seen: float) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var d := pos - from
	d.y = 0.0
	return d.length() > min_seen or (-cam.global_transform.basis.z).dot(d.normalized()) < 0.35

func relocate_bot(bot: TrafficCarAI) -> void:
	var player := PddManager.player_node as Node3D
	var from := player.global_position if player and is_instance_valid(player) else Vector3.ZERO
	for attempt in range(14):
		var lane: LanePath = _lanes.pick_random()
		if lane.lane_type == LanePath.LaneType.BUS_LANE and not bot.is_bus:
			continue
		var at := randf_range(6.0, lane.curve.get_baked_length() * 0.55)
		var pos := lane.to_global(lane.curve.sample_baked(at))
		var d := pos.distance_to(from)
		if d < BOT_NEAR_MIN or d > BOT_NEAR_MAX or not _hidden(pos, from, 125.0):
			continue
		if _lane_free(pos, bot):
			bot.relocate(lane, at)
			return

func _lane_free(pos: Vector3, me: Node) -> bool:
	for n in get_tree().get_nodes_in_group("city_bots"):
		if n != me and (n as Node3D).global_position.distance_to(pos) < 16.0:
			return false
	return true

# Поставить по человеку с каждой стороны «зебры» (их там пока нет и игрок далеко). Берём самых дальних от игрока.
func bring_pedestrians(cw: CrosswalkTrigger) -> Array[PedestrianWalker]:
	var out: Array[PedestrianWalker] = []
	var player := PddManager.player_node as Node3D
	if player == null:
		return out
	var from := player.global_position
	var free: Array[PedestrianWalker] = []
	for n in get_tree().get_nodes_in_group("pedestrians"):
		var p := n as PedestrianWalker
		if p and not p.held and not p.is_quadruped and p.phase != PedestrianWalker.Phase.CROSSING \
				and (not p.visible or _hidden(p.global_position, from, 85.0)):
			free.append(p)
	free.sort_custom(func(a, b): return a.global_position.distance_squared_to(from) > b.global_position.distance_squared_to(from))
	for r in _routes:
		if r[2] != cw:
			continue
		for i in range(mini(2, free.size())):
			free[i].assign(r[0], r[1], cw)
			free[i].wait_for_player(i == 0)
			out.append(free[i])
	return out

func _relocate_ped(p: PedestrianWalker, from: Vector3) -> void:
	for attempt in range(14):
		var r: Array = _routes.pick_random()
		var a: Vector3 = r[0]
		var d := a.distance_to(from)
		if d < PED_NEAR_MIN or d > PED_NEAR_MAX or not _hidden(a, from, 85.0):
			continue
		var used := false
		for n in get_tree().get_nodes_in_group("pedestrians"):
			if n != p and (n as PedestrianWalker).point_a.distance_to(a) < 1.0:
				used = true
				break
		if used:
			continue
		if randf() < 0.5:
			p.assign(a, r[1], r[2])
		else:
			p.assign(r[1], a, r[2])
		return
