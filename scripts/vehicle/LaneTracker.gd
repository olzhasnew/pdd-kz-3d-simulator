class_name LaneTracker
extends Node

@export var telemetry: CarTelemetry
@export var max_lane_half_width: float = 2.05

func _physics_process(_delta: float) -> void:
	if PddManager.is_paused_for_quiz or not telemetry or not telemetry.car_body:
		return

	var car_pos := telemetry.car_body.global_position
	var closest_lane: LanePath = null
	var min_dist := max_lane_half_width

	for node in get_tree().get_nodes_in_group("lanes"):
		var lane := node as LanePath
		if not lane or not lane.curve:
			continue

		var local_pos := lane.to_local(car_pos)
		var closest_point := lane.curve.get_closest_point(local_pos)
		var world_closest := lane.to_global(closest_point)

		var flat_dist := Vector2(car_pos.x, car_pos.z).distance_to(Vector2(world_closest.x, world_closest.z))
		if flat_dist < min_dist:
			min_dist = flat_dist
			closest_lane = lane

	telemetry.set_current_lane(closest_lane)
