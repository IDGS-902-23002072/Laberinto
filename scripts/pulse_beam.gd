extends "res://scripts/trap.gd"
## Rayo centinela: telegrafía ámbar, descarga roja y reposo. La rotación Y
## de la instancia decide si el rayo va al este, oeste, norte o sur.

const STATE_REST := 0
const STATE_WARN := 1
const STATE_ACTIVE := 2

@export var beam_length := 4.0
@export var beam_height := 0.85
@export var cycle := 5.2
@export var warning_duration := 1.2
@export var active_duration := 0.9
@export var phase := 0.0
@export var rest_color := Color(0.3, 0.12, 0.1)
@export var warn_color := Color(1.0, 0.6, 0.14)
@export var active_color := Color(1.0, 0.1, 0.06)

var _warn_mesh: MeshInstance3D
var _hot_mesh: MeshInstance3D
var _rune_material: StandardMaterial3D
var _light: OmniLight3D
var _state := -1


func _build() -> void:
	damage_interval = 1.4
	knockback = 3.5

	var shape := BoxShape3D.new()
	shape.size = Vector3(beam_length, 0.62, 0.62)
	add_collision(shape, Vector3(beam_length * 0.5, beam_height, 0.0))

	var stone := make_material(Color(0.24, 0.22, 0.2))
	_rune_material = make_material(rest_color, rest_color, 0.3)
	var warn_material := make_material(warn_color, warn_color, 1.6)
	var hot_material := make_material(active_color, active_color, 4.0)

	make_cylinder("Emitter", Vector3(0, beam_height * 0.5, 0), 0.38, beam_height, stone)
	make_cylinder("Receiver", Vector3(beam_length, beam_height * 0.5, 0), 0.32, beam_height, stone)
	make_ring("EmitterRune", Vector3(0, beam_height + 0.02, 0), 0.25, 0.4, _rune_material)

	_warn_mesh = make_box("WarningLine", Vector3(beam_length * 0.5, beam_height, 0),
			Vector3(beam_length, 0.07, 0.07), warn_material)
	_hot_mesh = make_box("Beam", Vector3(beam_length * 0.5, beam_height, 0),
			Vector3(beam_length, 0.3, 0.3), hot_material)
	_warn_mesh.visible = false
	_hot_mesh.visible = false

	_light = OmniLight3D.new()
	_light.name = "BeamLight"
	_light.position = Vector3(beam_length * 0.5, beam_height, 0)
	_light.light_color = rest_color
	_light.light_energy = 0.2
	_light.omni_range = 6.5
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
			_set_visual(true, false, warn_color, 1.8, 1.3)
			if changed:
				Sfx.play_3d("trap_warn", _beam_center(), 1.12)
		STATE_ACTIVE:
			_set_visual(false, true, active_color, 3.2, 3.4)
		_:
			_set_visual(false, false, rest_color, 0.25, 0.2)

	if _hot_mesh != null and _hot_mesh.visible:
		var pulse := 1.0 + sin(_time * 17.0) * 0.05
		_hot_mesh.scale.x = pulse


func _on_activate() -> void:
	Sfx.play_3d("trap_beam", _beam_center(), randf_range(0.96, 1.05))


func _on_hit(_body: Node3D) -> void:
	Sfx.play_3d("trap_beam", _beam_center(), 1.2)


func _set_visual(show_warn: bool, show_beam: bool, color: Color, energy: float, light_energy: float) -> void:
	if _warn_mesh != null:
		_warn_mesh.visible = show_warn
	if _hot_mesh != null:
		_hot_mesh.visible = show_beam
	if _rune_material != null:
		_rune_material.albedo_color = color
		_rune_material.emission = color
		_rune_material.emission_energy_multiplier = energy
	if _light != null:
		_light.light_color = color
		_light.light_energy = light_energy


func _beam_center() -> Vector3:
	var center := global_position + global_transform.basis.x * (beam_length * 0.5)
	center.y += beam_height
	return center
