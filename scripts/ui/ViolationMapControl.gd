class_name ViolationMapControl
extends Control

var selected_violations: Array = []

func set_violations(v_list: Array) -> void:
	selected_violations = v_list
	queue_redraw()

func _draw() -> void:
	var rect_size := size
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.08, 0.11, 0.15, 1.0), true)
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.25, 0.55, 0.85, 1.0), false, 2.0)

	var center := Vector2(rect_size.x * 0.36, rect_size.y * 0.5)
	var scale_factor := 0.72
	var font := ThemeDB.fallback_font

	var step := 95.0 * scale_factor
	var road_w := 10.0
	var road_col := Color(0.32, 0.36, 0.42)
	for i in [-1, 0, 1]:
		var offset := float(i) * step
		draw_rect(Rect2(center.x - step - 14, center.y + offset - road_w * 0.5, step * 2.0 + 28, road_w), road_col)
		draw_rect(Rect2(center.x + offset - road_w * 0.5, center.y - step - 14, road_w, step * 2.0 + 28), road_col)

	draw_circle(center, 8.0, Color(0.2, 0.75, 0.35))
	draw_rect(Rect2(center.x + 210.0 * scale_factor - 26, center.y - 45, 52, 90), Color(0.22, 0.42, 0.65, 0.85))

	var lbl_col := Color(0.78, 0.88, 0.96)
	draw_string(font, Vector2(center.x - 28, center.y - step - 12), tr("ул. Гоголя"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl_col)
	draw_string(font, Vector2(center.x - 24, center.y - 12), tr("пр. Абая"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl_col)
	draw_string(font, Vector2(center.x - 32, center.y + step + 20), tr("ул. Сатпаева"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl_col)
	draw_string(font, Vector2(center.x + 210.0 * scale_factor - 24, center.y + 58), tr("Автодром"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl_col)

	for i in range(selected_violations.size()):
		var v: Dictionary = selected_violations[i]
		var vx := float(v.get("pos_x", 0.0))
		var vz := float(v.get("pos_z", 0.0))
		var pt := center + Vector2(vx, vz) * scale_factor
		pt.x = clampf(pt.x, 12.0, rect_size.x - 12.0)
		pt.y = clampf(pt.y, 12.0, rect_size.y - 12.0)
		draw_circle(pt, 8.0, Color(0.92, 0.15, 0.15))
		draw_string(font, pt + Vector2(-4, 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color.WHITE)
