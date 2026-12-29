class_name SfxManager
extends Node

## Loads the CC0 FSD50K + synthesized SFX & stereo ambience library exported
## from the sound-effects skill (res://assets/audio/), picking non-repeating
## variants per call and crossfading jungle/cavern ambience smoothly.
## Falls back cleanly to lightweight procedural WAV clips if any sound is missing.

static var instance: SfxManager

const SAMPLE_RATE := 22050
const AUDIO_DIR := "res://assets/audio"

var _streams: Dictionary = {} # sound_id -> Array[AudioStream]
var _last_variant: Dictionary = {} # sound_id -> int
var _loaded_wav_count: int = 0

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _active_amb: AudioStreamPlayer
var _current_biome: String = ""
var _amb_tween: Tween

var _music_streams: Dictionary = {} # track_id -> AudioStream
var _bgm_a: AudioStreamPlayer
var _bgm_b: AudioStreamPlayer
var _active_bgm: AudioStreamPlayer
var _current_music: String = ""
var _bgm_tween: Tween
var _bgm_duck_tween: Tween
var _bgm_base_db: float = -13.0


func _ready() -> void:
	instance = self
	for i in range(16):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -4.0
		add_child(p)
		_players.append(p)

	_amb_a = AudioStreamPlayer.new()
	_amb_a.bus = "Master"
	_amb_a.volume_db = -60.0
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.bus = "Master"
	_amb_b.volume_db = -60.0
	add_child(_amb_b)
	_active_amb = _amb_a

	_bgm_a = AudioStreamPlayer.new()
	_bgm_a.bus = "Master"
	_bgm_a.volume_db = -60.0
	add_child(_bgm_a)

	_bgm_b = AudioStreamPlayer.new()
	_bgm_b.bus = "Master"
	_bgm_b.volume_db = -60.0
	add_child(_bgm_b)
	_active_bgm = _bgm_a

	_load_exported_audio()
	_load_music()
	_build_fallback_clips()


func _load_exported_audio() -> void:
	var dir := DirAccess.open(AUDIO_DIR)
	if dir == null:
		return
	var manifest_path := AUDIO_DIR + "/manifest.json"
	if FileAccess.file_exists(manifest_path):
		var text := FileAccess.get_file_as_string(manifest_path)
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary and (parsed as Dictionary).has("sounds"):
			var sounds_arr: Variant = (parsed as Dictionary)["sounds"]
			if sounds_arr is Array:
				for entry in sounds_arr:
					if not (entry is Dictionary):
						continue
					var ed := entry as Dictionary
					var sid := str(ed.get("id", ""))
					if sid.is_empty():
						continue
					var files: Variant = ed.get("files", [])
					if files is Array:
						for f in files:
							var fpath := ""
							if f is String:
								fpath = f if str(f).begins_with("res://") else (AUDIO_DIR + "/" + str(f))
							elif f is Dictionary:
								var fd := f as Dictionary
								var fmt := str(fd.get("format", ""))
								var want_fmt := "ogg" if sid.begins_with("amb_") else "wav"
								if not fmt.is_empty() and fmt != want_fmt:
									continue
								var chosen := str(fd.get("path", ""))
								if not chosen.is_empty():
									fpath = chosen if chosen.begins_with("res://") else (AUDIO_DIR + "/" + chosen)
							if not fpath.is_empty() and ResourceLoader.exists(fpath):
								var stream := load(fpath) as AudioStream
								if stream != null:
									if sid.begins_with("amb_"):
										_configure_loop(stream)
									_register_stream(sid, stream)

	# Also scan directory directly if manifest was empty
	if _loaded_wav_count == 0:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir() and not fname.ends_with(".import"):
				var base := fname.get_basename()
				var sid := base
				var parts := base.rsplit("_", true, 1)
				if parts.size() == 2 and parts[1].is_valid_int():
					sid = parts[0]
				var want_ext := ".ogg" if sid.begins_with("amb_") else ".wav"
				if fname.ends_with(want_ext):
					var fpath := AUDIO_DIR + "/" + fname
					var stream := load(fpath) as AudioStream
					if stream != null:
						if sid.begins_with("amb_"):
							_configure_loop(stream)
						_register_stream(sid, stream)
			fname = dir.get_next()
		dir.list_dir_end()


func _register_stream(sid: String, stream: AudioStream) -> void:
	if not _streams.has(sid):
		_streams[sid] = []
	var arr: Array = _streams[sid]
	arr.append(stream)
	_loaded_wav_count += 1


func _configure_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		var sample_count: int = int(wav.data.size() / 4) if wav.stereo else int(wav.data.size() / 2)
		if wav.format == AudioStreamWAV.FORMAT_16_BITS and sample_count > 0:
			wav.loop_begin = 0
			wav.loop_end = sample_count
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


static func play_sound(sound_name: String, pitch_jitter: float = 0.05, vol_db: float = -4.0, pitch_base: float = 1.0) -> void:
	if instance == null:
		return
	instance.play(sound_name, pitch_jitter, vol_db, pitch_base)


static func set_ambience(biome: String) -> void:
	if instance == null:
		return
	instance.crossfade_ambience(biome)


static func set_music(track_id: String) -> void:
	if instance == null:
		return
	instance.crossfade_music(track_id)


static func duck_music(duck_db: float = -12.0, hold_sec: float = 1.6) -> void:
	if instance == null:
		return
	instance.apply_music_duck(duck_db, hold_sec)


func _load_music() -> void:
	var tracks := {
		"jungle": "res://assets/audio/music/bgm_jungle.ogg",
		"canopy_rush": "res://assets/audio/music/bgm_canopy_rush.ogg",
		"caverns": "res://assets/audio/music/bgm_caverns.ogg",
		"rapids": "res://assets/audio/music/bgm_rapids.ogg",
		"catacombs": "res://assets/audio/music/bgm_catacombs.ogg",
	}
	for tid in tracks:
		var mpath: String = str(tracks[tid])
		if ResourceLoader.exists(mpath):
			var stream := load(mpath) as AudioStream
			if stream != null:
				_configure_loop(stream)
				_music_streams[tid] = stream


func crossfade_music(track_id: String) -> void:
	if track_id == _current_music:
		return
	_current_music = track_id

	var next_player := _bgm_b if _active_bgm == _bgm_a else _bgm_a
	var old_player := _active_bgm

	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if _bgm_duck_tween != null and _bgm_duck_tween.is_valid():
		_bgm_duck_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.set_parallel(true)

	if not track_id.is_empty() and _music_streams.has(track_id):
		var st := _music_streams[track_id] as AudioStream
		_configure_loop(st)
		next_player.stream = st
		next_player.volume_db = -42.0
		next_player.play()
		_bgm_tween.tween_property(next_player, "volume_db", _bgm_base_db, 1.1)
		_active_bgm = next_player
	if old_player.playing:
		_bgm_tween.tween_property(old_player, "volume_db", -48.0, 0.9)
		_bgm_tween.chain().tween_callback(old_player.stop)


func apply_music_duck(duck_db: float = -12.0, hold_sec: float = 1.6) -> void:
	if _active_bgm == null or not _active_bgm.playing:
		return
	if _bgm_duck_tween != null and _bgm_duck_tween.is_valid():
		_bgm_duck_tween.kill()
	var target_db := _bgm_base_db + duck_db
	_bgm_duck_tween = create_tween()
	_bgm_duck_tween.tween_property(_active_bgm, "volume_db", target_db, 0.14)
	_bgm_duck_tween.tween_interval(hold_sec)
	_bgm_duck_tween.tween_property(_active_bgm, "volume_db", _bgm_base_db, 0.75)


func crossfade_ambience(biome: String) -> void:
	if biome == _current_biome:
		return
	_current_biome = biome
	var sid := ""
	if biome == "jungle":
		sid = "amb_jungle"
	elif biome == "cavern":
		sid = "amb_cavern"
	elif biome == "rapids":
		sid = "amb_rapids"

	var next_player := _amb_b if _active_amb == _amb_a else _amb_a
	var old_player := _active_amb

	if _amb_tween != null and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.set_parallel(true)

	if not sid.is_empty() and _streams.has(sid) and not (_streams[sid] as Array).is_empty():
		var st := (_streams[sid] as Array)[0] as AudioStream
		_configure_loop(st)
		next_player.stream = st
		next_player.volume_db = -42.0
		next_player.play()
		_amb_tween.tween_property(next_player, "volume_db", -10.5, 0.75)
		_active_amb = next_player
	if old_player.playing:
		_amb_tween.tween_property(old_player, "volume_db", -48.0, 0.70)
		_amb_tween.chain().tween_callback(old_player.stop)


func play(sound_name: String, pitch_jitter: float = 0.05, vol_db: float = -4.0, pitch_base: float = 1.0) -> void:
	if not _streams.has(sound_name):
		return
	var arr: Array = _streams[sound_name]
	if arr.is_empty():
		return
	var idx := 0
	if arr.size() > 1:
		var last: int = int(_last_variant.get(sound_name, -1))
		idx = randi() % arr.size()
		if idx == last:
			idx = (idx + 1) % arr.size()
		_last_variant[sound_name] = idx

	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = arr[idx]
	p.volume_db = vol_db
	p.pitch_scale = pitch_base + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func _add_fallback(sid: String, wav: AudioStreamWAV) -> void:
	if not _streams.has(sid) or (_streams[sid] as Array).is_empty():
		_streams[sid] = [wav]


func _build_fallback_clips() -> void:
	_add_fallback("jump", _make_sweep(0.14, 190.0, 480.0, 0.25, 0.06))
	_add_fallback("step", _make_noise_tap(0.045, 0.14, 0.18))
	_add_fallback("slash", _make_noise_sweep(0.14, 0.45, 1100.0, 320.0))
	_add_fallback("slash_hit", _make_noise_tap(0.08, 0.45, 0.20))
	_add_fallback("vine_cut", _make_noise_sweep(0.18, 0.50, 900.0, 220.0))
	_add_fallback("vine_grab", _make_noise_tap(0.09, 0.30, 0.25))
	_add_fallback("vine_swing", _make_noise_sweep(0.24, 0.28, 320.0, 720.0))
	_add_fallback("bow_shoot", _make_twang(0.16, 260.0, 140.0, 0.42))
	_add_fallback("bolt_stick", _make_noise_tap(0.075, 0.45, 0.12))
	_add_fallback("bolt_pickup", _make_sweep(0.11, 460.0, 820.0, 0.28, 0.0))
	_add_fallback("dry_fire", _make_noise_tap(0.055, 0.35, 0.05))
	_add_fallback("flashlight_click", _make_click(0.04, 1250.0))
	_add_fallback("coin", _make_two_tone(0.18, 880.0, 1320.0, 0.26))
	_add_fallback("heart", _make_two_tone(0.24, 523.0, 784.0, 0.30))
	_add_fallback("hurt", _make_sweep(0.22, 240.0, 90.0, 0.40, 0.35))
	_add_fallback("player_scream", _make_sweep(0.42, 480.0, 170.0, 0.38, 0.30))
	_add_fallback("door", _make_noise_tap(0.22, 0.30, 0.65))
	_add_fallback("switch_hit", _make_two_tone(0.28, 392.0, 587.0, 0.38))
	_add_fallback("dart_fire", _make_noise_sweep(0.10, 0.36, 700.0, 1800.0))
	_add_fallback("idol_fanfare", _make_fanfare())
	_add_fallback("ko_jingle", _make_ko_jingle())
	_add_fallback("paper_fold", _make_noise_sweep(0.16, 0.28, 720.0, 260.0))
	_add_fallback("cardboard_pop", _make_sweep(0.09, 145.0, 310.0, 0.24, 0.35))
	_add_fallback("bolt_hit_enemy", _make_sweep(0.12, 190.0, 62.0, 0.42, 0.45))
	_add_fallback("enemy_hurt", _make_sweep(0.16, 420.0, 210.0, 0.34, 0.25))
	_add_fallback("enemy_scream", _make_sweep(0.36, 620.0, 145.0, 0.36, 0.32))
	_add_fallback("spider_hiss", _make_noise_sweep(0.22, 0.34, 2400.0, 3600.0))
	_add_fallback("guardian_cry", _make_sweep(0.34, 180.0, 115.0, 0.38, 0.30))
	_add_fallback("bat_screech", _make_sweep(0.20, 2400.0, 1600.0, 0.28, 0.15))
	_add_fallback("beetle_clack", _make_click(0.06, 980.0))
	_add_fallback("chomper_snap", _make_noise_tap(0.12, 0.44, 0.22))
	_add_fallback("hornet_buzz", _make_sweep(0.45, 210.0, 240.0, 0.22, 0.35))
	_add_fallback("hornet_sting", _make_noise_sweep(0.14, 0.38, 1200.0, 3400.0))
	_add_fallback("hornet_die", _make_sweep(0.30, 260.0, 82.0, 0.34, 0.35))
	_add_fallback("bug_die", _make_sweep(0.16, 340.0, 95.0, 0.36, 0.38))
	_add_fallback("spider_squish", _make_noise_sweep(0.20, 0.42, 1600.0, 320.0))
	_add_fallback("dart_deflect", _make_click(0.08, 2400.0))
	_add_fallback("totem_crumble", _make_noise_tap(0.34, 0.42, 0.26))
	_add_fallback("blowpipe_fire", _make_noise_sweep(0.12, 0.36, 820.0, 2400.0))
	_add_fallback("jeep_engine", _make_sweep(0.90, 92.0, 74.0, 0.28, 0.50))
	_add_fallback("jeep_brake", _make_noise_sweep(0.48, 0.32, 1600.0, 420.0))
	_add_fallback("bridge_snap", _make_noise_tap(0.18, 0.44, 0.28))
	_add_fallback("slope_slide", _make_noise_sweep(0.42, 0.26, 950.0, 620.0))
	_add_fallback("water_splash", _make_noise_sweep(0.48, 0.36, 1200.0, 280.0))
	_add_fallback("waterfall_roar", _make_noise_sweep(0.85, 0.32, 480.0, 240.0))
	_add_fallback("piranha_jump", _make_noise_sweep(0.32, 0.38, 420.0, 1450.0))
	_add_fallback("piranha_bite", _make_click(0.09, 1750.0))
	_add_fallback("piranha_die", _make_sweep(0.24, 340.0, 95.0, 0.36, 0.38))
	_add_fallback("boulder_rumble", _make_noise_sweep(0.85, 0.34, 95.0, 58.0))
	_add_fallback("boulder_crash", _make_noise_tap(0.45, 0.55, 0.42))
	_add_fallback("temple_quake", _make_noise_sweep(0.95, 0.38, 78.0, 52.0))


func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	return wav


func _make_sweep(dur: float, f0: float, f1: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		phase += TAU * lerpf(f0, f1, t) / SAMPLE_RATE
		var env: float = (1.0 - t) * minf(1.0, t * 20.0)
		data[i] = (sin(phase) * (1.0 - noise_mix) + randf_range(-1.0, 1.0) * noise_mix) * env * amp
	return _to_wav(data)


func _make_noise_tap(dur: float, amp: float, lowpass: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var prev := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		prev = lerpf(randf_range(-1.0, 1.0), prev, lowpass)
		data[i] = prev * pow(1.0 - t, 2.2) * amp
	return _to_wav(data)


func _make_noise_sweep(dur: float, amp: float, f0: float, f1: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		phase += TAU * lerpf(f0, f1, t) / SAMPLE_RATE
		data[i] = (randf_range(-1.0, 1.0) * 0.65 + sin(phase) * 0.35) * sin(t * PI) * amp
	return _to_wav(data)


func _make_twang(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		phase += TAU * lerpf(f0, f1, pow(t, 0.5)) / SAMPLE_RATE
		data[i] = (sin(phase) * 0.6 + sin(phase * 2.0) * 0.25 + randf_range(-1.0, 1.0) * (1.0 - t) * 0.25) * pow(1.0 - t, 1.7) * amp
	return _to_wav(data)


func _make_click(dur: float, freq: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(count)
		data[i] = (sin(TAU * freq * t * dur) * 0.5 + randf_range(-1.0, 1.0) * 0.5) * pow(1.0 - t, 4.0) * 0.45
	return _to_wav(data)


func _make_two_tone(dur: float, f1: float, f2: float, amp: float) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		phase += TAU * (f1 if t < 0.42 else f2) / SAMPLE_RATE
		data[i] = sin(phase) * pow(1.0 - t, 1.2) * amp
	return _to_wav(data)


func _make_fanfare() -> AudioStreamWAV:
	var notes := [523.25, 659.25, 783.99, 1046.5]
	var count := int(0.68 * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var idx: int = mini(notes.size() - 1, int(t * notes.size()))
		phase += TAU * notes[idx] / SAMPLE_RATE
		var local_t: float = fmod(t * notes.size(), 1.0)
		data[i] = (sin(phase) * 0.7 + sin(phase * 2.0) * 0.18) * (1.0 - local_t * 0.4) * (1.0 - t * 0.25) * 0.34
	return _to_wav(data)


func _make_ko_jingle() -> AudioStreamWAV:
	var notes := [440.0, 392.0, 349.23, 261.63]
	var count := int(0.78 * SAMPLE_RATE)
	var data := PackedFloat32Array()
	data.resize(count)
	var phase := 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var idx: int = mini(notes.size() - 1, int(t * notes.size()))
		phase += TAU * notes[idx] / SAMPLE_RATE
		var local_t: float = fmod(t * notes.size(), 1.0)
		data[i] = (sin(phase) * 0.65 + sin(phase * 2.0) * 0.20) * (1.0 - local_t * 0.35) * (1.0 - t * 0.22) * 0.34
	return _to_wav(data)
