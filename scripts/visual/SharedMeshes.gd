class_name SharedMeshes
extends RefCounted
# v8.12.1: город сложен из десятков тысяч простых деталей, но разных размеров среди них около тысячи.
# Раньше каждая деталь создавала свою сетку и отдельно отправляла её в видеопамять. Теперь одинаковые детали
# берут одну сетку, а материал лежит на самом экземпляре.

static var _cache := {}

static func box(size: Vector3) -> BoxMesh:
	if _cache.has(size):
		return _cache[size]
	var m := BoxMesh.new()
	m.size = size
	_cache[size] = m
	return m

static func plane(size: Vector2) -> PlaneMesh:
	if _cache.has(size):
		return _cache[size]
	var m := PlaneMesh.new()
	m.size = size
	_cache[size] = m
	return m

static func cylinder(r_top: float, r_bot: float, h: float, segs: int, cap_bottom: bool = true) -> CylinderMesh:
	var key := [r_top, r_bot, h, segs, cap_bottom]
	if _cache.has(key):
		return _cache[key]
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = segs
	m.rings = 1
	m.cap_bottom = cap_bottom
	_cache[key] = m
	return m

static func sphere(radius: float, segs: int, rings: int) -> SphereMesh:
	var key := [radius, segs, rings]
	if _cache.has(key):
		return _cache[key]
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segs
	m.rings = rings
	_cache[key] = m
	return m

static func clear() -> void:
	_cache.clear()
