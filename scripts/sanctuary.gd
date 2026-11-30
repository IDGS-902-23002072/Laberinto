extends Area3D
## Brasero convertido en refugio: devuelve una vida una sola vez por partida
## y hace que el Guardián pierda el rastro del jugador.

signal life_restored

@export var used := false

@onready var light: OmniLight3D = $Light
@onready var flame: MeshInstance3D = $Flame


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_set_visual()


func _on_body_entered(body: Node3D) -> void:
	if used or not GameState.running or not body.is_in_group("player"):
		return
	if GameState.lives >= GameState.STARTING_LIVES:
		GameState.message_requested.emit("El brasero arde con fuerza: aún no tienes heridas que curar.", Color(1.0, 0.82, 0.45))
		return

	used = true
	GameState.restore_life()
	Sfx.play("sanctuary")
	GameState.message_requested.emit("El brasero te devuelve una vida. El Guardián pierde tu rastro.", Color(1.0, 0.72, 0.35))
	_set_visual()
	life_restored.emit()


func _set_visual() -> void:
	if light != null:
		light.light_color = Color(0.4, 0.75, 1.0) if used else Color(1.0, 0.62, 0.28)
		light.light_energy = 0.7 if used else 1.8
	if flame != null:
		flame.scale = Vector3.ONE * (0.8 if used else 1.0)
