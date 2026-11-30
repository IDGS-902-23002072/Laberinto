extends CharacterBody3D
## Guardián de las Ruinas: patrulla el laberinto, oye ruidos, persigue al jugador
## cuando lo ve y lo ataca si se acerca demasiado. Usa NavigationAgent3D para
## moverse por los pasillos y respeta una zona segura junto al inicio.

signal chase_started
signal alert_changed(active: bool)

enum State { PATROL, INVESTIGATE, CHASE, SEARCH }

@export var patrol_speed := 2.6
@export var chase_speed := 5.2
@export var sight_range := 11.0
@export var sight_angle_deg := 100.0
@export var hearing_scale := 1.0
@export var lose_sight_time := 3.5
@export var search_time := 4.0
@export var attack_range := 1.4
@export var attack_cooldown := 1.2
@export var grace_time := 2.5
@export var safe_radius := 6.0

const START_POSITION := Vector3(-28.0, 0.0, -28.0)
const EYE_HEIGHT := 1.25

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var visual: Node3D = $Visual
@onready var lantern: OmniLight3D = $LanternLight

var state := State.PATROL
var _player: CharacterBody3D = null
var _patrol_points: Array[Node] = []
var _patrol_index := 0
var _last_known := Vector3.ZERO
var _lose_timer := 0.0
var _search_timer := 0.0
var _attack_timer := 0.0
var _grace := 0.0
var _time := 0.0
var _stuck_timer := 0.0
var _last_position := Vector3.ZERO
var _step_timer := 0.0


func _ready() -> void:
	add_to_group("guardian")
	_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	for point in get_tree().get_nodes_in_group("patrol_points"):
		_patrol_points.append(point)
	_patrol_points.shuffle()
	_grace = grace_time
	_last_position = global_position
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.9
	agent.radius = 0.42
	GameState.set_guardian_alert(false)


func _physics_process(delta: float) -> void:
	if not GameState.running or _player == null or not is_instance_valid(_player):
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		return

	_grace = maxf(_grace - delta, 0.0)
	_attack_timer = maxf(_attack_timer - delta, 0.0)
	_time += delta

	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var distance := to_player.length()

	_tick_detection(delta, to_player, distance)

	var speed := chase_speed if state == State.CHASE else patrol_speed
	match state:
		State.PATROL:
			_tick_patrol()
		State.INVESTIGATE:
			_tick_investigate()
		State.CHASE:
			_tick_chase()
		State.SEARCH:
			_tick_search(delta)

	_move(delta, speed)
	_try_attack(distance)
	_update_visual(delta)
	_check_stuck(delta)


func _tick_detection(delta: float, to_player: Vector3, distance: float) -> void:
	var sees := false
	if _grace <= 0.0 and distance <= sight_range and distance > 0.001:
		var forward := -global_transform.basis.z
		var angle := rad_to_deg(forward.angle_to(to_player.normalized()))
		if angle <= sight_angle_deg * 0.5:
			sees = _has_line_of_sight()

	if sees:
		_last_known = _player.global_position
		_lose_timer = 0.0
		if state != State.CHASE:
			_set_state(State.CHASE)
		return

	if state == State.CHASE:
		_lose_timer += delta
		if _lose_timer >= lose_sight_time:
			_set_state(State.SEARCH)


func on_noise(radius: float) -> void:
	if not GameState.running or _player == null or _grace > 0.0:
		return
	if state == State.CHASE:
		return
	if global_position.distance_to(_player.global_position) <= radius * hearing_scale:
		_last_known = _player.global_position
		if state != State.INVESTIGATE:
			_set_state(State.INVESTIGATE)


func set_patrol_points(points: Array[Node]) -> void:
	_patrol_points.clear()
	for point in points:
		_patrol_points.append(point)
	_patrol_points.shuffle()
	if state == State.PATROL and not _patrol_points.is_empty():
		_pick_patrol_point()


func reset_aggro() -> void:
	_set_state(State.PATROL)
	_lose_timer = 0.0
	_pick_patrol_point()


func _set_state(next: State) -> void:
	if state == next:
		return
	state = next
	match state:
		State.CHASE:
			_lose_timer = 0.0
			GameState.set_guardian_alert(true)
			Sfx.play_3d("guard_alert", global_position)
			chase_started.emit()
		State.SEARCH:
			_search_timer = search_time
			GameState.set_guardian_alert(false)
		_:
			GameState.set_guardian_alert(false)
	alert_changed.emit(state == State.CHASE)


func _tick_patrol() -> void:
	if _patrol_points.is_empty():
		return
	if agent.is_navigation_finished():
		_pick_patrol_point()
	var point := _patrol_points[_patrol_index] as Node3D
	if point != null:
		_set_target(point.global_position)


func _tick_investigate() -> void:
	_set_target(_last_known)
	if global_position.distance_to(_last_known) < 1.3:
		_set_state(State.SEARCH)


func _tick_chase() -> void:
	var target := _player.global_position
	if _is_in_safe_zone(target):
		target = _last_known
		if _is_in_safe_zone(target):
			target = global_position
	_set_target(target)


func _tick_search(delta: float) -> void:
	_search_timer -= delta
	if _search_timer <= 0.0:
		_set_state(State.PATROL)
		_pick_patrol_point()
	else:
		_set_target(_last_known)
		visual.rotation.y += delta * 1.4


func _pick_patrol_point() -> void:
	if _patrol_points.is_empty():
		return
	for i in range(_patrol_points.size()):
		_patrol_index = (_patrol_index + 1) % _patrol_points.size()
		var point := _patrol_points[_patrol_index] as Node3D
		if point == null:
			continue
		if _is_in_safe_zone(point.global_position):
			continue
		if point.global_position.distance_to(global_position) < 3.0:
			continue
		break
	var chosen := _patrol_points[_patrol_index] as Node3D
	if chosen != null:
		_set_target(chosen.global_position)


func _set_target(position: Vector3) -> void:
	if agent.target_position.distance_to(position) > 0.6:
		agent.target_position = position


func _move(delta: float, speed: float) -> void:
	if not agent.is_navigation_finished():
		var next := agent.get_next_path_position()
		var direction := next - global_position
		direction.y = 0.0
		if direction.length() > 0.05:
			direction = direction.normalized()
			velocity.x = move_toward(velocity.x, direction.x * speed, 14.0 * delta)
			velocity.z = move_toward(velocity.z, direction.z * speed, 14.0 * delta)
			var target_yaw := atan2(-direction.x, -direction.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-7.0 * delta))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)

	if not is_on_floor():
		velocity.y -= 17.0 * delta
	move_and_slide()


func _has_line_of_sight() -> bool:
	var from := global_position + Vector3.UP * EYE_HEIGHT
	var to := _player.global_position + Vector3.UP * 1.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _is_in_safe_zone(position: Vector3) -> bool:
	var flat := Vector2(position.x - START_POSITION.x, position.z - START_POSITION.z)
	return flat.length() < safe_radius


func _try_attack(distance: float) -> void:
	if distance > attack_range or _attack_timer > 0.0 or _grace > 0.0:
		return
	_attack_timer = attack_cooldown
	_player.take_damage("guardian", global_position)
	Sfx.play_3d("guard_growl", global_position)


func _update_visual(delta: float) -> void:
	var chasing := state == State.CHASE
	var base_energy := 1.15 if not chasing else 2.4
	var pulse_speed := 2.0 if not chasing else 6.0
	lantern.light_energy = base_energy + sin(_time * pulse_speed) * 0.25
	lantern.light_color = Color(1.0, 0.28, 0.16) if chasing else Color(1.0, 0.55, 0.25)
	visual.position.y = sin(_time * 5.0) * 0.03

	_step_timer -= delta
	var planar := Vector2(velocity.x, velocity.z).length()
	if _step_timer <= 0.0 and planar > 1.0:
		_step_timer = 0.34 if chasing else 0.55
		Sfx.play_3d("guard_step", global_position, randf_range(0.9, 1.1))


func _check_stuck(delta: float) -> void:
	if Vector2(velocity.x, velocity.z).length() < 1.0:
		_stuck_timer = 0.0
	elif global_position.distance_to(_last_position) < 0.04:
		_stuck_timer += delta
		if _stuck_timer > 1.2:
			_stuck_timer = 0.0
			_set_state(State.PATROL)
			_pick_patrol_point()
	else:
		_stuck_timer = 0.0
	_last_position = global_position
