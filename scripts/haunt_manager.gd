extends Node
## Dirige los eventos sobrenaturales del laberinto: apagones con parpadeo y
## apariciones que atraviesan paredes. Nunca bloquea la ruta, pero cambia
## las reglas: con poca luz solo se ven las runas de las trampas y la sombra.

signal haunt_started(kind: String)

const APPARITION_SCENE := preload("res://scenes/haunt/apparition.tscn")

const STATE_IDLE := 0
const STATE_WARN := 1
const STATE_DARK := 2
const STATE_RECOVER := 3

@export var first_event_delay := 20.0
@export var min_event_gap := 26.0
@export var max_event_gap := 42.0
@export var warning_duration := 1.5
@export var blackout_duration := 6.0
@export var recover_duration := 1.8

var _player: Node3D
var _hud: CanvasLayer
var _camera_rig: Node3D
var _env: Environment
var _lights: Array[Light3D] = []
var _base_energy: Dictionary = {}
var _torch_base: Dictionary = {}
var _base_ambient := 0.85
var _base_fog_color := Color(0.2, 0.22, 0.19)
var _base_fog_energy := 0.5

var _state := STATE_IDLE
var _state_time := 0.0
var _timer := first_event_delay
var _warning_time := warning_duration
var _event_kind := "blackout"
var _ghost_spawned := false
var _darkness := 0.0
var _target_darkness := 0.0
var _ghost: Node = null


func setup(player: Node3D, hud: CanvasLayer, camera_rig: Node3D, maze: Node3D, world: WorldEnvironment) -> void:
	_player = player
	_hud = hud
	_camera_rig = camera_rig
	_timer = first_event_delay
	if maze != null:
		_collect_lights(maze)
	if world != null and world.environment != null:
		_env = world.environment
		_base_ambient = _env.ambient_light_energy
		_base_fog_color = _env.fog_light_color
		_base_fog_energy = _env.fog_light_energy
	_apply_darkness(0.0)


func _collect_lights(root: Node) -> void:
	for node in root.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light == null:
			continue
		_lights.append(light)
		_base_energy[light] = light.light_energy
		var base: Variant = light.get("base_energy")
		if base != null:
			_torch_base[light] = float(base)


func _process(delta: float) -> void:
	if not GameState.running or _player == null:
		return
	_darkness = lerpf(_darkness, _target_darkness, 1.0 - exp(-4.0 * delta))
	_apply_darkness(_darkness)
	_state_time += delta

	match _state:
		STATE_IDLE:
			_timer -= delta
			if _timer <= 0.0:
				_start_event()
		STATE_WARN:
			if randf() < delta * 7.0:
				Sfx.play("haunt_flicker", randf_range(0.85, 1.15))
			if _state_time >= _warning_time:
				if _event_kind == "blackout":
					_enter(STATE_DARK)
					_target_darkness = 0.96
					_ghost_spawned = false
					if _hud != null:
						_hud.call("show_message", "La oscuridad se traga los pasillos. Solo brillan las runas de las trampas.", Color(0.65, 0.78, 1.0))
				else:
					_spawn_apparition()
					_enter(STATE_IDLE)
					_timer = randf_range(min_event_gap, max_event_gap) * 0.75
		STATE_DARK:
			if not _ghost_spawned and _state_time >= 1.4:
				_spawn_apparition()
				_ghost_spawned = true
			if _state_time >= blackout_duration:
				_enter(STATE_RECOVER)
				_target_darkness = 0.0
				if _hud != null:
					_hud.call("show_message", "La luz vuelve... por ahora. No te quedes quieto.", Color(0.95, 0.82, 0.55))
		STATE_RECOVER:
			if _state_time >= recover_duration:
				_enter(STATE_IDLE)
				_target_darkness = 0.0
				_timer = randf_range(min_event_gap, max_event_gap)


func _enter(state: int) -> void:
	_state = state
	_state_time = 0.0


func _start_event() -> void:
	_event_kind = "blackout" if randf() < 0.6 else "ghost"
	_warning_time = warning_duration if _event_kind == "blackout" else 0.8
	_target_darkness = 0.25 if _event_kind == "blackout" else 0.06
	_enter(STATE_WARN)
	haunt_started.emit(_event_kind)
	if _hud != null:
		if _event_kind == "blackout":
			_hud.call("show_message", "Las antorchas titubean... algo camina entre las sombras.", Color(1.0, 0.72, 0.32))
		else:
			_hud.call("show_message", "Un susurro helado recorre el laberinto. Algo te está buscando.", Color(0.6, 0.85, 1.0))
	Sfx.play("haunt_flicker" if _event_kind == "blackout" else "haunt_whisper")


func _spawn_point() -> Vector3:
	var angle := randf() * TAU
	var distance := randf_range(9.0, 14.0)
	var point := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
	point += _player.global_position
	point.x = clampf(point.x, -28.0, 28.0)
	point.z = clampf(point.z, -28.0, 28.0)
	if point.distance_to(_player.global_position) < 6.0:
		point = _player.global_position + Vector3(0.0, 0.0, 8.0)
	return point


func _spawn_apparition() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		return
	var ghost: Node = APPARITION_SCENE.instantiate()
	ghost.position = _spawn_point()
	ghost.call("setup", _player, _hud, _camera_rig)
	ghost.connect("apparition_warned", Callable(self, "_on_apparition_warned"))
	ghost.connect("apparition_scared", Callable(self, "_on_apparition_scared"))
	ghost.connect("apparition_finished", Callable(self, "_on_apparition_finished"))
	add_child(ghost)
	_ghost = ghost


func _on_apparition_warned(_position: Vector3) -> void:
	if _hud != null:
		_hud.call("show_message", "El aire se enfría... no esperes a verlo.", Color(0.6, 0.85, 1.0))


func _on_apparition_scared(position: Vector3) -> void:
	if not GameState.running:
		return
	if _player != null:
		_player.call("take_damage", "apparition", position)
	if _hud != null:
		_hud.call("flash_haunt")
		_hud.call("show_message", "¡Una mano helada te ha alcanzado!", Color(0.75, 0.9, 1.0))
	if _camera_rig != null:
		_camera_rig.call("add_shake", 1.0)


func _on_apparition_finished() -> void:
	_ghost = null


func _apply_darkness(level: float) -> void:
	var amount := clampf(level, 0.0, 1.0)
	var factor := 1.0 - amount * 0.94
	for light in _lights:
		if not is_instance_valid(light):
			continue
		var base := float(_base_energy.get(light, light.light_energy))
		if _torch_base.has(light):
			light.set("base_energy", float(_torch_base[light]) * factor)
		light.light_energy = base * factor
	if _env != null:
		_env.ambient_light_energy = _base_ambient * (1.0 - amount * 0.7)
		_env.fog_light_color = _base_fog_color.lerp(Color(0.02, 0.025, 0.035), amount * 0.85)
		_env.fog_light_energy = _base_fog_energy * (1.0 - amount * 0.6)
	if _hud != null:
		_hud.call("set_darkness", amount * 0.85)


func trigger_blackout() -> void:
	_event_kind = "blackout"
	_warning_time = 0.1
	_target_darkness = 0.25
	_enter(STATE_WARN)


func trigger_apparition() -> void:
	_spawn_apparition()


func finish() -> void:
	_target_darkness = 0.0
	_darkness = 0.0
	_apply_darkness(0.0)
	_enter(STATE_IDLE)
	_timer = first_event_delay
	for ghost in get_tree().get_nodes_in_group("apparition"):
		ghost.queue_free()
	_ghost = null
