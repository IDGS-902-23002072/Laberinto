class_name Collectible
extends Area3D
## Base compartida por monedas y cristales: giro, flotación, recogida y efecto.

@export var item_type := "coin"
@export var bob_height := 0.12
@export var spin_speed := 1.7
@export var effect_color := Color(1.0, 0.82, 0.3, 1.0)

var _collected := false
var _base_y := 0.0
var _phase := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("collectibles")
	body_entered.connect(_on_body_entered)
	_base_y = position.y
	_phase = randf() * TAU
	spin_speed *= randf_range(0.85, 1.2)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	rotate_y(delta * spin_speed)
	position.y = _base_y + sin(_time * 2.2 + _phase) * bob_height


func _on_body_entered(body: Node3D) -> void:
	if _collected or not GameState.running:
		return
	if not body.is_in_group("player"):
		return
	_collect()


func _collect() -> void:
	_collected = true
	monitoring = false
	match item_type:
		"coin":
			GameState.add_coin()
		"crystal":
			GameState.add_crystal()
	Sfx.play(item_type, randf_range(0.97, 1.05))
	_spawn_burst()
	queue_free()


func _spawn_burst() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.32
	sphere.height = 0.64
	sphere.radial_segments = 12
	sphere.rings = 6
	effect.mesh = sphere

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = effect_color
	material.emission_enabled = true
	material.emission = effect_color
	material.emission_energy_multiplier = 2.0
	effect.material_override = material
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	parent_node.add_child(effect)
	effect.global_position = global_position
	effect.scale = Vector3.ONE * 0.35

	var tween := effect.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * 3.0, 0.45)
	tween.tween_property(effect, "transparency", 1.0, 0.45)
	tween.finished.connect(effect.queue_free)
