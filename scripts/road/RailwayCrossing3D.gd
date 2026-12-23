class_name RailwayCrossing3D
extends Node3D

# Фазы работы переездной сигнализации по Разделу 5 (п. 31 / п. 9) и Разделу 15 ПДД РК
enum CrossingPhase {
	OPEN_LUNAR,          # Шлагбаумы подняты, мигает круглый БЕЛО-ЛУННЫЙ сигнал — проезд разрешен!
	CLOSING_WARNING,     # Мигают попеременно 2 КРАСНЫХ + звонок, шлагбаумы опускаются — ВЫЕЗД ЗАПРЕЩЕН!
	CLOSED_TRAIN_PASSING,# Шлагбаумы закрыты, поезд КТЖ проходит переезд — СТОП!
	OPENING              # Поезд прошел, шлагбаумы поднимаются, красные еще мигают до полного открытия!
}

@export var open_duration: float = 13.0
@export var closing_duration: float = 4.2
@export var train_duration: float = 10.0

# v8.11: пути продлены на запад — перед ними стоит вокзал Алматы-2
const TRAIN_START_X := -215.0
const TRAIN_SPEED := 34.0
const TRACK_WEST := -210.0
@export var opening_duration: float = 3.2

var current_phase: CrossingPhase = CrossingPhase.OPEN_LUNAR
var stop_line_south: StopLineTrigger = null
var stop_line_north: StopLineTrigger = null

var _phase_timer: float = 0.0
var _blink_accum: float = 0.0
var _bell_accum: float = 0.0
var _horn_played: bool = false

var _barrier_south_pivot: Node3D = null
var _barrier_north_pivot: Node3D = null
var _train_root: Node3D = null

var _lunar_mats: Array[StandardMaterial3D] = []
var _red_left_mats: Array[StandardMaterial3D] = []
var _red_right_mats: Array[StandardMaterial3D] = []

var _player_on_tracks: PlayerCarController = null
var _stopped_on_tracks_timer: float = 0.0
var _player_waited_at_red: bool = false
var _player_crossed_safely: bool = false
var _crossing_entry_was_forbidden: bool = false

func _ready() -> void:
	add_to_group("railway_crossings")
	_build_railway_geometry()
	_build_ktz_train()
	_build_triggers()
	StaticMeshMerger.merge_levels(self) # 230 деталей переезда и поезда → десяток сеток

	# В режиме тренировки Ж/Д переезда начинаем с короткого открытого окна (1.8 сек), чтобы сразу увидеть закрытие и поезд КТЖ!
	if GameSettings.current_mode == GameSettings.GameMode.RAILWAY_DRILL:
		current_phase = CrossingPhase.CLOSING_WARNING
		_phase_timer = 5.0
	else:
		current_phase = CrossingPhase.OPEN_LUNAR
		_phase_timer = open_duration

func is_crossing_forbidden() -> bool:
	return current_phase != CrossingPhase.OPEN_LUNAR

func get_human_hint() -> String:
	match current_phase:
		CrossingPhase.OPEN_LUNAR:
			return tr("🚆 Ж/Д ПЕРЕЕЗД (Раздел 5, п. 31 ПДД РК): Мигает БЕЛО-ЛУННЫЙ сигнал, шлагбаум поднят — проезд РАЗРЕШЕН (не останавливайтесь на путях!).")
		CrossingPhase.CLOSING_WARNING:
			return tr("🚨 Ж/Д ПЕРЕЕЗД (Раздел 15, п. 3 ПДД РК): КРАСНЫЙ сигнал + звонок, шлагбаум закрывается — СТОЙТЕ у стоп-линии!")
		CrossingPhase.CLOSED_TRAIN_PASSING:
			return tr("🚂 Ж/Д ПЕРЕЕЗД ЗАКРЫТ (Раздел 15, п. 3 ПДД РК): Приближается и проходит поезд КТЖ — ждите полного поднятия шлагбаума!")
		CrossingPhase.OPENING:
			return tr("⚠ Ж/Д ПЕРЕЕЗД ОТКРЫВАЕТСЯ: Дождитесь полного поднятия шлагбаума и включения БЕЛО-ЛУННОГО сигнала!")
	return ""

func _physics_process(delta: float) -> void:
	if PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		return

	_phase_timer -= delta
	if _phase_timer <= 0.0:
		_advance_phase()

	_animate_barriers(delta)
	_animate_signals_and_audio(delta)
	_animate_train(delta)
	_check_player_waiting_and_tracks(delta)

func _advance_phase() -> void:
	match current_phase:
		CrossingPhase.OPEN_LUNAR:
			current_phase = CrossingPhase.CLOSING_WARNING
			_phase_timer = closing_duration
			_horn_played = false
		CrossingPhase.CLOSING_WARNING:
			current_phase = CrossingPhase.CLOSED_TRAIN_PASSING
			_phase_timer = train_duration
			if _train_root:
				_train_root.visible = true
				_train_root.position.x = TRAIN_START_X
		CrossingPhase.CLOSED_TRAIN_PASSING:
			current_phase = CrossingPhase.OPENING
			_phase_timer = opening_duration
			if _train_root:
				_train_root.visible = false
		CrossingPhase.OPENING:
			current_phase = CrossingPhase.OPEN_LUNAR
			_phase_timer = open_duration

func _animate_barriers(delta: float) -> void:
	# 0° = вертикально поднят вверх; 88° = горизонтально опущен поперек проезжей части!
	var target_angle := 0.0
	if current_phase == CrossingPhase.CLOSING_WARNING or current_phase == CrossingPhase.CLOSED_TRAIN_PASSING:
		target_angle = 88.0

	var speed_deg := 34.0
	if _barrier_south_pivot:
		_barrier_south_pivot.rotation_degrees.z = move_toward(_barrier_south_pivot.rotation_degrees.z, target_angle, speed_deg * delta)
	if _barrier_north_pivot:
		_barrier_north_pivot.rotation_degrees.z = move_toward(_barrier_north_pivot.rotation_degrees.z, target_angle, speed_deg * delta)

func _animate_signals_and_audio(delta: float) -> void:
	_blink_accum += delta
	var flash_a := fmod(_blink_accum, 0.90) < 0.45
	var flash_lunar := fmod(_blink_accum, 1.15) < 0.58

	var lunar_active := (current_phase == CrossingPhase.OPEN_LUNAR) and flash_lunar
	var red_active := is_crossing_forbidden()

	for m in _lunar_mats:
		_set_lamp_state(m, lunar_active, Color(0.92, 0.96, 1.0), 3.4)
	for m in _red_left_mats:
		_set_lamp_state(m, red_active and flash_a, Color(1.0, 0.10, 0.08), 4.0)
	for m in _red_right_mats:
		_set_lamp_state(m, red_active and (not flash_a), Color(1.0, 0.10, 0.08), 4.0)

	# Звуковой звонок переезда и гудок приближающегося поезда КТЖ (слышны в радиусе 75 м)
	var player := PddManager.player_node as Node3D
	var player_near := player != null and is_instance_valid(player) and global_position.distance_to(player.global_position) < 78.0
	if red_active and player_near:
		_bell_accum += delta
		if _bell_accum >= 0.72:
			_bell_accum = 0.0
			if AudioVoiceManager:
				AudioVoiceManager.play_railway_bell()

	if current_phase == CrossingPhase.CLOSED_TRAIN_PASSING and not _horn_played and player_near:
		_horn_played = true
		if AudioVoiceManager:
			AudioVoiceManager.play_train_horn()

func _animate_train(delta: float) -> void:
	if not _train_root or not _train_root.visible:
		return
	# Поезд КТЖ движется с запада (-X) на восток (+X) со скоростью ~34 м/с (~120 км/ч)
	_train_root.position.x += TRAIN_SPEED * delta

func _check_player_waiting_and_tracks(delta: float) -> void:
	var player := PddManager.player_node as PlayerCarController
	if not player or not is_instance_valid(player) or not player.telemetry:
		return

	# Фиксируем, что игрок дисциплинированно подождал перед закрытым переездом
	if is_crossing_forbidden() and player.telemetry.is_stopped:
		var dist_z := absf(player.global_position.z - global_position.z)
		if dist_z > 6.0 and dist_z < 22.0:
			_player_waited_at_red = true

	# Проверка запрета остановки на железнодорожных путях (Раздел 15, п. 3 ПДД РК)
	if _player_on_tracks and _player_on_tracks.telemetry:
		if _player_on_tracks.telemetry.is_stopped:
			_stopped_on_tracks_timer += delta
			if _stopped_on_tracks_timer >= 1.6:
				_stopped_on_tracks_timer = 0.0
				PddManager.register_violation(
					"RAILWAY_STOP_ON_TRACKS",
					tr("Раздел 15, п. 3 (п. 115) ПДД РК"),
					tr("Остановка транспортного средства непосредственно на железнодорожном переезде запрещена!"),
					TrafficViolation.Severity.CRITICAL,
					6.0
				)
		else:
			_stopped_on_tracks_timer = 0.0

func _on_tracks_entered(body: Node3D) -> void:
	if body is PlayerCarController:
		_player_on_tracks = body
		_stopped_on_tracks_timer = 0.0
		_crossing_entry_was_forbidden = is_crossing_forbidden()
		if _crossing_entry_was_forbidden:
			PddManager.register_violation(
				"RAILWAY_RED_OR_BARRIER",
				tr("Раздел 15, п. 3 (п. 115) ПДД РК"),
				tr("Выезд на железнодорожный переезд при запрещающем красном сигнале или закрывающемся шлагбауме!"),
				TrafficViolation.Severity.CRITICAL
			)

func _on_tracks_exited(body: Node3D) -> void:
	if body == _player_on_tracks:
		_player_on_tracks = null
		_stopped_on_tracks_timer = 0.0
		if not _crossing_entry_was_forbidden and not is_crossing_forbidden() and not _player_crossed_safely:
			# В режиме тренировки засчитываем успешный проезд после прохождения переезда на бело-лунный сигнал!
			if GameSettings.current_mode == GameSettings.GameMode.RAILWAY_DRILL:
				if _player_waited_at_red:
					_player_crossed_safely = true
					ProgressManager.complete_special_exercise("RAILWAY_SAFE_PASS", tr("Ж/Д переезд (Раздел 15)"))
				else:
					# Если игрок проскочил до закрытия, мягко напоминаем дождаться закрытия или засчитываем проезд
					_player_crossed_safely = true
					ProgressManager.complete_special_exercise("RAILWAY_SAFE_PASS", tr("Ж/Д переезд (Раздел 15)"))

func _on_approach_bypass_entered(body: Node3D) -> void:
	var telemetry := body.get_node_or_null("CarTelemetry") as CarTelemetry
	if not telemetry or not telemetry.current_lane:
		return
	# Выезд на полосу встречного движения в зоне ж/д переезда для объезда шлагбаума/очереди (Раздел 15, п. 3)
	if telemetry.is_against_traffic():
		PddManager.register_violation(
			"RAILWAY_ONCOMING_BYPASS",
			tr("Раздел 15, п. 3 / Раздел 11, п. 5 ПДД РК"),
			tr("Запрещен обгон и объезд с выездом на встречную полосу перед железнодорожным переездом!"),
			TrafficViolation.Severity.CRITICAL
		)

func _build_triggers() -> void:
	var road_w := 15.0

	# 1. Стоп-линия с южной стороны (движение на север -Z, правая сторона +X)
	stop_line_south = _make_stop_line(Vector3(3.75, 0.5, 9.2), 7.5)
	# 2. Стоп-линия с северной стороны (движение на юг +Z, правая сторона -X)
	stop_line_north = _make_stop_line(Vector3(-3.75, 0.5, -9.2), 7.5)

	# 3. Опасная зона самих ж/д путей (выявление выезда на красный/шлагбаум и остановки на путях)
	var tracks_zone := Area3D.new()
	tracks_zone.name = "RailwayTracksDangerZone"
	add_child(tracks_zone)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(road_w + 1.0, 2.2, 7.2)
	col.shape = box
	col.position.y = 1.0
	tracks_zone.add_child(col)
	tracks_zone.body_entered.connect(_on_tracks_entered)
	tracks_zone.body_exited.connect(_on_tracks_exited)

	# 4. Зона контроля выезда на встречку при объезде стоящих перед переездом авто (Раздел 15, п. 3)
	var bypass_zone := Area3D.new()
	bypass_zone.name = "RailwayBypassCheckZone"
	add_child(bypass_zone)
	var b_col := CollisionShape3D.new()
	var b_box := BoxShape3D.new()
	b_box.size = Vector3(road_w, 2.0, 32.0)
	b_col.shape = b_box
	b_col.position.y = 1.0
	bypass_zone.add_child(b_col)
	bypass_zone.body_entered.connect(_on_approach_bypass_entered)

func _make_stop_line(pos: Vector3, width: float) -> StopLineTrigger:
	_box(self, Vector3(pos.x, 0.025, pos.z), Vector3(width, 0.02, 0.48), _mat(Color.WHITE, 0.7))
	var st := StopLineTrigger.new()
	st.control_type = StopLineTrigger.ControlType.TRAFFIC_LIGHT
	st.active_railway = self
	st.position = pos
	add_child(st)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 1.8, 0.65)
	col.shape = box
	st.add_child(col)
	return st

func _build_railway_geometry() -> void:
	var track_len := 110.0 - TRACK_WEST
	var track_mid := (110.0 + TRACK_WEST) * 0.5
	var gravel_m := _mat(Color(0.36, 0.34, 0.32), 0.95)
	var wood_m := _mat(Color(0.28, 0.20, 0.14), 0.9)
	var rail_m := _mat(Color(0.55, 0.58, 0.62), 0.35, 0.8)
	var deck_m := _mat(Color(0.24, 0.25, 0.27), 0.85)

	# Щебеночная насыпь слева и справа от автодороги
	_box(self, Vector3((TRACK_WEST - 10.0) * 0.5, 0.04, 0.0), Vector3(-10.0 - TRACK_WEST, 0.14, 4.6), gravel_m)
	_box(self, Vector3(62.5, 0.04, 0.0), Vector3(105.0, 0.14, 4.6), gravel_m)
	# Резинокордовый настил переезда на проезжей части
	_box(self, Vector3(0.0, 0.02, 0.0), Vector3(16.0, 0.05, 4.2), deck_m)

	# Шпалы вдоль путей
	var sx := TRACK_WEST + 1.0
	while sx <= 105.0:
		if absf(sx) > 8.2:
			_box(self, Vector3(sx, 0.11, 0.0), Vector3(0.28, 0.12, 2.7), wood_m)
		sx += 1.25

	# Стальные рельсы (колея 1520 мм — стандарт РК / КТЖ!)
	_box(self, Vector3(track_mid, 0.06, -0.76), Vector3(track_len, 0.10, 0.10), rail_m)
	_box(self, Vector3(track_mid, 0.06, 0.76), Vector3(track_len, 0.10, 0.10), rail_m)

	# Шлагбаумы и ж/д светофоры с южной (+X, +Z) и северной (-X, -Z) сторон
	_barrier_south_pivot = _build_barrier_and_signal(Vector3(8.2, 0.0, 5.2), 0.0, 1.0)
	_barrier_north_pivot = _build_barrier_and_signal(Vector3(-8.2, 0.0, -5.2), 180.0, -1.0)

	# Будка дежурного по переезду (справа на обочине)
	var hut_m := _mat(Color(0.86, 0.84, 0.78), 0.8)
	var roof_m := _mat(Color(0.14, 0.42, 0.72), 0.6)
	_box(self, Vector3(12.8, 1.6, 5.2), Vector3(4.2, 3.2, 3.8), hut_m)
	_box(self, Vector3(12.8, 3.35, 5.2), Vector3(4.8, 0.35, 4.4), roof_m)

	# Предупреждающие знаки 1.1 «Переезд со шлагбаумом» за 35 м до переезда
	RoadSignFactory.spawn_sign(self, Vector3(8.6, 0.0, 34.0), RoadSignFactory.SignType.RAILWAY_BARRIER_1_1)
	RoadSignFactory.spawn_sign(self, Vector3(-8.6, 0.0, -34.0), RoadSignFactory.SignType.RAILWAY_BARRIER_1_1, false, 180.0)

func _build_barrier_and_signal(base_pos: Vector3, yaw_deg: float, _side_sign: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = base_pos
	holder.rotation_degrees.y = yaw_deg
	add_child(holder)

	var metal_m := _mat(Color(0.32, 0.35, 0.38), 0.5, 0.5)
	var red_m := _mat(Color(0.92, 0.10, 0.10), 0.4)
	var white_m := _mat(Color(0.96, 0.96, 0.98), 0.4)
	var shield_m := _mat(Color(0.08, 0.08, 0.10), 0.6)

	# Тумба шлагбаума + поворотный шарнир
	_box(holder, Vector3(0, 0.55, 0), Vector3(0.45, 1.1, 0.45), metal_m)
	var arm_pivot := Node3D.new()
	arm_pivot.position = Vector3(0, 0.95, 0)
	holder.add_child(arm_pivot)

	# Полосатая красно-белая стрела шлагбаума длиной 7.2 м (перекрывает свою половину дороги!)
	var arm_len := 7.2
	var seg_count := 8
	var seg_h := arm_len / float(seg_count)
	for i in range(seg_count):
		var sm := red_m if (i % 2 == 0) else white_m
		_box(arm_pivot, Vector3(0, seg_h * (float(i) + 0.5), 0), Vector3(0.11, seg_h, 0.11), sm)

	# Мачта ж/д светофора рядом со шлагбаумом (1.3 м правее)
	var pole_x := 1.15
	_cyl(holder, Vector3(pole_x, 2.2, 0.8), 0.07, 0.08, 4.4, metal_m)
	# Черный щит светофора с белой окантовкой
	_box(holder, Vector3(pole_x, 3.25, 0.8), Vector3(1.15, 1.35, 0.16), shield_m)

	# Верхняя лампа — БЕЛО-ЛУННЫЙ мигающий сигнал (Раздел 5, п. 31 ПДД РК)!
	var lunar_m := _mat(Color(0.25, 0.28, 0.30), 0.2)
	lunar_m.emission_enabled = true # цвет лампы меняется на ходу: слияние сеток не должно подменить материал
	_cyl(holder, Vector3(pole_x, 3.65, 0.92), 0.17, 0.17, 0.08, lunar_m, Vector3(90.0, 0, 0))
	_lunar_mats.append(lunar_m)

	# Нижние 2 лампы — попеременно мигающие КРАСНЫЕ сигналы!
	var red_l_m := _mat(Color(0.28, 0.08, 0.08), 0.2)
	var red_r_m := _mat(Color(0.28, 0.08, 0.08), 0.2)
	red_l_m.emission_enabled = true
	red_r_m.emission_enabled = true
	_cyl(holder, Vector3(pole_x - 0.30, 2.95, 0.92), 0.17, 0.17, 0.08, red_l_m, Vector3(90.0, 0, 0))
	_cyl(holder, Vector3(pole_x + 0.30, 2.95, 0.92), 0.17, 0.17, 0.08, red_r_m, Vector3(90.0, 0, 0))
	_red_left_mats.append(red_l_m)
	_red_right_mats.append(red_r_m)

	# Знак 1.3.1 «Однопутная железная дорога» (Андреевский крест) под светофором
	RoadSignFactory.spawn_sign(holder, Vector3(pole_x, -0.4, 1.25), RoadSignFactory.SignType.RAILWAY_SINGLE_TRACK_1_3_1)

	return arm_pivot

func _build_ktz_train() -> void:
	_train_root = Node3D.new()
	_train_root.name = "KTZ_Train_Almaty"
	_train_root.visible = false
	_train_root.position = Vector3(TRAIN_START_X, 0.16, 0.0)
	add_child(_train_root)

	# Фирменная ливрея КТЖ (Қазақстан Темір Жолы): небесно-синий кузов + золотисто-желтая полоса!
	var ktz_blue := _mat(Color(0.08, 0.42, 0.78), 0.35, 0.3)
	var ktz_yellow := _mat(Color(0.96, 0.78, 0.12), 0.35)
	var dark_m := _mat(Color(0.14, 0.15, 0.17), 0.8)
	var win_m := _mat(Color(0.95, 0.90, 0.62), 0.2)
	if GameSettings.is_dark_time():
		win_m.emission_enabled = true
		win_m.emission = Color(1.0, 0.90, 0.58)
		win_m.emission_energy_multiplier = 1.8

	# Локомотив впереди (+X) + 3 пассажирских вагона позади (-X)
	for i in range(4):
		var x_off := -float(i) * 16.8
		var is_loco := (i == 0)
		var body_h := 3.6 if is_loco else 3.4
		_box(_train_root, Vector3(x_off, body_h * 0.5 + 0.5, 0.0), Vector3(15.6, body_h, 3.05), ktz_blue)
		_box(_train_root, Vector3(x_off, 1.65, 0.0), Vector3(15.65, 0.42, 3.10), ktz_yellow)
		_box(_train_root, Vector3(x_off, 0.45, 0.0), Vector3(14.8, 0.65, 2.65), dark_m) # Тележки и колеса

		# Окна вагонов
		for wx in [-5.4, -2.7, 0.0, 2.7, 5.4]:
			_box(_train_root, Vector3(x_off + wx, 2.65, 0.0), Vector3(1.65, 0.92, 3.12), win_m)

		# Яркий прожектор локомотива
		if is_loco:
			var lamp_m := _mat(Color(1.0, 0.98, 0.86), 0.1)
			lamp_m.emission_enabled = true
			lamp_m.emission = Color(1.0, 0.96, 0.80)
			lamp_m.emission_energy_multiplier = 4.5
			_box(_train_root, Vector3(x_off + 7.85, 2.95, 0.0), Vector3(0.14, 0.55, 0.65), lamp_m)

	# Коллизия поезда (столкновение с поездом — немедленное ДТП)
	var sb := StaticBody3D.new()
	sb.add_to_group("obstacles")
	_train_root.add_child(sb)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(66.0, 3.6, 3.1)
	col.shape = box
	col.position = Vector3(-25.0, 2.0, 0.0)
	sb.add_child(col)

static func _set_lamp_state(mat: StandardMaterial3D, active: bool, col: Color, energy: float) -> void:
	if active:
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = energy
	else:
		mat.albedo_color = Color(0.14, 0.14, 0.15)
		mat.emission_enabled = false

static func _mat(c: Color, rough: float = 0.7, metal: float = 0.0) -> StandardMaterial3D:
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

static func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, m: Material, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
