class_name TrafficLightController
extends Node

@export var green_duration: float = 12.0
@export var green_blink_duration: float = 3.0
@export var yellow_duration: float = 2.5

@export var ns_stop_lines: Array[StopLineTrigger] = []
@export var ew_stop_lines: Array[StopLineTrigger] = []
@export var ns_crosswalks: Array[CrosswalkTrigger] = []
@export var ew_crosswalks: Array[CrosswalkTrigger] = []

@export var ns_signals: Array[TrafficSignal3D] = []
@export var ew_signals: Array[TrafficSignal3D] = []

var _phase: int = 0
var _timer: float = 0.0

func _ready() -> void:
	_apply_phase(0)

func _process(delta: float) -> void:
	if PddManager.is_paused_for_quiz:
		return
	_timer -= delta
	if _timer <= 0.0:
		_apply_phase((_phase + 1) % 6)
	_update_signals()

func _apply_phase(new_phase: int) -> void:
	_phase = new_phase
	var ns_state := StopLineTrigger.LightState.RED
	var ew_state := StopLineTrigger.LightState.RED

	match _phase:
		0:
			ns_state = StopLineTrigger.LightState.GREEN
			_timer = green_duration
		1:
			ns_state = StopLineTrigger.LightState.GREEN_BLINKING
			_timer = green_blink_duration
		2:
			ns_state = StopLineTrigger.LightState.YELLOW
			_timer = yellow_duration
		3:
			ew_state = StopLineTrigger.LightState.GREEN
			_timer = green_duration
		4:
			ew_state = StopLineTrigger.LightState.GREEN_BLINKING
			_timer = green_blink_duration
		5:
			ew_state = StopLineTrigger.LightState.YELLOW
			_timer = yellow_duration

	for trigger in ns_stop_lines:
		if trigger and trigger.control_type == StopLineTrigger.ControlType.TRAFFIC_LIGHT:
			trigger.current_light = ns_state
	for trigger in ew_stop_lines:
		if trigger and trigger.control_type == StopLineTrigger.ControlType.TRAFFIC_LIGHT:
			trigger.current_light = ew_state

	_update_signals()

# Положение направления в общем цикле: 0 зелёный, 1 зелёный мигает, 2 жёлтый, 3–5 красный
# (в это время по тем же шагам идёт поперечное направление). Для СЮ — сама фаза, для ЗВ — сдвиг на три.
func _update_signals() -> void:
	var blink_on := fmod(Time.get_ticks_msec() * 0.001, 1.0) < 0.55
	_show_axis(0, _phase, ns_signals, ns_crosswalks, blink_on)
	_show_axis(1, (_phase + 3) % 6, ew_signals, ew_crosswalks, blink_on)

var _shown := {}

func _show_axis(axis: int, step: int, signals: Array[TrafficSignal3D], crosswalks: Array[CrosswalkTrigger], blink_on: bool) -> void:
	var left := maxf(_timer, 0.0)
	var secs := 0.0
	var lights := [false, false, false]
	match step:
		0:
			lights[2] = true
			secs = left + green_blink_duration
		1:
			lights[2] = blink_on
			secs = left
		2:
			lights[1] = true
		3:
			lights[0] = true
			secs = left + green_blink_duration + yellow_duration
		4:
			lights[0] = true
			secs = left + yellow_duration
		5:
			# красный с жёлтым: сейчас загорится зелёный (раздел 5 ПДД РК) — ехать ещё нельзя
			lights[0] = true
			lights[1] = true
			secs = left

	# Пешеходы идут, когда машинам этой улицы красный. Раньше зелёный у них был общий с машинами.
	var ped_go := step == 3 or step == 4
	# v8.11: светофоров стало в разы больше — трогаем их, только когда картинка меняется
	var state := [step, int(ceil(secs)), lights[2], step == 4 and not blink_on]
	if _shown.get(axis) == state:
		return
	_shown[axis] = state
	for cw in crosswalks:
		if cw:
			cw.pedestrian_light_is_green = step == 3
			cw.seconds_to_cars_green = secs if step >= 3 else 0.0

	var timer_color := 2 if step < 2 else 0
	for sig in signals:
		if sig:
			sig.set_signal(lights, int(ceil(secs)), timer_color, ped_go, step == 4 and not blink_on)
