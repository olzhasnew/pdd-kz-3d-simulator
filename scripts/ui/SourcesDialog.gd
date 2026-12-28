class_name SourcesDialog
extends AcceptDialog
## v8.12.2: официальные источники правил и оговорка, что приложение не связано с госорганами.
## Нужен по политике Google Play «Misleading Claims» для приложений с госинформацией.

const SOURCES := [
	["Правила дорожного движения РК (постановление Правительства РК от 13.11.2014 № 1196)",
		"https://adilet.zan.kz/rus/docs/P1400001196", "https://adilet.zan.kz/kaz/docs/P1400001196"],
	["Кодекс РК об административных правонарушениях",
		"https://adilet.zan.kz/rus/docs/K1400000235", "https://adilet.zan.kz/kaz/docs/K1400000235"],
	["Как получить водительское удостоверение (портал госуслуг gov.kz)",
		"https://www.gov.kz/situations/56/intro?lang=ru", "https://www.gov.kz/situations/56/intro?lang=en"],
]

static func open(parent: Node) -> SourcesDialog:
	var d := SourcesDialog.new()
	parent.add_child(d)
	d.popup_centered(Vector2i(740, 480))
	return d

static func url_for(src: Array, lang: String) -> String:
	# Для английского у портала gov.kz есть своя версия, у adilet — русская
	if lang == "en" and str(src[2]).contains("lang=en"):
		return src[2]
	return src[1]

func _ready() -> void:
	title = tr("Источники и оговорка")
	ok_button_text = tr("Закрыть")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(680, 0)
	var note := Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(680, 0)
	note.text = tr("«ПДД РК 3D» — неофициальное учебное приложение независимого разработчика. Оно не связано с государственными органами Республики Казахстан и не представляет их: ни МВД РК, ни Госкорпорацию «Правительство для граждан» (СпецЦОН), ни систему «Сергек». Приложение не оказывает госуслуг, не записывает на экзамен и не выдаёт водительских удостоверений.") \
		+ "\n\n" + tr("Правила и штрафы взяты из официальных текстов. Всегда сверяйтесь с их действующей редакцией:")
	box.add_child(note)
	for src in SOURCES:
		var url := url_for(src, GameSettings.language)
		var link := LinkButton.new()
		link.text = tr(src[0])
		link.tooltip_text = url
		link.uri = url
		link.underline = LinkButton.UNDERLINE_MODE_ALWAYS
		box.add_child(link)
		var url_label := Label.new()
		url_label.text = url
		url_label.add_theme_font_size_override("font_size", 12)
		url_label.modulate = Color(1, 1, 1, 0.6)
		box.add_child(url_label)
	add_child(box)
	confirmed.connect(queue_free)
	canceled.connect(queue_free)
