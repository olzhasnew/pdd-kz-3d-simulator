class_name EstakadaTrigger
extends Area3D

@export var exercise_id: String = "ESTAKADA"
@export var exercise_name: String = "Эстакада"

var _player_on_slope: PlayerCarController = null
var _stopped_on_slope: bool = false
var _stop_timer: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or not _player_on_slope or not _player_on_slope.telemetry:
		return

	if _player_on_slope.telemetry.is_stopped:
		_stop_timer += delta
		if _stop_timer >= 0.8:
			_stopped_on_slope = true

func _on_body_entered(body: Node3D) -> void:
	if body is PlayerCarController:
		_player_on_slope = body
		_stopped_on_slope = false
		_stop_timer = 0.0

func _on_body_exited(body: Node3D) -> void:
	if body == _player_on_slope:
		var local_exit := to_local(body.global_position)
		if local_exit.z > 1.0:
			if not _stopped_on_slope:
				PddManager.register_violation(
					"ESTAKADA_NO_STOP",
					tr("Регламент СпецЦОНа (%s)") % tr(exercise_name),
					tr("Не выполнена обязательная остановка на подъеме (%s)") % tr(exercise_name),
					TrafficViolation.Severity.MODERATE
				)
			else:
				ProgressManager.complete_special_exercise(exercise_id, exercise_name)
		_player_on_slope = null
