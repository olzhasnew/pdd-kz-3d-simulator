extends Node

const ROUTES_SAVE_PATH := "user://custom_routes.json"

var routes: Array[Dictionary] = []

func _ready() -> void:
	_load_routes()
	if routes.is_empty():
		_init_default_almaty_routes()
		_save_routes()

func _init_default_almaty_routes() -> void:
	routes = [
		{
			"id": "almaty_spectson_classic",
			"name": "Стандарт СпецЦОН (Классический круг Алматы)",
			"description": "Сбалансированный экзаменационный маршрут: Абылай хана -> Толе би -> Достык -> Остановка -> Сатпаева.",
			"steps": [
				int(LanePath.TurnDirection.STRAIGHT),
				int(LanePath.TurnDirection.RIGHT),
				int(LanePath.TurnDirection.STRAIGHT),
				int(LanePath.TurnDirection.PULL_OVER),
				int(LanePath.TurnDirection.RIGHT)
			]
		},
		{
			"id": "almaty_buslane_ring",
			"name": "Экзамен: Кольцо Абая и полоса Bus Lane",
			"description": "Поворот на пр. Абая, проезд кольцевой развязки и контроль выделенной полосы Назарбаева / Достык.",
			"steps": [
				int(LanePath.TurnDirection.RIGHT),
				int(LanePath.TurnDirection.LEFT),
				int(LanePath.TurnDirection.RIGHT),
				int(LanePath.TurnDirection.STRAIGHT),
				int(LanePath.TurnDirection.PULL_OVER)
			]
		},
		{
			"id": "almaty_dostyk_medeu",
			"name": "Горный маршрут: Выход на подъем пр. Достык",
			"description": "Движение через центр Алматы с выходом на крутой подъем по пр. Достык в сторону Медеу.",
			"steps": [
				int(LanePath.TurnDirection.STRAIGHT),
				int(LanePath.TurnDirection.RIGHT),
				int(LanePath.TurnDirection.STRAIGHT),
				int(LanePath.TurnDirection.RIGHT),
				int(LanePath.TurnDirection.STRAIGHT),
				int(LanePath.TurnDirection.STRAIGHT)
			]
		}
	]

func get_route_by_id(route_id: String) -> Dictionary:
	for r in routes:
		if str(r.get("id", "")) == route_id:
			return r
	return {}

func get_active_route() -> Dictionary:
	if GameSettings.active_route_id == "":
		return {}
	return get_route_by_id(GameSettings.active_route_id)

func save_or_update_route(route_id: String, route_name: String, description: String, steps: Array[int]) -> String:
	var final_id := route_id
	if final_id == "":
		final_id = "custom_%d" % Time.get_ticks_msec()

	var payload := {
		"id": final_id,
		"name": route_name.strip_edges() if route_name.strip_edges() != "" else tr("Новый маршрут инструктора"),
		"description": description.strip_edges(),
		"steps": steps.duplicate()
	}

	var replaced := false
	for i in range(routes.size()):
		if str(routes[i].get("id", "")) == final_id:
			routes[i] = payload
			replaced = true
			break

	if not replaced:
		routes.append(payload)

	_save_routes()
	return final_id

func delete_route(route_id: String) -> void:
	for i in range(routes.size() - 1, -1, -1):
		if str(routes[i].get("id", "")) == route_id:
			routes.remove_at(i)
			break
	if GameSettings.active_route_id == route_id:
		GameSettings.active_route_id = ""
	if routes.is_empty():
		_init_default_almaty_routes()
	_save_routes()

func direction_to_label(dir_int: int) -> String:
	match dir_int:
		int(LanePath.TurnDirection.STRAIGHT): return tr("⬆ Прямо на перекрестке")
		int(LanePath.TurnDirection.RIGHT): return tr("➡ Поворот направо")
		int(LanePath.TurnDirection.LEFT): return tr("⬅ Поворот налево")
		int(LanePath.TurnDirection.U_TURN): return tr("↩ Разворот на перекрестке")
		int(LanePath.TurnDirection.PULL_OVER): return tr("🅿 Остановка у правого края")
		_: return tr("⬆ Прямо")

func _save_routes() -> void:
	var file := FileAccess.open(ROUTES_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(routes, "\t"))

func _load_routes() -> void:
	if not FileAccess.file_exists(ROUTES_SAVE_PATH):
		return
	var file := FileAccess.open(ROUTES_SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		routes.clear()
		for item in parsed:
			if item is Dictionary and item.has("steps"):
				# v8.11: на карте появилась настоящая ул. Гоголя, а школьная улица теперь Толе би
				item["description"] = str(item.get("description", "")).replace("Абылай хана -> Гоголя ->", "Абылай хана -> Толе би ->")
				routes.append(item)
