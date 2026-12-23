class_name SpeedBumpTrigger
extends Area3D

@export var max_safe_kmh: float = 42.0 # у школы лимит 40

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if telemetry and telemetry.speed_kmh > max_safe_kmh:
		PddManager.register_violation(
			"SPEED_BUMP_FAST",
			tr("п. 10.1 / Зона школы"),
			tr("Проезд искусственной неровности («лежачего полицейского») у школы на высокой скорости (%d км/ч)") % int(telemetry.speed_kmh),
			TrafficViolation.Severity.MINOR,
			5.0
		)
