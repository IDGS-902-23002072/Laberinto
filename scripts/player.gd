extends CharacterBody3D
## Alex: personaje en tercera persona con movimiento relativo a la cámara,
## salto, gravedad y animación procedural (caminar, correr, saltar, reposo).

signal damaged
signal jumped

@export var walk_speed := 4.3
@export var run_speed := 7.2
@export var jump_velocity := 5.8
@export var gravity := 17.0
@export var ground_acceleration := 26.0
@export var air_acceleration := 9.0
@export var turn_speed := 13.0

var camera_rig: Node3D = null

@onready var model: Node3D = $Model
@onready var arm_l: Node3D = $Model/ArmL
@onready var arm_r: Node3D = $Model/ArmR
@onready var leg_l: Node3D = $Model/LegL
@onready var leg_r: Node3D = $Model/LegR

var _meshes: Array[MeshInstance3D] = []
var _invulnerable := 0.0
var _anim_time := 0.0
var _move_phase := 0.0
var _base_model_y := 0.0


func _ready() -> void:
	add_to_group("player")
	_base_model_y = model.position.y
	_collect_meshes(model)


func _physics_process(delta: float) -> void:
	if _invulnerable > 0.0:
		_invulnerable -= delta
		var flicker := fmod(_invulnerable, 0.18) < 0.09
		_set_transparency(0.5 if flicker else 0.0)
		if _invulnerable <= 0.0:
			_set_transparency(0.0)

	if not GameState.running:
		velocity.x = move_toward(velocity.x, 0.0, ground_acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, ground_acceleration * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_animation(delta, false)
		return

	var input_x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var input_z := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")

	var move_direction := Vector3.ZERO
	if camera_rig != null:
		var forward := -camera_rig.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
		var right := camera_rig.global_transform.basis.x
		right.y = 0.0
		right = right.normalized()
		move_direction = forward * input_z + right * input_x
	else:
		move_direction = Vector3(input_x, 0.0, input_z)

	var moving := move_direction.length() > 0.15
	if moving:
		move_direction = move_direction.normalized()

	var running := Input.is_action_pressed("run")
	var target_speed := run_speed if running else walk_speed
	var accel := ground_acceleration if is_on_floor() else air_acceleration

	velocity.x = move_toward(velocity.x, move_direction.x * target_speed, accel * delta)
	velocity.z = move_toward(velocity.z, move_direction.z * target_speed, accel * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		jumped.emit()
		Sfx.play("jump")

	move_and_slide()

	if moving:
		var target_yaw := atan2(-move_direction.x, -move_direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_yaw, 1.0 - exp(-turn_speed * delta))

	_update_animation(delta, moving)


func take_damage() -> void:
	if _invulnerable > 0.0 or not GameState.running:
		return
	_invulnerable = 1.6
	damaged.emit()
	GameState.lose_life()
	if camera_rig != null and camera_rig.has_method("add_shake"):
		camera_rig.add_shake(0.35)


func _update_animation(delta: float, moving: bool) -> void:
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	var speed_ratio := clampf(planar_speed / run_speed, 0.0, 1.0)
	var blend := 1.0 - exp(-14.0 * delta)

	if not is_on_floor():
		arm_l.rotation.x = lerp(arm_l.rotation.x, 2.3, blend)
		arm_r.rotation.x = lerp(arm_r.rotation.x, 2.3, blend)
		leg_l.rotation.x = lerp(leg_l.rotation.x, 0.45, blend)
		leg_r.rotation.x = lerp(leg_r.rotation.x, -0.55, blend)
		model.position.y = lerp(model.position.y, _base_model_y + 0.04, blend)
		return

	if moving:
		_move_phase += delta * (7.0 + speed_ratio * 8.0)
		var amplitude := 0.55 + speed_ratio * 0.6
		leg_l.rotation.x = sin(_move_phase) * amplitude
		leg_r.rotation.x = -sin(_move_phase) * amplitude
		arm_l.rotation.x = -sin(_move_phase) * amplitude * 0.85
		arm_r.rotation.x = sin(_move_phase) * amplitude * 0.85
		model.position.y = _base_model_y + absf(sin(_move_phase * 2.0)) * (0.035 + speed_ratio * 0.035)
	else:
		_anim_time += delta
		var idle_sway := sin(_anim_time * 1.8) * 0.06
		arm_l.rotation.x = lerp(arm_l.rotation.x, idle_sway, blend)
		arm_r.rotation.x = lerp(arm_r.rotation.x, -idle_sway, blend)
		leg_l.rotation.x = lerp(leg_l.rotation.x, 0.0, blend)
		leg_r.rotation.x = lerp(leg_r.rotation.x, 0.0, blend)
		model.position.y = _base_model_y + sin(_anim_time * 2.0) * 0.012


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_meshes.append(node)
	for child in node.get_children():
		_collect_meshes(child)


func _set_transparency(value: float) -> void:
	for mesh in _meshes:
		mesh.transparency = value
