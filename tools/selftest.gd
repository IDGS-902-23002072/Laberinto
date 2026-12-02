extends Node

var _failures: Array[String] = []
var _checks := 0


func _ready() -> void:
	GameState.game_mode = GameState.MODE_CLASSIC
	await _run()


func _run() -> void:
	await _test_survival_state()
	await _test_gameplay()
	await _test_traps()
	await _test_haunt()
	await _test_menu()
	await _test_timeout()
	await _test_guardian_mode()
	for i in 30:
		await get_tree().process_frame
	print("SELFTEST: %d comprobaciones, %d fallos" % [_checks, _failures.size()])
	for failure in _failures:
		print("FALLO: ", failure)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _first_physical_key(action: String) -> Key:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return KEY_NONE
	var event := events[0]
	if event is InputEventKey:
		return event.physical_keycode
	return KEY_NONE


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _new_game() -> Node:
	var game: Node = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	for i in 8:
		await get_tree().physics_frame
	return game


func _test_survival_state() -> void:
	_check(GameState.MAX_STAMINA == 100.0, "El aguante máximo no está configurado")
	GameState.set_stamina(40.0)
	_check(is_equal_approx(GameState.stamina, 40.0), "El aguante no se actualiza")
	GameState.set_stamina(0.0, true)
	_check(GameState.stamina_exhausted, "El agotamiento no se activa")
	GameState.set_stamina(GameState.MAX_STAMINA, false)
	_check(not GameState.stamina_exhausted, "El agotamiento no se cura")
	GameState.set_guardian_alert(true)
	_check(GameState.guardian_alert, "La alerta del Guardián no se activa")
	GameState.set_guardian_alert(false)


func _test_gameplay() -> void:
	_check(InputMap.has_action("move_forward"), "Falta la acción move_forward")
	_check(InputMap.has_action("run"), "Falta la acción run")
	_check(InputMap.has_action("jump"), "Falta la acción jump")
	_check(InputMap.has_action("interact"), "Falta la acción interact")
	_check(InputMap.has_action("pause"), "Falta la acción pause")
	_check(_first_physical_key("move_forward") == KEY_W, "W no está asignada a move_forward")
	_check(_first_physical_key("run") == KEY_SHIFT, "Shift no está asignado a run")
	_check(_first_physical_key("jump") == KEY_SPACE, "Espacio no está asignado a jump")
	_check(_first_physical_key("interact") == KEY_E, "E no está asignada a interact")
	_check(_first_physical_key("pause") == KEY_ESCAPE, "Esc no está asignado a pause")

	var game: Node = await _new_game()
	var player: CharacterBody3D = game.get_node("Player")
	var door: Node3D = game.get_node("ExitDoor")
	var hud: CanvasLayer = game.get_node("HUD")
	var pause_menu: CanvasLayer = game.get_node("PauseMenu")
	var victory: CanvasLayer = game.get_node("Victory")
	var game_over: CanvasLayer = game.get_node("GameOver")
	var camera: Camera3D = game.get_node("CameraRig/SpringArm3D/Camera3D")

	_check(camera.current, "La cámara no está activa")
	_check(camera.global_position.distance_to(player.global_position) > 2.0, "La cámara no está en tercera persona")
	_check(hud.get_node("%LivesDisplay") != null, "No existe el indicador de vidas")

	var start_position := player.global_position
	Input.action_press("move_forward")
	for i in 24:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	_check(player.global_position.distance_to(start_position) > 0.5, "El jugador no se mueve hacia adelante")

	var coin := game.get_node("Collectibles/Coin_0")
	coin._collect()
	await get_tree().process_frame
	_check(GameState.coins == 1, "La moneda no incrementa el contador")
	_check(GameState.score == 10, "La moneda no suma 10 puntos")

	var crystal := game.get_node("Collectibles/Crystal_0")
	crystal._collect()
	await get_tree().process_frame
	_check(GameState.crystals == 1, "El cristal no incrementa el contador")
	_check(GameState.score == 60, "El cristal no suma 50 puntos")

	# Puerta bloqueada sin llave
	door._try_open()
	await get_tree().process_frame
	_check(not door.is_open, "La puerta se abrió sin llave")

	var key := game.get_node("Collectibles/Key")
	key._on_body_entered(player)
	await get_tree().process_frame
	_check(GameState.has_key, "La llave no se recoge")
	_check(GameState.score == 160, "La llave no suma 100 puntos")

	# Daño e invulnerabilidad
	var lives_before := GameState.lives
	player.take_damage()
	player.take_damage()
	await get_tree().process_frame
	_check(GameState.lives == lives_before - 1, "El daño no descuenta exactamente una vida")

	# Pausa
	game._pause_game()
	_check(get_tree().paused, "El árbol no se pausa")
	_check(pause_menu.visible, "El menú de pausa no se muestra")
	game._resume_game()
	_check(not get_tree().paused, "El juego no se reanuda")

	# Abrir puerta y ganar
	door._try_open()
	await get_tree().process_frame
	_check(door.is_open, "La puerta no se abre con la llave")
	door._on_exit_body_entered(player)
	await get_tree().process_frame
	_check(not GameState.running, "La partida no termina al cruzar la puerta")
	_check(victory.visible, "La pantalla de victoria no se muestra")
	_check(not game_over.visible, "La pantalla de derrota aparece en la victoria")
	_check(GameState.score >= 410, "La puntuación final no incluye la salida")

	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_traps() -> void:
	GameState.game_mode = GameState.MODE_CLASSIC
	GameState.reset_run()
	var game: Node = await _new_game()
	_check(game.get_node_or_null("Guardian") == null, "El modo Clásico no debe crear al Guardián")

	var traps: Node = game.get_node("Traps")
	_check(traps != null, "No existe el contenedor de trampas dinámicas")
	_check(traps.get_child_count() == 9, "Deben existir 9 trampas dinámicas")
	var timed: Node = traps.get_node("TimedSpikes_0")
	var blade: Node = traps.get_node("SwingingBlade_0")
	var beam: Node = traps.get_node("PulseBeam_0")
	_check(str(timed.get("trap_label")) == "Pinchos pulsantes", "Etiqueta de pinchos incorrecta")
	_check(str(blade.get("trap_label")) == "Cuchillo oscilante", "Etiqueta de cuchillo incorrecta")
	_check(str(beam.get("trap_label")) == "Rayo centinela", "Etiqueta de rayo incorrecta")
	_check(timed.has_signal("trap_hit"), "Los pinchos no emiten trap_hit")
	_check(blade.has_signal("trap_hit"), "El cuchillo no emite trap_hit")
	_check(beam.has_signal("trap_hit"), "El rayo no emite trap_hit")

	var warn_time := float(timed.get("warning_duration"))
	var active_time := float(timed.get("active_duration"))
	timed.set("phase", 0.0)
	timed.set("_time", warn_time + 0.1)
	timed.call("_tick", 0.0)
	_check(bool(timed.call("is_active")), "Los pinchos no se activan después del aviso")
	timed.set("_time", warn_time + active_time + 0.1)
	timed.call("_tick", 0.0)
	_check(not bool(timed.call("is_active")), "Los pinchos no se retraen")

	var beam_warn := float(beam.get("warning_duration"))
	beam.set("phase", 0.0)
	beam.set("_time", beam_warn + 0.1)
	beam.call("_tick", 0.0)
	_check(bool(beam.call("is_active")), "El rayo no dispara después de la telegrafía")

	var lives_before := GameState.lives
	var received: Array = []
	beam.connect("trap_hit", func(_trap): received.append(true))
	beam.trigger_damage(game.get_node("Player"))
	_check(GameState.lives == lives_before - 1, "El rayo activo no quita una vida")
	_check(received.size() == 1, "trap_hit no se emite al recibir daño")

	var blade_speed := float(blade.get("swing_speed"))
	blade.set("phase", 0.0)
	blade.set("_time", 0.0)
	blade.call("_tick", 0.0)
	_check(bool(blade.call("is_active")), "El cuchillo no es peligroso en el centro del arco")
	blade.set("_time", PI / (2.0 * blade_speed))
	blade.call("_tick", 0.0)
	_check(not bool(blade.call("is_active")), "El cuchillo debería estar fuera de la zona peligrosa en el extremo")

	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_haunt() -> void:
	GameState.game_mode = GameState.MODE_CLASSIC
	GameState.reset_run()
	var game: Node = await _new_game()
	var manager: Node = game.get_node("HauntManager")
	var hud: CanvasLayer = game.get_node("HUD")
	_check(manager != null, "No existe el gestor de eventos sobrenaturales")
	_check(manager.has_method("setup"), "El gestor de eventos no está configurado")

	manager.call("_apply_darkness", 1.0)
	await get_tree().process_frame
	_check(hud.get_node("%DarkOverlay").color.a > 0.5, "El apagón no oscurece la pantalla")
	var torch_light: Light3D = game.get_node("Navigation/Maze/Decor/Torches/Torch_0/Light")
	_check(torch_light.light_energy < 0.5, "Las antorchas no se apagan")
	manager.call("finish")
	await get_tree().process_frame
	_check(is_equal_approx(hud.get_node("%DarkOverlay").color.a, 0.0), "La luz no vuelve tras el evento")

	manager.call("trigger_blackout")
	_check(int(manager.get("_state")) == 1, "trigger_blackout no inicia el aviso")
	manager.call("trigger_apparition")
	await get_tree().process_frame
	var ghosts := get_tree().get_nodes_in_group("apparition")
	_check(ghosts.size() == 1, "No aparece la sombra")
	var lives_before := GameState.lives
	ghosts[0].call("scare")
	_check(GameState.lives == lives_before - 1, "La sombra no quita una vida al alcanzarte")

	manager.call("finish")
	await get_tree().process_frame
	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _test_guardian_mode() -> void:
	GameState.game_mode = GameState.MODE_GUARDIAN
	GameState.reset_run()
	var game: Node = await _new_game()
	var guardian: Node = game.get_node("Guardian")
	var nav: NavigationRegion3D = game.get_node("Navigation")
	var hud: CanvasLayer = game.get_node("HUD")
	_check(guardian != null, "El modo Ruinas Vivas no crea al Guardián")
	_check(guardian.is_in_group("guardian"), "El Guardián no pertenece al grupo guardian")
	_check(guardian.has_method("on_noise"), "El Guardián no reacciona al ruido")
	_check(nav.navigation_mesh != null, "La región de navegación no tiene malla")
	_check(hud.get_node("%SurvivalPanel").visible, "El HUD de supervivencia no se muestra")
	game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.game_mode = GameState.MODE_CLASSIC


func _test_menu() -> void:
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	_check(menu.get_node("%PlayButton") != null, "El menú no tiene botón Jugar")
	_check(menu.get_node("%InstructionsButton") != null, "El menú no tiene botón Instrucciones")
	_check(menu.get_node("%OptionsButton") != null, "El menú no tiene botón Opciones")
	_check(menu.get_node("%QuitButton") != null, "El menú no tiene botón Salir")
	var old_volume := GameState.master_volume
	var old_sens := GameState.mouse_sensitivity
	menu._on_volume_changed(50.0)
	menu._on_sensitivity_changed(60.0)
	menu._on_graphics_selected(1)
	_check(absf(GameState.master_volume - 0.5) < 0.01, "El volumen no se aplica desde opciones")
	_check(absf(GameState.mouse_sensitivity - 0.6) < 0.01, "La sensibilidad no se aplica desde opciones")
	_check(GameState.graphics_quality == 1, "La calidad gráfica no se aplica desde opciones")
	GameState.master_volume = old_volume
	GameState.mouse_sensitivity = old_sens
	GameState.graphics_quality = 2
	GameState.apply_audio()
	menu.queue_free()
	await get_tree().process_frame


func _test_timeout() -> void:
	GameState.reset_run()
	var game: Node = await _new_game()
	var game_over: CanvasLayer = game.get_node("GameOver")
	_check(GameState.running, "La nueva partida no inicia activa")
	GameState.time_left = 0.05
	for i in 12:
		await get_tree().process_frame
	_check(not GameState.running, "El temporizador no termina la partida al llegar a cero")
	_check(game_over.visible, "La pantalla de derrota no se muestra al agotarse el tiempo")
	game.queue_free()
	await get_tree().process_frame
