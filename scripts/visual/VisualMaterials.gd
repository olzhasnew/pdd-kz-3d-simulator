class_name VisualMaterials
extends RefCounted

# v8.1: общие процедурные материалы (асфальт, бетон, трава, краска авто).
# Текстуры генерируются шумом прямо в игре — без внешних файлов, работают на ПК и Android.
# Используется triplanar-маппинг в мировых координатах, поэтому соседние плитки дорог стыкуются без швов.

static var _cache: Dictionary = {}

static func _noise_tex(seed_val: int, freq: float, dark: Color, light: Color, as_normal: bool = false, octaves: int = 5) -> NoiseTexture2D:
	var key := "tex_%d_%f_%s_%s_%s" % [seed_val, freq, dark.to_html(), light.to_html(), as_normal]
	if _cache.has(key):
		return _cache[key]
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = n
	if as_normal:
		t.as_normal_map = true
		t.bump_strength = 6.0
	else:
		var g := Gradient.new()
		g.set_color(0, dark)
		g.set_color(1, light)
		t.color_ramp = g
	_cache[key] = t
	return t

static func _is_hq() -> bool:
	return GameSettings.graphics_quality != GameSettings.GraphicsQuality.LOW

static func asphalt() -> StandardMaterial3D:
	var key := "asphalt_%d" % int(GameSettings.weather_mode)
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	match GameSettings.weather_mode:
		GameSettings.WeatherMode.RAIN:
			m.albedo_texture = _noise_tex(11, 0.09, Color(0.06, 0.065, 0.075), Color(0.13, 0.135, 0.15))
			m.roughness = 0.12
			m.metallic_specular = 0.9
		GameSettings.WeatherMode.WINTER_ICE:
			m.albedo_texture = _noise_tex(12, 0.05, Color(0.50, 0.55, 0.62), Color(0.80, 0.84, 0.90))
			m.roughness = 0.35
		_:
			m.albedo_texture = _noise_tex(13, 0.11, Color(0.12, 0.125, 0.135), Color(0.25, 0.25, 0.26))
			m.roughness = 0.88
	if _is_hq():
		m.normal_enabled = true
		m.normal_texture = _noise_tex(14, 0.35, Color.BLACK, Color.WHITE, true, 3)
		m.normal_scale = 0.35
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.18, 0.18, 0.18)
	_cache[key] = m
	return m

static func concrete(base: Color = Color(0.62, 0.62, 0.60)) -> StandardMaterial3D:
	var key := "concrete_%s" % base.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _noise_tex(21, 0.08, base.darkened(0.18), base.lightened(0.08))
	m.roughness = 0.92
	if _is_hq():
		m.normal_enabled = true
		m.normal_texture = _noise_tex(22, 0.25, Color.BLACK, Color.WHITE, true, 3)
		m.normal_scale = 0.25
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.25, 0.25, 0.25)
	_cache[key] = m
	return m

static func grass(base: Color) -> StandardMaterial3D:
	var key := "grass_%s" % base.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _noise_tex(31, 0.06, base.darkened(0.30), base.lightened(0.15), false, 6)
	m.roughness = 0.95
	if _is_hq():
		m.normal_enabled = true
		m.normal_texture = _noise_tex(32, 0.5, Color.BLACK, Color.WHITE, true, 2)
		m.normal_scale = 0.5
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.12, 0.12, 0.12)
	_cache[key] = m
	return m

# Лёгкая «фактура» для стен зданий: тот же цвет, но с шумом, чтобы не выглядело как пластик
static func wall(base: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	# v8.7: одна серая шумовая текстура на все стены, цвет — через albedo_color.
	# Так стены разных цветов сливаются в одну поверхность (StaticMeshMerger красит вершины).
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(minf(base.r * 1.06, 1.0), minf(base.g * 1.06, 1.0), minf(base.b * 1.06, 1.0), base.a)
	m.albedo_texture = _noise_tex(41, 0.05, Color(0.83, 0.83, 0.83), Color(1, 1, 1), false, 4)
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.2, 0.2, 0.2)
	return m

static func road_paint(color: Color) -> StandardMaterial3D:
	var key := "paint_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	# Немного «стёртая» разметка — шум по альфа-каналу не используем (дорого на мобильных), только цвет
	m.albedo_texture = _noise_tex(51, 0.2, Color(0.82, 0.82, 0.82), Color.WHITE, false, 3)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	_cache[key] = m
	return m

static func car_paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.55
	m.roughness = 0.18
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.clearcoat_roughness = 0.05
	return m
