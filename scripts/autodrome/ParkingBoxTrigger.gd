class_name ParkingBoxTrigger
extends Area3D

@export var exercise_id: String = "GARAGE"
@export var exercise_name: String = "Заезд в бокс (Гараж)"
@export var require_reverse: bool = true

var _player_inside: PlayerCarController = null
var _parked_timer: float = 0.0
var _entered_in_reverse: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or not _player_inside or not _player_inside.telemetry:
		return

	if _player_inside.telemetry.is_stopped and _player_inside.handbrake_engaged:
		_parked_timer += delta
		if _parked_timer >= 1.2:
			if require_reverse and not _entered_in_reverse:
				PddManager.register_violation(
					"GARAGE_NOT_REVERSE",
					tr("Регламент СпецЦОНа (Гараж)"),
					tr("Заезд в бокс должен выполняться задним ходом"),
					TrafficViolation.Severity.MODERATE
				)
			else:
				ProgressManager.complete_autodrome_exercise(exercise_id, exercise_name)
			_player_inside = null
	else:
		_parked_timer = 0.0

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerCarController:
		_player_inside = body
		_parked_timer = 0.0
		_entered_in_reverse = (body.current_gear == -1)

func _on_body_exited(body: Node3D) -> void:
	if body == _player_inside:
		_player_inside = null
		_parked_timer = 0.0
