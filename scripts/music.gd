extends Node
## Música del juego en el bus "Music". Genera temas procedurales en bucle y
## permite sustituirlos por archivos .ogg colocados en res://assets/music/.
## Los temas tienen prioridad: derrota/victoria mandan sobre evento, poder,
## persecución, exploración y menú. Los cambios se funden suavemente.

const THEME_PRIORITY := {
	"menu": 10,
	"explore": 20,
	"chase": 40,
	"power": 50,
	"event": 60,
	"victory": 90,
	"defeat": 90,
}

const THEME_VOLUME_DB := -12.0
const SILENCE_DB := -42.0
const SAMPLE_RATE := 11025
const LOOP_SECONDS := 8.0

var _player: AudioStreamPlayer
var _current := ""
var _current_priority := -1
var _streams: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = "Music"
	_player.volume_db = SILENCE_DB
	add_child(_player)
	_build_procedural_themes()
	_scan_external_themes()


func play_theme(id: String, force: bool = false, fade: float = 1.2) -> void:
	if id == _current and _player.playing:
		return
	if not _streams.has(id):
		return
	var priority := int(THEME_PRIORITY.get(id, 0))
	if not force and not _current.is_empty() and priority < _current_priority:
		return
	_current = id
	_current_priority = priority
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	if _player.playing:
		_tween.tween_property(_player, "volume_db", SILENCE_DB, maxf(fade * 0.45, 0.05))
	_tween.tween_callback(_swap_stream.bind(id))
	_tween.tween_property(_player, "volume_db", THEME_VOLUME_DB, maxf(fade * 0.55, 0.05))


func stop(fade: float = 0.8) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_current = ""
	_current_priority = -1
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", SILENCE_DB, fade)
	_tween.tween_callback(_player.stop)


func shutdown() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_current = ""
	_current_priority = -1
	_player.stop()
	_player.stream = null
	_streams.clear()


func current_theme() -> String:
	return _current


func has_theme(id: String) -> bool:
	return _streams.has(id)


func get_themes() -> Array[String]:
	var result: Array[String] = []
	for key in _streams.keys():
		result.append(str(key))
	result.sort()
	return result


func _swap_stream(id: String) -> void:
	if not _streams.has(id):
		return
	_player.stream = _streams[id]
	_player.volume_db = SILENCE_DB
	_player.play()


func _scan_external_themes() -> void:
	var dir := DirAccess.open("res://assets/music")
	if dir == null:
		return
	for file_name in dir.get_files():
		if not file_name.to_lower().ends_with(".ogg"):
			continue
		var id := file_name.get_basename().to_lower()
		var path := "res://assets/music/%s" % file_name
		if not ResourceLoader.exists(path):
			continue
		var stream := load(path)
		if stream is AudioStreamOggVorbis:
			_streams[id] = stream


func _build_procedural_themes() -> void:
	_streams["menu"] = _make_loop([
		Vector2(220.0, 0.55), Vector2(277.18, 0.55), Vector2(329.63, 0.55),
		Vector2(277.18, 0.55), Vector2(196.0, 0.55), Vector2(246.94, 0.55),
		Vector2(293.66, 0.55), Vector2(246.94, 0.55),
	], 0, 0.24, 110.0)
	_streams["explore"] = _make_loop([
		Vector2(110.0, 1.0), Vector2(0.0, 0.5), Vector2(146.83, 0.5),
		Vector2(164.81, 1.0), Vector2(0.0, 0.5), Vector2(130.81, 0.5),
		Vector2(98.0, 1.0), Vector2(0.0, 0.5), Vector2(123.47, 0.5),
		Vector2(146.83, 1.0), Vector2(0.0, 0.5), Vector2(110.0, 0.5),
	], 2, 0.2, 55.0)
	_streams["chase"] = _make_loop([
		Vector2(440.0, 0.18), Vector2(523.25, 0.18), Vector2(440.0, 0.18),
		Vector2(392.0, 0.18), Vector2(466.16, 0.18), Vector2(554.37, 0.18),
		Vector2(466.16, 0.18), Vector2(415.3, 0.18),
	], 1, 0.3, 82.41)
	_streams["power"] = _make_loop([
		Vector2(523.25, 0.2), Vector2(659.25, 0.2), Vector2(783.99, 0.2),
		Vector2(1046.5, 0.2), Vector2(783.99, 0.2), Vector2(659.25, 0.2),
		Vector2(880.0, 0.2), Vector2(1046.5, 0.2),
	], 0, 0.25, 130.81)
	_streams["event"] = _make_loop([
		Vector2(146.83, 0.35), Vector2(155.56, 0.35), Vector2(146.83, 0.35),
		Vector2(138.59, 0.35), Vector2(174.61, 0.35), Vector2(164.81, 0.35),
		Vector2(155.56, 0.35), Vector2(130.81, 0.35),
	], 2, 0.28, 73.42)
	_streams["victory"] = _make_loop([
		Vector2(523.25, 0.22), Vector2(659.25, 0.22), Vector2(783.99, 0.22),
		Vector2(1046.5, 0.5), Vector2(783.99, 0.22), Vector2(1046.5, 0.22),
		Vector2(1318.51, 0.8), Vector2(0.0, 0.4),
	], 0, 0.3, 130.81)
	_streams["defeat"] = _make_loop([
		Vector2(392.0, 0.45), Vector2(349.23, 0.45), Vector2(311.13, 0.45),
		Vector2(261.63, 0.8), Vector2(0.0, 0.35), Vector2(220.0, 0.45),
		Vector2(196.0, 0.45), Vector2(174.61, 0.9),
	], 2, 0.28, 65.41)


func _make_loop(notes: Array, wave: int, volume: float, drone_hz: float) -> AudioStreamWAV:
	var total_samples := int(LOOP_SECONDS * SAMPLE_RATE)
	var pattern_duration := 0.0
	for note in notes:
		pattern_duration += (note as Vector2).y
	if pattern_duration <= 0.0:
		pattern_duration = 1.0

	var starts: Array[float] = []
	var cursor := 0.0
	for note in notes:
		starts.append(cursor)
		cursor += (note as Vector2).y

	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var phase := 0.0
	var drone_phase := 0.0

	for i in total_samples:
		var t := float(i) / float(SAMPLE_RATE)
		var local_time := fmod(t, pattern_duration)
		var note_index := 0
		for index in notes.size():
			if local_time >= starts[index]:
				note_index = index
			else:
				break
		var note: Vector2 = notes[note_index]
		var note_freq := note.x
		var note_progress := (local_time - starts[note_index]) / maxf(note.y, 0.001)
		var envelope := sin(clampf(note_progress, 0.0, 1.0) * PI)

		var sample := 0.0
		if note_freq > 0.0:
			phase = fmod(phase + note_freq / float(SAMPLE_RATE), 1.0)
			match wave:
				0:
					sample = sin(phase * TAU)
				1:
					sample = 1.0 if phase < 0.5 else -1.0
				_:
					sample = 4.0 * absf(phase - 0.5) - 1.0
			sample *= envelope * 0.62
		drone_phase = fmod(drone_phase + drone_hz / float(SAMPLE_RATE), 1.0)
		sample += sin(drone_phase * TAU) * 0.16
		sample *= volume
		var value := int(clampf(sample, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total_samples
	return stream
