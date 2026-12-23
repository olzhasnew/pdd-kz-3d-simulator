class_name AlmatyArchitectureFactory
extends RefCounted

enum BlockDistrict {
	GOLDEN_SQUARE_STALINKA, # Сталинки + витрины магазинов/аптек/кофеен + Школа №25
	HOTEL_KAZAKHSTAN_DOSTYK,# Гостиница «Казахстан» + ТРЦ + стеклянные башни
	SOVIET_MICRODISTRICT,   # Советские 5- и 9-этажки + дворовые магазины + АЗС
	MODERN_BUSINESS_ALMATY, # Современные БЦ/ЖК + Банк + СпецЦОН + сквер
	PANFILOV_PARK,          # Парк 28 гвардейцев-панфиловцев с Вознесенским собором
	CLASSIC_QUARTER,        # Старый центр: четыре сталинки разных цветов
	OPERA                   # Театр оперы и балета имени Абая, рядом школа и сталинка
}

static func build_almaty_block(parent: Node3D, center: Vector3, size_x: float, size_z: float, district: BlockDistrict, yaw_deg: float = 0.0) -> void:
	var root := StaticBody3D.new()
	root.name = "AlmatyBlock_%d" % int(district)
	root.position = center
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	block_base(root, size_x, size_z)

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

		BlockDistrict.CLASSIC_QUARTER:
			var walls := [Color(0.87, 0.74, 0.55), Color(0.84, 0.66, 0.55), Color(0.90, 0.86, 0.74), Color(0.72, 0.77, 0.70), Color(0.78, 0.70, 0.72)]
			var signs := [Color(0.14, 0.62, 0.34), Color(0.56, 0.32, 0.14), Color(0.18, 0.54, 0.84), Color(0.88, 0.24, 0.18)]
			var k := int(absf(center.x + center.z * 3.0)) / 5
			_build_stalinka(root, Vector3(-17, 0, -18), 26.0, 13.0, 13.5, walls[k % 5], signs[k % 4])
			_build_stalinka(root, Vector3(18, 0, -18), 24.0, 13.0, 12.0, walls[(k + 1) % 5], signs[(k + 1) % 4])
			_build_stalinka(root, Vector3(-17, 0, 18), 24.0, 13.0, 12.0, walls[(k + 2) % 5], signs[(k + 2) % 4])
			_build_stalinka(root, Vector3(18, 0, 18), 26.0, 13.0, 14.5, walls[(k + 3) % 5], signs[(k + 3) % 4])
			_spawn_tree(root, Vector3(0, 0.1, 0), 1)

		BlockDistrict.OPERA:
			_build_stalinka(root, Vector3(-18, 0, -17), 24.0, 14.0, 13.5, Color(0.85, 0.72, 0.52), Color(0.14, 0.62, 0.34))
			_build_school_building(root, Vector3(17, 0, -16))
			HistoricLandmarks.opera(root, Vector3(0, 0, 11))

		BlockDistrict.PANFILOV_PARK:
			LandmarkFactory.panfilov_park(root, size_x, size_z)

	# Аллеи деревьев (тополь, клен/дуб, ель), скамейки, урны и ситилайты вдоль тротуаров
	var tree_offsets := [-26.0, -10.0, 10.0, 26.0]
	for idx in range(tree_offsets.size()):
		var offset: float = tree_offsets[idx]
		if district != BlockDistrict.PANFILOV_PARK or offset > 0.0: # буквы «АЛМАТЫ» не заслоняем
			_spawn_tree(root, Vector3(offset, 0.1, -size_z * 0.44), idx % 3)
		if district != BlockDistrict.OPERA or absf(offset) > 20.0: # фасад оперы виден с проспекта
			_spawn_tree(root, Vector3(offset, 0.1, size_z * 0.44), (idx + 1) % 3)

	if district != BlockDistrict.PANFILOV_PARK and district != BlockDistrict.OPERA:
		CityDetailFactory.block_courtyard(root, size_x, size_z, district != BlockDistrict.HOTEL_KAZAKHSTAN_DOSTYK)

	_spawn_street_furniture(root, Vector3(0.0, 0.12, -size_z * 0.45), 0.0)
	_spawn_street_furniture(root, Vector3(0.0, 0.12, size_z * 0.45), 180.0)
	_spawn_street_furniture(root, Vector3(-size_x * 0.45, 0.12, 0.0), 90.0)
	_spawn_street_furniture(root, Vector3(size_x * 0.45, 0.12, 0.0), -90.0)
	AtmosphereFactory.scatter_grass(root, size_x * 0.5 - 4.6, -(size_z * 0.5 - 4.6), size_z * 0.5 - 4.6, 700)

# Газон квартала и тротуары по четырём сторонам
static func block_base(root: Node3D, size_x: float, size_z: float) -> void:
	var is_winter := GameSettings.is_winter_season()
	var ground_col := _season_ground_color()
	_box(root, Vector3(0, 0.04, 0), Vector3(size_x, 0.12, size_z), VisualMaterials.grass(ground_col))
	_add_box_collision(root, Transform3D(Basis(), Vector3(0, 0.04, 0)), Vector3(size_x, 0.12, size_z))

	var walk_m := VisualMaterials.paving(is_winter)
	_box(root, Vector3(0, 0.08, -size_z * 0.47), Vector3(size_x, 0.06, 4.2), walk_m)
	_box(root, Vector3(0, 0.08, size_z * 0.47), Vector3(size_x, 0.06, 4.2), walk_m)
	_box(root, Vector3(-size_x * 0.47, 0.08, 0), Vector3(4.2, 0.06, size_z), walk_m)
	_box(root, Vector3(size_x * 0.47, 0.08, 0), Vector3(4.2, 0.06, size_z), walk_m)

const FACES := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]

# Сталинка: рустованный цоколь, высокие окна с наличниками, пилястры, балконы, карниз с сухариками, вальмовая крыша
static func _build_stalinka(parent: Node3D, pos: Vector3, w: float, d: float, h: float, wall_col: Color, shop_sign_col: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var hq := VisualMaterials._is_hq()
	var wall_mat := _mat(wall_col, 0.85)
	var trim_mat := _mat(Color(0.94, 0.92, 0.87), 0.75)
	var base_mat := _mat(wall_col.darkened(0.30), 0.9)
	var roof_mat := _mat(Color(0.92, 0.95, 0.98) if GameSettings.is_winter_season() else Color(0.42, 0.20, 0.16), 0.8)

	_box(b, Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall_mat)
	CityDetailFactory._thin(b, Vector3(0, 0.45, 0), Vector3(w + 0.24, 0.9, d + 0.24), base_mat)
	# руст первого этажа и пояса
	for k in range(4):
		CityDetailFactory._thin(b, Vector3(0, 1.35 + 0.62 * k, 0), Vector3(w + 0.10, 0.50, d + 0.10), wall_mat)
	CityDetailFactory._thin(b, Vector3(0, 3.72, 0), Vector3(w + 0.36, 0.22, d + 0.36), trim_mat)
	CityDetailFactory._thin(b, Vector3(0, h - 0.55, 0), Vector3(w + 0.24, 0.16, d + 0.24), trim_mat)
	_box(b, Vector3(0, h + 0.08, 0), Vector3(w + 1.0, 0.36, d + 1.0), trim_mat)
	_hip_roof(b, w + 0.9, d + 0.9, h + 0.26, 2.3, roof_mat)

	_add_ground_floor_shop(b, w * 0.65, d * 0.5, shop_sign_col)

	var floors := maxi(2, int((h - 4.0) / 3.1))
	var fk := FacadeKit.new()
	var idx := int(absf(pos.x * 3.0 + pos.z)) # чтобы дома отличались шторами
	for n in FACES:
		var along: float = w if n.z != 0.0 else d
		var out: float = (d if n.z != 0.0 else w) * 0.5
		var cols := maxi(2, int(along / 3.4))
		var r := Vector3.UP.cross(n)
		for c in range(cols):
			var off := -along * 0.5 + along * (float(c) + 0.5) / float(cols)
			for fl in range(floors):
				var wy := 5.45 + float(fl) * 3.1
				idx += 5
				var kind := FacadeKit.WIN_TALL if fl == 0 else idx % 4
				var wc := r * off + Vector3(0, wy, 0)
				fk.cell(wc + n * (out + 0.03), 1.45, 2.0, n, kind)
				_on_wall(b, wc + Vector3(0, -1.08, 0) + n * (out + 0.10), Vector3(1.85, 0.12, 0.24), n, trim_mat)
				if fl == 0:
					_on_wall(b, wc + Vector3(0, 1.16, 0) + n * (out + 0.12), Vector3(1.95, 0.16, 0.28), n, trim_mat)
				if hq:
					for sx in [-0.83, 0.83]:
						_on_wall(b, wc + r * sx + n * (out + 0.05), Vector3(0.16, 2.1, 0.10), n, trim_mat)
				# балконы с балясинами через окно на фасаде
				if n.z > 0.0 and fl > 0 and c % 3 == 1:
					_balcony(b, wc + Vector3(0, -1.10, 0) + n * out, 2.5, n, trim_mat, hq)
			if n.z < 0.0 or absf(n.x) > 0.0:
				if not (n.z < 0.0 and absf(absf(off) - w * 0.28) < 1.9):
					idx += 3
					fk.cell(r * off + Vector3(0, 2.15, 0) + n * (out + 0.07), 1.4, 1.7, n, idx % 4)
			if hq and c > 0 and n.z != 0.0:
				# пилястры между окнами
				_on_wall(b, r * (off - along / float(cols) * 0.5) + Vector3(0, (h + 3.2) * 0.5, 0) + n * (out + 0.05), Vector3(0.42, h - 4.2, 0.12), n, wall_mat)
		if hq:
			var den := int(along / 0.8)
			for k in range(den):
				_on_wall(b, r * (-along * 0.5 + along * (float(k) + 0.5) / den) + Vector3(0, h - 0.24, 0) + n * (out + 0.20), Vector3(0.28, 0.24, 0.32), n, trim_mat)
	fk.commit(b, FacadeKit.windows_mat())
	# углы с рустом
	if hq:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				for k in range(int((h - 4.0) / 0.62)):
					var q := 0.75 if k % 2 == 0 else 0.5
					CityDetailFactory._thin(b, Vector3(sx * (w * 0.5 - q * 0.5 + 0.05), 4.15 + 0.62 * k, sz * (d * 0.5 - q * 0.5 + 0.05)), Vector3(q, 0.52, q), trim_mat)
	# слуховые окна и трубы
	for sx in [-w * 0.25, w * 0.25]:
		CityDetailFactory._thin(b, Vector3(sx, h + 1.15, d * 0.32), Vector3(1.4, 1.2, 1.8), wall_mat)
		CityDetailFactory._thin(b, Vector3(sx, h + 1.82, d * 0.32), Vector3(1.8, 0.14, 2.2), roof_mat)
		CityDetailFactory._thin(b, Vector3(sx * 0.6, h + 2.5, -d * 0.10), Vector3(0.7, 1.6, 0.7), _mat(Color(0.55, 0.32, 0.25), 0.9))
	for ex in [-w * 0.28, w * 0.28]:
		CityDetailFactory.entrance(b, ex, -d * 0.5)

# Деталь на стене с нормалью n: размеры заданы как (вдоль стены, вверх, наружу)
static func _on_wall(b: Node3D, c: Vector3, sz: Vector3, n: Vector3, m: Material) -> void:
	CityDetailFactory._thin(b, c, sz if n.z != 0.0 else Vector3(sz.z, sz.y, sz.x), m)

static func _balcony(b: Node3D, c: Vector3, w: float, n: Vector3, m: Material, rails: bool) -> void:
	_on_wall(b, c + n * 0.5, Vector3(w, 0.16, 1.05), n, m)
	_on_wall(b, c + n * 0.98 + Vector3(0, 0.98, 0), Vector3(w, 0.10, 0.12), n, m)
	var r := Vector3.UP.cross(n)
	if rails:
		for k in range(9):
			_on_wall(b, c + n * 0.98 + r * (-w * 0.5 + 0.12 + (w - 0.24) * k / 8.0) + Vector3(0, 0.52, 0), Vector3(0.11, 0.84, 0.09), n, m)
		for sx in [-0.5, 0.5]:
			_on_wall(b, c + n * 0.5 + r * sx * (w - 0.12) + Vector3(0, 0.52, 0), Vector3(0.09, 0.9, 0.95), n, m)
	else:
		_on_wall(b, c + n * 0.98 + Vector3(0, 0.5, 0), Vector3(w, 0.8, 0.08), n, m)

static func _hip_roof(b: Node3D, w: float, d: float, y: float, rise: float, m: Material) -> void:
	var hx := w * 0.5
	var hz := d * 0.5
	var ridge := maxf(hx - hz, 0.5)
	var c := [Vector3(-hx, y, hz), Vector3(hx, y, hz), Vector3(hx, y, -hz), Vector3(-hx, y, -hz)]
	var r0 := Vector3(-ridge, y + rise, 0)
	var r1 := Vector3(ridge, y + rise, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in [[c[0], c[1], r1], [c[0], r1, r0], [c[2], c[3], r0], [c[2], r0, r1], [c[1], c[2], r1], [c[3], c[0], r0]]:
		var nn: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
		if nn.y < 0.0:
			nn = -nn
		VehicleModelFactory._tri(st, t[0], t[1], t[2], nn, nn, nn)
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	b.add_child(mi)

# Панельный дом: трёхстворчатые окна, часть балконов застеклена, швы панелей, мурал на торце девятиэтажек
static func _build_panelka(parent: Node3D, pos: Vector3, w: float, d: float, floors: int, wall_col: Color, shop_sign_col: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var hq := VisualMaterials._is_hq()
	var h := float(floors) * 3.0 + 1.5
	var wall_mat := _mat(wall_col, 0.9)
	var roof_mat := _mat(Color(0.92, 0.95, 0.98) if GameSettings.is_winter_season() else Color(0.42, 0.44, 0.46), 0.85)
	var idx := int(absf(pos.x * 5.0 + pos.z * 3.0))
	var accents := [Color(0.80, 0.52, 0.34), Color(0.36, 0.56, 0.66), Color(0.62, 0.68, 0.42), Color(0.80, 0.68, 0.42)]
	var accent_mat := _mat(accents[idx % 4], 0.85)
	var rail_mat := _mat(Color(0.80, 0.81, 0.80), 0.85)

	_box(b, Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall_mat)
	_box(b, Vector3(0, h + 0.2, 0), Vector3(w + 0.3, 0.4, d + 0.3), roof_mat)
	CityDetailFactory._thin(b, Vector3(0, 0.4, 0), Vector3(w + 0.16, 0.8, d + 0.16), _mat(Color(0.45, 0.45, 0.46), 0.9))

	_add_ground_floor_shop(b, w * 0.55, d * 0.5, shop_sign_col)

	var fk := FacadeKit.new()
	var n_ent := maxi(1, int(w / 12.0))
	for n in FACES:
		var along: float = w if n.z != 0.0 else d
		var out: float = (d if n.z != 0.0 else w) * 0.5
		var r := Vector3.UP.cross(n)
		var mural: bool = floors >= 9 and n.x > 0.0
		if mural:
			var mk := FacadeKit.new()
			mk.quad(Vector3(0, h * 0.52, 0) + n * (out + 0.04), minf(along - 1.5, 10.0), h * 0.80, n, Rect2(0, 0, 1, 1))
			mk.commit(b, FacadeKit.picture_mat("mural", FacadeKit.MURAL))
			continue
		var cols := maxi(2, int(along / 3.6))
		for c in range(cols):
			var off := -along * 0.5 + along * (float(c) + 0.5) / float(cols)
			var loggia: bool = n.z > 0.0 and c % 2 == 0
			for fl in range(0 if n.z < 0.0 else 1, floors):
				var wc := r * off + Vector3(0, 2.75 + float(fl) * 3.0, 0)
				idx += 7
				if fl == 0:
					var near_door := false
					for i in range(n_ent):
						if absf(off + (-w * 0.5 + w * (float(i) + 0.5) / float(n_ent))) < 2.2:
							near_door = true
					if not near_door:
						fk.cell(wc + Vector3(0, -0.55, 0) + n * (out + 0.09), 1.9, 1.45, n, 4 + idx % 2)
					continue
				if loggia:
					# балкон: плита и ограждение; каждый второй застеклён
					var glazed := idx % 3 != 0
					_on_wall(b, wc + Vector3(0, -1.0, 0) + n * (out + 0.5), Vector3(2.9, 0.14, 1.0), n, rail_mat)
					_on_wall(b, wc + Vector3(0, -0.45, 0) + n * (out + 0.96), Vector3(2.9, 1.0, 0.07), n, accent_mat if (fl + c / 2) % 2 == 0 else rail_mat)
					for sx in [-1.43, 1.43]:
						_on_wall(b, wc + r * sx + Vector3(0, -0.45, 0) + n * (out + 0.5), Vector3(0.06, 1.0, 0.95), n, rail_mat)
					fk.cell(wc + n * (out + 0.04), 2.5, 1.9, n, 5)
					if glazed:
						fk.cell(wc + Vector3(0, 0.62, 0) + n * (out + 1.0), 2.86, 1.18, n, FacadeKit.LOGGIA)
						for sx in [-1.0, 1.0]:
							fk.cell(wc + r * sx * 1.46 + Vector3(0, 0.62, 0) + n * (out + 0.5), 0.95, 1.18, r * sx, FacadeKit.LOGGIA)
						_on_wall(b, wc + Vector3(0, 1.24, 0) + n * (out + 0.5), Vector3(2.95, 0.06, 1.05), n, rail_mat)
				else:
					fk.cell(wc + n * (out + 0.04), 2.1, 1.55, n, [4, 5, 6, 4, 0, 2][idx % 6])
					_on_wall(b, wc + Vector3(0, -0.84, 0) + n * (out + 0.09), Vector3(2.25, 0.07, 0.2), n, rail_mat)
			# вертикальные швы панелей
			if hq and c > 0:
				_on_wall(b, r * (off - along / float(cols) * 0.5) + Vector3(0, h * 0.5 + 0.5, 0) + n * (out + 0.015), Vector3(0.05, h - 1.4, 0.04), n, _mat(wall_col.darkened(0.22), 0.9))
	fk.commit(b, FacadeKit.windows_mat())
	if hq:
		var seam_m := _mat(wall_col.darkened(0.22), 0.9)
		for fl in range(1, floors + 1):
			CityDetailFactory._thin(b, Vector3(0, 1.3 + float(fl) * 3.0, 0), Vector3(w + 0.05, 0.05, d + 0.05), seam_m)
	CityDetailFactory.roof_details(b, w + 0.2, d + 0.2, h + 0.4, true)
	for i in range(n_ent):
		var ex := -w * 0.5 + w * (float(i) + 0.5) / float(n_ent)
		CityDetailFactory.entrance(b, ex, -d * 0.5)
		# окна лестничной клетки над подъездом выделены цветной полосой
		CityDetailFactory._thin(b, Vector3(ex, h * 0.5 + 1.6, -d * 0.5 - 0.02), Vector3(2.6, h - 3.6, 0.05), accent_mat)

# Школа Алматы (светлый фасад, широкий вход, вывеска и школьный двор)
static func _build_school_building(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var wall_m := _mat(Color(0.94, 0.88, 0.72), 0.82)
	var accent_m := _mat(Color(0.14, 0.48, 0.82), 0.6)

	_box(b, Vector3(0, 5.5, 0), Vector3(24.0, 11.0, 14.0), wall_m)
	_box(b, Vector3(0, 11.4, 0), Vector3(24.6, 0.8, 14.6), accent_m)
	# Крыльцо и вывеска «МЕКТЕП / ШКОЛА»
	_box(b, Vector3(0, 1.8, -7.8), Vector3(6.5, 3.6, 2.0), accent_m)
	var sign_m := _mat(Color(0.12, 0.56, 0.92))
	sign_m.emission_enabled = true
	sign_m.emission = Color(0.12, 0.56, 0.92)
	sign_m.emission_energy_multiplier = 1.4
	_box(b, Vector3(0, 4.35, -7.2), Vector3(9.4, 1.1, 0.25), sign_m)
	VehicleModelFactory.add_text(b, "МЕКТЕП · ШКОЛА № 25", Vector3(0, 4.35, -7.34), 180.0, 0.62, _mat(Color(0.98, 0.98, 0.98), 0.5))
	var fk := FacadeKit.new()
	for fl in range(3):
		var wy := 2.6 + 3.1 * fl
		for k in range(8):
			var wx := -10.4 + 2.97 * k
			if not (fl < 2 and absf(wx) < 4.8):
				fk.cell(Vector3(wx, wy, -7.04), 2.3, 1.9, Vector3(0, 0, -1), 4 + (k + fl) % 2)
			fk.cell(Vector3(wx, wy, 7.04), 2.3, 1.9, Vector3(0, 0, 1), 4 + (k * 2 + fl) % 2)
		for k in range(4):
			for sx in [-1.0, 1.0]:
				fk.cell(Vector3(sx * 12.04, wy, -5.2 + 3.45 * k), 2.3, 1.9, Vector3(sx, 0, 0), 4 + (k + fl) % 2)
		CityDetailFactory._thin(b, Vector3(0, wy - 1.05, 0), Vector3(24.12, 0.1, 14.12), accent_m)
	for sx in [-1.25, 1.25]:
		fk.cell(Vector3(sx, 1.45, -8.82), 2.3, 2.7, Vector3(0, 0, -1), FacadeKit.DOOR_GLASS)
	fk.commit(b, FacadeKit.windows_mat())
	# ступени крыльца
	for k in range(3):
		CityDetailFactory._thin(b, Vector3(0, 0.08 + 0.10 * k, -9.9 + 0.32 * k), Vector3(7.4, 0.2, 1.5), _mat(Color(0.66, 0.65, 0.62), 0.9))
	CityDetailFactory.roof_details(b, 24.0, 14.0, 11.8, false)
	# Флагшток с флагом РК у школы
	_cyl(b, Vector3(-10.5, 4.0, -9.5), 0.06, 0.08, 8.0, _mat(Color(0.8, 0.82, 0.85), 0.4, 0.6))
	var flag_m := _mat(Color(0.0, 0.69, 0.79), 0.6)
	_box(b, Vector3(-9.6, 7.3, -9.5), Vector3(1.8, 1.0, 0.04), flag_m)
	for side in [-1.0, 1.0]:
		# солнце на флаге
		var sun := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 0.2
		sc.bottom_radius = 0.2
		sc.height = 0.012
		sc.radial_segments = 16
		sc.material = _mat(Color(0.99, 0.82, 0.20), 0.6)
		sun.mesh = sc
		sun.position = Vector3(-9.6, 7.33, -9.5 + side * 0.026)
		sun.rotation_degrees.x = 90.0
		b.add_child(sun)

# Торговый центр (ТРЦ) со стеклянным атриумом и подсветкой
static func _build_mall_trc(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var facade_m := _mat(Color(0.84, 0.86, 0.89), 0.5)
	var neon_m := _mat(Color(0.95, 0.32, 0.16))
	neon_m.emission_enabled = true
	neon_m.emission = Color(0.98, 0.38, 0.14)
	neon_m.emission_energy_multiplier = 2.4 if GameSettings.is_dark_time() else 0.9

	_box(b, Vector3(0, 7.0, 0), Vector3(26.0, 14.0, 18.0), facade_m)
	_box(b, Vector3(0, 7.5, -9.0), Vector3(16.6, 11.9, 0.3), _mat(Color(0.3, 0.32, 0.36), 0.5, 0.4))
	var glass_k := FacadeKit.new()
	glass_k.quad(Vector3(0, 7.9, -9.17), 16.0, 9.6, Vector3(0, 0, -1), Rect2(0, 0, 0.75, 0.5))
	for sx in [-1.0, 1.0]:
		glass_k.quad(Vector3(sx * 13.03, 9.5, 0), 14.0, 5.0, Vector3(sx, 0, 0), Rect2(0, 0, 0.75, 0.25))
	glass_k.quad(Vector3(0, 9.5, 9.03), 22.0, 5.0, Vector3(0, 0, 1), Rect2(0, 0, 1.0, 0.25))
	glass_k.commit(b, FacadeKit.tower_mat(Color(0.30, 0.52, 0.68)))
	var shops := FacadeKit.new()
	for k in range(6):
		shops.cell(Vector3(-6.6 + 2.64 * k, 1.65, -9.18), 2.4, 2.7, Vector3(0, 0, -1), FacadeKit.DOOR_GLASS if k in [2, 3] else [8, 11, 9, 11, 8, 9][k])
	for k in range(5):
		for sx in [-1.0, 1.0]:
			shops.cell(Vector3(sx * 13.03, 1.9, -6.4 + 3.2 * k), 2.8, 2.6, Vector3(sx, 0, 0), 8 + (k + int(sx) + 1) % 4)
	shops.commit(b, FacadeKit.windows_mat())
	# цветные панели фасада и вывеска
	for k in range(7):
		for sx in [-1.0, 1.0]:
			if VisualMaterials._is_hq():
				CityDetailFactory._thin(b, Vector3(sx * (9.0 + 0.55 * k), 6.0 + 1.1 * (k % 3), -9.06), Vector3(0.42, 7.0, 0.14), [neon_m, _mat(Color(0.95, 0.72, 0.20), 0.5), _mat(Color(0.55, 0.58, 0.62), 0.5)][k % 3])
	_box(b, Vector3(0, 14.7, -9.1), Vector3(18.0, 1.9, 0.4), neon_m)
	VehicleModelFactory.add_text(b, "САУДА ОРТАЛЫҒЫ", Vector3(0, 14.7, -9.32), 180.0, 1.05, _mat(Color(1, 1, 1), 0.5))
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
	# окна, цветной пояс и служебная дверь: магазин виден с улицы со всех сторон
	CityDetailFactory._thin(b, Vector3(0, 4.15, -5.5), Vector3(14.12, 0.5, 6.12), brand_m)
	CityDetailFactory._thin(b, Vector3(0, 0.25, -5.5), Vector3(14.1, 0.5, 6.1), _mat(Color(0.42, 0.44, 0.47), 0.9))
	var fk := FacadeKit.new()
	for k in range(4):
		if k != 1:
			fk.cell(Vector3(-5.1 + 3.4 * k, 2.4, -8.54), 2.3, 1.5, Vector3(0, 0, -1), 4 + k % 2)
	fk.cell(Vector3(-1.7, 1.5, -8.56), 1.5, 2.2, Vector3(0, 0, -1), FacadeKit.DOOR_WOOD)
	for sx in [-1.0, 1.0]:
		for z in [-7.0, -4.0]:
			fk.cell(Vector3(sx * 7.04, 2.3, z), 2.3, 1.9, Vector3(sx, 0, 0), FacadeKit.SHOP)
	fk.commit(b, FacadeKit.windows_mat())
	# Навес над колонками
	_box(b, Vector3(0, 5.2, 3.5), Vector3(16.0, 0.9, 9.5), brand_m)
	_box(b, Vector3(0, 5.7, 3.5), Vector3(16.2, 0.22, 9.7), yellow_m)
	for px in [-5.5, 5.5]:
		_box(b, Vector3(px, 2.6, 3.5), Vector3(0.55, 5.2, 0.55), shop_m)
		# Топливная колонка: островок, экран, пистолеты
		CityDetailFactory._thin(b, Vector3(px * 0.5, 0.2, 3.5), Vector3(1.5, 0.2, 3.2), _mat(Color(0.7, 0.7, 0.68), 0.9))
		_box(b, Vector3(px * 0.5, 1.15, 3.5), Vector3(0.8, 1.9, 0.6), yellow_m)
		for sz in [-1.0, 1.0]:
			CityDetailFactory._thin(b, Vector3(px * 0.5, 1.6, 3.5 + sz * 0.31), Vector3(0.6, 0.5, 0.02), _mat(Color(0.10, 0.13, 0.16), 0.3))
			for sx in [-0.24, 0.0, 0.24]:
				CityDetailFactory._thin(b, Vector3(px * 0.5 + sx, 0.95, 3.5 + sz * 0.33), Vector3(0.12, 0.42, 0.08), _mat(Color(0.08, 0.08, 0.09), 0.6))
	# Стела с ценами на бензин АИ-92 / АИ-95
	var pylon_m := _mat(Color(0.08, 0.56, 0.34))
	pylon_m.emission_enabled = GameSettings.is_dark_time()
	pylon_m.emission = Color(0.15, 0.72, 0.42)
	_box(b, Vector3(-10.5, 3.2, 7.5), Vector3(1.9, 6.4, 0.45), pylon_m)
	var white_m := _mat(Color(0.98, 0.98, 0.98), 0.5)
	for side in [-1.0, 1.0]:
		var yaw := 0.0 if side > 0.0 else 180.0
		VehicleModelFactory.add_text(b, "АЗС", Vector3(-10.5, 5.6, 7.5 + side * 0.235), yaw, 0.85, white_m)
		VehicleModelFactory.add_text(b, "АИ-92", Vector3(-10.5, 4.3, 7.5 + side * 0.235), yaw, 0.42, white_m)
		VehicleModelFactory.add_text(b, "АИ-95", Vector3(-10.5, 3.4, 7.5 + side * 0.235), yaw, 0.42, white_m)
		VehicleModelFactory.add_text(b, "ДТ", Vector3(-10.5, 2.5, 7.5 + side * 0.235), yaw, 0.42, white_m)
		VehicleModelFactory.add_text(b, "ЖАНАРМАЙ · АЗС", Vector3(0, 5.2, 3.5 + side * 4.77), yaw, 0.6, white_m)

# Вывеска и витрины по цвету магазина
static func _shop_kind(c: Color) -> Array:
	if c.is_equal_approx(Color(0.14, 0.62, 0.34)): return ["ДӘРІХАНА · АПТЕКА", 10]
	if c.is_equal_approx(Color(0.88, 0.24, 0.18)): return ["АЗЫҚ-ТҮЛІК", 8]
	if c.is_equal_approx(Color(0.56, 0.32, 0.14)): return ["КОФЕХАНА", 9]
	if c.is_equal_approx(Color(0.92, 0.56, 0.10)): return ["ДОНЕРХАНА", 9]
	if c.is_equal_approx(Color(0.18, 0.54, 0.84)): return ["КИІМ · ОДЕЖДА", 11]
	if c.is_equal_approx(Color(0.12, 0.42, 0.88)): return ["ХҚКО · ЦОН", 12]
	return ["ДҮКЕН · МАГАЗИН", 8]

static func _add_ground_floor_shop(parent: Node3D, width: float, z_face: float, sign_col: Color) -> void:
	var sign_m := _mat(sign_col, 0.35)
	sign_m.emission_enabled = true
	sign_m.emission = sign_col
	sign_m.emission_energy_multiplier = 1.6 if GameSettings.is_dark_time() else 0.25
	var s := 1.0 if z_face >= 0.0 else -1.0
	var n := Vector3(0, 0, s)
	var kind := _shop_kind(sign_col)
	var frame_m := _mat(Color(0.20, 0.22, 0.25), 0.6)

	_box(parent, Vector3(0, 1.55, z_face + s * 0.08), Vector3(width + 0.3, 2.9, 0.16), frame_m)
	var fk := FacadeKit.new()
	var panes := maxi(3, int(width / 2.3))
	for i in range(panes):
		var x := -width * 0.5 + width * (float(i) + 0.5) / float(panes)
		var door := i == panes / 2
		fk.cell(Vector3(x, 1.52, z_face + s * 0.175), width / panes - 0.12, 2.55, n, FacadeKit.DOOR_GLASS if door else int(kind[1]))
	fk.commit(parent, FacadeKit.windows_mat())
	# вывеска с настоящим текстом и маркиза
	CityDetailFactory._thin(parent, Vector3(0, 3.42, z_face + s * 0.24), Vector3(width + 0.6, 0.82, 0.26), sign_m)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1, 1, 1)
	glow.emission_enabled = true
	glow.emission = Color(1, 1, 1)
	glow.emission_energy_multiplier = 1.4 if GameSettings.is_dark_time() else 0.35
	VehicleModelFactory.add_text(parent, kind[0], Vector3(0, 3.42, z_face + s * 0.385), 0.0 if s > 0.0 else 180.0, 0.56, glow)
	var stripes := 10
	for i in range(stripes):
		var aw := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3((width + 0.4) / stripes, 0.05, 1.15)
		bm.material = _mat(sign_col if i % 2 == 0 else Color(0.95, 0.94, 0.90), 0.8)
		aw.mesh = bm
		aw.position = Vector3(-(width + 0.4) * 0.5 + (width + 0.4) * (float(i) + 0.5) / stripes, 2.83, z_face + s * 0.70)
		aw.rotation_degrees.x = s * 18.0
		parent.add_child(aw)
	CityDetailFactory._thin(parent, Vector3(0, 0.10, z_face + s * 0.8), Vector3(width + 1.0, 0.2, 1.4), _mat(Color(0.66, 0.65, 0.62), 0.9))

static func _spawn_street_furniture(parent: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var f := Node3D.new()
	f.position = pos
	f.rotation_degrees.y = yaw_deg
	parent.add_child(f)

	# Скамейка из реек на чугунных ножках + урна
	var wood_m := _mat(Color(0.56, 0.34, 0.16), 0.8)
	var metal_m := _mat(Color(0.20, 0.22, 0.25), 0.5, 0.5)
	for k in range(4):
		CityDetailFactory._thin(f, Vector3(-2.4, 0.46, -0.20 + 0.13 * k), Vector3(2.0, 0.045, 0.10), wood_m)
	for k in range(3):
		var slat := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.0, 0.10, 0.035)
		bm.material = wood_m
		slat.mesh = bm
		slat.position = Vector3(-2.4, 0.62 + 0.14 * k, 0.27 + 0.035 * k)
		slat.rotation_degrees.x = 14.0
		f.add_child(slat)
	for sx in [-3.2, -1.6]:
		CityDetailFactory._thin(f, Vector3(sx, 0.24, 0.0), Vector3(0.06, 0.42, 0.44), metal_m)
		CityDetailFactory._thin(f, Vector3(sx, 0.68, 0.30), Vector3(0.05, 0.52, 0.05), metal_m)
	_cyl(f, Vector3(-0.9, 0.38, 0), 0.22, 0.18, 0.62, metal_m)
	_cyl(f, Vector3(-0.9, 0.70, 0), 0.235, 0.235, 0.05, _mat(Color(0.55, 0.57, 0.6), 0.5))

	# Ситилайт с афишей
	_box(f, Vector3(3.2, 1.5, 0), Vector3(1.4, 2.2, 0.18), metal_m)
	CityDetailFactory._thin(f, Vector3(3.2, 0.2, 0), Vector3(0.5, 0.5, 0.14), metal_m)
	var fk := FacadeKit.new()
	for s in [-1.0, 1.0]:
		fk.cell(Vector3(3.2, 1.5, s * 0.095), 1.24, 2.0, Vector3(0, 0, s), FacadeKit.POSTER)
	fk.commit(f, FacadeKit.windows_mat())

# Гостиница «Казахстан»: 26 этажей, овальный план, вертикальные рёбра и золотая корона
static func _build_hotel_kazakhstan(parent: Node3D, pos: Vector3) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var facade_mat := _mat(Color(0.90, 0.88, 0.83), 0.75)
	var gold_mat := _mat(Color(0.95, 0.74, 0.20), 0.32, 0.55)
	if GameSettings.is_dark_time():
		gold_mat.emission_enabled = true
		gold_mat.emission = Color(0.95, 0.70, 0.18)
		gold_mat.emission_energy_multiplier = 0.9
	var hq := VisualMaterials._is_hq()

	# стилобат с витринами, козырёк и вывеска
	_box(b, Vector3(0, 3.0, 0), Vector3(26.0, 6.0, 18.0), facade_mat)
	CityDetailFactory._thin(b, Vector3(0, 6.1, 0), Vector3(27.0, 0.5, 19.0), _mat(Color(0.72, 0.70, 0.66), 0.8))
	var gk := FacadeKit.new()
	for n in FACES:
		var along: float = 26.0 if n.z != 0.0 else 18.0
		var out: float = 9.03 if n.z != 0.0 else 13.03
		gk.quad(n * out + Vector3(0, 3.4, 0), along - 2.0, 3.6, n, Rect2(0, 0, 1.0 if n.z != 0.0 else 0.75, 0.125))
	gk.commit(b, FacadeKit.tower_mat(Color(0.36, 0.48, 0.55)))
	for sz in [-1.0, 1.0]:
		CityDetailFactory._thin(b, Vector3(0, 4.3, sz * 10.8), Vector3(11.0, 0.35, 3.8), facade_mat)
		for sx in [-4.6, 4.6]:
			_cyl(b, Vector3(sx, 2.1, sz * 12.0), 0.16, 0.16, 4.2, gold_mat)
		var dk := FacadeKit.new()
		for sx in [-1.2, 1.2]:
			dk.cell(Vector3(sx, 1.45, sz * 9.06), 2.2, 2.7, Vector3(0, 0, sz), FacadeKit.DOOR_GLASS)
		dk.commit(b, FacadeKit.windows_mat())
		VehicleModelFactory.add_text(b, "ҚАЗАҚСТАН", Vector3(0, 5.45, sz * 12.72 - sz * 3.5), 0.0 if sz > 0.0 else 180.0, 0.9, gold_mat, 0.1)

	# овальная башня: стекло лентой по обводу и бетонные рёбра
	var rx := 10.8
	var rz := 6.6
	var y0 := 6.3
	var y1 := 58.0
	var segs := 32
	var tk := FacadeKit.new()
	for k in range(segs):
		var a0 := TAU * float(k) / segs
		var a1 := TAU * float(k + 1) / segs
		var p0 := Vector3(cos(a0) * rx, 0, sin(a0) * rz)
		var p1 := Vector3(cos(a1) * rx, 0, sin(a1) * rz)
		var mid := (p0 + p1) * 0.5
		var nn := Vector3(p1.z - p0.z, 0, p0.x - p1.x).normalized()
		if nn.dot(mid) < 0.0:
			nn = -nn
		var u := float(k % 8) / 8.0
		tk.quad(mid + Vector3(0, (y0 + y1) * 0.5, 0), p0.distance_to(p1) + 0.02, y1 - y0, nn, Rect2(u, 0, 0.125, 26.0 / 8.0))
		if hq or k % 2 == 0:
			var rib := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.42 if hq else 0.6, y1 - y0 + 1.0, 0.75)
			bm.material = facade_mat
			rib.mesh = bm
			rib.position = Vector3(p0.x, (y0 + y1) * 0.5, p0.z)
			rib.rotation.y = atan2(p0.x / (rx * rx), p0.z / (rz * rz))
			b.add_child(rib)
	tk.commit(b, FacadeKit.tower_mat(Color(0.40, 0.50, 0.56)))
	_add_box_collision(b, Transform3D(Basis(), Vector3(0, 31.0, 0)), Vector3(20.0, 54.0, 12.0))
	var cap := FacadeKit.lathe(PackedVector2Array([Vector2(1.0, 0), Vector2(1.04, 0.0), Vector2(1.04, 1.4), Vector2(0.0, 1.4)]), 32, facade_mat)
	cap.scale = Vector3(rx, 1.0, rz)
	cap.position.y = y1
	b.add_child(cap)
	# корона: кольцо и 20 золотых лепестков, расходящихся кверху
	var ring := FacadeKit.lathe(PackedVector2Array([Vector2(0.86, 0), Vector2(0.92, 0.0), Vector2(0.96, 1.8), Vector2(0.88, 1.8)]), 32, gold_mat)
	ring.scale = Vector3(rx, 1.0, rz)
	ring.position.y = y1 + 1.4
	b.add_child(ring)
	for k in range(20):
		var a := TAU * (float(k) + 0.5) / 20.0
		var leaf := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(2.5, 5.6, 0.35)
		pm.material = gold_mat
		leaf.mesh = pm
		leaf.position = Vector3(cos(a) * rx * 0.98, y1 + 4.9, sin(a) * rz * 0.98)
		leaf.rotation = Vector3(0.26, atan2(cos(a) / rx, sin(a) / rz), 0)
		b.add_child(leaf)

static func _build_modern_glass_tower(parent: Node3D, pos: Vector3, w: float, d: float, h: float, glass_col: Color) -> void:
	var b := Node3D.new()
	b.position = pos
	parent.add_child(b)

	var frame_mat := _mat(Color(0.75, 0.78, 0.82), 0.5, 0.4)
	_box(b, Vector3(0, h * 0.5, 0), Vector3(w - 0.1, h, d - 0.1), _mat(glass_col.darkened(0.4), 0.5))
	# панели 3×4 м с разным отражением
	var fk := FacadeKit.new()
	for n in FACES:
		var along: float = w if n.z != 0.0 else d
		var out: float = (d if n.z != 0.0 else w) * 0.5
		var cols := roundf(along / 2.5)
		var shift := 0.125 * float(int(absf(pos.x + n.x * 3.0 + n.z * 5.0)) % 8)
		fk.quad(n * out + Vector3(0, h * 0.5, 0), along, h, n, Rect2(shift, shift, cols / 8.0, roundf(h / 4.0) / 8.0))
	fk.commit(b, FacadeKit.tower_mat(glass_col))
	var tall := h > 30.0
	var floor_y := 4.0
	while floor_y < h:
		CityDetailFactory._thin(b, Vector3(0, floor_y, 0), Vector3(w + 0.3, 0.28, d + 0.3), frame_mat)
		floor_y += 8.0 if tall else 4.0
	# угловые пилоны
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			CityDetailFactory._thin(b, Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5), Vector3(0.8, h, 0.8), frame_mat)
	if tall:
		# надстройка верхних этажей со шпилем
		_box(b, Vector3(0, h + 2.0, 0), Vector3(w * 0.62, 4.0, d * 0.62), frame_mat)
		var tk := FacadeKit.new()
		for n in FACES:
			var along: float = (w if n.z != 0.0 else d) * 0.62
			tk.quad(n * ((d if n.z != 0.0 else w) * 0.31 + 0.03) + Vector3(0, h + 2.0, 0), along - 0.8, 2.8, n, Rect2(0, 0, 0.5, 0.125))
		tk.commit(b, FacadeKit.tower_mat(glass_col))
		_cyl(b, Vector3(0, h + 8.0, 0), 0.06, 0.22, 8.0, frame_mat)
	# вход: стеклянный тамбур, козырёк, вывеска
	var ent := FacadeKit.new()
	_box(b, Vector3(0, 1.6, d * 0.5 + 1.1), Vector3(5.0, 3.2, 2.2), frame_mat)
	for sx in [-1.2, 1.2]:
		ent.cell(Vector3(sx, 1.5, d * 0.5 + 2.22), 2.2, 2.8, Vector3(0, 0, 1), FacadeKit.DOOR_GLASS)
	ent.commit(b, FacadeKit.windows_mat())
	CityDetailFactory._thin(b, Vector3(0, 3.4, d * 0.5 + 1.6), Vector3(7.0, 0.25, 3.4), frame_mat)
	VehicleModelFactory.add_text(b, "БИЗНЕС ОРТАЛЫҒЫ", Vector3(0, 3.85, d * 0.5 + 3.0), 0.0, 0.5, _mat(Color(0.95, 0.96, 0.98), 0.5), 0.06)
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
	pm.size = Vector2(2600.0, 2600.0)
	pm.material = VisualMaterials.grass(hill_col.darkened(0.1))
	ground.mesh = pm
	ground.position = Vector3(-95.0, -0.12, -90.0)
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
	# красно-белые секции антенны, остекление смотровой площадки, опоры у основания
	var red_mat := _mat(Color(0.78, 0.12, 0.12), 0.6)
	for k in range(4):
		_cyl(backdrop, tower_pos + Vector3(0, 78.0 + 8.0 * k, 0), 0.95 - 0.17 * k, 1.05 - 0.17 * k, 4.0, red_mat)
	_cyl(backdrop, tower_pos + Vector3(0, 54, 0), 5.95, 5.95, 1.6, _mat(Color(0.16, 0.26, 0.36), 0.2, 0.5))
	_cyl(backdrop, tower_pos + Vector3(0, 57, 0), 5.2, 5.9, 1.6, t_mat)
	for k in range(3):
		var a := TAU * float(k) / 3.0
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(1.4, 26.0, 1.4)
		lm.material = t_mat
		leg.mesh = lm
		leg.position = tower_pos + Vector3(cos(a) * 7.0, 11.0, sin(a) * 7.0)
		leg.rotation = Vector3(-sin(a) * 0.32, 0, cos(a) * 0.32)
		backdrop.add_child(leg)

static func _build_mountain_ridge(low_col: Color) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.seed = 1977
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 5
	var nx := 142
	var nz := 40
	var x0 := -920.0
	var x1 := 760.0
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
static func build_distant_skyline(parent: Node3D, center: Vector3, first_radius: float) -> void:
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
		mat.emission = Color(1.0, 0.80, 0.48)
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY # раньше цвет прибавлялся, и дома светились целиком
		mat.emission_energy_multiplier = 0.45
	box.material = mat
	mm.mesh = box
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var items: Array = []
	for ring in range(3):
		var radius := first_radius + ring * 75.0
		var count := 96 + ring * 20
		for i in range(count):
			var ang := TAU * float(i) / float(count) + rng.randf_range(-0.02, 0.02)
			var r := radius + rng.randf_range(-20.0, 20.0)
			var pos := center + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			# не закрываем Кок-Тобе и горы на юго-востоке
			if pos.z > 200.0 and pos.x > 60.0:
				continue
			# и не ставим дома внутри карты
			if pos.x > CityMap.MAP_MIN.x - 22.0 and pos.x < CityMap.MAP_MAX.x + 22.0 and pos.z > CityMap.MAP_MIN.y - 22.0 and pos.z < CityMap.MAP_MAX.y + 22.0:
				continue
			if pos.z > 270.0: # иначе дома торчат из склона гор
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
				img.set_pixel(x, y, Color(1, 1, 1) if (x / 7 + y / 6 * 2) % 3 == 0 else Color.BLACK)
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
	for sz in [-1.4, 0.0, 1.4]:
		CityDetailFactory._thin(s, Vector3(0.25, 0.24, sz), Vector3(0.4, 0.46, 0.06), metal_mat)
	# название остановки, афиша в торце, расписание
	CityDetailFactory._thin(s, Vector3(-0.78, 2.72, 0), Vector3(0.08, 0.42, 4.4), roof_mat)
	VehicleModelFactory.add_text(s, "АЯЛДАМА · ОСТАНОВКА", Vector3(-0.83, 2.72, 0), -90.0, 0.26, _mat(Color(1, 1, 1), 0.5))
	CityDetailFactory._thin(s, Vector3(0.0, 1.35, 2.24), Vector3(1.2, 1.9, 0.1), metal_mat)
	var fk := FacadeKit.new()
	for sz in [-1.0, 1.0]:
		fk.cell(Vector3(0.0, 1.35, 2.24 + sz * 0.056), 1.08, 1.75, Vector3(0, 0, sz), FacadeKit.POSTER)
	fk.commit(s, FacadeKit.windows_mat())
	CityDetailFactory._thin(s, Vector3(0.58, 1.5, -1.2), Vector3(0.03, 0.8, 0.6), _mat(Color(0.95, 0.96, 0.97), 0.5))
	for k in range(5):
		CityDetailFactory._thin(s, Vector3(0.56, 1.78 - 0.13 * k, -1.2), Vector3(0.02, 0.035, 0.46), _mat(Color(0.12, 0.25, 0.5), 0.5))

# 3 вида деревьев (0: Тополь, 1: Дуб/Яблоня, 2: Тянь-Шанская ель) с палитрой 4 сезонов!
static func _spawn_tree(parent: Node3D, pos: Vector3, tree_kind: int) -> void:
	var t := Node3D.new()
	t.position = pos
	parent.add_child(t)

	var trunk_mat := _mat(Color(0.34, 0.25, 0.18), 0.9)
	var leaf_mat := VisualMaterials.foliage(_season_leaf_color(tree_kind))

	_cyl8(t, Vector3(0, 1.6, 0), 0.13, 0.22, 3.2, trunk_mat)
	if tree_kind != 2 and not GameSettings.is_winter_season():
		_cyl8(t, Vector3(0, 0.5, 0), 0.215, 0.245, 1.0, _mat(Color(0.93, 0.93, 0.90), 0.9)) # побелка, как в городе весной
	_add_box_collision(t, Transform3D(Basis(), Vector3(0, 1.6, 0)), Vector3(0.45, 3.2, 0.45))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x * 73.0 + pos.z * 31.0)) + tree_kind
	# v8.10: кроны из бугристых комков листвы с пятнистой текстурой вместо гладких шаров
	if tree_kind == 0:
		# Пирамидальный тополь — высокий и узкий
		for i in range(5):
			var k := 1.0 - 0.17 * i
			_leaf_blob(t, Vector3(rng.randf_range(-0.2, 0.2), 3.0 + i * 1.25, rng.randf_range(-0.2, 0.2)), Vector3(1.25 * k, 1.5, 1.25 * k), leaf_mat, rng)
	elif tree_kind == 2:
		# Тянь-Шанская ель (вечнозеленая, зимой припорошена снегом)
		for i in range(6):
			var k := float(i) / 6.0
			_spruce_tier(t, 1.5 + 1.0 * i, lerpf(1.95, 0.45, k), 1.55, leaf_mat, rng.randf() * TAU)
	else:
		for i in range(3):
			var br := TAU * float(i) / 3.0 + rng.randf()
			var limb := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.05
			lm.bottom_radius = 0.10
			lm.height = 1.7
			lm.radial_segments = 6
			lm.rings = 1
			lm.material = trunk_mat
			limb.mesh = lm
			limb.position = Vector3(cos(br) * 0.45, 3.4, sin(br) * 0.45)
			limb.rotation = Vector3(sin(br) * 0.6, 0, -cos(br) * 0.6)
			t.add_child(limb)
		_leaf_blob(t, Vector3(0, 4.9, 0), Vector3(1.8, 1.35, 1.8), leaf_mat, rng)
		for i in range(5):
			var ang := TAU * float(i) / 5.0 + rng.randf() * 0.6
			_leaf_blob(t, Vector3(cos(ang) * 1.35, 4.1 + rng.randf_range(-0.25, 0.45), sin(ang) * 1.35), Vector3(1.15, 0.95, 1.15) * rng.randf_range(0.85, 1.1), leaf_mat, rng)

static var _core: SphereMesh = null
static var _cards: Array[ArrayMesh] = []

# Комок листвы: тёмная сердцевина и веточки-карточки с вырезанными листьями вокруг неё.
# Нормали смотрят от центра кроны, поэтому свет ложится мягко, как на настоящую крону.
static func _leaf_blob(parent: Node3D, pos: Vector3, radii: Vector3, m: StandardMaterial3D, rng: RandomNumberGenerator) -> void:
	if _core == null:
		_core = SphereMesh.new()
		_core.radius = 0.78
		_core.height = 1.56
		_core.radial_segments = 8
		_core.rings = 4
		var r := RandomNumberGenerator.new()
		r.seed = 7
		for v in range(3):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			# на телефоне карточек меньше, но они крупнее — крона такая же густая
			var count := 34 if VisualMaterials._is_hq() else 20
			var grow := 1.0 if VisualMaterials._is_hq() else 1.28
			for i in range(count):
				# равномерно по сфере (спираль Фибоначчи)
				var y := 1.0 - 2.0 * (float(i) + 0.5) / count
				var a := 2.39996 * i + v
				var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
				var face := (dir + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * 0.42).normalized()
				var side := face.cross(Vector3.UP if absf(face.y) < 0.9 else Vector3.RIGHT).normalized()
				side = side.rotated(face, r.randf() * TAU)
				var up := face.cross(side)
				var c := dir * r.randf_range(0.80, 0.98)
				var h := r.randf_range(0.40, 0.56) * grow
				var p := [c - side * h + up * h, c + side * h + up * h, c + side * h - up * h, c - side * h - up * h]
				if (p[1] - p[0]).cross(p[2] - p[0]).dot(face) > 0.0:
					p.reverse() # в Godot лицевая сторона — по часовой стрелке
				var t := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
				for k in [0, 1, 2, 0, 2, 3]:
					st.set_normal(((p[k] as Vector3) * 0.8 + Vector3(0, 0.35, 0)).normalized())
					st.set_uv(t[k])
					st.add_vertex(p[k])
			st.index()
			_cards.append(st.commit())
	var core := MeshInstance3D.new()
	core.mesh = _core
	core.set_surface_override_material(0, VisualMaterials.foliage(m.albedo_color.darkened(0.42)))
	var mi := MeshInstance3D.new()
	mi.mesh = _cards[rng.randi() % 3]
	mi.set_surface_override_material(0, VisualMaterials.leaves(m.albedo_color))
	for x in [core, mi]:
		x.position = pos
		x.scale = radii
		x.rotation.y = rng.randf() * TAU
		parent.add_child(x)

static var _tier_mesh: ArrayMesh = null

# Ярус еловых лап: конус с зубчатым свисающим краем
static func _spruce_tier(parent: Node3D, y: float, r: float, h: float, m: Material, yaw: float) -> void:
	if _tier_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 18
		for k in range(n):
			var pts := []
			for j in [k, k + 1]:
				var a := TAU * float(j) / n
				var tip: bool = int(j) % 2 == 0
				pts.append(Vector3(cos(a), 0.0, sin(a)) * (1.0 if tip else 0.74) + Vector3(0, -0.10 if tip else 0.10, 0))
			var top := Vector3(0, 1, 0)
			var nn: Vector3 = (pts[1] - pts[0]).cross(top - pts[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			VehicleModelFactory._tri(st, pts[0], pts[1], top, nn, nn, nn)
			VehicleModelFactory._tri(st, pts[0], pts[1], Vector3(0, 0.25, 0), Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
		_tier_mesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _tier_mesh
	mi.set_surface_override_material(0, m)
	mi.position = Vector3(0, y, 0)
	mi.scale = Vector3(r, h, r)
	mi.rotation.y = yaw
	parent.add_child(mi)

static func _cyl8(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 8
	cm.rings = 1
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)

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
	cm.radial_segments = 24
	cm.rings = 1
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)
