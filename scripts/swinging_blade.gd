extends "res://scripts/trap.gd"
## Cuchillo pendular: cruza el pasillo, avisa al aproximarse y empuja al jugador.

@export var chain_length := 2.0
@export var pivot_height := 2.9
@export var amplitude_deg := 62.0
@export var swing_speed := 2.0
@export var phase := 0.0
@export var danger_height := 1.7

var _pivot: Node3D
var _collision: CollisionShape3D
var _light: OmniLight3D
var _blade_material: StandardMaterial3D


func _build() -> void:
	damage_interval = 1.7
	knockback = 4.5

	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.25, 1.1)
	_collision = add_collision(box, Vector3(0, pivot_height - chain_length, 0))

	var stone := make_material(Color(0.24, 0.22, 0.2))
	var metal := make_material(Color(0.45, 0.43, 0.4), Color(0.2, 0.18, 0.15), 0.2)
	var gold := make_material(Color(0.78, 0.58, 0.22), Color(0.5, 0.3, 0.05), 0.5)
	_blade_material = make_material(Color(0.76, 0.79, 0.83), Color(0.45, 0.6, 0.9), 0.25)

	make_ring("FloorMark", Vector3(0, 0.16, 0), 0.95, 1.2,
			make_material(Color(0.2, 0.14, 0.12), Color(0.18, 0.1, 0.06), 0.25))

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_pivot.position = Vector3(0, pivot_height, 0)
	add_child(_pivot)

	make_cylinder("Mount", Vector3.ZERO, 0.2, 0.22, stone, _pivot)
	make_cylinder("Chain", Vector3(0, -chain_length * 0.5, 0), 0.04, chain_length, metal, _pivot)
	make_box("Guard", Vector3(0, -chain_length + 0.62, 0), Vector3(0.62, 0.1, 0.18), gold, _pivot)
	make_box("Blade", Vector3(0, -chain_length, 0), Vector3(0.18, 1.25, 0.75), _blade_material, _pivot)
	make_cylinder("Tip", Vector3(0, -chain_length - 0.62, 0), 0.11, 0.3, _blade_material, _pivot, 0.0)

	_light = OmniLight3D.new()
	_light.name = "BladeGlow"
	_light.position = Vector3(0, -chain_length, 0)
	_light.light_color = Color(0.6, 0.78, 1.0)
	_light.light_energy = 0.5
	_light.omni_range = 3.5
	_light.shadow_enabled = false
	_pivot.add_child(_light)


func _tick(_delta: float) -> void:
	var angle := sin(_time * swing_speed + phase) * deg_to_rad(amplitude_deg)
	if _pivot != null:
		_pivot.rotation.z = angle
	if _collision != null:
		_collision.position = Vector3(
				sin(angle) * chain_length,
				pivot_height - cos(angle) * chain_length,
				0.0
		)
		_collision.rotation.z = angle
		_active = _collision.position.y < danger_height
		var near := clampf((danger_height + 0.4 - _collision.position.y) / 0.9, 0.0, 1.0)
		if _blade_material != null:
			_blade_material.emission_energy_multiplier = lerp(0.25, 1.8, near)
		if _light != null:
			_light.light_energy = lerp(0.4, 2.6, near)


func _on_activate() -> void:
	Sfx.play_3d("trap_blade", global_position, randf_range(0.94, 1.08))


func _on_hit(_body: Node3D) -> void:
	Sfx.play_3d("trap_blade", global_position, 1.22)
