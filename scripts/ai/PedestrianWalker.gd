class_name PedestrianWalker
extends CharacterBody3D

@export var point_a: Vector3
@export var point_b: Vector3
@export var walk_speed: float = 1.4
@export var crosswalk: CrosswalkTrigger
@export var archetype_name: String = "Прохожий"
@export var is_blind: bool = false
@export var is_wheeled: bool = false
@export var is_quadruped: bool = false

var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var companion_legs: Array[Node3D] = []
var dog_tail: Node3D

var _going_to_b: bool = true
var _walk_cycle: float = 0.0

func _ready() -> void:
	add_to_group("pedestrians")
	global_position = point_a

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz:
		return

	var waiting_for_green := false
	if crosswalk and crosswalk.is_regulated_by_traffic_light and not crosswalk.pedestrian_light_is_green and not is_blind:
		var dist_to_ends := minf(global_position.distance_to(point_a), global_position.distance_to(point_b))
		if dist_to_ends < 2.2:
			waiting_for_green = true

	if waiting_for_green:
		_animate_idle(delta)
		return

	var target := point_b if _going_to_b else point_a
	var diff := target - global_position
	diff.y = 0.0
	if diff.length() < 0.38:
		_going_to_b = not _going_to_b
		return

	var dir := diff.normalized()
	global_position += dir * walk_speed * delta
	look_at(global_position + dir, Vector3.UP)
	_animate_walk(delta)

func _animate_walk(delta: float) -> void:
	_walk_cycle += delta * walk_speed * (7.5 if is_quadruped else 5.2)
	var swing := sin(_walk_cycle) * 0.55

	if not is_wheeled:
		if left_leg: left_leg.rotation.x = swing
		if right_leg: right_leg.rotation.x = -swing
		if left_arm: left_arm.rotation.x = -swing * 0.65
		if right_arm: right_arm.rotation.x = swing * 0.65

	for i in range(companion_legs.size()):
		var cl := companion_legs[i]
		if cl:
			cl.rotation.x = swing if (i % 2 == 0) else -swing

	if dog_tail:
		dog_tail.rotation.z = sin(_walk_cycle * 1.8) * 0.45

func _animate_idle(delta: float) -> void:
	if left_leg: left_leg.rotation.x = move_toward(left_leg.rotation.x, 0.0, 4.0 * delta)
	if right_leg: right_leg.rotation.x = move_toward(right_leg.rotation.x, 0.0, 4.0 * delta)
	if left_arm: left_arm.rotation.x = move_toward(left_arm.rotation.x, 0.0, 4.0 * delta)
	if right_arm: right_arm.rotation.x = move_toward(right_arm.rotation.x, 0.0, 4.0 * delta)
	if dog_tail:
		dog_tail.rotation.z = sin(Time.get_ticks_msec() * 0.01) * 0.35
