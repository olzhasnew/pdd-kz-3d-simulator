extends Node

signal exam_passed(completed_tasks: int, penalty_points: int)
signal progress_updated(completed_tasks: int, required_tasks: int, task_label: String)

const SAVE_PATH := "user://exam_history.json"
const EXPORT_DIR := "user://exports"

# Подписи печатного протокола: в шаблоне HTML они на русском и переводятся перед подстановкой данных.
# Длинные строки стоят раньше коротких, которые в них входят.
const PROTOCOL_LABELS: Array[String] = [
	"<html lang=\"ru\">",
	"Протокол практического экзамена ПДД РК",
	"Печать / Сохранить как PDF",
	"ЭКЗАМЕНАЦИОННЫЙ ЛИСТ ПРАКТИЧЕСКОГО ВОЖДЕНИЯ (РК)",
	"Учебная организация:",
	"Кандидат в водители:",
	"Дата и время заезда:",
	"Этап экзамена / ТС:",
	"Итоговый результат:",
	"Штрафные баллы: %d / 100 | Штрафы КоАП РК: %s",
	"Журнал зафиксированных нарушений ПДД РК и регламента СпецЦОН",
	"<th>Время</th>",
	"<th>Статья ПДД РК</th>",
	"Описание нарушения и место",
	"<th>Баллы</th>",
	"Экзаменатор / Инструктор:",
	"Курсант:",
]

var required_tasks: int = 5
var completed_tasks: int = 0
var completed_autodrome_exercises: Array[String] = []
var session_start_msec: int = 0
var history: Array[Dictionary] = []

func _ready() -> void:
	_load_history()
	PddManager.exam_failed.connect(_on_exam_failed)

func begin_session(instructor: Node) -> void:
	completed_tasks = 0
	completed_autodrome_exercises.clear()
	session_start_msec = Time.get_ticks_msec()
	PddManager.start_exam()

	match GameSettings.current_mode:
		GameSettings.GameMode.BEGINNER_TUTORIAL:
			required_tasks = 10
			emit_signal("progress_updated", 0, required_tasks, tr("Школа новичка (с нуля)"))
		GameSettings.GameMode.AUTODROME_EXAM:
			required_tasks = 4 # Эстакада, Змейка, Гараж, Параллельная парковка
			emit_signal("progress_updated", 0, required_tasks, tr("Упражнения автодрома"))
		GameSettings.GameMode.DOSTYK_HILL_DRILL:
			required_tasks = 2 # Остановка на склоне Достык + Подъем на верхнюю площадку Медеу
			emit_signal("progress_updated", 0, required_tasks, tr("Подъем пр. Достык"))
		GameSettings.GameMode.PARALLEL_PARKING_DRILL:
			required_tasks = 1 # Параллельная парковка на ул. Сатпаева
			emit_signal("progress_updated", 0, required_tasks, tr("Параллельная парковка"))
		GameSettings.GameMode.REGULATOR_DRILL:
			required_tasks = 1 # Проезд перекрестка с 3D-регулировщиком (Раздел 5, п. 10 ПДД РК)
			emit_signal("progress_updated", 0, required_tasks, tr("Проезд под регулировщика"))
		GameSettings.GameMode.RAILWAY_DRILL:
			required_tasks = 1 # Безопасный проезд Ж/Д переезда со шлагбаумом (Раздел 15 ПДД РК)
			emit_signal("progress_updated", 0, required_tasks, tr("Ж/Д переезд (Раздел 15)"))
		GameSettings.GameMode.CITY_EXAM:
			var active_route := CustomRouteManager.get_active_route()
			if not active_route.is_empty():
				var st: Array = active_route.get("steps", [])
				required_tasks = maxi(1, st.size())
				emit_signal("progress_updated", 0, required_tasks, tr("Маршрут: ") + tr(str(active_route.get("name", ""))))
			else:
				required_tasks = 5
				emit_signal("progress_updated", 0, required_tasks, tr("Маневры в Алматы"))
		_:
			required_tasks = 99
			emit_signal("progress_updated", 0, required_tasks, tr("Свободная практика"))

	if instructor and instructor.has_signal("maneuver_completed"):
		if not instructor.maneuver_completed.is_connected(_on_maneuver_completed):
			instructor.maneuver_completed.connect(_on_maneuver_completed)

func complete_special_exercise(exercise_id: String, display_name: String) -> void:
	if not PddManager.is_exam_active:
		return
	if exercise_id in completed_autodrome_exercises:
		return

	display_name = tr(display_name)
	completed_autodrome_exercises.append(exercise_id)
	completed_tasks = completed_autodrome_exercises.size()
	GameSettings.speak_instruction(
		tr("Элемент %s выполнен успешно!") % display_name,
		"%s элементі сәтті орындалды!" % display_name,
		"exercise_done"
	)
	emit_signal("progress_updated", completed_tasks, required_tasks, display_name)

	if GameSettings.current_mode in [
		GameSettings.GameMode.AUTODROME_EXAM,
		GameSettings.GameMode.DOSTYK_HILL_DRILL,
		GameSettings.GameMode.PARALLEL_PARKING_DRILL,
		GameSettings.GameMode.REGULATOR_DRILL,
		GameSettings.GameMode.RAILWAY_DRILL
	] and completed_tasks >= required_tasks:
		PddManager.is_exam_active = false
		var title := tr("Сценарий выполнен успешно")
		if GameSettings.current_mode == GameSettings.GameMode.AUTODROME_EXAM:
			title = tr("Автодром СпецЦОНа сдан успешно (4 из 4)")
		elif GameSettings.current_mode == GameSettings.GameMode.DOSTYK_HILL_DRILL:
			title = tr("Подъем по пр. Достык (Медеу) пройден без ошибок")
		elif GameSettings.current_mode == GameSettings.GameMode.PARALLEL_PARKING_DRILL:
			title = tr("Параллельная парковка вдоль обочины сдана")
		elif GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
			title = tr("Перекресток с регулировщиком (Раздел 5, п. 10 ПДД РК) пройден верно!")
		elif GameSettings.current_mode == GameSettings.GameMode.RAILWAY_DRILL:
			title = tr("Железнодорожный переезд (Раздел 15 ПДД РК) пройден безопасно!")
		_record_result(true, title)
		GameSettings.speak_instruction(
			tr("Поздравляем! Задание выполнено успешно."),
			"Құттықтаймыз! Тапсырма сәтті орындалды.",
			"exam_passed"
		)
		emit_signal("exam_passed", completed_tasks, PddManager.total_penalty_points)

func complete_autodrome_exercise(exercise_id: String, display_name: String) -> void:
	complete_special_exercise(exercise_id, display_name)

func _on_maneuver_completed(success: bool) -> void:
	if not PddManager.is_exam_active or not success:
		return
	if GameSettings.current_mode != GameSettings.GameMode.CITY_EXAM:
		return

	completed_tasks += 1
	emit_signal("progress_updated", completed_tasks, required_tasks, tr("Маневры в Алматы"))
	if completed_tasks >= required_tasks:
		PddManager.is_exam_active = false
		_record_result(true, tr("Городской маршрут СпецЦОНа (Алматы) выполнен"))
		GameSettings.speak_instruction(
			tr("Поздравляем! Городской маршрут выполнен, экзамен сдан."),
			"Құттықтаймыз! Қалалық бағыт орындалды, емтихан тапсырылды.",
			"exam_passed"
		)
		emit_signal("exam_passed", completed_tasks, PddManager.total_penalty_points)

func _on_exam_failed(reason: String) -> void:
	_record_result(false, reason)
	GameSettings.speak_instruction(
		tr("Экзамен не сдан. Допущено критическое нарушение или превышен лимит баллов."),
		"Емтихан тапсырылмады. Өрескел бұзушылыққа жол берілді.",
		"exam_failed"
	)

func _record_result(passed: bool, summary: String) -> void:
	var duration_sec := int((Time.get_ticks_msec() - session_start_msec) / 1000.0)
	var mode_names := {
		GameSettings.GameMode.BEGINNER_TUTORIAL: tr("Обучение с нуля"),
		GameSettings.GameMode.CITY_EXAM: tr("Город Алматы"),
		GameSettings.GameMode.AUTODROME_EXAM: tr("Автодром"),
		GameSettings.GameMode.DOSTYK_HILL_DRILL: tr("Подъем Достык"),
		GameSettings.GameMode.PARALLEL_PARKING_DRILL: tr("Параллельная парковка"),
		GameSettings.GameMode.REGULATOR_DRILL: tr("Регулировщик (5.10)"),
		GameSettings.GameMode.RAILWAY_DRILL: tr("Ж/Д переезд (Раздел 15)"),
		GameSettings.GameMode.FREE_DRIVE: tr("Свободный")
	}
	var weather_name := tr("Ясно") if GameSettings.weather_mode == GameSettings.WeatherMode.CLEAR else (tr("Дождь") if GameSettings.weather_mode == GameSettings.WeatherMode.RAIN else tr("Гололед"))
	var record := {
		"date": Time.get_datetime_string_from_system(),
		"cadet_name": tr(GameSettings.cadet_name),
		"school_name": tr(GameSettings.driving_school_name),
		"car_model": GameSettings.get_car_display_name(),
		"weather": "%s / %s" % [weather_name, GameSettings.get_time_display_name()],
		"mode": mode_names.get(GameSettings.current_mode, tr("Город")),
		"passed": passed,
		"summary": summary,
		"penalty_points": PddManager.total_penalty_points,
		"fine_mrp": PddManager.total_fine_mrp,
		"fine_kzt": PddManager.total_fine_kzt,
		"tasks": completed_tasks,
		"duration_sec": duration_sec,
		"violations": PddManager.violation_log.duplicate(true)
	}
	history.push_front(record)
	if history.size() > 100:
		history.resize(100)
	_save_history()

func export_record_to_csv(record: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(EXPORT_DIR)
	var stamp := str(record.get("date", "session")).replace(":", "-").replace(" ", "_")
	var file_path := "%s/protocol_%s.csv" % [EXPORT_DIR, stamp]
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		return ""

	file.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))
	file.store_line(tr("Автошкола;Курсант;Дата;Режим;Автомобиль;Погода и время;Результат;Штрафные баллы;Штрафы КоАП РК (тенге);Со скидкой 50% (тенге);Длительность (сек)"))
	var res_str := tr("СДАН") if record.get("passed", false) else tr("НЕ СДАН")
	var f_sum := FineCalculatorKZ.sum_violations_kzt(record.get("violations", []))
	file.store_line("%s;%s;%s;%s;%s;%s;%s;%d;%d;%d;%d" % [
		record.get("school_name", ""),
		record.get("cadet_name", ""),
		record.get("date", ""),
		record.get("mode", ""),
		record.get("car_model", ""),
		record.get("weather", ""),
		res_str,
		int(record.get("penalty_points", 0)),
		int(f_sum["kzt"]),
		int(f_sum["kzt_50"]),
		int(record.get("duration_sec", 0))
	])
	file.store_line("")
	file.store_line(tr("№;Время от старта (сек);Статья ПДД РК;Описание нарушения;Штрафные баллы;Координата X;Координата Z"))
	var violations: Array = record.get("violations", [])
	for i in range(violations.size()):
		var v: Dictionary = violations[i]
		file.store_line("%d;%d;%s;%s;%d;%.1f;%.1f" % [
			i + 1,
			int(v.get("elapsed_sec", 0)),
			v.get("article", ""),
			v.get("description", ""),
			int(v.get("points", 0)),
			float(v.get("pos_x", 0.0)),
			float(v.get("pos_z", 0.0))
		])
	file.close()
	return ProjectSettings.globalize_path(file_path)

func export_record_to_printable_html(record: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(EXPORT_DIR)
	var stamp := str(record.get("date", "session")).replace(":", "-").replace(" ", "_")
	var file_path := "%s/protocol_%s.html" % [EXPORT_DIR, stamp]
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if not file:
		return ""

	var passed: bool = record.get("passed", false)
	var status_badge := tr("<span style='color:#15803d;font-weight:bold;'>СДАН (ӨТТІ)</span>") if passed else tr("<span style='color:#b91c1c;font-weight:bold;'>НЕ СДАН (ӨТПЕДІ)</span>")
	var rows_html := ""
	var violations: Array = record.get("violations", [])
	if violations.is_empty():
		rows_html = tr("<tr><td colspan='5' style='text-align:center;'>Нарушений ПДД РК не зафиксировано</td></tr>")
	else:
		for i in range(violations.size()):
			var v: Dictionary = violations[i]
			rows_html += tr("<tr><td>%d</td><td>%d сек</td><td><b>%s</b></td><td>%s<br><small>Координаты: X=%.1f, Z=%.1f</small></td><td>+%d</td></tr>") % [
				i + 1,
				int(v.get("elapsed_sec", 0)),
				v.get("article", ""),
				v.get("description", ""),
				float(v.get("pos_x", 0.0)),
				float(v.get("pos_z", 0.0)),
				int(v.get("points", 0))
			]

	var template := """<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Протокол практического экзамена ПДД РК</title>
<style>
  body { font-family: Arial, sans-serif; margin: 32px; color: #111827; }
  h1 { font-size: 20px; border-bottom: 2px solid #1e3a8a; padding-bottom: 8px; }
  .meta { width: 100%%; border-collapse: collapse; margin-bottom: 20px; }
  .meta td { padding: 6px 10px; border: 1px solid #d1d5db; }
  .meta td.lbl { background: #f3f4f6; font-weight: bold; width: 220px; }
  table.log { width: 100%%; border-collapse: collapse; }
  table.log th, table.log td { border: 1px solid #9ca3af; padding: 8px; text-align: left; }
  table.log th { background: #1e3a8a; color: white; }
  .sign { margin-top: 40px; display: flex; justify-content: space-between; }
  @media print { .no-print { display: none; } }
</style>
</head>
<body>
<button class="no-print" onclick="window.print()" style="padding:10px 18px;background:#1e3a8a;color:#fff;border:none;border-radius:4px;cursor:pointer;margin-bottom:16px;">Печать / Сохранить как PDF</button>
<h1>ЭКЗАМЕНАЦИОННЫЙ ЛИСТ ПРАКТИЧЕСКОГО ВОЖДЕНИЯ (РК)</h1>
<table class="meta">
  <tr><td class="lbl">Учебная организация:</td><td>%s</td></tr>
  <tr><td class="lbl">Кандидат в водители:</td><td>%s</td></tr>
  <tr><td class="lbl">Дата и время заезда:</td><td>%s</td></tr>
  <tr><td class="lbl">Этап экзамена / ТС:</td><td>%s • %s (%s)</td></tr>
  <tr><td class="lbl">Итоговый результат:</td><td>%s (Штрафные баллы: %d / 100 | Штрафы КоАП РК: %s)</td></tr>
</table>
<h3>Журнал зафиксированных нарушений ПДД РК и регламента СпецЦОН</h3>
<table class="log">
  <thead><tr><th>№</th><th>Время</th><th>Статья ПДД РК</th><th>Описание нарушения и место</th><th>Баллы</th></tr></thead>
  <tbody>%s</tbody>
</table>
<div class="sign">
  <div>Экзаменатор / Инструктор: ______________________</div>
  <div>Курсант: ______________________</div>
</div>
</body>
</html>"""
	for label in PROTOCOL_LABELS:
		template = template.replace(label, tr(label))
	var html := template % [
		record.get("school_name", ""),
		record.get("cadet_name", ""),
		record.get("date", ""),
		record.get("mode", ""),
		record.get("car_model", ""),
		record.get("weather", ""),
		status_badge,
		int(record.get("penalty_points", 0)),
		tr("%s (50%% за 7 сут.: %s)") % [
			FineCalculatorKZ.format_kzt(int(FineCalculatorKZ.sum_violations_kzt(violations)["kzt"])),
			FineCalculatorKZ.format_kzt(int(FineCalculatorKZ.sum_violations_kzt(violations)["kzt_50"]))
		],
		rows_html
	]
	file.store_string(html)
	file.close()
	return ProjectSettings.globalize_path(file_path)

func _save_history() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(history, "	"))

func _load_history() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		history.clear()
		for item in parsed:
			if item is Dictionary:
				history.append(item)

func complete_beginner_tutorial() -> void:
	if not PddManager.is_exam_active:
		return
	completed_tasks = required_tasks
	PddManager.is_exam_active = false
	_record_result(true, tr("Интерактивный курс «Обучение с нуля» (10/10) пройден"))
	GameSettings.speak_instruction(
		tr("Поздравляем! Базовый курс вождения с нуля пройден. Теперь вы готовы к экзамену на автодроме и в городе Алматы!"),
		"Құттықтаймыз! Нөлден бастап жүргізу курсы аяқталды. Енді автодром мен Алматы қаласындағы емтиханға дайынсыз!",
		"exam_passed"
	)
	emit_signal("exam_passed", completed_tasks, 0)
