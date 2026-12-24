class_name VehicleModelFactory
extends RefCounted

static func apply_car_model(car: PlayerCarController, model: GameSettings.CarModel) -> void:
	for node_name in ["ChassisMesh", "CabinMesh", "RoofSchoolSign"]:
		var old := car.get_node_or_null(node_name)
		if old:
			old.queue_free()

	var visual_root := Node3D.new()
	visual_root.name = "CarVisualModel"
	car.add_child(visual_root)

	if model == GameSettings.CarModel.MODERN_EV and EvCarModel.apply(car, visual_root):
		car.mass = 1350.0
		return

	var glb_name := "cobalt.glb"
	if model == GameSettings.CarModel.HYUNDAI_ACCENT:
		glb_name = "accent.glb"
	elif model == GameSettings.CarModel.TOYOTA_CAMRY:
		glb_name = "camry.glb"

	var glb_path := "res://assets/models/cars/" + glb_name
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed:
			visual_root.add_child(packed.instantiate())
			return

	var body_color := Color(0.95, 0.96, 0.98)
	var stripe_color := Color(0.08, 0.42, 0.88)
	var length := 4.48
	var width := 1.78
	var has_school_livery := true

	if model == GameSettings.CarModel.HYUNDAI_ACCENT:
		body_color = Color(0.74, 0.77, 0.81)
		stripe_color = Color(0.95, 0.55, 0.05)
		length = 4.40
		width = 1.74
		car.mass = 1220.0
	elif model == GameSettings.CarModel.TOYOTA_CAMRY:
		body_color = Color(0.11, 0.12, 0.15)
		length = 4.88
		width = 1.84
		has_school_livery = false
		car.mass = 1580.0
	else:
		car.mass = 1280.0

	build_sedan_body(visual_root, body_color, length, width, has_school_livery, stripe_color)
	_upgrade_wheels(car)

# v8.1: Процедурный седан — силуэт из профиля (капот, лобовое, крыша, багажник),
# арки колёс, глянцевая краска с лаком, стёкла, фары, решётка, зеркала, номера.
static func build_sedan_body(root: Node3D, body_color: Color, length: float, width: float, school_livery: bool, stripe_color: Color, is_player: bool = true, shape: String = "sedan", detail: int = 2) -> void:
	var cabin_group := "exterior_cabin_mesh" if is_player else "traffic_cabin_mesh"
	var paint := VisualMaterials.car_paint(body_color)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.03, 0.05, 0.07, 0.93)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.9
	glass.roughness = 0.04
	if not is_player:
		glass.albedo_color = Color(0.05, 0.075, 0.10)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		glass.metallic = 0.7
		glass.roughness = 0.08
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.05, 0.05, 0.06)
	trim.roughness = 0.55
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.85, 0.87, 0.9)
	chrome.metallic = 1.0
	chrome.roughness = 0.15

	var sx := length / 4.48 # масштаб по длине для разных моделей
	var hw := width * 0.5
	var arch_r := 0.47
	var wz := 1.35 * sx
	var wy := 0.2

	# --- Нижний кузов: плавный силуэт (сглаживание Чайкина), скруглённые кромки, арки колёс ---
	# v8.10: кроме седана есть хэтчбек и кроссовер — тот же способ построения, другой силуэт
	var hatch := shape != "sedan"
	var tail_y := 0.92 if hatch else 0.80
	var tail_z := -2.19 if hatch else -2.235
	var smooth := 2 if detail > 0 else 1
	var segs := 4 if detail > 1 else (3 if detail == 1 else 1)
	var upper := PackedVector2Array([
		Vector2(2.18 * sx, 0.06), Vector2(2.27 * sx, 0.22), Vector2(2.30 * sx, 0.44),
		Vector2(2.26 * sx, 0.62), Vector2(2.10 * sx, 0.76), Vector2(1.70 * sx, 0.85),
		Vector2(1.30 * sx, 0.92), Vector2(1.02 * sx, 0.97)])
	if hatch:
		upper.append_array(PackedVector2Array([
			Vector2(-1.90 * sx, 1.02), Vector2(-2.12 * sx, 1.02), Vector2(-2.22 * sx, 0.88),
			Vector2(-2.27 * sx, 0.55), Vector2(-2.24 * sx, 0.26), Vector2(-2.18 * sx, 0.08)]))
	else:
		upper.append_array(PackedVector2Array([
			Vector2(-1.58 * sx, 1.00), Vector2(-2.00 * sx, 1.02), Vector2(-2.18 * sx, 1.00),
			Vector2(-2.27 * sx, 0.86), Vector2(-2.29 * sx, 0.55), Vector2(-2.25 * sx, 0.26), Vector2(-2.18 * sx, 0.08)]))
	var lower := _chaikin(upper, smooth)
	_append_arch(lower, -wz, wy, arch_r, 0.07)
	_append_arch(lower, wz, wy, arch_r, 0.07)
	var body_w := func(y: float, z: float) -> float:
		var w: float = hw
		if y < 0.30: w -= (0.30 - y) * 0.22
		if y > 0.80: w -= (y - 0.80) * 0.30
		var e := absf(z) - 1.75 * sx
		if e > 0.0: w *= lerpf(1.0, 0.86, pow(clampf(e / (0.55 * sx), 0.0, 1.0), 1.6))
		return w
	# Внутренняя поверхность арок — тёмный подкрылок
	var in_arch := func(m: Vector2) -> bool:
		return m.distance_to(Vector2(wz, wy)) < arch_r + 0.015 or m.distance_to(Vector2(-wz, wy)) < arch_r + 0.015
	var body_mesh := _extrude_profile(lower, body_w, 0.09, segs, in_arch)
	body_mesh.surface_set_material(0, paint)
	if body_mesh.get_surface_count() > 1:
		body_mesh.surface_set_material(1, trim)
	var body_node := MeshInstance3D.new()
	body_node.name = "BodyLower"
	body_node.mesh = body_mesh
	root.add_child(body_node)

	# --- Кабина в цвет кузова (стойки и крыша) + стёкла поверх ---
	var gh_raw := PackedVector2Array([
		Vector2(1.04 * sx, 0.975), Vector2(0.62 * sx, 1.24), Vector2(0.28 * sx, 1.45),
		Vector2(-0.20 * sx, 1.505), Vector2(-0.72 * sx, 1.48), Vector2(-1.12 * sx, 1.31),
		Vector2(-1.60 * sx, 0.995)
	])
	if hatch:
		gh_raw = PackedVector2Array([
			Vector2(1.04 * sx, 0.975), Vector2(0.62 * sx, 1.24), Vector2(0.28 * sx, 1.45),
			Vector2(-0.30 * sx, 1.51), Vector2(-1.30 * sx, 1.49), Vector2(-1.82 * sx, 1.40),
			Vector2(-2.12 * sx, 1.00)])
	var gh := _chaikin(gh_raw, smooth)
	var gh_w := func(y: float, _z: float) -> float:
		return lerpf(hw - 0.07, hw - 0.25, clampf((y - 0.97) / 0.54, 0.0, 1.0))
	var cabin := _add_mesh(root, "CabinShell", _extrude_profile(gh, gh_w, 0.07, segs), paint)
	cabin.add_to_group(cabin_group)

	# Лобовое и заднее стекло — полосы по обводу кабины (там, где нормаль смотрит вперёд/назад)
	var ws := _band_glass(gh, gh_w, func(n: Vector2) -> bool: return n.x > 0.45, 0.11, 0.006)
	var rw := _band_glass(gh, gh_w, func(n: Vector2) -> bool: return n.x < -0.45, 0.11, 0.006)
	for g in [ws, rw]:
		if g:
			var gn := _add_mesh(root, "Glass", g, glass)
			gn.add_to_group(cabin_group)

	# Боковые окна: контур кабины, уменьшенный на 6 см, выше линии окон; B-стойка — чёрная вставка
	var dlo_all := Geometry2D.offset_polygon(gh, -0.065)
	if not dlo_all.is_empty():
		var band := PackedVector2Array([Vector2(-5, 1.04), Vector2(5, 1.04), Vector2(5, 3), Vector2(-5, 3)])
		var b_gap := PackedVector2Array([Vector2(-0.30 * sx, 0.0), Vector2(-0.44 * sx, 0.0), Vector2(-0.44 * sx, 3.0), Vector2(-0.30 * sx, 3.0)])
		for part in Geometry2D.intersect_polygons(dlo_all[0], band):
			for win in Geometry2D.clip_polygons(part, b_gap):
				if Geometry2D.is_polygon_clockwise(win):
					continue
				var wm := _side_panels(win, func(y: float, z: float) -> float: return float(gh_w.call(y, z)) + 0.004)
				var wn := _add_mesh(root, "SideGlass", wm, glass)
				wn.add_to_group(cabin_group)
		for side in [-1.0, 1.0]:
			var bp := _box_node(root, Vector3(side * (float(gh_w.call(1.20, 0.0)) + 0.004), 1.20, -0.37 * sx), Vector3(0.012, 0.28, 0.14 * sx), trim)
			bp.rotation_degrees.z = side * 18.0
			bp.add_to_group(cabin_group)

	# Молдинг линии окон (хром)
	for side in [-1.0, 1.0]:
		var mold := _box_node(root, Vector3(side * (float(gh_w.call(1.03, 0.0)) + 0.012), 1.03, (-0.50 if hatch else -0.28) * sx), Vector3(0.012, 0.018, (2.7 if hatch else 2.3) * sx), chrome)
		mold.add_to_group(cabin_group)

	# --- Фары, решётка, бамперы ---
	var head := StandardMaterial3D.new()
	head.albedo_color = Color(0.92, 0.96, 1.0)
	head.metallic = 0.6
	head.roughness = 0.08
	head.emission_enabled = true
	head.emission = Color(0.85, 0.92, 1.0)
	head.emission_energy_multiplier = 0.6
	var tail := StandardMaterial3D.new()
	tail.albedo_color = Color(0.7, 0.04, 0.04)
	tail.roughness = 0.15
	tail.emission_enabled = true
	tail.emission = Color(0.9, 0.05, 0.05)
	tail.emission_energy_multiplier = 0.9
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color(1.0, 0.55, 0.05)
	amber.roughness = 0.2

	for side in [-1.0, 1.0]:
		var hl := _box_node(root, Vector3(side * hw * 0.64, 0.64, 2.205 * sx), Vector3(0.42, 0.13, 0.10), head)
		hl.rotation_degrees = Vector3(-10.0, side * 14.0, 0.0)
		_box_node(root, Vector3(side * hw * 0.92, 0.60, 2.10 * sx), Vector3(0.06, 0.07, 0.14), amber)
		var tl := _box_node(root, Vector3(side * hw * (0.74 if hatch else 0.68), tail_y, tail_z * sx), Vector3(0.24 if hatch else 0.40, 0.22 if hatch else 0.14, 0.08), tail)
		tl.rotation_degrees.y = -side * 10.0
		# Боковые зеркала
		var arm := _box_node(root, Vector3(side * (hw - 0.02), 1.02, 0.90 * sx), Vector3(0.12, 0.05, 0.08), trim)
		arm.rotation_degrees.y = side * 8.0
		var mirror := _box_node(root, Vector3(side * (hw + 0.07), 1.06, 0.88 * sx), Vector3(0.16, 0.12, 0.09), paint)
		mirror.rotation_degrees.y = side * 8.0
		# Ручки дверей и линии дверей
		_box_node(root, Vector3(side * (hw + 0.002), 0.80, 0.30 * sx), Vector3(0.02, 0.03, 0.15), chrome)
		_box_node(root, Vector3(side * (hw + 0.002), 0.80, -0.72 * sx), Vector3(0.02, 0.03, 0.15), chrome)
		_box_node(root, Vector3(side * (hw - 0.004), 0.55, 0.98 * sx), Vector3(0.012, 0.62, 0.008), trim)
		_box_node(root, Vector3(side * (hw - 0.004), 0.55, -0.37 * sx), Vector3(0.012, 0.62, 0.008), trim)
		_box_node(root, Vector3(side * (hw - 0.004), 0.62, -1.42 * sx), Vector3(0.012, 0.42, 0.008), trim)
		# Порог (чёрный молдинг)
		_box_node(root, Vector3(side * (hw - 0.02), 0.12, 0.0), Vector3(0.06, 0.08, 1.72 * sx), trim)

	_box_node(root, Vector3(0, 0.58, 2.245 * sx), Vector3(width * 0.42, 0.14, 0.06), trim) # решётка
	_box_node(root, Vector3(0, 0.62, 2.27 * sx), Vector3(width * 0.40, 0.02, 0.02), chrome)
	_box_node(root, Vector3(0, 0.22, 2.255 * sx), Vector3(width * 0.78, 0.12, 0.08), trim) # нижняя губа
	_box_node(root, Vector3(0, 0.26, -2.245 * sx), Vector3(width * 0.82, 0.14, 0.08), trim) # диффузор

	# Номерные знаки РК: белая пластина, слева флаг, номер серии Алматы (02)
	add_plate(root, Vector3(0, 0.40, 2.30 * sx), 0.0, detail > 0)
	add_plate(root, Vector3(0, 0.55, -2.295 * sx), 180.0, detail > 0)

	if detail > 0:
		var black := StandardMaterial3D.new()
		black.albedo_color = Color(0.02, 0.02, 0.025)
		black.roughness = 0.3
		for side in [-1.0, 1.0]:
			# линза фары, дневной ходовой огонь, противотуманка
			var ln := _box_node(root, Vector3(side * hw * 0.56, 0.635, 2.262 * sx), Vector3(0.10, 0.085, 0.02), black)
			ln.rotation_degrees = Vector3(-10.0, side * 14.0, 0.0)
			_box_node(root, Vector3(side * hw * 0.70, 0.345, 2.262 * sx), Vector3(0.24, 0.11, 0.04), black)
			_box_node(root, Vector3(side * hw * 0.70, 0.35, 2.285 * sx), Vector3(0.09, 0.06, 0.02), head)
			# отражатели заднего бампера и выхлоп
			_box_node(root, Vector3(side * hw * 0.72, 0.36, -2.265 * sx), Vector3(0.20, 0.035, 0.03), tail)
			# дворники
			var wp := _box_node(root, Vector3(side * 0.30 - 0.12, 1.035, 0.97 * sx), Vector3(0.52, 0.012, 0.018), trim)
			wp.rotation_degrees = Vector3(0.0, 6.0, 4.0)
			wp.add_to_group(cabin_group)
		_box_node(root, Vector3(hw * 0.5, 0.17, -2.25 * sx), Vector3(0.14, 0.05, 0.08), chrome)
		# полоса между задними фонарями, значок марки, ламели решётки
		_box_node(root, Vector3(0, tail_y, (tail_z - 0.035) * sx), Vector3(width * 0.40, 0.03, 0.03), chrome)
		for k in range(3):
			_box_node(root, Vector3(0, 0.535 + 0.035 * k, 2.279 * sx), Vector3(width * 0.38, 0.008, 0.01), chrome)
		var badge := _box_node(root, Vector3(0, 0.665, 2.27 * sx), Vector3(0.10, 0.06, 0.03), chrome)
		badge.rotation_degrees.x = -20.0
		# «плавник» антенны
		var fin := _box_node(root, Vector3(0, 1.525, (-1.35 if hatch else -0.85) * sx), Vector3(0.03, 0.06, 0.14), black)
		fin.rotation_degrees.x = 14.0
		fin.add_to_group(cabin_group)
	if shape == "suv":
		# рейлинги и чёрный пластик по низу
		for side in [-1.0, 1.0]:
			var rail := _box_node(root, Vector3(side * (hw - 0.27), 1.53, -0.65 * sx), Vector3(0.035, 0.035, 1.75 * sx), trim)
			rail.add_to_group(cabin_group)
			_box_node(root, Vector3(side * (hw - 0.005), 0.20, 0.0), Vector3(0.04, 0.18, 1.70 * sx), trim)
	if hatch:
		var sp := _box_node(root, Vector3(0, 1.465, -1.80 * sx), Vector3(width * 0.66, 0.03, 0.20), paint)
		sp.rotation_degrees.x = -10.0

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = stripe_color
	stripe_mat.roughness = 0.35
	if school_livery:
		for side in [-1.0, 1.0]:
			_box_node(root, Vector3(side * (hw - 0.004), 0.74, -0.1 * sx), Vector3(0.012, 0.09, 3.3 * sx), stripe_mat)
	if school_livery and is_player:
		# Опознавательный знак «Учебное транспортное средство» на крыше
		var sign_white := StandardMaterial3D.new()
		sign_white.albedo_color = Color(0.97, 0.97, 0.97)
		var sign_base := _box_node(root, Vector3(0, 1.62, -0.30 * sx), Vector3(0.56, 0.18, 0.24), sign_white)
		sign_base.add_to_group(cabin_group)
		var sign_band := _box_node(root, Vector3(0, 1.62, -0.30 * sx), Vector3(0.58, 0.06, 0.26), stripe_mat)
		sign_band.add_to_group(cabin_group)

# Номер РК. Лицо пластины — в локальную +Z (yaw 0) или −Z (yaw 180)
static func add_plate(root: Node3D, pos: Vector3, yaw_deg: float, with_text: bool = true) -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.96, 0.97, 0.98)
	white.roughness = 0.4
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	_box_node(root, pos, Vector3(0.52, 0.12, 0.02), white)
	if not with_text:
		return
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color(0.0, 0.62, 0.74)
	var fl := _box_node(root, pos + b * Vector3(-0.222, 0.015, 0.0), Vector3(0.05, 0.045, 0.024), sky)
	fl.basis = b
	var ink := StandardMaterial3D.new()
	ink.albedo_color = Color(0.03, 0.03, 0.04)
	var letters := "ABCDEKMOPT"
	var txt := "%03d " % (1 + randi() % 998)
	for _k in range(3):
		txt += letters[randi() % letters.length()]
	var t := add_text(root, txt + " 02", pos + b * Vector3(0.03, 0.0, 0.0115), yaw_deg, 0.072, ink)
	t.scale.x = minf(1.0, 0.42 / t.mesh.get_aabb().size.x) # широкие буквы не вылезают за край номера

# Плоский текст настоящей геометрией: сливается с кузовом, отдельного вызова отрисовки не требует
static func add_text(root: Node3D, text: String, pos: Vector3, yaw_deg: float, height: float, mat: Material, depth: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = text_mesh(text, height, depth)
	mi.set_surface_override_material(0, mat)
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi

static var _text_cache := {}
const TEXT_PX := 32

# Плоская или объёмная надпись одной сеткой, по центру точки привязки.
# Букву «М» встроенный шрифт Godot не может превратить в сетку (контур пересекает сам себя, буква пропадает),
# поэтому она собирается из четырёх брусков.
static func text_mesh(text: String, height: float, depth: float) -> ArrayMesh:
	var key := "%s|%.3f|%.3f" % [text, height, depth]
	if _text_cache.has(key):
		return _text_cache[key]
	var px := height / 23.0
	var font := ThemeDB.fallback_font
	var total := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_PX).x
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := text.replace("М", "\u0001М\u0001").split("\u0001", false)
	var done := ""
	for part in parts:
		var x := (font.get_string_size(done, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_PX).x - total * 0.5) * px
		if part == "М":
			st.append_from(_letter_m(font.get_string_size("М", HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_PX).x, depth / px), 0, Transform3D(Basis.from_scale(Vector3(px, px, px)), Vector3(x, 0, 0)))
		elif part.strip_edges() != "":
			var tm := TextMesh.new()
			tm.text = part
			tm.font_size = TEXT_PX
			tm.pixel_size = px
			tm.depth = depth
			tm.curve_step = 4.0
			tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			st.append_from(tm, 0, Transform3D(Basis(), Vector3(x, 0, 0)))
		done += part
	var out := st.commit()
	_text_cache[key] = out
	return out

# «М» в пикселях шрифта: две стойки и две диагонали
static func _letter_m(adv: float, depth: float) -> ArrayMesh:
	var ref := TextMesh.new() # по соседней букве узнаём высоту прописных и базовую линию
	ref.text = "Н"
	ref.font_size = TEXT_PX
	ref.pixel_size = 1.0
	ref.depth = 0.0
	var box := ref.get_aabb()
	var y0 := box.position.y
	var y1 := box.end.y
	var l := adv * 0.11
	var r := adv * 0.89
	var w := 3.0
	var mid := adv * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [
		[Vector2(l, y0), Vector2(l, y1), Vector2(l + w, y1), Vector2(l + w, y0)],
		[Vector2(r - w, y0), Vector2(r - w, y1), Vector2(r, y1), Vector2(r, y0)],
		[Vector2(l + w * 0.6, y1), Vector2(l + w * 1.75, y1), Vector2(mid + w * 0.5, y0), Vector2(mid - w * 0.5, y0)],
		[Vector2(r - w * 1.75, y1), Vector2(r - w * 0.6, y1), Vector2(mid + w * 0.5, y0), Vector2(mid - w * 0.5, y0)]]:
		var f: Array[Vector3] = []
		for p in q:
			f.append(Vector3(p.x, p.y, depth * 0.5))
		_quad_facing(st, f[0], f[1], f[2], f[3], Vector3.BACK)
		if depth > 0.0:
			var back := Vector3(0, 0, -depth)
			_quad_facing(st, f[0] + back, f[1] + back, f[2] + back, f[3] + back, Vector3.FORWARD)
			var c := (f[0] + f[1] + f[2] + f[3]) * 0.25
			for i in range(4):
				var a := f[i]
				var b := f[(i + 1) % 4]
				var n := (b - a).cross(back).normalized()
				if n.dot((a + b) * 0.5 - c) < 0.0:
					n = -n
				_quad_facing(st, a, b, b + back, a + back, n)
	st.index()
	return st.commit()

# Четырёхугольник лицом к нормали n (в Godot лицевая сторона — по часовой стрелке)
static func _quad_facing(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var v := [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(n) > 0.0:
		v = [a, c, b, a, d, c]
	for p in v:
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p)

# Переносит material_override в саму сетку: тогда кузов трафика сливается в одну сетку
static func bake_overrides(root: Node3D) -> void:
	for c in root.get_children():
		var mi := c as MeshInstance3D
		if mi and mi.material_override and mi.mesh is ArrayMesh:
			for i in range(mi.mesh.get_surface_count()):
				mi.mesh.surface_set_material(i, mi.material_override)
			mi.material_override = null

# --- Колесо трафика: шина с бортиком, диск со спицами (общая сетка на радиус) ---
static var _wheel_cache := {}

static func wheel_mesh(r: float, w: float, steel: bool = false, lite: bool = false) -> ArrayMesh:
	var key := "%.2f_%.2f_%s_%s" % [r, w, steel, lite]
	if _wheel_cache.has(key):
		return _wheel_cache[key]
	var holder := Node3D.new()
	var tire := StandardMaterial3D.new()
	tire.albedo_color = Color(0.055, 0.055, 0.06)
	tire.roughness = 0.9
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.13, 0.135, 0.15)
	dark.roughness = 0.9
	var rim := StandardMaterial3D.new()
	rim.albedo_color = Color(0.74, 0.76, 0.79) if not steel else Color(0.58, 0.60, 0.62)
	rim.metallic = 0.45
	rim.roughness = 0.35
	var add_cyl := func(rt: float, rb: float, h: float, x: float, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rt
		cm.bottom_radius = rb
		cm.height = h
		cm.radial_segments = 12 if lite else 18
		cm.cap_top = not lite or h < 0.05
		cm.cap_bottom = cm.cap_top
		cm.rings = 1
		cm.material = m
		mi.mesh = cm
		mi.position.x = x
		mi.rotation_degrees.z = -90.0
		holder.add_child(mi)
	add_cyl.call(r, r, w * 0.72, 0.0, tire)
	if not lite:
		add_cyl.call(r * 0.90, r, w * 0.14, w * 0.43, tire)
		add_cyl.call(r, r * 0.90, w * 0.14, -w * 0.43, tire)
	else:
		for side in [-1.0, 1.0]:
			add_cyl.call(r, r, 0.01, side * w * 0.36, tire)
	for side in [1.0] if lite else [-1.0, 1.0]:
		add_cyl.call(r * 0.68, r * 0.68, 0.012, side * w * 0.50, rim)
		add_cyl.call(r * 0.60, r * 0.60, 0.012, side * w * 0.505, dark)
		add_cyl.call(r * 0.16, r * 0.16, 0.02, side * w * 0.53, rim)
		var n := 8 if steel else 5
		for k in range(n):
			var a := TAU * float(k) / float(n)
			var sp := _box_node(holder, Vector3(side * w * 0.52, sin(a) * r * 0.36, cos(a) * r * 0.36), Vector3(0.016, r * 0.56, r * 0.17), rim)
			sp.rotation.x = PI * 0.5 - a
	StaticMeshMerger.merge_direct(holder)
	var out := (holder.get_child(0) as MeshInstance3D).mesh as ArrayMesh
	holder.free()
	_wheel_cache[key] = out
	return out

static func add_wheel(root: Node3D, pos: Vector3, r: float, w: float, steel: bool = false, lite: bool = false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = wheel_mesh(r, w, steel, lite)
	mi.position = pos
	if lite and pos.x < 0.0:
		mi.rotation.y = PI # у лёгкого колеса диск только снаружи
	root.add_child(mi)

# --- Стоящая машина: лёгкий кузов, одна сетка на тип, меняется только цвет краски ---
static var _parked_cache := {}
const PAINT_KEY := Color(1.0, 0.0, 1.0)

static func parked_body(shape: String, col: Color) -> MeshInstance3D:
	if not _parked_cache.has(shape):
		var holder := Node3D.new()
		var body := Node3D.new()
		body.rotation_degrees.y = 180.0
		holder.add_child(body)
		var is_suv := shape == "suv"
		var l := 4.6 if is_suv else (4.0 if shape == "hatch" else 4.45)
		build_sedan_body(body, PAINT_KEY, l, 1.80, false, Color.WHITE, false, shape, 0)
		bake_overrides(body)
		var k := 1.14 if is_suv else 1.0
		for c in body.get_children():
			body.remove_child(c)
			(c as Node3D).transform = Transform3D(Basis.from_scale(Vector3(1, k, 1)), Vector3(0, 0.15, 0)) * (Transform3D(Basis(Vector3.UP, PI)) * (c as Node3D).transform)
			for g in c.get_groups():
				c.remove_from_group(g)
			holder.add_child(c)
		body.free()
		var r := 0.38 if is_suv else 0.335
		for sx in [-0.80, 0.80]:
			for sz in [-1.35 * l / 4.48, 1.35 * l / 4.48]:
				add_wheel(holder, Vector3(sx, r, sz), r, 0.21, false, not VisualMaterials._is_hq())
		# краску оставляем отдельной поверхностью, остальное сливается
		var paint_nodes: Array[MeshInstance3D] = []
		for c in holder.get_children():
			var mi := c as MeshInstance3D
			var m := mi.get_active_material(0) as StandardMaterial3D
			if m and m.albedo_color.is_equal_approx(PAINT_KEY):
				paint_nodes.append(mi)
		var paint := StaticMeshMerger.Batch.new()
		for mi in paint_nodes:
			paint.append(StaticMeshMerger._arrays(mi.mesh, 0), Color.WHITE, false, mi.transform)
			if mi.mesh.get_surface_count() > 1:
				var liner := MeshInstance3D.new()
				var lm := ArrayMesh.new()
				lm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(1))
				lm.surface_set_material(0, mi.mesh.surface_get_material(1))
				liner.mesh = lm
				liner.transform = mi.transform
				holder.add_child(liner)
			holder.remove_child(mi)
		StaticMeshMerger.merge_direct(holder)
		var out := ArrayMesh.new()
		paint.commit(out)
		var rest := (holder.get_child(0) as MeshInstance3D).mesh
		for i in range(rest.get_surface_count()):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rest.surface_get_arrays(i))
			out.surface_set_material(out.get_surface_count() - 1, rest.surface_get_material(i))
		for mi in paint_nodes:
			mi.free()
		holder.free()
		_parked_cache[shape] = out
	var res := MeshInstance3D.new()
	res.mesh = _parked_cache[shape]
	res.set_surface_override_material(0, VisualMaterials.car_paint(col))
	return res

# Сглаживание ломаной (Чайкин), концы сохраняются
static func _chaikin(pts: PackedVector2Array, iters: int) -> PackedVector2Array:
	var cur := pts
	for _i in range(iters):
		var nxt := PackedVector2Array()
		nxt.append(cur[0])
		for k in range(cur.size() - 1):
			var a := cur[k]
			var b := cur[k + 1]
			nxt.append(a.lerp(b, 0.25))
			nxt.append(a.lerp(b, 0.75))
		nxt.append(cur[cur.size() - 1])
		cur = nxt
	return cur

static func _ccw(profile: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.is_polygon_clockwise(profile):
		return profile
	var r := PackedVector2Array()
	for i in range(profile.size() - 1, -1, -1):
		r.append(profile[i])
	return r

# Наружные нормали вершин CCW-полигона в плоскости (z, y)
static func _vertex_normals(pts: PackedVector2Array) -> PackedVector2Array:
	var n := pts.size()
	var out := PackedVector2Array()
	for i in range(n):
		var a := pts[(i - 1 + n) % n]
		var b := pts[i]
		var c := pts[(i + 1) % n]
		var e1 := (b - a).normalized()
		var e2 := (c - b).normalized()
		var o := Vector2(e1.y, -e1.x) + Vector2(e2.y, -e2.x)
		if o.length() < 0.001:
			o = Vector2(e1.y, -e1.x)
		out.append(o.normalized())
	return out

# Полосы стекла по обводу (лобовое/заднее): только сегменты, где filter(нормаль) == true
static func _band_glass(profile: PackedVector2Array, half_width: Callable, filter: Callable, inset_x: float, outset: float) -> ArrayMesh:
	var pts := _ccw(profile)
	var nrm := _vertex_normals(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	var n := pts.size()
	for i in range(n):
		var j := (i + 1) % n
		if not (filter.call(nrm[i]) and filter.call(nrm[j])):
			continue
		var p0 := pts[i] + nrm[i] * outset
		var p1 := pts[j] + nrm[j] * outset
		var w0 := float(half_width.call(pts[i].y, pts[i].x)) - inset_x
		var w1 := float(half_width.call(pts[j].y, pts[j].x)) - inset_x
		var n0 := Vector3(0, nrm[i].y, nrm[i].x)
		var n1 := Vector3(0, nrm[j].y, nrm[j].x)
		_tri(st, Vector3(-w0, p0.y, p0.x), Vector3(w0, p0.y, p0.x), Vector3(w1, p1.y, p1.x), n0, n0, n1)
		_tri(st, Vector3(-w0, p0.y, p0.x), Vector3(w1, p1.y, p1.x), Vector3(-w1, p1.y, p1.x), n0, n1, n1)
		count += 1
	if count == 0:
		return null
	return st.commit()

# Плоские боковые панели (окна) по контуру с обеих сторон
static func _side_panels(poly: PackedVector2Array, half_width: Callable) -> ArrayMesh:
	var pts := _ccw(poly)
	var tris := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var nv := Vector3(side, 0, 0)
		for t in range(0, tris.size(), 3):
			var v := []
			for k in range(3):
				var p := pts[tris[t + k]]
				v.append(Vector3(side * float(half_width.call(p.y, p.x)), p.y, p.x))
			_tri(st, v[0], v[1], v[2], nv, nv, nv)
	return st.commit()

# Дуга арки колеса (над центром колеса), точки идут от заднего края к переднему
static func _append_arch(poly: PackedVector2Array, cz: float, cy: float, r: float, base_y: float) -> void:
	var start_ang := PI - asin(clampf((base_y - cy) / r, -1.0, 1.0))
	var end_ang := asin(clampf((base_y - cy) / r, -1.0, 1.0))
	# идём «по часовой» сверху: от заднего края (z = cz - r) через верх к переднему (z = cz + r)
	var steps := 10
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var ang := lerpf(start_ang, end_ang, t)
		poly.append(Vector2(cz + cos(ang) * r, cy + sin(ang) * r))

# Выдавливание профиля (z, y) по ширине x с переменной полушириной и скруглёнными кромками (bevel).
static func _extrude_profile(profile: PackedVector2Array, half_width: Callable, bevel: float = 0.0, segs: int = 3, dark_filter: Callable = Callable()) -> ArrayMesh:
	var pts := _ccw(profile)
	var nrm := _vertex_normals(pts)
	var n := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var widths := PackedFloat32Array()
	for i in range(n):
		widths.append(float(half_width.call(pts[i].y, pts[i].x)))

	# Боковины (контур, утопленный на величину скругления)
	var inset := PackedVector2Array()
	for i in range(n):
		inset.append(pts[i] - nrm[i] * bevel)
	var tris := Geometry2D.triangulate_polygon(inset)
	if tris.is_empty():
		tris = Geometry2D.triangulate_polygon(pts)
		inset = pts
	for side in [-1.0, 1.0]:
		var nv := Vector3(side, 0, 0)
		for t in range(0, tris.size(), 3):
			var v := []
			for k in range(3):
				var idx: int = tris[t + k]
				var q := inset[idx]
				v.append(Vector3(side * widths[idx], q.y, q.x))
			_tri(st, v[0], v[1], v[2], nv, nv, nv)

	# Кольца сечения: левая четверть окружности → плоская часть → правая четверть
	var rings: Array = []
	var ring_n: Array = []
	for i in range(n):
		var p := pts[i]
		var o := nrm[i]
		var w := widths[i]
		var rp: Array[Vector3] = []
		var rn: Array[Vector3] = []
		for side in [-1.0, 1.0]:
			for k in range(segs + 1):
				var kk: int = k if side < 0.0 else segs - k
				var th := (PI * 0.5) * float(kk) / float(segs)
				var x: float = side * ((w - bevel) + bevel * cos(th))
				var d := -bevel + bevel * sin(th)
				rp.append(Vector3(x, p.y + o.y * d, p.x + o.x * d))
				rn.append(Vector3(side * cos(th), o.y * sin(th), o.x * sin(th)).normalized())
		rings.append(rp)
		ring_n.append(rn)
	var rs: int = (rings[0] as Array).size()
	var st_dark := SurfaceTool.new()
	st_dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark_count := 0
	for i in range(n):
		var j := (i + 1) % n
		var a: Array = rings[i]
		var b: Array = rings[j]
		var na: Array = ring_n[i]
		var nb: Array = ring_n[j]
		var target := st
		if dark_filter.is_valid() and dark_filter.call((pts[i] + pts[j]) * 0.5):
			target = st_dark
			dark_count += 1
		for k in range(rs - 1):
			_tri(target, a[k], a[k + 1], b[k + 1], na[k], na[k + 1], nb[k + 1])
			_tri(target, a[k], b[k + 1], b[k], na[k], nb[k + 1], nb[k])
	var mesh := st.commit()
	if dark_count > 0:
		st_dark.commit(mesh)
	return mesh

# Треугольник с правильной для Godot ориентацией (лицевая сторона — по часовой при взгляде снаружи)
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var face := (na + nb + nc)
	if (b - a).cross(c - a).dot(face) > 0.0:
		var tmp := b; b = c; c = tmp
		var tn := nb; nb = nc; nc = tn
	st.set_normal(na); st.add_vertex(a)
	st.set_normal(nb); st.add_vertex(b)
	st.set_normal(nc); st.add_vertex(c)

static func _add_mesh(parent: Node3D, node_name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _box_node(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi

# Шины + литые диски с 5 спицами
static func _upgrade_wheels(car: Node3D) -> void:
	var tire := StandardMaterial3D.new()
	tire.albedo_color = Color(0.06, 0.06, 0.065)
	tire.roughness = 0.92
	var rim := StandardMaterial3D.new()
	rim.albedo_color = Color(0.78, 0.80, 0.83)
	rim.metallic = 0.9
	rim.roughness = 0.22
	var hub := StandardMaterial3D.new()
	hub.albedo_color = Color(0.2, 0.21, 0.23)
	hub.metallic = 0.6
	hub.roughness = 0.4
	for suffix in ["FL", "FR", "RL", "RR"]:
		var mi := car.get_node_or_null("Wheel%s/Mesh%s" % [suffix, suffix]) as MeshInstance3D
		if not mi:
			continue
		var tire_mesh := CylinderMesh.new()
		tire_mesh.top_radius = 0.355
		tire_mesh.bottom_radius = 0.355
		tire_mesh.height = 0.22
		tire_mesh.radial_segments = 28
		tire_mesh.material = tire
		mi.mesh = tire_mesh
		# Бортик шины (скругление)
		var bead := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.28
		tor.outer_radius = 0.37
		tor.rings = 24
		tor.ring_segments = 8
		tor.material = tire
		bead.mesh = tor
		bead.scale = Vector3(1.0, 1.6, 1.0)
		mi.add_child(bead)
		for face in [-1.0, 1.0]:
			var disc := MeshInstance3D.new()
			var dm := CylinderMesh.new()
			dm.top_radius = 0.235
			dm.bottom_radius = 0.235
			dm.height = 0.02
			dm.radial_segments = 24
			dm.material = hub
			disc.mesh = dm
			disc.position.y = face * 0.1
			mi.add_child(disc)
			var lip := MeshInstance3D.new()
			var lt := TorusMesh.new()
			lt.inner_radius = 0.215
			lt.outer_radius = 0.245
			lt.rings = 24
			lt.ring_segments = 6
			lt.material = rim
			lip.mesh = lt
			lip.position.y = face * 0.112
			mi.add_child(lip)
			for k in range(5):
				var spoke := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(0.055, 0.02, 0.21)
				sm.material = rim
				spoke.mesh = sm
				var ang := TAU * float(k) / 5.0
				spoke.position = Vector3(sin(ang) * 0.105, face * 0.118, cos(ang) * 0.105)
				spoke.rotation.y = ang
				mi.add_child(spoke)
			var cap := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 0.05
			cm.height = 0.03
			cm.material = rim
			cap.mesh = cm
			cap.position.y = face * 0.12
			mi.add_child(cap)

static func _add_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)

static func _add_box_named(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi
