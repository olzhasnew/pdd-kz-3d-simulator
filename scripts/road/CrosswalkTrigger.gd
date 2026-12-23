class_name CrosswalkTrigger
extends Area3D

@export var is_regulated_by_traffic_light: bool = false
@export var pedestrian_light_is_green: bool = true

# Сколько секунд осталось до зелёного для машин (пешеход не выходит, если не успеет)
var seconds_to_cars_green: float = 999.0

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

	# v8.3: учитываем только пешеходов на пути машины (своя и соседняя полоса),
	# а не человека на дальней стороне широкого проспекта за двойной сплошной
	var car_local := to_local(body.global_position)
	var in_path: Array[Node3D] = []
	for p in _pedestrians_on_crossing:
		if is_instance_valid(p) and absf(to_local(p.global_position).x - car_local.x) < 5.5:
			in_path.append(p)
	if in_path.size() > 0 and telemetry.speed_kmh > 3.0:
		# Проверяем наличие слепого пешехода с белой тростью (приоритет всегда — п. 14.5 ПДД РК!)
		for p in in_path:
			if p is PedestrianWalker and p.is_blind:
				PddManager.register_violation(
					"BLIND_PEDESTRIAN_YIELD",
					tr("п. 14.5 ПДД РК"),
					tr("Не уступил дорогу слепому пешеходу, подающему сигнал белой тростью"),
					TrafficViolation.Severity.CRITICAL
				)
				return

		# На регулируемом переходе пешеход выходит только на свой зелёный, значит, он имеет право
		# закончить переход, даже если машинам уже загорелся зелёный.
		PddManager.register_violation(
			"PEDESTRIAN_YIELD",
			tr("п. 14.1 ПДД РК"),
			tr("Непредоставление преимущества пешеходу на пешеходном переходе"),
			TrafficViolation.Severity.CRITICAL
		)

func _on_body_exited(body: Node3D) -> void:
	if body in _pedestrians_on_crossing:
		_pedestrians_on_crossing.erase(body)
