class_name IcePatchTrigger
extends Area3D

@export var ice_friction_slip: float = 0.85

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerCarController:
		body.set_black_ice_state(true, ice_friction_slip)

func _on_body_exited(body: Node3D) -> void:
	if body is PlayerCarController:
		body.set_black_ice_state(false, GameSettings.get_road_friction_slip())
