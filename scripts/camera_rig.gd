extends Node3D
## Cámara orbital en tercera persona con seguimiento suave, colisión
## mediante SpringArm3D, sensibilidad ajustable y bloqueo de rotación vertical.
## Si el muro deja sin espacio a la cámara, ésta se desplaza automáticamente
## hacia la dirección libre más cercana para no atravesar la geometría.

@export var distance := 5.5
@export var height := 1.35
@export var follow_speed := 11.0
@export var min_distance := 3.0
@export var max_distance := 8.0
@export var start_yaw_deg := 180.0
@export var start_pitch_deg := -18.0

var target: Node3D = null
var yaw := 0.0
var pitch := 0.0

var _view_yaw := 0.0
var _desired_distance := 5.5
var _shake := 0.0
var _shake_time := 0.0

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	yaw = deg_to_rad(start_yaw_deg)
	pitch = deg_to_rad(start_pitch_deg)
	_view_yaw = yaw
	_desired_distance = distance
	spring_arm.spring_length = distance
	rotation = Vector3(pitch, yaw, 0.0)
	if target != null:
		snap_to_target()


func snap_to_target() -> void:
	if target == null:
		return
	global_position = target.global_position + Vector3.UP * height
	_view_yaw = yaw
	rotation = Vector3(pitch, _view_yaw, 0.0)


func add_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)
	_shake_time = 0.35


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or not GameState.running:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := GameState.mouse_sensitivity * 0.004
		yaw -= event.relative.x * sensitivity
		pitch -= event.relative.y * sensitivity
		pitch = clampf(pitch, deg_to_rad(-72.0), deg_to_rad(14.0))
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_desired_distance = maxf(min_distance, _desired_distance - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_desired_distance = minf(max_distance, _desired_distance + 0.5)


func _physics_process(delta: float) -> void:
	if target != null:
		var desired := target.global_position + Vector3.UP * height
		global_position = global_position.lerp(desired, 1.0 - exp(-follow_speed * delta))

	var blocked := _is_view_blocked(yaw)
	var target_view_yaw := _find_best_view_yaw() if blocked else yaw
	_view_yaw = lerp_angle(_view_yaw, target_view_yaw, 1.0 - exp(-5.0 * delta))
	rotation = Vector3(pitch, _view_yaw, 0.0)

	distance = lerpf(distance, _desired_distance, 1.0 - exp(-10.0 * delta))
	spring_arm.spring_length = distance

	if _shake_time > 0.0:
		_shake_time -= delta
		_shake = maxf(_shake - delta * 1.2, 0.0)
		var strength := _shake * 0.08
		camera.h_offset = randf_range(-strength, strength)
		camera.v_offset = randf_range(-strength, strength)
	else:
		camera.h_offset = lerpf(camera.h_offset, 0.0, 1.0 - exp(-12.0 * delta))
		camera.v_offset = lerpf(camera.v_offset, 0.0, 1.0 - exp(-12.0 * delta))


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
