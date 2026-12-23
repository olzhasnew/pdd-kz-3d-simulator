class_name FacadeKit
extends RefCounted
# v8.10: фасады зданий. Окна, витрины и стеклянные панели — плоские прямоугольники с рамами,
# шторами и полками, нарисованными в одном общем атласе. Это красивее прежних тёмных коробок
# и дешевле: 2 треугольника вместо 12, и все окна квартала рисуются одним вызовом.

const CELLS := 4 # атлас 4×4
# Номера ячеек атласа
const WIN_PLAIN := 0      # 0–3: обычные окна с разными шторами
const WIN_WIDE := 4       # 4–6: трёхстворчатые (панельные дома)
const WIN_TALL := 7       # 7: высокое окно с фрамугой (сталинки)
const SHOP := 8           # 8–11: витрины: продукты, кафе, аптека, одежда
const DOOR_GLASS := 12    # стеклянная дверь магазина
const DOOR_WOOD := 13     # деревянная дверь подъезда
const LOGGIA := 14        # остеклённый балкон
const POSTER := 15        # афиша ситилайта

static var _res := {}

var _st := SurfaceTool.new()
var _count := 0

func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

# Прямоугольник на стене: c — центр, n — наружная нормаль (по горизонтали), uv — область текстуры
func quad(c: Vector3, w: float, h: float, n: Vector3, uv: Rect2) -> void:
	var r := Vector3.UP.cross(n).normalized() * w * 0.5
	var u := Vector3.UP * h * 0.5
	var p := [c - r + u, c + r + u, c + r - u, c - r - u]
	var t := [uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)]
	for i in [0, 1, 2, 0, 2, 3]:
		_st.set_normal(n)
		_st.set_uv(t[i])
		_st.add_vertex(p[i])
	_count += 1

func cell(c: Vector3, w: float, h: float, n: Vector3, idx: int) -> void:
	var k := 1.0 / CELLS
	var e := 0.004
	quad(c, w, h, n, Rect2(float(idx % CELLS) * k + e, float(idx / CELLS) * k + e, k - 2.0 * e, k - 2.0 * e))

func commit(parent: Node3D, m: Material) -> void:
	if _count == 0:
		return
	_st.index()
	_st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = _st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# --- Материалы ---
static func windows_mat() -> StandardMaterial3D:
	var dark := GameSettings.is_dark_time()
	var key := "win%s" % dark
	if _res.has(key):
		return _res[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = RoadSignFactory.svg_texture(_atlas_svg(false), 1.0)
	m.roughness = 0.22
	m.metallic = 0.12
	if dark:
		m.emission_enabled = true
		m.emission_texture = RoadSignFactory.svg_texture(_atlas_svg(true), 0.5)
		m.emission = Color.BLACK # картинка прибавляется к чёрному (EMISSION_OP_ADD)
		m.emission_energy_multiplier = 1.1
	_res[key] = m
	return m

static func _atlas_svg(night: bool) -> String:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024'>"
	if night:
		s += "<rect width='1024' height='1024' fill='#000'/>"
	else:
		s += "<defs><linearGradient id='g' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#7f9db8'/><stop offset='.45' stop-color='#3d5266'/><stop offset='1' stop-color='#1c2732'/></linearGradient></defs>"
	for i in range(16):
		s += "<g transform='translate(%d %d)'>%s</g>" % [(i % 4) * 256, (i / 4) * 256, _cell_night(i) if night else _cell_day(i)]
	return s + "</svg>"

static func _glass_bg(frame: String) -> String:
	return "<rect width='256' height='256' fill='%s'/><rect x='14' y='14' width='228' height='228' fill='url(#g)'/>" % frame

static func _cell_day(i: int) -> String:
	var shine := "<path d='M20 150 120 20h34L20 196zM150 236 236 120v30L172 236z' fill='#fff' fill-opacity='.10'/>"
	var fr := "#eceae4"
	match i:
		0: # тюль
			return _glass_bg(fr) + "<rect x='14' y='14' width='70' height='228' fill='#e9e4d8' fill-opacity='.75'/><rect x='172' y='14' width='70' height='228' fill='#e9e4d8' fill-opacity='.75'/>" + shine + _bars(fr, [128], [82])
		1: # плотные шторы
			return _glass_bg(fr) + "<path d='M14 14h84q-6 120-60 228H14zM242 14h-84q6 120 60 228h24z' fill='#9a5a48' fill-opacity='.9'/>" + shine + _bars(fr, [128], [])
		2: # цветы на подоконнике
			return _glass_bg(fr) + "<g fill='#3f7d3c'><circle cx='60' cy='196' r='26'/><circle cx='92' cy='206' r='20'/><circle cx='186' cy='200' r='24'/></g><g fill='#a5563a'><path d='M42 212h52l-6 30H48zM168 214h38l-5 28h-28z'/></g><circle cx='66' cy='186' r='8' fill='#e24a5a'/>" + shine + _bars(fr, [128], [82])
		3: # жалюзи
			var b := ""
			for k in range(11):
				b += "<rect x='14' y='%d' width='228' height='9' fill='#d5d8d6' fill-opacity='.85'/>" % (18 + k * 13)
			return _glass_bg(fr) + b + shine + _bars(fr, [128], [])
		4:
			return _glass_bg(fr) + "<rect x='14' y='14' width='44' height='228' fill='#e9e4d8' fill-opacity='.7'/><rect x='198' y='14' width='44' height='228' fill='#e9e4d8' fill-opacity='.7'/>" + shine + _bars(fr, [88, 168], [])
		5:
			return _glass_bg("#cfd3d4") + "<path d='M14 14h228v64q-114 34-228 0z' fill='#efe9dc' fill-opacity='.8'/>" + shine + _bars("#cfd3d4", [88, 168], [70])
		6: # с наружным блоком кондиционера
			return _glass_bg(fr) + "<rect x='14' y='14' width='90' height='228' fill='#c9b48a' fill-opacity='.7'/>" + shine + _bars(fr, [88, 168], []) + "<rect x='150' y='196' width='90' height='52' rx='4' fill='#e8eaea'/><circle cx='184' cy='222' r='20' fill='#7d8488'/><circle cx='184' cy='222' r='6' fill='#d6dadb'/>"
		7:
			return _glass_bg("#e6dcc6") + "<path d='M14 70h74q-4 90-40 172H14zM242 70h-74q4 90 40 172h34z' fill='#e6ddc8' fill-opacity='.75'/>" + shine + _bars("#e6dcc6", [128], [70])
		8: # продукты
			var shelves := "<rect x='10' y='10' width='236' height='236' fill='#33404a'/>"
			var cols := ["#e25a3c", "#f0c23c", "#5fae4c", "#4c86c6", "#e8e2d0", "#b0467a"]
			for row in range(4):
				for k in range(13):
					shelves += "<rect x='%d' y='%d' width='14' height='%d' fill='%s'/>" % [16 + k * 17, 40 + row * 52 - (k * 7 + row * 3) % 9, 30 + (k * 7 + row * 3) % 9, cols[(k * 5 + row * 2) % 6]]
				shelves += "<rect x='10' y='%d' width='236' height='6' fill='#c9ced1'/>" % (70 + row * 52)
			return "<rect width='256' height='256' fill='#24292e'/>" + shelves + shine + _bars("#24292e", [], [])
		9: # кафе
			return "<rect width='256' height='256' fill='#3b2a20'/><rect x='10' y='10' width='236' height='236' fill='#6a4c36'/><g fill='#f3c46c'><circle cx='56' cy='66' r='14'/><circle cx='128' cy='54' r='14'/><circle cx='200' cy='66' r='14'/></g><path d='M56 10v42M128 10v30M200 10v42' stroke='#201712' stroke-width='4'/><g fill='#2a1d15'><rect x='30' y='176' width='76' height='8'/><rect x='64' y='184' width='8' height='62'/><rect x='150' y='176' width='76' height='8'/><rect x='184' y='184' width='8' height='62'/></g><g fill='#d8a37f'><circle cx='44' cy='132' r='13'/><circle cx='212' cy='136' r='13'/></g><path d='M28 176q0-32 16-32t16 32zM196 176q0-30 16-30t16 30z' fill='#4d7ea8'/>" + shine + _bars("#3b2a20", [], [])
		10: # аптека
			return "<rect width='256' height='256' fill='#e8efe9'/><rect x='10' y='10' width='236' height='236' fill='#c6dccd'/><g fill='#2f9a58'><rect x='108' y='34' width='40' height='120'/><rect x='68' y='74' width='120' height='40'/></g><g fill='#fff'><rect x='22' y='176' width='212' height='26'/><rect x='22' y='212' width='212' height='26'/></g><g fill='#5f9fd0'><rect x='34' y='180' width='22' height='22'/><rect x='92' y='184' width='30' height='18'/><rect x='160' y='180' width='18' height='22'/><rect x='60' y='216' width='30' height='22'/><rect x='190' y='214' width='24' height='24'/></g>" + shine + _bars("#e8efe9", [], [])
		11: # одежда
			return "<rect width='256' height='256' fill='#22262b'/><rect x='10' y='10' width='236' height='236' fill='#7c8791'/><g fill='#efe6da'><circle cx='76' cy='66' r='15'/><circle cx='178' cy='66' r='15'/></g><path d='M46 90h60l10 74H90v72H62v-72H36z' fill='#b23c4c'/><path d='M150 90h56l8 60-12 2v84h-20v-60h-8v60h-20v-84l-12-2z' fill='#2e4d78'/>" + shine + _bars("#22262b", [], [])
		12:
			return "<rect width='256' height='256' fill='#2a2f34'/><rect x='18' y='18' width='104' height='224' fill='url(#g)'/><rect x='134' y='18' width='104' height='224' fill='url(#g)'/><rect x='104' y='120' width='8' height='54' fill='#e2e5e8'/><rect x='144' y='120' width='8' height='54' fill='#e2e5e8'/><rect x='34' y='66' width='44' height='30' fill='#e8463a'/><rect x='150' y='66' width='60' height='30' fill='#fff' fill-opacity='.8'/>"
		13:
			return "<rect width='256' height='256' fill='#d9d3c4'/><rect x='22' y='16' width='104' height='240' fill='#5b3a24'/><rect x='130' y='16' width='104' height='240' fill='#5b3a24'/><g fill='#472c1a'><rect x='36' y='34' width='76' height='76'/><rect x='36' y='128' width='76' height='106'/><rect x='144' y='128' width='76' height='106'/></g><rect x='144' y='34' width='76' height='76' fill='#8ea6b6'/><rect x='134' y='140' width='8' height='36' fill='#d8b45a'/><rect x='236' y='120' width='14' height='26' fill='#8b9296'/>"
		14:
			return _glass_bg("#f2f3f2") + "<rect x='14' y='150' width='228' height='92' fill='#d8dcdb'/><path d='M14 14h60v136H14z' fill='#efe9dc' fill-opacity='.7'/>" + shine + _bars("#f2f3f2", [71, 128, 185], [146])
		_: # афиша: горы, солнце и яблоко
			return "<rect width='256' height='256' fill='#f5efe2'/><rect x='12' y='12' width='232' height='232' fill='#7cc4e4'/><circle cx='192' cy='60' r='24' fill='#ffd35a'/><path d='M12 176 74 80l36 54 34-44 100 120v34H12z' fill='#4f6f93'/><path d='M74 80l18 27-14 8-10-6-12 10zM144 90l24 29-16 4-10-8-14 6z' fill='#fff'/><path d='M12 200q116-40 232 0v44H12z' fill='#5fa34a'/><path d='M128 150q-44-18-44 26 0 46 30 54 14-6 28 0 30-8 30-54 0-44-44-26z' fill='#d62f35'/><path d='M128 152q0-20 16-28' stroke='#5b3a24' stroke-width='6' fill='none'/><path d='M140 138q18-18 36-6-16 18-36 6z' fill='#3f8f3c'/>"

static func _bars(col: String, xs: Array, ys: Array) -> String:
	var s := "<rect x='7' y='7' width='242' height='242' fill='none' stroke='%s' stroke-width='14'/>" % col
	for x in xs:
		s += "<rect x='%d' y='8' width='10' height='240' fill='%s'/>" % [int(x) - 5, col]
	for y in ys:
		s += "<rect x='8' y='%d' width='240' height='9' fill='%s'/>" % [int(y) - 4, col]
	return s

# Ночью горит свет не во всех окнах, витрины светятся всегда
static func _cell_night(i: int) -> String:
	match i:
		0: return "<rect x='14' y='14' width='228' height='228' fill='#c98f43'/><rect x='123' y='14' width='10' height='228' fill='#000'/><rect x='14' y='78' width='228' height='9' fill='#000'/>"
		1: return "<path d='M98 14h60q6 120 60 228H38Q92 134 98 14z' fill='#e0a95a'/><rect x='14' y='14' width='228' height='228' fill='#a8582e' fill-opacity='.35'/>"
		4: return "<rect x='14' y='14' width='228' height='228' fill='#d9a052'/><rect x='83' y='14' width='10' height='228' fill='#000'/><rect x='163' y='14' width='10' height='228' fill='#000'/>"
		6: return "<rect x='14' y='14' width='228' height='180' fill='#8fb0c4'/><rect x='83' y='14' width='10' height='228' fill='#000'/><rect x='163' y='14' width='10' height='228' fill='#000'/>"
		7: return "<rect x='14' y='14' width='228' height='228' fill='#d39a4c'/><rect x='123' y='14' width='10' height='228' fill='#000'/><rect x='14' y='66' width='228' height='9' fill='#000'/>"
		8: return _cell_day(8).replace("#33404a", "#c8b890")
		9: return _cell_day(9).replace("#6a4c36", "#a87444")
		10, 11, 15: return _cell_day(i)
		12: return "<rect x='18' y='18' width='104' height='224' fill='#b79a62'/><rect x='134' y='18' width='104' height='224' fill='#b79a62'/>"
		14: return "<rect x='14' y='14' width='228' height='132' fill='#b98440'/>"
	return ""

# Стеклянный фасад башни: сетка 8×8 панелей с разным отражением; ночью часть панелей светится
static func tower_mat(tint: Color) -> StandardMaterial3D:
	var dark := GameSettings.is_dark_time()
	var key := "tower%s%s" % [tint.to_html(), dark]
	if _res.has(key):
		return _res[key]
	if not _res.has("tower_tex"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 44
		var a := "<svg xmlns='http://www.w3.org/2000/svg' width='512' height='512'><rect width='512' height='512' fill='#c8ced2'/>"
		var b := "<svg xmlns='http://www.w3.org/2000/svg' width='512' height='512'><rect width='512' height='512' fill='#000'/>"
		for y in range(8):
			for x in range(8):
				var g := rng.randf_range(0.62, 0.98)
				var c := Color(g * 0.94, g * 0.98, g)
				a += "<rect x='%d' y='%d' width='60' height='46' fill='#%s'/><rect x='%d' y='%d' width='60' height='12' fill='#%s'/>" % [x * 64 + 2, y * 64 + 2, c.to_html(false), x * 64 + 2, y * 64 + 50, c.darkened(0.45).to_html(false)]
				if rng.randf() < 0.3:
					a += "<path d='M%d %dl26-44h16l-26 44z' fill='#fff' fill-opacity='.28'/>" % [x * 64 + 6, y * 64 + 47]
				if rng.randf() < 0.42:
					b += "<rect x='%d' y='%d' width='58' height='44' fill='%s'/>" % [x * 64 + 3, y * 64 + 3, ["#c79a55", "#a9bccb", "#d6b478"][rng.randi() % 3]]
		_res["tower_tex"] = RoadSignFactory.svg_texture(a + "</svg>", 1.0)
		_res["tower_glow"] = RoadSignFactory.svg_texture(b + "</svg>", 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _res["tower_tex"]
	m.albedo_color = tint.lightened(0.12)
	m.metallic = 0.55
	m.roughness = 0.12
	if dark:
		m.emission_enabled = true
		m.emission_texture = _res["tower_glow"]
		m.emission = Color.BLACK # картинка прибавляется к чёрному (EMISSION_OP_ADD)
		m.emission_energy_multiplier = 1.0
	_res[key] = m
	return m

static func picture_mat(key: String, svg: String, emissive: bool = false) -> StandardMaterial3D:
	var k := "%s%s" % [key, emissive and GameSettings.is_dark_time()]
	if not _res.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = RoadSignFactory.svg_texture(svg, 1.0)
		m.roughness = 0.75
		if emissive and GameSettings.is_dark_time():
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission = Color.BLACK # картинка прибавляется к чёрному (EMISSION_OP_ADD)
			m.emission_energy_multiplier = 0.8
		_res[k] = m
	return _res[k]

# Мурал на торце девятиэтажки: горы, солнце с орнаментом, яблоневая ветка
const MURAL := "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='512'><rect width='256' height='512' fill='#2f86a8'/><circle cx='128' cy='150' r='62' fill='#f6c445'/><g stroke='#f6c445' stroke-width='9'><path d='M128 62V34M128 266v-28M40 150H12M244 150h-28M66 88 46 68M190 88l20-20M66 212l-20 20M190 212l20 20'/></g><path d='M0 330 70 214l40 60 46-78 100 150v166H0z' fill='#e9eef2'/><path d='M0 372 66 268l46 66 48-60 96 118v120H0z' fill='#6d86a6'/><path d='M0 420q128-60 256 0v92H0z' fill='#2f7a4a'/><g fill='#d4312f'><circle cx='58' cy='440' r='24'/><circle cx='128' cy='466' r='26'/><circle cx='200' cy='436' r='24'/></g><g fill='#7cc05a'><path d='M62 416q22-26 40-8-20 20-40 8zM132 440q22-26 40-8-20 20-40 8zM204 412q22-26 40-8-20 20-40 8z'/></g><g fill='none' stroke='#fff' stroke-width='7'><path d='M20 500q14-26 28 0t28 0 28 0 28 0 28 0 28 0 28 0 28 0'/></g></svg>"

# Купола собора: цветные ромбы, как на Вознесенском соборе
const DOME := "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'><rect width='256' height='256' fill='#f3e7b8'/><g><path d='M0 0 32 32 0 64zM64 0 96 32 64 64 32 32zM128 0l32 32-32 32-32-32zM192 0l32 32-32 32-32-32zM256 0v64l-32-32z' fill='#1f8a5b'/><path d='M32 32 64 64 32 96 0 64zM96 32l32 32-32 32-32-32zM160 32l32 32-32 32-32-32zM224 32l32 32-32 32-32-32z' fill='#d8b02c'/><path d='M0 64 32 96 0 128zM64 64l32 32-32 32-32-32zM128 64l32 32-32 32-32-32zM192 64l32 32-32 32-32-32zM256 64v64l-32-32z' fill='#c23b32'/><path d='M32 96l32 32-32 32-32-32zM96 96l32 32-32 32-32-32zM160 96l32 32-32 32-32-32zM224 96l32 32-32 32-32-32z' fill='#f7f4e6'/><path d='M0 128l32 32-32 32zM64 128l32 32-32 32-32-32zM128 128l32 32-32 32-32-32zM192 128l32 32-32 32-32-32zM256 128v64l-32-32z' fill='#2463a6'/><path d='M32 160l32 32-32 32-32-32zM96 160l32 32-32 32-32-32zM160 160l32 32-32 32-32-32zM224 160l32 32-32 32-32-32z' fill='#d8b02c'/><path d='M0 192l32 32-32 32zM64 192l32 32-32 32-32-32zM128 192l32 32-32 32-32-32zM192 192l32 32-32 32-32-32zM256 192v64l-32-32z' fill='#1f8a5b'/></g></svg>"

# Тело вращения по профилю (радиус, высота) с нормальными UV
static func lathe(profile: PackedVector2Array, segs: int, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := profile.size()
	for i in range(n):
		var prev := profile[maxi(i - 1, 0)]
		var next := profile[mini(i + 1, n - 1)]
		var d := (next - prev).normalized()
		for s in range(segs + 1):
			var a := TAU * float(s) / float(segs)
			st.set_normal(Vector3(cos(a) * d.y, -d.x, sin(a) * d.y).normalized())
			st.set_uv(Vector2(float(s) / segs * 3.0, 1.0 - float(i) / (n - 1) * 1.5))
			st.add_vertex(Vector3(cos(a) * profile[i].x, profile[i].y, sin(a) * profile[i].x))
	for i in range(n - 1):
		for s in range(segs):
			var a := i * (segs + 1) + s
			var b := a + segs + 1
			for idx in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(idx)
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	return mi
