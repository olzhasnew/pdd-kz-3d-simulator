extends Node

var _voice_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _sfx_playback: AudioStreamGeneratorPlayback
var _sample_rate: float = 22050.0

func _ready() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	add_child(_voice_player)

	_sfx_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _sample_rate
	gen.buffer_length = 0.25
	_sfx_player.stream = gen
	_sfx_player.volume_db = -8.0
	add_child(_sfx_player)
	_sfx_player.play()
	_sfx_playback = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

func play_instructor_phrase(clip_id: String, text_ru: String, text_kk: String) -> void:
	if not GameSettings.tts_enabled:
		return

	if clip_id != "":
		var lang := GameSettings.language
		for ext in ["ogg", "wav", "mp3"]:
			var path := "res://assets/audio/%s/%s.%s" % [lang, clip_id, ext]
			if ResourceLoader.exists(path):
				var stream := load(path) as AudioStream
				if stream:
					DisplayServer.tts_stop()
					_voice_player.stop()
					_voice_player.stream = stream
					_voice_player.play()
					return

	var target_text := text_kk if GameSettings.language == "kk" else tr(text_ru)
	_speak(target_text)

# v8.1: подбираем самый естественный голос системы вместо первого попавшегося,
# говорим чуть медленнее и тише, без завышенного тона
func _speak(text: String) -> void:
	var voice_id := pick_voice_id()
	if voice_id == "":
		return
	DisplayServer.tts_stop()
	DisplayServer.tts_speak(text, voice_id, 70, 1.0, 0.95)

func get_voice_list() -> Array[Dictionary]:
	var lang_code := GameSettings.language
	var result: Array[Dictionary] = []
	for v in DisplayServer.tts_get_voices():
		var lang := str(v.get("language", "")).to_lower()
		if lang.begins_with(lang_code) or (lang_code == "kk" and lang.begins_with("ru")):
			result.append(v)
	result.sort_custom(func(a, b): return _voice_score(a) > _voice_score(b))
	return result

func _voice_score(v: Dictionary) -> int:
	var vname := str(v.get("name", "")).to_lower()
	var score := 0
	for good in ["natural", "neural", "online", "premium", "enhanced", "wavenet"]:
		if good in vname:
			score += 10
	if str(v.get("language", "")).to_lower().begins_with("kk") and GameSettings.language == "kk":
		score += 5
	return score

func pick_voice_id() -> String:
	var voices := get_voice_list()
	if voices.is_empty():
		return ""
	if GameSettings.tts_voice_id != "":
		for v in voices:
			if str(v.get("id", "")) == GameSettings.tts_voice_id:
				return GameSettings.tts_voice_id
	return str(voices[0].get("id", ""))

func preview_voice() -> void:
	_speak("Сәлеметсіз бе! Мен сіздің нұсқаушыңызбын." if GameSettings.language == "kk" else tr("Здравствуйте! Я ваш инструктор. Пристегните ремень и включите ближний свет."))

func play_blinker_click(high_tone: bool) -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var freq := 920.0 if high_tone else 680.0
	_push_tone(freq, 0.022, 0.22)

func play_sergek_alert() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	_push_tone(1320.0, 0.14, 0.35)

func play_siren_pulse(high_tone: bool) -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var freq := 840.0 if high_tone else 620.0
	_push_tone(freq, 0.18, 0.16)

func _push_tone(freq: float, duration_sec: float, amplitude: float) -> void:
	var frames := int(_sample_rate * duration_sec)
	if _sfx_playback.get_frames_available() < frames:
		return
	for i in range(frames):
		var env := 1.0 - (float(i) / float(frames))
		var sample := sin(TAU * freq * (float(i) / _sample_rate)) * amplitude * env
		_sfx_playback.push_frame(Vector2(sample, sample))

func play_gear_shift_click() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	_push_tone(240.0, 0.045, 0.28)

func play_regulator_whistle() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var frames := int(_sample_rate * 0.22)
	if _sfx_playback.get_frames_available() < frames:
		return
	for i in range(frames):
		var t := float(i) / _sample_rate
		var env := sin(PI * (float(i) / float(frames)))
		# Трель полицейского свистка (2750 Гц + модуляция шарика 38 Гц)
		var trill := 0.65 + 0.35 * sin(TAU * 38.0 * t)
		var sample := sin(TAU * 2750.0 * t) * 0.24 * env * trill
		_sfx_playback.push_frame(Vector2(sample, sample))

func play_railway_bell() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var frames := int(_sample_rate * 0.16)
	if _sfx_playback.get_frames_available() < frames:
		return
	for i in range(frames):
		var t := float(i) / _sample_rate
		var env := exp(-t * 16.0)
		# Металлический звонок переезда (основной тон 1180 Гц + обертон 2410 Гц)
		var sample := (sin(TAU * 1180.0 * t) * 0.65 + sin(TAU * 2410.0 * t) * 0.35) * 0.24 * env
		_sfx_playback.push_frame(Vector2(sample, sample))

func play_train_horn() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var frames := int(_sample_rate * 0.24)
	if _sfx_playback.get_frames_available() < frames:
		return
	for i in range(frames):
		var t := float(i) / _sample_rate
		var env := sin(PI * (float(i) / float(frames)))
		# Двухтоновый гудок локомотива КТЖ (220 Гц + 277 Гц)
		var sample := (sin(TAU * 220.0 * t) * 0.55 + sin(TAU * 277.0 * t) * 0.45) * 0.28 * env
		_sfx_playback.push_frame(Vector2(sample, sample))

func play_car_horn() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var frames := int(_sample_rate * 0.22)
	if _sfx_playback.get_frames_available() < frames:
		return
	for i in range(frames):
		var t := float(i) / _sample_rate
		var env := sin(PI * (float(i) / float(frames)))
		# Двухтоновый автомобильный сигнал (400 Гц + 505 Гц)
		var sample := (sin(TAU * 400.0 * t) * 0.55 + sin(TAU * 505.0 * t) * 0.45) * 0.30 * env
		_sfx_playback.push_frame(Vector2(sample, sample))

func play_seatbelt_chime() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	_push_tone(1760.0, 0.08, 0.14)

func play_tire_screech() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	var frames := int(_sample_rate * 0.14)
	if _sfx_playback.get_frames_available() < frames:
		return
	for i in range(frames):
		var t := float(i) / _sample_rate
		var env := sin(PI * (float(i) / float(frames)))
		var screech := sin(TAU * (1520.0 + sin(TAU * 24.0 * t) * 140.0) * t) * 0.18 * env
		_sfx_playback.push_frame(Vector2(screech, screech))

func play_sergek_camera_flash() -> void:
	if not GameSettings.sfx_enabled or not _sfx_playback:
		return
	_push_tone(2100.0, 0.06, 0.30)
