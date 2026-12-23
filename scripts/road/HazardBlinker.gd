class_name HazardBlinker
extends Node3D
# Аварийная сигнализация заглохшей машины: четыре лампы мигают вместе

var _t := 0.0

func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.62, 0.08)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.55, 0.05)
	m.emission_energy_multiplier = 4.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.26, 0.13, 0.08)
	mesh.material = m
	for x in [-0.72, 0.72]:
		for z in [-2.16, 2.2]:
			var lamp := MeshInstance3D.new()
			lamp.mesh = mesh
			lamp.position = Vector3(x, 0.72, z)
			lamp.visibility_range_end = 90.0
			add_child(lamp)

func _process(delta: float) -> void:
	_t += delta
	visible = fmod(_t, 0.8) < 0.4
