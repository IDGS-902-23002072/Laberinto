extends Node3D
## Orquestador del nivel: temporizador, conexión de eventos, pausa,
## puntuación final y pantallas de victoria/derrota.

@onready var player: CharacterBody3D = $Player
@onready var camera_rig: Node3D = $CameraRig
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var game_over_screen: CanvasLayer = $GameOver
@onready var victory_screen: CanvasLayer = $Victory
@onready var exit_door: Node3D = $ExitDoor
@onready var sun: DirectionalLight3D = $Sun
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var navigation: NavigationRegion3D = $Navigation
@onready var guardian: CharacterBody3D = $Guardian
@onready var sanctuaries: Node3D = $Sanctuaries
@onready var haunt_manager: Node = $HauntManager

var _heartbeat_timer := 0.0


func _ready() -> void:
	GameState.reset_run()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	player.camera_rig = camera_rig
	camera_rig.target = player
	camera_rig.snap_to_target()
	haunt_manager.call("setup", player, hud, camera_rig, $Navigation/Maze, world_environment)

	player.damaged.connect(_on_player_damaged)
	player.jumped.connect(_on_player_jumped)
	exit_door.exit_reached.connect(_on_exit_reached)
	exit_door.prompt_requested.connect(hud.show_prompt)
	exit_door.prompt_hidden.connect(hud.hide_prompt)

	pause_menu.resume_requested.connect(_resume_game)
	pause_menu.restart_requested.connect(_restart_game)
	pause_menu.menu_requested.connect(_go_to_main_menu)
	game_over_screen.restart_requested.connect(_restart_game)
	game_over_screen.menu_requested.connect(_go_to_main_menu)
	victory_screen.restart_requested.connect(_restart_game)
	victory_screen.menu_requested.connect(_go_to_main_menu)

	GameState.run_ended.connect(_on_run_ended)
	GameState.key_changed.connect(_on_key_changed)
	for trap in get_tree().get_nodes_in_group("traps"):
		if trap.has_signal("trap_hit"):
			trap.connect("trap_hit", Callable(self, "_on_trap_hit"))

	_apply_graphics_settings()
	_setup_survival_mode()
	hud.set_objective("Encuentra la llave, esquiva las trampas y escapa")
	if GameState.is_guardian_mode():
		hud.set_objective("Encuentra la llave, evita al Guardián y escapa")
	hud.show_message("Alex despierta atrapado: pinchos, cuchillos y rayos vigilan las ruinas. Las luces fallan... busca la llave.", Color(0.95, 0.86, 0.62))
	Sfx.play("start")


func _process(delta: float) -> void:
	if not GameState.running:
		return
	_update_danger(delta)
	GameState.time_left -= delta
	if GameState.time_left <= 0.0:
		GameState.set_time(0.0)
		GameState.end_run(false, "tiempo")
	else:
		GameState.set_time(GameState.time_left)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameState.running:
			_toggle_pause()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed:
		if GameState.running and not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _toggle_pause() -> void:
	if get_tree().paused:
		_resume_game()
	else:
		_pause_game()


func _pause_game() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_menu.open()


func _resume_game() -> void:
	get_tree().paused = false
	pause_menu.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart_game() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


func _go_to_main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_player_damaged() -> void:
	hud.flash_damage()
	hud.show_message("¡Has recibido daño! Mantén la distancia de las trampas.", Color(1.0, 0.4, 0.32))
	Sfx.play("damage")


func _on_trap_hit(trap: Node) -> void:
	var label := "una trampa"
	if trap != null:
		label = str(trap.get("trap_label"))
	hud.show_message("¡%s te ha alcanzado!" % label, Color(1.0, 0.42, 0.3))


func _on_player_jumped() -> void:
	pass


func _on_key_changed(has_key: bool) -> void:
	if has_key:
		hud.set_objective("¡Llave encontrada! Busca la puerta de salida")
		hud.show_message("La llave antigua brilla en tus manos. La salida te espera.", Color(1.0, 0.82, 0.35))


func _on_exit_reached() -> void:
	if not GameState.running:
		return
	var bonus := int(GameState.time_left) * 2
	GameState.time_bonus = bonus
	GameState.add_score(GameState.SCORE_EXIT + bonus)
	GameState.message_requested.emit("¡Has escapado del Laberinto Perdido!", Color(0.55, 1.0, 0.7))
	GameState.end_run(true, "salida")


func _on_run_ended(won: bool, reason: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide_prompt()
	hud.set_danger(0.0)
	hud.set_darkness(0.0)
	haunt_manager.call("finish")
	get_tree().paused = false
	if won:
		Sfx.play("victory")
		victory_screen.show_result()
	else:
		Sfx.play("defeat")
		game_over_screen.show_result(reason)


func _setup_survival_mode() -> void:
	if not GameState.is_guardian_mode():
		guardian.set_physics_process(false)
		guardian.queue_free()
		sanctuaries.queue_free()
		hud.set_survival_ui_visible(false)
		return

	guardian.set_patrol_points($PatrolPoints.get_children())
	guardian.chase_started.connect(_on_guardian_chase_started)
	player.noise_emitted.connect(guardian.on_noise)
	for sanctuary in sanctuaries.get_children():
		if sanctuary.has_signal("life_restored"):
			sanctuary.life_restored.connect(_on_life_restored)


func _update_danger(delta: float) -> void:
	if guardian == null or not is_instance_valid(guardian):
		hud.set_danger(0.0)
		return
	var distance := guardian.global_position.distance_to(player.global_position)
	var danger := clampf(1.0 - (distance - 3.0) / 9.0, 0.0, 1.0)
	hud.set_danger(danger)
	_heartbeat_timer -= delta
	if danger > 0.55 and _heartbeat_timer <= 0.0:
		_heartbeat_timer = 0.9 - danger * 0.4
		Sfx.play("heartbeat")


func _on_guardian_chase_started() -> void:
	hud.show_message("¡El Guardián te ha visto! Huye o busca un brasero refugio.", Color(1.0, 0.35, 0.28))


func _on_life_restored() -> void:
	if guardian != null and is_instance_valid(guardian) and guardian.has_method("reset_aggro"):
		guardian.reset_aggro()


func _apply_graphics_settings() -> void:
	var env := world_environment.environment
	if env == null:
		return
	var quality := clampi(GameState.graphics_quality, 0, 2)
	match quality:
		0:
			sun.shadow_enabled = false
			env.glow_enabled = false
			env.ssao_enabled = false
			env.fog_enabled = false
		1:
			sun.shadow_enabled = true
			env.glow_enabled = true
			env.ssao_enabled = false
			env.fog_enabled = true
		_:
			sun.shadow_enabled = true
			env.glow_enabled = true
			env.ssao_enabled = true
			env.fog_enabled = true
