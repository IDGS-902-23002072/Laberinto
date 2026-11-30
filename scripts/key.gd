extends Area3D
## Llave antigua: objeto clave para abrir la puerta de salida.

var _collected := false
var _base_y := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)
	_base_y = position.y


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
