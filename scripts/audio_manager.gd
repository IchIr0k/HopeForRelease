extends Node

const MUSIC_TRACKS: Dictionary = {
	"menu": "res://assets/audio/music/menu",
	"room": "res://assets/audio/music/room",
	"map": "res://assets/audio/music/map",
	"puzzle": "res://assets/audio/music/puzzle",
	"exam": "res://assets/audio/music/exam",
	"victory": "res://assets/audio/music/victory",
	"defeat": "res://assets/audio/music/defeat"
}

const SAMPLE_RATE: int = 22050
const MUSIC_TARGET_DB: float = -6.0

var _music_players: Array[AudioStreamPlayer] = []
var _active_music_idx: int = 0
var _current_track_key: String = ""
var _music_tween: Tween

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _sfx_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_setup_music_players()
	_setup_sfx_players()
	_build_retro_sfx()
	get_tree().node_added.connect(_on_tree_node_added)
	call_deferred("_hook_all_buttons", get_tree().root)


func _ensure_audio_buses() -> void:
	for bus_title in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_title) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_title)
			AudioServer.set_bus_send(idx, "Master")


func _setup_music_players() -> void:
	for i in range(2):
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		p.finished.connect(func(): _on_music_finished(i))
		add_child(p)
		_music_players.append(p)


func _setup_sfx_players() -> void:
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.volume_db = -4.0
		add_child(p)
		_sfx_players.append(p)


func _on_music_finished(player_idx: int) -> void:
	if player_idx == _active_music_idx and _current_track_key != "":
		var p: AudioStreamPlayer = _music_players[player_idx]
		if p.stream:
			p.play()


func play_music(track_key: String, fade_sec: float = 0.7) -> void:
	if track_key == _current_track_key:
		return
	_current_track_key = track_key
	var stream_res: AudioStream = _load_track_stream(track_key)
	if stream_res == null:
		stop_music(fade_sec)
		return

	if stream_res is AudioStreamMP3 or stream_res is AudioStreamOggVorbis:
		stream_res.loop = true

	var old_idx: int = _active_music_idx
	var new_idx: int = 1 - _active_music_idx
	_active_music_idx = new_idx

	var old_p: AudioStreamPlayer = _music_players[old_idx]
	var new_p: AudioStreamPlayer = _music_players[new_idx]
	new_p.stream = stream_res
	new_p.volume_db = -40.0
	new_p.play()

	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(new_p, "volume_db", MUSIC_TARGET_DB, fade_sec)
	if old_p.playing:
		_music_tween.tween_property(old_p, "volume_db", -50.0, fade_sec)
		_music_tween.chain().tween_callback(func(): old_p.stop())


func stop_music(fade_sec: float = 0.5) -> void:
	_current_track_key = ""
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	for p in _music_players:
		if p.playing:
			_music_tween.tween_property(p, "volume_db", -50.0, fade_sec)
	_music_tween.chain().tween_callback(func():
		for p in _music_players:
			p.stop()
	)


func _load_track_stream(track_key: String) -> AudioStream:
	var base_path: String = MUSIC_TRACKS.get(track_key, "")
	if base_path == "":
		return null
	for ext in [".mp3", ".ogg", ".wav"]:
		var full_path: String = base_path + ext
		if ResourceLoader.exists(full_path):
			return load(full_path)
	return null


func play_sfx(sfx_key: String, pitch_jitter: float = 0.04) -> void:
	var stream_res: AudioStream = _sfx_cache.get(sfx_key)
	if stream_res == null or _sfx_players.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = stream_res
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()


func _on_tree_node_added(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node)


func _hook_all_buttons(root_node: Node) -> void:
	if root_node is BaseButton:
		_hook_button(root_node)
	for child_node in root_node.get_children():
		_hook_all_buttons(child_node)


func _hook_button(btn_node: BaseButton) -> void:
	if btn_node.has_meta("_sfx_hooked"):
		return
	btn_node.set_meta("_sfx_hooked", true)
	btn_node.pressed.connect(func(): play_sfx("click", 0.03))


func _build_retro_sfx() -> void:
	_sfx_cache["click"] = _gen_tone(0.045, 760.0, 520.0, "square", 0.16)
	_sfx_cache["type_roma"] = _gen_tone(0.038, 280.0, 260.0, "square", 0.11)
	_sfx_cache["type_ksyusha"] = _gen_tone(0.038, 520.0, 540.0, "triangle", 0.14)
	_sfx_cache["type_student"] = _gen_tone(0.034, 380.0, 360.0, "sine", 0.12)
	_sfx_cache["cable"] = _gen_tone(0.11, 240.0, 620.0, "square", 0.22)
	_sfx_cache["pc_on"] = _gen_arpeggio([330.0, 440.0, 660.0], 0.075, "square", 0.20)
	_sfx_cache["grab"] = _gen_tone(0.05, 420.0, 580.0, "triangle", 0.20)
	_sfx_cache["drop"] = _gen_tone(0.06, 560.0, 380.0, "triangle", 0.22)
	_sfx_cache["step"] = _gen_tone(0.035, 480.0, 420.0, "sine", 0.14)
	_sfx_cache["undo"] = _gen_tone(0.06, 460.0, 280.0, "triangle", 0.18)
	_sfx_cache["key"] = _gen_arpeggio([880.0, 1318.0], 0.075, "square", 0.22)
	_sfx_cache["unlock"] = _gen_arpeggio([523.0, 659.0, 784.0], 0.06, "triangle", 0.24)
	_sfx_cache["portal"] = _gen_tone(0.22, 300.0, 960.0, "sine", 0.24)
	_sfx_cache["glitch"] = _gen_arpeggio([640.0, 280.0, 820.0, 240.0], 0.032, "square", 0.22)
	_sfx_cache["error"] = _gen_tone(0.22, 185.0, 105.0, "saw", 0.26)
	_sfx_cache["win"] = _gen_arpeggio([523.0, 659.0, 784.0, 1046.0], 0.085, "square", 0.24)
	_sfx_cache["stamp"] = _gen_stamp_thud()


func _gen_tone(dur: float, f_start: float, f_end: float, wave: String, vol: float) -> AudioStreamWAV:
	var count: int = maxi(1, int(dur * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var phase: float = 0.0
	for i in range(count):
		var frac: float = float(i) / float(count)
		var freq: float = lerpf(f_start, f_end, frac)
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = 0.0
		match wave:
			"square": s = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw": s = (fmod(phase, TAU) / PI) - 1.0
			"triangle": s = (2.0 / PI) * asin(sin(phase))
			_: s = sin(phase)
		var env: float = minf(1.0, frac * 12.0) * (1.0 - frac)
		buf.encode_s16(i * 2, clampi(int(s * env * vol * 32767.0), -32768, 32767))
	return _wrap_wav(buf)


func _gen_arpeggio(notes: Array, step_dur: float, wave: String, vol: float) -> AudioStreamWAV:
	var total_dur: float = notes.size() * step_dur
	var count: int = maxi(1, int(total_dur * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var phase: float = 0.0
	var step_samples: int = maxi(1, int(step_dur * SAMPLE_RATE))
	for i in range(count):
		var note_idx: int = mini(notes.size() - 1, int(float(i) / float(step_samples)))
		var local_frac: float = float(i % step_samples) / float(step_samples)
		var freq: float = float(notes[note_idx])
		phase += TAU * freq / float(SAMPLE_RATE)
		var s: float = (1.0 if sin(phase) >= 0.0 else -1.0) if wave == "square" else (2.0 / PI) * asin(sin(phase))
		var env: float = minf(1.0, local_frac * 15.0) * (1.0 - local_frac * 0.75)
		buf.encode_s16(i * 2, clampi(int(s * env * vol * 32767.0), -32768, 32767))
	return _wrap_wav(buf)


func _gen_stamp_thud() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(dur * SAMPLE_RATE)
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var phase: float = 0.0
	for i in range(count):
		var frac: float = float(i) / float(count)
		var freq: float = lerpf(150.0, 42.0, minf(1.0, frac * 2.2))
		phase += TAU * freq / float(SAMPLE_RATE)
		var body: float = sin(phase) * (1.0 - frac)
		var punch: float = randf_range(-1.0, 1.0) * maxf(0.0, 1.0 - frac * 5.0) * 0.55
		var s: float = (body * 0.8 + punch) * 0.55
		buf.encode_s16(i * 2, clampi(int(s * 32767.0), -32768, 32767))
	return _wrap_wav(buf)


func _wrap_wav(buf: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	return wav
