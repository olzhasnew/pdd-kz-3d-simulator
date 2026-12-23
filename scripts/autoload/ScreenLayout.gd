extends Node
## Книжный и альбомный экран: масштаб интерфейса, вырезы камеры, угол обзора 3D-камеры.
## Интерфейс рассчитан на 1366×768; когда телефон стоит вертикально, база переворачивается
## (768×1366), поэтому кнопки и текст остаются того же физического размера.

enum Mode { AUTO, PORTRAIT, LANDSCAPE }

const BASE := Vector2i(1366, 768)

func _ready() -> void:
	get_window().size_changed.connect(refresh)
	apply_orientation()
	refresh()

func is_portrait() -> bool:
	if not (OS.has_feature("mobile") or GameSettings.show_touch_controls):
		return false
	var win := get_window().size
	return win.y > win.x

func refresh() -> void:
	var base := Vector2i(BASE.y, BASE.x) if is_portrait() else BASE
	if get_window().content_scale_size != base:
		get_window().content_scale_size = base

# «Авто» следует датчику и системной блокировке поворота; два других режима работают и при блокировке
func apply_orientation() -> void:
	if not OS.has_feature("mobile"):
		return
	match GameSettings.screen_mode:
		Mode.PORTRAIT: DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_PORTRAIT)
		Mode.LANDSCAPE: DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR_LANDSCAPE)
		_: DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR)

## Отступы от выреза камеры и полосы жестов в единицах интерфейса: x — слева, y — сверху, z — справа, w — снизу
func safe_insets() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO # на ПК безопасная зона считается от монитора, а не от окна
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var k := get_window().get_visible_rect().size / Vector2(win)
	return Vector4(
		maxf(0.0, safe.position.x * k.x), maxf(0.0, safe.position.y * k.y),
		maxf(0.0, (win.x - safe.end.x) * k.x), maxf(0.0, (win.y - safe.end.y) * k.y))

## Вертикальный угол обзора: на узком экране шире, иначе не видно соседних полос и знаков
func camera_fov(landscape_fov: float) -> float:
	if not is_portrait():
		return landscape_fov
	var win := get_window().size
	var half := tan(deg_to_rad(landscape_fov * 0.5)) * 0.68 * float(win.y) / float(win.x)
	return rad_to_deg(2.0 * atan(minf(half, 1.1)))

## Экраны с колонками (кабинет, редактор маршрутов): на книжном экране колонки встают друг под другом
func stack_columns(screen: Control) -> void:
	var update := func():
		var body := screen.get_node("Margin/MainVBox/BodyHBox") as BoxContainer
		body.vertical = is_portrait()
		for col: Control in body.get_children():
			col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var ins := safe_insets()
		var margin := screen.get_node("Margin") as MarginContainer
		margin.add_theme_constant_override("margin_left", 20 + int(ins.x))
		margin.add_theme_constant_override("margin_top", 18 + int(ins.y))
		margin.add_theme_constant_override("margin_right", 20 + int(ins.z))
		margin.add_theme_constant_override("margin_bottom", 18 + int(ins.w))
	update.call()
	get_viewport().size_changed.connect(update)
	screen.tree_exiting.connect(func(): get_viewport().size_changed.disconnect(update))
