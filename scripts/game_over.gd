extends CanvasLayer
## Pantalla de derrota con motivo y estadísticas de la partida.

signal restart_requested
signal menu_requested

@onready var reason_label: Label = %ReasonLabel
@onready var stats_label: Label = %StatsLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	%RetryButton.pressed.connect(_on_retry)
	%MenuButton.pressed.connect(_on_menu)


func show_result(reason: String) -> void:
	match reason:
		"tiempo":
			reason_label.text = "El tiempo se ha agotado y las ruinas se cierran..."
		_:
			reason_label.text = "Te has quedado sin vidas dentro del laberinto..."
	stats_label.text = "Puntuación: %d\nOrbes: %d / %d     Cristales: %d     Fantasmas: %d" % [
		GameState.score, GameState.orbs, GameState.orbs_total,
		GameState.crystals, GameState.ghosts_eaten
	]
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%RetryButton.grab_focus()


func _on_retry() -> void:
	Sfx.play("click")
	restart_requested.emit()


func _on_menu() -> void:
	Sfx.play("click")
	menu_requested.emit()
