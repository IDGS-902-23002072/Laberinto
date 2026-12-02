extends "res://scripts/trap.gd"
## Pinchos que avisan con una runa ámbar, suben y vuelven a retraerse.

const STATE_REST := 0
const STATE_WARN := 1
const STATE_ACTIVE := 2

@export var cycle := 4.6
@export var warning_duration := 1.0
@export var active_duration := 1.3
@export var phase := 0.0
@export var rest_color := Color(0.32, 0.12, 0.1)
@export var warn_color := Color(1.0, 0.68, 0.16)
@export var active_color := Color(1.0, 0.16, 0.1)

var _spikes: Node3D
var _rune_material: StandardMaterial3D
var _light: OmniLight3D
var _state := -1


func _build() -> void:
	damage_interval = 1.6
	knockback = 2.4
	make_collision(1.45, 1.55, 0.78)

	var stone := make_material(Color(0.22, 0.2, 0.18))
	var metal := make_material(Color(0.5, 0.48, 0.45), Color(0.3, 0.25, 0.2), 0.25)
	var rune := make_material(rest_color, rest_color, 0.4)
	_rune_material = rune

	make_cylinder("Base", Vector3(0, 0.1, 0), 1.55, 0.2, stone, self, 1.45)
	make_ring("Rune", Vector3(0, 0.22, 0), 1.14, 1.4, rune)

	_spikes = Node3D.new()
	_spikes.name = "Spikes"
	add_child(_spikes)
	make_cylinder("CenterSpike", Vector3(0, 0.72, 0), 0.24, 1.4, metal, _spikes, 0.0)
	make_cylinder("Spike1", Vector3(0.8, 0.48, 0), 0.19, 0.95, metal, _spikes, 0.0)
	make_cylinder("Spike2", Vector3(0.4, 0.48, 0.7), 0.19, 0.95, metal, _spikes, 0.0)
	make_cylinder("Spike3", Vector3(-0.4, 0.48, 0.7), 0.19, 0.95, metal, _spikes, 0.0)
	make_cylinder("Spike4", Vector3(-0.8, 0.48, 0), 0.19, 0.95, metal, _spikes, 0.0)
	make_cylinder("Spike5", Vector3(-0.4, 0.48, -0.7), 0.19, 0.95, metal, _spikes, 0.0)
	make_cylinder("Spike6", Vector3(0.4, 0.48, -0.7), 0.19, 0.95, metal, _spikes, 0.0)

	_light = OmniLight3D.new()
	_light.name = "WarningLight"
	_light.position = Vector3(0, 1.1, 0)
	_light.light_color = rest_color
	_light.light_energy = 0.5
	_light.omni_range = 4.0
	_light.shadow_enabled = false
	add_child(_light)


func _tick(_delta: float) -> void:
	var t := fposmod(_time + phase, cycle)
	var next_state := STATE_REST
	if t < warning_duration:
		next_state = STATE_WARN
	elif t < warning_duration + active_duration:
		next_state = STATE_ACTIVE

	var changed := next_state != _state
	_state = next_state
	_active = next_state == STATE_ACTIVE

	match next_state:
		STATE_WARN:
			_set_visual(0.62, warn_color, 1.6)
			if changed:
				Sfx.play_3d("trap_warn", global_position)
		STATE_ACTIVE:
			_set_visual(1.0, active_color, 3.0)
		_:
			_set_visual(0.0, rest_color, 0.4)


func _on_activate() -> void:
	Sfx.play_3d("trap_spike", global_position, randf_range(0.92, 1.04))


func _set_visual(raise: float, color: Color, energy: float) -> void:
	if _spikes != null:
		_spikes.position.y = lerp(-1.5, 0.0, raise)
	if _rune_material != null:
		_rune_material.albedo_color = color
		_rune_material.emission = color
		_rune_material.emission_energy_multiplier = energy
	if _light != null:
		_light.light_color = color
		_light.light_energy = 0.35 + energy * 0.3
