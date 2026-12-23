class_name HistoricLandmarks
extends RefCounted
# v8.11: исторические и узнаваемые здания Алматы. Стоят на тех же улицах и углах, что в настоящем городе.
# У каждого здания фасад смотрит в локальную +Z.

const A := preload("res://scripts/road/AlmatyArchitectureFactory.gd")
const S := Vector3(0, 0, 1)
const N := Vector3(0, 0, -1)
const E := Vector3(1, 0, 0)
const W := Vector3(-1, 0, 0)

# --- общие детали ----------------------------------------------------------------------
static func _t(b: Node3D, pos: Vector3, sz: Vector3, m: Material) -> void:
	CityDetailFactory._thin(b, pos, sz, m)

static func _node(root: Node3D, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	var b := Node3D.new()
	b.position = pos
	b.rotation_degrees.y = yaw_deg
	root.add_child(b)
	return b

static func _winter() -> bool:
	return GameSettings.is_winter_season()

static func _white() -> Material:
	return A._mat(Color(0.95, 0.94, 0.90), 0.75)

static func _gold() -> Material:
	return A._mat(Color(0.96, 0.74, 0.20), 0.26, 0.6)

# Сетка окон на стене: вдоль — cols штук на ширине span, вверх — rows этажей
static func _windows(fk: FacadeKit, c: Vector3, span: float, cols: int, rows: int, floor_h: float, n: Vector3, sz: Vector2, kinds: Array) -> void:
	var r := Vector3.UP.cross(n)
	for i in range(cols):
		for k in range(rows):
			var p := c + r * (-span * 0.5 + span * (float(i) + 0.5) / cols) + Vector3(0, floor_h * k, 0)
			fk.cell(p, sz.x, sz.y, n, kinds[(i * 3 + k * 5) % kinds.size()])

static func _columns(b: Node3D, z: float, y0: float, h: float, span: float, count: int, r: float, m: Material) -> void:
	for i in range(count):
		var x := -span * 0.5 + span * float(i) / float(count - 1)
		A._cyl8(b, Vector3(x, y0 + h * 0.5, z), r * 0.88, r, h, m)
		_t(b, Vector3(x, y0 + h - 0.2, z), Vector3(r * 2.7, 0.4, r * 2.7), m)
		_t(b, Vector3(x, y0 + 0.2, z), Vector3(r * 2.7, 0.4, r * 2.7), m)

static func _steps(b: Node3D, z: float, w: float, count: int, m: Material) -> void:
	for k in range(count):
		_t(b, Vector3(0, 0.1 + 0.16 * k, z + (count - k) * 0.45 * 0.5), Vector3(w, 0.2, (count - k) * 0.45 + 0.5), m)

# Купол: полусфера чуть вытянутая вверх, с барабаном и шпилем
static func _dome(b: Node3D, p: Vector3, r: float, stretch: float, m: Material, drum: Material, drum_h: float, top: Material, finial: float) -> void:
	if drum_h > 0.0:
		var d := FacadeKit.lathe(PackedVector2Array([Vector2(r * 1.02, 0), Vector2(r * 1.02, drum_h - 0.25), Vector2(r * 1.10, drum_h - 0.2), Vector2(r * 1.10, drum_h)]), 24, drum)
		d.position = p
		b.add_child(d)
	var prof := PackedVector2Array()
	for k in range(9):
		var a := PI * 0.5 * float(k) / 8.0
		prof.append(Vector2(maxf(cos(a) * r, 0.02), sin(a) * r * stretch))
	var s := FacadeKit.lathe(prof, 28 if r > 3.0 else 16, m)
	s.position = p + Vector3(0, drum_h, 0)
	b.add_child(s)
	if finial > 0.0:
		var y := p.y + drum_h + r * stretch
		A._cyl8(b, Vector3(p.x, y + finial * 0.5, p.z), 0.03 * finial, 0.08 * finial, finial, top)
		A._sphere(b, Vector3(p.x, y + finial * 0.35, p.z), Vector3.ONE * 0.14 * finial, top)

# Невидимая коллизия под круглое здание
static func _solid(b: Node3D, pos: Vector3, sz: Vector3) -> void:
	A._add_box_collision(b, Transform3D(Basis(), pos), sz)

static func _no_grass(root: Node3D, x: float, z: float, w: float, d: float) -> void:
	CityDetailFactory._no_grass(root, Rect2(x - w * 0.5, z - d * 0.5, w, d))

static func _plaza(root: Node3D, x: float, z: float, w: float, d: float) -> void:
	_t(root, Vector3(x, 0.095, z), Vector3(w, 0.05, d), VisualMaterials.paving(_winter()))
	_no_grass(root, x, z, w, d)

static func _text(b: Node3D, text: String, pos: Vector3, h: float, col: Color, yaw: float = 0.0) -> void:
	VehicleModelFactory.add_text(b, text, pos, yaw, h, A._mat(col, 0.5), 0.08)

static func _flag(b: Node3D, p: Vector3, h: float) -> void:
	A._cyl8(b, p + Vector3(0, h * 0.5, 0), 0.05, 0.08, h, A._mat(Color(0.8, 0.82, 0.85), 0.4, 0.5))
	_t(b, p + Vector3(1.0, h - 0.65, 0), Vector3(1.9, 1.05, 0.04), A._mat(Color(0.0, 0.69, 0.79), 0.6))
	for sz in [-0.03, 0.03]:
		_t(b, p + Vector3(1.0, h - 0.62, sz), Vector3(0.42, 0.42, 0.015), A._mat(Color(0.99, 0.82, 0.20), 0.6))

# Квартал с одной достопримечательностью: газон, тротуары, деревья по краям, скамейки, фонари
static func block(parent: Node3D, key: String, center: Vector3, size_x: float, size_z: float, yaw_deg: float) -> Node3D:
	var root := StaticBody3D.new()
	root.name = "Sight_" + key
	root.position = center
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)
	A.block_base(root, size_x, size_z)
	match key:
		"bazaar": bazaar(root)
		"tsum": tsum_arbat(root)
		"station": station(root)
		"gov_house": gov_house(root)
		"palace": palace(root)
		"republic": republic_square(root)
		"museum": museum(root)
		"mosque": mosque(root)
		"arasan": arasan(root)
		"nikolsky": nikolsky(root)
		"auezov": auezov(root)
		"circus": circus(root)
		"kaznitu": kaznitu(root)
		"nurly_tau": nurly_tau(root)
		"esentai": esentai(root)
	# деревья — по бокам и сзади, фасад остаётся открытым
	var hx := size_x * 0.44
	var hz := size_z * 0.44
	for i in range(4):
		var u := -1.0 + 2.0 * (float(i) + 0.5) / 4.0
		A._spawn_tree(root, Vector3(-hx, 0.1, u * (hz - 3.0)), i % 3)
		A._spawn_tree(root, Vector3(hx, 0.1, u * (hz - 3.0)), (i + 1) % 3)
		if key != "station" and i % 3 == 0:
			A._spawn_tree(root, Vector3(u * hx, 0.1, -hz), 2)
	for sx in [-0.62, 0.62]:
		A._spawn_street_furniture(root, Vector3(sx * hx, 0.12, size_z * 0.45), 180.0)
	AtmosphereFactory.scatter_grass(root, size_x * 0.5 - 4.6, -(size_z * 0.5 - 4.6), size_z * 0.5 - 4.6, 500)
	return root

# --- Театр оперы и балета имени Абая ----------------------------------------------------
static func opera(root: Node3D, pos: Vector3) -> void:
	var b := _node(root, pos)
	b.name = "OperaHouse"
	var wall := A._mat(Color(0.93, 0.84, 0.66), 0.85)
	var trim := _white()
	var stone := A._mat(Color(0.70, 0.67, 0.61), 0.9)
	var roof := A._mat(Color(0.92, 0.95, 0.98) if _winter() else Color(0.44, 0.47, 0.44), 0.8)
	_plaza(root, 0, pos.z + 17.0, 56.0, 13.0)
	_no_grass(root, pos.x, pos.z, 42, 28)
	_t(b, Vector3(0, 0.6, -1), Vector3(38, 1.2, 21), stone)
	A._box(b, Vector3(0, 6.5, -1), Vector3(36, 11.0, 19), wall)      # зал и крылья
	A._box(b, Vector3(0, 15.0, -4), Vector3(18, 7.0, 13), wall)      # сценическая коробка
	A._box(b, Vector3(0, 7.4, 9.0), Vector3(20, 12.8, 3.0), wall)     # выступ главного входа
	_t(b, Vector3(0, 12.2, -1), Vector3(37.2, 0.6, 20.2), trim)
	_t(b, Vector3(0, 14.1, 9.4), Vector3(22.0, 1.0, 4.6), trim)
	_t(b, Vector3(0, 18.8, -4), Vector3(19.2, 0.6, 14.2), trim)
	A._hip_roof(b, 19.0, 14.0, 19.1, 2.4, roof)
	_t(b, Vector3(0, 12.6, -1), Vector3(35.4, 0.4, 18.4), roof)
	# портик: массивные пилоны и колонны между ними, орнаментальный парапет
	for sx in [-1.0, 1.0]:
		A._box(b, Vector3(sx * 8.8, 7.0, 11.0), Vector3(3.0, 12.0, 2.6), wall)
		_t(b, Vector3(sx * 8.8, 7.6, 12.34), Vector3(1.7, 7.6, 0.10), trim)
	_columns(b, 11.4, 1.2, 11.6, 9.6, 4, 0.55, trim)
	_t(b, Vector3(0, 13.4, 11.4), Vector3(21.0, 1.2, 3.2), wall)
	for k in range(15):
		_t(b, Vector3(-9.8 + 1.4 * k, 14.95, 11.4), Vector3(0.7, 0.8, 0.5), trim)
	_steps(b, 12.6, 19.0, 5, stone)
	var fk := FacadeKit.new()
	for x in [-3.2, 0.0, 3.2]:
		fk.cell(Vector3(x, 2.9, 10.55), 2.2, 3.4, S, FacadeKit.DOOR_WOOD)
		fk.cell(Vector3(x, 8.4, 10.55), 2.2, 4.6, S, FacadeKit.WIN_TALL)
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 14.0, 4.0, 8.54), 7.4, 3, 2, 4.8, S, Vector2(1.5, 3.2), [7])
		_windows(fk, Vector3(sx * 18.04, 4.0, -1), 17, 6, 2, 4.8, E * sx, Vector2(1.5, 3.2), [7])
		for k in range(7):
			_t(b, Vector3(sx * 18.05, 6.6, -9.4 + 2.83 * k), Vector3(0.2, 10.0, 0.5), trim)
	_windows(fk, Vector3(0, 4.0, -10.54), 34, 10, 2, 4.8, N, Vector2(1.5, 3.0), [7, 0])
	fk.commit(b, FacadeKit.windows_mat())
	_text(b, "АБАЙ АТЫНДАҒЫ ОПЕРА ЖӘНЕ БАЛЕТ ТЕАТРЫ", Vector3(0, 13.4, 13.05), 0.60, Color(0.42, 0.30, 0.14))
	for sx in [-1.0, 1.0]:
		LandmarkFactory._flower_bed(root, Vector3(sx * 15.0, 0.1, pos.z + 17.0), Color(0.86, 0.18, 0.22))
		LandmarkFactory._park_lamp(root, Vector3(sx * 11.5, 0.1, pos.z + 18.5))

# --- Старый Дом правительства (КБТУ) -------------------------------------------------------
static func gov_house(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -6))
	var wall := A._mat(Color(0.90, 0.82, 0.68), 0.85)
	var trim := _white()
	var stone := A._mat(Color(0.52, 0.42, 0.38), 0.9)
	_plaza(root, 0, 21.0, 50.0, 22.0)
	_no_grass(root, 0, -6, 64, 34)
	_t(b, Vector3(0, 0.9, 0), Vector3(61, 1.8, 17), stone)
	A._box(b, Vector3(0, 9.6, 0), Vector3(60, 17.0, 16), wall)
	for sx in [-1.0, 1.0]:
		A._box(b, Vector3(sx * 25.0, 9.6, 5.0), Vector3(10, 17.0, 14), wall)
		_t(b, Vector3(sx * 25.0, 18.3, 5.0), Vector3(11.4, 0.7, 15.4), trim)
		_t(b, Vector3(sx * 25.0, 0.9, 5.4), Vector3(10.8, 1.8, 14.6), stone)
	A._box(b, Vector3(0, 11.0, 4.6), Vector3(26, 19.8, 9.0), wall)
	_t(b, Vector3(0, 18.3, 0), Vector3(61.4, 0.7, 17.4), trim)
	# колоннада на два с лишним этажа и аттик
	_columns(b, 11.0, 5.4, 12.4, 23.0, 10, 0.62, trim)
	A._box(b, Vector3(0, 3.0, 11.0), Vector3(25.6, 4.6, 3.4), wall)
	A._box(b, Vector3(0, 19.0, 10.4), Vector3(26.6, 2.2, 5.0), trim)
	A._box(b, Vector3(0, 21.6, 6.4), Vector3(20.0, 3.0, 8.0), wall)
	_t(b, Vector3(0, 23.3, 6.4), Vector3(21.0, 0.5, 9.0), trim)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 8.2, 9.14), 23, 9, 3, 3.9, S, Vector2(1.4, 2.6), [7, 0, 1])
	_windows(fk, Vector3(0, 3.0, 12.74), 23, 5, 1, 1, S, Vector2(2.3, 3.6), [13])
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 16.4, 3.8, 8.04), 6, 2, 4, 3.9, S, Vector2(1.5, 2.5), [7, 0, 1])
		_windows(fk, Vector3(sx * 25.0, 3.8, 12.04), 9, 3, 4, 3.9, S, Vector2(1.5, 2.5), [7, 0, 1])
		_windows(fk, Vector3(sx * 30.04, 3.8, 2.0), 18, 6, 4, 3.9, E * sx, Vector2(1.5, 2.5), [7, 0, 1])
	_windows(fk, Vector3(0, 3.8, -8.04), 58, 18, 4, 3.9, N, Vector2(1.5, 2.5), [0, 1, 7, 3])
	fk.commit(b, FacadeKit.windows_mat())
	_steps(b, 12.7, 27.0, 5, A._mat(Color(0.66, 0.63, 0.60), 0.9))
	_text(b, "ҚАЗАҚСТАН-БРИТАН ТЕХНИКАЛЫҚ УНИВЕРСИТЕТІ", Vector3(0, 19.0, 12.95), 0.70, Color(0.20, 0.26, 0.42))
	_flag(b, Vector3(0, 23.5, 6.4), 7.0)
	for sx in [-1.0, 1.0]:
		LandmarkFactory._fountain(root, Vector3(sx * 15.0, 0.1, 22.0))
		for k in range(2):
			LandmarkFactory._flower_bed(root, Vector3(sx * (5.0 + 18.5 * k), 0.1, 22.0), [Color(0.95, 0.78, 0.2), Color(0.86, 0.18, 0.22)][k])

# --- Вокзал Алматы-2 -------------------------------------------------------------------------
static func station(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -7))
	var wall := A._mat(Color(0.93, 0.80, 0.56), 0.85)
	var trim := _white()
	var stone := A._mat(Color(0.55, 0.50, 0.46), 0.9)
	var roof := A._mat(Color(0.92, 0.95, 0.98) if _winter() else Color(0.35, 0.42, 0.38), 0.8)
	_plaza(root, 0, 9.0, 74.0, 18.0)
	_no_grass(root, 0, -9, 76, 20)
	_t(b, Vector3(0, 0.5, 0), Vector3(63, 1.0, 13), stone)
	A._box(b, Vector3(0, 5.2, 0), Vector3(62, 8.8, 12), wall)
	A._box(b, Vector3(0, 8.4, 1.4), Vector3(22, 15.2, 14), wall)
	for sx in [-1.0, 1.0]:
		A._box(b, Vector3(sx * 27.0, 6.4, 0.8), Vector3(9, 11.2, 13.6), wall)
		_t(b, Vector3(sx * 27.0, 12.1, 0.8), Vector3(9.8, 0.5, 14.4), trim)
		_t(b, Vector3(sx * 17.0, 9.7, 0), Vector3(12, 0.5, 12.9), trim)
	_t(b, Vector3(0, 16.1, 1.4), Vector3(23.4, 0.7, 15.4), trim)
	A._hip_roof(b, 22.6, 14.6, 16.4, 2.2, roof)
	# высокие арочные проёмы зала и часы
	var arch := FacadeKit.new()
	for x in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		arch.quad(Vector3(x, 8.2, 8.44), 2.7, 8.4, S, Rect2(0, 0, 1, 1))
	arch.commit(b, FacadeKit.picture_mat("arch_win", LandmarkFactory.ARCH_WINDOW))
	for x in [-8.75, -5.25, -1.75, 1.75, 5.25, 8.75]:
		_t(b, Vector3(x, 8.3, 8.5), Vector3(0.6, 14.4, 0.35), trim)
	A._box(b, Vector3(0, 18.4, 7.4), Vector3(5.0, 3.6, 1.4), trim)
	var clock := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.35
	cm.bottom_radius = 1.35
	cm.height = 0.1
	cm.radial_segments = 24
	cm.material = A._mat(Color(0.98, 0.98, 0.96), 0.5)
	clock.mesh = cm
	clock.position = Vector3(0, 18.5, 8.15)
	clock.rotation_degrees.x = 90.0
	b.add_child(clock)
	var dark := A._mat(Color(0.08, 0.08, 0.10), 0.5)
	_t(b, Vector3(0, 18.95, 8.24), Vector3(0.12, 0.95, 0.04), dark)
	_t(b, Vector3(0.35, 18.5, 8.24), Vector3(0.75, 0.12, 0.04), dark)
	var fk := FacadeKit.new()
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 17.0, 2.9, 6.04), 11, 4, 2, 3.8, S, Vector2(1.6, 2.7), [7, 0])
		_windows(fk, Vector3(sx * 27.0, 3.2, 7.64), 8, 3, 2, 4.2, S, Vector2(1.6, 3.0), [7])
		_windows(fk, Vector3(sx * 31.54, 3.2, 0.8), 12, 4, 2, 4.2, E * sx, Vector2(1.6, 3.0), [7, 1])
	_windows(fk, Vector3(0, 2.9, -6.04), 60, 18, 2, 3.8, N, Vector2(1.6, 2.7), [7, 12])
	for x in [-3.5, 0.0, 3.5]:
		fk.cell(Vector3(x, 2.5, 8.50), 2.5, 3.0, S, FacadeKit.DOOR_WOOD)
	fk.commit(b, FacadeKit.windows_mat())
	_text(b, "АЛМАТЫ-2", Vector3(0, 14.2, 8.75), 1.5, Color(0.70, 0.12, 0.12))
	_steps(b, 8.3, 22.0, 4, stone)
	# перрон за зданием
	_t(root, Vector3(0, 0.35, -18.6), Vector3(78, 0.6, 5.4), VisualMaterials.concrete(Color(0.68, 0.68, 0.66)))
	_t(root, Vector3(0, 4.6, -18.8), Vector3(60, 0.25, 4.6), roof)
	for k in range(9):
		_t(root, Vector3(-28.0 + 7.0 * k, 2.6, -18.8), Vector3(0.22, 4.0, 0.22), A._mat(Color(0.25, 0.33, 0.30), 0.5, 0.4))
	for sx in [-1.0, 1.0]:
		LandmarkFactory._flower_bed(root, Vector3(sx * 24.0, 0.1, 10.0), Color(0.95, 0.5, 0.1))
		for k in range(3):
			CityDetailFactory.parked_car(root, Vector3(sx * (13.0 + 3.1 * k), 0.12, 6.0), 0.0, Color(0.95, 0.80, 0.12) if k == 1 else CityDetailFactory.CAR_COLORS[k + 2])

# --- Зелёный базар ------------------------------------------------------------------------------
static func bazaar(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -10))
	var wall := A._mat(Color(0.88, 0.89, 0.85), 0.85)
	var green := A._mat(Color(0.10, 0.50, 0.28), 0.6)
	var conc := A._mat(Color(0.72, 0.72, 0.69), 0.9)
	_plaza(root, 0, 18.0, 60.0, 26.0)
	_no_grass(root, 0, -10, 62, 40)
	A._box(b, Vector3(0, 4.5, 0), Vector3(58, 9.0, 34), wall)
	A._box(b, Vector3(0, 10.6, -1), Vector3(42, 5.0, 24), wall)
	_t(b, Vector3(0, 9.2, 0), Vector3(60, 0.7, 36), green)
	# складчатая крыша зала
	for k in range(6):
		var mi := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(7.0, 2.6, 25.0)
		pm.material = A._mat(Color(0.93, 0.95, 0.98) if _winter() else Color(0.55, 0.60, 0.58), 0.7)
		mi.mesh = pm
		mi.position = Vector3(-17.5 + 7.0 * k, 14.4, -1)
		b.add_child(mi)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 11.0, 11.04), 41, 14, 1, 1, S, Vector2(2.7, 2.6), [5])
	_windows(fk, Vector3(0, 11.0, -13.04), 41, 14, 1, 1, N, Vector2(2.7, 2.6), [5])
	_windows(fk, Vector3(0, 6.3, 17.04), 56, 18, 1, 1, S, Vector2(2.8, 2.6), [4, 5])
	_windows(fk, Vector3(0, 2.0, 17.04), 56, 18, 1, 1, S, Vector2(2.8, 3.0), [8, 11, 9, 12, 8, 10])
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 29.04, 2.0, 0), 32, 10, 2, 4.2, E * sx, Vector2(2.7, 2.8), [8, 4, 5, 11])
	_windows(fk, Vector3(0, 2.4, -17.04), 56, 16, 2, 4.0, N, Vector2(2.4, 2.0), [4, 5])
	fk.commit(b, FacadeKit.windows_mat())
	for k in range(19):
		_t(b, Vector3(-28.8 + 3.2 * k, 4.6, 17.5), Vector3(0.35, 9.0, 0.9), conc)
	_t(b, Vector3(0, 11.2, 17.6), Vector3(17.0, 3.2, 0.3), _white())
	_text(b, "КӨК БАЗАР", Vector3(0, 11.2, 17.85), 2.0, Color(0.08, 0.46, 0.24))
	# торговые ряды перед входом: навесы и ящики с фруктами
	var awn := [Color(0.86, 0.20, 0.18), Color(0.96, 0.78, 0.16), Color(0.14, 0.56, 0.34), Color(0.16, 0.46, 0.78)]
	var fruit := [Color(0.82, 0.10, 0.10), Color(0.96, 0.62, 0.10), Color(0.62, 0.78, 0.20), Color(0.52, 0.18, 0.40), Color(0.98, 0.84, 0.25)]
	var wood := A._mat(Color(0.56, 0.40, 0.24), 0.9)
	for row in range(2):
		for k in range(8):
			var p := Vector3(-24.5 + 7.0 * k, 0.1, 14.5 + 9.0 * row)
			if absf(p.x) < 3.6:
				continue
			A._box(root, p + Vector3(0, 0.7, 0), Vector3(4.6, 1.25, 1.6), wood)
			for sx in [-2.3, 2.3]:
				for sz in [-1.4, 1.4]:
					_t(root, p + Vector3(sx, 1.35, sz), Vector3(0.08, 2.6, 0.08), conc)
			for q in range(6):
				_t(root, p + Vector3(-1.95 + 0.78 * q, 2.75, 0), Vector3(0.78, 0.12, 3.4), A._mat(awn[(k + row) % 4] if q % 2 == 0 else Color(0.96, 0.96, 0.94), 0.8))
			for q in range(4):
				_t(root, p + Vector3(-1.65 + 1.1 * q, 1.42, 0.1), Vector3(0.95, 0.24, 1.2), A._mat(fruit[(k * 2 + q + row) % 5], 0.7))

# --- ЦУМ и пешеходная Жибек жолы («Арбат»). Фасад ЦУМа смотрит на запад, на пр. Абылай хана ---
static func tsum_arbat(root: Node3D) -> void:
	var b := _node(root, Vector3(-17, 0, -17), -90.0)
	var wall := A._mat(Color(0.86, 0.85, 0.80), 0.8)
	var rib := _white()
	A._box(b, Vector3(0, 8.0, 0), Vector3(24, 16.0, 28), wall)
	_t(b, Vector3(0, 16.2, 0), Vector3(25, 0.8, 29), rib)
	var gk := FacadeKit.new()
	gk.quad(Vector3(0, 9.6, 14.06), 22.5, 11.0, S, Rect2(0, 0, 1.0, 0.5))
	gk.quad(Vector3(-12.06, 9.6, 0), 26.0, 11.0, W, Rect2(0, 0, 1.0, 0.5))
	gk.commit(b, FacadeKit.tower_mat(Color(0.36, 0.52, 0.62)))
	for k in range(13):
		_t(b, Vector3(-11.4 + 1.9 * k, 9.6, 14.3), Vector3(0.3, 11.4, 0.5), rib)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 2.0, 14.08), 22, 7, 1, 1, S, Vector2(2.8, 3.0), [11, 11, 12, 9])
	_windows(fk, Vector3(-12.08, 2.0, 0), 26, 8, 1, 1, W, Vector2(2.8, 3.0), [11, 8, 12, 9])
	_windows(fk, Vector3(12.08, 2.4, 0), 26, 8, 4, 3.8, E, Vector2(2.2, 2.2), [4, 5])
	fk.commit(b, FacadeKit.windows_mat())
	_t(b, Vector3(0, 3.9, 15.2), Vector3(23, 0.3, 2.4), A._mat(Color(0.30, 0.32, 0.36), 0.5, 0.4))
	_text(b, "ЦУМ", Vector3(0, 18.1, 13.6), 2.8, Color(0.82, 0.12, 0.14))
	A._build_stalinka(root, Vector3(20, 0, -19), 22.0, 13.0, 12.5, Color(0.88, 0.76, 0.58), Color(0.56, 0.32, 0.14))
	A._build_stalinka(root, Vector3(-17, 0, 25), 26.0, 12.0, 12.0, Color(0.80, 0.70, 0.66), Color(0.14, 0.62, 0.34))
	A._build_panelka(root, Vector3(17, 0, 25), 26.0, 12.0, 5, Color(0.86, 0.82, 0.72), Color(0.18, 0.54, 0.84))
	# пешеходная улица
	_plaza(root, 0, 7.0, 75.0, 15.0)
	LandmarkFactory._fountain(root, Vector3(0, 0.1, 7.0))
	for k in range(6):
		var x := -30.0 + 12.0 * k
		LandmarkFactory._park_lamp(root, Vector3(x, 0.1, 1.2))
		LandmarkFactory._park_lamp(root, Vector3(x + 5.0, 0.1, 12.8))
	for x in [-26.0, -14.0, 13.0, 25.0]:
		A._spawn_tree(root, Vector3(x, 0.1, 7.0), 1)
	# художники: мольберты с картинами
	var wood := A._mat(Color(0.45, 0.30, 0.18), 0.85)
	for k in range(6):
		var p := Vector3(-22.0 + 8.6 * k, 0.1, 10.6)
		_t(root, p + Vector3(0, 0.8, -0.05), Vector3(0.07, 1.6, 0.07), wood)
		var pk := FacadeKit.new()
		pk.cell(p + Vector3(0, 1.25, 0), 1.0, 0.8, S, FacadeKit.POSTER)
		pk.cell(p + Vector3(0, 1.25, -0.1), 1.0, 0.8, N, FacadeKit.POSTER)
		pk.commit(root, FacadeKit.windows_mat())

# --- Дворец Республики и памятник Абаю -------------------------------------------------------------
# Участок вытянут вдоль Достыка: локальная +X — это юг, фасад смотрит на запад
static func palace(root: Node3D) -> void:
	var b := _node(root, Vector3(-9, 0, -4))
	var roof := A._mat(Color(0.93, 0.90, 0.82), 0.6)
	var gold := A._mat(Color(0.82, 0.62, 0.26), 0.45, 0.45)
	var stone := A._mat(Color(0.74, 0.72, 0.68), 0.9)
	_plaza(root, 0, 15.0, 92.0, 14.0)
	_plaza(root, 38.0, 2.0, 18.0, 38.0)
	_no_grass(root, -9, -4, 54, 40)
	_t(b, Vector3(0, 0.6, 0), Vector3(50, 1.2, 34), stone)
	A._box(b, Vector3(0, 6.2, -1), Vector3(40, 10.6, 26), A._mat(Color(0.30, 0.34, 0.38), 0.5))
	var gk := FacadeKit.new()
	for q in [[Vector3(0, 6.2, 12.06), 40.0, S], [Vector3(0, 6.2, -14.06), 40.0, N], [Vector3(20.06, 6.2, -1), 26.0, E], [Vector3(-20.06, 6.2, -1), 26.0, W]]:
		gk.quad(q[0], q[1], 10.4, q[2], Rect2(0, 0, roundf(q[1] / 3.2) / 8.0, 0.375))
	gk.commit(b, FacadeKit.tower_mat(Color(0.42, 0.52, 0.56)))
	# знаменитая широкая крыша-«козырёк» на тонких опорах
	A._box(b, Vector3(0, 13.6, 0), Vector3(54, 4.0, 38), roof)
	_t(b, Vector3(0, 11.5, 0), Vector3(50, 0.3, 34), gold)
	for k in range(28):
		_t(b, Vector3(-26.0 + 1.926 * k, 13.6, 19.1), Vector3(0.7, 3.5, 0.3), gold)
	for k in range(19):
		for sx in [-1.0, 1.0]:
			_t(b, Vector3(sx * 27.1, 13.6, -17.5 + 1.94 * k), Vector3(0.3, 3.5, 0.7), gold)
	for k in range(7):
		_t(b, Vector3(-24.0 + 8.0 * k, 6.4, 17.2), Vector3(0.8, 10.4, 0.8), roof)
	_steps(b, 17.4, 48.0, 5, stone)
	_text(b, "РЕСПУБЛИКА САРАЙЫ", Vector3(0, 9.4, 12.2), 1.3, Color(0.95, 0.80, 0.42))
	# Абай: бронзовая фигура на гранитном постаменте, смотрит вдоль проспекта Абая
	abay_monument(root, Vector3(38.0, 0.1, 9.0))

static func abay_monument(root: Node3D, p: Vector3) -> void:
	var b := _node(root, p)
	b.name = "AbayMonument"
	var granite := A._mat(Color(0.42, 0.30, 0.28), 0.6)
	var bronze := A._mat(Color(0.36, 0.30, 0.20), 0.42, 0.45)
	_t(b, Vector3(0, 0.3, 0), Vector3(9, 0.6, 9), A._mat(Color(0.62, 0.60, 0.57), 0.9))
	A._box(b, Vector3(0, 1.0, 0), Vector3(5.4, 1.2, 5.4), granite)
	A._box(b, Vector3(0, 4.0, 0), Vector3(3.2, 5.0, 3.2), granite)
	_t(b, Vector3(0, 6.6, 0), Vector3(3.8, 0.3, 3.8), granite)
	# чапан, плечи, голова в тымаке, книга в руке
	var robe := FacadeKit.lathe(PackedVector2Array([Vector2(1.15, 0), Vector2(1.05, 0.5), Vector2(0.86, 2.2), Vector2(0.92, 3.6), Vector2(1.0, 4.4), Vector2(0.70, 5.0), Vector2(0.34, 5.25)]), 14, bronze)
	robe.position = Vector3(0, 6.75, 0)
	robe.scale = Vector3(1.0, 1.0, 0.78)
	b.add_child(robe)
	A._sphere(b, Vector3(0, 12.45, 0.05), Vector3(0.50, 0.60, 0.52), bronze)
	A._cyl8(b, Vector3(0, 12.95, 0), 0.36, 0.60, 0.55, bronze)
	A._sphere(b, Vector3(0, 12.1, 0.38), Vector3(0.26, 0.38, 0.18), bronze) # борода
	for sx in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.27
		cm.height = 2.6
		cm.material = bronze
		arm.mesh = cm
		arm.position = Vector3(sx * 1.0, 10.0, 0.18)
		arm.rotation = Vector3(-0.28 if sx > 0.0 else 0.0, 0, sx * 0.10)
		b.add_child(arm)
	_t(b, Vector3(0.95, 8.95, 0.72), Vector3(0.55, 0.75, 0.16), bronze)
	_text(b, "АБАЙ", Vector3(0, 4.4, 1.66), 0.9, Color(0.93, 0.80, 0.42))

# --- Площадь Республики: Монумент Независимости и акимат -------------------------------------------
static func republic_square(root: Node3D) -> void:
	_plaza(root, 0, 12.0, 74.0, 46.0)
	var b := _node(root, Vector3(0, 0, -23))
	var wall := A._mat(Color(0.90, 0.87, 0.80), 0.8)
	var rib := _white()
	_no_grass(root, 0, -23, 66, 22)
	A._box(b, Vector3(0, 10.0, 0), Vector3(62, 20.0, 15), wall)
	A._box(b, Vector3(0, 22.6, 0), Vector3(36, 5.2, 12), wall)
	_t(b, Vector3(0, 20.3, 0), Vector3(63.4, 0.7, 16.4), rib)
	_t(b, Vector3(0, 25.4, 0), Vector3(37.4, 0.6, 13.4), rib)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 5.8, 7.54), 60, 20, 4, 3.8, S, Vector2(1.9, 2.6), [4, 5, 0])
	_windows(fk, Vector3(0, 3.4, -7.54), 60, 18, 5, 3.6, N, Vector2(1.9, 2.0), [4, 5, 6])
	_windows(fk, Vector3(0, 22.8, 6.04), 34, 11, 1, 1, S, Vector2(2.0, 2.6), [5])
	_windows(fk, Vector3(0, 2.0, 7.56), 24, 7, 1, 1, S, Vector2(2.6, 3.2), [12])
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 31.04, 3.4, 0), 14, 4, 5, 3.6, E * sx, Vector2(1.9, 2.2), [4, 5])
	fk.commit(b, FacadeKit.windows_mat())
	for k in range(21):
		_t(b, Vector3(-30.0 + 3.0 * k, 11.0, 8.0), Vector3(0.7, 18.0, 1.1), rib)
	_t(b, Vector3(0, 4.3, 10.0), Vector3(28, 0.5, 5.0), rib)
	_text(b, "АЛМАТЫ ҚАЛАСЫНЫҢ ӘКІМДІГІ", Vector3(0, 21.6, 7.9), 1.0, Color(0.16, 0.28, 0.48))
	_flag(b, Vector3(0, 25.6, 0), 9.0)
	# монумент: стела 28 м и Золотой воин на крылатом барсе
	var granite := A._mat(Color(0.78, 0.74, 0.68), 0.6)
	var gold := _gold()
	var m := _node(root, Vector3(0, 0.1, 12.0))
	m.name = "IndependenceMonument"
	for k in range(4):
		var disc := FacadeKit.lathe(PackedVector2Array([Vector2(7.0 - 1.1 * k, 0), Vector2(7.0 - 1.1 * k, 0.32), Vector2(0.1, 0.33)]), 28, granite)
		disc.position.y = 0.32 * k
		m.add_child(disc)
	_solid(m, Vector3(0, 0.9, 0), Vector3(8.6, 1.8, 8.6))
	var stela := FacadeKit.lathe(PackedVector2Array([Vector2(1.55, 0), Vector2(1.25, 1.0), Vector2(0.95, 13.0), Vector2(0.72, 25.6), Vector2(1.15, 26.3), Vector2(1.15, 26.8), Vector2(0.05, 26.85)]), 8, granite)
	stela.position.y = 1.2
	m.add_child(stela)
	for k in range(4):
		_t(m, Vector3(0, 5.0 + 6.0 * k, 0), Vector3(2.3 - 0.22 * k, 0.28, 2.3 - 0.22 * k), gold)
	_golden_warrior(m, Vector3(0, 28.0, 0), gold)
	for sx in [-1.0, 1.0]:
		LandmarkFactory._fountain(root, Vector3(sx * 21.0, 0.1, 12.0))
		LandmarkFactory._flower_bed(root, Vector3(sx * 12.5, 0.1, 25.0), Color(0.86, 0.18, 0.22))
		for k in range(3):
			_flag(root, Vector3(sx * (14.0 + 6.0 * k), 0.1, -4.5), 8.0)
			LandmarkFactory._park_lamp(root, Vector3(sx * (10.0 + 9.0 * k), 0.1, 30.0))

static func _golden_warrior(m: Node3D, p: Vector3, gold: Material) -> void:
	var b := _node(m, p)
	# барс: туловище, голова, лапы, хвост, крылья
	A._sphere(b, Vector3(0, 1.15, 0), Vector3(0.52, 0.55, 1.35), gold)
	A._sphere(b, Vector3(0, 1.75, 1.35), Vector3(0.38, 0.38, 0.46), gold)
	for sx in [-0.32, 0.32]:
		for sz in [-0.85, 0.85]:
			_t(b, Vector3(sx, 0.4, sz), Vector3(0.22, 0.9, 0.26), gold)
		var wing := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(1.9, 1.7, 0.10)
		pm.material = gold
		wing.mesh = pm
		wing.position = Vector3(sx * 2.2, 2.3, -0.2)
		wing.rotation = Vector3(0, PI * 0.5 + signf(sx) * 0.5, signf(sx) * 0.3)
		b.add_child(wing)
	A._sphere(b, Vector3(0, 1.9, -1.45), Vector3(0.10, 0.75, 0.12), gold)
	# воин в остроконечном шлеме с луком
	A._cyl8(b, Vector3(0, 2.5, -0.1), 0.34, 0.42, 1.5, gold)
	A._sphere(b, Vector3(0, 3.5, -0.1), Vector3(0.27, 0.31, 0.27), gold)
	A._cyl8(b, Vector3(0, 4.3, -0.1), 0.02, 0.30, 1.4, gold)
	_t(b, Vector3(0.62, 2.95, 0.15), Vector3(0.9, 0.18, 0.18), gold)
	_t(b, Vector3(1.05, 3.0, 0.15), Vector3(0.09, 1.9, 0.09), gold)

# --- Центральный государственный музей ------------------------------------------------------------
static func museum(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -7))
	var wall := A._mat(Color(0.93, 0.89, 0.80), 0.8)
	var trim := _white()
	var blue := A._mat(Color(0.16, 0.44, 0.66), 0.35, 0.2)
	var glass := FacadeKit.tower_mat(Color(0.28, 0.46, 0.58))
	_plaza(root, 0, 22.0, 52.0, 20.0)
	_no_grass(root, 0, -7, 58, 42)
	A._box(b, Vector3(0, 5.0, 0), Vector3(54, 10.0, 34), wall)
	A._box(b, Vector3(0, 11.5, 0), Vector3(34, 5.0, 26), wall)
	_t(b, Vector3(0, 10.2, 0), Vector3(55.4, 0.6, 35.4), trim)
	_t(b, Vector3(0, 14.2, 0), Vector3(35.2, 0.6, 27.2), trim)
	# портал и четыре малых купола вокруг большого
	A._box(b, Vector3(0, 7.4, 17.6), Vector3(18, 14.8, 3.0), trim)
	var gk := FacadeKit.new()
	gk.quad(Vector3(0, 7.0, 19.16), 11.0, 12.0, S, Rect2(0, 0, 0.5, 0.375))
	gk.commit(b, glass)
	_t(b, Vector3(0, 15.1, 17.6), Vector3(18.8, 0.6, 3.8), blue)
	_dome(b, Vector3(0, 14.4, 0), 7.6, 0.92, blue, trim, 3.0, _gold(), 3.0)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_dome(b, Vector3(sx * 20.5, 10.4, sz * 10.0), 3.9, 0.95, blue, trim, 1.6, _gold(), 1.6)
	var fk := FacadeKit.new()
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 18.0, 4.6, 17.04), 16, 5, 1, 1, S, Vector2(1.7, 6.0), [7])
		_windows(fk, Vector3(sx * 27.04, 4.6, 0), 32, 10, 1, 1, E * sx, Vector2(1.7, 6.0), [7])
	_windows(fk, Vector3(0, 3.0, -17.04), 52, 14, 2, 4.0, N, Vector2(1.7, 2.4), [4, 5])
	for x in [-2.6, 0.0, 2.6]:
		fk.cell(Vector3(x, 1.7, 19.22), 2.4, 3.0, S, FacadeKit.DOOR_GLASS)
	fk.commit(b, FacadeKit.windows_mat())
	for k in range(12):
		var x := -26.0 + 52.0 * k / 11.0
		if absf(x) > 9.6:
			_t(b, Vector3(x, 5.0, 17.3), Vector3(0.8, 9.6, 0.7), trim)
	_text(b, "ОРТАЛЫҚ МЕМЛЕКЕТТІК МУЗЕЙ", Vector3(0, 14.0, 19.3), 0.85, Color(0.14, 0.30, 0.48))
	for sx in [-1.0, 1.0]:
		LandmarkFactory._flower_bed(root, Vector3(sx * 9.0, 0.1, 24.0), Color(0.95, 0.78, 0.2))
		# балбалы — каменные изваяния у входа
		for k in range(3):
			var p := Vector3(sx * (14.0 + 4.0 * k), 0.1, 22.0)
			A._cyl8(root, p + Vector3(0, 0.8, 0), 0.26, 0.36, 1.6, VisualMaterials.concrete(Color(0.56, 0.54, 0.50)))
			A._sphere(root, p + Vector3(0, 1.8, 0), Vector3(0.27, 0.34, 0.27), VisualMaterials.concrete(Color(0.56, 0.54, 0.50)))

# --- Центральная мечеть ------------------------------------------------------------------------------
static func mosque(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -4))
	var marble := A._mat(Color(0.96, 0.95, 0.92), 0.6)
	var blue := A._mat(Color(0.10, 0.42, 0.62), 0.5)
	var gold := _gold()
	_plaza(root, 0, 15.0, 50.0, 14.0)
	_no_grass(root, 0, -4, 42, 36)
	_t(b, Vector3(0, 0.5, 0), Vector3(38, 1.0, 30), A._mat(Color(0.80, 0.78, 0.74), 0.9))
	A._box(b, Vector3(0, 6.5, -1), Vector3(32, 11.0, 24), marble)
	A._box(b, Vector3(0, 13.4, -1), Vector3(20, 3.0, 18), marble)
	_t(b, Vector3(0, 11.4, -1), Vector3(32.4, 0.7, 24.4), blue)
	_t(b, Vector3(0, 14.6, -1), Vector3(20.4, 0.5, 18.4), blue)
	# портал-пештак с аркой
	A._box(b, Vector3(0, 8.6, 12.2), Vector3(13, 15.2, 3.4), marble)
	_t(b, Vector3(0, 8.4, 13.95), Vector3(11.2, 13.6, 0.12), blue)
	var ak := FacadeKit.new()
	ak.quad(Vector3(0, 7.2, 14.05), 8.4, 11.6, S, Rect2(0, 0, 1, 1))
	for sx in [-1.0, 1.0]:
		for k in range(4):
			ak.quad(Vector3(sx * 11.4 - 3.0 + 2.0 * k, 6.0, 11.06), 1.5, 5.4, S, Rect2(0, 0, 1, 1))
			ak.quad(Vector3(sx * 16.06, 6.0, -9.0 + 5.3 * k), 2.2, 5.8, E * sx, Rect2(0, 0, 1, 1))
	for k in range(6):
		ak.quad(Vector3(-12.5 + 5.0 * k, 6.0, -13.06), 2.2, 5.8, N, Rect2(0, 0, 1, 1))
	ak.commit(b, FacadeKit.picture_mat("mosque_arch", MOSQUE_ARCH))
	_dome(b, Vector3(0, 14.8, -1), 8.2, 1.05, gold, marble, 4.2, gold, 3.6)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_minaret(b, Vector3(sx * 17.4, 0.6, -1 + sz * 13.2), 1.15, 22.0, marble, blue, gold)
	_minaret(b, Vector3(23.5, 0.2, 8.0), 1.7, 38.0, marble, blue, gold)
	_steps(b, 14.0, 14.0, 4, marble)
	for k in range(6):
		LandmarkFactory._park_lamp(root, Vector3(-22.5 + 9.0 * k, 0.1, 18.5))

const MOSQUE_ARCH := "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='256'><rect width='128' height='256' fill='#1b6d9a'/><g fill='none' stroke='#e5c35a' stroke-width='3'><path d='M4 4h120v252H4z'/><path d='M12 40l12-12 12 12-12 12zM92 40l12-12 12 12-12 12zM52 22l12-12 12 12-12 12z'/></g><path d='M16 256V118Q20 74 64 44q44 30 48 74v138z' fill='#f7f4ea'/><path d='M26 256V122Q30 86 64 60q34 26 38 62v134z' fill='#24425a'/><g stroke='#e5c35a' stroke-width='3'><path d='M64 60v196M27 122h74M27 170h74M27 214h74'/></g></svg>"

static func _minaret(b: Node3D, p: Vector3, r: float, h: float, body: Material, band: Material, gold: Material) -> void:
	var m := FacadeKit.lathe(PackedVector2Array([Vector2(r * 1.25, 0), Vector2(r * 1.25, 2.4), Vector2(r, 2.8), Vector2(r * 0.80, h * 0.74), Vector2(r * 1.45, h * 0.77), Vector2(r * 1.45, h * 0.80), Vector2(r * 0.62, h * 0.805), Vector2(r * 0.62, h * 0.90), Vector2(r * 0.85, h * 0.905)]), 12, body)
	m.position = p
	b.add_child(m)
	_solid(b, p + Vector3(0, h * 0.25, 0), Vector3(r * 2.0, h * 0.5, r * 2.0))
	for t in [0.25, 0.50, 0.72]:
		var ring := FacadeKit.lathe(PackedVector2Array([Vector2(r * (1.06 - 0.24 * t), 0), Vector2(r * (1.06 - 0.24 * t), 0.7)]), 12, band)
		ring.position = p + Vector3(0, h * t, 0)
		b.add_child(ring)
	_dome(b, p + Vector3(0, h * 0.905, 0), r * 0.85, 1.5, gold, gold, 0.0, gold, r * 1.4)

# --- Бани «Арасан» --------------------------------------------------------------------------------------
static func arasan(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -5))
	var wall := A._mat(Color(0.82, 0.72, 0.56), 0.9)
	var dark := A._mat(Color(0.60, 0.48, 0.36), 0.9)
	var dome := A._mat(Color(0.56, 0.64, 0.58), 0.5, 0.2)
	_plaza(root, 0, 16.0, 56.0, 14.0)
	_no_grass(root, 0, -5, 62, 34)
	A._box(b, Vector3(0, 4.6, 0), Vector3(56, 9.2, 24), wall)
	A._box(b, Vector3(-10, 11.2, -1), Vector3(22, 4.0, 18), wall)
	_t(b, Vector3(0, 9.3, 0), Vector3(57, 0.6, 25), dark)
	_t(b, Vector3(-10, 13.3, -1), Vector3(23, 0.5, 19), dark)
	_dome(b, Vector3(-10, 13.4, -1), 7.4, 0.72, dome, wall, 1.2, _gold(), 1.6)
	for q in [[10.0, -4.0, 4.2], [20.5, -4.0, 4.2], [15.5, 6.0, 3.2], [24.0, 6.0, 2.6], [-24.0, 6.0, 2.8]]:
		_dome(b, Vector3(q[0], 9.5, q[1]), q[2], 0.8, dome, wall, 0.8, _gold(), 0.9)
	# круглые башни с узкими окнами
	for x in [-27.0, 4.0]:
		var tower := FacadeKit.lathe(PackedVector2Array([Vector2(4.2, 0), Vector2(4.2, 12.0), Vector2(4.6, 12.2), Vector2(4.6, 12.8), Vector2(0.1, 12.9)]), 20, wall)
		tower.position = Vector3(x, 0, 11.0)
		b.add_child(tower)
		_solid(b, Vector3(x, 3.0, 11.0), Vector3(6.6, 6.0, 6.6))
		for k in range(5):
			var a := -1.0 + 0.5 * k
			_t(b, Vector3(x + sin(a) * 4.15, 6.6, 11.0 + cos(a) * 4.15), Vector3(0.5, 7.4, 0.5), dark)
	var ak := FacadeKit.new()
	for k in range(5):
		ak.quad(Vector3(-20.0 + 4.4 * k, 3.6, 12.06), 2.8, 6.0, S, Rect2(0, 0, 1, 1))
		ak.quad(Vector3(10.5 + 3.9 * k, 3.6, 12.06), 2.4, 6.0, S, Rect2(0, 0, 1, 1))
	ak.commit(b, FacadeKit.picture_mat("arasan_arch", MOSQUE_ARCH.replace("#1b6d9a", "#b08e62").replace("#e5c35a", "#6b4f34").replace("#f7f4ea", "#dcc7a0")))
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 3.0, -12.04), 54, 14, 2, 3.8, N, Vector2(1.6, 1.6), [3, 4])
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 28.04, 3.0, -2), 18, 5, 2, 3.8, E * sx, Vector2(1.6, 1.8), [3, 4])
	fk.commit(b, FacadeKit.windows_mat())
	_text(b, "АРАСАН", Vector3(16.5, 8.0, 12.2), 1.7, Color(0.36, 0.24, 0.14))
	LandmarkFactory._fountain(root, Vector3(-12.0, 0.1, 17.0))

# --- Никольский собор ----------------------------------------------------------------------------------
static func nikolsky(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -4))
	var wall := A._mat(Color(0.95, 0.95, 0.93), 0.8)
	var trim := A._mat(Color(0.62, 0.78, 0.86), 0.7)
	var azure := A._mat(Color(0.92, 0.95, 0.98) if _winter() else Color(0.16, 0.52, 0.70), 0.45, 0.1)
	var gold := _gold()
	var win := FacadeKit.picture_mat("arch_blue", LandmarkFactory.ARCH_WINDOW.replace("#f1c968", "#f2f2ee"))
	_plaza(root, 0, 20.0, 12.0, 24.0)
	_plaza(root, 0, 12.0, 40.0, 5.0)
	_no_grass(root, 0, -4, 26, 40)
	_t(b, Vector3(0, 0.5, -2), Vector3(19, 1.0, 31), A._mat(Color(0.55, 0.55, 0.56), 0.9))
	A._box(b, Vector3(0, 5.5, -2), Vector3(12, 10.0, 28), wall)
	A._box(b, Vector3(0, 5.5, -5), Vector3(18, 10.0, 12), wall)
	A._box(b, Vector3(0, 8.4, 12.2), Vector3(6.6, 16.0, 6.0), wall)
	for y in [1.6, 10.3]:
		_t(b, Vector3(0, y, -2), Vector3(12.4, 0.35, 28.4), trim)
		_t(b, Vector3(0, y, -5), Vector3(18.4, 0.35, 12.4), trim)
	for y in [1.6, 10.3, 16.2]:
		_t(b, Vector3(0, y, 12.2), Vector3(7.1, 0.35, 6.5), trim)
	LandmarkFactory._gable(b, Vector3(0, 10.5, -2), 13.0, 28.6, 2.4, false, azure)
	LandmarkFactory._gable(b, Vector3(0, 10.5, -5), 12.6, 18.8, 2.4, true, azure)
	var fk := FacadeKit.new()
	var full := Rect2(0, 0, 1, 1)
	for sx in [-1.0, 1.0]:
		for z in [3.5, 7.5, -13.5]:
			fk.quad(Vector3(sx * 6.05, 5.6, z), 1.7, 4.6, E * sx, full)
		for z in [-8.6, -5.0, -1.4]:
			fk.quad(Vector3(sx * 9.05, 5.6, z), 1.7, 4.6, E * sx, full)
		fk.quad(Vector3(sx * 3.35, 12.6, 12.2), 2.0, 4.0, E * sx, full)
	fk.quad(Vector3(0, 12.6, 15.25), 2.0, 4.0, S, full)
	fk.quad(Vector3(0, 7.6, 15.25), 1.6, 3.0, S, full)
	fk.commit(b, win)
	var dk := FacadeKit.new()
	dk.quad(Vector3(0, 3.4, 15.28), 3.2, 4.6, S, full)
	dk.commit(b, FacadeKit.picture_mat("arch_door_w", LandmarkFactory.ARCH_DOOR.replace("#f1c968", "#f2f2ee")))
	_steps(b, 15.2, 6.4, 5, A._mat(Color(0.70, 0.69, 0.67), 0.9))
	# семь лазурных глав
	_onion(b, Vector3(0, 11.6, -5), 2.7, 4.4, azure, win, wall, gold)
	for sx in [-1.0, 1.0]:
		for z in [-9.6, -0.4]:
			_onion(b, Vector3(sx * 4.6, 11.2, z), 1.3, 3.0, azure, win, wall, gold)
	_onion(b, Vector3(0, 11.2, -14.0), 1.2, 2.6, azure, win, wall, gold)
	_onion(b, Vector3(0, 16.4, 12.2), 1.9, 3.0, azure, win, wall, gold)
	for sx in [-1.0, 1.0]:
		LandmarkFactory._flower_bed(root, Vector3(sx * 8.5, 0.1, 22.0), Color(0.90, 0.90, 0.95))
		A._spawn_tree(root, Vector3(sx * 17.0, 0.1, 18.0), 2)
		A._spawn_tree(root, Vector3(sx * 19.0, 0.1, -12.0), 2)

static func _onion(b: Node3D, p: Vector3, r: float, drum_h: float, dome: Material, win: Material, wall: Material, gold: Material) -> void:
	LandmarkFactory._dome(b, p, r, drum_h, dome, win, wall, gold)

# --- Театр имени Ауэзова ----------------------------------------------------------------------------------
static func auezov(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -6))
	var stone := A._mat(Color(0.88, 0.80, 0.68), 0.85)
	var brown := A._mat(Color(0.50, 0.36, 0.26), 0.85)
	_plaza(root, 0, 16.0, 60.0, 14.0)
	_no_grass(root, 0, -6, 60, 34)
	A._box(b, Vector3(0, 5.5, 0), Vector3(50, 11.0, 26), stone)
	A._box(b, Vector3(0, 15.0, -4), Vector3(26, 9.0, 16), stone)
	_t(b, Vector3(0, 11.2, 0), Vector3(52, 0.8, 28), brown)
	_t(b, Vector3(0, 19.7, -4), Vector3(27.2, 0.7, 17.2), brown)
	# сплошной ряд вертикальных рёбер и рельефный фриз
	for k in range(21):
		var x := -24.0 + 2.4 * k
		if absf(x) > 7.5:
			_t(b, Vector3(x, 5.6, 13.5), Vector3(0.7, 9.8, 1.2), stone)
	A._box(b, Vector3(0, 8.6, 14.2), Vector3(16, 5.0, 3.4), stone)
	for k in range(9):
		_t(b, Vector3(-6.4 + 1.6 * k, 8.6, 15.98), Vector3(1.0, 3.4 - 0.5 * (k % 2), 0.16), brown)
	for x in [-7.2, 7.2]:
		A._box(b, Vector3(x, 3.1, 14.6), Vector3(1.4, 6.2, 2.4), stone)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 2.2, 13.06), 12, 5, 1, 1, S, Vector2(2.2, 3.6), [12])
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 16.0, 5.4, 13.06), 16, 7, 1, 1, S, Vector2(1.6, 8.0), [7])
		_windows(fk, Vector3(sx * 25.04, 3.0, 0), 24, 7, 2, 4.2, E * sx, Vector2(1.7, 2.4), [4, 5])
	_windows(fk, Vector3(0, 3.0, -13.04), 48, 13, 2, 4.2, N, Vector2(1.7, 2.0), [4, 5, 6])
	fk.commit(b, FacadeKit.windows_mat())
	_text(b, "М. ӘУЕЗОВ АТЫНДАҒЫ ТЕАТР", Vector3(0, 12.6, 13.8), 1.2, Color(0.42, 0.28, 0.16))
	_steps(b, 15.4, 18.0, 4, A._mat(Color(0.68, 0.66, 0.62), 0.9))
	# сидящий Мухтар Ауэзов перед театром
	var m := _node(root, Vector3(0, 0.1, 19.0))
	var granite := A._mat(Color(0.30, 0.29, 0.30), 0.5)
	var bronze := A._mat(Color(0.34, 0.28, 0.20), 0.42, 0.45)
	A._box(m, Vector3(0, 0.9, 0), Vector3(3.0, 1.8, 3.0), granite)
	_t(m, Vector3(0, 2.5, -0.35), Vector3(1.4, 1.4, 1.1), bronze)
	A._sphere(m, Vector3(0, 3.7, -0.35), Vector3(0.62, 0.95, 0.48), bronze)
	A._sphere(m, Vector3(0, 4.95, -0.3), Vector3(0.34, 0.42, 0.36), bronze)
	for sx in [-0.34, 0.34]:
		_t(m, Vector3(sx, 3.0, 0.45), Vector3(0.40, 0.40, 1.1), bronze)
		_t(m, Vector3(sx, 2.35, 0.9), Vector3(0.36, 1.2, 0.36), bronze)
	for sx in [-1.0, 1.0]:
		LandmarkFactory._fountain(root, Vector3(sx * 18.0, 0.1, 17.0))

# --- Цирк: круглый ребристый шатёр ---------------------------------------------------------------------------
static func circus(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -5))
	var wall := A._mat(Color(0.92, 0.88, 0.80), 0.8)
	var white := _white()
	var red := A._mat(Color(0.78, 0.18, 0.16), 0.6)
	var gold := _gold()
	_plaza(root, 0, 16.0, 56.0, 14.0)
	_no_grass(root, 0, -5, 46, 42)
	var base := FacadeKit.lathe(PackedVector2Array([Vector2(19.0, 0), Vector2(19.0, 1.0), Vector2(17.4, 1.0), Vector2(17.4, 7.0), Vector2(19.6, 7.4), Vector2(19.6, 8.4), Vector2(16.0, 8.5)]), 32, wall)
	b.add_child(base)
	_solid(b, Vector3(0, 4.2, 0), Vector3(34.0, 8.4, 20.0))
	_solid(b, Vector3(0, 4.2, 0), Vector3(20.0, 8.4, 34.0))
	_solid(b, Vector3(0, 4.2, 0), Vector3(27.5, 8.4, 27.5))
	# остекление по кругу и складчатый купол: 16 рёбер
	var gk := FacadeKit.new()
	for k in range(24):
		var a := TAU * (k + 0.5) / 24.0
		var n := Vector3(sin(a), 0, cos(a))
		if n.z > 0.95:
			continue
		gk.quad(n * 17.5 + Vector3(0, 4.0, 0), 3.9, 5.2, n, Rect2(0.125 * (k % 8), 0, 0.125, 0.25))
	gk.commit(b, FacadeKit.tower_mat(Color(0.30, 0.44, 0.52)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [Vector2(19.0, 8.3), Vector2(16.4, 11.6), Vector2(12.0, 15.2), Vector2(7.0, 18.0), Vector2(2.4, 20.6)]
	var ribs := 32
	for i in range(prof.size() - 1):
		for k in range(ribs):
			var a0 := TAU * k / ribs
			var a1 := TAU * (k + 1) / ribs
			var f0: float = 1.05 if k % 2 == 0 else 0.93
			var f1: float = 0.93 if k % 2 == 0 else 1.05
			var p0 := Vector3(sin(a0) * prof[i].x * f0, prof[i].y, cos(a0) * prof[i].x * f0)
			var p1 := Vector3(sin(a1) * prof[i].x * f1, prof[i].y, cos(a1) * prof[i].x * f1)
			var q0 := Vector3(sin(a0) * prof[i + 1].x * f0, prof[i + 1].y, cos(a0) * prof[i + 1].x * f0)
			var q1 := Vector3(sin(a1) * prof[i + 1].x * f1, prof[i + 1].y, cos(a1) * prof[i + 1].x * f1)
			var nn := (p1 - p0).cross(q0 - p0).normalized()
			if nn.y < 0.0:
				nn = -nn
			VehicleModelFactory._tri(st, p0, p1, q0, nn, nn, nn)
			VehicleModelFactory._tri(st, p1, q1, q0, nn, nn, nn)
	st.set_material(A._mat(Color(0.93, 0.95, 0.98) if _winter() else Color(0.80, 0.78, 0.72), 0.55, 0.0))
	var tent := MeshInstance3D.new()
	tent.mesh = st.commit()
	b.add_child(tent)
	A._cyl(b, Vector3(0, 21.0, 0), 1.6, 2.6, 1.4, red)
	A._cyl8(b, Vector3(0, 23.6, 0), 0.05, 0.16, 4.0, gold)
	# вход
	A._box(b, Vector3(0, 3.6, 18.4), Vector3(15, 7.2, 4.0), white)
	_t(b, Vector3(0, 7.5, 18.6), Vector3(16.4, 0.7, 5.4), red)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 2.0, 20.44), 13, 5, 1, 1, S, Vector2(2.3, 3.2), [12, 15, 12])
	fk.commit(b, FacadeKit.windows_mat())
	_text(b, "ЦИРК", Vector3(0, 9.4, 20.6), 2.4, Color(0.85, 0.14, 0.14))
	_text(b, "МЕМЛЕКЕТТІК ЦИРК", Vector3(0, 5.2, 20.5), 0.7, Color(0.20, 0.24, 0.40))
	var ball := [Color(0.92, 0.22, 0.20), Color(0.98, 0.80, 0.16), Color(0.18, 0.52, 0.84), Color(0.22, 0.66, 0.36)]
	for k in range(8):
		var x := -24.5 + 7.0 * k
		A._cyl8(root, Vector3(x, 1.7, 20.0), 0.05, 0.06, 3.2, white)
		A._sphere(root, Vector3(x, 3.6, 20.0), Vector3.ONE * 0.5, A._mat(ball[k % 4], 0.35))

# --- Университет имени Сатпаева (КазНИТУ) --------------------------------------------------------------------
static func kaznitu(root: Node3D) -> void:
	var b := _node(root, Vector3(0, 0, -4))
	var wall := A._mat(Color(0.92, 0.90, 0.84), 0.8)
	var white := _white()
	_plaza(root, 0, 23.0, 40.0, 20.0)
	_no_grass(root, 0, -4, 64, 32)
	A._box(b, Vector3(0, 6.0, -2), Vector3(60, 12.0, 14), wall)
	A._box(b, Vector3(0, 14.0, -4), Vector3(22, 28.0, 12), wall)
	_t(b, Vector3(0, 12.2, -2), Vector3(61.4, 0.6, 15.4), white)
	_t(b, Vector3(0, 28.3, -4), Vector3(23.4, 0.7, 13.4), white)
	# аркада на весь фасад
	var ak := FacadeKit.new()
	for k in range(15):
		ak.quad(Vector3(-28.0 + 4.0 * k, 5.6, 5.05), 3.7, 10.6, S, Rect2(0, 0, 1, 1))
	ak.commit(b, FacadeKit.picture_mat("uni_arch", MOSQUE_ARCH.replace("#1b6d9a", "#ece8dc").replace("#e5c35a", "#cfc9b8").replace("#f7f4ea", "#ffffff")))
	for k in range(16):
		_t(b, Vector3(-30.0 + 4.0 * k, 5.8, 6.2), Vector3(0.5, 11.4, 2.4), white)
	_t(b, Vector3(0, 11.7, 6.2), Vector3(61.0, 0.8, 2.8), white)
	var fk := FacadeKit.new()
	_windows(fk, Vector3(0, 14.6, 2.04), 20, 7, 4, 3.4, S, Vector2(2.0, 2.0), [4, 5, 0])
	_windows(fk, Vector3(0, 3.0, -10.04), 20, 7, 7, 3.6, N, Vector2(2.0, 2.0), [4, 5])
	for sx in [-1.0, 1.0]:
		_windows(fk, Vector3(sx * 11.04, 14.6, -4), 11, 3, 4, 3.4, E * sx, Vector2(2.0, 2.0), [4, 5])
		_windows(fk, Vector3(sx * 30.04, 3.0, -2), 13, 4, 3, 3.6, E * sx, Vector2(2.0, 2.0), [4, 5])
		_windows(fk, Vector3(sx * 20.5, 3.0, -9.04), 18, 6, 3, 3.6, N, Vector2(2.0, 2.0), [4, 5])
	fk.commit(b, FacadeKit.windows_mat())
	_text(b, "SATBAYEV UNIVERSITY", Vector3(0, 26.6, 2.12), 1.35, Color(0.14, 0.30, 0.56))
	# бюст Каныша Сатпаева
	var m := _node(root, Vector3(0, 0.1, 24.0))
	var granite := A._mat(Color(0.46, 0.30, 0.28), 0.6)
	var bronze := A._mat(Color(0.34, 0.28, 0.20), 0.42, 0.45)
	A._box(m, Vector3(0, 1.7, 0), Vector3(1.8, 3.4, 1.8), granite)
	A._sphere(m, Vector3(0, 3.9, 0), Vector3(0.85, 0.65, 0.5), bronze)
	A._sphere(m, Vector3(0, 4.9, 0.05), Vector3(0.40, 0.50, 0.42), bronze)
	for sx in [-1.0, 1.0]:
		for k in range(2):
			LandmarkFactory._flower_bed(root, Vector3(sx * (8.0 + 7.0 * k), 0.1, 24.0), Color(0.62, 0.30, 0.70) if k == 0 else Color(0.95, 0.78, 0.2))

# --- Нурлы Тау: стеклянные «кристаллы» со скошенным верхом --------------------------------------------------
static func nurly_tau(root: Node3D) -> void:
	_plaza(root, 0, 0, 66.0, 60.0)
	for q in [[-20.0, -14.0, 17.0, 34.0, 48.0, 1.0], [2.0, -16.0, 16.0, 44.0, 60.0, -1.0], [22.0, -13.0, 16.0, 26.0, 40.0, 1.0], [-14.0, 13.0, 18.0, 20.0, 31.0, -1.0], [15.0, 14.0, 19.0, 24.0, 38.0, -1.0]]:
		_crystal(root, Vector3(q[0], 0, q[1]), q[2], 15.0, q[3], q[4], q[5])
	_text(root, "НҰРЛЫ ТАУ", Vector3(0, 5.2, 25.0), 1.6, Color(0.92, 0.95, 0.98))
	A._box(root, Vector3(0, 2.0, 23.6), Vector3(16, 4.0, 2.0), A._mat(Color(0.22, 0.30, 0.38), 0.5, 0.2))
	for k in range(4):
		LandmarkFactory._park_lamp(root, Vector3(-27.0 + 18.0 * k, 0.1, 28.0))

# w — ширина по X, h0/h1 — высота низкого и высокого края
static func _crystal(root: Node3D, p: Vector3, w: float, d: float, h0: float, h1: float, side: float) -> void:
	var b := _node(root, p)
	var tint := Color(0.22, 0.46, 0.60)
	var frame := A._mat(Color(0.74, 0.79, 0.84), 0.45, 0.4)
	A._box(b, Vector3(0, h0 * 0.5, 0), Vector3(w - 0.12, h0, d - 0.12), A._mat(Color(0.12, 0.24, 0.32), 0.5))
	var fk := FacadeKit.new()
	for q in [[S, w, d], [N, w, d], [E, d, w], [W, d, w]]:
		var n: Vector3 = q[0]
		fk.quad(n * float(q[2]) * 0.5 + Vector3(0, h0 * 0.5, 0), q[1], h0, n, Rect2(0, 0, roundf(q[1] / 2.5) / 8.0, roundf(h0 / 4.0) / 8.0))
	fk.commit(b, FacadeKit.tower_mat(tint))
	# скошенная верхушка
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := w * 0.5
	var hd := d * 0.5
	var hi := side * hw
	var lo := -side * hw
	var v := [Vector3(lo, h0, hd), Vector3(hi, h0, hd), Vector3(hi, h1, hd), Vector3(lo, h0, -hd), Vector3(hi, h0, -hd), Vector3(hi, h1, -hd)]
	for t in [[0, 1, 2, S], [3, 4, 5, N], [1, 4, 5, E * side], [1, 5, 2, E * side], [0, 2, 5, Vector3(-side * (h1 - h0), w, 0).normalized()], [0, 5, 3, Vector3(-side * (h1 - h0), w, 0).normalized()]]:
		var a: Vector3 = v[t[0]]
		var c1: Vector3 = v[t[1]]
		var c2: Vector3 = v[t[2]]
		var n: Vector3 = t[3]
		# лицевая сторона в Godot — по часовой стрелке
		var order := [a, c1, c2] if (c1 - a).cross(c2 - a).dot(n) < 0.0 else [a, c2, c1]
		for pt in order:
			st.set_normal(n)
			st.set_uv(Vector2((pt.x + pt.z) / 20.0, -pt.y / 32.0))
			st.add_vertex(pt)
	st.index()
	st.set_material(FacadeKit.tower_mat(tint))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	b.add_child(mi)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var ht := h1 if sx == side else h0
			_t(b, Vector3(sx * hw, ht * 0.5, sz * hd), Vector3(0.6, ht, 0.6), frame)
	var y := 8.0
	while y < h0:
		_t(b, Vector3(0, y, 0), Vector3(w + 0.2, 0.25, d + 0.2), frame)
		y += 8.0

# --- Башня «Есентай» и торговый центр ------------------------------------------------------------------------
static func esentai(root: Node3D) -> void:
	_plaza(root, 0, 18.0, 66.0, 24.0)
	_no_grass(root, 0, -8, 66, 34)
	var h := 78.0
	var b := _node(root, Vector3(-17, 0, -6))
	var tint := Color(0.26, 0.42, 0.52)
	var frame := A._mat(Color(0.80, 0.83, 0.86), 0.4, 0.45)
	# башня со срезанными углами
	A._box(b, Vector3(0, h * 0.5, 0), Vector3(20, h, 20), A._mat(Color(0.14, 0.22, 0.28), 0.5))
	var fk := FacadeKit.new()
	for n in [S, N, E, W]:
		fk.quad(n * 11.0 + Vector3(0, h * 0.5, 0), 16.0, h, n, Rect2(0, 0, 0.75, 20.0 / 8.0))
	for a in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var n := Vector3(sin(a), 0, cos(a))
		fk.quad(n * 13.44 + Vector3(0, h * 0.5, 0), 4.24, h, n, Rect2(0, 0, 0.25, 20.0 / 8.0))
	fk.commit(b, FacadeKit.tower_mat(tint))
	for y in [26.0, 52.0, 77.6]:
		_t(b, Vector3(0, y, 0), Vector3(22.4, 0.9, 17.0), frame)
		_t(b, Vector3(0, y, 0), Vector3(17.0, 0.9, 22.4), frame)
	for k in range(5):
		for n in [S, N]:
			_t(b, n * 11.1 + Vector3(-7.6 + 3.8 * k, h * 0.5, 0), Vector3(0.28, h, 0.3), frame)
		for n in [E, W]:
			_t(b, n * 11.1 + Vector3(0, h * 0.5, -7.6 + 3.8 * k), Vector3(0.3, h, 0.28), frame)
	A._box(b, Vector3(0, h + 2.0, 0), Vector3(13, 4.0, 13), frame)
	_text(b, "ESENTAI", Vector3(0, h - 4.0, 11.4), 2.4, Color(0.95, 0.97, 1.0))
	# торговый центр
	var m := _node(root, Vector3(17, 0, -6))
	A._box(m, Vector3(0, 6.5, 0), Vector3(32, 13.0, 26), A._mat(Color(0.86, 0.83, 0.77), 0.6))
	var gk := FacadeKit.new()
	gk.quad(Vector3(0, 7.4, 13.06), 24.0, 9.0, S, Rect2(0, 0, 1.0, 0.375))
	gk.quad(Vector3(16.06, 7.4, 0), 20.0, 9.0, E, Rect2(0, 0, 0.75, 0.375))
	gk.commit(m, FacadeKit.tower_mat(Color(0.40, 0.50, 0.56)))
	var sk := FacadeKit.new()
	_windows(sk, Vector3(0, 1.6, 13.10), 30, 10, 1, 1, S, Vector2(2.6, 2.7), [11, 11, 12, 9])
	_windows(sk, Vector3(0, 3.0, -13.04), 30, 8, 2, 4.6, N, Vector2(2.2, 1.8), [4])
	sk.commit(m, FacadeKit.windows_mat())
	_t(m, Vector3(0, 13.2, 0), Vector3(33.4, 0.6, 27.4), frame)
	_text(m, "ESENTAI MALL", Vector3(0, 12.2, 13.25), 0.95, Color(0.20, 0.18, 0.16))
	LandmarkFactory._fountain(root, Vector3(0, 0.1, 19.0))
	for k in range(6):
		LandmarkFactory._park_lamp(root, Vector3(-27.0 + 10.8 * k, 0.1, 27.0))
