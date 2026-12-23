class_name CityBootstrap
extends Node3D

@export var player_car: PlayerCarController
@export var instructor: DrivingInstructor
@export var tutorial_director: TutorialDirector

func _ready() -> void:
	var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun_node := get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	TimeOfDayManager.apply_environment(env_node, sun_node)
	AtmosphereFactory.add_clouds(self)
	_spawn_weather_particles()

	_build_almaty_city_network()
	AlmatyArchitectureFactory.build_alatau_mountains_backdrop(self)
	LandmarkFactory.koktobe_cable_car(self)
	AutodromeBuilder.build_autodrome(self, Vector3(210.0, 0.0, 0.0))
	# v8.7: тысячи мелких деталей → несколько сеток на квартал (быстро на телефонах)
	var merged := StaticMeshMerger.merge_city(self)
	print_verbose("StaticMeshMerger: ", merged)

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
			player_car.set_spawn_transform(Vector3(1.875, 0.65, -124.0), Vector3(0.0, 180.0, 0.0))
			GameSettings.speak_instruction(
				tr("Тренировка проезда железнодорожного переезда по Разделу 15 ПДД РК. Остановитесь у стоп-линии на красный сигнал, пропустите поезд и проезжайте только на бело-лунный мигающий сигнал."),
				"Теміржол өткелінен өту жаттығуы. Қызыл сигналда тоқтап, пойызды өткізіңіз, тек ақ-ай түсті сигналда жүріңіз.",
				"start_exam"
			)

		GameSettings.GameMode.REGULATOR_DRILL:
			# Старт на пр. Абылай хана за 28 м перед перекрестком с 3D-регулировщиком (ул. Гоголя)!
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

func _build_almaty_city_network() -> void:
	var step := 95.0
	var coords := [-step, 0.0, step]

	# 1. Перекрестки Алматы (включая «вафельную» разметку 1.26 на Абая/Достык и Гоголя/Назарбаева!)
	var inter_abylai_gogol: IntersectionController = null
	for ix in range(3):
		for iz in range(3):
			var inter_name := "Inter_%d_%d" % [ix, iz]
			var mode := IntersectionController.PriorityMode.SIGNALIZED
			var waffle := false
			if ix == 1 and iz == 1:
				mode = IntersectionController.PriorityMode.ROUNDABOUT_ENTRY
			elif ix == 0 and iz == 1:
				mode = IntersectionController.PriorityMode.GIVE_WAY
			elif (ix == 2 and iz == 1) or (ix == 1 and iz == 0):
				waffle = true
			var ic_node := RoadTileGenerator.build_intersection(self, inter_name, Vector3(coords[ix], 0.0, coords[iz]), instructor, mode, waffle)
			if ix == 0 and iz == 0:
				inter_abylai_gogol = ic_node

	# 2. 4 района Алматы (Сталинки + Школа №25, Гостиница Казахстан + ТРЦ, Панельки + АЗС, БЦ/ЖК)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(-step * 0.5, 0.0, -step * 0.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.GOLDEN_SQUARE_STALINKA)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(step * 0.5, 0.0, -step * 0.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.HOTEL_KAZAKHSTAN_DOSTYK)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(-step * 0.5, 0.0, step * 0.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.SOVIET_MICRODISTRICT)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(step * 0.5, 0.0, step * 0.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.MODERN_BUSINESS_ALMATY)
	# v8.3: внешние кварталы — у крайних улиц больше нет пустого поля с одной стороны
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(-step * 1.5, 0.0, -step * 0.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.SOVIET_MICRODISTRICT, 180.0)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(-step * 1.5, 0.0, step * 0.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.MODERN_BUSINESS_ALMATY, 90.0)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(-step * 0.5, 0.0, step * 1.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.PANFILOV_PARK)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(step * 0.5, 0.0, step * 1.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.SOVIET_MICRODISTRICT, 90.0)
	AlmatyArchitectureFactory.build_almaty_block(self, Vector3(-step * 1.5, 0.0, step * 1.5), 76.0, 76.0, AlmatyArchitectureFactory.BlockDistrict.MODERN_BUSINESS_ALMATY, 270.0)
	AlmatyArchitectureFactory.build_distant_skyline(self, Vector3(40.0, 0.0, 20.0))
	# v8.6: улицы-кварталы там, где раньше дорога выходила в пустое поле (север за ул. Гоголя, восток за пр. Достык)
	CityDetailFactory.build_street_row(self, Vector3(-142.5, 0.0, -126.0), 72.0, 40.0, 0.0, 11)
	CityDetailFactory.build_street_row(self, Vector3(-49.0, 0.0, -126.0), 74.0, 40.0, 0.0, 12)
	CityDetailFactory.build_street_row(self, Vector3(49.0, 0.0, -126.0), 74.0, 40.0, 0.0, 13)
	CityDetailFactory.build_street_row(self, Vector3(131.0, 0.0, -126.0), 52.0, 40.0, 0.0, 14)
	CityDetailFactory.build_street_row(self, Vector3(131.0, 0.0, -47.5), 76.0, 52.0, -90.0, 15)
	CityDetailFactory.build_street_row(self, Vector3(131.0, 0.0, 47.5), 76.0, 52.0, -90.0, 16)
	# Ограда по краю карты и тупик в конце проспекта у вокзала — дальше ехать некуда, а не «обрыв»
	CityDetailFactory.perimeter_fence(self, Vector2(-196.0, -252.0), Vector2(294.0, 286.0))
	CityDetailFactory.dead_end_barrier(self, Vector3(0.0, 0.0, -229.5), 28.0, 0.0)

	# 3. Улицы Алматы
	var r_abylai_1 := RoadTileGenerator.build_straight_road(self, "AbylaiKhan_1", "пр. Абылай хана", Vector3(-step, 0, step * 0.5), 0.0, 80.0, false, 60.0, StopLineTrigger.ControlType.STOP_SIGN)
	var r_abylai_2 := RoadTileGenerator.build_straight_road(self, "AbylaiKhan_2", "пр. Абылай хана", Vector3(-step, 0, -step * 0.5), 0.0, 80.0, false, 60.0)

	var r_gogol_1 := RoadTileGenerator.build_straight_road(self, "Gogol_1", "ул. Гоголя (Зона школы)", Vector3(-step * 0.5, 0, -step), -90.0, 80.0, false, 40.0)
	var r_gogol_2 := RoadTileGenerator.build_straight_road(self, "Gogol_2", "ул. Гоголя", Vector3(step * 0.5, 0, -step), -90.0, 80.0, false, 60.0)

	var r_dostyk_1 := RoadTileGenerator.build_straight_road(self, "Dostyk_1", "пр. Достык", Vector3(step, 0, -step * 0.5), 180.0, 80.0, true, 60.0)
	var r_dostyk_2 := RoadTileGenerator.build_straight_road(self, "Dostyk_2", "пр. Достык", Vector3(step, 0, step * 0.5), 180.0, 80.0, true, 60.0)

	var r_satpayev_1 := RoadTileGenerator.build_straight_road(self, "Satpayev_1", "ул. Сатпаева", Vector3(step * 0.5, 0, step), 90.0, 80.0, false, 40.0)
	var r_satpayev_2 := RoadTileGenerator.build_straight_road(self, "Satpayev_2", "ул. Сатпаева", Vector3(-step * 0.5, 0, step), 90.0, 80.0, false, 40.0, StopLineTrigger.ControlType.TRAFFIC_LIGHT, true, true)

	var r_nazarbayev_1 := RoadTileGenerator.build_straight_road(self, "Nazarbayev_1", "пр. Назарбаева", Vector3(0, 0, step * 0.5), 0.0, 80.0, true, 60.0)
	var r_nazarbayev_2 := RoadTileGenerator.build_straight_road(self, "Nazarbayev_2", "пр. Назарбаева", Vector3(0, 0, -step * 0.5), 0.0, 80.0, true, 60.0)

	var r_abay_1 := RoadTileGenerator.build_straight_road(self, "Abay_1", "пр. Абая", Vector3(-step * 0.5, 0, 0), -90.0, 80.0, false, 40.0)
	var r_abay_2 := RoadTileGenerator.build_straight_road(self, "Abay_2", "пр. Абая", Vector3(step * 0.5, 0, 0), -90.0, 80.0, false, 40.0)

	var dostyk_hill := DostykHillBuilder.build_dostyk_hill_route(self, Vector3(step, 0.0, step + 7.5), instructor)

	# Северная магистраль к вокзалу «Алматы-2» с 3D железнодорожным переездом (Раздел 15 ПДД РК)
	var r_rail_avenue := RoadTileGenerator.build_straight_road(
		self,
		"Almaty2_RailwayAvenue",
		"пр. Назарбаева (Ж/Д переезд Алматы-2)",
		Vector3(0.0, 0.0, -step - 60.0),
		0.0,
		105.0,
		false,
		40.0,
		StopLineTrigger.ControlType.TRAFFIC_LIGHT,
		false
	)
	# Отключаем стандартную стоп-линию конца этого сегмента, так как внутри него стоит ж/д переезд со своими стоп-линиями
	if r_rail_avenue["stop_line"]:
		r_rail_avenue["stop_line"].queue_free()
	if r_rail_avenue["signal"]:
		r_rail_avenue["signal"].queue_free()

	var railway_crossing := RailwayCrossing3D.new()
	railway_crossing.name = "Almaty2_RailwayCrossing"
	railway_crossing.position = Vector3(0.0, 0.0, -step - 60.0)
	add_child(railway_crossing)

	# Разворотная площадка за переездом (Алматы-2)
	var rail_turnaround := StaticBody3D.new()
	rail_turnaround.name = "Almaty2_StationSquare"
	rail_turnaround.position = Vector3(0.0, 0.0, -step - 122.0)
	add_child(rail_turnaround)
	var rt_col := CollisionShape3D.new()
	var rt_box := BoxShape3D.new()
	rt_box.size = Vector3(26.0, 0.4, 22.0)
	rt_col.shape = rt_box
	rt_col.position.y = -0.2
	rail_turnaround.add_child(rt_col)
	var rt_mi := MeshInstance3D.new()
	var rt_bm := BoxMesh.new()
	rt_bm.size = Vector3(26.0, 0.06, 22.0)
	var rt_mat := VisualMaterials.asphalt()
	rt_bm.material = rt_mat
	rt_mi.mesh = rt_bm
	rt_mi.position.y = -0.03
	rail_turnaround.add_child(rt_mi)

	# 4. Локальные дорожные помехи: Школьные «лежачие полицейские», Ремонт дороги (1.23) и Черный гололед!
	RoadSignFactory.spawn_sign(self, Vector3(-68.0, 0.0, -step + 8.5), RoadSignFactory.SignType.CHILDREN_1_21, false, -90.0)
	RoadHazardFactory.spawn_speed_bump(self, Vector3(-56.0, 0.0, -step), 15.0, 90.0)
	RoadHazardFactory.spawn_speed_bump(self, Vector3(-34.0, 0.0, -step), 15.0, 90.0)

	# Ремонт дороги в правой полосе на ул. Гоголя (восточный участок)
	RoadHazardFactory.spawn_roadworks_zone(self, Vector3(42.0, 0.0, -step + 5.6), -90.0)

	# Участки черного гололеда (активны зимой или в гололед перед перекрестками и на склоне Достык)
	if GameSettings.is_winter_season():
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(-step + 3.75, 0.0, -24.0), 7.0, 14.0)
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(step - 3.75, 0.0, 32.0), 7.0, 14.0)
		RoadHazardFactory.spawn_black_ice_patch(self, Vector3(38.0, 0.0, step - 3.75), 14.0, 7.0)

	# 5. Связи дорожного графа
	_link_road(r_abylai_1, [r_abylai_2], [r_abay_1], [])
	_link_road(r_abylai_2, [], [r_gogol_1], [])
	_link_road(r_gogol_1, [r_gogol_2], [], [])
	_link_road(r_gogol_2, [], [r_dostyk_1], [])
	_link_road(r_dostyk_1, [r_dostyk_2], [], [])
	_link_road(r_dostyk_2, [dostyk_hill["seg_1"]], [r_satpayev_1], [])
	_link_road(r_satpayev_1, [r_satpayev_2], [r_nazarbayev_1], [])
	_link_road(r_satpayev_2, [], [r_abylai_1], [])

	_link_road(r_nazarbayev_1, [r_nazarbayev_2], [r_abay_2], [])
	_link_road(r_nazarbayev_2, [r_rail_avenue], [r_gogol_2], [])
	_link_road(r_abay_1, [r_abay_2], [], [r_nazarbayev_2])
	_link_road(r_abay_2, [], [r_dostyk_2], [])

	# 6. Светофоры
	var lights := TrafficLightController.new()
	lights.name = "CityTrafficLights"
	lights.ns_stop_lines = [
		r_abylai_2["stop_line"],
		r_dostyk_1["stop_line"], r_dostyk_2["stop_line"],
		r_nazarbayev_1["stop_line"], r_nazarbayev_2["stop_line"],
		dostyk_hill["stop_line"]
	]
	lights.ew_stop_lines = [
		r_gogol_1["stop_line"], r_gogol_2["stop_line"],
		r_satpayev_1["stop_line"], r_satpayev_2["stop_line"],
		r_abay_1["stop_line"], r_abay_2["stop_line"]
	]
	lights.ns_crosswalks = [
		r_abylai_2["crosswalk"],
		r_dostyk_1["crosswalk"], r_dostyk_2["crosswalk"],
		r_nazarbayev_1["crosswalk"], r_nazarbayev_2["crosswalk"]
	]
	lights.ew_crosswalks = [
		r_gogol_1["crosswalk"], r_gogol_2["crosswalk"],
		r_satpayev_1["crosswalk"], r_satpayev_2["crosswalk"],
		r_abay_1["crosswalk"], r_abay_2["crosswalk"]
	]
	lights.ns_signals = [
		r_abylai_2["signal"],
		r_dostyk_1["signal"], r_dostyk_2["signal"],
		r_nazarbayev_1["signal"], r_nazarbayev_2["signal"],
		dostyk_hill["signal"]
	]
	lights.ew_signals = [
		r_gogol_1["signal"], r_gogol_2["signal"],
		r_satpayev_1["signal"], r_satpayev_2["signal"],
		r_abay_1["signal"], r_abay_2["signal"]
	]
	add_child(lights)

	# 6b. 3D-регулировщик полиции РК на перекрестке пр. Абылай хана / ул. Гоголя (Раздел 5, п. 10 ПДД РК)
	if GameSettings.enable_regulator_in_city or GameSettings.current_mode == GameSettings.GameMode.REGULATOR_DRILL:
		var reg := TrafficRegulator3D.new()
		reg.name = "AlmatyTrafficRegulator"
		reg.position = Vector3(-step, 0.0, -step)
		add_child(reg)
		if inter_abylai_gogol:
			inter_abylai_gogol.active_regulator = reg
		var st_ab2: StopLineTrigger = r_abylai_2["stop_line"]
		if st_ab2:
			st_ab2.active_regulator = reg

	# 6c. 3D-порталы фотовидеофиксации «Сергек» на ключевых магистралях Алматы
	_spawn_sergek_gantry("Сергек • пр. Достык (Bus Lane)", Vector3(step, 0.0, -step * 0.5), 180.0, 60.0, true)
	_spawn_sergek_gantry("Сергек • пр. Назарбаева (Bus Lane)", Vector3(0.0, 0.0, step * 0.5), 0.0, 60.0, true)
	_spawn_sergek_gantry("Сергек • ул. Сатпаева (40 км/ч)", Vector3(step * 0.5, 0.0, step), 90.0, 40.0, false)

	# 7. Все 9 видов транспорта на дорогах Алматы (включая Полицию 102, Скорую 103, Автобусы, Такси, Газель, Самосвал, Внедорожник)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_gogol_1["right"], 0.42, TrafficVehicleFactory.VehicleType.DUMP_TRUCK)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_gogol_1["right"], 0.18, TrafficVehicleFactory.VehicleType.TAXI_ALMATY)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_gogol_2["right"], 0.15, TrafficVehicleFactory.VehicleType.SEDAN)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_gogol_2["left"], 0.30, TrafficVehicleFactory.VehicleType.POLICE_102)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_dostyk_1["right"], 0.18, TrafficVehicleFactory.VehicleType.ALMATY_BUS)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_dostyk_1["left"], 0.45, TrafficVehicleFactory.VehicleType.SUV)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_dostyk_2["left"], 0.25, TrafficVehicleFactory.VehicleType.AMBULANCE_103)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_satpayev_1["right"], 0.22, TrafficVehicleFactory.VehicleType.GAZEL_VAN)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_satpayev_1["left"], 0.55, TrafficVehicleFactory.VehicleType.HATCHBACK)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_nazarbayev_1["right"], 0.20, TrafficVehicleFactory.VehicleType.ALMATY_BUS)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_nazarbayev_2["left"], 0.35, TrafficVehicleFactory.VehicleType.DUMP_TRUCK)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_abay_1["left"], 0.28, TrafficVehicleFactory.VehicleType.SEDAN)
	TrafficVehicleFactory.spawn_traffic_vehicle(dostyk_hill["seg_1"]["oncoming"][0], 0.30, TrafficVehicleFactory.VehicleType.SUV)
	TrafficVehicleFactory.spawn_traffic_vehicle(r_rail_avenue["right"], 0.12, TrafficVehicleFactory.VehicleType.GAZEL_VAN)

	# Дополнительный плотный поток в режиме «Час пик (Пробки)»
	if GameSettings.traffic_density == GameSettings.TrafficDensity.RUSH_HOUR:
		TrafficVehicleFactory.spawn_traffic_vehicle(r_abylai_2["right"], 0.35, TrafficVehicleFactory.VehicleType.TAXI_ALMATY)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_abylai_2["left"], 0.60, TrafficVehicleFactory.VehicleType.SEDAN)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_gogol_1["left"], 0.55, TrafficVehicleFactory.VehicleType.HATCHBACK)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_dostyk_1["left"], 0.78, TrafficVehicleFactory.VehicleType.GAZEL_VAN)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_dostyk_2["right"], 0.65, TrafficVehicleFactory.VehicleType.ALMATY_BUS)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_satpayev_2["left"], 0.40, TrafficVehicleFactory.VehicleType.SUV)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_abay_2["right"], 0.45, TrafficVehicleFactory.VehicleType.TAXI_ALMATY)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_abay_2["left"], 0.75, TrafficVehicleFactory.VehicleType.SEDAN)
		TrafficVehicleFactory.spawn_traffic_vehicle(r_nazarbayev_1["left"], 0.52, TrafficVehicleFactory.VehicleType.HATCHBACK)

	# 8. Живой город из базы 42 типажей НПС (дети у школы, слепой с белой тростью, собаки, пожилые, курьеры на СИМ, службы)
	_spawn_diverse_almaty_npcs(step, r_abylai_1, r_abylai_2, r_gogol_1, r_gogol_2, r_dostyk_1, r_dostyk_2, r_satpayev_1, r_abay_1)

func _spawn_diverse_almaty_npcs(step: float, r_ab1, r_ab2, r_go1, r_go2, r_do1, r_do2, r_sa1, r_ay1) -> void:
	# НПС на пешеходных переходах («зебрах») — включая детей у школы и слепого пешехода!
	PedestrianFactory.spawn_by_id(self, Vector3(-step - 8.5, 0.08, 9.5), Vector3(-step + 8.5, 0.08, 9.5), 0, r_ab1["crosswalk"])      # Первоклассник с ранцем
	PedestrianFactory.spawn_by_id(self, Vector3(-step - 8.5, 0.08, -step + 10.0), Vector3(-step + 8.5, 0.08, -step + 10.0), 20, r_ab2["crosswalk"]) # Незрячий с белой тростью (п.14.5!)
	PedestrianFactory.spawn_by_id(self, Vector3(-10.0, 0.08, -step - 8.5), Vector3(-10.0, 0.08, -step + 8.5), 7, r_go1["crosswalk"])   # Взрослый с ребенком у школы
	PedestrianFactory.spawn_by_id(self, Vector3(step - 10.0, 0.08, -step - 8.5), Vector3(step - 10.0, 0.08, -step + 8.5), 36, r_go2["crosswalk"]) # Курьер на электросамокате
	PedestrianFactory.spawn_by_id(self, Vector3(step - 8.5, 0.08, -10.0), Vector3(step + 8.5, 0.08, -10.0), 23, r_do1["crosswalk"])    # Родитель с коляской
	PedestrianFactory.spawn_by_id(self, Vector3(step - 8.5, 0.08, step - 10.0), Vector3(step + 8.5, 0.08, step - 10.0), 16, r_do2["crosswalk"])  # Инвалидная коляска
	PedestrianFactory.spawn_by_id(self, Vector3(10.0, 0.08, step - 8.5), Vector3(10.0, 0.08, step + 8.5), 8, r_sa1["crosswalk"])       # Прохожий с овчаркой
	PedestrianFactory.spawn_by_id(self, Vector3(-10.0, 0.08, -8.5), Vector3(-10.0, 0.08, 8.5), 14, r_ay1["crosswalk"])                 # Дедушка с тростью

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

func _link_road(from_r: Dictionary, straight_list: Array, right_list: Array, left_list: Array) -> void:
	var f_right: LanePath = from_r["right"]
	var f_left: LanePath = from_r["left"]

	var right_targets: Array[LanePath] = []
	for s in straight_list:
		right_targets.append(s["right"])
	for r in right_list:
		right_targets.append(r["right"])
	f_right.next_lanes = right_targets

	var left_targets: Array[LanePath] = []
	for s in straight_list:
		left_targets.append(s["left"])
	for l in left_list:
		left_targets.append(l["left"])
	f_left.next_lanes = left_targets

func _spawn_sergek_gantry(title: String, pos: Vector3, yaw_deg: float, limit_kmh: float, bus_lane_watch: bool) -> void:
	var g := SergekCameraGantry.new()
	g.gantry_title = title
	g.speed_limit_kmh = limit_kmh
	g.monitors_bus_lane = bus_lane_watch
	g.position = pos
	g.rotation_degrees.y = yaw_deg
	add_child(g)
