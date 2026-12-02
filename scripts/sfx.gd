extends Node
## Generador de efectos de sonido sintetizados, sin recursos externos.
## Crea ondas PCM cortas al iniciar y las reproduce con un pequeño pool de reproductores.

const RATE := 22050

## Ajustes de volumen por sonido. Las trampas y los golpes de los fantasmas
## suenan mucho más bajos que el resto de efectos para no saturar la partida.
const VOLUME_OVERRIDES := {
	"trap_warn": -14.0,
	"trap_spike": -15.0,
	"trap_blade": -14.0,
	"trap_beam": -15.0,
	"ghost_alert": -14.0,
	"ghost_scare": -15.0,
	"ghost_eaten": -12.0,
}
const DEFAULT_2D_DB := -5.0
const DEFAULT_3D_DB := -3.0

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _players_3d: Array[AudioStreamPlayer3D] = []
var _next := 0
var _next_3d := 0


func _ready() -> void:
	for i in 12:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		player.volume_db = -5.0
		add_child(player)
		_players.append(player)

	for i in 8:
		var player_3d := AudioStreamPlayer3D.new()
		player_3d.bus = "SFX"
		player_3d.volume_db = -3.0
		player_3d.max_distance = 30.0
		add_child(player_3d)
		_players_3d.append(player_3d)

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
	_streams["step"] = _make([[110.0, 0.035]], 0.18, 2)
	_streams["exhausted"] = _make([[330.0, 0.08], [220.0, 0.14]], 0.32, 1)
	_streams["heartbeat"] = _make([[73.42, 0.08], [55.0, 0.12]], 0.45, 0)
	_streams["trap_warn"] = _make([[659.25, 0.06], [880.0, 0.08]], 0.32, 1)
	_streams["trap_spike"] = _make([[2093.0, 0.05], [1568.0, 0.09]], 0.38, 0)
	_streams["trap_blade"] = _make([[392.0, 0.12], [261.63, 0.14]], 0.35, 2)
	_streams["trap_beam"] = _make([[1318.51, 0.06], [2093.0, 0.07], [1046.5, 0.12]], 0.4, 1)
	_streams["haunt_flicker"] = _make([[110.0, 0.05], [82.41, 0.07], [110.0, 0.04]], 0.3, 1)
	_streams["haunt_whisper"] = _make([[329.63, 0.12], [261.63, 0.18], [220.0, 0.2]], 0.28, 2)
	_streams["haunt_laugh"] = _make([[196.0, 0.1], [220.0, 0.08], [174.61, 0.16]], 0.3, 2)
	_streams["orb"] = _make([[880.0, 0.045], [1174.66, 0.07]], 0.3, 0)
	_streams["power"] = _make([[523.25, 0.07], [783.99, 0.07], [1046.5, 0.07], [1568.0, 0.24]], 0.45, 0)
	_streams["ghost_alert"] = _make([[98.0, 0.18], [92.5, 0.24]], 0.42, 2)
	_streams["ghost_scare"] = _make([[659.25, 0.08], [523.25, 0.1], [392.0, 0.2]], 0.42, 1)
	_streams["ghost_eaten"] = _make([[659.25, 0.06], [880.0, 0.06], [1174.66, 0.06], [1568.0, 0.18]], 0.42, 0)
	_streams["event_warn"] = _make([[392.0, 0.12], [329.63, 0.12], [392.0, 0.12], [329.63, 0.18]], 0.4, 1)
	_streams["earthquake"] = _make([[55.0, 0.25], [49.0, 0.3], [55.0, 0.2]], 0.55, 2)
	_streams["thunder"] = _make([[146.83, 0.14], [98.0, 0.2], [73.42, 0.35]], 0.52, 1)
	_streams["frost"] = _make([[1568.0, 0.07], [1318.51, 0.08], [1046.5, 0.14]], 0.35, 0)
	_streams["key_ready"] = _make([[523.25, 0.1], [659.25, 0.1], [783.99, 0.1], [1046.5, 0.35]], 0.42, 0)
	_streams["camera"] = _make([[523.25, 0.035]], 0.25, 0)
	_streams["lantern"] = _make([[740.0, 0.03], [880.0, 0.04]], 0.25, 0)


func stop_all() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	for player_3d in _players_3d:
		player_3d.stop()
		player_3d.stream = null


func shutdown() -> void:
	stop_all()
	_streams.clear()


func play(sound_name: String, pitch: float = 1.0) -> void:
	if not _streams.has(sound_name):
		return
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _streams[sound_name]
	player.volume_db = volume_db_for(sound_name, DEFAULT_2D_DB)
	player.pitch_scale = pitch
	player.play()


func play_3d(sound_name: String, position: Vector3, pitch: float = 1.0) -> void:
	if not _streams.has(sound_name) or _players_3d.is_empty():
		return
	var player := _players_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _players_3d.size()
	player.stream = _streams[sound_name]
	player.global_position = position
	player.volume_db = volume_db_for(sound_name, DEFAULT_3D_DB)
	player.pitch_scale = pitch
	player.play()


func volume_db_for(sound_name: String, fallback: float) -> float:
	return float(VOLUME_OVERRIDES.get(sound_name, fallback))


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
