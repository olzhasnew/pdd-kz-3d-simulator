class_name TrafficLightController
extends Node

@export var green_duration: float = 12.0
@export var green_blink_duration: float = 3.0
@export var yellow_duration: float = 2.5

@export var ns_stop_lines: Array[StopLineTrigger] = []
@export var ew_stop_lines: Array[StopLineTrigger] = []
@export var ns_crosswalks: Array[CrosswalkTrigger] = []
@export var ew_crosswalks: Array[CrosswalkTrigger] = []

@export var ns_visual_lamps: Array[MeshInstance3D] = []
@export var ew_visual_lamps: Array[MeshInstance3D] = []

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

	for cw in ns_crosswalks:
		if cw:
			cw.pedestrian_light_is_green = (ns_state == StopLineTrigger.LightState.GREEN)
	for cw in ew_crosswalks:
		if cw:
			cw.pedestrian_light_is_green = (ew_state == StopLineTrigger.LightState.GREEN)

	_update_visual_color(ns_visual_lamps, ns_state)
	_update_visual_color(ew_visual_lamps, ew_state)

func _update_visual_color(lamps: Array[MeshInstance3D], state: StopLineTrigger.LightState) -> void:
	var color := Color(0.95, 0.15, 0.15)
	if state == StopLineTrigger.LightState.GREEN or state == StopLineTrigger.LightState.GREEN_BLINKING:
		color = Color(0.15, 0.95, 0.3)
	elif state == StopLineTrigger.LightState.YELLOW:
		color = Color(1.0, 0.8, 0.1)

	for mesh in lamps:
		if mesh and mesh.material_override is StandardMaterial3D:
			var mat := mesh.material_override as StandardMaterial3D
			mat.albedo_color = color
			mat.emission = color
