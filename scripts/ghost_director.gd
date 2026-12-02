extends Node3D
## Director de los cuatro fantasmas: reparte referencias, calcula la amenaza,
## actualiza el HUD y decide el tema musical según poder, persecución y eventos.
## Durante la luna de sangre invoca fantasmas extra y acelera a los existentes.

const MazeData = preload("res://scripts/maze_map.gd")
const GHOST_SCENE = preload("res://scenes/ghost.tscn")

const EVENT_EFFECTS: Array[String] = [
	"blackout", "blood_moon", "fog", "earthquake", "storm", "frost"
]

@export var alert_radius := 8.0
@export var danger_radius := 12.0
@export var blood_moon_extra_ghosts := 2
@export var blood_moon_speed_multiplier := 1.35

var _player: Node3D = null
var _hud: CanvasLayer = null
var _camera_rig: Node3D = null
var _ghosts: Array[Node3D] = []
var _extra_ghosts: Array[Node3D] = []
var _base_speeds: Dictionary = {}
var _blood_moon := false
var _alert := false
var _danger := 0.0
var _nearest := 9999.0
var _quality := 1


func _ready() -> void:
	for child in get_children():
		if child.is_in_group("ghosts"):
			_ghosts.append(child)
	_cache_base_speeds()
	EffectManager.effect_started.connect(_on_effect_started)
	EffectManager.effect_ended.connect(_on_effect_ended)


func _cache_base_speeds() -> void:
	for ghost in _ghosts:
		if not is_instance_valid(ghost):
			continue
		_base_speeds[ghost.get_instance_id()] = {
			"speed": float(ghost.get("speed")),
			"chase_speed": float(ghost.get("chase_speed")),
		}


func setup(player_node: Node3D, hud_node: CanvasLayer, camera_rig: Node3D) -> void:
	_player = player_node
	_hud = hud_node
	_camera_rig = camera_rig
	for ghost in _ghosts:
		if ghost.has_method("setup"):
			ghost.call("setup", player_node)
	_refresh_hud()
	_refresh_music(true)


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_nearest = 9999.0
	var active := 0
	for ghost in _ghosts:
		if not is_instance_valid(ghost):
			continue
		if ghost.has_method("is_eaten") and bool(ghost.call("is_eaten")):
			continue
		active += 1
		var distance := _player.global_position.distance_to(ghost.global_position)
		_nearest = minf(_nearest, distance)

	var powered := EffectManager.has("power")
	var next_alert := GameState.running and not powered and _nearest <= alert_radius
	if next_alert != _alert:
		_alert = next_alert
		GameState.set_ghost_alert(_alert)
		_refresh_music(true)

	if _nearest <= danger_radius:
		_danger = clampf(1.0 - (_nearest - 2.0) / danger_radius, 0.0, 1.0)
	else:
		_danger = 0.0

	if _hud != null:
		_hud.call("set_danger", _danger)
		_hud.call("set_ghosts", active, _ghosts.size())


func _refresh_hud() -> void:
	if _hud == null:
		return
	var active := 0
	for ghost in _ghosts:
		if is_instance_valid(ghost) and not bool(ghost.call("is_eaten")):
			active += 1
	_hud.call("set_ghosts", active, _ghosts.size())
	_hud.call("set_danger", 0.0)


func _on_effect_started(id: String) -> void:
	if id == "blood_moon" and not _blood_moon:
		_begin_blood_moon()
	_refresh_music(false)


func _on_effect_ended(id: String) -> void:
	if id == "blood_moon" and _blood_moon:
		_end_blood_moon()
	_refresh_music(true)


func _begin_blood_moon() -> void:
	_blood_moon = true
	for ghost in _ghosts:
		if not is_instance_valid(ghost):
			continue
		var base: Dictionary = _base_speeds.get(ghost.get_instance_id(), {})
		if base.is_empty():
			continue
		ghost.set("speed", float(base.get("speed", 2.5)) * blood_moon_speed_multiplier)
		ghost.set("chase_speed", float(base.get("chase_speed", 3.9)) * blood_moon_speed_multiplier)
	for i in blood_moon_extra_ghosts:
		_spawn_blood_ghost(i)
	_refresh_hud()


func _spawn_blood_ghost(index: int) -> void:
	var ghost := GHOST_SCENE.instantiate() as Node3D
	if ghost == null:
		return
	var effects: Array[String] = ["echo", "vertigo", "teleport"]
	ghost.name = "BloodGhost_%d" % index
	ghost.set("ghost_name", "Eco de sangre" if index % 2 == 0 else "Sombra carmesí")
	ghost.set("ghost_color", Color(1.0, 0.35, 0.42))
	ghost.set("personality", ["ambusher", "speedster", "stalker"][index % 3])
	ghost.set("touch_effect", effects[index % effects.size()])
	ghost.set("speed", 2.8)
	ghost.set("chase_speed", 4.6)
	ghost.set("chase_radius", 16.0)
	ghost.set("energy_drain", 14.0)
	ghost.position = _pick_blood_spawn()
	add_child(ghost)
	if ghost.has_method("setup"):
		ghost.call("setup", _player)
	if ghost.has_method("set_quality"):
		ghost.call("set_quality", _quality)
	_ghosts.append(ghost)
	_extra_ghosts.append(ghost)


func _pick_blood_spawn() -> Vector3:
	var cells := MazeData.cells()
	var best := Vector3(24.0, 0.05, 24.0)
	if cells.is_empty():
		return best
	var best_distance := -1.0
	for i in 16:
		var cell: Vector2 = cells[randi() % cells.size()]
		var point := Vector3(cell.x, 0.05, cell.y)
		var distance := 9999.0
		if _player != null and is_instance_valid(_player):
			distance = Vector2(
				point.x - _player.global_position.x,
				point.z - _player.global_position.z
			).length()
		if distance > best_distance:
			best_distance = distance
			best = point
		if distance >= 20.0:
			break
	return best


func _end_blood_moon() -> void:
	_blood_moon = false
	for ghost in _extra_ghosts.duplicate():
		if is_instance_valid(ghost):
			_ghosts.erase(ghost)
			ghost.queue_free()
	_extra_ghosts.clear()
	for ghost in _ghosts:
		if not is_instance_valid(ghost):
			continue
		var base: Dictionary = _base_speeds.get(ghost.get_instance_id(), {})
		if base.is_empty():
			continue
		ghost.set("speed", float(base.get("speed", 2.5)))
		ghost.set("chase_speed", float(base.get("chase_speed", 3.9)))
	_refresh_hud()


func blood_moon_active() -> bool:
	return _blood_moon


func _has_event_effect() -> bool:
	for id in EVENT_EFFECTS:
		if EffectManager.has(id):
			return true
	return false


func _refresh_music(force: bool) -> void:
	var theme := "explore"
	if _has_event_effect():
		theme = "event"
	elif EffectManager.has("power"):
		theme = "power"
	elif _alert:
		theme = "chase"
	Music.play_theme(theme, force)


func nearest_distance() -> float:
	return _nearest


func danger_level() -> float:
	return _danger


func is_alert() -> bool:
	return _alert


func active_count() -> int:
	var active := 0
	for ghost in _ghosts:
		if is_instance_valid(ghost) and not bool(ghost.call("is_eaten")):
			active += 1
	return active


func ghost_count() -> int:
	return _ghosts.size()


func set_quality(quality: int) -> void:
	_quality = quality
	for ghost in _ghosts:
		if ghost.has_method("set_quality"):
			ghost.call("set_quality", quality)
