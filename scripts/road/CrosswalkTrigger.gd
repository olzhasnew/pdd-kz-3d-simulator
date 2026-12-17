class_name CrosswalkTrigger
extends Area3D

@export var is_regulated_by_traffic_light: bool = false
@export var pedestrian_light_is_green: bool = true

var _pedestrians_on_crossing: Array[Node3D] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("pedestrians"):
		if not (body in _pedestrians_on_crossing):
			_pedestrians_on_crossing.append(body)
		return

	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if not telemetry:
		return

	if _pedestrians_on_crossing.size() > 0 and telemetry.speed_kmh > 3.0:
		# Проверяем наличие слепого пешехода с белой тростью (приоритет всегда — п. 14.5 ПДД РК!)
		for p in _pedestrians_on_crossing:
			if p is PedestrianWalker and p.is_blind:
				PddManager.register_violation(
					"BLIND_PEDESTRIAN_YIELD",
					"п. 14.5 ПДД РК",
					"Не уступил дорогу слепому пешеходу, подающему сигнал белой тростью",
					TrafficViolation.Severity.CRITICAL
				)
				return

		if not is_regulated_by_traffic_light or pedestrian_light_is_green:
			PddManager.register_violation(
				"PEDESTRIAN_YIELD",
				"п. 14.1 ПДД РК",
				"Непредоставление преимущества пешеходу на пешеходном переходе",
				TrafficViolation.Severity.CRITICAL
			)

func _on_body_exited(body: Node3D) -> void:
	if body in _pedestrians_on_crossing:
		_pedestrians_on_crossing.erase(body)
