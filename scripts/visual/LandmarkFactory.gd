class_name LandmarkFactory
extends RefCounted
# v8.10: приметы Алматы — парк 28 гвардейцев-панфиловцев с Вознесенским собором,
# буквы «АЛМАТЫ» с яблоком и канатная дорога на Кок-Тобе.

const ARCH_WINDOW := "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='256'><rect width='128' height='256' fill='#f1c968'/><path d='M8 252V66a56 56 0 0 1 112 0v186z' fill='#fdf9ec'/><path d='M22 240V68a42 42 0 0 1 84 0v172z' fill='#2f4a5c'/><path d='M26 236V120l76-60v44L26 180z' fill='#fff' fill-opacity='.14'/><path d='M64 26v214M22 84h84M22 136h84M22 188h84' stroke='#fdf9ec' stroke-width='6'/><rect x='4' y='238' width='120' height='14' fill='#e8e0c8'/></svg>"
const ARCH_DOOR := "<svg xmlns='http://www.w3.org/2000/svg' width='192' height='256'><rect width='192' height='256' fill='#f1c968'/><path d='M8 256V96a88 88 0 0 1 176 0v160z' fill='#fdf9ec'/><path d='M26 256V98a70 70 0 0 1 140 0v158z' fill='#5d3b22'/><path d='M26 110h140V98a70 70 0 0 0-140 0z' fill='#c8a23a'/><circle cx='96' cy='72' r='24' fill='#8b2f2a'/><path d='M96 56v32M84 68h24' stroke='#f6e2a0' stroke-width='5'/><path d='M96 110v146' stroke='#2f1c0e' stroke-width='5'/><g fill='#74502f'><rect x='38' y='126' width='46' height='50'/><rect x='108' y='126' width='46' height='50'/><rect x='38' y='190' width='46' height='56'/><rect x='108' y='190' width='46' height='56'/></g></svg>"

# --- Парк панфиловцев ---
static func panfilov_park(root: Node3D, size_x: float, size_z: float) -> void:
	var A := AlmatyArchitectureFactory
	var pave := VisualMaterials.paving(GameSettings.is_winter_season())
	var curb := A._mat(Color(0.74, 0.73, 0.70), 0.9)
	# Главная аллея от улицы к собору, поперечная и площадь
	CityDetailFactory._thin(root, Vector3(0, 0.09, -21.0), Vector3(9.0, 0.06, 27.0), pave)
	CityDetailFactory._thin(root, Vector3(0, 0.085, -13.0), Vector3(size_x * 0.9, 0.06, 4.0), pave)
	CityDetailFactory._thin(root, Vector3(0, 0.08, 9.0), Vector3(34.0, 0.06, 46.0), pave)
	for sx in [-1.0, 1.0]:
		CityDetailFactory._thin(root, Vector3(sx * 4.6, 0.12, -23.0), Vector3(0.2, 0.14, 15.0), curb)

	root.set_meta("no_grass", [Rect2(-5, -35, 10, 28), Rect2(-size_x * 0.45, -15.2, size_x * 0.9, 4.4), Rect2(-17.2, -14.2, 34.4, 46.4),
		Rect2(-27, -29.5, 16, 3), Rect2(-7.6, -31.5, 2.8, 15), Rect2(4.8, -31.5, 2.8, 15)])
	cathedral(root, Vector3(0, 0.1, 13.0))
	_fountain(root, Vector3(0, 0.1, -13.0))
	almaty_letters(root, Vector3(-19.0, 0.1, -28.0), 180.0)

	var kinds := [2, 0, 1, 2]
	for i in range(4):
		var z := -30.0 + 17.5 * i
		for sx in [-1.0, 1.0]:
			var x: float = sx * (26.0 + 5.0 * (i % 2))
			if i > 0 or sx > 0.0:
				A._spawn_tree(root, Vector3(x, 0.05, z), kinds[i])
			if i != 1:
				A._spawn_tree(root, Vector3(sx * 21.5, 0.05, z + 7.0), 2)
	# Клумбы и фонари вдоль аллеи
	var flowers := [Color(0.86, 0.18, 0.22), Color(0.95, 0.78, 0.20), Color(0.90, 0.90, 0.95), Color(0.62, 0.30, 0.70)]
	for sx in [-1.0, 1.0]:
		for k in range(3):
			var c := Vector3(sx * 6.2, 0.1, -29.0 + 5.5 * k)
			_flower_bed(root, c, flowers[(k + int(sx) + 1) % 4])
			_park_lamp(root, c + Vector3(-sx * 1.2, 0, 2.7))

static func _flower_bed(root: Node3D, c: Vector3, col: Color) -> void:
	var A := AlmatyArchitectureFactory
	CityDetailFactory._thin(root, c + Vector3(0, 0.12, 0), Vector3(2.0, 0.24, 3.4), A._mat(Color(0.70, 0.68, 0.64), 0.9))
	var winter := GameSettings.is_winter_season()
	CityDetailFactory._thin(root, c + Vector3(0, 0.25, 0), Vector3(1.8, 0.08, 3.2), A._mat(Color(0.93, 0.95, 0.98) if winter else Color(0.24, 0.40, 0.18), 0.95))
	if winter or not VisualMaterials._is_hq():
		if not winter:
			CityDetailFactory._thin(root, c + Vector3(0, 0.32, 0), Vector3(1.5, 0.10, 2.9), A._mat(col, 0.9))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(c.z * 17.0 + c.x))
	for k in range(26):
		var p := c + Vector3(rng.randf_range(-0.78, 0.78), rng.randf_range(0.34, 0.44), rng.randf_range(-1.45, 1.45))
		CityDetailFactory._thin(root, p, Vector3(0.15, 0.09, 0.15), A._mat(col, 0.8))

static func _park_lamp(root: Node3D, p: Vector3) -> void:
	var A := AlmatyArchitectureFactory
	var iron := A._mat(Color(0.12, 0.17, 0.15), 0.5, 0.4)
	A._cyl8(root, p + Vector3(0, 0.2, 0), 0.10, 0.16, 0.4, iron)
	A._cyl8(root, p + Vector3(0, 1.7, 0), 0.045, 0.06, 3.0, iron)
	var globe := A._mat(Color(0.98, 0.95, 0.85), 0.3)
	if GameSettings.is_dark_time():
		globe.emission_enabled = true
		globe.emission = Color(1.0, 0.86, 0.60)
		globe.emission_energy_multiplier = 2.4
	for sx in [-0.32, 0.32]:
		CityDetailFactory._thin(root, p + Vector3(sx * 0.5, 3.1, 0), Vector3(0.34, 0.04, 0.04), iron)
		A._sphere(root, p + Vector3(sx, 3.32, 0), Vector3(0.17, 0.17, 0.17), globe)

static func _fountain(root: Node3D, c: Vector3) -> void:
	var stone := AlmatyArchitectureFactory._mat(Color(0.78, 0.76, 0.72), 0.7)
	var winter := GameSettings.is_winter_season()
	var water := AlmatyArchitectureFactory._mat(Color(0.88, 0.92, 0.96) if winter else Color(0.22, 0.50, 0.62), 0.08, 0.2)
	var parts := [
		FacadeKit.lathe(PackedVector2Array([Vector2(3.4, 0), Vector2(3.4, 0.55), Vector2(3.05, 0.55), Vector2(3.05, 0.35)]), 24, stone),
		FacadeKit.lathe(PackedVector2Array([Vector2(3.05, 0.42), Vector2(0.0, 0.42)]), 24, water),
		FacadeKit.lathe(PackedVector2Array([Vector2(0.45, 0.3), Vector2(0.28, 1.2), Vector2(1.5, 1.55), Vector2(1.5, 1.68), Vector2(0.3, 1.6), Vector2(0.18, 2.3), Vector2(0.75, 2.5), Vector2(0.75, 2.6), Vector2(0.0, 2.6)]), 20, stone)]
	for p in parts:
		p.position = c
		root.add_child(p)
	AlmatyArchitectureFactory._add_box_collision(root, Transform3D(Basis(), c + Vector3(0, 0.4, 0)), Vector3(5.6, 0.8, 5.6))
	if winter:
		return
	# струи — полупрозрачные «зонтики»
	var jet := StandardMaterial3D.new()
	jet.albedo_color = Color(0.86, 0.94, 1.0, 0.42)
	jet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet.cull_mode = BaseMaterial3D.CULL_DISABLED
	jet.roughness = 0.1
	for prof in [[Vector2(0.03, 2.6), Vector2(0.12, 3.5), Vector2(0.45, 3.65), Vector2(0.8, 3.1), Vector2(1.0, 1.7)], [Vector2(1.5, 1.66), Vector2(1.9, 1.4), Vector2(2.1, 0.45)]]:
		var j := FacadeKit.lathe(PackedVector2Array(prof), 20, jet)
		j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.position = c
		root.add_child(j)

# Вознесенский собор: жёлтые стены, белый декор, пять ромбовидно-цветных куполов и колокольня над входом (смотрит на -Z)
static func cathedral(root: Node3D, pos: Vector3) -> void:
	var A := AlmatyArchitectureFactory
	var b := Node3D.new()
	b.name = "AscensionCathedral"
	b.position = pos
	root.add_child(b)
	var wall := A._mat(Color(0.945, 0.79, 0.41), 0.85)
	var white := A._mat(Color(0.98, 0.96, 0.90), 0.75)
	var base := A._mat(Color(0.52, 0.48, 0.45), 0.9)
	var roof := A._mat(Color(0.92, 0.95, 0.98) if GameSettings.is_winter_season() else Color(0.22, 0.44, 0.34), 0.7)
	var gold := A._mat(Color(0.96, 0.76, 0.22), 0.28, 0.6)
	var dome := FacadeKit.picture_mat("dome", FacadeKit.DOME)
	var win := FacadeKit.picture_mat("arch_win", ARCH_WINDOW)

	CityDetailFactory._thin(b, Vector3(0, 0.6, 2.0), Vector3(19.4, 1.2, 31.4), base)
	A._box(b, Vector3(0, 6.6, 2.0), Vector3(14.0, 11.0, 30.0), wall)   # неф
	A._box(b, Vector3(0, 6.6, 3.0), Vector3(19.0, 11.0, 12.0), wall)   # трансепт
	A._box(b, Vector3(0, 9.6, -13.6), Vector3(7.4, 17.0, 6.4), wall)   # колокольня
	for y in [1.9, 7.0, 11.8]:
		CityDetailFactory._thin(b, Vector3(0, y, 2.0), Vector3(14.35, 0.28, 30.35), white)
		CityDetailFactory._thin(b, Vector3(0, y, 3.0), Vector3(19.35, 0.28, 12.35), white)
		CityDetailFactory._thin(b, Vector3(0, y, -13.6), Vector3(7.75, 0.28, 6.75), white)
	CityDetailFactory._thin(b, Vector3(0, 18.1, -13.6), Vector3(8.2, 0.4, 7.2), white)
	_gable(b, Vector3(0, 12.1, 2.0), 15.2, 31.0, 2.8, false, roof)
	_gable(b, Vector3(0, 12.1, 3.0), 13.0, 20.0, 2.8, true, roof)

	# белые угловые пилястры
	for sx in [-1.0, 1.0]:
		for z in [-13.0, -6.0, 9.2, 17.0]:
			CityDetailFactory._thin(b, Vector3(sx * 7.02, 6.6, z), Vector3(0.24, 10.6, 0.7), white)
		for z in [-2.7, 8.7]:
			CityDetailFactory._thin(b, Vector3(sx * 9.52, 6.6, z), Vector3(0.24, 10.6, 0.7), white)
		for z in [-16.6, -10.7]:
			CityDetailFactory._thin(b, Vector3(sx * 3.7, 9.6, z), Vector3(0.36, 16.6, 0.5), white)

	# арочные окна в два яруса
	var fk := FacadeKit.new()
	var full := Rect2(0, 0, 1, 1)
	for sx in [-1.0, 1.0]:
		var n := Vector3(sx, 0, 0)
		for y in [4.4, 9.4]:
			for z in [-8.6, 11.4, 14.6]:
				fk.quad(Vector3(sx * 7.05, y, z), 1.7, 3.6, n, full)
			for z in [0.0, 3.0, 6.0]:
				fk.quad(Vector3(sx * 9.55, y, z), 1.7, 3.6, n, full)
			fk.quad(Vector3(sx * 5.6, y, -13.06), 1.5, 3.4, Vector3(0, 0, -1), full)
			for x in [2.0, 5.0]:
				fk.quad(Vector3(sx * x, y, 17.06), 1.6, 3.6, Vector3(0, 0, 1), full)
		for y in [9.6, 14.8]:
			fk.quad(Vector3(sx * 3.75, y, -13.6), 1.9, 4.2, n, full)
	for y in [9.6, 14.8]:
		fk.quad(Vector3(0, y, -16.85), 2.1, 4.4, Vector3(0, 0, -1), full)
	fk.commit(b, win)
	var dk := FacadeKit.new()
	dk.quad(Vector3(0, 4.0, -16.86), 4.2, 5.6, Vector3(0, 0, -1), full)
	dk.commit(b, FacadeKit.picture_mat("arch_door", ARCH_DOOR))
	for k in range(5):
		CityDetailFactory._thin(b, Vector3(0, 0.12 + 0.24 * k, -19.0 + 0.42 * k), Vector3(8.0 - 0.3 * k, 0.24, 4.6 - 0.84 * k + 1.0), base)

	# пять куполов на барабанах + шатёр колокольни
	_dome(b, Vector3(0, 13.6, 3.0), 3.7, 5.6, dome, win, white, gold)
	for sx in [-1.0, 1.0]:
		for z in [-2.2, 10.6]:
			_dome(b, Vector3(sx * 5.4, 12.4, z), 1.65, 4.4, dome, win, white, gold)
	_spire(b, Vector3(0, 18.3, -13.6), dome, gold, white)

static func _dome(b: Node3D, p: Vector3, r: float, drum_h: float, dome: Material, win: Material, white: Material, gold: Material) -> void:
	var fk := FacadeKit.new()
	for k in range(8):
		var a := TAU * float(k) / 8.0
		var n := Vector3(sin(a), 0, cos(a))
		var side := 2.0 * r * tan(PI / 8.0)
		fk.quad(p + n * r + Vector3(0, drum_h * 0.5, 0), side, drum_h, n, Rect2(0, 0, 1, 1))
	fk.commit(b, win)
	var ring := FacadeKit.lathe(PackedVector2Array([Vector2(r * 1.06, 0), Vector2(r * 1.24, 0.12), Vector2(r * 1.24, 0.5), Vector2(r * 1.0, 0.62)]), 20, white)
	ring.position = p + Vector3(0, drum_h, 0)
	b.add_child(ring)
	var prof := PackedVector2Array()
	for t in [[1.02, 0.0], [1.14, 0.28], [1.16, 0.58], [1.04, 0.95], [0.78, 1.32], [0.46, 1.62], [0.20, 1.86], [0.09, 2.08], [0.05, 2.25]]:
		prof.append(Vector2(t[0] * r, t[1] * r))
	var d := FacadeKit.lathe(prof, 24, dome)
	d.position = p + Vector3(0, drum_h + 0.6, 0)
	b.add_child(d)
	_cross(b, p + Vector3(0, drum_h + 0.6 + 2.2 * r, 0), 0.5 + r * 0.35, gold)

static func _spire(b: Node3D, p: Vector3, dome: Material, gold: Material, white: Material) -> void:
	var ring := FacadeKit.lathe(PackedVector2Array([Vector2(3.9, 0), Vector2(3.9, 0.5), Vector2(3.4, 0.7)]), 8, white)
	ring.position = p
	b.add_child(ring)
	var tent := FacadeKit.lathe(PackedVector2Array([Vector2(3.4, 0), Vector2(2.35, 3.6), Vector2(1.25, 7.4), Vector2(0.7, 9.2)]), 8, dome)
	tent.position = p + Vector3(0, 0.6, 0)
	b.add_child(tent)
	var top := FacadeKit.lathe(PackedVector2Array([Vector2(0.6, 0), Vector2(1.0, 0.5), Vector2(0.9, 1.1), Vector2(0.4, 1.8), Vector2(0.06, 2.5)]), 16, gold)
	top.position = p + Vector3(0, 9.7, 0)
	b.add_child(top)
	_cross(b, p + Vector3(0, 12.1, 0), 1.7, gold)

static func _cross(b: Node3D, p: Vector3, h: float, gold: Material) -> void:
	var t := h * 0.09
	CityDetailFactory._thin(b, p + Vector3(0, h * 0.5, 0), Vector3(t, h, t), gold)
	CityDetailFactory._thin(b, p + Vector3(0, h * 0.68, 0), Vector3(h * 0.56, t, t), gold)
	CityDetailFactory._thin(b, p + Vector3(0, h * 0.86, 0), Vector3(h * 0.28, t, t), gold)

# Двускатная крыша; along_x — конёк вдоль X
static func _gable(b: Node3D, c: Vector3, span: float, length: float, rise: float, along_x: bool, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(span, rise, length)
	pm.material = m
	mi.mesh = pm
	mi.position = c + Vector3(0, rise * 0.5, 0)
	if along_x:
		mi.rotation_degrees.y = 90.0
	b.add_child(mi)

# Объёмные буквы «АЛМАТЫ» с красным яблоком (апорт)
static func almaty_letters(root: Node3D, pos: Vector3, yaw_deg: float) -> void:
	var A := AlmatyArchitectureFactory
	var b := Node3D.new()
	b.name = "AlmatyLetters"
	b.position = pos
	b.rotation_degrees.y = yaw_deg
	root.add_child(b)
	A._box(b, Vector3(0, 0.22, 0), Vector3(14.6, 0.44, 1.8), A._mat(Color(0.32, 0.34, 0.37), 0.8))
	VehicleModelFactory.add_text(b, "АЛМАТЫ", Vector3(-1.4, 1.5, 0), 0.0, 1.95, A._mat(Color(0.98, 0.98, 0.97), 0.45), 0.6)
	var apple := FacadeKit.lathe(PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.45, 0.0), Vector2(0.85, 0.30), Vector2(1.08, 0.85), Vector2(1.02, 1.35), Vector2(0.68, 1.72), Vector2(0.32, 1.74), Vector2(0.0, 1.52)]), 24, A._mat(Color(0.80, 0.10, 0.12), 0.28))
	apple.position = Vector3(6.0, 0.44, 0)
	b.add_child(apple)
	A._cyl8(b, Vector3(6.0, 2.25, 0), 0.05, 0.07, 0.7, A._mat(Color(0.35, 0.22, 0.12), 0.8))
	A._sphere(b, Vector3(6.38, 2.42, 0), Vector3(0.42, 0.07, 0.2), A._mat(Color(0.30, 0.62, 0.24), 0.6))

# --- Канатная дорога на Кок-Тобе ---
static func koktobe_cable_car(parent: Node3D) -> void:
	var A := AlmatyArchitectureFactory
	var root := Node3D.new()
	root.name = "KokTobeCableCar"
	parent.add_child(root)
	var a := Vector3(150.0, 7.0, 104.0)
	var z := Vector3(177.0, 49.5, 236.0)
	var steel := A._mat(Color(0.62, 0.66, 0.70), 0.45, 0.5)
	var white := A._mat(Color(0.94, 0.95, 0.96), 0.5)
	var red := A._mat(Color(0.82, 0.16, 0.14), 0.5)
	var dir := (z - a)
	var yaw := atan2(dir.x, dir.z)
	# нижняя станция
	var st := Node3D.new()
	st.position = Vector3(a.x, 0, a.z)
	st.rotation.y = yaw
	root.add_child(st)
	A._box(st, Vector3(0, 2.2, -3.0), Vector3(11.0, 4.4, 10.0), white)
	CityDetailFactory._thin(st, Vector3(0, 9.6, -2.0), Vector3(12.5, 0.4, 13.0), red)
	for sx in [-5.4, 5.4]:
		for sz in [-7.0, 3.0]:
			CityDetailFactory._thin(st, Vector3(sx, 7.0, sz), Vector3(0.4, 5.2, 0.4), steel)
	var fk := FacadeKit.new()
	for k in range(4):
		fk.cell(Vector3(-3.9 + 2.6 * k, 1.7, -8.04), 2.4, 2.7, Vector3(0, 0, -1), FacadeKit.DOOR_GLASS)
		for sx in [-1.0, 1.0]:
			fk.cell(Vector3(sx * 5.54, 2.2, -6.9 + 2.5 * k), 2.2, 2.4, Vector3(sx, 0, 0), 4 + k % 2)
	fk.commit(st, FacadeKit.windows_mat())
	for yy in [[180.0, -8.12], [0.0, 4.55]]:
		VehicleModelFactory.add_text(st, "КӨКТӨБЕ", Vector3(0, 8.6 if yy[0] == 0.0 else 3.85, yy[1]), yy[0], 0.85, red)
	# верхняя станция
	var tp := Node3D.new()
	tp.position = z
	tp.rotation.y = yaw
	root.add_child(tp)
	CityDetailFactory._thin(tp, Vector3(0, -4.0, 3.5), Vector3(11.0, 5.0, 9.0), white)
	CityDetailFactory._thin(tp, Vector3(0, 2.6, 2.5), Vector3(12.5, 0.4, 12.0), red)
	for sx in [-5.4, 5.4]:
		CityDetailFactory._thin(tp, Vector3(sx, 0.5, 6.0), Vector3(0.4, 4.4, 0.4), steel)
	# опора посередине
	var car := CableCar3D.new()
	car.name = "Cabins"
	car.from = a
	car.to = z
	var t := 0.45
	var top := car.point(t)
	var ground_y := 6.0
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	for sx in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, top.y + 1.0 - ground_y + 8.0, 0.5)
		bm.material = steel
		leg.mesh = bm
		leg.position = Vector3(top.x, (top.y + 1.0 + ground_y - 8.0) * 0.5, top.z) + side * sx * 1.6
		leg.rotation = Vector3(0, yaw, sx * 0.09)
		root.add_child(leg)
	var arm := MeshInstance3D.new()
	var abm := BoxMesh.new()
	abm.size = Vector3(7.4, 0.5, 0.6)
	abm.material = steel
	arm.mesh = abm
	arm.position = top + Vector3(0, 0.35, 0)
	arm.rotation.y = yaw
	root.add_child(arm)
	# тросы — ломаная с провисом
	for sx in [-1.0, 1.0]:
		for k in range(16):
			var p0: Vector3 = car.point(k / 16.0) + side * sx * CableCar3D.HALF_GAP
			var p1: Vector3 = car.point((k + 1) / 16.0) + side * sx * CableCar3D.HALF_GAP
			var seg := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.09, 0.09, p0.distance_to(p1))
			sm.material = A._mat(Color(0.18, 0.19, 0.21), 0.6)
			seg.mesh = sm
			seg.transform = Transform3D(Basis.looking_at(p1 - p0), (p0 + p1) * 0.5)
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(seg)
	root.add_child(car)
