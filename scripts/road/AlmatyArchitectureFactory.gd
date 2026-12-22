class_name AlmatyArchitectureFactory
extends RefCounted

enum BlockDistrict {
	GOLDEN_SQUARE_STALINKA, # Сталинки + витрины магазинов/аптек/кофеен + Школа №25
	HOTEL_KAZAKHSTAN_DOSTYK,# Гостиница «Казахстан» + ТРЦ + стеклянные башни
	SOVIET_MICRODISTRICT,   # Советские 5- и 9-этажки + дворовые магазины + АЗС
	MODERN_BUSINESS_ALMATY  # Современные БЦ/ЖК + Банк + СпецЦОН + сквер
}

static func build_almaty_block(parent: Node3D, center: Vector3, size_x: float, size_z: float, district: BlockDistrict, yaw_deg: float = 0.0) -> void:
	var root := StaticBody3D.new()
	root.name = "AlmatyBlock_%d" % int(district)
	root.position = center
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var is_winter := GameSettings.is_winter_season()
	var ground_col := _season_ground_color()
	_box(root, Vector3(0, 0.04, 0), Vector3(size_x, 0.12, size_z), VisualMaterials.grass(ground_col))
	_add_box_collision(root, Transform3D(Basis(), Vector3(0, 0.04, 0)), Vector3(size_x, 0.12, size_z))

	var walk_col := Color(0.78, 0.82, 0.88) if is_winter else Color(0.58, 0.56, 0.53)
	_box(root, Vector3(0, 0.08, -size_z * 0.47), Vector3(size_x, 0.06, 4.2), VisualMaterials.concrete(walk_col))
	_box(root, Vector3(0, 0.08, size_z * 0.47), Vector3(size_x, 0.06, 4.2), VisualMaterials.concrete(walk_col))
	_box(root, Vector3(-size_x * 0.47, 0.08, 0), Vector3(4.2, 0.06, size_z), VisualMaterials.concrete(walk_col))
	_box(root, Vector3(size_x * 0.47, 0.08, 0), Vector3(4.2, 0.06, size_z), VisualMaterials.concrete(walk_col))

	match district:
		BlockDistrict.GOLDEN_SQUARE_STALINKA:
			_build_stalinka(root, Vector3(-18, 0, -17), 24.0, 14.0, 13.5, Color(0.85, 0.72, 0.52), Color(0.14, 0.62, 0.34)) # Аптека / Дәріхана
			_build_school_building(root, Vector3(17, 0, -16)) # Школа №25 Алматы
			_build_stalinka(root, Vector3(-16, 0, 17), 24.0, 13.0, 12.0, Color(0.88, 0.83, 0.70), Color(0.56, 0.32, 0.14)) # Кофейня
			_build_panelka(root, Vector3(18, 0, 17), 20.0, 13.0, 5, Color(0.78, 0.77, 0.73), Color(0.88, 0.24, 0.18)) # Магазин Азық-түлік
			_spawn_tree(root, Vector3(0, 0.1, 0), 0)
			_spawn_tree(root, Vector3(-6, 0.1, 4), 2)
			_spawn_tree(root, Vector3(6, 0.1, -3), 1)

		BlockDistrict.HOTEL_KAZAKHSTAN_DOSTYK:
			_build_hotel_kazakhstan(root, Vector3(12, 0, 10))
			_build_mall_trc(root, Vector3(-16, 0, -15)) # Торговый центр (ТРЦ)
			_build_modern_glass_tower(root, Vector3(-18, 0, 17), 18.0, 16.0, 26.0, Color(0.24, 0.45, 0.62))
			_spawn_tree(root, Vector3(16, 0.1, -18), 2)
			_spawn_tree(root, Vector3(4, 0.1, -16), 1)

		BlockDistrict.SOVIET_MICRODISTRICT:
			_build_panelka(root, Vector3(-17, 0, -16), 26.0, 12.0, 5, Color(0.80, 0.78, 0.74), Color(0.18, 0.54, 0.84)) # Магазин
			_build_panelka(root, Vector3(18, 0, -15), 22.0, 13.0, 9, Color(0.72, 0.75, 0.78), Color(0.92, 0.56, 0.10)) # Донерная
			_build_gas_station_azs(root, Vector3(-17, 0, 17)) # Автозаправочная станция (АЗС)
			_build_panelka(root, Vector3(18, 0, 17), 24.0, 12.0, 5, Color(0.75, 0.78, 0.74), Color(0.14, 0.62, 0.34)) # Аптека
			for tx in [-6.0, 0.0, 6.0]:
				_spawn_tree(root, Vector3(tx, 0.1, 0), 0)

		BlockDistrict.MODERN_BUSINESS_ALMATY:
			_build_modern_glass_tower(root, Vector3(-17, 0, -15), 20.0, 16.0, 34.0, Color(0.18, 0.38, 0.56))
			_build_modern_glass_tower(root, Vector3(16, 0, -14), 22.0, 18.0, 42.0, Color(0.22, 0.44, 0.52))
			_build_stalinka(root, Vector3(-15, 0, 17), 22.0, 14.0, 13.0, Color(0.84, 0.74, 0.58), Color(0.12, 0.42, 0.88)) # Банк / СпецЦОН
			_build_modern_glass_tower(root, Vector3(18, 0, 17), 20.0, 14.0, 22.0, Color(0.76, 0.72, 0.66))

	# Аллеи деревьев (тополь, клен/дуб, ель), скамейки, урны и ситилайты вдоль тротуаров
	var tree_offsets := [-26.0, -10.0, 10.0, 26.0]
	for idx in range(tree_offsets.size()):
		var offset: float = tree_offsets[idx]
		_spawn_tree(root, Vector3(offset, 0.1, -size_z * 0.44), idx % 3)
		_spawn_tree(root, Vector3(offset, 0.1, size_z * 0.44), (idx + 1) % 3)

	CityDetailFactory.block_courtyard(root, size_x, size_z, district != BlockDistrict.HOTEL_KAZAKHSTAN_DOSTYK)

	_spawn_street_furniture(root, Vector3(0.0, 0.12, -size_z * 0.45), 0.0)
	_spawn_street_furniture(root, Vector3(0.0, 0.12, size_z * 0.45), 180.0)
	_spawn_street_furniture(root, Vector3(-size_x * 0.45, 0.12, 0.0), 90.0)
	_spawn_street_furniture(root, Vector3(size_x * 0.45, 0.12, 0.0), -90.0)
	AtmosphereFactory.scatter_grass(root, size_x * 0.5 - 4.6, -(size_z * 0.5 - 4.6), size_z * 0.5 - 4.6, 700)

static func _build_stalinka(parent: Node3D, pos: Vector3, w: float, d: float, h: float, wall_col: Color, shop_sign_col: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var is_winter := GameSettings.is_winter_season()
	var wall_mat := _mat(wall_col, 0.85)
	var trim_mat := _mat(Color(0.94, 0.92, 0.87), 0.75)
	var roof_mat := _mat(Color(0.92, 0.95, 0.98) if is_winter else Color(0.45, 0.22, 0.18), 0.8)
	var win_mat := _window_mat(Color(0.16, 0.24, 0.34), Color(1.0, 0.84, 0.48))

	_box(b, Vector3(0, 1.0, 0), Vector3(w + 0.3, 2.0, d + 0.3), _mat(Color(0.48, 0.46, 0.44), 0.9))
	_box(b, Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall_mat)
	_box(b, Vector3(0, h + 0.25, 0), Vector3(w + 0.8, 0.5, d + 0.8), trim_mat)
	_box(b, Vector3(0, h + 1.1, 0), Vector3(w - 1.2, 1.4, d - 1.2), roof_mat)

	# Магазин / витрина первого этажа с неоновой вывеской
	_add_ground_floor_shop(b, w * 0.65, d * 0.5, shop_sign_col)

	var cols := int(w / 4.2)
	for fl in range(1, 4):
		var wy := 1.0 + float(fl) * 3.2
		for c in range(cols):
			var wx := -w * 0.5 + 2.4 + float(c) * (w - 4.8) / maxf(1.0, float(cols - 1))
			_box(b, Vector3(wx, wy, d * 0.5 + 0.05), Vector3(1.5, 1.9, 0.12), win_mat)
			_box(b, Vector3(wx, wy, -d * 0.5 - 0.05), Vector3(1.5, 1.9, 0.12), win_mat)
			if fl > 1 and c % 2 == 1:
				_box(b, Vector3(wx, wy - 0.85, d * 0.5 + 0.55), Vector3(2.2, 0.65, 1.0), trim_mat)
			elif VisualMaterials._is_hq():
				CityDetailFactory._thin(b, Vector3(wx, wy - 1.0, d * 0.5 + 0.12), Vector3(1.8, 0.12, 0.25), trim_mat)
				CityDetailFactory._thin(b, Vector3(wx, wy + 1.05, d * 0.5 + 0.1), Vector3(1.9, 0.2, 0.2), trim_mat)
	CityDetailFactory.roof_details(b, w - 1.2, d - 1.2, h + 1.8, false)
	for ex in [-w * 0.28, w * 0.28]:
		CityDetailFactory.entrance(b, ex, -d * 0.5)

static func _build_panelka(parent: Node3D, pos: Vector3, w: float, d: float, floors: int, wall_col: Color, shop_sign_col: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var is_winter := GameSettings.is_winter_season()
	var h := float(floors) * 3.0 + 1.5
	var wall_mat := _mat(wall_col, 0.9)
	var balcony_mat := _mat(Color(0.62, 0.65, 0.68), 0.85)
	var roof_mat := _mat(Color(0.92, 0.95, 0.98) if is_winter else Color(0.42, 0.44, 0.46), 0.85)
	var win_mat := _window_mat(Color(0.18, 0.25, 0.33), Color(0.96, 0.82, 0.52))

	_box(b, Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall_mat)
	_box(b, Vector3(0, h + 0.4, 0), Vector3(w + 0.2, 0.8, d + 0.2), roof_mat)

	# Встроенный магазин / аптека на первом этаже
	_add_ground_floor_shop(b, w * 0.55, d * 0.5, shop_sign_col)

	var cols := int(w / 4.0)
	for fl in range(1, floors):
		var wy := 2.4 + float(fl) * 3.0
		for c in range(cols):
			var wx := -w * 0.5 + 2.2 + float(c) * (w - 4.4) / maxf(1.0, float(cols - 1))
			_box(b, Vector3(wx, wy, d * 0.5 + 0.06), Vector3(2.1, 1.5, 0.12), win_mat)
			_box(b, Vector3(wx, wy, -d * 0.5 - 0.06), Vector3(2.1, 1.5, 0.12), win_mat)
			if c % 2 == 0:
				_box(b, Vector3(wx, wy - 0.35, d * 0.5 + 0.55), Vector3(2.8, 1.1, 0.95), balcony_mat)
			elif VisualMaterials._is_hq():
				CityDetailFactory._thin(b, Vector3(wx, wy - 0.82, d * 0.5 + 0.12), Vector3(2.3, 0.1, 0.22), balcony_mat)
	# межпанельные швы
	if VisualMaterials._is_hq():
		var seam_m := _mat(wall_col.darkened(0.18), 0.9)
		for fl in range(1, floors):
			CityDetailFactory._thin(b, Vector3(0, 1.5 + float(fl) * 3.0, d * 0.5 + 0.03), Vector3(w, 0.06, 0.04), seam_m)
			CityDetailFactory._thin(b, Vector3(0, 1.5 + float(fl) * 3.0, -d * 0.5 - 0.03), Vector3(w, 0.06, 0.04), seam_m)
	CityDetailFactory.roof_details(b, w + 0.2, d + 0.2, h + 0.8, true)
	var n_ent := maxi(1, int(w / 12.0))
	for i in range(n_ent):
		CityDetailFactory.entrance(b, -w * 0.5 + w * (float(i) + 0.5) / float(n_ent), -d * 0.5)

# Школа Алматы (светлый фасад, широкий вход, вывеска и школьный двор)
static func _build_school_building(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var wall_m := _mat(Color(0.94, 0.88, 0.72), 0.82)
	var accent_m := _mat(Color(0.14, 0.48, 0.82), 0.6)
	var win_m := _window_mat(Color(0.20, 0.32, 0.44), Color(1.0, 0.92, 0.62))

	_box(b, Vector3(0, 5.5, 0), Vector3(24.0, 11.0, 14.0), wall_m)
	_box(b, Vector3(0, 11.4, 0), Vector3(24.6, 0.8, 14.6), accent_m)
	# Крыльцо и вывеска «МЕКТЕП / ШКОЛА»
	_box(b, Vector3(0, 1.8, -7.8), Vector3(6.5, 3.6, 2.0), accent_m)
	var sign_m := _mat(Color(0.12, 0.56, 0.92))
	sign_m.emission_enabled = true
	sign_m.emission = Color(0.12, 0.56, 0.92)
	sign_m.emission_energy_multiplier = 1.4
	_box(b, Vector3(0, 4.2, -7.2), Vector3(8.0, 1.0, 0.25), sign_m)

	for fl in [2.6, 5.8, 8.8]:
		for wx in [-9.0, -5.0, 5.0, 9.0]:
			_box(b, Vector3(wx, fl, -7.08), Vector3(2.6, 1.8, 0.14), win_m)
			_box(b, Vector3(wx, fl, 7.08), Vector3(2.6, 1.8, 0.14), win_m)
	CityDetailFactory.roof_details(b, 24.0, 14.0, 11.8, false)
	# Флагшток с флагом РК у школы
	_cyl(b, Vector3(-10.5, 4.0, -9.5), 0.06, 0.08, 8.0, _mat(Color(0.8, 0.82, 0.85), 0.4, 0.6))
	var flag_m := _mat(Color(0.0, 0.69, 0.79), 0.6)
	_box(b, Vector3(-9.6, 7.3, -9.5), Vector3(1.8, 1.0, 0.04), flag_m)

# Торговый центр (ТРЦ) со стеклянным атриумом и подсветкой
static func _build_mall_trc(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var facade_m := _mat(Color(0.84, 0.86, 0.89), 0.5)
	var atrium_m := _window_mat(Color(0.20, 0.46, 0.68), Color(0.75, 0.90, 1.0), 1.1)
	var neon_m := _mat(Color(0.95, 0.32, 0.16))
	neon_m.emission_enabled = true
	neon_m.emission = Color(0.98, 0.38, 0.14)
	neon_m.emission_energy_multiplier = 2.4 if GameSettings.is_dark_time() else 0.9

	_box(b, Vector3(0, 7.0, 0), Vector3(26.0, 14.0, 18.0), facade_m)
	_box(b, Vector3(0, 7.5, -9.1), Vector3(16.0, 11.5, 0.4), atrium_m)
	_box(b, Vector3(0, 14.6, -9.1), Vector3(18.0, 1.8, 0.4), neon_m)
	CityDetailFactory.roof_details(b, 26.0, 18.0, 14.0, true)
	# Козырёк над входом и флаги
	_box(b, Vector3(0, 3.6, -10.4), Vector3(10.0, 0.3, 2.6), _mat(Color(0.3, 0.32, 0.36), 0.5, 0.4))
	for fx in [-11.0, -8.5, 8.5, 11.0]:
		_cyl(b, Vector3(fx, 4.0, -11.0), 0.05, 0.06, 8.0, _mat(Color(0.8, 0.82, 0.85), 0.4, 0.6))

# АЗС (Автозаправочная станция с навесом и топливными колонками)
static func _build_gas_station_azs(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	CityDetailFactory._no_grass(parent, Rect2(pos.x - 9.0, pos.z - 9.0, 18.0, 18.0))
	CityDetailFactory._thin(b, Vector3(0, 0.1, 0), Vector3(17.0, 0.04, 17.0), VisualMaterials.asphalt())
	var brand_m := _mat(Color(0.08, 0.56, 0.34), 0.4)
	var yellow_m := _mat(Color(0.96, 0.78, 0.10), 0.4)
	var shop_m := _mat(Color(0.92, 0.94, 0.96), 0.5)

	# Здание мини-маркета АЗС
	_box(b, Vector3(0, 2.2, -5.5), Vector3(14.0, 4.4, 6.0), shop_m)
	_add_ground_floor_shop(b, 10.0, -2.5, Color(0.08, 0.56, 0.34))
	# Навес над колонками
	_box(b, Vector3(0, 5.2, 3.5), Vector3(16.0, 0.9, 9.5), brand_m)
	_box(b, Vector3(0, 5.7, 3.5), Vector3(16.2, 0.22, 9.7), yellow_m)
	for px in [-5.5, 5.5]:
		_box(b, Vector3(px, 2.6, 3.5), Vector3(0.55, 5.2, 0.55), shop_m)
		# Топливная колонка
		_box(b, Vector3(px * 0.5, 1.0, 3.5), Vector3(0.8, 2.0, 0.6), yellow_m)
	# Стела с ценами на бензин АИ-92 / АИ-95
	var pylon_m := _mat(Color(0.08, 0.56, 0.34))
	pylon_m.emission_enabled = GameSettings.is_dark_time()
	pylon_m.emission = Color(0.15, 0.72, 0.42)
	_box(b, Vector3(-10.5, 4.0, 7.5), Vector3(1.8, 8.0, 0.45), pylon_m)

static func _add_ground_floor_shop(parent: Node3D, width: float, z_face: float, sign_col: Color) -> void:
	var glass_m := _window_mat(Color(0.18, 0.32, 0.42), Color(1.0, 0.92, 0.72), 1.45)
	var sign_m := _mat(sign_col, 0.35)
	sign_m.emission_enabled = true
	sign_m.emission = sign_col
	sign_m.emission_energy_multiplier = 2.4 if GameSettings.is_dark_time() else 0.65

	var side_sign := 1.0 if z_face >= 0.0 else -1.0
	_box(parent, Vector3(0, 1.55, z_face + side_sign * 0.14), Vector3(width, 2.2, 0.14), glass_m)
	_box(parent, Vector3(0, 3.05, z_face + side_sign * 0.24), Vector3(width + 0.6, 0.75, 0.26), sign_m)

static func _spawn_street_furniture(parent: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation_degrees.y = yaw_deg
	parent.add_child(f)

	# Скамейка + урна + светящийся рекламный ситилайт
	var wood_m := _mat(Color(0.56, 0.34, 0.16), 0.8)
	var metal_m := _mat(Color(0.20, 0.22, 0.25), 0.5, 0.5)
	_box(f, Vector3(-2.4, 0.45, 0), Vector3(2.0, 0.12, 0.55), wood_m)
	_box(f, Vector3(-2.4, 0.78, 0.24), Vector3(2.0, 0.45, 0.08), wood_m)
	_box(f, Vector3(-0.9, 0.35, 0), Vector3(0.42, 0.68, 0.42), metal_m)

	# Ситилайт
	var cl_m := _mat(Color(0.88, 0.92, 0.98))
	cl_m.emission_enabled = GameSettings.is_dark_time()
	cl_m.emission = Color(0.82, 0.88, 0.98)
	cl_m.emission_energy_multiplier = 1.6
	_box(f, Vector3(3.2, 1.45, 0), Vector3(1.35, 2.2, 0.18), metal_m)
	_box(f, Vector3(3.2, 1.45, 0), Vector3(1.18, 1.95, 0.22), cl_m)

static func _build_hotel_kazakhstan(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var facade_mat := _mat(Color(0.88, 0.87, 0.84), 0.65)
	var glass_mat := _window_mat(Color(0.24, 0.38, 0.48), Color(0.95, 0.82, 0.45), 0.85)
	var gold_mat := _mat(Color(0.95, 0.78, 0.20), 0.28, 0.82)
	if GameSettings.is_dark_time():
		gold_mat.emission_enabled = true
		gold_mat.emission = Color(0.95, 0.75, 0.18)
		gold_mat.emission_energy_multiplier = 0.9

	_box(b, Vector3(0, 3.0, 0), Vector3(26.0, 6.0, 18.0), facade_mat)
	_box(b, Vector3(0, 31.0, 0), Vector3(20.0, 54.0, 12.0), glass_mat)
	for px in [-9.6, -4.8, 0.0, 4.8, 9.6]:
		_box(b, Vector3(px, 31.0, 0.0), Vector3(1.1, 55.0, 12.8), facade_mat)
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 10.8
	cm.bottom_radius = 8.4
	cm.height = 6.2
	cm.radial_segments = 16
	cm.material = gold_mat
	crown.mesh = cm
	crown.position = Vector3(0, 61.0, 0)
	b.add_child(crown)

static func _build_modern_glass_tower(parent: Node3D, pos: Vector3, w: float, d: float, h: float, glass_col: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var g_mat := _window_mat(glass_col, Color(0.55, 0.82, 1.0), 0.65)
	var frame_mat := _mat(Color(0.75, 0.78, 0.82), 0.5, 0.4)
	_box(b, Vector3(0, h * 0.5, 0), Vector3(w, h, d), g_mat)
	var floor_y := 4.0
	while floor_y < h:
		_box(b, Vector3(0, floor_y, 0), Vector3(w + 0.35, 0.45, d + 0.35), frame_mat)
		floor_y += 4.0
	CityDetailFactory.glass_mullions(b, w, d, h)
	# стеклянный вход-тамбур и козырёк
	_box(b, Vector3(0, 0.0 + 1.6, d * 0.5 + 1.2), Vector3(5.0, 3.2, 2.4), _window_mat(glass_col.lightened(0.2), Color(1.0, 0.92, 0.7), 1.4))
	CityDetailFactory._thin(b, Vector3(0, 3.4, d * 0.5 + 1.6), Vector3(7.0, 0.25, 3.4), frame_mat)
	CityDetailFactory.roof_details(b, w, d, h, true)

static func build_alatau_mountains_backdrop(parent: Node3D) -> void:
	var backdrop := Node3D.new()
	backdrop.name = "ZailiyskiyAlatauBackdrop"
	parent.add_child(backdrop)

	var hill_col := Color(0.84, 0.88, 0.94) if GameSettings.is_winter_season() else (Color(0.62, 0.48, 0.22) if GameSettings.season_mode == GameSettings.SeasonMode.AUTUMN else Color(0.24, 0.42, 0.25))

	# v8.1: хребет Заилийского Алатау — рельеф из шума с цветом по высоте (зелень → скалы → снег)
	backdrop.add_child(_build_mountain_ridge(hill_col))

	# Земля до горизонта (раньше за краем города была пустота)
	var ground := MeshInstance3D.new()
	ground.name = "SteppeGround"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600.0, 1600.0)
	pm.material = VisualMaterials.grass(hill_col.darkened(0.1))
	ground.mesh = pm
	ground.position = Vector3(0.0, -0.12, 0.0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop.add_child(ground)
	# Твёрдая земля под всей картой: съехав с дороги, машина едет по траве, а не падает в пустоту
	var ground_body := StaticBody3D.new()
	ground_body.name = "SteppeGroundCollision"
	var gcs := CollisionShape3D.new()
	gcs.shape = WorldBoundaryShape3D.new()
	gcs.position.y = -0.12
	ground_body.add_child(gcs)
	backdrop.add_child(ground_body)

	# Холм Кок-Тобе с телебашней
	_sphere(backdrop, Vector3(185.0, -6.0, 265.0), Vector3(95.0, 52.0, 80.0), VisualMaterials.grass(hill_col))

	var tower_pos := Vector3(185.0, 42.0, 265.0)
	var t_mat := _mat(Color(0.92, 0.93, 0.95), 0.4)
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(1.0, 0.12, 0.12)
	beacon_mat.emission_enabled = true
	beacon_mat.emission = Color(1.0, 0.12, 0.12)
	beacon_mat.emission_energy_multiplier = 3.2

	_cyl(backdrop, tower_pos + Vector3(0, 38, 0), 1.6, 4.2, 76.0, t_mat)
	_cyl(backdrop, tower_pos + Vector3(0, 54, 0), 5.8, 5.8, 4.0, t_mat)
	_cyl(backdrop, tower_pos + Vector3(0, 62, 0), 4.2, 4.2, 3.2, t_mat)
	_cyl(backdrop, tower_pos + Vector3(0, 92, 0), 0.35, 1.1, 34.0, t_mat)
	_cyl(backdrop, tower_pos + Vector3(0, 110, 0), 0.8, 0.8, 1.8, beacon_mat)

static func _build_mountain_ridge(low_col: Color) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.seed = 1977
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 5
	var nx := 110
	var nz := 40
	var x0 := -650.0
	var x1 := 650.0
	var z0 := 300.0
	var z1 := 620.0
	var rock := Color(0.36, 0.38, 0.42)
	var rock_dark := Color(0.24, 0.26, 0.30)
	var snow := Color(0.95, 0.97, 1.0)
	var winter := GameSettings.is_winter_season()
	var heights := []
	for iz in range(nz + 1):
		var row := []
		var tz := float(iz) / float(nz)
		for ix in range(nx + 1):
			var x := lerpf(x0, x1, float(ix) / float(nx))
			var z := lerpf(z0, z1, tz)
			var ridge := (noise.get_noise_2d(x, z) * 0.5 + 0.5)
			# Горы растут вглубь (от города к хребту), ближний край — предгорья
			var h := pow(tz, 0.7) * 230.0 * (0.35 + ridge) + 8.0 * sin(x * 0.01)
			row.append(h - 6.0)
		heights.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(nz + 1):
		for ix in range(nx + 1):
			var x := lerpf(x0, x1, float(ix) / float(nx))
			var z := lerpf(z0, z1, float(iz) / float(nz))
			var h: float = heights[iz][ix]
			var hl: float = heights[iz][maxi(ix - 1, 0)]
			var hr: float = heights[iz][mini(ix + 1, nx)]
			var hd: float = heights[maxi(iz - 1, 0)][ix]
			var hu: float = heights[mini(iz + 1, nz)][ix]
			var dx := (x1 - x0) / float(nx)
			var dz := (z1 - z0) / float(nz)
			var nrm := Vector3((hl - hr) / (2.0 * dx), 1.0, (hd - hu) / (2.0 * dz)).normalized()
			var steep := 1.0 - nrm.y
			var col: Color
			var snow_line := 70.0 if winter else 150.0
			if h > snow_line + steep * 60.0:
				col = snow
			elif h > 35.0 or steep > 0.45:
				col = rock.lerp(rock_dark, clampf(steep * 1.5, 0.0, 1.0))
			else:
				col = low_col.lerp(rock, clampf(h / 35.0, 0.0, 1.0))
			st.set_color(col)
			st.set_normal(nrm)
			st.add_vertex(Vector3(x, h, z))
	for iz in range(nz):
		for ix in range(nx):
			var i0 := iz * (nx + 1) + ix
			var i1 := i0 + 1
			var i2 := i0 + (nx + 1)
			var i3 := i2 + 1
			st.add_index(i0); st.add_index(i1); st.add_index(i2)
			st.add_index(i1); st.add_index(i3); st.add_index(i2)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "AlatauRidge"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# v8.3: силуэт города до горизонта (дальние дома без коллизий, одним MultiMesh — почти бесплатно)
static func build_distant_skyline(parent: Node3D, center: Vector3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	# v8.6: на дальних домах видны этажи и окна (ночью окна светятся)
	mat.albedo_texture = _skyline_window_texture()
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(1.0 / 4.0, 1.0 / 3.2, 1.0 / 4.0)
	if GameSettings.is_dark_time():
		mat.emission_enabled = true
		mat.emission_texture = _skyline_window_texture(true)
		mat.emission = Color(1.0, 0.85, 0.55)
		mat.emission_energy_multiplier = 0.9
	box.material = mat
	mm.mesh = box
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var items: Array = []
	for ring in range(3):
		var radius := 330.0 + ring * 70.0
		var count := 70 + ring * 20
		for i in range(count):
			var ang := TAU * float(i) / float(count) + rng.randf_range(-0.02, 0.02)
			var r := radius + rng.randf_range(-20.0, 20.0)
			var pos := center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			# не закрываем Кок-Тобе и горы на юго-востоке
			if pos.z > 200.0 and pos.x > 60.0:
				continue
			var w := rng.randf_range(14.0, 30.0)
			var d := rng.randf_range(12.0, 22.0)
			var h := rng.randf_range(9.0, 28.0) + (18.0 if rng.randf() < 0.15 else 0.0)
			var xf := Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(w, h, d)), pos + Vector3(0, h * 0.5 - 0.1, 0))
			var shade := rng.randf_range(0.62, 0.86)
			var tint := Color(shade, shade * rng.randf_range(0.95, 1.02), shade * rng.randf_range(0.96, 1.06))
			items.append([xf, tint])
	mm.instance_count = items.size()
	for i in range(items.size()):
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DistantSkyline"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)

static func _skyline_window_texture(glow: bool = false) -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	img.fill(Color.BLACK if glow else Color(1, 1, 1))
	for y in range(8, 26):
		for x in range(6, 26):
			if glow:
				img.set_pixel(x, y, Color(1, 1, 1) if (x + y * 7) % 3 != 0 else Color.BLACK)
			else:
				img.set_pixel(x, y, Color(0.42, 0.50, 0.60))
	return ImageTexture.create_from_image(img)

static func spawn_bus_stop(parent: Node3D, pos: Vector3) -> void:
	var s := Node3D.new()
	s.position = pos
	parent.add_child(s)

	var metal_mat := _mat(Color(0.18, 0.22, 0.28), 0.4, 0.6)
	var roof_mat := _mat(Color(0.08, 0.45, 0.85), 0.35)
	var glass_mat := _mat(Color(0.75, 0.88, 0.96, 0.45), 0.1)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_box(s, Vector3(0, 2.55, 0), Vector3(1.6, 0.14, 4.6), roof_mat)
	_box(s, Vector3(0.65, 1.25, 0), Vector3(0.08, 2.5, 4.4), glass_mat)
	_box(s, Vector3(0.65, 1.25, -2.2), Vector3(0.12, 2.5, 0.12), metal_mat)
	_box(s, Vector3(0.65, 1.25, 2.2), Vector3(0.12, 2.5, 0.12), metal_mat)
	_box(s, Vector3(0.25, 0.48, 0), Vector3(0.5, 0.1, 3.4), _mat(Color(0.55, 0.35, 0.18), 0.8))

# 3 вида деревьев (0: Тополь, 1: Дуб/Яблоня, 2: Тянь-Шанская ель) с палитрой 4 сезонов!
static func _spawn_tree(parent: Node3D, pos: Vector3, tree_kind: int) -> void:
	var t := Node3D.new()
	t.position = pos
	parent.add_child(t)

	var trunk_mat := _mat(Color(0.34, 0.25, 0.18), 0.9)
	var leaf_col := _season_leaf_color(tree_kind)
	var leaf_mat := _mat(leaf_col, 0.9)

	_cyl(t, Vector3(0, 1.6, 0), 0.16, 0.24, 3.2, trunk_mat)
	_add_box_collision(t, Transform3D(Basis(), Vector3(0, 1.6, 0)), Vector3(0.45, 3.2, 0.45))
	# v8.1: кроны из нескольких сфер вместо одного куба/конуса — выглядят живее
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 73.0 + pos.z * 31.0)) + tree_kind
	if tree_kind == 0:
		# Пирамидальный тополь — высокий и узкий
		for i in range(4):
			_sphere(t, Vector3(rng.randf_range(-0.25, 0.25), 3.6 + i * 1.25, rng.randf_range(-0.25, 0.25)), Vector3(1.25 - i * 0.18, 1.6, 1.25 - i * 0.18), leaf_mat)
	elif tree_kind == 2:
		# Тянь-Шанская ель (вечнозеленая, зимой припорошена снегом)
		_cyl(t, Vector3(0, 3.0, 0), 0.4, 2.0, 2.6, leaf_mat)
		_cyl(t, Vector3(0, 4.6, 0), 0.25, 1.5, 2.4, leaf_mat)
		_cyl(t, Vector3(0, 6.0, 0), 0.02, 0.95, 2.0, leaf_mat)
	else:
		_sphere(t, Vector3(0, 4.4, 0), Vector3(2.0, 1.7, 2.0), leaf_mat)
		for i in range(4):
			var ang := TAU * float(i) / 4.0 + rng.randf() * 0.8
			_sphere(t, Vector3(cos(ang) * 1.1, 4.0 + rng.randf_range(-0.3, 0.5), sin(ang) * 1.1), Vector3(1.3, 1.1, 1.3), leaf_mat)

static func _sphere(parent: Node3D, pos: Vector3, radii: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = m
	mi.mesh = sm
	mi.position = pos
	mi.scale = radii
	parent.add_child(mi)

static func _season_ground_color() -> Color:
	if GameSettings.is_winter_season():
		return Color(0.88, 0.91, 0.96)
	match GameSettings.season_mode:
		GameSettings.SeasonMode.SPRING: return Color(0.28, 0.48, 0.24)
		GameSettings.SeasonMode.AUTUMN: return Color(0.52, 0.44, 0.22)
		_: return Color(0.22, 0.38, 0.20)

static func _season_leaf_color(tree_kind: int) -> Color:
	if tree_kind == 2: # Ель
		return Color(0.72, 0.84, 0.82) if GameSettings.is_winter_season() else Color(0.10, 0.34, 0.20)
	if GameSettings.is_winter_season():
		return Color(0.86, 0.90, 0.95)
	match GameSettings.season_mode:
		GameSettings.SeasonMode.SPRING:
			return Color(0.95, 0.78, 0.84) if tree_kind == 1 else Color(0.26, 0.58, 0.24) # Яблоневый цвет Алматы!
		GameSettings.SeasonMode.AUTUMN:
			return Color(0.90, 0.54, 0.12) if tree_kind == 1 else Color(0.86, 0.72, 0.14)
		_:
			return Color(0.16, 0.42, 0.18) if tree_kind == 0 else Color(0.22, 0.50, 0.20)

static func _mat(c: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	if metal < 0.01 and rough >= 0.7:
		return VisualMaterials.wall(c, rough, metal)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func _window_mat(day_col: Color, night_glow: Color, energy: float = 1.15) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if GameSettings.is_dark_time():
		m.albedo_color = night_glow
		m.emission_enabled = true
		m.emission = night_glow
		m.emission_energy_multiplier = energy
		m.roughness = 0.25
	else:
		m.albedo_color = day_col
		m.roughness = 0.22
		m.metallic = 0.45
	return m

static func _box(parent: Node3D, pos: Vector3, sz: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	# v8.1.3: здания и крупные объекты твёрдые — сквозь них больше нельзя проехать
	if sz.x >= 1.0 and sz.z >= 1.0 and sz.y >= 1.2:
		_add_box_collision(parent, Transform3D(Basis(), pos), sz)

# Добавляет коллизию к ближайшему физическому телу-предку (учитывая смещения промежуточных узлов)
static func _add_box_collision(parent: Node3D, local_xf: Transform3D, sz: Vector3) -> void:
	var xf := local_xf
	var node: Node = parent
	while node and not (node is CollisionObject3D):
		if node is Node3D:
			xf = (node as Node3D).transform * xf
		node = node.get_parent()
	if not node:
		return
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	cs.shape = shape
	cs.transform = xf
	node.add_child(cs)

static func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)
