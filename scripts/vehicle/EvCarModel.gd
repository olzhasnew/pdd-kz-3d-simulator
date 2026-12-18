class_name EvCarModel
extends Node
# v8.2: реалистичная 3D-модель современного электромобиля для машины игрока.
# Модель: «Car Concept» из Khronos glTF Sample Assets (автор Eric Chadwick,
# Darmstadt Graphics Group, лицензия CC BY 4.0; основа — CC0-модель Unity Fan).
# Логотипы Khronos скрыты, номер заменён на казахстанский.

const GLB_PATH := "res://assets/vehicles/concept_car.glb"
const SCALE := 0.964
# Центры колёс в координатах модели (замерено по сетке шин)
const WHEEL_X := 0.982
const WHEEL_Y := 0.3838
const WHEEL_ZF := 1.485
const WHEEL_ZR := -1.314
const TIRE_RADIUS := 0.492
# Точка крепления подвески по высоте и высота центра колеса в покое (замер теста)
const WHEEL_MOUNT_Y := 0.49
const WHEEL_REST_Y := 0.35

var car: PlayerCarController
var brake_mat: StandardMaterial3D
var head_mat: StandardMaterial3D
var blink_front_l: MeshInstance3D
var blink_front_r: MeshInstance3D
var blink_rear_l: MeshInstance3D
var blink_rear_r: MeshInstance3D

static func apply(target: PlayerCarController, visual_root: Node3D) -> bool:
	if not ResourceLoader.exists(GLB_PATH):
		return false
	var packed := load(GLB_PATH) as PackedScene
	if not packed:
		return false
	var inst := packed.instantiate() as Node3D
	inst.name = "EvBody"
	inst.scale = Vector3.ONE * SCALE
	inst.position = Vector3(0.0, WHEEL_REST_Y - WHEEL_Y * SCALE, -(WHEEL_ZF + WHEEL_ZR) * 0.5 * SCALE)
	visual_root.add_child(inst)
	# Снаружи — вся модель; в виде из салона её скрываем, там свой 3D-салон
	inst.add_to_group("exterior_cabin_mesh")

	var driver := EvCarModel.new()
	driver.name = "EvLightsDriver"
	driver.car = target
	target.add_child(driver)

	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.93, 0.94, 0.95)
	paint.metallic = 0.35
	paint.roughness = 0.28
	paint.clearcoat_enabled = true
	paint.clearcoat = 1.0
	paint.clearcoat_roughness = 0.05
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.09, 0.095, 0.105)
	trim.metallic = 0.6
	trim.roughness = 0.35
	trim.clearcoat_enabled = true
	trim.clearcoat = 0.7
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.05, 0.07, 0.09, 0.55)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.85
	glass.roughness = 0.03
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var signal_lens := StandardMaterial3D.new()
	signal_lens.albedo_color = Color(0.35, 0.2, 0.05)
	signal_lens.roughness = 0.2
	driver.brake_mat = StandardMaterial3D.new()
	driver.brake_mat.albedo_color = Color(0.25, 0.01, 0.01)
	driver.brake_mat.roughness = 0.2
	driver.brake_mat.emission_enabled = true
	driver.brake_mat.emission = Color(1.0, 0.04, 0.02)
	driver.brake_mat.emission_energy_multiplier = 0.6
	driver.head_mat = StandardMaterial3D.new()
	driver.head_mat.albedo_color = Color(0.2, 0.22, 0.25)
	driver.head_mat.roughness = 0.1
	driver.head_mat.emission_enabled = true
	driver.head_mat.emission = Color(0.85, 0.92, 1.0)
	driver.head_mat.emission_energy_multiplier = 2.0

	var wheel_src := {}
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var parent_name := String(mi.get_parent().name)
		if parent_name.begins_with("Wheel"):
			if parent_name == "WheelRearL" or parent_name == "WheelRearR":
				if not mi.name.contains("BrakePad"):
					if not wheel_src.has(parent_name):
						wheel_src[parent_name] = []
					var rel := mi.transform
					var pn := mi.get_parent()
					while pn and pn != inst:
						if pn is Node3D:
							rel = (pn as Node3D).transform * rel
						pn = pn.get_parent()
					wheel_src[parent_name].append([mi.mesh, rel])
			continue
		if mi.name == "License Plate" or mi.name == "InteriorSteeringEmblem":
			mi.visible = false
			continue
		for si in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(si)
			if not mat:
				continue
			var n := String(mat.resource_name)
			if n.begins_with("Paint 1"):
				mi.set_surface_override_material(si, paint)
			elif n.begins_with("Paint 2"):
				mi.set_surface_override_material(si, trim)
			elif n == "Glass":
				mi.set_surface_override_material(si, glass)
			elif n == "Signallight":
				mi.set_surface_override_material(si, signal_lens)
			elif n == "Brakelight":
				mi.set_surface_override_material(si, driver.brake_mat)
			elif n == "Headlight":
				mi.set_surface_override_material(si, driver.head_mat)
			elif n.begins_with("Interior 3"):
				var seat := StandardMaterial3D.new()
				seat.albedo_color = Color(0.12, 0.1, 0.09)
				seat.roughness = 0.6
				mi.set_surface_override_material(si, seat)
	# Модельные колёса (передние в исходнике повернуты) убираем, ставим копии задних на все 4 оси
	for wn in ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"]:
		var w := inst.find_child(wn, true, false)
		if w:
			w.queue_free()

	var wheel_map := {"WheelFL": ["WheelRearL", 1.0, WHEEL_ZF], "WheelFR": ["WheelRearR", -1.0, WHEEL_ZF],
		"WheelRL": ["WheelRearL", 1.0, WHEEL_ZR], "WheelRR": ["WheelRearR", -1.0, WHEEL_ZR]}
	for wheel_name in wheel_map:
		var wheel := target.get_node_or_null(wheel_name) as VehicleWheel3D
		if not wheel:
			continue
		var info: Array = wheel_map[wheel_name]
		for c in wheel.get_children():
			if c is MeshInstance3D:
				c.visible = false
		var z_car: float = (float(info[2]) - (WHEEL_ZF + WHEEL_ZR) * 0.5) * SCALE
		wheel.position = Vector3(float(info[1]) * WHEEL_X * SCALE, WHEEL_MOUNT_Y, z_car)
		wheel.wheel_radius = TIRE_RADIUS * SCALE
		# точка крепления колеса запоминается при входе в дерево — переподключаем колесо
		target.remove_child(wheel)
		target.add_child(wheel)
		var src_center := Vector3(float(info[1]) * WHEEL_X, WHEEL_Y, -1.314)
		var holder := Node3D.new()
		holder.name = "EvWheelVisual"
		wheel.add_child(holder)
		for entry in wheel_src.get(info[0], []):
			var vis := MeshInstance3D.new()
			vis.mesh = entry[0]
			vis.transform = Transform3D(Basis.from_scale(Vector3.ONE * SCALE), -src_center * SCALE) * (entry[1] as Transform3D)
			holder.add_child(vis)

	var col := target.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col and col.shape is BoxShape3D:
		var box := (col.shape as BoxShape3D).duplicate() as BoxShape3D
		box.size = Vector3(2.0, 0.9, 4.1)
		col.shape = box
		col.position = Vector3(0.0, 0.62, 0.05)

	# Фары и поворотники — по углам новой модели
	var front_z := 2.08
	var rear_z := -1.86
	for pair in [["HeadlightLeft", 0.62], ["HeadlightRight", -0.62]]:
		var hl := target.get_node_or_null(pair[0]) as Node3D
		if hl:
			hl.position = Vector3(float(pair[1]), 0.55, front_z)
	driver.blink_front_l = _blinker(target, Vector3(0.84, 0.55, front_z - 0.12))
	driver.blink_front_r = _blinker(target, Vector3(-0.84, 0.55, front_z - 0.12))
	driver.blink_rear_l = _blinker(target, Vector3(0.78, 0.78, rear_z + 0.12))
	driver.blink_rear_r = _blinker(target, Vector3(-0.78, 0.78, rear_z + 0.12))
	for old_name in ["BlinkerLeftMesh", "BlinkerRightMesh"]:
		var old := target.get_node_or_null(old_name) as Node3D
		if old:
			old.position.y = -50.0 # старые кубики прячем под землю, видимостью управляет контроллер

	_build_plate(inst.get_parent() as Node3D, Vector3(0.0, 0.2, 2.26), false)
	_build_plate(inst.get_parent() as Node3D, Vector3(0.0, 0.3, -1.985), true)
	_build_school_sign(inst.get_parent() as Node3D)
	return true

static func _blinker(target: Node3D, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.2, 0.05, 0.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.05)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.55, 0.05)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = mat
	m.mesh = bm
	m.position = pos
	m.visible = false
	target.add_child(m)
	return m

static func _build_plate(root: Node3D, pos: Vector3, rear: bool) -> void:
	var plate := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.52, 0.115, 0.012)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.97, 0.98)
	mat.roughness = 0.35
	bm.material = mat
	plate.mesh = bm
	plate.position = pos
	if rear:
		plate.rotation_degrees.y = 180.0
	root.add_child(plate)
	var lbl := Label3D.new()
	lbl.text = "777 ABA 02"
	lbl.font_size = 42
	lbl.pixel_size = 0.0018
	lbl.modulate = Color(0.05, 0.05, 0.08)
	lbl.outline_size = 0
	lbl.position = Vector3(0.03, 0.0, 0.008)
	plate.add_child(lbl)
	var flag := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.07, 0.1, 0.004)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.0, 0.62, 0.78)
	fm.material = fmat
	flag.mesh = fm
	flag.position = Vector3(-0.215, 0.0, 0.008)
	plate.add_child(flag)

# Опознавательный знак «Учебное транспортное средство» (белый треугольник с красной каймой и буквой «У»)
static func _build_school_sign(root: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "SchoolSignU"
	holder.position = Vector3(0.0, 1.10, -0.05)
	root.add_child(holder)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.03, 0.12)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.1, 0.1, 0.11)
	bm.material = dark
	base.mesh = bm
	holder.add_child(base)
	for side in [1.0, -1.0]:
		var red := _triangle_mesh(0.38, Color(0.85, 0.06, 0.06))
		red.position = Vector3(0.0, 0.03, 0.012 * side)
		red.rotation_degrees.y = 0.0 if side > 0.0 else 180.0
		holder.add_child(red)
		var white := _triangle_mesh(0.29, Color(0.97, 0.97, 0.97))
		white.position = Vector3(0.0, 0.055, 0.016 * side)
		white.rotation_degrees.y = 0.0 if side > 0.0 else 180.0
		holder.add_child(white)
		var lbl := Label3D.new()
		lbl.text = "У"
		lbl.font_size = 96
		lbl.pixel_size = 0.0012
		lbl.modulate = Color(0.02, 0.02, 0.02)
		lbl.outline_size = 0
		lbl.position = Vector3(0.0, 0.135, 0.02 * side)
		lbl.rotation_degrees.y = 0.0 if side > 0.0 else 180.0
		holder.add_child(lbl)

static func _triangle_mesh(side_len: float, color: Color) -> MeshInstance3D:
	var h := side_len * 0.866
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, 1))
	st.add_vertex(Vector3(-side_len * 0.5, 0.0, 0.0))
	st.add_vertex(Vector3(0.0, h, 0.0))
	st.add_vertex(Vector3(side_len * 0.5, 0.0, 0.0))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi

func _process(_delta: float) -> void:
	if not car:
		return
	var braking := car.brake > 2.0 or Input.get_action_strength("brake") > 0.1
	if brake_mat:
		var tail := 0.6 + (1.2 if car.headlights_on else 0.0)
		brake_mat.emission_energy_multiplier = 6.0 if braking else tail
	if head_mat:
		head_mat.emission_energy_multiplier = (9.0 if car.high_beam_on else 6.0) if car.headlights_on else 1.6
	var l_src := car.get_node_or_null("BlinkerLeftMesh") as Node3D
	var r_src := car.get_node_or_null("BlinkerRightMesh") as Node3D
	var l_on := l_src != null and l_src.visible
	var r_on := r_src != null and r_src.visible
	if blink_front_l: blink_front_l.visible = l_on
	if blink_rear_l: blink_rear_l.visible = l_on
	if blink_front_r: blink_front_r.visible = r_on
	if blink_rear_r: blink_rear_r.visible = r_on
