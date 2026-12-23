class_name RoutePreviewMap
extends Control
# Как маршрут пройдёт по городу: старт на пр. Абылай хана у ул. Сатпаева, дальше по шагам на каждом перекрёстке

const START := Vector2i(CityMap.COL_ABYLAI, CityMap.ROW_SATPAYEV)

var preview_steps: Array[int] = []

func set_steps(steps: Array[int]) -> void:
	preview_steps = steps.duplicate()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.10, 0.14, 1.0), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.56, 0.88, 1.0), false, 2.0)

	var area := Rect2(-300.0, -400.0, 410.0, 665.0)
	var k := minf((size.x - 28.0) / area.size.x, (size.y - 28.0) / area.size.y)
	if k <= 0.0:
		return
	var origin := size * 0.5 - area.get_center() * k
	var font := ThemeDB.fallback_font
	for l in CityMap.map_lines():
		draw_line(origin + l[0] * k, origin + l[1] * k, Color(0.55, 0.42, 0.22) if l[2] == 1 else Color(0.28, 0.32, 0.38), 8.0)
	draw_circle(origin + _at(CityMap.ROUNDABOUT) * k, 7.0, Color(0.2, 0.72, 0.36))

	var lbl := Color(0.75, 0.84, 0.94)
	for iz in range(CityMap.ZS.size()):
		draw_string(font, origin + Vector2(CityMap.XS[0] + 8.0, CityMap.ZS[iz]) * k + Vector2(0, -6), CityMap.short_name(CityMap.EW_NAMES[iz]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl)

	# Первый шаг маршрута — на перекрёстке с пр. Абая: до него едем прямо на север
	var dir := 0
	var node: Vector2i = START + CityRoads.STEP[0]
	var cur := origin + _at(node) * k
	draw_line(origin + _at(START) * k, cur, Color(1.0, 0.80, 0.14), 3.5)
	draw_circle(origin + _at(START) * k, 6.0, Color(0.2, 0.92, 0.35))
	for i in range(preview_steps.size()):
		var step := preview_steps[i]
		if step == int(LanePath.TurnDirection.PULL_OVER):
			draw_circle(cur, 9.0, Color(0.15, 0.65, 1.0))
			draw_string(font, cur + Vector2(-4, 4), "P", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color.WHITE)
			continue
		if step == int(LanePath.TurnDirection.RIGHT):
			dir = (dir + 1) % 4
		elif step == int(LanePath.TurnDirection.LEFT):
			dir = (dir + 3) % 4
		elif step == int(LanePath.TurnDirection.U_TURN):
			dir = (dir + 2) % 4
		var next: Vector2i = node + CityRoads.STEP[dir]
		if not CityMap.has_node(next.x, next.y) and not CityMap.is_extra_exit(node, dir):
			# такой дороги нет: крестик, остальные шаги инструктор даст на следующих перекрёстках
			for s in [Vector2(6, 6), Vector2(6, -6)]:
				draw_line(cur - s, cur + s, Color(1.0, 0.25, 0.2), 3.0)
			return
		var pt := origin + _at(next) * k
		draw_line(cur, pt, Color(1.0, 0.80, 0.14), 3.5)
		draw_circle(pt, 7.5, Color(0.95, 0.38, 0.12))
		draw_string(font, pt + Vector2(-4, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.WHITE)
		node = next
		cur = pt
		if not CityMap.has_node(node.x, node.y):
			return # выехали за сетку улиц: на подъём к Медеу или за переезд

# Место узла на плане; за сеткой — вершина подъёма и площадка за переездом
func _at(n: Vector2i) -> Vector2:
	var z: float = CityMap.RAIL_Z - 45.0 if n.y < 0 else CityMap.HILL_TOP_Z if not CityMap.has_node(n.x, n.y) else CityMap.ZS[n.y]
	return Vector2(CityMap.XS[n.x], z)
