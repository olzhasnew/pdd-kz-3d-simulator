class_name CityDetailFactory
extends RefCounted
# v8.6: детали, которые делают город «живым»: крыши с техникой, подъезды, подоконники,
# дворы с машинами и клумбами, новые улицы-кварталы по краям карты, ограда по периметру.

static func hq() -> bool:
	return VisualMaterials._is_hq()

static func _rng(a: float, b: float) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = int(absf(a * 131.0 + b * 71.0)) + 7
	return r

# --- Крыша: парапет, кондиционеры, выход на крышу, бак или антенна, иногда рекламный щит ---
static func roof_details(b: Node3D, w: float, d: float, top_y: float, with_parapet: bool = true) -> void:
	var r := _rng(b.global_position.x + w, b.global_position.z + top_y)
	var gray := AlmatyArchitectureFactory._mat(Color(0.56, 0.57, 0.58), 0.85)
	var metal := AlmatyArchitectureFactory._mat(Color(0.78, 0.80, 0.82), 0.4, 0.5)
	if with_parapet:
		var pt := 0.25
		AlmatyArchitectureFactory._box(b, Vector3(0, top_y + 0.3, d * 0.5 - pt * 0.5), Vector3(w, 0.6, pt), gray)
		AlmatyArchitectureFactory._box(b, Vector3(0, top_y + 0.3, -d * 0.5 + pt * 0.5), Vector3(w, 0.6, pt), gray)
		AlmatyArchitectureFactory._box(b, Vector3(w * 0.5 - pt * 0.5, top_y + 0.3, 0), Vector3(pt, 0.6, d), gray)
		AlmatyArchitectureFactory._box(b, Vector3(-w * 0.5 + pt * 0.5, top_y + 0.3, 0), Vector3(pt, 0.6, d), gray)
	# Выход на крышу / машинное отделение лифта
	AlmatyArchitectureFactory._box(b, Vector3(r.randf_range(-w * 0.25, w * 0.25), top_y + 1.2, r.randf_range(-d * 0.15, d * 0.15)), Vector3(3.0, 2.4, 2.6), gray)
	if not hq():
		return
	# Кондиционеры
	for i in range(2 + r.randi() % 3):
		var p := Vector3(r.randf_range(-w * 0.4, w * 0.4), top_y + 0.45, r.randf_range(-d * 0.35, d * 0.35))
		AlmatyArchitectureFactory._box(b, p, Vector3(1.1, 0.9, 0.8), metal)
		AlmatyArchitectureFactory._cyl(b, p + Vector3(0, 0.47, 0), 0.35, 0.35, 0.05, AlmatyArchitectureFactory._mat(Color(0.2, 0.2, 0.22), 0.6))
	if r.randf() < 0.5:
		# Бак для воды на опорах
		var tp := Vector3(r.randf_range(-w * 0.3, w * 0.3), top_y, r.randf_range(-d * 0.25, d * 0.25))
		AlmatyArchitectureFactory._cyl(b, tp + Vector3(0, 2.1, 0), 1.1, 1.1, 1.8, AlmatyArchitectureFactory._mat(Color(0.62, 0.64, 0.66), 0.5, 0.4))
		for k in range(4):
			var a := TAU * float(k) / 4.0
			AlmatyArchitectureFactory._cyl(b, tp + Vector3(cos(a) * 0.8, 0.6, sin(a) * 0.8), 0.07, 0.07, 1.2, metal)
	else:
		# Антенна с тарелкой
		var ap := Vector3(r.randf_range(-w * 0.3, w * 0.3), top_y, r.randf_range(-d * 0.25, d * 0.25))
		AlmatyArchitectureFactory._cyl(b, ap + Vector3(0, 2.5, 0), 0.05, 0.07, 5.0, metal)
		AlmatyArchitectureFactory._sphere(b, ap + Vector3(0.4, 1.0, 0), Vector3(0.5, 0.5, 0.12), AlmatyArchitectureFactory._mat(Color(0.9, 0.9, 0.92), 0.5))
	if r.randf() < 0.3 and w > 14.0:
		_rooftop_billboard(b, Vector3(0, top_y, d * 0.5 - 1.0), r)

static func _rooftop_billboard(b: Node3D, base: Vector3, r: RandomNumberGenerator) -> void:
	var frame := AlmatyArchitectureFactory._mat(Color(0.25, 0.27, 0.30), 0.5, 0.5)
	var cols := [Color(0.95, 0.30, 0.20), Color(0.15, 0.55, 0.95), Color(0.98, 0.78, 0.12), Color(0.20, 0.75, 0.45)]
	var c: Color = cols[r.randi() % cols.size()]
	var panel := StandardMaterial3D.new()
	panel.albedo_color = c
	panel.emission_enabled = true
	panel.emission = c
	panel.emission_energy_multiplier = 1.8 if GameSettings.is_dark_time() else 0.35
	for sx in [-3.0, 3.0]:
		AlmatyArchitectureFactory._box(b, base + Vector3(sx, 1.4, 0), Vector3(0.18, 2.8, 0.18), frame)
	AlmatyArchitectureFactory._box(b, base + Vector3(0, 3.6, 0), Vector3(8.4, 2.6, 0.25), frame)
	AlmatyArchitectureFactory._box(b, base + Vector3(0, 3.6, 0.14), Vector3(8.0, 2.3, 0.05), panel)
	# белая полоса «логотипа»
	AlmatyArchitectureFactory._box(b, base + Vector3(-1.2, 3.6, 0.17), Vector3(4.2, 0.5, 0.02), AlmatyArchitectureFactory._mat(Color(0.97, 0.97, 0.97), 0.4))

# --- Подъезд: дверь, козырёк, фонарь ---
static func entrance(b: Node3D, x: float, z_face: float) -> void:
	var s := 1.0 if z_face >= 0.0 else -1.0
	AlmatyArchitectureFactory._box(b, Vector3(x, 1.1, z_face + s * 0.06), Vector3(1.4, 2.2, 0.1), AlmatyArchitectureFactory._mat(Color(0.32, 0.20, 0.12), 0.7))
	AlmatyArchitectureFactory._box(b, Vector3(x, 2.55, z_face + s * 0.75), Vector3(2.4, 0.14, 1.5), AlmatyArchitectureFactory._mat(Color(0.55, 0.57, 0.6), 0.6))
	AlmatyArchitectureFactory._box(b, Vector3(x, 0.12, z_face + s * 0.9), Vector3(2.6, 0.24, 1.8), AlmatyArchitectureFactory._mat(Color(0.6, 0.6, 0.58), 0.9))
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(1.0, 0.9, 0.6)
	lamp.emission_enabled = true
	lamp.emission = Color(1.0, 0.85, 0.5)
	lamp.emission_energy_multiplier = 2.5 if GameSettings.is_dark_time() else 0.2
	AlmatyArchitectureFactory._box(b, Vector3(x, 2.35, z_face + s * 0.1), Vector3(0.3, 0.2, 0.15), lamp)

# --- Стеклянная башня: вертикальные импосты фасада и венчающий карниз ---
static func glass_mullions(b: Node3D, w: float, d: float, h: float) -> void:
	if not hq():
		return
	var m := AlmatyArchitectureFactory._mat(Color(0.82, 0.85, 0.88), 0.4, 0.5)
	var nx := int(w / 3.0)
	for i in range(nx + 1):
		var x := -w * 0.5 + w * float(i) / float(nx)
		_thin(b, Vector3(x, h * 0.5, d * 0.5 + 0.12), Vector3(0.18, h, 0.18), m)
		_thin(b, Vector3(x, h * 0.5, -d * 0.5 - 0.12), Vector3(0.18, h, 0.18), m)
	var nz := int(d / 3.0)
	for i in range(1, nz):
		var z := -d * 0.5 + d * float(i) / float(nz)
		_thin(b, Vector3(w * 0.5 + 0.12, h * 0.5, z), Vector3(0.18, h, 0.18), m)
		_thin(b, Vector3(-w * 0.5 - 0.12, h * 0.5, z), Vector3(0.18, h, 0.18), m)

# Тонкий элемент без коллизии
static func _thin(parent: Node3D, pos: Vector3, sz: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# --- Припаркованная легковушка (простая, но узнаваемая) ---
const CAR_COLORS := [
	Color(0.92, 0.92, 0.94), Color(0.08, 0.08, 0.10), Color(0.55, 0.57, 0.60), Color(0.62, 0.10, 0.10),
	Color(0.12, 0.24, 0.48), Color(0.80, 0.80, 0.78), Color(0.30, 0.32, 0.30), Color(0.70, 0.55, 0.30)
]

static func parked_car(parent: Node3D, pos: Vector3, yaw_deg: float, col: Color) -> void:
	var c := Node3D.new()
	c.position = pos
	c.rotation_degrees.y = yaw_deg
	parent.add_child(c)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = col
	paint.metallic = 0.5
	paint.roughness = 0.3
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.14, 0.18)
	glass.metallic = 0.6
	glass.roughness = 0.1
	var tire := AlmatyArchitectureFactory._mat(Color(0.07, 0.07, 0.08), 0.9)
	_thin(c, Vector3(0, 0.62, 0), Vector3(1.78, 0.62, 4.3), paint)
	_thin(c, Vector3(0, 1.12, 0.25), Vector3(1.58, 0.5, 2.3), glass)
	_thin(c, Vector3(0, 1.38, 0.25), Vector3(1.5, 0.06, 2.1), paint)
	var lamp_f := AlmatyArchitectureFactory._mat(Color(0.95, 0.95, 0.9), 0.3)
	var lamp_r := AlmatyArchitectureFactory._mat(Color(0.7, 0.05, 0.05), 0.3)
	for sx in [-0.65, 0.65]:
		_thin(c, Vector3(sx, 0.72, -2.16), Vector3(0.38, 0.14, 0.04), lamp_f)
		_thin(c, Vector3(sx, 0.75, 2.16), Vector3(0.38, 0.14, 0.04), lamp_r)
		for sz in [-1.35, 1.35]:
			var wmi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.33
			cm.bottom_radius = 0.33
			cm.height = 0.24
			cm.radial_segments = 12
			cm.material = tire
			wmi.mesh = cm
			wmi.position = Vector3(sx * 1.32, 0.33, sz)
			wmi.rotation_degrees.z = 90.0
			c.add_child(wmi)
	AlmatyArchitectureFactory._add_box_collision(c, Transform3D(Basis(), Vector3(0, 0.8, 0)), Vector3(1.8, 1.3, 4.3))

# Ряд машин на парковке с асфальтовой площадкой и разметкой
static func parking_row(parent: Node3D, center: Vector3, count: int, along_x: bool, rng: RandomNumberGenerator) -> void:
	var pitch := 2.8
	var length := pitch * float(count)
	var pad := Vector3(length, 0.05, 5.6) if along_x else Vector3(5.6, 0.05, length)
	_no_grass(parent, Rect2(center.x - pad.x * 0.5 - 0.3, center.z - pad.z * 0.5 - 0.3, pad.x + 0.6, pad.z + 0.6))
	_thin(parent, center + Vector3(0, 0.1, 0), pad, VisualMaterials.asphalt())
	var paint := AlmatyArchitectureFactory._mat(Color(0.95, 0.95, 0.95), 0.6)
	for i in range(count + 1):
		var o := -length * 0.5 + pitch * float(i)
		var lp := center + (Vector3(o, 0.135, 0) if along_x else Vector3(0, 0.135, o))
		_thin(parent, lp, Vector3(0.1, 0.01, 5.0) if along_x else Vector3(5.0, 0.01, 0.1), paint)
	for i in range(count):
		if rng.randf() < 0.3:
			continue
		var o := -length * 0.5 + pitch * (float(i) + 0.5)
		var p := center + (Vector3(o, 0.0, 0) if along_x else Vector3(0, 0.0, o))
		var yaw := (0.0 if along_x else 90.0) + (180.0 if rng.randf() < 0.5 else 0.0)
		parked_car(parent, p, yaw, CAR_COLORS[rng.randi() % CAR_COLORS.size()])

# --- Двор: живая изгородь, клумбы ---
static func hedge(parent: Node3D, pos: Vector3, length: float, along_x: bool) -> void:
	var leaf := AlmatyArchitectureFactory._mat(AlmatyArchitectureFactory._season_leaf_color(1).darkened(0.15) if not GameSettings.is_winter_season() else Color(0.85, 0.88, 0.92), 0.95)
	var sz := Vector3(length, 0.9, 0.9) if along_x else Vector3(0.9, 0.9, length)
	_thin(parent, pos + Vector3(0, 0.55, 0), sz, leaf)

static func _no_grass(root: Node3D, r: Rect2) -> void:
	var arr: Array = root.get_meta("no_grass", [])
	arr.append(r)
	root.set_meta("no_grass", arr)

static func flower_bed(parent: Node3D, pos: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	_no_grass(parent, Rect2(pos.x - radius - 0.2, pos.z - radius - 0.2, radius * 2.0 + 0.4, radius * 2.0 + 0.4))
	AlmatyArchitectureFactory._cyl(parent, pos + Vector3(0, 0.2, 0), radius, radius, 0.3, AlmatyArchitectureFactory._mat(Color(0.62, 0.62, 0.6), 0.9))
	AlmatyArchitectureFactory._cyl(parent, pos + Vector3(0, 0.36, 0), radius - 0.15, radius - 0.15, 0.04, AlmatyArchitectureFactory._mat(Color(0.30, 0.22, 0.14), 0.95))
	if GameSettings.is_winter_season() or not hq():
		return
	var cols := [Color(0.95, 0.2, 0.25), Color(0.98, 0.85, 0.2), Color(0.9, 0.4, 0.8), Color(1, 1, 1), Color(0.95, 0.5, 0.1)]
	for i in range(int(radius * 7.0)):
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * (radius - 0.3)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.2
		sm.radial_segments = 6
		sm.rings = 3
		sm.material = AlmatyArchitectureFactory._mat(cols[rng.randi() % cols.size()], 0.7)
		mi.mesh = sm
		mi.position = pos + Vector3(cos(a) * rr, 0.45, sin(a) * rr)
		parent.add_child(mi)

# Двор квартала 76×76: изгородь вдоль тротуаров, клумбы, парковки
static func block_courtyard(root: Node3D, size_x: float, size_z: float, with_parking: bool) -> void:
	var rng := _rng(root.position.x, root.position.z)
	var inner_x := size_x * 0.5 - 4.6
	var inner_z := size_z * 0.5 - 4.6
	for s in [-1.0, 1.0]:
		for seg in [-18.0, 18.0]:
			hedge(root, Vector3(seg, 0.0, s * inner_z), 9.0, true)
			hedge(root, Vector3(s * inner_x, 0.0, seg), 9.0, false)
	flower_bed(root, Vector3(-11.0, 0.0, 0.0), 1.6, rng)
	flower_bed(root, Vector3(11.0, 0.0, 0.0), 1.6, rng)
	if with_parking:
		parking_row(root, Vector3(-20.0, 0.0, 3.2), 5, true, rng)
		parking_row(root, Vector3(20.0, 0.0, -3.2), 5, true, rng)

# --- Квартал-улица у края карты: ряд домов фасадом к дороге, за ними двор с парковкой ---
# Локальная +Z смотрит на дорогу.
static func build_street_row(parent: Node3D, center: Vector3, length: float, depth: float, yaw_deg: float, seed_v: int) -> void:
	var root := StaticBody3D.new()
	root.name = "AlmatyStreetRow_%d" % seed_v
	root.position = center
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var ground := AlmatyArchitectureFactory._season_ground_color()
	AlmatyArchitectureFactory._box(root, Vector3(0, 0.04, 0), Vector3(length, 0.12, depth), VisualMaterials.grass(ground))
	AlmatyArchitectureFactory._add_box_collision(root, Transform3D(Basis(), Vector3(0, 0.04, 0)), Vector3(length, 0.12, depth))
	var walk_col := Color(0.78, 0.82, 0.88) if GameSettings.is_winter_season() else Color(0.58, 0.56, 0.53)
	AlmatyArchitectureFactory._box(root, Vector3(0, 0.08, depth * 0.5 - 2.1), Vector3(length, 0.06, 4.2), VisualMaterials.concrete(walk_col))

	var front_z := depth * 0.5 - 6.5
	var x := -length * 0.5 + 3.0
	var walls := [Color(0.85, 0.72, 0.52), Color(0.80, 0.78, 0.74), Color(0.72, 0.75, 0.78), Color(0.88, 0.83, 0.70), Color(0.78, 0.66, 0.60), Color(0.70, 0.74, 0.70)]
	var signs := [Color(0.14, 0.62, 0.34), Color(0.88, 0.24, 0.18), Color(0.18, 0.54, 0.84), Color(0.92, 0.56, 0.10), Color(0.56, 0.32, 0.14)]
	var kind := seed_v % 4
	while x < length * 0.5 - 12.0:
		var w := minf(rng.randf_range(16.0, 24.0), length * 0.5 - 3.0 - x)
		if w < 12.0:
			break
		var d := rng.randf_range(11.0, 14.0)
		var pos := Vector3(x + w * 0.5, 0, front_z - d * 0.5)
		var wall: Color = walls[rng.randi() % walls.size()]
		var sign_c: Color = signs[rng.randi() % signs.size()]
		match kind % 4:
			0: AlmatyArchitectureFactory._build_panelka(root, pos, w, d, 5, wall, sign_c)
			1: AlmatyArchitectureFactory._build_stalinka(root, pos, w, d, rng.randf_range(11.0, 14.0), wall, sign_c)
			2: AlmatyArchitectureFactory._build_panelka(root, pos, w, d, 9, wall, sign_c)
			3: AlmatyArchitectureFactory._build_modern_glass_tower(root, pos, w, d, rng.randf_range(20.0, 36.0), Color(0.20, 0.40, 0.55).lerp(wall, 0.25))
		kind += 1 + rng.randi() % 2
		x += w + rng.randf_range(4.0, 7.0)
	# Деревья вдоль тротуара
	var tx := -length * 0.5 + 5.0
	var ti := 0
	while tx < length * 0.5 - 3.0:
		AlmatyArchitectureFactory._spawn_tree(root, Vector3(tx, 0.1, depth * 0.5 - 4.6), ti % 3)
		tx += 11.0
		ti += 1
	# Двор за домами: парковка и деревья
	var yard_z := front_z - 14.0 - (depth * 0.5 + front_z - 14.0) * 0.5
	if depth > 30.0:
		parking_row(root, Vector3(-length * 0.18, 0.0, yard_z), int(length * 0.25 / 2.8), true, rng)
		for i in range(3):
			AlmatyArchitectureFactory._spawn_tree(root, Vector3(length * (0.1 + 0.12 * i), 0.1, yard_z + rng.randf_range(-2.0, 2.0)), (i + seed_v) % 3)
	AlmatyArchitectureFactory._spawn_street_furniture(root, Vector3(0.0, 0.12, depth * 0.5 - 1.2), 180.0)
	AtmosphereFactory.scatter_grass(root, length * 0.5 - 1.0, -depth * 0.5 + 1.0, depth * 0.5 - 4.6, int(length * depth * 0.12))

# --- Ограждение по периметру карты: бетонный цоколь, решётка, столбы ---
static func perimeter_fence(parent: Node3D, min_xz: Vector2, max_xz: Vector2) -> void:
	var root := StaticBody3D.new()
	root.name = "CityPerimeterFence"
	root.add_to_group("curbs")
	parent.add_child(root)
	var base_m := VisualMaterials.concrete(Color(0.66, 0.66, 0.64))
	var fence_m := StandardMaterial3D.new()
	fence_m.albedo_color = Color(0.16, 0.30, 0.22)
	fence_m.metallic = 0.4
	fence_m.roughness = 0.5
	var sides := [
		[Vector3(min_xz.x, 0, min_xz.y), Vector3(max_xz.x, 0, min_xz.y)],
		[Vector3(max_xz.x, 0, min_xz.y), Vector3(max_xz.x, 0, max_xz.y)],
		[Vector3(max_xz.x, 0, max_xz.y), Vector3(min_xz.x, 0, max_xz.y)],
		[Vector3(min_xz.x, 0, max_xz.y), Vector3(min_xz.x, 0, min_xz.y)],
	]
	var posts: Array[Vector3] = []
	for sd in sides:
		var a: Vector3 = sd[0]
		var b: Vector3 = sd[1]
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var along_x := absf(b.x - a.x) > absf(b.z - a.z)
		var sz_base := Vector3(length, 0.6, 0.35) if along_x else Vector3(0.35, 0.6, length)
		var sz_fence := Vector3(length, 1.6, 0.05) if along_x else Vector3(0.05, 1.6, length)
		_thin(root, mid + Vector3(0, 0.3, 0), sz_base, base_m)
		_thin(root, mid + Vector3(0, 1.4, 0), sz_fence, fence_m)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(sz_base.x, 2.4, sz_base.z)
		cs.shape = box
		cs.position = mid + Vector3(0, 1.2, 0)
		root.add_child(cs)
		var n := int(length / 3.0)
		for i in range(n + 1):
			posts.append(a.lerp(b, float(i) / float(n)))
	# Столбы — одним MultiMesh, чтобы не нагружать отрисовку
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var pm := BoxMesh.new()
	pm.size = Vector3(0.12, 2.3, 0.12)
	pm.material = fence_m
	mm.mesh = pm
	mm.instance_count = posts.size()
	for i in range(posts.size()):
		mm.set_instance_transform(i, Transform3D(Basis(), posts[i] + Vector3(0, 1.15, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	root.add_child(mmi)

# --- Тупик: бетонные блоки с красно-белыми щитами поперёк дороги ---
static func dead_end_barrier(parent: Node3D, center: Vector3, width: float, yaw_deg: float) -> void:
	var root := StaticBody3D.new()
	root.name = "DeadEndBarrier"
	root.add_to_group("curbs")
	root.position = center
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)
	var conc := VisualMaterials.concrete(Color(0.72, 0.72, 0.70))
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.08, 0.08)
	red.emission_enabled = GameSettings.is_dark_time()
	red.emission = Color(0.85, 0.08, 0.08)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.96, 0.96, 0.96)
	white.emission_enabled = GameSettings.is_dark_time()
	white.emission = Color(0.9, 0.9, 0.9)
	white.emission_energy_multiplier = 0.6
	var n := int(width / 2.0)
	for i in range(n):
		var x := -width * 0.5 + 1.0 + 2.0 * float(i)
		_thin(root, Vector3(x, 0.45, 0), Vector3(1.9, 0.9, 0.6), conc)
		_thin(root, Vector3(x, 1.25, -0.32), Vector3(1.8, 0.5, 0.05), red if i % 2 == 0 else white)
		_thin(root, Vector3(x, 1.0, -0.1), Vector3(0.08, 0.5, 0.08), conc)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.4, 0.7)
	cs.shape = box
	cs.position.y = 0.7
	root.add_child(cs)
