class_name InstructorDashboard
extends Control

@export var sessions_list: ItemList
@export var details_label: Label
@export var status_label: Label
@export var violation_map: ViolationMapControl
@export var export_csv_btn: Button
@export var export_pdf_btn: Button
@export var back_btn: Button

var _selected_index: int = -1

func _ready() -> void:
	ScreenLayout.stack_columns(self)
	if sessions_list:
		sessions_list.item_selected.connect(_on_session_selected)
	if export_csv_btn:
		export_csv_btn.pressed.connect(_on_export_csv)
	if export_pdf_btn:
		export_pdf_btn.pressed.connect(_on_export_pdf)
	if back_btn:
		back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))

	_populate_sessions()

func _populate_sessions() -> void:
	if not sessions_list:
		return
	sessions_list.clear()

	if ProgressManager.history.is_empty():
		details_label.text = tr("Заездов пока нет. Проведите первый экзамен в городе или на автодроме, чтобы сформировать B2B-протокол курсанта.")
		export_csv_btn.disabled = true
		export_pdf_btn.disabled = true
		return

	for i in range(ProgressManager.history.size()):
		var rec: Dictionary = ProgressManager.history[i]
		var badge := tr("[СДАН]") if rec.get("passed", false) else tr("[НЕ СДАН]")
		var line := tr("%s | %s — %s (%d б.)") % [
			rec.get("date", ""),
			rec.get("cadet_name", tr("Курсант")),
			badge,
			int(rec.get("penalty_points", 0))
		]
		sessions_list.add_item(line)

	sessions_list.select(0)
	_on_session_selected(0)

func _on_session_selected(index: int) -> void:
	if index < 0 or index >= ProgressManager.history.size():
		return
	_selected_index = index
	var rec: Dictionary = ProgressManager.history[index]
	var status_str := tr("СДАН (ӨТТІ)") if rec.get("passed", false) else tr("НЕ СДАН (ӨТПЕДІ)")
	var violations: Array = rec.get("violations", [])
	var fine_sum := FineCalculatorKZ.sum_violations_kzt(violations)

	var lines: PackedStringArray = [
		tr("Автошкола: %s") % rec.get("school_name", ""),
		tr("Курсант: %s") % rec.get("cadet_name", ""),
		tr("Дата: %s | Этап: %s") % [rec.get("date", ""), rec.get("mode", "")],
		tr("Автомобиль: %s | Погода: %s") % [rec.get("car_model", ""), rec.get("weather", "")],
		tr("Результат: %s | Штрафные баллы: %d / 100 | Время: %d сек") % [
			status_str,
			int(rec.get("penalty_points", 0)),
			int(rec.get("duration_sec", 0))
		],
		tr("Итого штрафов КоАП РК: %d МРП = %s (со скидкой 50%% за 7 сут.: %s)") % [
			int(fine_sum["mrp"]),
			FineCalculatorKZ.format_kzt(int(fine_sum["kzt"])),
			FineCalculatorKZ.format_kzt(int(fine_sum["kzt_50"]))
		],
		"",
		tr("Зафиксированные нарушения (маркеры на карте справа):")
	]

	if violations.is_empty():
		lines.append(tr("• Нарушений ПДД РК не зафиксировано."))
	else:
		for i in range(violations.size()):
			var v: Dictionary = violations[i]
			var kzt_str := FineCalculatorKZ.format_kzt(int(v.get("fine_kzt", FineCalculatorKZ.get_fine_info(str(v.get("code", "")))["kzt"])))
			lines.append(tr("%d. [%d сек] %s — %s (+%d б., %s) [X:%.0f, Z:%.0f]") % [
				i + 1,
				int(v.get("elapsed_sec", 0)),
				v.get("article", ""),
				v.get("description", ""),
				int(v.get("points", 0)),
				kzt_str,
				float(v.get("pos_x", 0.0)),
				float(v.get("pos_z", 0.0))
			])

	details_label.text = "\n".join(lines)
	if violation_map:
		violation_map.set_violations(violations)

func _on_export_csv() -> void:
	if _selected_index < 0:
		return
	var path := ProgressManager.export_record_to_csv(ProgressManager.history[_selected_index])
	if path != "":
		status_label.text = tr("CSV для Excel/1С сохранен: ") + path
		OS.shell_open(path)

func _on_export_pdf() -> void:
	if _selected_index < 0:
		return
	var path := ProgressManager.export_record_to_printable_html(ProgressManager.history[_selected_index])
	if path != "":
		status_label.text = tr("Экзаменационный лист открыт в браузере (Печать -> Сохранить как PDF): ") + path
		OS.shell_open(path)
