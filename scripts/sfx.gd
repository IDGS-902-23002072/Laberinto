extends Node
## Generador de efectos de sonido sintetizados, sin recursos externos.
## Crea ondas PCM cortas al iniciar y las reproduce con un pequeño pool de reproductores.

const RATE := 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _players_3d: Array[AudioStreamPlayer3D] = []
var _next := 0
var _next_3d := 0


func _ready() -> void:
	for i in 12:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		player.volume_db = -5.0
		add_child(player)
		_players.append(player)

	for i in 8:
		var player_3d := AudioStreamPlayer3D.new()
		player_3d.bus = "Master"
		player_3d.volume_db = -3.0
		player_3d.max_distance = 30.0
		add_child(player_3d)
		_players_3d.append(player_3d)

	_streams["coin"] = _make([[1046.5, 0.05], [1568.0, 0.09]], 0.42, 0)
	_streams["crystal"] = _make([[783.99, 0.08], [1046.5, 0.08], [1318.51, 0.18]], 0.42, 0)
	_streams["key"] = _make([[523.25, 0.1], [659.25, 0.1], [783.99, 0.1], [1046.5, 0.3]], 0.45, 0)
	_streams["damage"] = _make([[220.0, 0.12], [146.83, 0.24]], 0.55, 2)
	_streams["jump"] = _make([[392.0, 0.06], [587.33, 0.09]], 0.32, 0)
	_streams["door"] = _make([[110.0, 0.45], [82.41, 0.6]], 0.5, 2)
	_streams["victory"] = _make([[523.25, 0.13], [659.25, 0.13], [783.99, 0.13], [1046.5, 0.4]], 0.45, 0)
	_streams["defeat"] = _make([[392.0, 0.18], [329.63, 0.18], [261.63, 0.42]], 0.45, 2)
	_streams["click"] = _make([[880.0, 0.045]], 0.3, 0)
	_streams["prompt"] = _make([[392.0, 0.07], [392.0, 0.09]], 0.3, 1)
	_streams["start"] = _make([[261.63, 0.12], [392.0, 0.12], [523.25, 0.28]], 0.4, 0)
	_streams["pickup"] = _make([[659.25, 0.06], [880.0, 0.1]], 0.35, 0)
	_streams["step"] = _make([[110.0, 0.035]], 0.18, 2)
	_streams["exhausted"] = _make([[330.0, 0.08], [220.0, 0.14]], 0.32, 1)
	_streams["heartbeat"] = _make([[73.42, 0.08], [55.0, 0.12]], 0.45, 0)
	_streams["guard_alert"] = _make([[196.0, 0.12], [146.83, 0.22]], 0.5, 2)
	_streams["guard_growl"] = _make([[98.0, 0.25], [110.0, 0.3]], 0.45, 2)
	_streams["guard_step"] = _make([[82.41, 0.05]], 0.25, 2)
	_streams["sanctuary"] = _make([[523.25, 0.1], [659.25, 0.1], [783.99, 0.2]], 0.4, 0)
	_streams["trap_warn"] = _make([[659.25, 0.06], [880.0, 0.08]], 0.32, 1)
	_streams["trap_spike"] = _make([[2093.0, 0.05], [1568.0, 0.09]], 0.38, 0)
	_streams["trap_blade"] = _make([[392.0, 0.12], [261.63, 0.14]], 0.35, 2)
	_streams["trap_beam"] = _make([[1318.51, 0.06], [2093.0, 0.07], [1046.5, 0.12]], 0.4, 1)
	_streams["haunt_flicker"] = _make([[110.0, 0.05], [82.41, 0.07], [110.0, 0.04]], 0.3, 1)
	_streams["haunt_whisper"] = _make([[329.63, 0.12], [261.63, 0.18], [220.0, 0.2]], 0.28, 2)
	_streams["haunt_scream"] = _make([[880.0, 0.08], [1318.51, 0.1], [1760.0, 0.14], [1046.5, 0.28]], 0.5, 1)
	_streams["haunt_laugh"] = _make([[196.0, 0.1], [220.0, 0.08], [174.61, 0.16]], 0.3, 2)


func play(sound_name: String, pitch: float = 1.0) -> void:
	if not _streams.has(sound_name):
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound_name]
	player.pitch_scale = pitch
	player.play()


func play_3d(sound_name: String, position: Vector3, pitch: float = 1.0) -> void:
	if not _streams.has(sound_name) or _players_3d.is_empty():
		return
	var player := _players_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _players_3d.size()
	player.stream = _streams[sound_name]
	player.global_position = position
	player.pitch_scale = pitch
	player.play()


func _make(notes: Array, volume: float, wave: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	for note in notes:
		var freq: float = note[0]
		var duration: float = note[1]
		var samples := maxi(int(RATE * duration), 1)
		for i in samples:
			var t := float(i) / float(RATE)
			var progress := float(i) / float(samples)
			var envelope := minf(progress / 0.02, 1.0) * minf((1.0 - progress) / 0.3, 1.0)
			envelope = clampf(envelope, 0.0, 1.0)
			var phase := TAU * freq * t
			var sample := 0.0
			match wave:
				0:
					sample = sin(phase) * 0.78 + sin(phase * 2.0) * 0.16 + sin(phase * 3.0) * 0.06
				1:
					sample = signf(sin(phase)) * 0.5 + sin(phase * 2.0) * 0.25
				2:
					sample = (2.0 * fposmod(freq * t, 1.0) - 1.0) * 0.65
			var value := int(clampf(sample * envelope * volume, -1.0, 1.0) * 32767.0)
			data.append(value & 0xFF)
			data.append((value >> 8) & 0xFF)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
