extends Node

const SETTINGS_PATH := "user://settings.cfg"

enum GameMode {
	BEGINNER_TUTORIAL,
	CITY_EXAM,
	AUTODROME_EXAM,
	DOSTYK_HILL_DRILL,
	PARALLEL_PARKING_DRILL,
	REGULATOR_DRILL,
	RAILWAY_DRILL,
	FREE_DRIVE
}

enum WeatherMode {
	CLEAR,
	RAIN,
	WINTER_ICE
}

enum SeasonMode {
	SPRING,
	SUMMER,
	AUTUMN,
	WINTER
}

enum TrafficDensity {
	NORMAL,
	RUSH_HOUR
}

enum TimeOfDay {
	MORNING,
	DAY,
	DUSK,
	NIGHT
}

enum CarModel {
	CHEVROLET_COBALT,
	HYUNDAI_ACCENT,
	TOYOTA_CAMRY,
	MODERN_EV
}

enum MirrorMode {
	AUTO_SMART,
	REAR_CENTER,
	RIGHT_CURB,
	LEFT_SIDE,
	OFF
}

enum GraphicsQuality {
	LOW,
	MEDIUM,
	HIGH
}

var current_mode: GameMode = GameMode.CITY_EXAM
var weather_mode: WeatherMode = WeatherMode.CLEAR
var season_mode: SeasonMode = SeasonMode.SUMMER
var traffic_density: TrafficDensity = TrafficDensity.NORMAL
var time_of_day: TimeOfDay = TimeOfDay.DAY
var selected_car_model: CarModel = CarModel.MODERN_EV
var graphics_quality: GraphicsQuality = GraphicsQuality.MEDIUM

var language: String = "ru" # ru | kk (голос инструктора на казахском, экран на русском) | en
var use_manual_transmission: bool = false
var tts_enabled: bool = false # голос инструктора; по умолчанию выключен — текст всегда на экране
var tts_voice_id: String = "" # выбранный голос Windows/Android (пусто — подобрать лучший)
var sfx_enabled: bool = true
var engine_audio_enabled: bool = true
var auto_cancel_blinkers: bool = true
var abs_enabled: bool = true
var show_diagnostics: bool = false
var mirror_mode: MirrorMode = MirrorMode.AUTO_SMART
var active_route_id: String = ""
var show_touch_controls: bool = false
var touch_drag_enabled: bool = true # вести машину движением пальца по свободному месту экрана
var screen_mode: int = 0 # ScreenLayout.Mode: авто / книжный / альбомный
var theory_quiz_on_violation: bool = true
var show_parking_guides: bool = true
var steer_sensitivity: float = 1.0
var is_rush_hour_bus_lane: bool = true
var enable_regulator_in_city: bool = true
var enable_dynamic_overtaking: bool = true

var cadet_name: String = "Курсант СпецЦОН"
var driving_school_name: String = "Автошкола «Нұр-Жол» (г. Алматы)"

var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var touch_clutch: float = 0.0

func _ready() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		show_touch_controls = true
		graphics_quality = GraphicsQuality.LOW
	language = _default_language()
	load_settings()
	TranslationServer.add_translation(EnglishStrings.build())
	apply_locale()

# Первый запуск: русский там, где его обычно понимают, иначе английский. Дальше — выбор из меню.
func _default_language() -> String:
	return "ru" if OS.get_locale_language() in ["ru", "kk", "ky", "uz", "be", "tg", "tk"] else "en"

# Тексты в коде и сценах — русские, они же ключи перевода (scripts/i18n/EnglishStrings.gd)
func apply_locale() -> void:
	TranslationServer.set_locale("en" if language == "en" else "ru")

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "cadet_name", cadet_name)
	cfg.set_value("profile", "driving_school_name", driving_school_name)
	cfg.set_value("gameplay", "current_mode", int(current_mode))
	cfg.set_value("gameplay", "selected_car_model", int(selected_car_model))
	cfg.set_value("gameplay", "ev_model_migrated", true)
	cfg.set_value("gameplay", "season_mode", int(season_mode))
	cfg.set_value("gameplay", "weather_mode", int(weather_mode))
	cfg.set_value("gameplay", "time_of_day", int(time_of_day))
	cfg.set_value("gameplay", "traffic_density", int(traffic_density))
	cfg.set_value("gameplay", "active_route_id", active_route_id)
	cfg.set_value("gameplay", "language", language)
	cfg.set_value("gameplay", "use_manual_transmission", use_manual_transmission)
	cfg.set_value("controls", "steer_sensitivity", steer_sensitivity)
	cfg.set_value("controls", "mirror_mode", int(mirror_mode))
	cfg.set_value("controls", "auto_cancel_blinkers", auto_cancel_blinkers)
	cfg.set_value("controls", "abs_enabled", abs_enabled)
	cfg.set_value("controls", "show_touch_controls", show_touch_controls)
	cfg.set_value("controls", "touch_drag_enabled", touch_drag_enabled)
	cfg.set_value("controls", "screen_mode", screen_mode)
	cfg.set_value("controls", "theory_quiz_on_violation", theory_quiz_on_violation)
	cfg.set_value("controls", "show_parking_guides", show_parking_guides)
	cfg.set_value("audio", "engine_audio_enabled", engine_audio_enabled)
	cfg.set_value("audio", "tts_enabled", tts_enabled)
	cfg.set_value("audio", "tts_voice_id", tts_voice_id)
	cfg.set_value("graphics", "graphics_quality", int(graphics_quality))
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	cadet_name = str(cfg.get_value("profile", "cadet_name", cadet_name))
	driving_school_name = str(cfg.get_value("profile", "driving_school_name", driving_school_name))
	current_mode = clampi(int(cfg.get_value("gameplay", "current_mode", int(current_mode))), 0, GameMode.size() - 1) as GameMode
	selected_car_model = clampi(int(cfg.get_value("gameplay", "selected_car_model", int(selected_car_model))), 0, CarModel.size() - 1) as CarModel
	# v8.2: один раз переключаем всех на новую реалистичную модель (старые остаются в меню)
	if not bool(cfg.get_value("gameplay", "ev_model_migrated", false)):
		selected_car_model = CarModel.MODERN_EV
	season_mode = clampi(int(cfg.get_value("gameplay", "season_mode", int(season_mode))), 0, SeasonMode.size() - 1) as SeasonMode
	weather_mode = clampi(int(cfg.get_value("gameplay", "weather_mode", int(weather_mode))), 0, WeatherMode.size() - 1) as WeatherMode
	time_of_day = clampi(int(cfg.get_value("gameplay", "time_of_day", int(time_of_day))), 0, TimeOfDay.size() - 1) as TimeOfDay
	traffic_density = clampi(int(cfg.get_value("gameplay", "traffic_density", int(traffic_density))), 0, TrafficDensity.size() - 1) as TrafficDensity
	active_route_id = str(cfg.get_value("gameplay", "active_route_id", active_route_id))
	language = str(cfg.get_value("gameplay", "language", language))
	use_manual_transmission = bool(cfg.get_value("gameplay", "use_manual_transmission", use_manual_transmission))
	steer_sensitivity = clampf(float(cfg.get_value("controls", "steer_sensitivity", steer_sensitivity)), 0.5, 1.8)
	mirror_mode = clampi(int(cfg.get_value("controls", "mirror_mode", int(mirror_mode))), 0, MirrorMode.size() - 1) as MirrorMode
	auto_cancel_blinkers = bool(cfg.get_value("controls", "auto_cancel_blinkers", auto_cancel_blinkers))
	abs_enabled = bool(cfg.get_value("controls", "abs_enabled", abs_enabled))
	show_touch_controls = bool(cfg.get_value("controls", "show_touch_controls", show_touch_controls))
	touch_drag_enabled = bool(cfg.get_value("controls", "touch_drag_enabled", touch_drag_enabled))
	screen_mode = clampi(int(cfg.get_value("controls", "screen_mode", screen_mode)), 0, 2)
	theory_quiz_on_violation = bool(cfg.get_value("controls", "theory_quiz_on_violation", theory_quiz_on_violation))
	show_parking_guides = bool(cfg.get_value("controls", "show_parking_guides", show_parking_guides))
	engine_audio_enabled = bool(cfg.get_value("audio", "engine_audio_enabled", engine_audio_enabled))
	tts_enabled = bool(cfg.get_value("audio", "tts_enabled", tts_enabled))
	tts_voice_id = str(cfg.get_value("audio", "tts_voice_id", tts_voice_id))
	graphics_quality = clampi(int(cfg.get_value("graphics", "graphics_quality", int(graphics_quality))), 0, GraphicsQuality.size() - 1) as GraphicsQuality

func is_dark_time() -> bool:
	return time_of_day == TimeOfDay.DUSK or time_of_day == TimeOfDay.NIGHT

func is_winter_season() -> bool:
	return season_mode == SeasonMode.WINTER or weather_mode == WeatherMode.WINTER_ICE

func get_road_friction_slip() -> float:
	if weather_mode == WeatherMode.WINTER_ICE:
		return 1.25
	elif weather_mode == WeatherMode.RAIN:
		return 2.1
	elif season_mode == SeasonMode.WINTER:
		return 2.35
	return 3.2

func get_time_display_name() -> String:
	match time_of_day:
		TimeOfDay.MORNING: return tr("Утро")
		TimeOfDay.DUSK: return tr("Сумерки")
		TimeOfDay.NIGHT: return tr("Ночь")
		_: return tr("День")

func get_season_display_name() -> String:
	match season_mode:
		SeasonMode.SPRING: return tr("Весна")
		SeasonMode.AUTUMN: return tr("Осень")
		SeasonMode.WINTER: return tr("Зима")
		_: return tr("Лето")

func get_car_display_name() -> String:
	match selected_car_model:
		CarModel.HYUNDAI_ACCENT:
			return tr("Hyundai Accent (Автошкола)")
		CarModel.TOYOTA_CAMRY:
			return tr("Toyota Camry 70 (Город)")
		CarModel.MODERN_EV:
			return tr("Электромобиль (реалистичная модель)")
		_:
			return tr("Chevrolet Cobalt (СпецЦОН РК)")

func get_mirror_mode_name(m: MirrorMode) -> String:
	match m:
		MirrorMode.AUTO_SMART: return tr("АВТО (Умное)")
		MirrorMode.REAR_CENTER: return tr("Заднее (Салон)")
		MirrorMode.RIGHT_CURB: return tr("Правый бордюр")
		MirrorMode.LEFT_SIDE: return tr("Левое боковое")
		_: return tr("Выкл")

func speak_instruction(text_ru: String, text_kk: String, clip_id: String = "") -> void:
	if AudioVoiceManager:
		AudioVoiceManager.play_instructor_phrase(clip_id, text_ru, text_kk)
