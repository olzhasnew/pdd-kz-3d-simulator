class_name StopLineTrigger
extends Area3D

enum ControlType {
	TRAFFIC_LIGHT,
	STOP_SIGN
}

enum LightState { GREEN, GREEN_BLINKING, YELLOW, RED }

@export var control_type: ControlType = ControlType.TRAFFIC_LIGHT
@export var current_light: LightState = LightState.RED
@export var allowed_directions_from_lane: Array[LanePath] = []
@export var active_regulator: TrafficRegulator3D = null
@export var active_railway: RailwayCrossing3D = null

var _car_stopped_timer: float = 0.0
var _car_inside: CarTelemetry = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return
	if _car_inside and _car_inside.is_stopped:
		_car_stopped_timer += delta

# Универсальная проверка для ИИ-трафика
func is_blocked_for_approach(approach_forward: Vector3) -> bool:
	if active_railway != null:
		return active_railway.is_crossing_forbidden()
	if active_regulator != null:
		return active_regulator.get_allowed_turns_for_approach(approach_forward) == 0
	if control_type == ControlType.TRAFFIC_LIGHT:
		return current_light != LightState.GREEN
	return false

func _on_body_entered(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if not telemetry:
		return

	if telemetry.current_lane and telemetry.current_lane.lane_type == LanePath.LaneType.ONCOMING:
		return

	# 1. Контроль стоп-линии железнодорожного переезда (Раздел 15, п. 3 / п. 4 ПДД РК)
	if active_railway != null:
		if active_railway.is_crossing_forbidden():
			PddManager.register_violation(
				"RAILWAY_RED_OR_BARRIER",
				"Раздел 15, п. 3 / п. 4 ПДД РК",
				"Пересечение стоп-линии перед Ж/Д переездом на запрещающий красный сигнал или закрывающийся шлагбаум!",
				TrafficViolation.Severity.CRITICAL
			)
		return

	# 2. Приоритет регулировщика над светофором и знаками (Раздел 5 ПДД РК)
	if active_regulator != null:
		var car_fwd := body.global_transform.basis.z.normalized()
		var allowed := active_regulator.get_allowed_turns_for_approach(car_fwd)
		if allowed == 0:
			PddManager.register_violation(
				"REGULATOR_DISOBEY",
				"Раздел 5, п. 10 ПДД РК",
				"Выезд за стоп-линию на запрещающий жест регулировщика (приоритет выше светофора!)",
				TrafficViolation.Severity.CRITICAL
			)
		return

	# 3. Обычный светофор или знак 2.5 STOP
	if control_type == ControlType.TRAFFIC_LIGHT:
		if current_light == LightState.RED or current_light == LightState.YELLOW:
			PddManager.register_violation(
				"RED_LIGHT",
				"Раздел 5, п. 2 / п. 5 ПДД РК",
				"Проезд на запрещающий сигнал светофора / пересечение стоп-линии",
				TrafficViolation.Severity.CRITICAL
			)
	elif control_type == ControlType.STOP_SIGN:
		_car_inside = telemetry
		if not telemetry.is_stopped and _car_stopped_timer < 0.35:
			PddManager.register_violation(
				"STOP_SIGN_IGNORED",
				"Знак 2.5 ПДД РК",
				"Проезд знака «STOP» без обязательной полной остановки перед стоп-линией",
				TrafficViolation.Severity.CRITICAL
			)

func _on_body_exited(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if telemetry == _car_inside:
		_car_inside = null
		_car_stopped_timer = 0.0
