extends CanvasLayer
## Menú de pausa. Se procesa incluso con el árbol de escena pausado.

signal resume_requested
signal restart_requested
signal menu_requested


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	%ResumeButton.pressed.connect(_on_resume)
	%RestartButton.pressed.connect(_on_restart)
	%MenuButton.pressed.connect(_on_menu)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func open() -> void:
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%ResumeButton.grab_focus()


func close() -> void:
	hide()


func _on_resume() -> void:
	Sfx.play("click")
	resume_requested.emit()


func _on_restart() -> void:
	Sfx.play("click")
	restart_requested.emit()


func _on_menu() -> void:
	Sfx.play("click")
	menu_requested.emit()
