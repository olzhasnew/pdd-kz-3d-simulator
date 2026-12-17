class_name EngineAudioSynthesizer
extends AudioStreamPlayer

@export var car: PlayerCarController

var _playback: AudioStreamGeneratorPlayback = null
var _sample_rate: float = 22050.0
var _phase_main: float = 0.0
var _phase_harm2: float = 0.0
var _phase_harm3: float = 0.0
var _smooth_rpm: float = 820.0
var _smooth_load: float = 0.0
var _app_paused: bool = false
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _sample_rate
	gen.buffer_length = 0.12
	stream = gen
	bus = "Master"
	volume_db = -14.0
	play()
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_app_paused = true
		stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_app_paused = false
		stream_paused = false

func _process(delta: float) -> void:
	if _app_paused or not _playback or not car:
		return

	if not GameSettings.engine_audio_enabled or not car.engine_running or PddManager.is_paused_for_quiz or PddManager.is_in_replay:
		_fill_silence()
		return

	var target_rpm := clampf(car.current_rpm, 700.0, 6800.0)
	var target_load := clampf(car.current_throttle_load, 0.0, 1.0)
	_smooth_rpm = lerpf(_smooth_rpm, target_rpm, clampf(delta * 10.0, 0.0, 1.0))
	_smooth_load = lerpf(_smooth_load, target_load, clampf(delta * 8.0, 0.0, 1.0))

	var base_freq := (_smooth_rpm / 60.0) * 2.0
	if GameSettings.selected_car_model == GameSettings.CarModel.TOYOTA_CAMRY:
		base_freq *= 0.86

	var frames_available := _playback.get_frames_available()
	if frames_available <= 0:
		return

	var amp := 0.12 + _smooth_load * 0.14 + clampf((_smooth_rpm - 800.0) / 5500.0, 0.0, 0.14)
	var step_1 := base_freq / _sample_rate
	var step_2 := (base_freq * 2.0) / _sample_rate
	var step_3 := (base_freq * 3.0) / _sample_rate

	for _i in range(frames_available):
		_phase_main = fmod(_phase_main + step_1, 1.0)
		_phase_harm2 = fmod(_phase_harm2 + step_2, 1.0)
		_phase_harm3 = fmod(_phase_harm3 + step_3, 1.0)

		var s1 := sin(_phase_main * TAU)
		var s2 := sin(_phase_harm2 * TAU) * (0.45 + _smooth_load * 0.25)
		var s3 := sin(_phase_harm3 * TAU) * (0.18 + _smooth_load * 0.20)
		var intake_noise := _rng.randf_range(-0.08, 0.08) * (0.3 + _smooth_load * 0.7)
		var sample := clampf((s1 * 0.55 + s2 * 0.30 + s3 * 0.15 + intake_noise) * amp, -0.85, 0.85)
		_playback.push_frame(Vector2(sample, sample))

func _fill_silence() -> void:
	var frames := _playback.get_frames_available()
	for _i in range(frames):
		_playback.push_frame(Vector2.ZERO)
