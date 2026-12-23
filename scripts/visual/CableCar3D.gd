class_name CableCar3D
extends Node3D
# v8.10: кабины канатной дороги на Кок-Тобе — медленно едут вверх по одному тросу и вниз по другому

const HALF_GAP := 3.1
const SPEED := 5.0
const CABINS := 6

var from := Vector3.ZERO
var to := Vector3.ZERO
var _t := 0.0
var _cabins: Array[Node3D] = []

# Точка троса: 0 — нижняя станция, 1 — верхняя, с провисом между опорами
func point(t: float) -> Vector3:
	var span := t / 0.45 if t < 0.45 else (t - 0.45) / 0.55
	return from.lerp(to, t) + Vector3(0, 9.0 * sin(t * PI) - 4.0 * span * (1.0 - span) * 2.2, 0)

func _ready() -> void:
	var A := AlmatyArchitectureFactory
	for i in range(CABINS):
		var c := Node3D.new()
		var body := A._mat([Color(0.82, 0.16, 0.14), Color(0.96, 0.96, 0.95), Color(0.95, 0.70, 0.12)][i % 3], 0.35)
		var glass := A._mat(Color(0.16, 0.24, 0.30), 0.12, 0.4)
		var steel := A._mat(Color(0.25, 0.27, 0.30), 0.5, 0.5)
		CityDetailFactory._thin(c, Vector3(0, -3.35, 0), Vector3(1.9, 0.9, 2.3), body)
		CityDetailFactory._thin(c, Vector3(0, -2.5, 0), Vector3(1.8, 0.85, 2.2), glass)
		CityDetailFactory._thin(c, Vector3(0, -2.0, 0), Vector3(1.95, 0.18, 2.35), body)
		for sx in [-0.9, 0.9]:
			for sz in [-1.1, 1.1]:
				CityDetailFactory._thin(c, Vector3(sx, -2.6, sz), Vector3(0.09, 1.1, 0.09), body)
		CityDetailFactory._thin(c, Vector3(0, -1.0, 0), Vector3(0.10, 2.0, 0.14), steel)
		CityDetailFactory._thin(c, Vector3(0, 0.0, 0), Vector3(0.22, 0.24, 0.9), steel)
		StaticMeshMerger.merge_direct(c)
		add_child(c)
		_cabins.append(c)
	_place()

func _process(delta: float) -> void:
	_t = fmod(_t + delta * SPEED / maxf(from.distance_to(to) * 2.0, 1.0), 1.0)
	_place()

func _place() -> void:
	var dir := to - from
	var yaw := atan2(dir.x, dir.z)
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * HALF_GAP
	for i in range(_cabins.size()):
		var u := fmod(_t + float(i) / _cabins.size(), 1.0)
		var up := u < 0.5
		_cabins[i].position = point(u * 2.0 if up else 2.0 - u * 2.0) + (side if up else -side)
		_cabins[i].rotation.y = yaw
