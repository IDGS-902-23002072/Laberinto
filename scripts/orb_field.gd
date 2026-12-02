extends Node3D
## Campo de orbes: 150 orbes procedurales dibujados con MultiMeshInstance3D.
## La recogida se resuelve por distancia al jugador para no crear 150 Areas.
## Si se recogen todos, el HUD lo celebra y la llave ya debería estar activa.

const MazeData = preload("res://scripts/maze_map.gd")

const ORB_HEIGHT := 1.05
const CELL_JITTER := 0.55

@export var orb_count := 150
@export var orb_radius := 0.22
@export var pickup_radius := 1.0
@export var bob_height := 0.12
@export var spin_speed := 1.6
@export var random_seed := 20261202

var _positions: Array[Vector3] = []
var _phases: Array[float] = []
var _active: Array[bool] = []
var _multimesh: MultiMesh
var _instance: MultiMeshInstance3D
var _player: Node3D = null
var _time := 0.0
var _remaining := 0
var _finished := false


func _ready() -> void:
	_build_orbs()
	_player = get_tree().get_first_node_in_group("player") as Node3D


func setup() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D


func _build_orbs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var cells := MazeData.cells()
	var candidates: Array[Vector2] = []
	for cell in cells:
		# Se excluyen la salida, la celda de la llave y el punto de partida.
		if cell.distance_to(Vector2(28.0, 28.0)) < 0.1:
			continue
		if cell.distance_to(Vector2(4.0, 28.0)) < 0.1:
			continue
		if cell.distance_to(Vector2(-28.0, -28.0)) < 0.1:
			continue
		candidates.append(cell)
	# Mezcla determinista para que el autotest sea reproducible.
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = swap

	var total := mini(orb_count, candidates.size())
	for i in total:
		var cell := candidates[i]
		var jitter := Vector3(
			rng.randf_range(-CELL_JITTER, CELL_JITTER),
			0.0,
			rng.randf_range(-CELL_JITTER, CELL_JITTER)
		)
		_positions.append(Vector3(cell.x, ORB_HEIGHT, cell.y) + jitter)
		_phases.append(rng.randf() * TAU)
		_active.append(true)
	_remaining = _positions.size()
	GameState.orbs_total = _remaining
	GameState.orbs_changed.emit(GameState.orbs, GameState.orbs_total)

	var sphere := SphereMesh.new()
	sphere.radius = orb_radius
	sphere.height = orb_radius * 2.1
	sphere.radial_segments = 12
	sphere.rings = 6

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.55, 0.95, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.35, 0.9, 1.0)
	material.emission_energy_multiplier = 2.4
	material.vertex_color_use_as_albedo = true
	sphere.material = material

	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.mesh = sphere
	_multimesh.instance_count = _positions.size()

	_instance = MultiMeshInstance3D.new()
	_instance.name = "OrbMultiMesh"
	_instance.multimesh = _multimesh
	_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_instance)

	for i in _positions.size():
		var tint := Color(0.55, 0.95, 1.0).lerp(Color(0.75, 1.0, 0.85), rng.randf_range(0.0, 1.0))
		_multimesh.set_instance_color(i, tint)
		_write_instance(i, 0.0)


func _write_instance(index: int, phase_offset: float) -> void:
	if index < 0 or index >= _positions.size():
		return
	var base := _positions[index]
	var bob := sin(_time * 2.1 + _phases[index] + phase_offset) * bob_height
	var angle := _time * spin_speed + _phases[index]
	var basis := Basis(Vector3.UP, angle).scaled(Vector3.ONE)
	var transform := Transform3D(basis, base + Vector3(0.0, bob, 0.0))
	_multimesh.set_instance_transform(index, transform)


func _process(delta: float) -> void:
	_time += delta
	if _multimesh == null:
		return
	for i in _positions.size():
		if not _active[i]:
			continue
		_write_instance(i, 0.0)

	if not GameState.running:
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _player == null:
		return

	var player_position := _player.global_position
	for i in _positions.size():
		if not _active[i]:
			continue
		var orb := _positions[i]
		var dx := player_position.x - orb.x
		var dz := player_position.z - orb.z
		if dx * dx + dz * dz <= pickup_radius * pickup_radius:
			_collect(i)


func _collect(index: int) -> void:
	if not _active[index]:
		return
	_active[index] = false
	_remaining -= 1
	_multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), _positions[index]))
	GameState.add_orb()
	Sfx.play("orb", randf_range(0.96, 1.08))
	_spawn_burst(_positions[index])
	if _remaining <= 0 and not _finished:
		_finished = true
		GameState.message_requested.emit(
			"¡Has recogido todos los orbes! La salida te espera.",
			Color(0.55, 1.0, 0.7)
		)


func _spawn_burst(at: Vector3) -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	sphere.radial_segments = 8
	sphere.rings = 4
	effect.mesh = sphere

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.6, 0.95, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.4, 0.9, 1.0)
	material.emission_energy_multiplier = 2.5
	effect.material_override = material
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	parent_node.add_child(effect)
	effect.global_position = at
	effect.scale = Vector3.ONE * 0.4

	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * 2.4, 0.35)
	tween.tween_property(effect, "transparency", 1.0, 0.35)
	tween.finished.connect(effect.queue_free)


func remaining() -> int:
	return _remaining


func total() -> int:
	return _positions.size()


func set_quality(quality: int) -> void:
	if _instance == null:
		return
	_instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if quality >= 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
