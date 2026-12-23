class_name TimeOfDayManager
extends RefCounted

static func apply_environment(world_env: WorldEnvironment, sun: DirectionalLight3D) -> void:
	var quality := GameSettings.graphics_quality
	var tod := GameSettings.time_of_day
	var weather := GameSettings.weather_mode


	if not world_env or not world_env.environment:
		return

	var env := world_env.environment
	var sky_mat: ProceduralSkyMaterial = null
	if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		sky_mat = env.sky.sky_material as ProceduralSkyMaterial

	# Настройки неба, солнца и фонового освещения по времени суток
	match tod:
		GameSettings.TimeOfDay.MORNING:
			if sky_mat:
				sky_mat.sky_top_color = Color(0.32, 0.56, 0.86)
				sky_mat.sky_horizon_color = Color(0.95, 0.78, 0.62)
				sky_mat.ground_horizon_color = Color(0.75, 0.68, 0.60)
			if sun:
				sun.rotation_degrees = Vector3(-22.0, 55.0, 0.0)
				sun.light_color = Color(1.0, 0.90, 0.76)
				sun.light_energy = 0.95
			env.ambient_light_energy = 0.66

		GameSettings.TimeOfDay.DUSK:
			if sky_mat:
				sky_mat.sky_top_color = Color(0.11, 0.14, 0.28)
				sky_mat.sky_horizon_color = Color(0.84, 0.42, 0.24)
				sky_mat.ground_horizon_color = Color(0.24, 0.18, 0.20)
			if sun:
				sun.rotation_degrees = Vector3(-8.0, -65.0, 0.0)
				sun.light_color = Color(1.0, 0.58, 0.34)
				sun.light_energy = 0.42
			env.ambient_light_energy = 0.36

		GameSettings.TimeOfDay.NIGHT:
			if sky_mat:
				sky_mat.sky_top_color = Color(0.02, 0.03, 0.07)
				sky_mat.sky_horizon_color = Color(0.06, 0.08, 0.14)
				sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.04)
				sky_mat.ground_horizon_color = Color(0.05, 0.06, 0.10)
			if sun:
				# Слабый лунный свет, чтобы были видны контуры гор Заилийского Алатау
				sun.rotation_degrees = Vector3(-35.0, 20.0, 0.0)
				sun.light_color = Color(0.55, 0.68, 0.92)
				sun.light_energy = 0.14
			env.ambient_light_energy = 0.45

		_: # DAY
			if sky_mat:
				sky_mat.sky_top_color = Color(0.28, 0.52, 0.85)
				sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.92)
				sky_mat.ground_horizon_color = Color(0.65, 0.72, 0.75)
			if sun:
				sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
				sun.light_color = Color(1.0, 0.98, 0.94)
				sun.light_energy = 1.15
			env.ambient_light_energy = 0.72

	# Свечение фонарей, светофоров и фар (Bloom/Glow) на средних и высоких настройках
	env.glow_enabled = (quality != GameSettings.GraphicsQuality.LOW)
	env.glow_intensity = 0.85 if GameSettings.is_dark_time() else 0.35
	env.glow_bloom = 0.18 if GameSettings.is_dark_time() else 0.05

	# Погодная дымка / туман
	if weather != GameSettings.WeatherMode.CLEAR:
		env.fog_enabled = true
		var base_fog := Color(0.55, 0.60, 0.66) if weather == GameSettings.WeatherMode.RAIN else Color(0.82, 0.86, 0.92)
		if GameSettings.is_dark_time():
			base_fog = base_fog * 0.22
		env.fog_light_color = base_fog
		env.fog_density = 0.006 if weather == GameSettings.WeatherMode.RAIN else 0.008
		if sun and not GameSettings.is_dark_time():
			sun.light_energy *= 0.55
	else:
		env.fog_enabled = (tod == GameSettings.TimeOfDay.NIGHT)
		if env.fog_enabled:
			env.fog_light_color = Color(0.05, 0.07, 0.12)
			env.fog_density = 0.0028

	_apply_visual_quality(env, sun, quality)

# v8.1: «киношная» картинка — мягкие тени, объём (SSAO), реалистичная тональная кривая, лёгкая дымка вдали
static func _apply_visual_quality(env: Environment, sun: DirectionalLight3D, quality: int) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0 if not GameSettings.is_dark_time() else 1.15
	env.tonemap_white = 6.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# v8.10: днём тень не синяя — к свету неба подмешан нейтральный свет, отражённый от земли и стен
	# Ночью — слабый отсвет города, чтобы дорога не проваливалась в черноту
	env.ambient_light_color = Color(0.34, 0.38, 0.50) if GameSettings.is_dark_time() else Color(0.86, 0.84, 0.80)
	env.ambient_light_sky_contribution = 0.5 if GameSettings.is_dark_time() else 0.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.adjustment_contrast = 1.08

	if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		var sm := env.sky.sky_material as ProceduralSkyMaterial
		sm.sun_angle_max = 25.0
		sm.sun_curve = 0.12
		sm.sky_curve = 0.12
		sm.ground_curve = 0.04
		sm.energy_multiplier = 1.0

	var hq := quality == GameSettings.GraphicsQuality.HIGH
	var mq := quality != GameSettings.GraphicsQuality.LOW
	env.ssao_enabled = mq
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssil_enabled = hq
	env.ssr_enabled = hq and GameSettings.weather_mode == GameSettings.WeatherMode.RAIN # мокрый асфальт отражает огни

	# Воздушная перспектива днём: дальние горы и дома чуть «тонут» в дымке
	if not env.fog_enabled and not GameSettings.is_dark_time():
		env.fog_enabled = true
		env.fog_light_color = Color(0.74, 0.79, 0.85)
		env.fog_density = 0.0009
		env.fog_aerial_perspective = 0.3
		env.fog_sky_affect = 0.15

	if sun:
		# v8.7: тени есть и на «Низкой» (телефоны): одна карта теней на 45 м вокруг машины — дёшево, но картинка объёмная
		sun.shadow_enabled = true
		sun.shadow_blur = 1.5 if mq else 1.0
		if hq:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		elif mq:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		else:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 140.0 if hq else (80.0 if mq else 45.0)
		sun.light_angular_distance = 0.6
