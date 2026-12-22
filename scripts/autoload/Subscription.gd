extends Node
## Платный доступ через Google Play: подписка с ПРЕДОПЛАЧЕННЫМ планом на 1 месяц
## (без автопродления — пользователь сам продлевает покупкой ещё одного месяца).
##
## Что бесплатно, настраивается в FREE_MODES. На Windows и в редакторе всё открыто:
## платный доступ включается только в Android-сборке с плагином GodotGooglePlayBilling.

## Закрытое тестирование: все режимы открыты без подписки.
## ПЕРЕД ВЫПУСКОМ В PRODUCTION вернуть false, иначе подписку никто не увидит.
const OPEN_FOR_TESTING := true

signal access_changed(has_access: bool)
signal status_message(text: String)

## ID подписки и базового плана — должны совпадать с Play Console
## (Монетизация → Подписки). См. SIGNING_AND_PLAY_UPLOAD.md.
const PRODUCT_ID := "pdd_kz_month_access"
const BASE_PLAN_ID := "month-prepaid"

## Режимы, доступные без подписки (значения GameSettings.GameMode).
var FREE_MODES: Array[int] = [
	GameSettings.GameMode.AUTODROME_EXAM,
]

## Сколько дней доверять сохранённой подписке без связи с Google Play.
const OFFLINE_GRACE_DAYS := 3
const SAVE_PATH := "user://subscription.cfg"
const PRODUCT_TYPE_SUBS := 1  # BillingClient.ProductType.SUBS

var billing_enabled := false   # true только на Android с плагином
var has_access := false
var formatted_price := ""       # цена из Google Play, например «4 990,00 ₸»
var pending := false            # платёж ждёт подтверждения (например, оплата наличными)

var _client: Node = null
var _last_verified_unix := 0


func _ready() -> void:
	if not OS.has_feature("android"):
		has_access = true
		return
	_load_cache()
	if not Engine.has_singleton("GodotGooglePlayBilling"):
		push_warning("GodotGooglePlayBilling plugin not found: paid modes stay locked")
		return
	billing_enabled = true
	var script: Script = load("res://addons/GodotGooglePlayBilling/BillingClient.gd")
	_client = script.new()
	add_child(_client)
	_client.connected.connect(_on_connected)
	_client.connect_error.connect(func(code: int, msg: String): push_warning("Billing connect error %d %s" % [code, msg]))
	_client.query_product_details_response.connect(_on_product_details)
	_client.query_purchases_response.connect(_on_query_purchases)
	_client.on_purchase_updated.connect(_on_purchase_updated)
	_client.acknowledge_purchase_response.connect(_on_acknowledged)
	_client.start_connection()


func is_mode_free(mode: int) -> bool:
	return mode in FREE_MODES


func can_play(mode: int) -> bool:
	return OPEN_FOR_TESTING or has_access or is_mode_free(mode)


func price_text() -> String:
	return formatted_price if formatted_price != "" else "$10"


## Открыть окно оплаты Google Play (покупка или продление ещё на месяц).
func buy() -> void:
	if not billing_enabled or _client == null:
		status_message.emit(tr("Покупка недоступна: нужен Google Play на этом устройстве."))
		return
	if not _client.is_ready():
		_client.start_connection()
		status_message.emit(tr("Подключаемся к Google Play… Попробуйте ещё раз через пару секунд."))
		return
	var r: Dictionary = _client.purchase_subscription(PRODUCT_ID, BASE_PLAN_ID)
	var code := int(r.get("response_code", 0))
	if code != 0:
		status_message.emit(_error_text(code))


## Проверить покупки заново (кнопка «Восстановить покупку»).
func restore() -> void:
	if billing_enabled and _client and _client.is_ready():
		status_message.emit(tr("Проверяем покупку…"))
		_client.query_purchases(PRODUCT_TYPE_SUBS)
	elif billing_enabled and _client:
		_client.start_connection()


func _on_acknowledged(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != 0:
		push_warning("Billing acknowledge failed: %s" % r)


func _on_connected() -> void:
	_client.query_product_details(PackedStringArray([PRODUCT_ID]), PRODUCT_TYPE_SUBS)
	_client.query_purchases(PRODUCT_TYPE_SUBS)


func _on_product_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != 0:
		return
	for p in _arr(r.get("product_details")):
		if p.get("product_id", "") != PRODUCT_ID:
			continue
		for offer in _arr(p.get("subscription_offer_details")):
			if offer.get("base_plan_id", "") != BASE_PLAN_ID:
				continue
			var phases: Array = _arr(offer.get("pricing_phases"))
			if phases.size() > 0:
				formatted_price = str(phases[phases.size() - 1].get("formatted_price", ""))


func _on_query_purchases(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != 0:
		# Нет связи с Google Play: остаёмся на сохранённом состоянии (с ограничением по дням)
		return
	_apply_purchases(_arr(r.get("purchases")), true)


func _on_purchase_updated(r: Dictionary) -> void:
	var code := int(r.get("response_code", -1))
	if code == 0:
		_apply_purchases(_arr(r.get("purchases")), false)
	elif code == 7:  # ITEM_ALREADY_OWNED
		restore()
	elif code != 1:  # 1 = пользователь закрыл окно оплаты
		status_message.emit(_error_text(code))


## authoritative = полный список активных покупок (query_purchases):
## если нашей подписки в нём нет, доступ закрывается.
func _apply_purchases(purchases: Array, authoritative: bool) -> void:
	var active := false
	pending = false
	for p in purchases:
		if not (PRODUCT_ID in _arr(p.get("product_ids"))):
			continue
		var state := int(p.get("purchase_state", 0))
		if state == 1 and not bool(p.get("is_suspended", false)):  # PURCHASED
			active = true
			if not bool(p.get("is_acknowledged", false)):
				# Без подтверждения Google вернёт деньги через 3 дня
				_client.acknowledge_purchase(str(p.get("purchase_token", "")))
		elif state == 2:  # PENDING
			pending = true
	if active:
		_set_access(true)
		status_message.emit(tr("Доступ открыт. Спасибо!"))
	elif authoritative:
		_set_access(false)
		if pending:
			status_message.emit(tr("Оплата ожидает подтверждения. Доступ откроется после неё."))
	elif pending:
		status_message.emit(tr("Оплата ожидает подтверждения. Доступ откроется после неё."))


func _set_access(value: bool) -> void:
	_last_verified_unix = int(Time.get_unix_time_from_system())
	var changed := value != has_access
	has_access = value
	_save_cache()
	if changed:
		access_changed.emit(has_access)


func _load_cache() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var cached := bool(cfg.get_value("subscription", "active", false))
	_last_verified_unix = int(cfg.get_value("subscription", "verified_unix", 0))
	var age_days := (Time.get_unix_time_from_system() - _last_verified_unix) / 86400.0
	has_access = cached and age_days >= 0.0 and age_days <= OFFLINE_GRACE_DAYS


func _save_cache() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("subscription", "active", has_access)
	cfg.set_value("subscription", "verified_unix", _last_verified_unix)
	cfg.save(SAVE_PATH)


## Ответы плагина могут содержать null или PackedArray вместо Array
static func _arr(v) -> Array:
	if v == null:
		return []
	return Array(v)


func _error_text(code: int) -> String:
	match code:
		2, 12, -1, -3: return tr("Нет связи с Google Play. Проверьте интернет и попробуйте снова.")
		3: return tr("Оплата через Google Play недоступна на этом устройстве или аккаунте.")
		4: return tr("Подписка пока недоступна в магазине. Попробуйте позже.")
		_: return tr("Не удалось выполнить покупку (код %d). Попробуйте позже.") % code
