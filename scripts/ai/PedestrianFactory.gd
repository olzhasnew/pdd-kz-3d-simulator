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

	var female: bool = archetype_id in FEMALE
	var skirt: bool = archetype_id in SKIRT and not is_winter
	var hi_vis := bool(cfg.get("hi_vis", false))
	var tr := 0.20 if is_winter else (0.158 if female else 0.172)

	_build_torso(body_root, tr, cfg["coat"], cfg["pants"], archetype_id, female, is_winter)
	if hi_vis:
		# Светоотражающие полосы на жилетах служб и велосипедистов (светятся ночью!)
		var hi_mat := _mat(Color(0.95, 0.98, 0.85))
		if is_dark:
			hi_mat.emission_enabled = true
			hi_mat.emission = Color(0.95, 0.98, 0.85)
			hi_mat.emission_energy_multiplier = 2.0
		_cyl(body_root, Vector3(0, 1.06, 0), tr * 0.99, tr * 0.98, 0.055, hi_mat, Vector3(1.03, 1.0, 0.68))
		_cyl(body_root, Vector3(0, 1.24, 0), tr * 1.08, tr * 1.05, 0.05, hi_mat, Vector3(1.03, 1.0, 0.68))

	_build_head(body_root, skin_mat, hair_mat, archetype_id, female, str(cfg.get("cat", "")) == "senior")
	_build_headwear(body_root, acc, archetype_id, cfg, is_winter, hair_mat)

	if skirt:
		_cyl(body_root, Vector3(0, 0.72, 0), tr * 0.92, tr * 1.45, 0.48, pants_mat, Vector3(1.0, 1.0, 0.78))

	# Ноги: бедро, колено, голень, ботинок. Колено сгибается при ходьбе (PedestrianWalker)
	var shoe_m := _mat([Color(0.90, 0.90, 0.92), Color(0.12, 0.10, 0.09), Color(0.30, 0.19, 0.11)][archetype_id % 3])
	var shin_mat: Material = skin_mat if skirt else pants_mat
	var l_leg := _build_leg(body_root, -0.088, pants_mat, shin_mat, shoe_m, is_winter)
	var r_leg := _build_leg(body_root, 0.088, pants_mat, shin_mat, shoe_m, is_winter)
	ped.left_leg = l_leg[0]
	ped.left_knee = l_leg[1]
	ped.right_leg = r_leg[0]
	ped.right_knee = r_leg[1]

	# Руки: плечо, согнутое предплечье, манжета и кисть
	var arm_r := 0.062 if is_winter else (0.043 if female else 0.049)
	var hand_m := _mat(Color(0.16, 0.15, 0.18)) if is_winter else skin_mat
	var l_arm := _build_arm(body_root, -(tr * 1.08 + 0.045), arm_r, coat_mat, hand_m)
	var r_arm := _build_arm(body_root, tr * 1.08 + 0.045, arm_r, coat_mat, hand_m)
	ped.left_arm = l_arm
	ped.right_arm = r_arm

	# Аксессуары и транспорт СИМ
	match acc:
		"backpack":
			var bp_col: Color = [Color(0.16, 0.18, 0.22), Color(0.70, 0.16, 0.24), Color(0.12, 0.34, 0.58)][archetype_id % 3]
			_sphere(body_root, Vector3(0, 1.17, 0.19), 0.2, _mat(bp_col), Vector3(0.82, 1.12, 0.55))
			_box(body_root, Vector3(0, 1.08, 0.29), Vector3(0.22, 0.17, 0.05), _mat(bp_col.darkened(0.25)))
			for sx in [-0.10, 0.10]:
				_box(body_root, Vector3(sx, 1.27, -0.118), Vector3(0.035, 0.30, 0.012), _mat(bp_col.darkened(0.3)))
		"headphones":
			var hp := _mat(Color(0.1, 0.1, 0.12))
			for sx in [-0.118, 0.118]:
				_cyl(body_root, Vector3(sx, 1.62, 0.005), 0.045, 0.045, 0.035, hp, Vector3.ONE, Vector3(0, 0, 90))
			_ring(body_root, Vector3(0, 1.63, 0.005), 0.122, 0.142, hp, Vector3(90, 0, 0), Vector3(1.0, 1.0, 1.02))
		"ball":
			_sphere(r_arm, Vector3(0.05, -0.50, -0.14), 0.13, _mat(Color(0.95, 0.42, 0.08)))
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
			_cyl(r_arm, Vector3(0.0, -0.93, -0.13), 0.013, 0.011, 0.86, _mat(Color(0.38, 0.25, 0.14)))
			_box(r_arm, Vector3(0.0, -0.50, -0.12), Vector3(0.03, 0.03, 0.13), _mat(Color(0.30, 0.19, 0.10)))
		"white_cane":
			# Длинная белая трость с красным наконечником (п. 14.5 ПДД РК)
			var wc_mat := _mat(Color(0.98, 0.98, 1.0))
			if is_dark:
				wc_mat.emission_enabled = true
				wc_mat.emission = Color.WHITE
			_cyl(r_arm, Vector3(-0.06, -0.92, -0.52), 0.014, 0.011, 1.18, wc_mat, Vector3.ONE, Vector3(46, 0, 0))
			_cyl(r_arm, Vector3(-0.06, -1.29, -0.90), 0.016, 0.016, 0.12, _mat(Color(0.86, 0.08, 0.08)), Vector3.ONE, Vector3(46, 0, 0))
			# тёмные очки
			_box(body_root, Vector3(0, 1.638, -0.108), Vector3(0.15, 0.036, 0.02), _mat(Color(0.03, 0.03, 0.04)))
		"walker":
			var wm := _mat(Color(0.72, 0.75, 0.78))
			_box(body_root, Vector3(0, 0.78, -0.45), Vector3(0.56, 0.05, 0.05), wm)
			_box(body_root, Vector3(-0.26, 0.40, -0.45), Vector3(0.05, 0.78, 0.05), wm)
			_box(body_root, Vector3(0.26, 0.40, -0.45), Vector3(0.05, 0.78, 0.05), wm)
		"trolley", "suitcase":
			var t_col := Color(0.68, 0.24, 0.28) if acc == "trolley" else Color(0.18, 0.36, 0.58)
			_box(body_root, Vector3(0.32, 0.36, 0.36), Vector3(0.30, 0.50, 0.20), _mat(t_col))
			for rz in [0.27, 0.45]:
				_box(body_root, Vector3(0.32, 0.36, rz), Vector3(0.32, 0.03, 0.03), _mat(t_col.darkened(0.3)))
			var hm := _mat(Color(0.55, 0.57, 0.6))
			for sx in [0.23, 0.41]:
				_box(body_root, Vector3(sx, 0.74, 0.34), Vector3(0.015, 0.30, 0.015), hm)
				_cyl(body_root, Vector3(sx, 0.05, 0.36), 0.05, 0.05, 0.03, _mat(Color(0.08, 0.08, 0.09)), Vector3.ONE, Vector3(0, 0, 90))
			_box(body_root, Vector3(0.32, 0.89, 0.34), Vector3(0.20, 0.025, 0.025), hm)
		"broom":
			_box(r_arm, Vector3(0.06, -0.40, -0.25), Vector3(0.04, 1.35, 0.04), _mat(Color(0.55, 0.38, 0.18)))
		"camera":
			_box(body_root, Vector3(0, 1.22, -0.17), Vector3(0.15, 0.10, 0.06), _mat(Color(0.1, 0.1, 0.12)))
			_cyl(body_root, Vector3(0, 1.22, -0.23), 0.036, 0.036, 0.07, _mat(Color(0.05, 0.05, 0.06)), Vector3.ONE, Vector3(90, 0, 0))
		"guitar":
			var gm := _mat(Color(0.58, 0.32, 0.14))
			_sphere(body_root, Vector3(0, 0.98, 0.22), 0.19, gm, Vector3(1.0, 0.95, 0.35))
			_sphere(body_root, Vector3(0, 1.20, 0.22), 0.15, gm, Vector3(1.0, 0.9, 0.42))
			_box(body_root, Vector3(0, 1.52, 0.22), Vector3(0.05, 0.50, 0.035), _mat(Color(0.25, 0.14, 0.07)))
		"stroller":
			var st_m := _mat(Color(0.18, 0.42, 0.68))
			var fr_m := _mat(Color(0.2, 0.2, 0.22))
			_sphere(body_root, Vector3(0, 0.66, -0.80), 0.30, st_m, Vector3(0.78, 0.62, 1.15))
			_sphere(body_root, Vector3(0, 0.82, -0.98), 0.27, _mat(Color(0.13, 0.31, 0.52)), Vector3(0.86, 0.95, 0.75))
			_cyl(body_root, Vector3(0, 0.95, -0.36), 0.018, 0.018, 0.48, fr_m, Vector3.ONE, Vector3(0, 0, 90))
			for wx in [-0.22, 0.22]:
				var bar := Vector3(wx, 0.72, -0.48)
				_cyl(body_root, bar, 0.013, 0.013, 0.56, fr_m, Vector3.ONE, Vector3(32, 0, 0))
				for wz in [-0.54, -1.04]:
					_ring(body_root, Vector3(wx, 0.13, wz), 0.085, 0.13, fr_m, Vector3(0, 0, 90))
					_cyl(body_root, Vector3(wx * 0.9, 0.32, wz + (0.05 if wz < -0.8 else -0.05)), 0.012, 0.012, 0.42, fr_m)
		"child_pair":
			# Маленький ребенок, идущий рядом за руку!
			var kid := Node3D.new()
			kid.position = Vector3(0.55, 0.0, 0.0)
			kid.scale = Vector3(0.62, 0.62, 0.62)
			body_root.add_child(kid)
			_cyl(kid, Vector3(0, 1.14, 0), 0.16, 0.19, 0.54, _mat(Color(0.95, 0.58, 0.14)), Vector3(1.0, 1.0, 0.65))
			_cyl(kid, Vector3(0, 1.46, 0), 0.05, 0.055, 0.10, skin_mat)
			_sphere(kid, Vector3(0, 1.60, 0), 0.14, skin_mat)
			_sphere(kid, Vector3(0, 1.66, 0.025), 0.146, hair_mat, Vector3(1.0, 0.78, 1.0))
			for sx in [-0.05, 0.05]:
				_sphere(kid, Vector3(sx, 1.605, -0.128), 0.018, _mat(Color(0.08, 0.06, 0.05)))
			_capsule(kid, Vector3(0.21, 1.17, 0), 0.045, 0.44, _mat(Color(0.95, 0.58, 0.14)))
			_capsule(kid, Vector3(-0.21, 1.17, 0), 0.045, 0.44, _mat(Color(0.95, 0.58, 0.14)))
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
		_cyl(body_root, Vector3(0.16, 1.60, -0.16), 0.010, 0.010, 1.0, _mat(Color(0.2, 0.2, 0.2)))
		_cyl(body_root, Vector3(0.16, 2.06, -0.16), 0.16, 0.56, 0.16, _mat(umb_col))
		_cyl(body_root, Vector3(0.16, 2.165, -0.16), 0.01, 0.16, 0.05, _mat(umb_col.lightened(0.08)))

	StaticMeshMerger.merge_levels(ped, 90.0)
	return ped

static func _build_dog_figure(ped: PedestrianWalker, parent: Node3D, offset: Vector3, dog_col: Color, dog_scale: float, is_main: bool) -> void:
	var dog := Node3D.new()
	dog.position = offset
	dog.scale = Vector3(dog_scale, dog_scale, dog_scale)
	parent.add_child(dog)

	var d_mat := _mat(dog_col)
	var nose_mat := _mat(Color(0.1, 0.09, 0.09))
	# Туловище, грудь, шея, голова с мордой, уши
	_capsule(dog, Vector3(0, 0.45, 0.02), 0.115, 0.62, d_mat, Vector3(90, 0, 0))
	_sphere(dog, Vector3(0, 0.45, -0.18), 0.145, d_mat, Vector3(0.92, 1.05, 1.1))
	_sphere(dog, Vector3(0, 0.38, -0.20), 0.10, _mat(dog_col.lightened(0.35)), Vector3(0.9, 1.0, 1.1))
	_capsule(dog, Vector3(0, 0.56, -0.30), 0.075, 0.26, d_mat, Vector3(-38, 0, 0))
	_sphere(dog, Vector3(0, 0.665, -0.40), 0.10, d_mat, Vector3(0.95, 0.95, 1.05))
	_capsule(dog, Vector3(0, 0.635, -0.50), 0.045, 0.16, _mat(dog_col.lightened(0.25)), Vector3(90, 0, 0))
	_sphere(dog, Vector3(0, 0.65, -0.585), 0.022, nose_mat)
	for sx in [-1.0, 1.0]:
		_sphere(dog, Vector3(sx * 0.045, 0.69, -0.485), 0.014, nose_mat)
		_cyl(dog, Vector3(sx * 0.062, 0.765, -0.375), 0.005, 0.035, 0.10, _mat(dog_col.darkened(0.25)), Vector3(1, 1, 0.5), Vector3(0, 0, -sx * 10.0))
	_ring(dog, Vector3(0, 0.545, -0.29), 0.066, 0.086, _mat(Color(0.75, 0.12, 0.12)), Vector3(52, 0, 0))

	# Хвост (виляет при ходьбе!)
	var tail_pivot := Node3D.new()
	tail_pivot.position = Vector3(0, 0.52, 0.32)
	dog.add_child(tail_pivot)
	_capsule(tail_pivot, Vector3(0, 0.09, 0.06), 0.026, 0.26, d_mat, Vector3(35, 0, 0))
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
		_cyl(lp, Vector3(0, -0.15, 0), 0.042, 0.026, 0.32, d_mat)
		_sphere(lp, Vector3(0, -0.31, -0.015), 0.036, _mat(dog_col.lightened(0.25)), Vector3(0.9, 0.7, 1.3))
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
	# Рама, сиденье, спинка, большие колёса с ободом, передние ролики, подножка
	_box(parent, Vector3(0, 0.50, 0.0), Vector3(0.50, 0.06, 0.48), frame_m)
	_box(parent, Vector3(0, 0.82, 0.24), Vector3(0.48, 0.50, 0.05), frame_m)
	var wr := _mat(Color(0.66, 0.68, 0.72))
	for sx in [-1.0, 1.0]:
		_spoked_wheel(parent, Vector3(sx * 0.32, 0.31, 0.10), 0.30, wheel_m, wr)
		_ring(parent, Vector3(sx * 0.365, 0.31, 0.10), 0.245, 0.262, wr, Vector3(0, 0, 90))
		_ring(parent, Vector3(sx * 0.22, 0.09, -0.36), 0.05, 0.09, wheel_m, Vector3(0, 0, 90))
		_cyl(parent, Vector3(sx * 0.24, 0.32, -0.30), 0.013, 0.013, 0.44, wr, Vector3.ONE, Vector3(14, 0, 0))
		_cyl(parent, Vector3(sx * 0.27, 0.72, 0.02), 0.016, 0.016, 0.40, frame_m, Vector3.ONE, Vector3(90, 0, 0))
		_cyl(parent, Vector3(sx * 0.22, 1.05, 0.32), 0.014, 0.014, 0.18, frame_m, Vector3.ONE, Vector3(90, 0, 0))
		# ноги сидящего: бедро вперёд, голень вниз
		_capsule(parent, Vector3(sx * 0.09, 0.60, -0.16), 0.075, 0.46, pants_m, Vector3(90, 0, 0))
		_capsule(parent, Vector3(sx * 0.09, 0.40, -0.40), 0.052, 0.46, pants_m, Vector3(-8, 0, 0))
		_sphere(parent, Vector3(sx * 0.09, 0.17, -0.47), 0.06, wheel_m, Vector3(0.95, 0.65, 1.8))
		# руки на обручах
		_capsule(parent, Vector3(sx * 0.24, 0.97, 0.06), 0.047, 0.34, coat_m, Vector3(0, 0, sx * 14))
		_capsule(parent, Vector3(sx * 0.30, 0.76, -0.04), 0.040, 0.30, coat_m, Vector3(58, 0, 0))
		_sphere(parent, Vector3(sx * 0.31, 0.68, -0.16), 0.042, skin_m)
	_box(parent, Vector3(0, 0.12, -0.45), Vector3(0.38, 0.02, 0.16), frame_m)
	# Торс и голова
	_cyl(parent, Vector3(0, 0.87, 0.10), 0.185, 0.155, 0.50, coat_m, Vector3(1.0, 1.0, 0.64))
	_sphere(parent, Vector3(0, 1.10, 0.10), 0.175, coat_m, Vector3(1.25, 0.42, 0.68))
	var upper := Node3D.new()
	upper.position = Vector3(0, -0.31, 0.08)
	parent.add_child(upper)
	_build_head(upper, skin_m, hair_m, 16, false, false)
	_hair(upper, 16, false, hair_m)

static func _build_escooter(parent: Node3D, coat_m: Material, with_courier_box: bool) -> void:
	var deck_m := _mat(Color(0.14, 0.16, 0.19))
	var grip := _mat(Color(0.06, 0.06, 0.07))
	_box(parent, Vector3(0, 0.13, 0.0), Vector3(0.20, 0.06, 0.86), deck_m)
	_box(parent, Vector3(0, 0.165, 0.0), Vector3(0.16, 0.01, 0.72), grip)
	_cyl(parent, Vector3(0, 0.62, -0.50), 0.026, 0.030, 1.02, deck_m, Vector3.ONE, Vector3(8, 0, 0))
	_cyl(parent, Vector3(0, 1.12, -0.43), 0.016, 0.016, 0.48, grip, Vector3.ONE, Vector3(0, 0, 90))
	_box(parent, Vector3(0, 1.0, -0.475), Vector3(0.07, 0.05, 0.05), _mat(Color(0.95, 0.96, 0.9)))
	_ring(parent, Vector3(0, 0.11, -0.57), 0.055, 0.11, grip, Vector3(0, 0, 90))
	_ring(parent, Vector3(0, 0.11, 0.48), 0.055, 0.11, grip, Vector3(0, 0, 90))
	_box(parent, Vector3(0, 0.25, 0.50), Vector3(0.09, 0.02, 0.18), deck_m)
	if with_courier_box:
		_courier_box(parent, coat_m)

static func _build_bicycle(parent: Node3D, coat_m: Material, with_courier_box: bool) -> void:
	var frame_m := _mat(Color(0.78, 0.18, 0.16) if not with_courier_box else Color(0.16, 0.20, 0.26))
	var wheel_m := _mat(Color(0.07, 0.07, 0.08))
	var metal := _mat(Color(0.66, 0.68, 0.72))
	_spoked_wheel(parent, Vector3(0, 0.34, -0.66), 0.33, wheel_m, metal)
	_spoked_wheel(parent, Vector3(0, 0.34, 0.50), 0.33, wheel_m, metal)
	var hub_r := Vector3(0, 0.34, 0.50)
	var pedal := Vector3(0, 0.32, 0.02)
	var seat := Vector3(0, 0.80, 0.18)
	var head := Vector3(0, 0.84, -0.46)
	for seg in [[hub_r, pedal], [hub_r, seat], [pedal, seat], [pedal, head], [seat, head], [head, Vector3(0, 0.34, -0.66)]]:
		_tube(parent, seg[0], seg[1], 0.017, frame_m)
	_tube(parent, head, Vector3(0, 1.02, -0.42), 0.014, metal)
	_cyl(parent, Vector3(0, 1.03, -0.42), 0.014, 0.014, 0.52, wheel_m, Vector3.ONE, Vector3(0, 0, 90))
	_sphere(parent, seat + Vector3(0, 0.06, 0.02), 0.09, wheel_m, Vector3(0.75, 0.4, 1.4))
	_ring(parent, pedal, 0.06, 0.08, metal, Vector3(0, 0, 90))
	if with_courier_box:
		_courier_box(parent, coat_m)

static func _courier_box(parent: Node3D, coat_m: Material) -> void:
	_box(parent, Vector3(0, 1.24, 0.34), Vector3(0.44, 0.46, 0.36), coat_m)
	_box(parent, Vector3(0, 1.485, 0.34), Vector3(0.46, 0.03, 0.38), _mat(Color(0.10, 0.10, 0.12)))
	_box(parent, Vector3(0, 1.20, 0.524), Vector3(0.30, 0.07, 0.01), _mat(Color(0.95, 0.96, 0.97)))

# --- Части тела (лицо смотрит в −Z); их же использует регулировщик ---
const FEMALE := [1, 7, 9, 15, 18, 22, 23, 27, 30]
const SKIRT := [1, 15, 18, 22]
const HELMETS := [36, 37, 38, 40]

static func _build_torso(p: Node3D, tr: float, coat: Color, pants: Color, id: int, female: bool, winter: bool) -> void:
	var coat_mat := _mat(coat)
	var dark := _mat(coat.darkened(0.35))
	var sc := Vector3(1.0, 1.0, 0.64)
	# грудь, талия, подол куртки, плечи, таз
	_cyl(p, Vector3(0, 1.28, 0), tr * 1.08, tr * (0.86 if female else 0.96), 0.26, coat_mat, sc)
	_cyl(p, Vector3(0, 1.06, 0), tr * (0.86 if female else 0.96), tr * 1.0, 0.20, coat_mat, sc)
	_cyl(p, Vector3(0, 0.93, 0), tr * 1.0, tr * (1.10 if winter else 1.03), 0.08, coat_mat, sc)
	_sphere(p, Vector3(0, 1.405, 0), tr * 1.06, coat_mat, Vector3(1.22, 0.40, 0.66))
	_sphere(p, Vector3(0, 0.865, 0), tr * 0.92, _mat(pants), Vector3(1.0, 0.50, 0.62))
	var fz := -tr * 0.645
	match id % 3:
		0: # куртка на молнии с карманами
			_box(p, Vector3(0, 1.15, fz - 0.004), Vector3(0.014, 0.50, 0.02), dark)
			for sx in [-0.085, 0.085]:
				_box(p, Vector3(sx, 1.02, fz + 0.004), Vector3(0.075, 0.012, 0.02), dark)
		1: # расстёгнутый ворот: видна светлая рубашка
			_box(p, Vector3(0, 1.33, fz - 0.002), Vector3(0.075, 0.18, 0.02), _mat(Color(0.93, 0.94, 0.96)))
			_box(p, Vector3(0, 1.10, fz - 0.002), Vector3(0.012, 0.30, 0.02), dark)
		2: # толстовка: полоса на груди и карман-«кенгуру»
			_cyl(p, Vector3(0, 1.27, 0), tr * 1.085, tr * 1.055, 0.055, _mat(coat.lightened(0.45)), sc)
			_box(p, Vector3(0, 1.03, fz + 0.002), Vector3(0.17, 0.09, 0.02), dark)
	# воротник
	_cyl(p, Vector3(0, 1.455, 0), 0.066, 0.085, 0.055, dark, Vector3(1.0, 1.0, 0.95))
	if winter:
		_ring(p, Vector3(0, 1.485, 0), 0.05, 0.105, _mat([Color(0.72, 0.16, 0.18), Color(0.85, 0.80, 0.68), Color(0.20, 0.40, 0.60)][id % 3]), Vector3.ZERO, Vector3(1, 1.4, 1))

static func _build_head(p: Node3D, skin: Material, hair: Material, id: int, female: bool, senior: bool) -> void:
	_cyl(p, Vector3(0, 1.495, 0.005), 0.045, 0.052, 0.12, skin)
	_sphere(p, Vector3(0, 1.645, 0.0), 0.108, skin, Vector3(0.90, 1.06, 1.0))
	_sphere(p, Vector3(0, 1.580, -0.022), 0.078, skin, Vector3(0.92, 0.88, 0.98)) # челюсть
	var white := _mat(Color(0.96, 0.96, 0.95))
	var iris := _mat([Color(0.10, 0.06, 0.04), Color(0.20, 0.12, 0.06), Color(0.12, 0.16, 0.14)][id % 3])
	for sx in [-1.0, 1.0]:
		_sphere(p, Vector3(sx * 0.037, 1.640, -0.090), 0.017, white, Vector3(1.15, 0.72, 0.8))
		_sphere(p, Vector3(sx * 0.037, 1.640, -0.1015), 0.0088, iris, Vector3(1.0, 1.0, 0.6))
		_box(p, Vector3(sx * 0.038, 1.668, -0.0985), Vector3(0.036, 0.0075, 0.012), hair)
		_sphere(p, Vector3(sx * 0.099, 1.63, 0.008), 0.024, skin, Vector3(0.5, 1.15, 0.85))
	_sphere(p, Vector3(0, 1.612, -0.108), 0.016, skin, Vector3(0.85, 1.25, 1.1))
	_box(p, Vector3(0, 1.570, -0.0955), Vector3(0.042, 0.009, 0.012), _mat(Color(0.72, 0.30, 0.30) if female else Color(0.58, 0.34, 0.30)))
	if senior and not female:
		_sphere(p, Vector3(0, 1.548, -0.058), 0.056, hair, Vector3(1.1, 0.8, 0.85)) # борода
		_box(p, Vector3(0, 1.587, -0.104), Vector3(0.056, 0.010, 0.012), hair)
	if senior or id % 7 == 0:
		var fr := _mat(Color(0.08, 0.08, 0.10))
		for sx in [-0.038, 0.038]:
			_ring(p, Vector3(sx, 1.640, -0.108), 0.020, 0.0245, fr, Vector3(90, 0, 0))
		_box(p, Vector3(0, 1.645, -0.110), Vector3(0.026, 0.004, 0.004), fr)

static func _hair(p: Node3D, id: int, female: bool, hair: Material) -> void:
	_sphere(p, Vector3(0, 1.690, 0.016), 0.116, hair, Vector3(0.96, 0.80, 1.0))
	_sphere(p, Vector3(0, 1.640, 0.045), 0.098, hair, Vector3(1.0, 1.05, 0.80))
	if female:
		match id % 3:
			0: # длинные распущенные
				_sphere(p, Vector3(0, 1.52, 0.075), 0.095, hair, Vector3(1.05, 1.7, 0.45))
				for sx in [-0.088, 0.088]:
					_sphere(p, Vector3(sx, 1.575, 0.015), 0.045, hair, Vector3(0.55, 2.0, 1.0))
			1: # хвост
				_sphere(p, Vector3(0, 1.70, 0.125), 0.034, hair)
				_sphere(p, Vector3(0, 1.59, 0.150), 0.044, hair, Vector3(0.9, 2.4, 0.8))
			2: # пучок
				_sphere(p, Vector3(0, 1.735, 0.110), 0.050, hair)
	else:
		_box(p, Vector3(0.02, 1.735, -0.078), Vector3(0.12, 0.030, 0.035), hair) # чёлка
		for sx in [-0.095, 0.095]:
			_box(p, Vector3(sx, 1.645, -0.012), Vector3(0.012, 0.05, 0.03), hair)

static func _build_headwear(p: Node3D, acc: String, id: int, cfg: Dictionary, winter: bool, hair: Material) -> void:
	if acc == "hardhat":
		var hm := _mat(Color(0.96, 0.72, 0.06))
		_sphere(p, Vector3(0, 1.70, 0.005), 0.130, hm, Vector3(0.98, 0.78, 1.05))
		_cyl(p, Vector3(0, 1.675, -0.012), 0.148, 0.152, 0.014, hm, Vector3(0.95, 1, 1.08))
		_box(p, Vector3(0, 1.79, 0.0), Vector3(0.03, 0.03, 0.20), hm)
	elif acc == "police_cap":
		_police_cap(p)
	elif acc == "tubeteika":
		_cyl(p, Vector3(0, 1.745, 0.005), 0.088, 0.108, 0.075, _mat(Color(0.06, 0.24, 0.18)))
		_cyl(p, Vector3(0, 1.722, 0.005), 0.1085, 0.1105, 0.022, _mat(Color(0.90, 0.74, 0.28)))
		_sphere(p, Vector3(0, 1.645, 0.045), 0.098, hair, Vector3(1.0, 0.95, 0.75))
	elif id in HELMETS:
		var c: Color = cfg["hair"]
		_sphere(p, Vector3(0, 1.695, 0.012), 0.130, _mat(c), Vector3(0.95, 0.85, 1.12))
		for k in [-0.045, 0.0, 0.045]:
			_box(p, Vector3(k, 1.795 - absf(k) * 0.35, 0.02), Vector3(0.014, 0.02, 0.17), _mat(c.darkened(0.6)))
		for sx in [-0.094, 0.094]:
			_box(p, Vector3(sx, 1.60, -0.01), Vector3(0.008, 0.11, 0.014), _mat(Color(0.08, 0.08, 0.09)))
	elif id == 18:
		# платок
		var sm := _mat(Color(0.86, 0.80, 0.66))
		_sphere(p, Vector3(0, 1.668, 0.024), 0.126, sm, Vector3(0.96, 1.02, 0.95))
		_sphere(p, Vector3(0, 1.535, 0.0), 0.080, sm, Vector3(1.0, 0.55, 1.0))
	elif winter or acc == "hood":
		var hat: Color = [Color(0.28, 0.22, 0.32), Color(0.70, 0.20, 0.22), Color(0.18, 0.34, 0.46)][id % 3]
		if acc == "hood":
			hat = cfg["coat"]
		_sphere(p, Vector3(0, 1.695, 0.010), 0.124, _mat(hat), Vector3(0.96, 0.92, 1.0))
		_cyl(p, Vector3(0, 1.690, 0.004), 0.116, 0.118, 0.04, _mat(hat.lightened(0.25)))
		if acc != "hood":
			_sphere(p, Vector3(0, 1.82, 0.010), 0.032, _mat(Color(0.92, 0.92, 0.95)))
	else:
		_hair(p, id, id in FEMALE, hair)

static func _police_cap(p: Node3D) -> void:
	var navy := _mat(Color(0.05, 0.11, 0.26))
	_cyl(p, Vector3(0, 1.725, 0.0), 0.112, 0.110, 0.055, navy)
	_cyl(p, Vector3(0, 1.775, 0.0), 0.150, 0.114, 0.055, navy)
	_cyl(p, Vector3(0, 1.808, 0.0), 0.135, 0.150, 0.015, navy)
	_cyl(p, Vector3(0, 1.716, 0.0), 0.1125, 0.1125, 0.020, _mat(Color(0.02, 0.60, 0.72)))
	_cyl(p, Vector3(0, 1.694, -0.062), 0.098, 0.102, 0.012, _mat(Color(0.03, 0.03, 0.04)), Vector3(1.0, 1.0, 0.85), Vector3(12, 0, 0))
	_sphere(p, Vector3(0, 1.758, -0.126), 0.020, _mat(Color(0.95, 0.78, 0.22)), Vector3(1, 1.1, 0.5))

# Возвращает [бедро-шарнир, колено-шарнир]
static func _build_leg(p: Node3D, x: float, thigh_m: Material, shin_m: Material, shoe: Material, winter: bool) -> Array:
	var k := 1.15 if winter else 1.0
	var leg := Node3D.new()
	leg.position = Vector3(x, 0.90, 0)
	p.add_child(leg)
	_cyl(leg, Vector3(0, -0.21, 0), 0.080 * k, 0.060 * k, 0.42, thigh_m)
	var knee := Node3D.new()
	knee.position = Vector3(0, -0.42, 0)
	leg.add_child(knee)
	_sphere(knee, Vector3.ZERO, 0.060 * k, shin_m)
	_cyl(knee, Vector3(0, -0.195, 0.006), 0.058 * k, 0.046 * k, 0.37, shin_m)
	_sphere(knee, Vector3(0, -0.415, -0.035), 0.056, shoe, Vector3(0.86, 0.78, 1.95))
	_box(knee, Vector3(0, -0.458, -0.035), Vector3(0.088, 0.022, 0.215), _mat(Color(0.16, 0.15, 0.15)))
	return [leg, knee]

static func _build_arm(p: Node3D, x: float, r: float, sleeve: Material, hand: Material) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(x, 1.40, 0)
	p.add_child(arm)
	_sphere(arm, Vector3(0, -0.005, 0), r * 1.22, sleeve)
	_cyl(arm, Vector3(0, -0.135, 0), r * 1.12, r * 0.95, 0.27, sleeve)
	_sphere(arm, Vector3(0, -0.27, 0), r * 0.96, sleeve)
	_cyl(arm, Vector3(0, -0.375, -0.035), r * 0.92, r * 0.78, 0.23, sleeve, Vector3.ONE, Vector3(18, 0, 0))
	_sphere(arm, Vector3(0, -0.525, -0.082), 0.042, hand, Vector3(0.62, 1.25, 0.95))
	_sphere(arm, Vector3(-signf(x) * 0.012, -0.505, -0.118), 0.016, hand, Vector3(0.8, 1.6, 0.9))
	return arm

static func _tube(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var d := b - a
	_cyl(parent, (a + b) * 0.5, r, r, d.length(), m, Vector3.ONE, Vector3(rad_to_deg(atan2(d.z, d.y)), 0, 0))

static func _spoked_wheel(parent: Node3D, c: Vector3, r: float, tire: Material, metal: Material) -> void:
	_ring(parent, c, r - 0.035, r, tire, Vector3(0, 0, 90))
	for k in range(4):
		_cyl(parent, c, 0.004, 0.004, r * 1.9, metal, Vector3.ONE, Vector3(45.0 * k, 0, 0))
	_cyl(parent, c, 0.025, 0.025, 0.06, metal, Vector3.ONE, Vector3(0, 0, 90))

static func _ring(parent: Node3D, pos: Vector3, r_in: float, r_out: float, m: Material, rot_deg: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r_in
	tm.outer_radius = r_out
	tm.rings = 16
	tm.ring_segments = 6
	tm.material = m
	mi.mesh = tm
	mi.position = pos
	mi.scale = sc
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)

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

static func _capsule(parent: Node3D, pos: Vector3, r: float, h: float, m: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 10
	cm.rings = 2
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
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
