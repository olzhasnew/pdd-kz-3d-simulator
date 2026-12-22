class_name RoutePreviewMap
extends Control

var preview_steps: Array[int] = []

func set_steps(steps: Array[int]) -> void:
	preview_steps = steps.duplicate()
	queue_redraw()

func _draw() -> void:
	var rect_size := size
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.07, 0.10, 0.14, 1.0), true)
	draw_rect(Rect2(Vector2.ZERO, rect_size), Color(0.24, 0.56, 0.88, 1.0), false, 2.0)

	var center := Vector2(rect_size.x * 0.45, rect_size.y * 0.44)
	var step_px := minf(rect_size.x, rect_size.y) * 0.25
	var font := ThemeDB.fallback_font

	# Сетка 3x3 улиц Алматы
	var road_col := Color(0.28, 0.32, 0.38)
	for i in [-1, 0, 1]:
		var off := float(i) * step_px
		draw_rect(Rect2(center.x - step_px - 12, center.y + off - 4, step_px * 2.0 + 24, 8), road_col)
		draw_rect(Rect2(center.x + off - 4, center.y - step_px - 12, 8, step_px * 2.0 + 24), road_col)

	# Подъем Достык вниз (к горам)
	draw_rect(Rect2(center.x + step_px - 4, center.y + step_px, 8, step_px * 0.85), Color(0.55, 0.42, 0.22))
	draw_circle(center, 7.0, Color(0.2, 0.72, 0.36))

	# Подписи улиц
	var lbl := Color(0.75, 0.84, 0.94)
	draw_string(font, Vector2(center.x - 24, center.y - step_px - 10), tr("ул. Гоголя"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl)
	draw_string(font, Vector2(center.x - 22, center.y - 10), tr("пр. Абая"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl)
	draw_string(font, Vector2(center.x - 28, center.y + step_px + 18), tr("ул. Сатпаева"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, lbl)
	draw_string(font, Vector2(center.x + step_px - 28, center.y + step_px + step_px * 0.72), tr("Достык ↑Медеу"), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.78, 0.25))

	# Симуляция траектории шагов маршрута начиная от старта (пр. Абылай хана, левый нижний сегмент -> вверх)
	var gx := -1
	var gz := 1
	var dir_idx := 0 # 0: Север (0,-1), 1: Восток (1,0), 2: Юг (0,1), 3: Запад (-1,0)
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

	var start_pt := Vector2(center.x + float(gx) * step_px, center.y + float(gz) * step_px)
	draw_circle(start_pt, 6.0, Color(0.2, 0.92, 0.35))

	var cur_pt := start_pt
	for idx in range(preview_steps.size()):
		var step_dir: int = preview_steps[idx]
		if step_dir == int(LanePath.TurnDirection.PULL_OVER):
			draw_circle(cur_pt, 9.0, Color(0.15, 0.65, 1.0))
			draw_string(font, cur_pt + Vector2(-4, 4), "P", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color.WHITE)
			continue

		if step_dir == int(LanePath.TurnDirection.RIGHT):
			dir_idx = (dir_idx + 1) % 4
		elif step_dir == int(LanePath.TurnDirection.LEFT):
			dir_idx = (dir_idx + 3) % 4
		elif step_dir == int(LanePath.TurnDirection.U_TURN):
			dir_idx = (dir_idx + 2) % 4

		var dv: Vector2i = dirs[dir_idx]
		var nx := clampi(gx + dv.x, -1, 1)
		var nz := clampi(gz + dv.y, -1, 2 if gx == 1 else 1)
		var next_pt := Vector2(center.x + float(nx) * step_px, center.y + float(nz) * step_px)

		draw_line(cur_pt, next_pt, Color(1.0, 0.80, 0.14), 3.5)
		draw_circle(next_pt, 7.5, Color(0.95, 0.38, 0.12))
		draw_string(font, next_pt + Vector2(-4, 4), str(idx + 1), HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color.WHITE)

		gx = nx
		gz = nz
		cur_pt = next_pt
