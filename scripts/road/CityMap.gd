class_name CityMap
extends RefCounted
# v8.11: план города в одном месте. По нему строятся улицы, перекрёстки и дорожный граф,
# и его же рисуют мини-карта, карта нарушений и редактор маршрутов.
# Улицы стоят в том же порядке, что в настоящей Алматы: север (вокзал) — вверху, −Z; горы — на юге, +Z.
# Расстояния между улицами сжаты.

const XS := [-285.0, -190.0, -95.0, 0.0, 95.0]
const ZS := [-285.0, -190.0, -95.0, 0.0, 95.0, 190.0]
const NS_NAMES := ["ул. Байтурсынова", "пр. Сейфуллина", "пр. Абылай хана", "пр. Назарбаева", "пр. Достык"]
const EW_NAMES := ["пр. Райымбека", "ул. Гоголя", "ул. Толе би", "пр. Абая", "ул. Сатпаева", "пр. Аль-Фараби"]

const ROAD_LEN := 80.0
const HALF_NODE := 7.5

# Индексы улиц, на которых стоит старый центр (координаты учебных заданий от него)
const COL_ABYLAI := 2
const COL_NAZARBAYEV := 3
const COL_DOSTYK := 4
const ROW_TOLE_BI := 2
const ROW_ABAY := 3
const ROW_SATPAYEV := 4

# Перекрёстки без светофора: главная дорога идёт с запада на восток, поперечная — под знаком STOP
const STOP_NODES := [Vector2i(2, 3), Vector2i(0, 1)]
const ROUNDABOUT := Vector2i(3, 3)
# v8.12: «Уступите дорогу» (2.4) на поперечной улице и перекрёсток равнозначных дорог (1.6, помеха справа)
const GIVE_WAY_NODES := [Vector2i(0, 2), Vector2i(0, 4)]
const EQUAL_NODES := [Vector2i(1, 1)]

const RAIL_Z := -345.0
const RAIL_AVENUE_LEN := 105.0
const HILL_TOP_Z := 260.0
const AUTODROME := Vector2(210.0, 0.0)

const MAP_MIN := Vector2(-392.0, -442.0)
const MAP_MAX := Vector2(294.0, 286.0)

# Достопримечательности: id, название, история в одну-две фразы, место, радиус «открытия»
static func sights() -> Array[Dictionary]:
	return [
		_sight("cathedral", "Вознесенский собор", "Один из самых высоких деревянных храмов мира. Строительством в начале XX века руководил Андрей Зенков. Собор выстоял в землетрясении 1911 года.", 47.5, -142.5, 62.0),
		_sight("bazaar", "Зелёный базар", "Главный рынок города: сухофрукты, специи, курт и алматинские яблоки.", 47.5, -237.5, 58.0),
		_sight("tsum", "ЦУМ и Арбат на Жибек жолы", "Главный универмаг города и пешеходная улица с художниками и музыкантами.", -47.5, -237.5, 58.0),
		_sight("station", "Вокзал Алматы-2", "Адрес вокзала: проспект Абылай хана, 1. Отсюда проспект идёт прямо в сторону гор.", -95.0, -322.0, 62.0),
		_sight("gov_house", "Старый Дом правительства", "Закончен в 1957 году как Дом правительства. Сейчас здесь Казахстанско-Британский технический университет.", -47.5, -142.5, 58.0),
		_sight("opera", "Театр оперы и балета имени Абая", "Здание открылось в ноябре 1941 года. В нём соединились классика и казахский орнамент.", -47.5, -25.0, 56.0),
		_sight("hotel", "Гостиница «Казахстан»", "Построена в 1977 году и до 2008 года была самым высоким зданием страны. Золотая корона скрывает шахту лифта.", 47.5, -47.5, 56.0),
		_sight("palace", "Дворец Республики и памятник Абаю", "Дворец открыт в 1970 году. Перед ним стоит бронзовый Абай, а рядом нижняя станция канатной дороги.", 118.0, -18.0, 58.0),
		_sight("republic", "Площадь Республики", "Монумент Независимости: на высокой стеле стоит Золотой воин на крылатом барсе. За площадью находится акимат.", -47.5, 142.5, 60.0),
		_sight("museum", "Центральный государственный музей", "Здание с куполами построено в 1985 году. Внутри хранится история Казахстана от древних кочевников до наших дней.", 47.5, 142.5, 60.0),
		_sight("mosque", "Центральная мечеть", "Строительство закончено в 1999 году. Главный купол высотой 36 метров покрыт золотом, минарет поднимается на 47 метров.", 131.0, -237.5, 60.0),
		_sight("arasan", "Бани «Арасан»", "Большая баня, построенная в 1979–1982 годах. Внутри есть восточная, русская и финская парные.", 131.0, -142.5, 58.0),
		_sight("nikolsky", "Никольский собор", "Построен в 1906–1908 годах. Семь лазурных куполов видны с улицы Байтурсынова.", -237.5, -47.5, 58.0),
		_sight("auezov", "Театр имени Ауэзова", "Казахский драматический театр носит имя писателя Мухтара Ауэзова, автора романа «Путь Абая».", -318.0, -47.5, 58.0),
		_sight("circus", "Казахский государственный цирк", "Архитектор Владимир Кацев отказался от готового проекта и придумал свой: круглый ребристый купол, похожий на шатёр.", -318.0, 47.5, 58.0),
		_sight("kaznitu", "Университет имени Сатпаева", "Технический университет назван в честь геолога Каныша Сатпаева.", -237.5, 47.5, 58.0),
		_sight("nurly_tau", "Нурлы Тау", "Стеклянные «кристаллы» делового центра на проспекте Аль-Фараби повторяют силуэт гор.", -142.5, 142.5, 58.0),
		_sight("esentai", "Башня «Есентай»", "Высота башни 168 метров. Она построена в 2008 году.", -237.5, 142.5, 58.0),
		_sight("koktobe", "Канатная дорога на Кок-Тобе", "Кабины поднимаются к телебашне и смотровой площадке над городом.", 150.0, 98.0, 60.0),
		_sight("medeu", "Дорога на Медеу", "Проспект Достык уходит в горы, к высокогорному катку Медеу.", 95.0, 255.0, 26.0),
	]

static func _sight(id: String, title: String, fact: String, x: float, z: float, r: float) -> Dictionary:
	return {"id": id, "title": title, "fact": fact, "pos": Vector2(x, z), "radius": r}

static func has_node(ix: int, iz: int) -> bool:
	if ix < 0 or iz < 0 or ix >= XS.size() or iz >= ZS.size():
		return false
	return not (ix == COL_DOSTYK and iz == ZS.size() - 1) # за Сатпаева пр. Достык поднимается в гору

# Выезды за сетку: переезд на севере и подъём к Медеу на юге (направления как в CityRoads)
static func is_extra_exit(node: Vector2i, dir: int) -> bool:
	return (node == Vector2i(COL_NAZARBAYEV, 0) and dir == 0) or (node == Vector2i(COL_DOSTYK, ROW_SATPAYEV) and dir == 2)

# Название для карты: без «ул.» и «пр.»
static func short_name(street: String) -> String:
	var t := TranslationServer.translate(street) as String
	for part in ["ул. ", "пр. ", " Ave", " St"]:
		t = t.replace(part, "")
	return t

static func node_pos(ix: int, iz: int) -> Vector3:
	return Vector3(XS[ix], 0.0, ZS[iz])

# Участки улиц между соседними перекрёстками: [ось, ix, iz]; "ns" идёт от iz к iz+1, "ew" — от ix к ix+1
static func segments() -> Array:
	var out := []
	for ix in range(XS.size()):
		for iz in range(ZS.size()):
			if has_node(ix, iz) and has_node(ix, iz + 1):
				out.append(["ns", ix, iz])
			if has_node(ix, iz) and has_node(ix + 1, iz):
				out.append(["ew", ix, iz])
	return out

# v8.12: что проверяет каждый участок. Строка — улица, столбцы — участки с севера на юг (проспекты)
# или с запада на восток (улицы). Дорогу под проверку строит RoadTileGenerator, засчитывает StreetDrills.
const NS_DRILLS := [
	["crossing", "obstacle", "school", "no_stopping", "crossing"],
	["obstacle", "crossing", "camera", "bus_lane", "crossing"],
	["obstacle", "crossing", "no_stopping", "camera", "crossing"],
	["crossing", "bus_lane", "crossing", "camera", "bus_lane"],
	["bus_lane", "crossing", "camera", "crossing"],
]
const EW_DRILLS := [
	["crossing", "bus_lane", "crossing", "camera"],
	["school", "crossing", "obstacle", "crossing"],
	["no_stopping", "crossing", "school", "obstacle"],
	["crossing", "obstacle", "no_stopping", "crossing"],
	["obstacle", "school", "limit", "camera"],
	["no_stopping", "camera", "obstacle"],
]

# Середина «зебры» между перекрёстками: метров от середины участка по ходу основного направления
const MID_CROSSING_Z := -4.0

static func drill_at(axis: String, ix: int, iz: int) -> String:
	return NS_DRILLS[ix][iz] if axis == "ns" else EW_DRILLS[iz][ix]

# Где машина: {"kind": "junction", "node"} или {"kind": "street", "axis", "ix", "iz", "along", "side"}.
# along — метры от середины участка на юг или восток, side — от оси улицы на восток или юг. Пусто — вне сетки улиц.
static func locate(pos: Vector3, half_width: float = HALF_NODE) -> Dictionary:
	if absf(pos.y) > 3.0:
		return {}
	for ix in range(XS.size()):
		for iz in range(ZS.size()):
			if has_node(ix, iz) and absf(pos.x - XS[ix]) <= HALF_NODE and absf(pos.z - ZS[iz]) <= HALF_NODE:
				return {"kind": "junction", "node": Vector2i(ix, iz)}
	for s in segments():
		var a := node_pos(s[1], s[2])
		var ns: bool = s[0] == "ns"
		var b := node_pos(s[1], s[2] + 1) if ns else node_pos(s[1] + 1, s[2])
		var rel := pos - (a + b) * 0.5
		var along := rel.z if ns else rel.x
		var side := rel.x if ns else rel.z
		if absf(along) < ROAD_LEN * 0.5 and absf(side) <= half_width:
			return {"kind": "street", "axis": s[0], "ix": s[1], "iz": s[2], "along": along, "side": side}
	return {}

# Все дороги отрезками на плане (для карт): [от, до, вид]; вид 0 — улица, 1 — подъём
static func map_lines() -> Array:
	var out := []
	for ix in range(XS.size()):
		var last := ZS.size() - 1 if has_node(ix, ZS.size() - 1) else ZS.size() - 2
		out.append([Vector2(XS[ix], ZS[0]), Vector2(XS[ix], ZS[last]), 0])
	for iz in range(ZS.size()):
		var last := XS.size() - 1 if has_node(XS.size() - 1, iz) else XS.size() - 2
		out.append([Vector2(XS[0], ZS[iz]), Vector2(XS[last], ZS[iz]), 0])
	out.append([Vector2(XS[COL_NAZARBAYEV], ZS[0]), Vector2(XS[COL_NAZARBAYEV], RAIL_Z - RAIL_AVENUE_LEN * 0.5), 0])
	out.append([Vector2(XS[COL_DOSTYK], ZS[ROW_SATPAYEV]), Vector2(XS[COL_DOSTYK], HILL_TOP_Z), 1])
	return out
