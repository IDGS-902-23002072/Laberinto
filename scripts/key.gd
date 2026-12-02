extends Area3D
## Llave antigua: objeto clave para abrir la puerta de salida.
## Al revelarse elige una celda lejana de la puerta para que no aparezca
## al lado de la salida y haya que recorrer el laberinto para encontrarla.

const MazeData = preload("res://scripts/maze_map.gd")

@export var exit_position := Vector3(28.0, 0.0, 30.0)
@export var min_exit_distance := 26.0
@export var min_player_distance := 10.0

var _collected := false
var _base_y := 0.0
var _time := 0.0
var _player: Node3D = null


func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)
	_base_y = position.y
	_player = get_tree().get_first_node_in_group("player") as Node3D
	visible = GameState.key_available or GameState.has_key
	GameState.key_ready.connect(_reveal)
	# Reset_run emite key_changed(false) después de que los hijos estén listos:
	# ocultamos la llave de una partida anterior y evitamos que quede visible.
	GameState.key_changed.connect(_on_key_changed)
	# Si la partida se reanuda con la llave ya disponible, se muestra al instante.
	if not visible:
		set_process(false)


func _on_key_changed(has_key: bool) -> void:
	if _collected or has_key:
		return
	visible = false
	set_process(false)


func _reveal() -> void:
	if _collected:
		return
	_resolve_targets()
	_relocate_far_from_exit()
	visible = true
	set_process(true)
	_scale_in()


func _resolve_targets() -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	var door := get_tree().get_first_node_in_group("exit_door")
	if door is Node3D:
		exit_position = (door as Node3D).global_position


func _relocate_far_from_exit() -> void:
	var candidates: Array[Vector2] = []
	for cell in MazeData.cells():
		var point := Vector3(cell.x, 0.0, cell.y)
		if _planar_distance(point, exit_position) < min_exit_distance:
			continue
		if _player != null and is_instance_valid(_player):
			if _planar_distance(point, _player.global_position) < min_player_distance:
				continue
		candidates.append(cell)
	if candidates.is_empty():
		# Siempre queda la celda más lejana de la puerta como respaldo.
		var farthest := Vector2.ZERO
		var farthest_distance := -1.0
		for cell in MazeData.cells():
			var point := Vector3(cell.x, 0.0, cell.y)
			var distance := _planar_distance(point, exit_position)
			if distance > farthest_distance:
				farthest_distance = distance
				farthest = cell
		candidates.append(farthest)
	var chosen: Vector2 = candidates[randi() % candidates.size()]
	position = Vector3(chosen.x, _base_y, chosen.y)


func _planar_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func distance_to_exit() -> float:
	return _planar_distance(global_position, exit_position)


func _scale_in() -> void:
	scale = Vector3.ONE * 0.2
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	rotate_y(delta * 1.9)
	position.y = _base_y + sin(_time * 2.0) * 0.16


func _on_body_entered(body: Node3D) -> void:
	if _collected or not GameState.running:
		return
	if not body.is_in_group("player"):
		return
	_collected = true
	monitoring = false
	GameState.give_key()
	Sfx.play("key")
	_spawn_burst()
	queue_free()


func _spawn_burst() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.4
	sphere.height = 0.8
	effect.mesh = sphere

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.8, 0.3, 1.0)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.72, 0.2)
	material.emission_energy_multiplier = 2.5
	effect.material_override = material
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	parent_node.add_child(effect)
	effect.global_position = global_position
	effect.scale = Vector3.ONE * 0.4

	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * 3.5, 0.6)
	tween.tween_property(effect, "transparency", 1.0, 0.6)
	tween.finished.connect(effect.queue_free)
