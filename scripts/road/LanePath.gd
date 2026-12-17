class_name LanePath
extends Path3D

enum LaneType {
	REGULAR,
	BUS_LANE,
	ONCOMING,
	ROUNDABOUT
}

enum TurnDirection {
	STRAIGHT = 1,
	LEFT = 2,
	RIGHT = 4,
	U_TURN = 8,
	PULL_OVER = 16
}

@export var lane_id: String = "lane_01"
@export var street_name: String = "пр. Абая"
@export var lane_type: LaneType = LaneType.REGULAR
@export var speed_limit_kmh: float = 60.0
@export_flags("Straight:1", "Left:2", "Right:4", "U-Turn:8", "PullOver:16") var allowed_turns: int = 1
@export var bus_lane_active_always: bool = false
@export var is_rightmost_curb_lane: bool = false
@export var next_lanes: Array[LanePath] = []
@export var parallel_lanes: Array[LanePath] = []

func is_bus_lane_restricted_now() -> bool:
	if lane_type != LaneType.BUS_LANE:
		return false
	return bus_lane_active_always or GameSettings.is_rush_hour_bus_lane

func is_turn_allowed(direction: TurnDirection) -> bool:
	return (allowed_turns & direction) != 0

func get_lane_direction_at(world_pos: Vector3) -> Vector3:
	if not curve or curve.get_baked_length() < 0.1:
		return Vector3.FORWARD
	var local_pos := to_local(world_pos)
	var offset := curve.get_closest_offset(local_pos)
	var length := curve.get_baked_length()
	var a := clampf(offset, 0.0, maxf(0.0, length - 0.5))
	var b := minf(a + 0.5, length)
	var p1 := curve.sample_baked(a)
	var p2 := curve.sample_baked(b)
	return (to_global(p2) - to_global(p1)).normalized()
