extends CharacterBody3D
## Fantasma con navegación por malla. Patrulla, persigue al jugador y huye
## cuando hay un cristal de poder activo. No quita vidas: drena energía.
## Los fantasmas comidos por el jugador se retiran unos segundos y vuelven.

signal frightened_changed(active: bool)

const MazeData = preload("res://scripts/maze_map.gd")

const STATE_PATROL := 0
const STATE_CHASE := 1
const STATE_FRIGHTENED := 2
const STATE_EATEN := 3

@export var ghost_name := "Espectro"
@export var ghost_color := Color(0.62, 0.86, 1.0)
@export var personality := "stalker"
@export var touch_effect := "drain"
@export var speed := 2.5
@export var chase_speed := 3.9
@export var chase_radius := 13.0
@export var waypoint_tolerance := 1.1
@export var respawn_seconds := 7.0
@export var energy_drain := 16.0
@export var gravity := 18.0

var _player: Node3D = null
var _spawn_position := Vector3.ZERO
var _state := STATE_PATROL
var _retarget_timer := 0.0
var _touch_cooldown := 0.0
var _eaten_timer := 0.0
var _stuck_time := 0.0
var _last_position := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _was_frightened := false
var _chase_announced := false

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var visual: Node3D = $Visual
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_mesh: MeshInstance3D = $Visual/Body
@onready var tail_mesh: MeshInstance3D = $Visual/Tail
@onready var glow: OmniLight3D = $Visual/Glow
@onready var trail: GPUParticles3D = $Visual/Trail


func _ready() -> void:
	add_to_group("ghosts")
	_spawn_position = global_position
	_last_position = global_position
	_rng.randomize()
	agent.path_desired_distance = 0.75
	agent.target_desired_distance = 0.9
	_apply_visuals()


func setup(player_node: Node3D) -> void:
	_player = player_node
	_choose_target()
	_retarget_timer = _rng.randf_range(0.1, 0.7)


func _apply_visuals() -> void:
	if body_mesh != null and body_mesh.material_override is ShaderMaterial:
		var material := (body_mesh.material_override as ShaderMaterial).duplicate() as ShaderMaterial
		material.set_shader_parameter("ghost_color", ghost_color)
		body_mesh.material_override = material
		if tail_mesh != null:
			tail_mesh.material_override = material
	if glow != null:
		glow.light_color = ghost_color
	if trail != null and trail.process_material is ParticleProcessMaterial:
		var process := (trail.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		process.color = Color(ghost_color.r, ghost_color.g, ghost_color.b, 0.75)
		trail.process_material = process


func _physics_process(delta: float) -> void:
	if not GameState.running:
		return

	_touch_cooldown = maxf(_touch_cooldown - delta, 0.0)

	if _state == STATE_EATEN:
		_eaten_timer -= delta
		if _eaten_timer <= 0.0:
			_respawn()
		return

	if _player == null or not is_instance_valid(_player):
		return

	var powered := EffectManager.has("power")
	if powered and _state != STATE_FRIGHTENED:
		_enter_frightened()
	elif not powered and _state == STATE_FRIGHTENED:
		_exit_frightened()

	var distance := _planar_distance_to_player()
	if _state != STATE_FRIGHTENED:
		if distance <= chase_radius:
			if _state != STATE_CHASE:
				_state = STATE_CHASE
				_retarget_timer = 0.0
				if not _chase_announced:
					_chase_announced = true
					Sfx.play_3d("ghost_alert", global_position, _rng.randf_range(0.9, 1.1))
		elif distance > chase_radius + 4.0 and _state == STATE_CHASE:
			_state = STATE_PATROL
			_chase_announced = false
			_retarget_timer = 0.0

	_retarget_timer -= delta
	if _retarget_timer <= 0.0:
		_choose_target()
		_retarget_timer = 0.9 if _state == STATE_CHASE else 2.2

	_navigate(delta)
	_check_player_touch()


func _current_speed() -> float:
	match _state:
		STATE_CHASE:
			return chase_speed
		STATE_FRIGHTENED:
			return 2.4
		_:
			return speed


func _choose_target() -> void:
	if _player == null:
		return
	match _state:
		STATE_FRIGHTENED:
			agent.target_position = _flee_target()
		STATE_CHASE:
			if personality == "ambusher" and _player is CharacterBody3D:
				var lead := (_player as CharacterBody3D).velocity
				var offset := Vector3(lead.x, 0.0, lead.z) * 0.45
				agent.target_position = _clamp_to_maze(_player.global_position + offset)
			else:
				agent.target_position = _player.global_position
		_:
			agent.target_position = _random_cell()


func _flee_target() -> Vector3:
	var best := _random_cell()
	var best_distance := 0.0
	for i in 8:
		var candidate := _random_cell()
		var distance := candidate.distance_to(_player.global_position)
		if distance > best_distance:
			best_distance = distance
			best = candidate
	return best


func _random_cell() -> Vector3:
	var cells := MazeData.cells()
	if cells.is_empty():
		return global_position
	var cell := cells[_rng.randi_range(0, cells.size() - 1)]
	return Vector3(cell.x, 0.05, cell.y)


func _clamp_to_maze(point: Vector3) -> Vector3:
	point.x = clampf(point.x, -28.0, 28.0)
	point.z = clampf(point.z, -28.0, 28.0)
	point.y = 0.05
	return point


func _navigate(delta: float) -> void:
	var desired := Vector3.ZERO
	if not agent.is_navigation_finished():
		var next := agent.get_next_path_position()
		var to_next := next - global_position
		to_next.y = 0.0
		if to_next.length() > 0.12:
			var direction := to_next.normalized()
			desired = direction * _current_speed()
			var target_yaw := atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-9.0 * delta))
	else:
		if _retarget_timer > 0.25:
			_retarget_timer = 0.25

	velocity.x = move_toward(velocity.x, desired.x, 14.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 14.0 * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	# Si la malla devuelve un camino imposible, se elige otro destino.
	var travelled := global_position.distance_to(_last_position)
	_last_position = global_position
	if travelled < 0.012 and _state != STATE_EATEN:
		_stuck_time += delta
		if _stuck_time > 1.3:
			_stuck_time = 0.0
			_choose_target()
			_retarget_timer = 2.0
	else:
		_stuck_time = 0.0


func _check_player_touch() -> void:
	var distance := _planar_distance_to_player()
	if distance > 0.95:
		return
	if _state == STATE_FRIGHTENED:
		_eaten_by_player()
		return
	if _touch_cooldown > 0.0:
		return
	_touch_cooldown = 1.1
	if _player.has_method("ghost_touch"):
		_player.call("ghost_touch", global_position, energy_drain, touch_effect, ghost_name)
	# Tras un golpe el fantasma se desvanece y reaparece lejos: así el jugador
	# puede escapar en lugar de recibir drenajes encadenados.
	_banish()
	Sfx.play_3d("ghost_scare", global_position, _rng.randf_range(0.92, 1.08))


func _planar_distance_to_player() -> float:
	if _player == null:
		return 9999.0
	return _planar_distance_to_point(_player.global_position)


func _planar_distance_to_point(point: Vector3) -> float:
	var a := Vector2(global_position.x, global_position.z)
	var b := Vector2(point.x, point.z)
	return a.distance_to(b)


func _enter_frightened() -> void:
	_state = STATE_FRIGHTENED
	_retarget_timer = 0.0
	_was_frightened = true
	frightened_changed.emit(true)
	Sfx.play_3d("ghost_scare", global_position, 0.85)


func _exit_frightened() -> void:
	_was_frightened = false
	_state = STATE_PATROL
	_retarget_timer = 0.0
	frightened_changed.emit(false)


func _eaten_by_player() -> void:
	if _state == STATE_EATEN:
		return
	_vanish(respawn_seconds)
	GameState.add_ghost_score()
	Sfx.play("ghost_eaten")


func _banish() -> void:
	# El fantasma que golpea no suma puntos: solo desaparece y vuelve lejos.
	if _state == STATE_EATEN:
		return
	_vanish(respawn_seconds)
	_chase_announced = false


func _vanish(seconds: float) -> void:
	_state = STATE_EATEN
	_eaten_timer = seconds
	velocity = Vector3.ZERO
	visible = false
	collision_shape.disabled = true
	trail.emitting = false
	glow.visible = false


func _respawn() -> void:
	global_position = _choose_respawn_position()
	velocity = Vector3.ZERO
	visible = true
	collision_shape.disabled = false
	trail.emitting = true
	glow.visible = true
	_state = STATE_PATROL
	_chase_announced = false
	_retarget_timer = 0.0
	_touch_cooldown = 1.0
	_choose_target()
	Sfx.play_3d("ghost_alert", global_position, 1.15)


func _choose_respawn_position() -> Vector3:
	# Reaparece lo más lejos posible del jugador para que el susto no se repita.
	var best := _spawn_position
	var best_distance := -1.0
	for i in 18:
		var candidate := _random_cell()
		var distance := _planar_distance_to_point(candidate)
		if distance > best_distance:
			best_distance = distance
			best = candidate
		if distance >= 16.0:
			break
	return best


func get_ghost_color() -> Color:
	return ghost_color


func is_eaten() -> bool:
	return _state == STATE_EATEN


func is_frightened() -> bool:
	return _state == STATE_FRIGHTENED


func set_quality(quality: int) -> void:
	if trail == null:
		return
	match quality:
		0:
			trail.amount = 6
			trail.emitting = _state != STATE_EATEN
		1:
			trail.amount = 14
			trail.emitting = _state != STATE_EATEN
		_:
			trail.amount = 22
			trail.emitting = _state != STATE_EATEN
