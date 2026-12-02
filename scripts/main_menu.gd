extends Control
## Menú principal: jugar, instrucciones, opciones y salir.

@onready var instructions_panel: Control = %InstructionsPanel
@onready var options_panel: Control = %OptionsPanel
@onready var volume_slider: HSlider = %VolumeSlider
@onready var sensitivity_slider: HSlider = %SensitivitySlider
@onready var graphics_option: OptionButton = %GraphicsOption
@onready var volume_value: Label = %VolumeValue
@onready var sensitivity_value: Label = %SensitivityValue
@onready var reduce_flashing_check: CheckButton = %ReduceFlashingCheck
@onready var reduce_shake_check: CheckButton = %ReduceShakeCheck


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	instructions_panel.hide()
	options_panel.hide()

	%PlayButton.pressed.connect(_on_play_pressed)
	%InstructionsButton.pressed.connect(_on_instructions_pressed)
	%OptionsButton.pressed.connect(_on_options_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)
	%InstructionsBack.pressed.connect(_close_panels)
	%OptionsBack.pressed.connect(_on_options_back)

	volume_slider.value = GameState.master_volume * 100.0
	sensitivity_slider.value = GameState.mouse_sensitivity * 100.0
	graphics_option.clear()
	graphics_option.add_item("Bajo")
	graphics_option.add_item("Medio")
	graphics_option.add_item("Alto")
	graphics_option.select(GameState.graphics_quality)
	reduce_flashing_check.button_pressed = GameState.reduce_flashing
	reduce_shake_check.button_pressed = GameState.reduce_shake

	volume_slider.value_changed.connect(_on_volume_changed)
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	graphics_option.item_selected.connect(_on_graphics_selected)
	reduce_flashing_check.toggled.connect(_on_reduce_flashing_toggled)
	reduce_shake_check.toggled.connect(_on_reduce_shake_toggled)

	_update_option_labels()
	Music.play_theme("menu", true, 0.8)
	%PlayButton.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if instructions_panel.visible or options_panel.visible:
			get_viewport().set_input_as_handled()
			_close_panels()


func _on_play_pressed() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _on_instructions_pressed() -> void:
	Sfx.play("click")
	options_panel.hide()
	instructions_panel.show()
	%InstructionsBack.grab_focus()


func _on_options_pressed() -> void:
	Sfx.play("click")
	instructions_panel.hide()
	options_panel.show()
	%OptionsBack.grab_focus()


func _on_quit_pressed() -> void:
	Sfx.play("click")
	GameState.save_settings()
	Sfx.shutdown()
	Music.shutdown()
	get_tree().quit()


func _close_panels() -> void:
	Sfx.play("click")
	instructions_panel.hide()
	options_panel.hide()
	%PlayButton.grab_focus()


func _on_options_back() -> void:
	Sfx.play("click")
	GameState.save_settings()
	options_panel.hide()
	%PlayButton.grab_focus()


func _on_volume_changed(value: float) -> void:
	GameState.master_volume = clampf(value / 100.0, 0.0, 1.0)
	GameState.apply_audio()
	_update_option_labels()


func _on_sensitivity_changed(value: float) -> void:
	GameState.mouse_sensitivity = clampf(value / 100.0, 0.05, 1.0)
	_update_option_labels()


func _on_graphics_selected(index: int) -> void:
	GameState.graphics_quality = clampi(index, 0, 2)
	GameState.save_settings()


func _on_reduce_flashing_toggled(enabled: bool) -> void:
	GameState.reduce_flashing = enabled
	GameState.save_settings()


func _on_reduce_shake_toggled(enabled: bool) -> void:
	GameState.reduce_shake = enabled
	GameState.save_settings()


func _update_option_labels() -> void:
	volume_value.text = "%d%%" % int(round(GameState.master_volume * 100.0))
	sensitivity_value.text = "%d%%" % int(round(GameState.mouse_sensitivity * 100.0))
