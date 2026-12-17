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
static func build_sedan_body(root: Node3D, body_color: Color, length: float, width: float, school_livery: bool, stripe_color: Color, is_player: bool = true) -> void:
	var cabin_group := "exterior_cabin_mesh" if is_player else "traffic_cabin_mesh"
	var paint := VisualMaterials.car_paint(body_color)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.03, 0.05, 0.07, 0.93)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.9
	glass.roughness = 0.04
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

	# --- Нижний кузов (с вырезами под колёса) ---
	var lower := PackedVector2Array()
	lower.append(Vector2(2.20 * sx, 0.04))
	lower.append(Vector2(2.26 * sx, 0.20))
	lower.append(Vector2(2.28 * sx, 0.42))
	lower.append(Vector2(2.25 * sx, 0.60))
	lower.append(Vector2(2.14 * sx, 0.73))
	lower.append(Vector2(1.80 * sx, 0.82))
	lower.append(Vector2(1.40 * sx, 0.90))
	lower.append(Vector2(1.00 * sx, 0.98))
	lower.append(Vector2(-1.55 * sx, 1.00))
	lower.append(Vector2(-2.02 * sx, 1.00))
	lower.append(Vector2(-2.20 * sx, 0.95))
	lower.append(Vector2(-2.27 * sx, 0.72))
	lower.append(Vector2(-2.26 * sx, 0.30))
	lower.append(Vector2(-2.20 * sx, 0.06))
	_append_arch(lower, -wz, wy, arch_r, 0.06)
	_append_arch(lower, wz, wy, arch_r, 0.06)
	var lower_mesh := _extrude_profile(lower, func(y: float, z: float) -> float:
		var w := hw
		if y < 0.25: w -= (0.25 - y) * 0.25
		if y > 0.82: w -= (y - 0.82) * 0.35
		var end := absf(z) - 1.9 * sx
		if end > 0.0: w *= lerpf(1.0, 0.88, clampf(end / (0.38 * sx), 0.0, 1.0))
		return w
	)
	_add_mesh(root, "BodyLower", lower_mesh, paint)

	# --- Стеклянный «аквариум» салона (прячется в виде из салона) ---
	var gh := PackedVector2Array([
		Vector2(1.00 * sx, 0.98), Vector2(0.30 * sx, 1.47), Vector2(0.10 * sx, 1.50),
		Vector2(-0.80 * sx, 1.50), Vector2(-1.00 * sx, 1.46), Vector2(-1.55 * sx, 1.00)
	])
	var gh_mesh := _extrude_profile(gh, func(y: float, _z: float) -> float:
		return lerpf(hw - 0.06, hw - 0.20, clampf((y - 0.98) / 0.52, 0.0, 1.0))
	)
	var gh_node := _add_mesh(root, "ExteriorCabinGlass", gh_mesh, glass)
	gh_node.add_to_group(cabin_group)

	# Крыша и стойки кузова (тоже прячутся в виде из салона, там свои стойки)
	var roof := PackedVector2Array([
		Vector2(0.30 * sx, 1.475), Vector2(0.10 * sx, 1.525), Vector2(-0.80 * sx, 1.525),
		Vector2(-1.00 * sx, 1.485), Vector2(-0.98 * sx, 1.45), Vector2(0.28 * sx, 1.445)
	])
	var roof_node := _add_mesh(root, "RoofPanel", _extrude_profile(roof, func(_y: float, _z: float) -> float: return hw - 0.19), paint)
	roof_node.add_to_group(cabin_group)
	for side in [-1.0, 1.0]:
		# B-стойка
		var b := _box_node(root, Vector3(side * (hw - 0.115), 1.23, -0.38 * sx), Vector3(0.05, 0.50, 0.10), trim)
		b.add_to_group(cabin_group)
		# A-стойка по наклону лобового стекла
		var a := _box_node(root, Vector3(side * (hw - 0.125), 1.225, 0.65 * sx), Vector3(0.05, 0.84, 0.07), paint)
		a.rotation_degrees.x = -55.0
		a.add_to_group(cabin_group)
		# C-стойка
		var c := _box_node(root, Vector3(side * (hw - 0.13), 1.23, -1.275 * sx), Vector3(0.05, 0.70, 0.14), paint)
		c.rotation_degrees.x = 50.0
		c.add_to_group(cabin_group)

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
		var tl := _box_node(root, Vector3(side * hw * 0.68, 0.80, -2.235 * sx), Vector3(0.40, 0.14, 0.08), tail)
		tl.rotation_degrees.y = -side * 10.0
		# Боковые зеркала
		var arm := _box_node(root, Vector3(side * (hw + 0.04), 1.03, 0.86 * sx), Vector3(0.12, 0.05, 0.08), trim)
		arm.rotation_degrees.y = side * 8.0
		var mirror := _box_node(root, Vector3(side * (hw + 0.13), 1.07, 0.84 * sx), Vector3(0.16, 0.12, 0.09), paint)
		mirror.rotation_degrees.y = side * 8.0
		# Ручки дверей и линии дверей
		_box_node(root, Vector3(side * (hw + 0.005), 0.88, 0.28 * sx), Vector3(0.02, 0.035, 0.16), chrome)
		_box_node(root, Vector3(side * (hw + 0.005), 0.88, -0.75 * sx), Vector3(0.02, 0.035, 0.16), chrome)
		_box_node(root, Vector3(side * (hw + 0.003), 0.52, 0.96 * sx), Vector3(0.012, 0.86, 0.012), trim)
		_box_node(root, Vector3(side * (hw + 0.003), 0.52, -0.38 * sx), Vector3(0.012, 0.86, 0.012), trim)
		_box_node(root, Vector3(side * (hw + 0.003), 0.52, -1.30 * sx), Vector3(0.012, 0.60, 0.012), trim)
		# Порог (чёрный молдинг)
		_box_node(root, Vector3(side * (hw - 0.02), 0.12, 0.0), Vector3(0.06, 0.08, 1.72 * sx), trim)

	_box_node(root, Vector3(0, 0.58, 2.245 * sx), Vector3(width * 0.42, 0.14, 0.06), trim) # решётка
	_box_node(root, Vector3(0, 0.62, 2.27 * sx), Vector3(width * 0.40, 0.02, 0.02), chrome)
	_box_node(root, Vector3(0, 0.22, 2.255 * sx), Vector3(width * 0.78, 0.12, 0.08), trim) # нижняя губа
	_box_node(root, Vector3(0, 0.26, -2.245 * sx), Vector3(width * 0.82, 0.14, 0.08), trim) # диффузор

	# Номерные знаки РК (белые)
	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color(0.96, 0.97, 0.98)
	plate.roughness = 0.4
	_box_node(root, Vector3(0, 0.40, 2.29 * sx), Vector3(0.52, 0.12, 0.02), plate)
	_box_node(root, Vector3(0, 0.55, -2.285 * sx), Vector3(0.52, 0.12, 0.02), plate)

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = stripe_color
	stripe_mat.roughness = 0.35
	if school_livery:
		for side in [-1.0, 1.0]:
			_box_node(root, Vector3(side * (hw + 0.004), 0.66, -0.1 * sx), Vector3(0.01, 0.10, 3.4 * sx), stripe_mat)
	if school_livery and is_player:
		# Опознавательный знак «Учебное транспортное средство» на крыше
		var sign_white := StandardMaterial3D.new()
		sign_white.albedo_color = Color(0.97, 0.97, 0.97)
		var sign_base := _box_node(root, Vector3(0, 1.62, -0.30 * sx), Vector3(0.56, 0.18, 0.24), sign_white)
		sign_base.add_to_group(cabin_group)
		var sign_band := _box_node(root, Vector3(0, 1.62, -0.30 * sx), Vector3(0.58, 0.06, 0.26), stripe_mat)
		sign_band.add_to_group(cabin_group)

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

# Выдавливание профиля (z, y) по ширине x с переменной полушириной.
static func _extrude_profile(profile: PackedVector2Array, half_width: Callable) -> ArrayMesh:
	var pts := profile
	if Geometry2D.is_polygon_clockwise(pts):
		pts = PackedVector2Array()
		for i in range(profile.size() - 1, -1, -1):
			pts.append(profile[i])
	# теперь pts против часовой стрелки в плоскости (z, y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var tris := Geometry2D.triangulate_polygon(pts)

	# Боковины
	for side in [-1.0, 1.0]:
		var nrm := Vector3(side, 0, 0)
		for t in range(0, tris.size(), 3):
			var v := []
			for k in range(3):
				var p := pts[tris[t + k]]
				v.append(Vector3(side * float(half_width.call(p.y, p.x)), p.y, p.x))
			_tri(st, v[0], v[1], v[2], nrm, nrm, nrm)

	# Обвод (крыша/капот/днище/арки) — сглаженные нормали
	var vn: Array[Vector3] = []
	for i in range(n):
		var a := pts[(i - 1 + n) % n]
		var b := pts[i]
		var c := pts[(i + 1) % n]
		var e1 := (b - a).normalized()
		var e2 := (c - b).normalized()
		var o1 := Vector2(e1.y, -e1.x) # наружная нормаль для CCW (z, y)
		var o2 := Vector2(e2.y, -e2.x)
		var o := (o1 + o2)
		if o.length() < 0.001: o = o1
		o = o.normalized()
		vn.append(Vector3(0, o.y, o.x))
	for i in range(n):
		var j := (i + 1) % n
		var p0 := pts[i]
		var p1 := pts[j]
		var w0 := float(half_width.call(p0.y, p0.x))
		var w1 := float(half_width.call(p1.y, p1.x))
		var l0 := Vector3(-w0, p0.y, p0.x)
		var r0 := Vector3(w0, p0.y, p0.x)
		var l1 := Vector3(-w1, p1.y, p1.x)
		var r1 := Vector3(w1, p1.y, p1.x)
		_tri(st, l0, r0, r1, vn[i], vn[i], vn[j])
		_tri(st, l0, r1, l1, vn[i], vn[j], vn[j])
	return st.commit()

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
		tire_mesh.top_radius = 0.34
		tire_mesh.bottom_radius = 0.34
		tire_mesh.height = 0.22
		tire_mesh.radial_segments = 28
		tire_mesh.material = tire
		mi.mesh = tire_mesh
		# Бортик шины (скругление)
		var bead := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.27
		tor.outer_radius = 0.36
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
