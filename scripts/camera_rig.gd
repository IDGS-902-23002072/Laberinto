extends Node3D
## Cámara del juego: tercera persona orbital con colisión y primera persona
## con transición suave. V alterna la cámara, F enciende o apaga la linterna.
## La preferencia y el estado de la linterna se guardan en GameState.

@export var distance := 5.5
@export var height := 1.35
@export var follow_speed := 11.0
@export var min_distance := 2.4
@export var max_distance := 8.0
@export var start_yaw_deg := 180.0
@export var start_pitch_deg := -18.0
@export var eye_height := 1.58
@export var third_fov := 72.0
@export var first_fov := 80.0
@export var transition_time := 0.35

var target: Node3D = null
var yaw := 0.0
var pitch := 0.0

var _first_person := false
var _fp_blend := 0.0
var _view_yaw := 0.0
var _desired_distance := 5.5
var _shake := 0.0
var _shake_time := 0.0
var _bob_time := 0.0
var _player_model: Node3D = null

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D
@onready var flashlight: SpotLight3D = get_node_or_null("SpringArm3D/Camera3D/Flashlight") as SpotLight3D


func _ready() -> void:
	yaw = deg_to_rad(start_yaw_deg)
	pitch = deg_to_rad(start_pitch_deg)
	_view_yaw = yaw
	_desired_distance = distance
	spring_arm.spring_length = distance
	_first_person = GameState.first_person
	_fp_blend = 1.0 if _first_person else 0.0
	rotation = Vector3(pitch, yaw, 0.0)
	_apply_lantern_state()
	if target != null:
		_attach_target(target)


func attach_target(new_target: Node3D) -> void:
	_attach_target(new_target)


func _attach_target(new_target: Node3D) -> void:
	target = new_target
	_player_model = target.get_node_or_null("Model") as Node3D
	snap_to_target()


func snap_to_target() -> void:
	if target == null:
		return
	global_position = target.global_position + Vector3.UP * height
	_view_yaw = yaw
	rotation = Vector3(pitch, _view_yaw, 0.0)
	_update_model_visibility()


func is_first_person() -> bool:
	return _first_person


func set_first_person(value: bool, save: bool = true) -> void:
	if _first_person == value:
		return
	_first_person = value
	_pitch_clamp()
	if save:
		GameState.set_camera_mode(value)
		Sfx.play("camera")
		GameState.message_requested.emit(
			"Cámara en primera persona" if value else "Cámara en tercera persona",
			Color(0.72, 0.88, 1.0)
		)
	if target != null:
		snap_to_target()


func _toggle_lantern() -> void:
	GameState.set_lantern(not GameState.lantern_on)
	_apply_lantern_state()
	Sfx.play("lantern")
	GameState.message_requested.emit(
		"Linterna encendida" if GameState.lantern_on else "Linterna apagada",
		Color(1.0, 0.9, 0.62)
	)


func _apply_lantern_state() -> void:
	if flashlight != null:
		flashlight.visible = GameState.lantern_on


func add_shake(amount: float) -> void:
	var adjusted := amount * (0.22 if GameState.reduce_shake else 1.0)
	_shake = maxf(_shake, adjusted)
	_shake_time = 0.35
	# En primera persona conviene un temblor algo menor para no marear.
	if _first_person:
		_shake *= 0.65


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or not GameState.running:
		return

	if event.is_action_pressed("toggle_camera"):
		get_viewport().set_input_as_handled()
		set_first_person(not _first_person)
		return
	if event.is_action_pressed("toggle_lantern"):
		get_viewport().set_input_as_handled()
		_toggle_lantern()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := GameState.mouse_sensitivity * 0.004
		yaw -= event.relative.x * sensitivity
		pitch -= event.relative.y * sensitivity
		_pitch_clamp()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _first_person:
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_desired_distance = maxf(min_distance, _desired_distance - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_desired_distance = minf(max_distance, _desired_distance + 0.5)


func _pitch_clamp() -> void:
	if _first_person:
		pitch = clampf(pitch, deg_to_rad(-80.0), deg_to_rad(80.0))
	else:
		pitch = clampf(pitch, deg_to_rad(-72.0), deg_to_rad(14.0))


func _physics_process(delta: float) -> void:
	var blend_target := 1.0 if _first_person else 0.0
	_fp_blend = move_toward(_fp_blend, blend_target, delta / maxf(transition_time, 0.05))

	if target != null:
		var third_position := target.global_position + Vector3.UP * height
		var eye_position := target.global_position + Vector3.UP * eye_height
		eye_position += _head_bob(delta)
		var desired := third_position.lerp(eye_position, _fp_blend)
		global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))

	var blocked := _fp_blend < 0.5 and _is_view_blocked(yaw)
	var target_view_yaw := _find_best_view_yaw() if blocked else yaw
	_view_yaw = lerp_angle(_view_yaw, target_view_yaw, 1.0 - exp(-5.0 * delta))
	rotation = Vector3(pitch, _view_yaw, 0.0)

	distance = lerpf(distance, _desired_distance, 1.0 - exp(-10.0 * delta))
	spring_arm.spring_length = lerpf(distance, 0.0, _fp_blend)
	camera.fov = lerpf(third_fov, first_fov, _fp_blend)
	_update_model_visibility()

	if _shake_time > 0.0:
		_shake_time -= delta
		_shake = maxf(_shake - delta * 1.2, 0.0)
		var strength := _shake * 0.08
		camera.h_offset = randf_range(-strength, strength)
		camera.v_offset = randf_range(-strength, strength)
	else:
		camera.h_offset = lerpf(camera.h_offset, 0.0, 1.0 - exp(-12.0 * delta))
		camera.v_offset = lerpf(camera.v_offset, 0.0, 1.0 - exp(-12.0 * delta))


func _head_bob(delta: float) -> Vector3:
	if _fp_blend < 0.05 or not (target is CharacterBody3D):
		return Vector3.ZERO
	var body := target as CharacterBody3D
	var planar := Vector2(body.velocity.x, body.velocity.z).length()
	var ratio := clampf(planar / 7.2, 0.0, 1.0)
	_bob_time += delta * (4.0 + ratio * 8.0)
	return Vector3(
		cos(_bob_time * 0.5) * 0.028 * ratio * _fp_blend,
		absf(sin(_bob_time)) * 0.045 * ratio * _fp_blend,
		0.0
	)


func _update_model_visibility() -> void:
	if _player_model != null and is_instance_valid(_player_model):
		_player_model.visible = _fp_blend < 0.6


func _is_view_blocked(view_yaw: float) -> bool:
	if target == null:
		return false
	return _free_distance(view_yaw) < 2.4


func _free_distance(view_yaw: float) -> float:
	var from := target.global_position + Vector3.UP * height
	var direction := Basis.from_euler(Vector3(pitch, view_yaw, 0.0)) * Vector3(0.0, 0.0, distance)
	var result := _raycast(from, from + direction)
	if result.is_empty():
		return distance
	return from.distance_to(result.position)


func _find_best_view_yaw() -> float:
	var best_yaw := yaw
	var best_distance := -1.0
	var offsets: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 135.0, -135.0, 180.0]
	for offset in offsets:
		var candidate := yaw + deg_to_rad(offset)
		var free := _free_distance(candidate)
		if free > best_distance:
			best_distance = free
			best_yaw = candidate
	return best_yaw


func _raycast(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query)
