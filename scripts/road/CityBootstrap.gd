class_name CityBootstrap
extends Node3D

@export var player_car: PlayerCarController
@export var instructor: DrivingInstructor
@export var tutorial_director: TutorialDirector

signal city_ready
var is_ready := false

func _ready() -> void:
	if LoadingScreen.current:
		# Пока город не готов, машины, физика и таймеры стоят, а 3D не рисуется
		get_tree().paused = true
		get_viewport().disable_3d = true
		LoadingScreen.current.begin_frame()
	await _build_city()
	if LoadingScreen.current:
		get_viewport().disable_3d = false
		# Первые кадры видеочип готовит шейдеры: держим экран загрузки, пока картинка не появится
		for i in range(3):
			await get_tree().process_frame
		get_tree().paused = false
		LoadingScreen.current.close()
	is_ready = true
	city_ready.emit()

# Игрок вышел, не дождавшись загрузки
func _exit_tree() -> void:
	if not is_ready:
		get_tree().paused = false
		get_viewport().disable_3d = false

## Часть города готова: сливаем её детали и, если пора, отдаём кадр экрану загрузки.
## Без экрана загрузки (тесты, запуск сцены из редактора) город строится сразу целиком.
func built(progress: float) -> void:
	StaticMeshMerger.merge_city(self)
	var screen := LoadingScreen.current
	if screen == null:
		return
	screen.set_progress(progress)
	if screen.frame_is_over():
		await get_tree().process_frame
		if not is_inside_tree():
			await tree_entered # игрок вышел: недостроенный город сейчас удалят вместе с этим ожиданием
		if is_instance_valid(screen):
			screen.begin_frame()

func _build_city() -> void:
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun_node := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	TimeOfDayManager.apply_environment(env_node, sun_node)
	AtmosphereFactory.add_clouds(self)
	_spawn_weather_particles()

	await _build_almaty_city_network()
	AlmatyArchitectureFactory.build_alatau_mountains_backdrop(self)
	LandmarkFactory.koktobe_cable_car(self)
	AutodromeBuilder.build_autodrome(self, Vector3(210.0, 0.0, 0.0))
	# v8.7: тысячи мелких деталей → несколько сеток на квартал (быстро на телефонах)
	await built(1.0)
	StaticMeshMerger.finish()

	if GameSettings.current_mode == GameSettings.GameMode.FREE_DRIVE:
		var sights := SightsTracker.new()
		sights.name = "SightsTracker"
		add_child(sights)

	_position_player_for_mode()
	ProgressManager.begin_session(instructor)
	if tutorial_director:
		tutorial_director.start_tutorial()

func _position_player_for_mode() -> void:
	if not player_car:
		return

	match GameSettings.current_mode:
		GameSettings.GameMode.BEGINNER_TUTORIAL:
			# Чистая просторная учебная полоса автодрома без препятствий спереди (безопасное обучение с нуля!)
			player_car.set_spawn_transform(Vector3(176.0, 0.65, -48.0), Vector3(0.0, 0.0, 0.0))

		GameSettings.GameMode.RAILWAY_DRILL:
			# Старт на северном выезде пр. Назарбаева (Алматы-2) за 28 м перед Ж/Д переездом со шлагбаумом!
			player_car.set_spawn_transform(Vector3(1.875, 0.65, CityMap.RAIL_Z + 31.0), Vector3(0.0, 180.0, 0.0))
			GameSettings.speak_instruction(
				tr("Тренировка проезда железнодорожного переезда по Разделу 15 ПДД РК. Остановитесь у стоп-линии на красный сигнал, пропустите поезд и проезжайте только на бело-лунный мигающий сигнал."),
				"Теміржол өткелінен өту жаттығуы. Қызыл сигналда тоқтап, пойызды өткізіңіз, тек ақ-ай түсті сигналда жүріңіз.",
				"start_exam"
			)

		GameSettings.GameMode.REGULATOR_DRILL:
			# Старт на пр. Абылай хана за 28 м перед перекрестком с 3D-регулировщиком (ул. Толе би)!
			player_car.set_spawn_transform(Vector3(-95.0 + 1.875, 0.65, -62.0), Vector3(0.0, 180.0, 0.0))
			GameSettings.speak_instruction(
				tr("Тренировка проезда перекрестка с регулировщиком по Разделу 5, пункту 10 ПДД РК. Жесты регулировщика имеют приоритет над светофором!"),
				"Реттеуші бар қиылыстан өту жаттығуы. Реттеушінің ишарасы бағдаршамнан басым!",
				"start_exam"
			)

		GameSettings.GameMode.AUTODROME_EXAM:
			player_car.set_spawn_transform(Vector3(188.0, 0.65, -32.0), Vector3(0.0, 0.0, 0.0))
			GameSettings.speak_instruction(
				tr("Автодром СпецЦОНа. Выполните четыре упражнения: Эстакада, Змейка, Гараж и Параллельная парковка."),
				"Мамандандырылған ХҚКО автодромы. Төрт жаттығуды орындаңыз: Эстакада, Жылан, Гараж және Параллель тұрақ.",
				"autodrome_start"
			)

		GameSettings.GameMode.DOSTYK_HILL_DRILL:
			player_car.set_spawn_transform(Vector3(95.0 - 1.875, 0.65, 96.0), Vector3(0.0, 0.0, 0.0))
			GameSettings.speak_instruction(
				tr("Тренировка подъема по проспекту Достык в сторону Медеу. Остановитесь на светофоре на склоне и поднимитесь без отката."),
				"Достық даңғылымен Медеу жаққа көтерілу жаттығуы. Бағдаршамда тоқтап, артқа сырғымай жоғары көтеріліңіз.",
				"start_exam"
			)

		GameSettings.GameMode.PARALLEL_PARKING_DRILL:
			player_car.set_spawn_transform(Vector3(-32.0, 0.65, 95.0 - 5.625), Vector3(0.0, -90.0, 0.0))
			GameSettings.speak_instruction(
				tr("Тренировка параллельной парковки на улице Сатпаева. Включите правый поворотник и заезжайте задним ходом в карман между машинами."),
				"Сәтбаев көшесінде параллель тұрақ жаттығуы. Оң бұрылыс шамын қосып, екі көліктің арасына артпен кіріңіз.",
				"pull_over"
			)

		_:
			player_car.set_spawn_transform(Vector3(-93.125, 0.65, 79.0), Vector3(0.0, 180.0, 0.0))
			var night_tip := tr(" На улице темно — обязательно включите ближний свет фар.") if GameSettings.is_dark_time() else ""
			GameSettings.speak_instruction(
				tr("Алматы, проспект Абылай хана. Снимите ручник, включите ближний свет и начинайте движение.") + night_tip,
				"Алматы, Абылай хан даңғылы. Тұрақ тежегішін босатып, жарық шамдарын қосып қозғалысты бастаңыз.",
				"start_exam"
			)

func _spawn_weather_particles() -> void:
	if not player_car:
		return
	var need_snow := (GameSettings.weather_mode == GameSettings.WeatherMode.WINTER_ICE)
	var need_rain := (GameSettings.weather_mode == GameSettings.WeatherMode.RAIN)
	var need_leaves := (GameSettings.weather_mode == GameSettings.WeatherMode.CLEAR and GameSettings.season_mode == GameSettings.SeasonMode.AUTUMN)
	if not (need_snow or need_rain or need_leaves):
		return

	var particles := GPUParticles3D.new()
	particles.name = "WeatherParticles"
	particles.position = Vector3(0.0, 10.0, 0.0)
	particles.amount = 180 if need_leaves else (320 if GameSettings.graphics_quality == GameSettings.GraphicsQuality.LOW else 650)
	particles.lifetime = 2.6 if need_leaves else 1.6
	particles.preprocess = 1.0

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(24.0, 1.0, 24.0)
	proc.direction = Vector3(0.3 if need_leaves else 0.0, -1.0, 0.0)
	proc.spread = 22.0 if need_leaves else 8.0
	proc.initial_velocity_min = 14.0 if need_rain else (1.8 if need_leaves else 3.5)
	proc.initial_velocity_max = 18.0 if need_rain else (3.0 if need_leaves else 5.5)
	particles.process_material = proc

	var drop := BoxMesh.new()
	drop.size = Vector3(0.02, 0.45, 0.02) if need_rain else (Vector3(0.16, 0.03, 0.12) if need_leaves else Vector3(0.08, 0.08, 0.08))
	var d_mat := StandardMaterial3D.new()
	if need_rain:
		d_mat.albedo_color = Color(0.75, 0.85, 1.0, 0.65)
	elif need_leaves:
		d_mat.albedo_color = Color(0.92, 0.56, 0.12, 0.92)
	else:
		d_mat.albedo_color = Color(0.96, 0.98, 1.0, 0.9)
	d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = d_mat
	particles.draw_pass_1 = drop

	player_car.add_child(particles)

# v8.11: город собирается по плану CityMap — 5 проспектов с севера на юг и 6 улиц с запада на восток,
# все с движением в обе стороны. Старый центр (учебные задания) остался на прежних координатах.
func _build_almaty_city_network() -> void:
	var step := 95.0
	var north := Vector2i(CityMap.COL_NAZARBAYEV, 0)
	var foot := Vector2i(CityMap.COL_DOSTYK, CityMap.ROW_SATPAYEV)

	# 1. Перекрёстки и улицы
	var roads := CityRoads.new(self, instructor)
	roads.build_junctions()
	await built(0.05)
	await roads.build_streets()

	# 2. Кварталы и достопримечательности
	await _build_blocks()

	# 3. Подъём по пр. Достык к Медеу
	var hill := DostykHillBuilder.build_dostyk_hill_route(self, Vector3(step, 0.0, step + 7.5), instructor, roads.turns_at(foot, 0))
	roads.leaving[[foot, 2]] = hill["seg_1"]
	roads.register(hill["down"], foot, 0)
	await built(0.86)

	# 4. Северный выезд пр. Назарбаева через железную дорогу (раздел 15 ПДД РК)
	var rail_avenue := _build_rail_avenue(roads.turns_at(north, 2))
	roads.leaving[[north, 0]] = rail_avenue
	roads.register(rail_avenue["back"], north, 2)
	await built(0.88)

	# 5. Дорожный граф и светофоры
	roads.link_all()
	add_child(roads.traffic_lights())
	_spawn_hazards(step)

	# 6. Регулировщик на перекрёстке пр. Абылай хана / ул. Толе би (раздел 5, п. 10 ПДД РК)
	if GameSettings.enable_regulator_in_city or GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
		var at := Vector2i(CityMap.COL_ABYLAI, CityMap.ROW_TOLE_BI)
		var reg := TrafficRegulator3D.new()
		reg.name = "AlmatyTrafficRegulator"
		reg.position = CityMap.node_pos(at.x, at.y)
		add_child(reg)
		(roads.junctions[at] as IntersectionController).active_regulator = reg
		for dir in range(4):
			var half := roads.half_at(at, dir)
			if not half.is_empty() and half["stop_line"]:
				(half["stop_line"] as StopLineTrigger).active_regulator = reg

	# 7. Порталы фотовидеофиксации «Сергек»
	_spawn_sergek_gantry("Сергек • пр. Достык (Bus Lane)", Vector3(step, 0.0, -step * 0.5), 180.0, 60.0, true)
	_spawn_sergek_gantry("Сергек • пр. Назарбаева (Bus Lane)", Vector3(0.0, 0.0, step * 0.5), 0.0, 60.0, true)
	_spawn_sergek_gantry("Сергек • ул. Сатпаева (40 км/ч)", Vector3(step * 0.5, 0.0, step), 90.0, 40.0, false)
	_spawn_sergek_gantry("Сергек • пр. Аль-Фараби (80 км/ч)", Vector3(-step * 1.5, 0.0, step * 2.0), -90.0, 80.0, false)

	_spawn_sergek_gantry("Сергек • пр. Сейфуллина (60 км/ч)", Vector3(-step * 2.0, 0.0, -step * 0.5), 180.0, 60.0, false)
	_spawn_sergek_gantry("Сергек • пр. Абылай хана (60 км/ч)", Vector3(-step, 0.0, step * 0.5 - 12.0), 180.0, 60.0, false)
	_spawn_sergek_gantry("Сергек • пр. Райымбека (Bus Lane)", Vector3(step * 0.5, 0.0, -step * 3.0), -90.0, 60.0, true)

	# 8. Машины и пешеходы. Дальше их держит рядом с игроком CityLife.
	var life := CityLife.new()
	life.name = "CityLife"
	add_child(life)
	for tile in roads.roads:
		var road: Dictionary = roads.roads[tile]
		for half in [road, road["back"]]:
			life.add_road(half)
			if half["crosswalk"]:
				life.add_crosswalk(half["crosswalk"])
			if half.get("mid_crosswalk"):
				life.add_crosswalk(half["mid_crosswalk"])
			var node: Node3D = half["root"]
			life.add_sidewalk(node.to_global(Vector3(11.5, 0.10, 24.0)), node.to_global(Vector3(11.5, 0.10, -24.0)))
	await _spawn_traffic(roads)
	_spawn_diverse_almaty_npcs(step, roads)

	# 9. Проверки ПДД на всех улицах
	if GameSettings.current_mode in [GameSettings.GameMode.FREE_DRIVE, GameSettings.GameMode.CITY_EXAM]:
		var rules := StreetRules.new()
		rules.name = "StreetRules"
		rules.roads = roads
		rules.instructor = instructor
		add_child(rules)
		var drills := StreetDrills.new()
		drills.name = "StreetDrills"
		drills.roads = roads
		add_child(drills)

func _build_blocks() -> void:
	const B := AlmatyArchitectureFactory.BlockDistrict
	# [x, z, что стоит, поворот]; строка — особое здание, число — обычный квартал
	var blocks := [
		# между Райымбека и Гоголя
		[-237.5, -237.5, B.SOVIET_MICRODISTRICT, 90.0], [-142.5, -237.5, B.CLASSIC_QUARTER, 0.0],
		[-47.5, -237.5, "tsum", 0.0], [47.5, -237.5, "bazaar", 0.0],
		# между Гоголя и Толе би
		[-237.5, -142.5, B.CLASSIC_QUARTER, 0.0], [-142.5, -142.5, B.CLASSIC_QUARTER, 90.0],
		[-47.5, -142.5, "gov_house", 0.0], [47.5, -142.5, B.PANFILOV_PARK, 0.0],
		# между Толе би и Абая
		[-237.5, -47.5, "nikolsky", -90.0], [-142.5, -47.5, B.CLASSIC_QUARTER, 180.0],
		[-47.5, -47.5, B.OPERA, 0.0], [47.5, -47.5, B.HOTEL_KAZAKHSTAN_DOSTYK, 0.0],
		# между Абая и Сатпаева
		[-237.5, 47.5, "kaznitu", 0.0], [-142.5, 47.5, B.MODERN_BUSINESS_ALMATY, 90.0],
		[-47.5, 47.5, B.SOVIET_MICRODISTRICT, 0.0], [47.5, 47.5, B.MODERN_BUSINESS_ALMATY, 0.0],
		# между Сатпаева и Аль-Фараби
		[-237.5, 142.5, "esentai", 0.0], [-142.5, 142.5, "nurly_tau", 0.0],
		[-47.5, 142.5, "republic", 180.0], [47.5, 142.5, "museum", -90.0],
	]
	for i in range(blocks.size()):
		var q: Array = blocks[i]
		var at := Vector3(q[0], 0.0, q[1])
		if q[2] is String:
			HistoricLandmarks.block(self, q[2], at, 76.0, 76.0, q[3])
		else:
			AlmatyArchitectureFactory.build_almaty_block(self, at, 76.0, 76.0, q[2], q[3])
		await built(0.5 + 0.2 * float(i + 1) / blocks.size())
	# вокзал в начале пр. Абылай хана, здания за пр. Достык и за ул. Байтурсынова
	HistoricLandmarks.block(self, "station", Vector3(-95.0, 0.0, -320.0), 84.0, 44.0, 0.0)
	HistoricLandmarks.block(self, "mosque", Vector3(131.0, 0.0, -237.5), 76.0, 52.0, -90.0)
	HistoricLandmarks.block(self, "arasan", Vector3(131.0, 0.0, -142.5), 76.0, 52.0, -90.0)
	HistoricLandmarks.block(self, "palace", Vector3(131.0, 0.0, -37.0), 92.0, 52.0, -90.0)
	HistoricLandmarks.block(self, "auezov", Vector3(-321.0, 0.0, -47.5), 76.0, 52.0, 90.0)
	HistoricLandmarks.block(self, "circus", Vector3(-321.0, 0.0, 47.5), 76.0, 52.0, 90.0)
	await built(0.72)
	# у остальных крайних улиц — ряды домов: [x, z, длина, глубина, поворот]
	var rows := [
		[-237.5, -316.0, 76.0, 40.0, 0.0], [-164.0, -316.0, 50.0, 40.0, 0.0], [-32.0, -316.0, 40.0, 40.0, 0.0],
		[49.0, -316.0, 74.0, 40.0, 0.0], [131.0, -316.0, 52.0, 40.0, 0.0],
		[131.0, 47.5, 76.0, 52.0, -90.0],
		[-321.0, -237.5, 76.0, 52.0, 90.0], [-321.0, -142.5, 76.0, 52.0, 90.0], [-321.0, 142.5, 76.0, 52.0, 90.0],
		[-237.5, 226.0, 76.0, 52.0, 180.0], [-142.5, 226.0, 76.0, 52.0, 180.0], [-47.5, 226.0, 76.0, 52.0, 180.0],
		[24.0, 226.0, 50.0, 52.0, 180.0],
		[34.0, -384.0, 60.0, 40.0, -90.0], [-34.0, -384.0, 60.0, 40.0, 90.0],
	]
	for i in range(rows.size()):
		var r: Array = rows[i]
		CityDetailFactory.build_street_row(self, Vector3(r[0], 0.0, r[1]), r[2], r[3], r[4], 11 + i)
		await built(0.72 + 0.12 * float(i + 1) / rows.size())
	AlmatyArchitectureFactory.build_distant_skyline(self, Vector3(-49.0, 0.0, -78.0), 410.0)
	# Ограда по краю карты и тупик за переездом — дальше ехать некуда, а не «обрыв»
	CityDetailFactory.perimeter_fence(self, CityMap.MAP_MIN, CityMap.MAP_MAX)
	CityDetailFactory.dead_end_barrier(self, Vector3(0.0, 0.0, CityMap.RAIL_Z - 74.5), 28.0, 0.0)

func _build_rail_avenue(back_turns: Array) -> Dictionary:
	var at := Vector3(CityMap.XS[CityMap.COL_NAZARBAYEV], 0.0, CityMap.RAIL_Z)
	# У переезда свои стоп-линии; на южном конце — обычный светофор на пр. Райымбека
	var r := RoadTileGenerator.build_straight_road(self, "Almaty2_RailwayAvenue", "пр. Назарбаева (Ж/Д переезд Алматы-2)",
		at, 0.0, CityMap.RAIL_AVENUE_LEN, false, 40.0, StopLineTrigger.ControlType.NONE, false, false, {
			"back_control": StopLineTrigger.ControlType.TRAFFIC_LIGHT,
			"back_crosswalk": true,
			"back_turns": back_turns,
		})
	var crossing := RailwayCrossing3D.new()
	crossing.name = "Almaty2_RailwayCrossing"
	crossing.position = at
	add_child(crossing)

	# Разворотная площадка за переездом
	var square := StaticBody3D.new()
	square.name = "Almaty2_StationSquare"
	square.position = at + Vector3(0.0, 0.0, -62.0)
	add_child(square)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(26.0, 0.4, 22.0)
	col.shape = box
	col.position.y = -0.2
	square.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(26.0, 0.06, 22.0)
	bm.material = VisualMaterials.asphalt()
	mi.mesh = bm
	mi.position.y = -0.03
	square.add_child(mi)
	return r

func _spawn_hazards(step: float) -> void:
	# v8.12: школы, ремонт и переходы между перекрёстками ставит StreetDrillBuilder на каждом участке,
	# здесь — только чёрный гололёд
	if GameSettings.is_winter_season():
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(-step + 3.75, 0.0, -24.0), 7.0, 14.0)
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(step - 3.75, 0.0, 32.0), 7.0, 14.0)
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(38.0, 0.0, step - 3.75), 14.0, 7.0)
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(-150.0, 0.0, step * 2.0 + 3.75), 14.0, 7.0)

# Все виды транспорта: [перекрёсток, направление к нему, полоса, доля пути, тип]
func _spawn_traffic(roads: CityRoads) -> void:
	const T := TrafficVehicleFactory.VehicleType
	var list := [
		[3, 2, 1, "right", 0.42, T.DUMP_TRUCK], [3, 2, 1, "right", 0.18, T.TAXI_ALMATY],
		[4, 2, 1, "right", 0.15, T.SEDAN], [4, 2, 1, "left", 0.30, T.POLICE_102],
		[4, 3, 2, "right", 0.18, T.ALMATY_BUS], [4, 3, 2, "left", 0.45, T.SUV],
		[4, 4, 2, "left", 0.25, T.AMBULANCE_103], [3, 4, 3, "right", 0.22, T.GAZEL_VAN],
		[3, 4, 3, "left", 0.55, T.HATCHBACK], [3, 3, 0, "right", 0.20, T.ALMATY_BUS],
		[3, 2, 0, "left", 0.35, T.SEDAN], [3, 3, 1, "left", 0.28, T.SEDAN],
		[2, 4, 2, "left", 0.30, T.TAXI_ALMATY], [2, 3, 2, "right", 0.35, T.HATCHBACK],
		[1, 3, 3, "right", 0.40, T.SUV], [2, 1, 0, "right", 0.30, T.GAZEL_VAN],
	]
	if GameSettings.graphics_quality != GameSettings.GraphicsQuality.LOW:
		list.append_array([
			[2, 4, 1, "right", 0.35, T.SEDAN], [2, 5, 1, "left", 0.30, T.SUV], [3, 3, 3, "right", 0.40, T.HATCHBACK],
			[4, 2, 0, "left", 0.30, T.TAXI_ALMATY], [1, 2, 3, "left", 0.50, T.SEDAN], [1, 4, 2, "left", 0.35, T.HATCHBACK],
		])
	if GameSettings.traffic_density == GameSettings.TrafficDensity.RUSH_HOUR:
		list.append_array([
			[2, 2, 0, "right", 0.35, T.TAXI_ALMATY], [2, 2, 0, "left", 0.60, T.SEDAN], [3, 2, 1, "left", 0.55, T.HATCHBACK],
			[4, 3, 2, "left", 0.78, T.GAZEL_VAN], [4, 4, 2, "right", 0.65, T.ALMATY_BUS], [2, 4, 3, "left", 0.40, T.SUV],
			[4, 3, 1, "right", 0.45, T.TAXI_ALMATY], [4, 3, 1, "left", 0.75, T.SEDAN], [3, 3, 0, "left", 0.52, T.HATCHBACK],
		])
	for i in range(list.size()):
		var q: Array = list[i]
		var half := roads.half_at(Vector2i(q[0], q[1]), q[2])
		TrafficVehicleFactory.spawn_traffic_vehicle(half[q[3]], q[4], q[5])
		await built(0.88 + 0.08 * float(i + 1) / list.size())

func _spawn_diverse_almaty_npcs(step: float, roads: CityRoads) -> void:
	# НПС на пешеходных переходах («зебрах») — включая детей у школы и слепого пешехода!
	PedestrianFactory.spawn_by_id(self, Vector3(-step - 8.5, 0.08, 9.5), Vector3(-step + 8.5, 0.08, 9.5), 0, roads.half_at(Vector2i(2, 3), 0)["crosswalk"])      # Первоклассник с ранцем
	PedestrianFactory.spawn_by_id(self, Vector3(-step - 8.5, 0.08, -step + 10.0), Vector3(-step + 8.5, 0.08, -step + 10.0), 20, roads.half_at(Vector2i(2, 2), 0)["crosswalk"]) # Незрячий с белой тростью (п.14.5!)
	PedestrianFactory.spawn_by_id(self, Vector3(-10.0, 0.08, -step - 8.5), Vector3(-10.0, 0.08, -step + 8.5), 7, roads.half_at(Vector2i(3, 2), 1)["crosswalk"])   # Взрослый с ребенком у школы
	PedestrianFactory.spawn_by_id(self, Vector3(step - 10.0, 0.08, -step - 8.5), Vector3(step - 10.0, 0.08, -step + 8.5), 36, roads.half_at(Vector2i(4, 2), 1)["crosswalk"]) # Курьер на электросамокате
	PedestrianFactory.spawn_by_id(self, Vector3(step - 8.5, 0.08, -10.0), Vector3(step + 8.5, 0.08, -10.0), 23, roads.half_at(Vector2i(4, 3), 2)["crosswalk"])    # Родитель с коляской
	PedestrianFactory.spawn_by_id(self, Vector3(step - 8.5, 0.08, step - 10.0), Vector3(step + 8.5, 0.08, step - 10.0), 16, roads.half_at(Vector2i(4, 4), 2)["crosswalk"])  # Инвалидная коляска
	PedestrianFactory.spawn_by_id(self, Vector3(10.0, 0.08, step - 8.5), Vector3(10.0, 0.08, step + 8.5), 8, roads.half_at(Vector2i(3, 4), 3)["crosswalk"])       # Прохожий с овчаркой
	PedestrianFactory.spawn_by_id(self, Vector3(-10.0, 0.08, -8.5), Vector3(-10.0, 0.08, 8.5), 14, roads.half_at(Vector2i(3, 3), 1)["crosswalk"])                 # Дедушка с тростью

	# Прогулочные маршруты по тротуарам Алматы (случайная ротация из всех 42 типажей при каждом запуске!)
	var sidewalk_routes := [
		[Vector3(-step + 11.5, 0.10, 66.0), Vector3(-step + 11.5, 0.10, 20.0), 13],  # Уличная собака у арыка
		[Vector3(-step + 11.5, 0.10, -20.0), Vector3(-step + 11.5, 0.10, -68.0), 9], # Девушка с корги
		[Vector3(-68.0, 0.10, -step + 11.5), Vector3(-22.0, 0.10, -step + 11.5), 3], # Ребенок с мячом у школы
		[Vector3(-22.0, 0.10, -step + 11.5), Vector3(-68.0, 0.10, -step + 11.5), 1], # Школьница в форме
		[Vector3(22.0, 0.10, -step + 11.5), Vector3(68.0, 0.10, -step + 11.5), 25],  # Дорожный рабочий в каске у ремонта
		[Vector3(step - 11.5, 0.10, -66.0), Vector3(step - 11.5, 0.10, -20.0), 38],  # Курьер на велосипеде
		[Vector3(step - 11.5, 0.10, 20.0), Vector3(step - 11.5, 0.10, 68.0), 26],    # Инспектор полиции РК
		[Vector3(66.0, 0.10, step - 11.5), Vector3(22.0, 0.10, step - 11.5), 15],    # Бабушка с сумкой-тележкой
		[Vector3(-22.0, 0.10, step - 11.5), Vector3(-68.0, 0.10, step - 11.5), 10],  # Бегун с хаски
		[Vector3(-66.0, 0.10, 11.5), Vector3(-22.0, 0.10, 11.5), 24],                # Дворник в жилете
		[Vector3(22.0, 0.10, -11.5), Vector3(68.0, 0.10, -11.5), 17],                # Аксакал в тюбетейке
		[Vector3(-11.5, 0.10, 66.0), Vector3(-11.5, 0.10, 22.0), 40],                # Велосипедист в шлеме
		[Vector3(11.5, 0.10, -22.0), Vector3(11.5, 0.10, -66.0), 29],                # Турист с чемоданом у гостиницы Казахстан
		[Vector3(-step - 11.5, 0.10, 58.0), Vector3(-step - 11.5, 0.10, -58.0), 33]  # Прохожий с зонтом
	]
	var max_sidewalk := 8 if GameSettings.graphics_quality == GameSettings.GraphicsQuality.LOW else sidewalk_routes.size()
	for i in range(max_sidewalk):
		var r: Array = sidewalk_routes[i]
		# Берем фиксированный тематический типаж или случайный из 42 видов
		var arch_id: int = r[2] if (i < 10) else randi_range(0, NpcArchetypeDB.get_count() - 1)
		PedestrianFactory.spawn_by_id(self, r[0], r[1], arch_id)

func _spawn_sergek_gantry(title: String, pos: Vector3, yaw_deg: float, limit_kmh: float, bus_lane_watch: bool) -> void:
	var g := SergekCameraGantry.new()
	g.gantry_title = title
	g.speed_limit_kmh = limit_kmh
	g.monitors_bus_lane = bus_lane_watch
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	add_child(g)
