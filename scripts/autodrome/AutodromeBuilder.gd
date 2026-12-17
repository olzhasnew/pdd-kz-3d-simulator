class_name AutodromeBuilder
extends Node3D

static func build_autodrome(parent: Node3D, origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "SpecTSON_Autodrome"
	root.position = origin
	parent.add_child(root)

	var pad := StaticBody3D.new()
	root.add_child(pad)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(90.0, 0.4, 140.0)
	col.shape = box
	col.position.y = -0.2
	pad.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(90.0, 0.05, 140.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.80, 0.86) if GameSettings.weather_mode == GameSettings.WeatherMode.WINTER_ICE else Color(0.18, 0.19, 0.21)
	mesh.material = mat
	mesh_inst.mesh = mesh
	mesh_inst.position.y = -0.025
	pad.add_child(mesh_inst)

	_build_estakada(root, Vector3(-22.0, 0.0, -10.0))
	_build_slalom(root, Vector3(0.0, 0.0, -10.0))
	_build_garage_box(root, Vector3(22.0, 0.0, -15.0))
	_build_autodrome_parallel_parking(root, Vector3(22.0, 0.0, 26.0))

static func _build_estakada(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Exercise_Estakada"
	holder.position = pos
	parent.add_child(holder)

	var ramp_mat := StandardMaterial3D.new()
	ramp_mat.albedo_color = Color(0.28, 0.30, 0.34)

	_add_ramp_segment(holder, Vector3(0.0, 0.95, -9.0), Vector3(5.0, 0.3, 12.0), -9.5, ramp_mat)
	_add_ramp_segment(holder, Vector3(0.0, 1.9, 0.0), Vector3(5.0, 0.3, 7.0), 0.0, ramp_mat)
	_add_ramp_segment(holder, Vector3(0.0, 0.95, 9.0), Vector3(5.0, 0.3, 12.0), 9.5, ramp_mat)

	var trigger := EstakadaTrigger.new()
	trigger.position = Vector3(0.0, 1.6, -5.5)
	trigger.rotation_degrees.x = -9.5
	holder.add_child(trigger)

	var t_col := CollisionShape3D.new()
	var t_box := BoxShape3D.new()
	t_box.size = Vector3(4.6, 2.0, 4.5)
	t_col.shape = t_box
	trigger.add_child(t_col)

static func _add_ramp_segment(parent: Node3D, pos: Vector3, size: Vector3, pitch_deg: float, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	sb.rotation_degrees.x = pitch_deg
	parent.add_child(sb)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	sb.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	sb.add_child(mi)

static func _build_slalom(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Exercise_Slalom"
	holder.position = pos
	parent.add_child(holder)

	var cone_positions := [
		Vector3(-3.2, 0.0, -24.0), Vector3(3.2, 0.0, -24.0),
		Vector3(0.0, 0.0, -14.0),
		Vector3(-3.2, 0.0, -4.0), Vector3(3.2, 0.0, -4.0),
		Vector3(0.0, 0.0, 6.0),
		Vector3(-3.2, 0.0, 16.0), Vector3(3.2, 0.0, 16.0)
	]
	for cp in cone_positions:
		_spawn_cone(holder, cp)

	var finish := ParkingBoxTrigger.new()
	finish.exercise_id = "SLALOM"
	finish.exercise_name = "Змейка"
	finish.require_reverse = false
	finish.position = Vector3(0.0, 1.0, 23.0)
	holder.add_child(finish)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 2.0, 5.0)
	col.shape = box
	finish.add_child(col)

static func _build_garage_box(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Exercise_Garage"
	holder.position = pos
	parent.add_child(holder)

	var perimeter := [
		Vector3(-1.7, 0.0, -3.0), Vector3(-1.7, 0.0, 0.0), Vector3(-1.7, 0.0, 3.0),
		Vector3(1.7, 0.0, -3.0), Vector3(1.7, 0.0, 0.0), Vector3(1.7, 0.0, 3.0),
		Vector3(-0.85, 0.0, 3.0), Vector3(0.0, 0.0, 3.0), Vector3(0.85, 0.0, 3.0)
	]
	for p in perimeter:
		_spawn_cone(holder, p)

	var box_trigger := ParkingBoxTrigger.new()
	box_trigger.exercise_id = "GARAGE"
	box_trigger.exercise_name = "Заезд в бокс (Гараж)"
	box_trigger.require_reverse = true
	box_trigger.position = Vector3(0.0, 1.0, 0.2)
	holder.add_child(box_trigger)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 2.0, 5.0)
	col.shape = box
	box_trigger.add_child(col)

static func _spawn_cone(parent: Node3D, pos: Vector3) -> void:
	var cone := AutodromeCone.new()
	cone.position = pos
	parent.add_child(cone)

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.22
	cyl.height = 0.65
	col.shape = cyl
	col.position.y = 0.32
	cone.add_child(col)

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.22
	cm.height = 0.65
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.42, 0.05)
	cm.material = mat
	mi.mesh = cm
	mi.position.y = 0.32
	cone.add_child(mi)

static func _build_autodrome_parallel_parking(parent: Node3D, pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "Exercise_ParallelParking"
	holder.position = pos
	parent.add_child(holder)

	# Ограждение конусами (правый край кармана на x = +1.35, передний и задний на z = ±3.8)
	var cones := [
		Vector3(1.35, 0.0, -3.8), Vector3(1.35, 0.0, 0.0), Vector3(1.35, 0.0, 3.8),
		Vector3(-1.35, 0.0, -3.8), Vector3(-1.35, 0.0, 3.8),
		Vector3(0.0, 0.0, -3.8), Vector3(0.0, 0.0, 3.8)
	]
	for cp in cones:
		_spawn_cone(holder, cp)

	var trigger := ParallelParkingTrigger.new()
	trigger.exercise_id = "AUTODROME_PARALLEL"
	trigger.exercise_name = "Параллельная парковка (Автодром)"
	trigger.curb_local_x = 1.35
	trigger.position = Vector3(0.0, 0.9, 0.0)
	holder.add_child(trigger)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.5, 1.8, 6.8)
	col.shape = box
	trigger.add_child(col)

	var guide := MeshInstance3D.new()
	var g_bm := BoxMesh.new()
	g_bm.size = Vector3(2.4, 0.08, 6.8)
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.15, 0.65, 1.0, 0.38)
	g_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g_mat.emission_enabled = true
	g_mat.emission = Color(0.15, 0.65, 1.0)
	guide.material_override = g_mat
	guide.mesh = g_bm
	guide.position = Vector3(0.0, -0.84, 0.0)
	trigger.add_child(guide)
	trigger.guide_frame = guide
