class_name PaywallDialog
extends Control
## Окно «Полный доступ на месяц». Показывается, когда выбранный режим требует подписки.
## Создаётся кодом: PaywallDialog.open(parent, mode, on_unlocked).

var _mode: int = 0
var _on_unlocked: Callable
var _status: Label
var _buy_btn: Button


static func open(parent: Node, mode: int, on_unlocked: Callable) -> PaywallDialog:
	var d := PaywallDialog.new()
	d._mode = mode
	d._on_unlocked = on_unlocked
	parent.add_child(d)
	return d


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.16, 0.98)
	sb.border_color = Color(0.96, 0.78, 0.17)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(26)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	var title := Label.new()
	title.text = tr("Полный доступ на 1 месяц")
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.96, 0.78, 0.17))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(500, 0)
	body.add_theme_font_size_override("font_size", 18)
	body.text = tr("Этот режим открывается по подписке.\n\n") \
		+ tr("• Экзамен в городе Алматы\n• Обучение с нуля\n• Свободная езда и подъём на Достык\n• Парковка, регулировщик, железнодорожный переезд\n\n") \
		+ tr("Автодром остаётся бесплатным.\n") \
		+ tr("Подписка без автопродления: через месяц доступ закончится, и его можно продлить здесь же.")
	box.add_child(body)

	_buy_btn = Button.new()
	_buy_btn.custom_minimum_size = Vector2(0, 60)
	_buy_btn.add_theme_font_size_override("font_size", 24)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.10, 0.52, 0.30)
	bsb.set_corner_radius_all(10)
	_buy_btn.add_theme_stylebox_override("normal", bsb)
	var bsh := bsb.duplicate() as StyleBoxFlat
	bsh.bg_color = bsb.bg_color.lightened(0.15)
	_buy_btn.add_theme_stylebox_override("hover", bsh)
	_buy_btn.add_theme_stylebox_override("pressed", bsh)
	_buy_btn.pressed.connect(func(): Subscription.buy())
	box.add_child(_buy_btn)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var restore := Button.new()
	restore.text = tr("Восстановить покупку")
	restore.pressed.connect(func(): Subscription.restore())
	row.add_child(restore)
	var later := Button.new()
	later.text = tr("Позже")
	later.pressed.connect(queue_free)
	row.add_child(later)

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_color_override("font_color", Color(0.66, 0.74, 0.82))
	box.add_child(_status)

	Subscription.status_message.connect(_on_status)
	Subscription.access_changed.connect(_on_access_changed)
	_refresh_price()


func _process(_d: float) -> void:
	# Цена приходит из Google Play асинхронно
	_refresh_price()


func _refresh_price() -> void:
	if _buy_btn:
		_buy_btn.text = tr("Купить месяц — %s") % Subscription.price_text()


func _on_status(text: String) -> void:
	if _status:
		_status.text = text


func _on_access_changed(has_access: bool) -> void:
	if has_access and Subscription.can_play(_mode):
		var cb := _on_unlocked
		queue_free()
		if cb.is_valid():
			cb.call()


func _exit_tree() -> void:
	if Subscription.status_message.is_connected(_on_status):
		Subscription.status_message.disconnect(_on_status)
	if Subscription.access_changed.is_connected(_on_access_changed):
		Subscription.access_changed.disconnect(_on_access_changed)
