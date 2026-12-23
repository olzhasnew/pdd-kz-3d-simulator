class_name MiniMapRadar
extends Control
# v8.11: карта едет вместе с машиной и рисуется по плану CityMap. Север всегда вверху.

@export var car: Node3D

const PX_PER_M := 0.52
const ROAD_W := 7.0
const ROAD_COL := Color(0.34, 0.37, 0.43)
const LABEL_COL := Color(0.80, 0.88, 0.96, 0.95)

var _lines: Array = []
var _sights: Array[Dictionary] = []
var _drills := {}

func _ready() -> void:
	clip_contents = true
	_lines = CityMap.map_lines()
	if GameSettings.current_mode == GameSettings.GameMode.FREE_DRIVE:
		_sights = CityMap.sights()
		_drills = StreetDrills.all_drills()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.1, 0.13, 0.90), true)
	var focus := Vector2.ZERO
	if car:
		focus = Vector2(car.global_position.x, car.global_position.z)
	var origin := size * 0.5 - focus * PX_PER_M
	var font := ThemeDB.fallback_font

	# автодром
	draw_rect(Rect2(origin + (CityMap.AUTODROME - Vector2(40, 72)) * PX_PER_M, Vector2(80, 144) * PX_PER_M), Color(0.22, 0.42, 0.65, 0.75))
	for l in _lines:
		draw_line(origin + l[0] * PX_PER_M, origin + l[1] * PX_PER_M, Color(0.62, 0.46, 0.25) if l[2] == 1 else ROAD_COL, ROAD_W)
	# железная дорога
	var rail_y := origin.y + CityMap.RAIL_Z * PX_PER_M
	draw_line(Vector2(origin.x - 210.0 * PX_PER_M, rail_y), Vector2(origin.x + 110.0 * PX_PER_M, rail_y), Color(0.95, 0.35, 0.25), 2.5)
	draw_string(font, Vector2(origin.x + 8.0, rail_y - 4.0), tr("Ж/Д"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.45, 0.35))
	# карман параллельной парковки, кольцо, регулировщик
	draw_rect(Rect2(origin + Vector2(-47.5, 84.0) * PX_PER_M - Vector2(6, 2), Vector2(12, 4)), Color(0.15, 0.72, 1.0))
	draw_circle(origin + _node(CityMap.ROUNDABOUT), 5.5, Color(0.2, 0.75, 0.35))
	if GameSettings.enable_regulator_in_city or GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
		var rp := origin + _node(Vector2i(CityMap.COL_ABYLAI, CityMap.ROW_TOLE_BI))
		draw_circle(rp, 6.0, Color(0.15, 0.55, 1.0))
		draw_string(font, rp + Vector2(-3, 3.5), tr("Р"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.95, 0.95, 0.2))

	# проверки ПДД: синяя точка — впереди, зелёная — пройдена
	for key in _drills:
		draw_circle(origin + _drills[key][0] * PX_PER_M, 2.6, Color(0.30, 0.90, 0.45) if StreetDrills.done.has(key) else Color(0.35, 0.70, 1.0))
	for s in _sights:
		var sp: Vector2 = origin + s["pos"] * PX_PER_M
		if SightsTracker.opened.has(s["id"]):
			draw_circle(sp, 4.0, Color(0.25, 0.80, 0.42))
		else:
			_star(sp, 6.5, Color(1.0, 0.80, 0.20))

	# названия улиц: у левого края для поперечных, у нижнего — для проспектов
	for iz in range(CityMap.ZS.size()):
		var y: float = origin.y + CityMap.ZS[iz] * PX_PER_M
		if y > 14.0 and y < size.y - 6.0:
			_label(font, Vector2(4.0, y + 3.5), CityMap.EW_NAMES[iz])
	for ix in range(CityMap.XS.size()):
		var x: float = origin.x + CityMap.XS[ix] * PX_PER_M
		if x > 40.0 and x < size.x - 6.0:
			draw_set_transform(Vector2(x + 3.5, size.y - 4.0), -PI * 0.5)
			_label(font, Vector2.ZERO, CityMap.NS_NAMES[ix])
			draw_set_transform(Vector2.ZERO)

	if car:
		var fwd := car.global_transform.basis.z
		var d := Vector2(fwd.x, fwd.z).normalized()
		var n := Vector2(-d.y, d.x)
		var p := size * 0.5
		draw_colored_polygon(PackedVector2Array([p + d * 10.0, p - d * 6.0 + n * 6.0, p - d * 3.0, p - d * 6.0 - n * 6.0]), Color(1.0, 0.30, 0.20))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.55, 0.85, 0.9), false, 2.0)

func _node(n: Vector2i) -> Vector2:
	return Vector2(CityMap.XS[n.x], CityMap.ZS[n.y]) * PX_PER_M

func _label(font: Font, at: Vector2, street: String) -> void:
	var text := CityMap.short_name(street)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 4, Color(0.05, 0.07, 0.10, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, LABEL_COL)

func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in range(10):
		pts.append(c + Vector2.UP.rotated(TAU * k / 10.0) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
