extends CanvasLayer
## Pantalla de victoria con puntuación final, tiempo, coleccionables y bonus.

signal restart_requested
signal menu_requested

@onready var score_label: Label = %FinalScoreLabel
@onready var stats_label: Label = %StatsLabel
@onready var bonus_label: Label = %BonusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	%AgainButton.pressed.connect(_on_again)
	%MenuButton.pressed.connect(_on_menu)


func show_result() -> void:
	var total := maxi(int(ceil(GameState.time_left)), 0)
	var minutes := total / 60
	var seconds := total % 60
	score_label.text = "PUNTUACIÓN FINAL: %d" % GameState.score
	stats_label.text = "Tiempo restante: %02d:%02d\nOrbes: %d / %d     Cristales: %d     Fantasmas: %d     Llave: %s" % [
		minutes, seconds, GameState.orbs, GameState.orbs_total,
		GameState.crystals, GameState.ghosts_eaten,
		"ENCONTRADA" if GameState.has_key else "PENDIENTE"
	]
	bonus_label.text = "Bonus por tiempo: +%d   ·   Bonus de salida: +%d" % [
		GameState.time_bonus, GameState.SCORE_EXIT
	]
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%AgainButton.grab_focus()


func _on_again() -> void:
	Sfx.play("click")
	restart_requested.emit()


func _on_menu() -> void:
	Sfx.play("click")
	menu_requested.emit()
