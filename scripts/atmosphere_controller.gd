extends Node
## Centraliza la iluminación y la niebla del laberinto. Los eventos del
## HauntManager se aplican aquí para que antorchas, sol, ambiente y HUD
## cambien de forma coordinada y vuelvan suavemente al estado normal.
## Durante la tormenta también genera rayos con aviso en el suelo.

const MazeData = preload("res://scripts/maze_map.gd")

@export var transition_speed := 2.4
@export var lightning_warning := 1.4
@export var lightning_radius := 2.4
@export var lightning_min_distance := 3.0
@export var lightning_max_distance := 16.0

var _env: Environment = null
var _sun: DirectionalLight3D = null
var _camera_rig: Node3D = null
var _hud: CanvasLayer = null
var _player: Node3D = null
var _torches: Array[Node] = []

var _base_ambient := 0.85
var _base_fog_density := 0.012
var _base_fog_color := Color(0.2, 0.22, 0.19)
var _base_fog_energy := 0.5
var _base_sun_energy := 1.15
var _base_sun_color := Color(1.0, 0.86, 0.68)

var _target_ambient := 0.85
var _target_fog_density := 0.012
var _target_fog_color := Color(0.2, 0.22, 0.19)
var _target_fog_energy := 0.5
var _target_sun_energy := 1.15
var _target_sun_color := Color(1.0, 0.86, 0.68)
var _target_torch := 1.0
var _target_darkness := 0.0

var _ambient := 0.85
var _fog_density := 0.012
var _fog_color := Color(0.2, 0.22, 0.19)
var _fog_energy := 0.5
var _sun_energy := 1.15
var _sun_color := Color(1.0, 0.86, 0.68)
var _torch := 1.0
var _darkness := 0.0

var _storm := false
var _earthquake := false
var _flash := 0.0
var _storm_timer := 2.0
var _quake_timer := 0.0
var _ready_to_apply := false
var _strike_root: Node3D = null
var _active_strikes := 0
var _storm_generation := 0


func _ready() -> void:
	_strike_root = Node3D.new()
	_strike_root.name = "LightningStrikes"
	add_child(_strike_root)
	EffectManager.effect_started.connect(_on_effect_started)
	EffectManager.effect_ended.connect(_on_effect_ended)


func setup(
	world_environment: WorldEnvironment,
	sun: DirectionalLight3D,
	camera_rig: Node3D,
	hud: CanvasLayer,
	player_node: Node3D = null
) -> void:
	_camera_rig = camera_rig
	_hud = hud
	_player = player_node
	if world_environment != null:
		_env = world_environment.environment
	if sun != null:
		_sun = sun
	if _env != null:
		_base_ambient = _env.ambient_light_energy
		_base_fog_density = _env.fog_density
		_base_fog_color = _env.fog_light_color
		_base_fog_energy = _env.fog_light_energy
	if _sun != null:
		_base_sun_energy = _sun.light_energy
		_base_sun_color = _sun.light_color

	_torches.clear()
	for node in get_tree().get_nodes_in_group("torches"):
		_torches.append(node)

	_reset_targets()
	_ambient = _base_ambient
	_fog_density = _base_fog_density
	_fog_color = _base_fog_color
	_fog_energy = _base_fog_energy
	_sun_energy = _base_sun_energy
	_sun_color = _base_sun_color
	_torch = 1.0
	_darkness = 0.0
	_ready_to_apply = true
	_apply_now()


func _reset_targets() -> void:
	_target_ambient = _base_ambient
	_target_fog_density = _base_fog_density
	_target_fog_color = _base_fog_color
	_target_fog_energy = _base_fog_energy
	_target_sun_energy = _base_sun_energy
	_target_sun_color = _base_sun_color
	_target_torch = 1.0
	_target_darkness = 0.0
	_storm = false
	_earthquake = false
	_storm_generation += 1
	_clear_strikes()


func _on_effect_started(id: String) -> void:
	if not _ready_to_apply:
		return
	match id:
		"blackout":
			_target_ambient = 0.02
			_target_fog_density = 0.03
			_target_fog_color = Color(0.03, 0.035, 0.05)
			_target_fog_energy = 0.2
			_target_sun_energy = 0.01
			_target_sun_color = Color(0.5, 0.55, 0.7)
			_target_torch = 0.0
			_target_darkness = 0.85
		"blood_moon":
			_target_ambient = 0.42
			_target_fog_density = 0.022
			_target_fog_color = Color(0.4, 0.08, 0.06)
			_target_fog_energy = 0.75
			_target_sun_energy = 0.8
			_target_sun_color = Color(1.0, 0.28, 0.2)
			_target_torch = 0.9
			_target_darkness = 0.16
		"fog":
			_target_ambient = 0.62
			_target_fog_density = 0.075
			_target_fog_color = Color(0.62, 0.68, 0.66)
			_target_fog_energy = 0.9
			_target_sun_energy = 0.55
			_target_sun_color = Color(0.82, 0.86, 0.84)
			_target_torch = 0.8
			_target_darkness = 0.12
		"earthquake":
			_target_ambient = 0.5
			_target_fog_density = 0.02
			_target_fog_color = Color(0.28, 0.22, 0.16)
			_target_fog_energy = 0.6
			_target_sun_energy = 0.75
			_target_sun_color = Color(1.0, 0.72, 0.48)
			_target_torch = 0.85
			_target_darkness = 0.14
			_earthquake = true
			_quake_timer = 0.0
		"storm":
			_target_ambient = 0.28
			_target_fog_density = 0.04
			_target_fog_color = Color(0.16, 0.22, 0.34)
			_target_fog_energy = 0.7
			_target_sun_energy = 0.42
			_target_sun_color = Color(0.62, 0.72, 0.95)
			_target_torch = 0.65
			_target_darkness = 0.34
			_storm = true
			_storm_generation += 1
			_storm_timer = 1.5
		"frost":
			_target_ambient = 0.55
			_target_fog_density = 0.06
			_target_fog_color = Color(0.55, 0.75, 0.95)
			_target_fog_energy = 0.85
			_target_sun_energy = 0.5
			_target_sun_color = Color(0.62, 0.82, 1.0)
			_target_torch = 0.85
			_target_darkness = 0.2


func _on_effect_ended(id: String) -> void:
	if not _ready_to_apply:
		return
	if id == "storm":
		_storm = false
		_storm_generation += 1
		_clear_strikes()
	elif id == "earthquake":
		_earthquake = false
	if not _has_event_effect():
		_reset_targets()


func _has_event_effect() -> bool:
	for id in ["blackout", "blood_moon", "fog", "earthquake", "storm", "frost"]:
		if EffectManager.has(id):
			return true
	return false


func _process(delta: float) -> void:
	if not _ready_to_apply:
		return

	var blend := 1.0 - exp(-transition_speed * delta)
	_ambient = lerpf(_ambient, _target_ambient, blend)
	_fog_density = lerpf(_fog_density, _target_fog_density, blend)
	_fog_color = _fog_color.lerp(_target_fog_color, blend)
	_fog_energy = lerpf(_fog_energy, _target_fog_energy, blend)
	_sun_energy = lerpf(_sun_energy, _target_sun_energy, blend)
	_sun_color = _sun_color.lerp(_target_sun_color, blend)
	_torch = lerpf(_torch, _target_torch, blend)
	_darkness = lerpf(_darkness, _target_darkness, blend)

	if _storm:
		_storm_timer -= delta
		if _storm_timer <= 0.0:
			_storm_timer = randf_range(2.6, 4.6)
			_spawn_lightning()
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 2.6, 0.0)

	if _earthquake and _camera_rig != null:
		_quake_timer -= delta
		if _quake_timer <= 0.0:
			_quake_timer = 0.26
			if _camera_rig.has_method("add_shake"):
				_camera_rig.call("add_shake", randf_range(0.18, 0.34))

	_apply_now()


func _choose_lightning_target() -> Vector3:
	var cells := MazeData.cells()
	if cells.is_empty():
		return Vector3.ZERO
	var candidates: Array[Vector3] = []
	for cell in cells:
		var point := Vector3(cell.x, 0.08, cell.y)
		if _player != null and is_instance_valid(_player):
			var distance := point.distance_to(_player.global_position)
			if distance < lightning_min_distance or distance > lightning_max_distance:
				continue
		candidates.append(point)
	if candidates.is_empty():
		var cell: Vector2 = cells[randi() % cells.size()]
		return Vector3(cell.x, 0.08, cell.y)
	return candidates[randi() % candidates.size()]


func _spawn_lightning() -> void:
	if not _storm or _strike_root == null or not GameState.running:
		return
	var target := _choose_lightning_target()
	_active_strikes += 1
	var ring := _make_warning_ring(target)
	var generation := _storm_generation
	get_tree().create_timer(lightning_warning).timeout.connect(
		_resolve_lightning.bind(target, ring, generation)
	)


func _make_warning_ring(target: Vector3) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(lightning_radius - 0.35, 0.2)
	torus.outer_radius = lightning_radius
	torus.rings = 28
	torus.ring_segments = 8
	ring.mesh = torus
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.55, 0.85, 1.0, 0.85)
	material.emission_enabled = true
	material.emission = Color(0.45, 0.78, 1.0)
	material.emission_energy_multiplier = 3.2
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strike_root.add_child(ring)
	ring.global_position = Vector3(target.x, 0.09, target.z)
	ring.scale = Vector3.ONE * 0.7
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3.ONE * 1.15, lightning_warning) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return ring


func _resolve_lightning(target: Vector3, ring: Node, generation: int) -> void:
	if is_instance_valid(ring):
		ring.queue_free()
	_active_strikes = maxi(_active_strikes - 1, 0)
	if generation != _storm_generation or not _storm:
		return
	_strike_at(target)


func _strike_at(target: Vector3) -> void:
	if not GameState.running:
		return
	_flash = 1.0
	Sfx.play("thunder", randf_range(0.82, 1.05))
	_spawn_bolt(target)
	if _player != null and is_instance_valid(_player):
		var distance := Vector2(
			target.x - _player.global_position.x,
			target.z - _player.global_position.z
		).length()
		if distance <= lightning_radius:
			var lives_before := GameState.lives
			if _player.has_method("take_damage"):
				_player.call("take_damage", "rayo", target)
			if GameState.lives < lives_before and _hud != null:
				_hud.call(
					"show_message",
					"¡Un rayo ha caído sobre ti! La tormenta te ha quitado una vida.",
					Color(0.62, 0.82, 1.0)
				)


func _spawn_bolt(target: Vector3) -> void:
	if _strike_root == null:
		return
	var bolt := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.05
	cylinder.bottom_radius = 0.16
	cylinder.height = 22.0
	cylinder.radial_segments = 6
	bolt.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.75, 0.9, 1.0, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.6, 0.85, 1.0)
	material.emission_energy_multiplier = 4.0
	bolt.material_override = material
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strike_root.add_child(bolt)
	bolt.global_position = Vector3(target.x, 11.0, target.z)
	var tween := bolt.create_tween()
	tween.tween_property(bolt, "transparency", 1.0, 0.22)
	tween.finished.connect(bolt.queue_free)

	var light := OmniLight3D.new()
	light.light_color = Color(0.72, 0.88, 1.0)
	light.light_energy = 7.0
	light.omni_range = 14.0
	_strike_root.add_child(light)
	light.global_position = Vector3(target.x, 3.0, target.z)
	var light_tween := light.create_tween()
	light_tween.tween_property(light, "light_energy", 0.0, 0.35)
	light_tween.finished.connect(light.queue_free)


func _clear_strikes() -> void:
	_active_strikes = 0
	if _strike_root == null:
		return
	for child in _strike_root.get_children():
		child.queue_free()


func has_active_lightning() -> bool:
	return _active_strikes > 0


func force_lightning_strike(target: Vector3) -> void:
	_strike_at(target)


func _apply_now() -> void:
	var flash := _flash * (0.45 if GameState.reduce_flashing else 1.0)
	if _env != null:
		_env.ambient_light_energy = _ambient + flash * 0.5
		_env.fog_density = _fog_density
		_env.fog_light_color = _fog_color
		_env.fog_light_energy = _fog_energy
	if _sun != null:
		_sun.light_energy = _sun_energy + flash * 2.4
		_sun.light_color = _sun_color
	for torch in _torches:
		if is_instance_valid(torch):
			torch.set("attenuation", _torch)
	if _hud != null:
		_hud.call("set_darkness", _darkness)


func reset() -> void:
	_reset_targets()
	_flash = 0.0


func active_event() -> String:
	for id in ["blackout", "blood_moon", "fog", "earthquake", "storm", "frost"]:
		if EffectManager.has(id):
			return id
	return ""
