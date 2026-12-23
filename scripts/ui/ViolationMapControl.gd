class_name ViolationMapControl
extends Control
# Карта нарушений: весь город по плану CityMap и автодром

var selected_violations: Array = []

func set_violations(v_list: Array) -> void:
	selected_violations = v_list
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.11, 0.15, 1.0), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.55, 0.85, 1.0), false, 2.0)

	var area := Rect2(-300.0, -400.0, 555.0, 665.0) # улицы, переезд, подъём и автодром, в метрах
	var margin := Vector2(12, 18)
	var k := minf((size.x - margin.x * 2.0) / area.size.x, (size.y - margin.y * 2.0) / area.size.y)
	if k <= 0.0:
		return
	var origin := size * 0.5 - area.get_center() * k
	var font := ThemeDB.fallback_font
	for l in CityMap.map_lines():
		draw_line(origin + l[0] * k, origin + l[1] * k, Color(0.55, 0.42, 0.22) if l[2] == 1 else Color(0.32, 0.36, 0.42), 8.0)
	draw_line(origin + Vector2(-60, CityMap.RAIL_Z) * k, origin + Vector2(60, CityMap.RAIL_Z) * k, Color(0.95, 0.35, 0.25), 2.5)
	draw_circle(origin + Vector2(CityMap.XS[CityMap.ROUNDABOUT.x], CityMap.ZS[CityMap.ROUNDABOUT.y]) * k, 7.0, Color(0.2, 0.75, 0.35))
	var yard := Rect2(origin + (CityMap.AUTODROME - Vector2(36, 64)) * k, Vector2(72, 128) * k)
	draw_rect(yard, Color(0.22, 0.42, 0.65, 0.85))

	var lbl_col := Color(0.78, 0.88, 0.96)
	for iz in range(CityMap.ZS.size()):
		draw_string(font, origin + Vector2(CityMap.XS[0] + 8.0, CityMap.ZS[iz]) * k + Vector2(0, -6), CityMap.short_name(CityMap.EW_NAMES[iz]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl_col)
	draw_string(font, Vector2(yard.position.x - 4.0, yard.end.y + 13.0), tr("Автодром"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl_col)

	for i in range(selected_violations.size()):
		var v: Dictionary = selected_violations[i]
		var pt := origin + Vector2(float(v.get("pos_x", 0.0)), float(v.get("pos_z", 0.0))) * k
		pt.x = clampf(pt.x, 12.0, size.x - 12.0)
		pt.y = clampf(pt.y, 12.0, size.y - 12.0)
		draw_circle(pt, 8.0, Color(0.92, 0.15, 0.15))
		draw_string(font, pt + Vector2(-4, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color.WHITE)
