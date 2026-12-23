class_name RouteEditor
extends Control

@export var routes_list: ItemList
@export var route_name_input: LineEdit
@export var route_desc_input: LineEdit
@export var steps_list: ItemList
@export var preview_map: RoutePreviewMap
@export var status_label: Label

@export var new_route_btn: Button
@export var delete_route_btn: Button
@export var add_straight_btn: Button
@export var add_right_btn: Button
@export var add_left_btn: Button
@export var add_uturn_btn: Button
@export var add_pullover_btn: Button
@export var move_up_btn: Button
@export var move_down_btn: Button
@export var remove_step_btn: Button
@export var save_btn: Button
@export var launch_btn: Button
@export var back_btn: Button

var _editing_route_id: String = ""
var _editing_steps: Array[int] = []

func _ready() -> void:
	ScreenLayout.stack_columns(self)
	routes_list.item_selected.connect(_on_route_selected)
	new_route_btn.pressed.connect(_on_new_route)
	delete_route_btn.pressed.connect(_on_delete_route)

	add_straight_btn.pressed.connect(_add_step.bind(int(LanePath.TurnDirection.STRAIGHT)))
	add_right_btn.pressed.connect(_add_step.bind(int(LanePath.TurnDirection.RIGHT)))
	add_left_btn.pressed.connect(_add_step.bind(int(LanePath.TurnDirection.LEFT)))
	add_uturn_btn.pressed.connect(_add_step.bind(int(LanePath.TurnDirection.U_TURN)))
	add_pullover_btn.pressed.connect(_add_step.bind(int(LanePath.TurnDirection.PULL_OVER)))

	move_up_btn.pressed.connect(_on_move_step.bind(-1))
	move_down_btn.pressed.connect(_on_move_step.bind(1))
	remove_step_btn.pressed.connect(_on_remove_step)

	save_btn.pressed.connect(_on_save_route)
	launch_btn.pressed.connect(_on_launch_route)
	back_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))

	_refresh_routes_list(0)

func _refresh_routes_list(select_idx: int = 0) -> void:
	routes_list.clear()
	for r in CustomRouteManager.routes:
		var steps_cnt: int = (r.get("steps", []) as Array).size()
		routes_list.add_item(tr("%s (%d шагов)") % [tr(str(r.get("name", "Маршрут"))), steps_cnt])

	if routes_list.item_count > 0:
		var idx := clampi(select_idx, 0, routes_list.item_count - 1)
		routes_list.select(idx)
		_on_route_selected(idx)

func _on_route_selected(index: int) -> void:
	if index < 0 or index >= CustomRouteManager.routes.size():
		return
	var r: Dictionary = CustomRouteManager.routes[index]
	_editing_route_id = str(r.get("id", ""))
	route_name_input.text = tr(str(r.get("name", "")))
	route_desc_input.text = tr(str(r.get("description", "")))
	_editing_steps.clear()
	for s in r.get("steps", []):
		_editing_steps.append(int(s))
	_refresh_steps_ui()
	status_label.text = tr("Редактирование маршрута: ") + route_name_input.text

func _on_new_route() -> void:
	_editing_route_id = ""
	route_name_input.text = tr("Авторский маршрут автошколы")
	route_desc_input.text = tr("Индивидуальный план экзамена для курсанта")
	_editing_steps = [
		int(LanePath.TurnDirection.STRAIGHT),
		int(LanePath.TurnDirection.RIGHT),
		int(LanePath.TurnDirection.PULL_OVER)
	]
	_refresh_steps_ui()
	status_label.text = tr("Создан черновик нового маршрута. Добавьте шаги и нажмите «Сохранить».")

func _on_delete_route() -> void:
	if _editing_route_id == "":
		return
	CustomRouteManager.delete_route(_editing_route_id)
	_refresh_routes_list(0)
	status_label.text = tr("Маршрут удален.")

func _add_step(dir_int: int) -> void:
	if _editing_steps.size() >= 15:
		status_label.text = tr("Максимум 15 шагов в одном маршруте.")
		return
	_editing_steps.append(dir_int)
	_refresh_steps_ui()
	steps_list.select(_editing_steps.size() - 1)

func _on_move_step(delta: int) -> void:
	var sel := steps_list.get_selected_items()
	if sel.is_empty():
		return
	var i: int = sel[0]
	var ni := i + delta
	if ni < 0 or ni >= _editing_steps.size():
		return
	var tmp := _editing_steps[i]
	_editing_steps[i] = _editing_steps[ni]
	_editing_steps[ni] = tmp
	_refresh_steps_ui()
	steps_list.select(ni)

func _on_remove_step() -> void:
	var sel := steps_list.get_selected_items()
	if sel.is_empty():
		return
	_editing_steps.remove_at(sel[0])
	_refresh_steps_ui()

func _refresh_steps_ui() -> void:
	steps_list.clear()
	for i in range(_editing_steps.size()):
		steps_list.add_item("%d. %s" % [i + 1, CustomRouteManager.direction_to_label(_editing_steps[i])])
	if preview_map:
		preview_map.set_steps(_editing_steps)

func _on_save_route() -> void:
	if _editing_steps.is_empty():
		status_label.text = tr("Добавьте хотя бы 1 маневр перед сохранением.")
		return
	_editing_route_id = CustomRouteManager.save_or_update_route(
		_editing_route_id,
		route_name_input.text,
		route_desc_input.text,
		_editing_steps
	)
	var target_idx := 0
	for i in range(CustomRouteManager.routes.size()):
		if str(CustomRouteManager.routes[i].get("id", "")) == _editing_route_id:
			target_idx = i
			break
	_refresh_routes_list(target_idx)
	status_label.text = tr("Маршрут сохранен в базу инструктора (user://custom_routes.json)!")

func _on_launch_route() -> void:
	if _editing_steps.is_empty():
		status_label.text = tr("Невозможно запустить пустой маршрут.")
		return
	_on_save_route()
	GameSettings.current_mode = GameSettings.GameMode.CITY_EXAM
	GameSettings.active_route_id = _editing_route_id
	get_tree().change_scene_to_file("res://scenes/MainCity.tscn")
