class_name TrafficRegulator3D
extends Node3D

# Сигналы регулировщика по Разделу 5, пункту 10 ПДД Республики Казахстан
enum Gesture {
	ARMS_SIDE,         # Руки вытянуты в стороны или опущены
	RIGHT_ARM_FORWARD, # Правая рука с жезлом вытянута вперед
	HAND_UP            # Правая рука с жезлом поднята вверх (Внимание! Всем стоять!)
}

@export var phase_duration: float = 11.0
@export var hand_up_duration: float = 3.2

var current_gesture: Gesture = Gesture.ARMS_SIDE
var target_yaw_deg: float = 0.0

var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _body_pivot: Node3D
var _phase_timer: float = 0.0
var _step_index: int = 0

# Цикл фаз: смена жеста и поворота корпуса всегда через предупредительный жест HAND_UP + свисток!
var _cycle_sequence: Array[Dictionary] = [
	{"gesture": Gesture.ARMS_SIDE,         "yaw": 90.0},  # Боком к Север-Юг (Абылай хана едет прямо и направо)
	{"gesture": Gesture.HAND_UP,           "yaw": 90.0},  # Смена фазы (всем стоять!)
	{"gesture": Gesture.RIGHT_ARM_FORWARD, "yaw": 90.0},  # Левым боком к Югу (Абылай хана во все стороны), грудью к Востоку (только направо)
	{"gesture": Gesture.HAND_UP,           "yaw": 0.0},   # Смена фазы
	{"gesture": Gesture.ARMS_SIDE,         "yaw": 0.0},   # Боком к Запад-Восток (Толе би едет прямо и направо, Абылай хана стоит — грудь/спина!)
	{"gesture": Gesture.HAND_UP,           "yaw": 180.0}, # Смена фазы
	{"gesture": Gesture.RIGHT_ARM_FORWARD, "yaw": 0.0},   # Грудью к Югу (Абылай хана ТОЛЬКО направо!), левым боком к Востоку
	{"gesture": Gesture.HAND_UP,           "yaw": 90.0}   # Смена фазы
]

func _ready() -> void:
	add_to_group("traffic_regulators")
	_build_officer_mesh()
	_apply_cycle_step(0, false)

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return

	_phase_timer -= delta
	if _phase_timer <= 0.0:
		_step_index = (_step_index + 1) % _cycle_sequence.size()
		_apply_cycle_step(_step_index, true)

	_animate_officer(delta)

func _apply_cycle_step(idx: int, play_whistle: bool) -> void:
	var item: Dictionary = _cycle_sequence[idx]
	current_gesture = item["gesture"] as Gesture
	target_yaw_deg = float(item["yaw"])
	_phase_timer = hand_up_duration if current_gesture == Gesture.HAND_UP else phase_duration

	if play_whistle and current_gesture == Gesture.HAND_UP:
		var player := PddManager.player_node as Node3D
		if player and is_instance_valid(player) and global_position.distance_to(player.global_position) < 65.0:
			if AudioVoiceManager:
				AudioVoiceManager.play_regulator_whistle()

# Возвращает битовую маску разрешенных направлений (LanePath.TurnDirection) для авто, едущего с вектором approach_forward!
func get_allowed_turns_for_approach(approach_forward: Vector3) -> int:
	if current_gesture == Gesture.HAND_UP:
		return 0

	var fwd_flat := Vector3(approach_forward.x, 0.0, approach_forward.z).normalized()
	if fwd_flat.length_squared() < 0.01:
		return 0

	# Вектор от регулировщика к подъезжающему авто = -fwd_flat
	var from_reg_to_car := -fwd_flat
	var reg_chest := _body_pivot.global_transform.basis.z.normalized() if _body_pivot else global_transform.basis.z.normalized()
	var reg_left := _body_pivot.global_transform.basis.x.normalized() if _body_pivot else global_transform.basis.x.normalized()
	reg_chest.y = 0.0; reg_chest = reg_chest.normalized()
	reg_left.y = 0.0; reg_left = reg_left.normalized()

	var dot_chest := from_reg_to_car.dot(reg_chest)
	var dot_left := from_reg_to_car.dot(reg_left)

	var is_chest := dot_chest > 0.55
	var is_back := dot_chest < -0.55
	var is_left_side := dot_left > 0.55
	var is_right_side := dot_left < -0.55

	match current_gesture:
		Gesture.ARMS_SIDE:
			# Со стороны груди и спины — ЗАПРЕЩЕНО; со стороны левого и правого бока — ПРЯМО и НАПРАВО
			if is_left_side or is_right_side:
				return LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.RIGHT
			return 0

		Gesture.RIGHT_ARM_FORWARD:
			# Со стороны левого бока — ВО ВСЕХ НАПРАВЛЕНИЯХ; со стороны груди — ТОЛЬКО НАПРАВО; правый бок и спина — ЗАПРЕЩЕНО
			if is_left_side:
				return LanePath.TurnDirection.STRAIGHT | LanePath.TurnDirection.RIGHT | LanePath.TurnDirection.LEFT | LanePath.TurnDirection.U_TURN
			elif is_chest:
				return LanePath.TurnDirection.RIGHT
			elif is_right_side or is_back:
				return 0

	return 0

func get_human_hint_for_approach(approach_forward: Vector3) -> String:
	var allowed := get_allowed_turns_for_approach(approach_forward)
	var gesture_txt := ""
	match current_gesture:
		Gesture.HAND_UP:
			return tr("👮 РЕГУЛИРОВЩИК (п. 5.10 ПДД РК): Жезл поднят ВВЕРХ — ВСЕМ СТОЯТЬ! (Смена фазы)")
		Gesture.ARMS_SIDE:
			gesture_txt = tr("Руки в стороны")
		Gesture.RIGHT_ARM_FORWARD:
			gesture_txt = tr("Правая рука вперед")

	if allowed == 0:
		return tr("👮 РЕГУЛИРОВЩИК (%s): Грудь/Спина/Правый бок — ДВИЖЕНИЕ ЗАПРЕЩЕНО (Стойте у стоп-линии!)") % gesture_txt
	elif allowed == LanePath.TurnDirection.RIGHT:
		return tr("👮 РЕГУЛИРОВЩИК (%s → Грудь): Разрешен ТОЛЬКО поворот НАПРАВО!") % gesture_txt
	elif (allowed & LanePath.TurnDirection.LEFT) != 0:
		return tr("👮 РЕГУЛИРОВЩИК (%s → Левый бок): Разрешено ВО ВСЕХ НАПРАВЛЕНИЯХ (с соблюдением ряда)!") % gesture_txt
	else:
		return tr("👮 РЕГУЛИРОВЩИК (%s → Бок): Разрешено ПРЯМО и НАПРАВО (налево нельзя)!") % gesture_txt

func _animate_officer(delta: float) -> void:
	if not _body_pivot:
		return
	var current_y := _body_pivot.rotation_degrees.y
	var diff := wrapf(target_yaw_deg - current_y, -180.0, 180.0)
	_body_pivot.rotation_degrees.y = current_y + clampf(diff, -220.0 * delta, 220.0 * delta)

	var target_l := Vector3.ZERO
	var target_r := Vector3.ZERO
	match current_gesture:
		Gesture.ARMS_SIDE:
			# Руки разведены в стороны вдоль плеч (+X и -X)
			target_l = Vector3(0.0, 0.0, 88.0)
			target_r = Vector3(0.0, 0.0, -88.0)
		Gesture.RIGHT_ARM_FORWARD:
			# Правая рука с жезлом вытянута прямо вперед (+Z), левая опущена
			target_l = Vector3(0.0, 0.0, 6.0)
			target_r = Vector3(-90.0, 0.0, 0.0)
		Gesture.HAND_UP:
			# Правая рука с жезлом поднята вертикально вверх
			target_l = Vector3(0.0, 0.0, 6.0)
			target_r = Vector3(-174.0, 0.0, -8.0)

	var spd := clampf(delta * 8.5, 0.0, 1.0)
	if _left_arm_pivot:
		_left_arm_pivot.rotation_degrees = _left_arm_pivot.rotation_degrees.lerp(target_l, spd)
	if _right_arm_pivot:
		_right_arm_pivot.rotation_degrees = _right_arm_pivot.rotation_degrees.lerp(target_r, spd)

func _build_officer_mesh() -> void:
	# Подиум-островок регулировщика (чтобы отлично было видно издалека и на перекрестке)
	var podium_m := _mat(Color(0.24, 0.26, 0.30), 0.7)
	var ring_m := _mat(Color(0.96, 0.80, 0.10), 0.4)
	ring_m.emission_enabled = true
	ring_m.emission = Color(0.96, 0.80, 0.10)
	ring_m.emission_energy_multiplier = 1.4 if GameSettings.is_dark_time() else 0.4
	_cyl(self, Vector3(0, 0.12, 0), 0.85, 0.95, 0.24, podium_m)
	_cyl(self, Vector3(0, 0.25, 0), 0.82, 0.84, 0.04, ring_m)

	_body_pivot = Node3D.new()
	_body_pivot.name = "OfficerBodyPivot"
	_body_pivot.position = Vector3(0, 0.26, 0)
	add_child(_body_pivot)

	var uniform_dark := _mat(Color(0.06, 0.14, 0.32), 0.75)
	var vest_neon := _mat(Color(0.84, 0.98, 0.12), 0.45)
	vest_neon.emission_enabled = true
	vest_neon.emission = Color(0.84, 0.98, 0.12)
	vest_neon.emission_energy_multiplier = 2.2 if GameSettings.is_dark_time() else 0.65
	var skin_m := _mat(Color(0.92, 0.76, 0.64), 0.75)
	var white_m := _mat(Color(0.98, 0.98, 1.0), 0.3)
	var black_m := _mat(Color(0.08, 0.08, 0.09), 0.6)
	if GameSettings.is_dark_time():
		white_m.emission_enabled = true
		white_m.emission = Color.WHITE
		white_m.emission_energy_multiplier = 2.4

	# Фигура строится теми же деталями, что и пешеходы; лицо у них в −Z, у регулировщика грудь в +Z
	var fig := Node3D.new()
	fig.rotation_degrees.y = 180.0
	_body_pivot.add_child(fig)
	var P := PedestrianFactory
	for x in [-0.095, 0.095]:
		P._build_leg(fig, x, uniform_dark, uniform_dark, black_m, false)
	P._sphere(fig, Vector3(0, 0.90, 0), 0.175, uniform_dark, Vector3(1.05, 0.55, 0.72))
	# жилет с отражающими полосами, ремень, воротник
	var sc := Vector3(1.0, 1.0, 0.66)
	P._cyl(fig, Vector3(0, 1.18, 0), 0.205, 0.180, 0.46, vest_neon, sc)
	P._sphere(fig, Vector3(0, 1.405, 0), 0.195, vest_neon, Vector3(1.22, 0.40, 0.68))
	P._cyl(fig, Vector3(0, 1.08, 0), 0.193, 0.189, 0.055, white_m, sc)
	P._cyl(fig, Vector3(0, 1.26, 0), 0.212, 0.207, 0.055, white_m, sc)
	for x in [-0.10, 0.10]:
		P._box(fig, Vector3(x, 1.34, 0), Vector3(0.045, 0.20, 0.29), white_m)
	P._cyl(fig, Vector3(0, 0.955, 0), 0.186, 0.186, 0.045, black_m, sc)
	P._cyl(fig, Vector3(0, 1.455, 0), 0.066, 0.085, 0.055, uniform_dark)
	P._build_head(fig, skin_m, _mat(Color(0.10, 0.07, 0.05)), 26, false, false)
	P._sphere(fig, Vector3(0, 1.640, 0.045), 0.098, _mat(Color(0.10, 0.07, 0.05)), Vector3(1.0, 1.0, 0.75))
	P._police_cap(fig)
	StaticMeshMerger.merge_levels(fig, 160.0)

	# Левая рука (+X) и правая рука (−X) с чёрно-белым светящимся жезлом
	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.position = Vector3(0.27, 1.40, 0.0)
	_body_pivot.add_child(_left_arm_pivot)
	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.position = Vector3(-0.27, 1.40, 0.0)
	_body_pivot.add_child(_right_arm_pivot)
	for arm in [_left_arm_pivot, _right_arm_pivot]:
		P._sphere(arm, Vector3.ZERO, 0.066, uniform_dark)
		P._capsule(arm, Vector3(0, -0.27, 0), 0.054, 0.56, uniform_dark)
		_cyl(arm, Vector3(0, -0.47, 0), 0.058, 0.058, 0.05, white_m)
		P._sphere(arm, Vector3(0, -0.60, 0), 0.052, white_m, Vector3(0.75, 1.25, 1.0))

	# Полосатый жезл (5 чередующихся черно-белых сегментов + красный светоотражатель на конце)
	var red_tip := _mat(Color(1.0, 0.14, 0.12), 0.2)
	red_tip.emission_enabled = true
	red_tip.emission = Color(1.0, 0.14, 0.12)
	red_tip.emission_energy_multiplier = 3.2
	for s in range(5):
		var seg_m := white_m if (s % 2 == 0) else black_m
		_cyl(_right_arm_pivot, Vector3(0, -0.68 - float(s) * 0.11, 0), 0.032, 0.032, 0.11, seg_m)
	_cyl(_right_arm_pivot, Vector3(0, -1.24, 0), 0.038, 0.038, 0.10, red_tip)
	for arm in [_left_arm_pivot, _right_arm_pivot]:
		StaticMeshMerger.merge_direct(arm, 160.0)

static func _mat(c: Color, rough: float = 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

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
