class_name LaneTracker
extends Node

@export var telemetry: CarTelemetry
@export var max_lane_half_width: float = 2.05

var _lanes: Array[LanePath] = []
var _mids: Array[Vector3] = [] # x, z середины и радиус

func _collect_lanes() -> void:
	for node in get_tree().get_nodes_in_group("lanes"):
		var lane := node as LanePath
		if lane and lane.curve:
			var n := lane.curve.get_baked_length()
			var m := lane.to_global(lane.curve.sample_baked(n * 0.5))
			_lanes.append(lane)
			_mids.append(Vector3(m.x, m.z, n * 0.5 + max_lane_half_width + 1.0))

func _physics_process(_delta: float) -> void:
	if PddManager.is_paused_for_quiz or not telemetry or not telemetry.car_body:
		return

	var car_pos := telemetry.car_body.global_position
	var closest_lane: LanePath = null
	var min_dist := max_lane_half_width

	if _lanes.is_empty():
		_collect_lanes()
	for i in range(_lanes.size()):
		# v8.11: полос в четыре с лишним раза больше — дальние отсекаем по грубому расстоянию
		var mid := _mids[i]
		if absf(car_pos.x - mid.x) > mid.z or absf(car_pos.z - mid.y) > mid.z:
			continue
		var lane := _lanes[i]
		if not is_instance_valid(lane):
			continue

		var local_pos := lane.to_local(car_pos)
		var closest_point := lane.curve.get_closest_point(local_pos)
		var world_closest := lane.to_global(closest_point)

		var flat_dist := Vector2(car_pos.x, car_pos.z).distance_to(Vector2(world_closest.x, world_closest.z))
		if flat_dist < min_dist:
			min_dist = flat_dist
			closest_lane = lane

	telemetry.set_current_lane(closest_lane)
