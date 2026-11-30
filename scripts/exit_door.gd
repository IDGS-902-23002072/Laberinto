extends Node3D
## Puerta de salida: cerrada hasta que Alex consiga la llave. Se abre con E.

signal exit_reached
signal prompt_requested(text: String)
signal prompt_hidden

@onready var left_panel: Node3D = $Panels/LeftPanel
@onready var right_panel: Node3D = $Panels/RightPanel
@onready var door_collision: StaticBody3D = $DoorCollision
@onready var interaction_area: Area3D = $InteractionArea
@onready var exit_area: Area3D = $ExitArea
@onready var door_light: OmniLight3D = $DoorLight
@onready var rune_left: MeshInstance3D = $Panels/LeftPanel/Rune
@onready var rune_right: MeshInstance3D = $Panels/RightPanel/Rune

var is_open := false
var _player_near := false


func _ready() -> void:
	add_to_group("exit_door")
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)
	exit_area.body_entered.connect(_on_exit_body_entered)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open and _player_near and GameState.running and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_try_open()


func _on_interaction_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_near = true
	if is_open:
		prompt_requested.emit("Cruza la puerta para escapar")
	else:
		prompt_requested.emit("Pulsa  E  para abrir la puerta")


func _on_interaction_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player_near = false
	prompt_hidden.emit()


func _on_exit_body_entered(body: Node3D) -> void:
	if is_open and GameState.running and body.is_in_group("player"):
		exit_reached.emit()


func _try_open() -> void:
	if is_open:
		return
	if not GameState.has_key:
		Sfx.play("prompt")
		GameState.message_requested.emit("La puerta está sellada. Necesitas la llave del laberinto.", Color(1.0, 0.42, 0.32))
		return

	is_open = true
	prompt_hidden.emit()
	Sfx.play("door")
	GameState.message_requested.emit("¡La puerta se abre! Cruza para escapar.", Color(0.55, 1.0, 0.7))
	door_collision.set_deferred("collision_layer", 0)
	door_collision.set_deferred("collision_mask", 0)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(left_panel, "position:x", left_panel.position.x - 1.75, 1.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(right_panel, "position:x", right_panel.position.x + 1.75, 1.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(door_light, "light_color", Color(0.4, 1.0, 0.6), 1.2)
	tween.tween_property(door_light, "light_energy", 2.6, 1.2)
	tween.tween_property(rune_left, "transparency", 1.0, 1.0)
	tween.tween_property(rune_right, "transparency", 1.0, 1.0)
