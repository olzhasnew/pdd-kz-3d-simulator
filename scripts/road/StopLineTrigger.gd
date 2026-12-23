class_name StopLineTrigger
extends Area3D

enum ControlType {
	TRAFFIC_LIGHT,
	STOP_SIGN,
	MAIN_ROAD, # главная дорога: стоп-линии нет, только знак 2.1
	NONE,      # ничего не ставить (например, свои стоп-линии у ж/д переезда)
	GIVE_WAY,  # знак 2.4: уступить главной дороге, останавливаться не обязательно
	EQUAL_ROADS # знак 1.6: равнозначные дороги, помеха справа
}

enum LightState { GREEN, GREEN_BLINKING, YELLOW, RED }

@export var control_type: ControlType = ControlType.TRAFFIC_LIGHT
@export var current_light: LightState = LightState.RED
@export var allowed_directions_from_lane: Array[LanePath] = []
@export var active_regulator: TrafficRegulator3D = null
@export var active_railway: RailwayCrossing3D = null

var _car_stopped_timer: float = 0.0
var _car_inside: CarTelemetry = null
var _last_light: LightState = LightState.RED
var _light_age: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if current_light != _last_light:
		_last_light = current_light
		_light_age = 0.0
	else:
		_light_age += delta
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return
	if _car_inside and _car_inside.is_stopped:
		_car_stopped_timer += delta

# Универсальная проверка для ИИ-трафика
func is_blocked_for_approach(approach_forward: Vector3) -> bool:
	if not _faces(approach_forward):
		return false
	if active_railway != null:
		return active_railway.is_crossing_forbidden()
	if active_regulator != null:
		return active_regulator.get_allowed_turns_for_approach(approach_forward) == 0
	if control_type == ControlType.TRAFFIC_LIGHT:
		return current_light != LightState.GREEN
	return false

# Стоп-линия действует только на тех, кто едет к ней спереди (сама линия смотрит на них локальной +Z)
func _faces(forward: Vector3) -> bool:
	if active_railway != null:
		return true
	return forward.dot(-global_transform.basis.z.normalized()) > 0.4

func _on_body_entered(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if not telemetry:
		return
	if active_railway != null:
		if telemetry.is_against_traffic():
			return
	elif not _faces(body.global_transform.basis.z.normalized()):
		return

	# 1. Контроль стоп-линии железнодорожного переезда (Раздел 15, п. 3 / п. 4 ПДД РК)
	if active_railway != null:
		if active_railway.is_crossing_forbidden():
			PddManager.register_violation(
				"RAILWAY_RED_OR_BARRIER",
				tr("Раздел 15, п. 3 / п. 4 ПДД РК"),
				tr("Пересечение стоп-линии перед Ж/Д переездом на запрещающий красный сигнал или закрывающийся шлагбаум!"),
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
				tr("Раздел 5, п. 10 ПДД РК"),
				tr("Выезд за стоп-линию на запрещающий жест регулировщика (приоритет выше светофора!)"),
				TrafficViolation.Severity.CRITICAL
			)
		return

	# 3. Обычный светофор или знак 2.5 STOP
	if control_type == ControlType.TRAFFIC_LIGHT:
		# п. 5 ПДД РК: на жёлтый можно продолжить движение, если остановиться можно только
		# экстренным торможением (≈ 5 м/с²). Раньше любой проезд на жёлтый = провал экзамена.
		var v_mps := telemetry.speed_kmh / 3.6
		var yellow_ok := current_light == LightState.YELLOW and _light_age < maxf(1.0, v_mps / 5.0)
		if current_light == LightState.RED or (current_light == LightState.YELLOW and not yellow_ok):
			PddManager.register_violation(
				"RED_LIGHT",
				tr("Раздел 5, п. 2 / п. 5 ПДД РК"),
				tr("Проезд на запрещающий сигнал светофора / пересечение стоп-линии"),
				TrafficViolation.Severity.CRITICAL
			)
	elif control_type == ControlType.STOP_SIGN:
		# v8.3: зона знака STOP — 9 м перед стоп-линией. Остановились в ней хоть раз — правило выполнено.
		# Раньше штраф давался в момент касания линии, даже если водитель как раз тормозил до полной остановки.
		_car_inside = telemetry
		_car_stopped_timer = 0.0

func _on_body_exited(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if telemetry == null or telemetry != _car_inside:
		return
	if control_type == ControlType.STOP_SIGN and active_railway == null and active_regulator == null:
		var moving_on := body is RigidBody3D and (body as RigidBody3D).linear_velocity.dot(global_transform.basis.z) < 0.0
		if moving_on and _car_stopped_timer < 0.35:
			PddManager.register_violation(
				"STOP_SIGN_IGNORED",
				tr("Знак 2.5 ПДД РК"),
				tr("Проезд знака «STOP» без обязательной полной остановки перед стоп-линией"),
				TrafficViolation.Severity.CRITICAL
			)
	_car_inside = null
	_car_stopped_timer = 0.0
