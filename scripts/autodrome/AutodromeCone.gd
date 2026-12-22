class_name AutodromeCone
extends Area3D

var _hit_cooldown: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if PddManager.is_paused_for_quiz:
		return
	if _hit_cooldown > 0.0:
		_hit_cooldown -= delta

func _on_body_entered(body: Node3D) -> void:
	if _hit_cooldown > 0.0:
		return
	if body is PlayerCarController:
		_hit_cooldown = 3.5
		PddManager.register_violation(
			"AUTODROME_CONE_HIT",
			tr("Регламент СпецЦОНа (Автодром)"),
			tr("Наезд на ограничительный конус / пересечение линии разметки упражнения"),
			TrafficViolation.Severity.MODERATE,
			3.0
		)
