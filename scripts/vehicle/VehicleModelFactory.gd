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

	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = body_color
	paint_mat.metallic = 0.45
	paint_mat.roughness = 0.22

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.12, 0.17, 0.23, 0.88)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.7

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.08, 0.09, 0.1)
	trim_mat.roughness = 0.6

	_add_box(visual_root, Vector3(0, 0.56, 0), Vector3(width, 0.54, length), paint_mat)
	_add_box(visual_root, Vector3(0, 0.84, length * 0.28), Vector3(width * 0.94, 0.16, length * 0.34), paint_mat)
	_add_box(visual_root, Vector3(0, 0.86, -length * 0.32), Vector3(width * 0.92, 0.18, length * 0.26), paint_mat)
	var cabin_glass := _add_box_named(visual_root, "ExteriorCabinGlass", Vector3(0, 1.14, -0.08), Vector3(width * 0.84, 0.48, length * 0.46), glass_mat)
	cabin_glass.add_to_group("exterior_cabin_mesh")
	_add_box(visual_root, Vector3(0, 1.39, -0.08), Vector3(width * 0.80, 0.06, length * 0.40), paint_mat)

	_add_box(visual_root, Vector3(0, 0.46, length * 0.5 + 0.04), Vector3(width * 0.96, 0.32, 0.12), trim_mat)
	_add_box(visual_root, Vector3(0, 0.46, -length * 0.5 - 0.04), Vector3(width * 0.96, 0.32, 0.12), trim_mat)
	_add_box(visual_root, Vector3(0, 0.66, length * 0.5 + 0.02), Vector3(width * 0.56, 0.22, 0.06), trim_mat)

	_add_box(visual_root, Vector3(width * 0.54, 0.98, 0.65), Vector3(0.22, 0.12, 0.14), paint_mat)
	_add_box(visual_root, Vector3(-width * 0.54, 0.98, 0.65), Vector3(0.22, 0.12, 0.14), paint_mat)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.95, 0.98, 1.0)
	head_mat.emission_enabled = true
	head_mat.emission = Color(0.9, 0.95, 1.0)
	head_mat.emission_energy_multiplier = 1.4
	_add_box(visual_root, Vector3(width * 0.36, 0.68, length * 0.5 + 0.02), Vector3(0.34, 0.14, 0.06), head_mat)
	_add_box(visual_root, Vector3(-width * 0.36, 0.68, length * 0.5 + 0.02), Vector3(0.34, 0.14, 0.06), head_mat)

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.85, 0.08, 0.08)
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(0.9, 0.1, 0.1)
	tail_mat.emission_energy_multiplier = 1.2
	_add_box(visual_root, Vector3(width * 0.36, 0.72, -length * 0.5 - 0.02), Vector3(0.38, 0.16, 0.06), tail_mat)
	_add_box(visual_root, Vector3(-width * 0.36, 0.72, -length * 0.5 - 0.02), Vector3(0.38, 0.16, 0.06), tail_mat)

	if has_school_livery:
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = stripe_color
		_add_box(visual_root, Vector3(width * 0.505, 0.62, 0.0), Vector3(0.02, 0.14, length * 0.78), stripe_mat)
		_add_box(visual_root, Vector3(-width * 0.505, 0.62, 0.0), Vector3(0.02, 0.14, length * 0.78), stripe_mat)
		_add_box(visual_root, Vector3(0, 1.52, -0.08), Vector3(0.68, 0.22, 0.28), stripe_mat)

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
