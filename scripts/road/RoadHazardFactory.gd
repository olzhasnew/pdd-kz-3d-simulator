class_name RoadHazardFactory
extends RefCounted

# Локальный участок «черного гололеда» (снижает сцепление шин до 0.85)
static func spawn_black_ice_patch(parent: Node3D, pos: Vector3, width: float = 6.5, length: float = 14.0) -> void:
	var trigger := IcePatchTrigger.new()
	trigger.position = pos
	parent.add_child(trigger)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.2, length)
	col.shape = box
	col.position.y = 0.5
	trigger.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.03, length)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.82, 0.96, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic = 0.45
	bm.material = mat
	mi.mesh = bm
	mi.position.y = 0.025
	trigger.add_child(mi)

# Участок дорожных работ с конусами, барьером и знаком 1.23 (требует объезда с поворотником)
static func spawn_roadworks_zone(parent: Node3D, pos: Vector3, yaw_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var barrier := StaticBody3D.new()
	barrier.add_to_group("obstacles")
	barrier.add_to_group("roadworks")
	root.add_child(barrier)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 1.0, 8.0)
	col.shape = box
	col.position.y = 0.5
	barrier.add_child(col)

	var orange_m := StandardMaterial3D.new()
	orange_m.albedo_color = Color(0.96, 0.44, 0.06)
	var white_m := StandardMaterial3D.new()
	white_m.albedo_color = Color(0.95, 0.95, 0.95)
	var beacon_m := StandardMaterial3D.new()
	beacon_m.albedo_color = Color(1.0, 0.78, 0.08)
	beacon_m.emission_enabled = true
	beacon_m.emission = Color(1.0, 0.75, 0.05)
	beacon_m.emission_energy_multiplier = 3.0

	# Ограждение спереди и сзади + желтый маяк
	for bz in [-3.8, 3.8]:
		var b_mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.6, 0.85, 0.25)
		bm.material = orange_m
		b_mi.mesh = bm
		b_mi.position = Vector3(0, 0.45, bz)
		barrier.add_child(b_mi)

		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(2.64, 0.22, 0.28)
		sm.material = white_m
		stripe.mesh = sm
		stripe.position = Vector3(0, 0.55, bz)
		barrier.add_child(stripe)

	var lamp := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.26, 0.26, 0.26)
	lm.material = beacon_m
	lamp.mesh = lm
	lamp.position = Vector3(0, 1.05, 3.8)
	root.add_child(lamp)

	# 4 конуса по бокам зоны ремонта
	for cz in [-2.0, 0.0, 2.0, 5.2]:
		var c_mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.22
		cm.height = 0.65
		cm.material = orange_m
		c_mi.mesh = cm
		c_mi.position = Vector3(-1.35, 0.32, cz)
		root.add_child(c_mi)

	RoadSignFactory.spawn_sign(root, Vector3(1.5, 0.0, 6.2), RoadSignFactory.SignType.ROADWORKS_1_23)

# «Лежачий полицейский» возле школы
static func spawn_speed_bump(parent: Node3D, pos: Vector3, width: float = 15.0, yaw_deg: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var trig := SpeedBumpTrigger.new()
	root.add_child(trig)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.2, 0.9)
	col.shape = box
	col.position.y = 0.5
	trig.add_child(col)

	var black_m := StandardMaterial3D.new()
	black_m.albedo_color = Color(0.10, 0.10, 0.11)
	var yellow_m := StandardMaterial3D.new()
	yellow_m.albedo_color = Color(0.96, 0.78, 0.08)

	var seg_w := 1.0
	var x := -width * 0.5 + seg_w * 0.5
	var idx := 0
	while x < width * 0.5:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(seg_w, 0.10, 0.65)
		bm.material = yellow_m if (idx % 2 == 0) else black_m
		mi.mesh = bm
		mi.position = Vector3(x, 0.05, 0)
		root.add_child(mi)
		x += seg_w
		idx += 1
