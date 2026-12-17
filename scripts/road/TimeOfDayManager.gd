class_name TimeOfDayManager
extends RefCounted

static func apply_environment(world_env: WorldEnvironment, sun: DirectionalLight3D) -> void:
	var quality := GameSettings.graphics_quality
	var tod := GameSettings.time_of_day
	var weather := GameSettings.weather_mode

	if sun:
		sun.shadow_enabled = (quality != GameSettings.GraphicsQuality.LOW)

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
			env.ambient_light_energy = 0.85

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
			env.ambient_light_energy = 0.18

		_: # DAY
			if sky_mat:
				sky_mat.sky_top_color = Color(0.28, 0.52, 0.85)
				sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.92)
				sky_mat.ground_horizon_color = Color(0.65, 0.72, 0.75)
			if sun:
				sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
				sun.light_color = Color(1.0, 0.98, 0.94)
				sun.light_energy = 1.15
			env.ambient_light_energy = 1.0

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
