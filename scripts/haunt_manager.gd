extends Node
## Director de eventos sobrenaturales. Cada 30-45 segundos anuncia un evento
## durante 3 segundos y luego lo aplica a través de EffectManager y
## AtmosphereController. Nunca solapa dos eventos distintos.

signal haunt_started(kind: String)
signal haunt_warned(kind: String, seconds: float)

const EVENTS := {
	"blackout": {
		"label": "APAGÓN",
		"duration": 18.0,
		"warning": "Las antorchas se apagan una a una...",
		"color": Color(0.6, 0.68, 0.92),
		"sound": "haunt_flicker",
	},
	"blood_moon": {
		"label": "LUNA DE SANGRE",
		"duration": 22.0,
		"warning": "El cielo se tiñe de rojo...",
		"color": Color(1.0, 0.4, 0.34),
		"sound": "haunt_laugh",
	},
	"fog": {
		"label": "NIEBLA",
		"duration": 20.0,
		"warning": "Una niebla espesa avanza por los pasillos...",
		"color": Color(0.78, 0.85, 0.84),
		"sound": "haunt_whisper",
	},
	"earthquake": {
		"label": "TERREMOTO",
		"duration": 20.0,
		"warning": "La piedra tiembla bajo tus pies...",
		"color": Color(0.9, 0.7, 0.4),
		"sound": "earthquake",
	},
	"storm": {
		"label": "TORMENTA",
		"duration": 22.0,
		"warning": "Los truenos retumban en el laberinto...",
		"color": Color(0.78, 0.9, 1.0),
		"sound": "thunder",
	},
	"frost": {
		"label": "ESCARCHA",
		"duration": 18.0,
		"warning": "El aire se congela y el vaho cubre tu vista...",
		"color": Color(0.6, 0.88, 1.0),
		"sound": "frost",
	},
}

@export var first_event_delay := 22.0
@export var min_event_gap := 30.0
@export var max_event_gap := 45.0
@export var warning_duration := 3.0

var _player: Node3D = null
var _hud: CanvasLayer = null
var _camera_rig: Node3D = null
var _atmosphere: Node = null
var _event_ids: Array[String] = []
var _timer := 22.0
var _warn_left := 0.0
var _pending := ""
var _last_event := ""
var _active := true
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for key in EVENTS.keys():
		_event_ids.append(str(key))


func setup(
	player_node: Node3D,
	hud_node: CanvasLayer,
	camera_rig: Node3D,
	atmosphere: Node
) -> void:
	_player = player_node
	_hud = hud_node
	_camera_rig = camera_rig
	_atmosphere = atmosphere
	_timer = first_event_delay
	_warn_left = 0.0
	_pending = ""
	_active = true


func _process(delta: float) -> void:
	if not _active or not GameState.running:
		return

	if _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			_apply_pending()
		return

	_timer -= delta
	if _timer <= 0.0:
		_try_schedule()


func _try_schedule() -> void:
	if _has_event_effect():
		_timer = 2.0
		return

	var id := _pick_event()
	if id.is_empty():
		_timer = 4.0
		return

	var data: Dictionary = EVENTS[id]
	_pending = id
	_last_event = id
	_warn_left = warning_duration
	Sfx.play("event_warn")
	if _hud != null:
		_hud.call("show_message",
			"Presagio: %s en %d s — %s" % [
				str(data.get("label", "EVENTO")),
				int(round(warning_duration)),
				str(data.get("warning", "")),
			],
			data.get("color", Color.WHITE)
		)
	haunt_warned.emit(id, warning_duration)


func _pick_event() -> String:
	var candidates: Array[String] = []
	for id in _event_ids:
		if EffectManager.has(id):
			continue
		if id == _last_event and _event_ids.size() > 1:
			continue
		candidates.append(id)
	if candidates.is_empty():
		for id in _event_ids:
			if not EffectManager.has(id):
				candidates.append(id)
	if candidates.is_empty():
		return ""
	return candidates[_rng.randi_range(0, candidates.size() - 1)]


func _apply_pending() -> void:
	var id := _pending
	_pending = ""
	if id.is_empty():
		_timer = 4.0
		return
	var data: Dictionary = EVENTS[id]
	var duration := float(data.get("duration", 10.0))
	EffectManager.apply(
		id,
		duration,
		str(data.get("label", id.to_upper())),
		data.get("color", Color.WHITE)
	)
	Sfx.play(str(data.get("sound", "event_warn")))
	if _hud != null:
		_hud.call("flash_haunt")
		_hud.call("show_message",
			"¡%s!" % str(data.get("label", "EVENTO")),
			data.get("color", Color.WHITE)
		)
	haunt_started.emit(id)
	_timer = duration + _rng.randf_range(min_event_gap, max_event_gap)


func _has_event_effect() -> bool:
	for id in _event_ids:
		if EffectManager.has(id):
			return true
	return false


func finish() -> void:
	_active = false
	_pending = ""
	_warn_left = 0.0


func active_event() -> String:
	for id in _event_ids:
		if EffectManager.has(id):
			return id
	return ""


func event_count() -> int:
	return _event_ids.size()


func event_duration(id: String) -> float:
	if not EVENTS.has(id):
		return 0.0
	return float(EVENTS[id].get("duration", 0.0))


func is_warning() -> bool:
	return _warn_left > 0.0
