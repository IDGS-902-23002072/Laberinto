extends Area3D
## Fantasma que atraviesa paredes. Aparece con un susurro, persigue al jugador
## durante unos segundos y solo hace daño si lo alcanza antes de desvanecerse.

signal apparition_warned(position: Vector3)
signal apparition_scared(position: Vector3)
signal apparition_finished()

const PHASE_APPEAR := 0
const PHASE_HUNT := 1
const PHASE_FADE := 2

@export var appear_duration := 1.0
@export var hunt_duration := 8.0
@export var fade_duration := 1.2
@export var speed := 3.1

var _player: Node3D
var _visual: Node3D
var _body_material: StandardMaterial3D
var _eye_material: StandardMaterial3D
var _light: OmniLight3D
var _phase := PHASE_APPEAR
var _phase_time := 0.0
var _bob := 0.0
var _scared := false
var _finished := false


func setup(player: Node3D, _hud: CanvasLayer, _camera_rig: Node3D) -> void:
	_player = player


func _ready() -> void:
	add_to_group("apparition")
	body_entered.connect(_on_body_entered)
	_build()
	var shape := SphereShape3D.new()
	shape.radius = 0.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0, 0.95, 0)
	add_child(collision)
	apparition_warned.emit(global_position)
	Sfx.play_3d("haunt_whisper", global_position)
	Sfx.play_3d("haunt_laugh", global_position, 0.85)


func _build() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = Color(0.68, 0.88, 1.0, 0.45)
	_body_material.emission_enabled = true
	_body_material.emission = Color(0.32, 0.62, 1.0)
	_body_material.emission_energy_multiplier = 1.5
	_body_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_body_material.roughness = 0.8

	_eye_material = StandardMaterial3D.new()
	_eye_material.albedo_color = Color(0.9, 0.12, 0.1, 0.95)
	_eye_material.emission_enabled = true
	_eye_material.emission = Color(1.0, 0.08, 0.06)
	_eye_material.emission_energy_multiplier = 3.0

	_make_sphere("Head", Vector3(0, 1.55, 0), 0.38, _body_material, _visual)
	_make_sphere("EyeL", Vector3(-0.14, 1.58, -0.32), 0.075, _eye_material, _visual)
	_make_sphere("EyeR", Vector3(0.14, 1.58, -0.32), 0.075, _eye_material, _visual)

	var torso := MeshInstance3D.new()
	torso.name = "Torso"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.35
	torso.mesh = capsule
	torso.material_override = _body_material
	torso.position = Vector3(0, 0.9, 0)
	_visual.add_child(torso)

	var tail := MeshInstance3D.new()
	tail.name = "Tail"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.42
	cone.bottom_radius = 0.03
	cone.height = 1.1
	cone.radial_segments = 16
	tail.mesh = cone
	tail.material_override = _body_material
	tail.position = Vector3(0, -0.25, 0)
	_visual.add_child(tail)

	_make_sphere("ArmL", Vector3(-0.5, 1.0, 0), 0.13, _body_material, _visual)
	_make_sphere("ArmR", Vector3(0.5, 1.0, 0), 0.13, _body_material, _visual)
	_make_sphere("Wisp1", Vector3(-0.35, -0.2, 0.35), 0.14, _body_material, _visual)
	_make_sphere("Wisp2", Vector3(0.3, -0.45, 0.3), 0.1, _body_material, _visual)

	_light = OmniLight3D.new()
	_light.name = "ColdLight"
	_light.position = Vector3(0, 1.0, 0)
	_light.light_color = Color(0.55, 0.78, 1.0)
	_light.light_energy = 0.0
	_light.omni_range = 6.5
	_light.shadow_enabled = false
	_visual.add_child(_light)


func _make_sphere(name: String, position: Vector3, radius: float, material: Material, parent: Node3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = name
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.position = position
	parent.add_child(mesh)


func _physics_process(delta: float) -> void:
	if not GameState.running or _finished:
		return
	_phase_time += delta
	_bob += delta * 3.0

	if _phase == PHASE_APPEAR and _phase_time >= appear_duration:
		_phase = PHASE_HUNT
		_phase_time = 0.0
		Sfx.play_3d("haunt_whisper", global_position, 1.15)
	elif _phase == PHASE_HUNT and _phase_time >= hunt_duration:
		_phase = PHASE_FADE
		_phase_time = 0.0
	elif _phase == PHASE_FADE and _phase_time >= fade_duration:
		_finish()
		return

	if _phase == PHASE_HUNT and not _scared and _player != null and is_instance_valid(_player):
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		var distance := to_player.length()
		if distance > 0.1:
			var step := minf(speed * delta, distance)
			global_position += to_player.normalized() * step
		if _visual != null:
			_visual.rotation.y = atan2(-to_player.x, -to_player.z)

	_update_visual()


func _update_visual() -> void:
	var alpha := 1.0
	match _phase:
		PHASE_APPEAR:
			alpha = clampf(_phase_time / maxf(appear_duration, 0.01), 0.0, 1.0)
		PHASE_FADE:
			alpha = 1.0 - clampf(_phase_time / maxf(fade_duration, 0.01), 0.0, 1.0)

	if _body_material != null:
		_body_material.albedo_color.a = alpha * 0.45
		_body_material.emission_energy_multiplier = alpha * 1.5
	if _eye_material != null:
		_eye_material.albedo_color.a = alpha * 0.95
		_eye_material.emission_energy_multiplier = alpha * (3.0 + sin(_bob * 2.0) * 0.6)
	if _visual != null:
		_visual.position.y = sin(_bob) * 0.12
		_visual.scale.y = 1.0 + sin(_bob * 1.3) * 0.03
	if _light != null:
		_light.light_energy = alpha * (1.5 + sin(_bob * 2.0) * 0.4)


func scare() -> void:
	if _scared or _finished:
		return
	_scared = true
	Sfx.play("haunt_scream")
	apparition_scared.emit(global_position)
	_phase = PHASE_FADE
	_phase_time = 0.0


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		scare()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	apparition_finished.emit()
	queue_free()
