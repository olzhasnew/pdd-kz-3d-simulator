class_name PedestrianFactory
extends RefCounted

static func spawn_by_id(
	parent: Node3D,
	pt_a: Vector3,
	pt_b: Vector3,
	archetype_id: int,
	cw: CrosswalkTrigger = null
) -> PedestrianWalker:
	var cfg := NpcArchetypeDB.get_by_id(archetype_id)
	var ped := PedestrianWalker.new()
	ped.point_a = pt_a
	ped.point_b = pt_b
	ped.crosswalk = cw
	ped.archetype_name = cfg["name"]
	ped.walk_speed = float(cfg["speed"])
	ped.is_blind = bool(cfg.get("is_blind", false))
	ped.is_quadruped = bool(cfg.get("quadruped", false))
	var acc: String = str(cfg.get("acc", "none"))
	ped.is_wheeled = acc in ["wheelchair", "escooter", "courier_escooter", "bicycle", "courier_bike"]
	parent.add_child(ped)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34 if not ped.is_quadruped else 0.28
	cap.height = 1.75 if not ped.is_quadruped else 0.75
	col.shape = cap
	col.position.y = cap.height * 0.5
	ped.add_child(col)

	if ped.is_quadruped:
		_build_dog_figure(ped, ped, Vector3.ZERO, cfg["coat"], float(cfg["h"]), true)
		StaticMeshMerger.merge_levels(ped, 90.0)
		return ped

	var is_winter := GameSettings.is_winter_season()
	var is_rain := (GameSettings.weather_mode == GameSettings.WeatherMode.RAIN)
	var is_dark := GameSettings.is_dark_time()

	var skin_tones := [Color(0.93, 0.78, 0.66), Color(0.86, 0.68, 0.54), Color(0.78, 0.60, 0.46), Color(0.95, 0.82, 0.72)]
	var skin_mat := _mat(skin_tones[archetype_id % skin_tones.size()])
	var hair_mat := _mat(cfg["hair"])
	var coat_mat := _mat(cfg["coat"])
	var pants_mat := _mat(cfg["pants"])
	var scale_h := float(cfg["h"])

	var body_root := Node3D.new()
	body_root.scale = Vector3(scale_h, scale_h, scale_h)
	ped.add_child(body_root)
	ped.body_root = body_root

	if acc == "wheelchair":
		_build_wheelchair_rider(body_root, coat_mat, pants_mat, skin_mat, hair_mat)
		StaticMeshMerger.merge_levels(ped, 90.0)
		return ped

	# Торс: сужающийся к талии корпус + таз (зимой объемнее — пуховик)
	var tr := 0.20 if is_winter else 0.17
	_cyl(body_root, Vector3(0, 1.17, 0), tr * 0.86, tr * 1.08, 0.50, coat_mat, Vector3(1.0, 1.0, 0.62))
	_sphere(body_root, Vector3(0, 1.41, 0), tr * 1.06, coat_mat, Vector3(1.25, 0.42, 0.66))  # плечи
	_sphere(body_root, Vector3(0, 0.92, 0), tr * 0.95, pants_mat, Vector3(1.05, 0.55, 0.72)) # таз
	if is_winter:
		_cyl(body_root, Vector3(0, 1.47, 0), 0.075, 0.085, 0.07, _mat(cfg["coat"].darkened(0.25)))  # воротник/шарф

	# Светоотражающие полосы на жилетах служб и велосипедистов (светятся ночью!)
	if bool(cfg.get("hi_vis", false)):
		var hi_mat := _mat(Color(0.95, 0.98, 0.85))
		if is_dark:
			hi_mat.emission_enabled = true
			hi_mat.emission = Color(0.95, 0.98, 0.85)
			hi_mat.emission_energy_multiplier = 2.0
		_cyl(body_root, Vector3(0, 1.06, 0), tr * 0.92, tr * 0.92, 0.06, hi_mat, Vector3(1.04, 1.0, 0.68))
		_cyl(body_root, Vector3(0, 1.26, 0), tr * 1.02, tr * 1.02, 0.05, hi_mat, Vector3(1.04, 1.0, 0.68))

	# Шея, голова, лицо
	_cyl(body_root, Vector3(0, 1.50, 0), 0.05, 0.055, 0.10, skin_mat)
	_sphere(body_root, Vector3(0, 1.62, 0), 0.115, skin_mat, Vector3(0.92, 1.08, 1.0))
	var eye_m := _mat(Color(0.08, 0.06, 0.05))
	_sphere(body_root, Vector3(-0.042, 1.64, -0.100), 0.016, eye_m)
	_sphere(body_root, Vector3(0.042, 1.64, -0.100), 0.016, eye_m)
	_sphere(body_root, Vector3(0, 1.605, -0.112), 0.022, skin_mat, Vector3(0.8, 1.0, 1.0))  # нос
	_sphere(body_root, Vector3(-0.108, 1.62, 0.0), 0.025, skin_mat, Vector3(0.6, 1.0, 1.0)) # уши
	_sphere(body_root, Vector3(0.108, 1.62, 0.0), 0.025, skin_mat, Vector3(0.6, 1.0, 1.0))

	# Прическа / зимняя шапка / каска / фуражка / тюбетейка
	if acc == "hardhat":
		_sphere(body_root, Vector3(0, 1.69, 0), 0.135, _mat(Color(0.96, 0.72, 0.06)), Vector3(1.0, 0.62, 1.08))
		_cyl(body_root, Vector3(0, 1.665, -0.02), 0.155, 0.155, 0.015, _mat(Color(0.96, 0.72, 0.06)))
	elif acc == "police_cap":
		_cyl(body_root, Vector3(0, 1.72, 0), 0.135, 0.12, 0.07, _mat(Color(0.08, 0.16, 0.34)))
		_box(body_root, Vector3(0, 1.69, -0.13), Vector3(0.18, 0.015, 0.09), _mat(Color(0.05, 0.05, 0.07)))
	elif acc == "tubeteika":
		_cyl(body_root, Vector3(0, 1.725, 0), 0.105, 0.118, 0.06, _mat(Color(0.10, 0.38, 0.28)))
	elif is_winter:
		_sphere(body_root, Vector3(0, 1.68, 0.0), 0.125, _mat(Color(0.28, 0.22, 0.32)), Vector3(1.0, 0.78, 1.0))
		_sphere(body_root, Vector3(0, 1.79, 0.0), 0.035, _mat(Color(0.92, 0.92, 0.95)))  # помпон
	else:
		_sphere(body_root, Vector3(0, 1.665, 0.018), 0.124, hair_mat, Vector3(1.0, 0.82, 1.02))
		if archetype_id % 4 == 1:  # длинные волосы / хвост
			_sphere(body_root, Vector3(0, 1.53, 0.10), 0.07, hair_mat, Vector3(1.2, 1.7, 0.7))

	# Ноги: бедро + голень одной капсулой и обувь
	var shoe_m := _mat(Color(0.12, 0.10, 0.09) if archetype_id % 3 != 0 else Color(0.85, 0.85, 0.88))
	var l_leg := Node3D.new()
	l_leg.position = Vector3(-0.09, 0.88, 0)
	body_root.add_child(l_leg)
	_capsule(l_leg, Vector3(0, -0.42, 0), 0.068, 0.84, pants_mat)
	_sphere(l_leg, Vector3(0, -0.83, -0.05), 0.065, shoe_m, Vector3(0.95, 0.6, 1.7))
	ped.left_leg = l_leg

	var r_leg := Node3D.new()
	r_leg.position = Vector3(0.09, 0.88, 0)
	body_root.add_child(r_leg)
	_capsule(r_leg, Vector3(0, -0.42, 0), 0.068, 0.84, pants_mat)
	_sphere(r_leg, Vector3(0, -0.83, -0.05), 0.065, shoe_m, Vector3(0.95, 0.6, 1.7))
	ped.right_leg = r_leg

	# Руки: рукав-капсула и кисть
	var l_arm := Node3D.new()
	l_arm.position = Vector3(-(tr * 1.08 + 0.05), 1.40, 0)
	body_root.add_child(l_arm)
	_capsule(l_arm, Vector3(0, -0.24, 0), 0.05 if not is_winter else 0.062, 0.50, coat_mat)
	_sphere(l_arm, Vector3(0, -0.52, 0), 0.045, skin_mat, Vector3(0.8, 1.15, 0.9))
	ped.left_arm = l_arm

	var r_arm := Node3D.new()
	r_arm.position = Vector3(tr * 1.08 + 0.05, 1.40, 0)
	body_root.add_child(r_arm)
	_capsule(r_arm, Vector3(0, -0.24, 0), 0.05 if not is_winter else 0.062, 0.50, coat_mat)
	_sphere(r_arm, Vector3(0, -0.52, 0), 0.045, skin_mat, Vector3(0.8, 1.15, 0.9))
	ped.right_arm = r_arm

	# Аксессуары и транспорт СИМ
	match acc:
		"backpack":
			_box(body_root, Vector3(0, 1.15, 0.20), Vector3(0.32, 0.40, 0.16), _mat(Color(0.16, 0.18, 0.22)))
		"headphones":
			_box(body_root, Vector3(-0.14, 1.56, 0), Vector3(0.05, 0.12, 0.10), _mat(Color(0.1, 0.1, 0.12)))
			_box(body_root, Vector3(0.14, 1.56, 0), Vector3(0.05, 0.12, 0.10), _mat(Color(0.1, 0.1, 0.12)))
		"ball":
			_box(r_arm, Vector3(0.06, -0.48, -0.05), Vector3(0.24, 0.24, 0.24), _mat(Color(0.95, 0.42, 0.08)))
		"skateboard":
			_box(r_arm, Vector3(0.08, -0.32, 0.0), Vector3(0.08, 0.65, 0.22), _mat(Color(0.88, 0.24, 0.20)))
		"briefcase", "toolbox":
			var c_col := Color(0.28, 0.18, 0.10) if acc == "briefcase" else Color(0.78, 0.16, 0.14)
			_box(r_arm, Vector3(0.06, -0.52, -0.02), Vector3(0.12, 0.28, 0.38), _mat(c_col))
		"handbag", "medkit":
			var b_col := Color(0.45, 0.18, 0.24) if acc == "handbag" else Color(0.96, 0.96, 0.98)
			_box(r_arm, Vector3(0.05, -0.50, 0.0), Vector3(0.14, 0.24, 0.30), _mat(b_col))
		"shopping_bags":
			_box(r_arm, Vector3(0.06, -0.52, 0.0), Vector3(0.16, 0.34, 0.26), _mat(Color(0.92, 0.72, 0.16)))
			_box(l_arm, Vector3(-0.06, -0.52, 0.0), Vector3(0.16, 0.34, 0.26), _mat(Color(0.22, 0.66, 0.42)))
		"cane":
			_box(r_arm, Vector3(0.04, -0.78, -0.08), Vector3(0.04, 0.85, 0.04), _mat(Color(0.38, 0.25, 0.14)))
		"white_cane":
			# Длинная белая трость с красным наконечником (п. 14.5 ПДД РК)
			var wc_mat := _mat(Color(0.98, 0.98, 1.0))
			if is_dark:
				wc_mat.emission_enabled = true
				wc_mat.emission = Color.WHITE
			_box(r_arm, Vector3(0.04, -0.75, -0.35), Vector3(0.04, 0.04, 1.15), wc_mat)
		"walker":
			var wm := _mat(Color(0.72, 0.75, 0.78))
			_box(body_root, Vector3(0, 0.78, -0.45), Vector3(0.56, 0.05, 0.05), wm)
			_box(body_root, Vector3(-0.26, 0.40, -0.45), Vector3(0.05, 0.78, 0.05), wm)
			_box(body_root, Vector3(0.26, 0.40, -0.45), Vector3(0.05, 0.78, 0.05), wm)
		"trolley", "suitcase":
			var t_col := Color(0.68, 0.24, 0.28) if acc == "trolley" else Color(0.18, 0.36, 0.58)
			_box(body_root, Vector3(0.32, 0.36, 0.36), Vector3(0.28, 0.54, 0.24), _mat(t_col))
		"broom":
			_box(r_arm, Vector3(0.06, -0.40, -0.25), Vector3(0.04, 1.35, 0.04), _mat(Color(0.55, 0.38, 0.18)))
		"camera":
			_box(body_root, Vector3(0, 1.24, -0.18), Vector3(0.16, 0.12, 0.12), _mat(Color(0.1, 0.1, 0.12)))
		"guitar":
			_box(body_root, Vector3(0, 1.16, 0.22), Vector3(0.34, 0.82, 0.14), _mat(Color(0.58, 0.32, 0.14)))
		"stroller":
			var st_m := _mat(Color(0.18, 0.42, 0.68))
			var fr_m := _mat(Color(0.2, 0.2, 0.22))
			_box(body_root, Vector3(0, 0.65, -0.78), Vector3(0.52, 0.36, 0.72), st_m)
			_box(body_root, Vector3(0, 0.92, -0.58), Vector3(0.52, 0.24, 0.30), st_m)
			_box(body_root, Vector3(0, 0.88, -0.35), Vector3(0.50, 0.04, 0.04), fr_m)
			for wx in [-0.24, 0.24]:
				for wz in [-0.52, -1.02]:
					_box(body_root, Vector3(wx, 0.16, wz), Vector3(0.08, 0.26, 0.26), fr_m)
		"child_pair":
			# Маленький ребенок, идущий рядом за руку!
			var kid := Node3D.new()
			kid.position = Vector3(0.55, 0.0, 0.0)
			kid.scale = Vector3(0.62, 0.62, 0.62)
			body_root.add_child(kid)
			_cyl(kid, Vector3(0, 1.14, 0), 0.16, 0.19, 0.54, _mat(Color(0.95, 0.58, 0.14)), Vector3(1.0, 1.0, 0.65))
			_sphere(kid, Vector3(0, 1.60, 0), 0.14, skin_mat)
			_sphere(kid, Vector3(0, 1.66, 0.02), 0.145, hair_mat, Vector3(1.0, 0.75, 1.0))
			var kl := Node3D.new()
			kl.position = Vector3(-0.10, 0.82, 0)
			kid.add_child(kl)
			_capsule(kl, Vector3(0, -0.40, 0), 0.07, 0.80, _mat(Color(0.2, 0.3, 0.5)))
			var kr := Node3D.new()
			kr.position = Vector3(0.10, 0.82, 0)
			kid.add_child(kr)
			_capsule(kr, Vector3(0, -0.40, 0), 0.07, 0.80, _mat(Color(0.2, 0.3, 0.5)))
			ped.companion_legs.append(kl)
			ped.companion_legs.append(kr)
		"dog_leash":
			var d_col: Color = cfg.get("dog_col", Color(0.5, 0.35, 0.2))
			var d_sc: float = float(cfg.get("dog_scale", 0.9))
			_build_dog_figure(ped, body_root, Vector3(0.52, 0.0, -0.68), d_col, d_sc, false)
			# Поводок от руки к собаке
			_box(body_root, Vector3(0.40, 0.68, -0.36), Vector3(0.03, 0.03, 0.72), _mat(Color(0.18, 0.18, 0.20)))
		"escooter", "courier_escooter":
			_build_escooter(body_root, coat_mat, acc == "courier_escooter")
		"bicycle", "courier_bike":
			_build_bicycle(body_root, coat_mat, acc == "courier_bike")

	# Зонт для типажа с зонтом или случайно в дождь
	if acc == "umbrella" or (is_rain and not ped.is_wheeled and (archetype_id % 3 == 0)):
		var umb_col: Color = [Color(0.15, 0.35, 0.75), Color(0.75, 0.18, 0.22), Color(0.16, 0.18, 0.22)][archetype_id % 3]
		_box(body_root, Vector3(0.12, 1.55, -0.10), Vector3(0.03, 0.95, 0.03), _mat(Color(0.2, 0.2, 0.2)))
		_box(body_root, Vector3(0.12, 2.02, -0.10), Vector3(0.95, 0.12, 0.95), _mat(umb_col))

	StaticMeshMerger.merge_levels(ped, 90.0)
	return ped

static func _build_dog_figure(ped: PedestrianWalker, parent: Node3D, offset: Vector3, dog_col: Color, dog_scale: float, is_main: bool) -> void:
	var dog := Node3D.new()
	dog.position = offset
	dog.scale = Vector3(dog_scale, dog_scale, dog_scale)
	parent.add_child(dog)

	var d_mat := _mat(dog_col)
	var nose_mat := _mat(Color(0.1, 0.09, 0.09))
	# Туловище, голова, морда, уши
	_box(dog, Vector3(0, 0.44, 0), Vector3(0.26, 0.26, 0.62), d_mat)
	_box(dog, Vector3(0, 0.60, -0.34), Vector3(0.22, 0.22, 0.24), d_mat)
	_box(dog, Vector3(0, 0.56, -0.48), Vector3(0.12, 0.10, 0.14), nose_mat)
	_box(dog, Vector3(-0.08, 0.74, -0.30), Vector3(0.06, 0.10, 0.06), d_mat)
	_box(dog, Vector3(0.08, 0.74, -0.30), Vector3(0.06, 0.10, 0.06), d_mat)

	# Хвост (виляет при ходьбе!)
	var tail_pivot := Node3D.new()
	tail_pivot.position = Vector3(0, 0.52, 0.32)
	dog.add_child(tail_pivot)
	_box(tail_pivot, Vector3(0, 0.10, 0.12), Vector3(0.06, 0.22, 0.06), d_mat)
	ped.dog_tail = tail_pivot

	# 4 анимированных лапы
	var leg_coords := [
		Vector3(-0.09, 0.34, -0.22), Vector3(0.09, 0.34, -0.22),
		Vector3(-0.09, 0.34, 0.22),  Vector3(0.09, 0.34, 0.22)
	]
	for i in range(leg_coords.size()):
		var lp := Node3D.new()
		lp.position = leg_coords[i]
		dog.add_child(lp)
		_box(lp, Vector3(0, -0.17, 0), Vector3(0.07, 0.34, 0.08), d_mat)
		if is_main:
			if i == 0: ped.left_leg = lp
			elif i == 1: ped.right_leg = lp
			elif i == 2: ped.left_arm = lp
			else: ped.right_arm = lp
		else:
			ped.companion_legs.append(lp)

static func _build_wheelchair_rider(parent: Node3D, coat_m: Material, pants_m: Material, skin_m: Material, hair_m: Material) -> void:
	var frame_m := _mat(Color(0.24, 0.26, 0.30))
	var wheel_m := _mat(Color(0.10, 0.10, 0.12))
	# Сиденье, спинка, колеса
	_box(parent, Vector3(0, 0.50, 0.0), Vector3(0.56, 0.08, 0.52), frame_m)
	_box(parent, Vector3(0, 0.85, 0.24), Vector3(0.56, 0.62, 0.08), frame_m)
	_cyl(parent, Vector3(-0.34, 0.34, 0.06), 0.32, 0.32, 0.05, wheel_m, Vector3.ONE, Vector3(0, 0, 90))
	_cyl(parent, Vector3(0.34, 0.34, 0.06), 0.32, 0.32, 0.05, wheel_m, Vector3.ONE, Vector3(0, 0, 90))
	# Сидящий человек
	_box(parent, Vector3(0, 0.88, 0.05), Vector3(0.42, 0.52, 0.24), coat_m)
	_box(parent, Vector3(0, 0.56, -0.22), Vector3(0.38, 0.16, 0.42), pants_m)
	_cyl(parent, Vector3(0, 1.17, 0.05), 0.05, 0.055, 0.10, skin_m)
	_sphere(parent, Vector3(0, 1.30, 0.05), 0.115, skin_m, Vector3(0.92, 1.08, 1.0))
	_sphere(parent, Vector3(0, 1.35, 0.07), 0.124, hair_m, Vector3(1.0, 0.82, 1.02))
	var wr := _mat(Color(0.6, 0.62, 0.66))
	_cyl(parent, Vector3(-0.38, 0.34, 0.06), 0.30, 0.30, 0.03, wr, Vector3.ONE, Vector3(0, 0, 90))
	_cyl(parent, Vector3(0.38, 0.34, 0.06), 0.30, 0.30, 0.03, wr, Vector3.ONE, Vector3(0, 0, 90))

static func _build_escooter(parent: Node3D, coat_m: Material, with_courier_box: bool) -> void:
	var deck_m := _mat(Color(0.14, 0.16, 0.19))
	_box(parent, Vector3(0, 0.14, -0.05), Vector3(0.24, 0.08, 1.15), deck_m)
	_box(parent, Vector3(0, 0.64, -0.52), Vector3(0.06, 1.05, 0.06), deck_m)
	_box(parent, Vector3(0, 1.15, -0.52), Vector3(0.46, 0.06, 0.06), deck_m)
	if with_courier_box:
		_box(parent, Vector3(0, 1.26, 0.32), Vector3(0.46, 0.50, 0.38), coat_m)

static func _build_bicycle(parent: Node3D, coat_m: Material, with_courier_box: bool) -> void:
	var frame_m := _mat(Color(0.20, 0.24, 0.28))
	var wheel_m := _mat(Color(0.09, 0.09, 0.10))
	_cyl(parent, Vector3(0, 0.34, -0.68), 0.33, 0.33, 0.05, wheel_m, Vector3.ONE, Vector3(0, 0, 90))
	_cyl(parent, Vector3(0, 0.34, 0.62), 0.33, 0.33, 0.05, wheel_m, Vector3.ONE, Vector3(0, 0, 90))
	_box(parent, Vector3(0, 0.65, -0.05), Vector3(0.08, 0.12, 1.25), frame_m)
	_box(parent, Vector3(0, 1.05, -0.56), Vector3(0.54, 0.06, 0.06), frame_m)
	if with_courier_box:
		_box(parent, Vector3(0, 1.26, 0.34), Vector3(0.46, 0.50, 0.38), coat_m)

static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	return m

static func _sphere(parent: Node3D, pos: Vector3, r: float, m: Material, sc: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	sm.material = m
	mi.mesh = sm
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)

static func _capsule(parent: Node3D, pos: Vector3, r: float, h: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 10
	cm.rings = 2
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)

static func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material, sc: Vector3 = Vector3.ONE, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r_top
	cy.bottom_radius = r_bot
	cy.height = h
	cy.radial_segments = 12
	cy.rings = 1
	cy.material = m
	mi.mesh = cy
	mi.position = pos
	mi.scale = sc
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)

static func _box(parent: Node3D, pos: Vector3, sz: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
