class_name StreetDetailFactory
extends RefCounted
# v8.10: мелочи улицы — стрелы на полосах (1.18), буква «А» на автобусной полосе (1.23),
# канализационные люки, ливневые решётки, заплатки на асфальте, тактильная плитка у переходов.

# Стрелы разметки 1.18; рисуются остриём вверх = вперёд по ходу движения
const ARROW_STRAIGHT := "M46 250V84H30L56 20l26 64H66v166z"
const ARROW_RIGHT_ONLY := "M42 170V140q0-24 24-24h18V92l36 34-36 34v-24H70q-8 0-8 8v26z"
const ARROW_RIGHT_BRANCH := "M60 196V150q0-22 22-22h2v-20l36 32-36 32v-20q-6 0-6 8v36z"

# Половина улицы (движение к −Z): стрелы, буква «А», тактильная плитка
static func dress_direction(half: Node3D, road_w: float, length: float, bus_lane: bool, crosswalk: bool, turns: Array, at_junction: bool) -> void:
	var lane := road_w / 4.0
	var stop_z := -length * 0.5 + 4.5
	# Две стрелы на каждую полосу: перед стоп-линией и заранее. Направления те же, что проверяет инструктор
	if at_junction:
		for z in [stop_z + 7.5, stop_z + 24.0]:
			if not bus_lane:
				_decal(half, Vector3(lane * 1.5, 0.021, z), Vector2(1.9, 4.4), _arrow_mat(turns[0]))
			_decal(half, Vector3(lane * 0.5, 0.021, z), Vector2(1.9, 4.4), _arrow_mat(turns[1]))
	if bus_lane:
		for z in [stop_z + 10.0, 2.0, length * 0.5 - 9.0]:
			_decal(half, Vector3(lane * 1.5, 0.021, z), Vector2(1.7, 3.0), _letter_mat())
	if crosswalk:
		_tactile(half, road_w, -length * 0.5 + 2.0)

static func dress_street(root: Node3D, road_w: float, length: float, parking: bool) -> void:
	var lane := road_w / 4.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(root.name))
	for k in range(3):
		var x: float = [-1.5, -0.5, 0.5, 1.5][rng.randi() % 4] * lane + rng.randf_range(-0.6, 0.6)
		_disc(root, Vector3(x, 0.013, rng.randf_range(-length * 0.5 + 34.0, length * 0.5 - 6.0)), 0.36, _manhole_mat())
	# заплатки и трещины
	var patch_col := Color(0.105, 0.108, 0.115)
	if GameSettings.weather_mode == GameSettings.WeatherMode.CLEAR and not GameSettings.is_winter_season():
		for k in range(3):
			var c := Vector3(rng.randf_range(-1.7, 1.7) * lane, 0.006, rng.randf_range(-length * 0.5 + 12.0, length * 0.5 - 6.0))
			CityDetailFactory._thin(root, c, Vector3(rng.randf_range(0.9, 2.2), 0.008, rng.randf_range(1.2, 3.8)), AlmatyArchitectureFactory._mat(patch_col, 0.95))
	# ливневые решётки у бордюра
	for side in [-1.0, 1.0]:
		if parking and side > 0.0:
			continue
		for z in [-18.0, 14.0]:
			_decal(root, Vector3(side * (road_w * 0.5 - 0.58), 0.012, z), Vector2(0.42, 0.9), _grate_mat())

# Жёлтая тактильная плитка и мостик через арык там, где пешеход ступает на переход
static func _tactile(root: Node3D, road_w: float, z: float) -> void:
	var slab := VisualMaterials.concrete(Color(0.66, 0.66, 0.64))
	for side in [-1.0, 1.0]:
		CityDetailFactory._thin(root, Vector3(side * (road_w * 0.5 + 0.78), 0.115, z), Vector3(0.86, 0.05, 2.8), slab)
		_decal(root, Vector3(side * (road_w * 0.5 + 0.82), 0.146, z), Vector2(0.72, 2.7), _tactile_mat())

static func _decal(root: Node3D, pos: Vector3, size: Vector2, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = SharedMeshes.plane(size)
	mi.set_surface_override_material(0, m)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

static func _disc(root: Node3D, pos: Vector3, r: float, m: Material) -> void:
	_decal(root, pos, Vector2(r * 2.0, r * 2.0), m)

static var _res := {}

static func _tex_mat(key: String, svg: String, cut: bool, rough: float = 0.6, metal: float = 0.0) -> StandardMaterial3D:
	if _res.has(key):
		return _res[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = RoadSignFactory.svg_texture(svg, 1.0)
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
	_res[key] = m
	return m

# mask — разрешённые направления полосы (LanePath.TurnDirection)
static func _arrow_mat(mask: int) -> StandardMaterial3D:
	mask &= LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.LEFT | LanePath.TurnDirection.RIGHT
	var body := ""
	if mask & LanePath.TurnDirection.STRAIGHT:
		body = "<path d='%s'/>" % ARROW_STRAIGHT
	else:
		body = "<path d='M46 250V166h20v84z'/>"
	if mask & LanePath.TurnDirection.RIGHT:
		body += "<path d='%s' transform='translate(4 0)'/>" % (ARROW_RIGHT_BRANCH if mask & LanePath.TurnDirection.STRAIGHT else ARROW_RIGHT_ONLY)
	if mask & LanePath.TurnDirection.LEFT:
		body += "<path d='%s' transform='translate(108 0) scale(-1 1)'/>" % (ARROW_RIGHT_BRANCH if mask & LanePath.TurnDirection.STRAIGHT else ARROW_RIGHT_ONLY)
	# остриё ветки уходит до ±60 от оси, поэтому поле шире стрелы
	return _tex_mat("arrow%d" % mask, "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='260'><g fill='#f2f2ee' transform='translate(%d 0)'>%s</g></svg>" % [0 if mask & LanePath.TurnDirection.RIGHT else (16 if mask & LanePath.TurnDirection.LEFT else 8), body], true)

static func _letter_mat() -> StandardMaterial3D:
	return _tex_mat("letterA", "<svg xmlns='http://www.w3.org/2000/svg' width='120' height='210'><path d='M46 5h28l42 200H92l-9-48H37l-9 48H4zM41 134h38L60 38z' fill='#f2f2ee' fill-rule='evenodd'/></svg>", true)

static func _manhole_mat() -> StandardMaterial3D:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'><circle cx='64' cy='64' r='62' fill='#2a2b2d'/><circle cx='64' cy='64' r='54' fill='#4a4744'/><g stroke='#302f2e' stroke-width='5'>"
	for k in range(-4, 5):
		var h := sqrt(maxf(48.0 * 48.0 - pow(k * 11.0, 2), 0.0))
		s += "<path d='M%d %.0fV%.0fM%.0f %dH%.0f'/>" % [64 + k * 11, 64 - h, 64 + h, 64 - h, 64 + k * 11, 64 + h]
	return _tex_mat("manhole", s + "</g><circle cx='64' cy='64' r='14' fill='#5a5652'/></svg>", true, 0.55, 0.4)

static func _grate_mat() -> StandardMaterial3D:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='128'><rect width='64' height='128' fill='#55565a'/><g fill='#111'>"
	for k in range(9):
		s += "<rect x='8' y='%d' width='48' height='7'/>" % (8 + k * 13)
	return _tex_mat("grate", s + "</g></svg>", false, 0.5, 0.4)

static func _tactile_mat() -> StandardMaterial3D:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='64' height='256'><rect width='64' height='256' fill='#d9a920'/>"
	for y in range(16):
		for x in range(4):
			s += "<circle cx='%d' cy='%d' r='5' fill='#b98a12'/><circle cx='%d' cy='%d' r='4' fill='#f0c544'/>" % [8 + x * 16, 9 + y * 16, 8 + x * 16, 7 + y * 16]
	return _tex_mat("tactile", s + "<path d='M0 63.5h64M0 127.5h64M0 191.5h64' stroke='#9c7a18' stroke-width='2'/></svg>", false, 0.85)
