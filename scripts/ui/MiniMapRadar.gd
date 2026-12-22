class_name MiniMapRadar
extends Control

@export var car: Node3D

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var rect_size := size
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.08, 0.1, 0.13, 0.90), true)
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.25, 0.55, 0.85, 0.9), false, 2.0)

	var center := Vector2(rect_size.x * 0.42, rect_size.y * 0.46)
	var scale_factor := 0.31
	var font := ThemeDB.fallback_font

	var step := 95.0 * scale_factor
	var road_w := 6.5
	var road_col := Color(0.32, 0.35, 0.4)
	for i in [-1, 0, 1]:
		var offset := float(i) * step
		draw_rect(Rect2(center.x - step - 8, center.y + offset - road_w * 0.5, step * 2.0 + 16, road_w), road_col)
		draw_rect(Rect2(center.x + offset - road_w * 0.5, center.y - step - 8, road_w, step * 2.0 + 16), road_col)

	# Северная магистраль к Ж/Д переезду «Алматы-2» и рельсы поперек нее!
	draw_rect(Rect2(center.x - road_w * 0.5, center.y - step - 110.0 * scale_factor, road_w, 110.0 * scale_factor), road_col)
	var rail_y := center.y - step - 60.0 * scale_factor
	draw_line(Vector2(center.x - 32.0, rail_y), Vector2(center.x + 32.0, rail_y), Color(0.95, 0.35, 0.25), 2.5)
	draw_string(font, Vector2(center.x + 8.0, rail_y - 3.0), tr("Ж/Д"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.45, 0.35))

	# Подъем вверх по пр. Достык к Медеу (на юг от юго-восточного перекрестка)
	draw_rect(Rect2(center.x + step - road_w * 0.5, center.y + step, road_w, 165.0 * scale_factor), Color(0.62, 0.46, 0.25))

	# Карман параллельной парковки на ул. Сатпаева
	draw_rect(Rect2(center.x - step * 0.5 - 6, center.y + step - 8, 12, 4), Color(0.15, 0.72, 1.0))

	# Кольцо Абая/Назарбаева и автодром СпецЦОН
	draw_circle(center, 5.0, Color(0.2, 0.75, 0.35))
	if GameSettings.enable_regulator_in_city or GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
		draw_circle(Vector2(center.x - step, center.y - step), 5.5, Color(0.15, 0.55, 1.0))
		draw_string(font, Vector2(center.x - step - 3, center.y - step + 3), tr("Р"), HORIZONTAL_ALIGNMENT_CENTER, -1, 9, Color(0.95, 0.95, 0.2))
	draw_rect(Rect2(center.x + 210.0 * scale_factor - 12, center.y - 22, 24, 44), Color(0.22, 0.42, 0.65, 0.75))

	var lbl_col := Color(0.78, 0.86, 0.95, 0.9)
	draw_string(font, Vector2(center.x - 22, center.y - step - 8), tr("ул. Гоголя"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, lbl_col)
	draw_string(font, Vector2(center.x - 18, center.y - 7), tr("пр. Абая"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, lbl_col)
	draw_string(font, Vector2(center.x - 28, center.y + step + 14), tr("Сатпаева [P]"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, lbl_col)
	draw_string(font, Vector2(center.x + step - 34, center.y + step + 48), tr("Достык ↑Медеу"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.78, 0.25))

	if car:
		var p_pos := center + Vector2(car.global_position.x, car.global_position.z) * scale_factor
		p_pos.x = clampf(p_pos.x, 8.0, rect_size.x - 8.0)
		p_pos.y = clampf(p_pos.y, 8.0, rect_size.y - 8.0)
		var fwd := car.global_transform.basis.z
		var dir2d := Vector2(fwd.x, fwd.z).normalized()
		draw_circle(p_pos, 4.5, Color(1.0, 0.85, 0.1))
		draw_line(p_pos, p_pos + dir2d * 9.5, Color(1.0, 0.25, 0.2), 2.0)
