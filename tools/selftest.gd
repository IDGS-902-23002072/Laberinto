extends Node
## Autotest headless del rediseño: comprueba estado global, efectos, audio,
## entradas, escenas, HUD, cámara, orbes, fantasmas, llave y eventos.

var _failures: Array[String] = []
var _checks := 0


func _ready() -> void:
	await _run()
	print("SELFTEST: %d comprobaciones, %d fallos" % [_checks, _failures.size()])
	for failure in _failures:
		print("FALLO: ", failure)
	# Detener el audio antes de salir evita reproducciones pendientes al cerrar.
	Sfx.shutdown()
	Music.shutdown()
	for i in 20:
		await get_tree().process_frame
	get_tree().quit(0 if _failures.is_empty() else 1)


func _run() -> void:
	await _test_state()
	await _test_effects()
	await _test_audio()
	await _test_input()
	await _test_menu()
	await _test_game_scene()
	for i in 12:
		await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _test_state() -> void:
	GameState.reset_run()
	_check(GameState.STARTING_TIME == 420.0, "El tiempo inicial no es 420 s")
	_check(GameState.ORBS_TOTAL == 150, "El total de orbes no es 150")
	_check(GameState.KEY_ORB_REQUIRED == 40, "La llave no se desbloquea a los 40 orbes")
	_check(GameState.MAX_STAMINA == 100.0, "La energía máxima no es 100")
	_check(GameState.POWER_DURATION == 8.0, "El poder no dura 8 s")
	_check(not GameState.has_key and not GameState.key_available, "La partida empieza con llave")

	GameState.orbs = 39
	GameState.key_available = false
	GameState.add_orb()
	_check(GameState.orbs == 40, "El orbe 40 no incrementa el contador")
	_check(GameState.key_available, "La llave no se activa al llegar a 40 orbes")

	var score_before := GameState.score
	GameState.add_crystal()
	_check(GameState.crystals == 1, "El cristal no incrementa el contador")
	_check(GameState.score == score_before + GameState.SCORE_CRYSTAL, "El cristal no suma puntos")

	var ghosts_before := GameState.ghosts_eaten
	var ghost_score_before := GameState.score
	GameState.add_ghost_score()
	_check(GameState.ghosts_eaten == ghosts_before + 1, "El fantasma comido no suma estadística")
	_check(GameState.score == ghost_score_before + GameState.SCORE_GHOST, "El fantasma no suma puntos")

	GameState.give_key()
	_check(GameState.has_key, "La llave no se entrega")

	var lives := GameState.lives
	GameState.drain_stamina(40.0)
	_check(GameState.stamina < GameState.MAX_STAMINA, "La energía no se drena")
	_check(GameState.lives == lives, "Drenar energía quita vidas")
	GameState.set_stamina(GameState.MAX_STAMINA)


func _test_effects() -> void:
	EffectManager.clear_all()
	_check(EffectManager.get_active().is_empty(), "EffectManager no empieza vacío")
	EffectManager.apply("power", 8.0)
	_check(EffectManager.has("power"), "El poder no se aplica")
	EffectManager.apply("power", 8.0)
	_check(EffectManager.remaining("power") > 7.0, "El poder no reinicia su duración")
	EffectManager.apply("fog", 10.0)
	EffectManager.apply("storm", 10.0)
	_check(EffectManager.get_active().size() == 2, "No se respeta el máximo de 2 efectos")
	_check(not EffectManager.has("power"), "El efecto más antiguo no se sustituye")
	_check(EffectManager.has("fog") and EffectManager.has("storm"), "Los efectos nuevos no entran")
	EffectManager.clear_all()
	_check(EffectManager.get_active().is_empty(), "clear_all deja efectos activos")


func _test_audio() -> void:
	_check(AudioServer.get_bus_index("Music") >= 0, "No existe el bus Music")
	_check(AudioServer.get_bus_index("SFX") >= 0, "No existe el bus SFX")
	_check(Sfx.volume_db_for("trap_spike", 0.0) <= -10.0, "Los pinchos suenan demasiado fuerte")
	_check(Sfx.volume_db_for("trap_beam", 0.0) <= -10.0, "El rayo suena demasiado fuerte")
	_check(Sfx.volume_db_for("ghost_scare", 0.0) <= -10.0, "El golpe del fantasma suena demasiado fuerte")
	var themes := Music.get_themes()
	for theme in ["menu", "explore", "chase", "power", "event", "victory", "defeat"]:
		_check(themes.has(theme), "Falta el tema musical: %s" % theme)
	_check(Music.has_theme("explore"), "Music no reconoce el tema de exploración")
	Music.play_theme("event", true, 0.05)
	Music.play_theme("explore", false, 0.05)
	_check(Music.current_theme() == "event", "La música de menor prioridad sustituye a la de evento")
	Music.play_theme("explore", true, 0.05)
	_check(Music.current_theme() == "explore", "La música no respeta el cambio forzado")


func _test_input() -> void:
	_check(InputMap.has_action("toggle_camera"), "Falta la acción toggle_camera")
	_check(InputMap.has_action("toggle_lantern"), "Falta la acción toggle_lantern")
	_check(_first_physical_key("toggle_camera") == KEY_V, "La cámara no está en V")
	_check(_first_physical_key("toggle_lantern") == KEY_F, "La linterna no está en F")
	_check(_first_physical_key("interact") == KEY_E, "La interacción no está en E")


func _first_physical_key(action: String) -> Key:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return KEY_NONE
	var event := events[0]
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode
	return KEY_NONE


func _test_menu() -> void:
	var packed := load("res://scenes/main_menu.tscn") as PackedScene
	_check(packed != null, "No se puede cargar el menú principal")
	if packed == null:
		return
	var menu := packed.instantiate()
	add_child(menu)
	await get_tree().process_frame
	_check(menu.get_node_or_null("OptionsPanel/VBox/ModeOption") == null, "El menú aún tiene selector de modo")
	_check(menu.get_node_or_null("OptionsPanel/VBox/ReduceFlashingCheck") != null, "Falta la opción de reducir destellos")
	_check(menu.get_node_or_null("OptionsPanel/VBox/ReduceShakeCheck") != null, "Falta la opción de reducir temblores")
	_check(menu.get_node_or_null("InstructionsPanel/VBox/ObjectiveText") != null, "Faltan las instrucciones")
	menu.queue_free()
	await get_tree().process_frame


func _test_game_scene() -> void:
	var packed := load("res://scenes/game.tscn") as PackedScene
	_check(packed != null, "No se puede cargar la escena de juego")
	if packed == null:
		return
	var game := packed.instantiate()
	add_child(game)
	for i in 8:
		await get_tree().process_frame

	_check(GameState.running, "La partida no arranca en ejecución")
	_check(game.get_node_or_null("OrbField") != null, "Falta OrbField")
	_check(game.get_node_or_null("GhostDirector") != null, "Falta GhostDirector")
	_check(game.get_node_or_null("Atmosphere") != null, "Falta Atmosphere")
	_check(game.get_node_or_null("HauntManager") != null, "Falta HauntManager")
	_check(game.get_node_or_null("Collectibles/Key") != null, "Falta la llave")
	_check(game.get_node_or_null("Guardian") == null, "Sigue existiendo el Guardián")
	_check(game.get_node_or_null("Sanctuaries") == null, "Siguen existiendo los santuarios")
	_check(game.get_node_or_null("Collectibles/Coin_0") == null, "Siguen existiendo las monedas")

	var orb_field: Node = game.get_node("OrbField")
	_check(orb_field.call("total") == 150, "El campo no genera 150 orbes")
	_check(GameState.orbs_total == 150, "GameState no registra 150 orbes")
	_check(orb_field.call("remaining") == 150, "No quedan 150 orbes al empezar")

	var ghosts := get_tree().get_nodes_in_group("ghosts")
	_check(ghosts.size() == 4, "No hay exactamente 4 fantasmas")
	var ghost_effects: Array[String] = []
	for ghost in ghosts:
		_check(ghost.get_node_or_null("NavigationAgent3D") != null, "Un fantasma no tiene NavigationAgent3D")
		_check(ghost.has_method("get_ghost_color"), "Un fantasma no expone su color")
		_check(ghost.global_position.y < 0.5, "Un fantasma no está apoyado en el suelo")
		var touch_effect := str(ghost.get("touch_effect"))
		_check(not touch_effect.is_empty(), "Un fantasma no tiene efecto de golpe")
		if not ghost_effects.has(touch_effect):
			ghost_effects.append(touch_effect)
	_check(ghost_effects.size() == 4, "Los fantasmas no tienen cuatro efectos distintos")

	var director: Node = game.get_node("GhostDirector")
	_check(int(director.call("ghost_count")) == 4, "El director no registra 4 fantasmas")

	if not ghosts.is_empty():
		var ghost := ghosts[0]
		var eaten_before := GameState.ghosts_eaten
		ghost.call("_eaten_by_player")
		_check(GameState.ghosts_eaten == eaten_before + 1, "Comer un fantasma no suma estadística")
		_check(not ghost.visible, "El fantasma comido sigue visible")
		ghost.call("_respawn")
		_check(ghost.visible, "El fantasma no reaparece")
		_check(ghost.global_position.y < 0.5, "El fantasma reaparece despegado del suelo")

	if ghosts.size() > 1:
		var banished: Node3D = ghosts[1]
		var player_node: Node3D = game.get_node("Player")
		banished.call("_banish")
		_check(not banished.visible, "El fantasma que golpea no desaparece")
		_check(bool(banished.call("is_eaten")), "El fantasma golpeador no queda inactivo")
		banished.call("_respawn")
		_check(banished.visible, "El fantasma golpeador no reaparece")
		_check(banished.global_position.distance_to(player_node.global_position) >= 8.0, "El fantasma reaparece demasiado cerca del jugador")

	var haunt: Node = game.get_node("HauntManager")
	_check(int(haunt.call("event_count")) == 6, "No hay 6 eventos sobrenaturales")
	for event_id in ["blackout", "blood_moon", "fog", "earthquake", "storm", "frost"]:
		_check(
			float(haunt.call("event_duration", event_id)) >= 16.0,
			"El evento %s dura menos de 16 s" % event_id
		)

	var hud: CanvasLayer = game.get_node("HUD")
	var energy_panel := hud.get_node_or_null("Root/EnergyPanel") as Panel
	var energy_bar := hud.get_node_or_null("Root/EnergyPanel/EnergyBar") as ProgressBar
	_check(energy_panel != null, "Falta el panel de energía")
	_check(energy_bar != null, "Falta la barra de energía")
	if energy_panel != null and energy_bar != null:
		_check(energy_panel.visible, "La barra de energía no es visible")
		_check(energy_bar.visible, "La barra de energía está oculta")
		_check(is_equal_approx(energy_panel.anchor_left, 0.5) and is_equal_approx(energy_panel.anchor_top, 1.0), "La energía no está abajo al centro")
		_check(energy_panel.size.x >= 500.0, "La barra de energía no es suficientemente grande")
	_check(hud.get_node_or_null("Root/ScreenOverlay") != null, "Falta el overlay del shader de pantalla")
	_check(hud.get_node_or_null("Root/EffectsPanel") != null, "Falta el panel de efectos activos")
	_check(hud.get_node_or_null("Root/MinimapPanel") == null, "El minimapa no debería aparecer en un laberinto")

	var objective_panel := hud.get_node_or_null("Root/ObjectivePanel") as Panel
	var energy_status := hud.get_node_or_null("Root/EnergyPanel/EnergyStatus") as Label
	_check(objective_panel != null, "Falta el panel de objetivo")
	_check(energy_status != null, "Falta el estado de energía")
	if energy_panel != null and energy_bar != null and objective_panel != null:
		var viewport_size: Vector2 = hud.get_viewport().get_visible_rect().size
		var energy_rect := energy_panel.get_global_rect()
		_check(is_equal_approx(energy_rect.get_center().x, viewport_size.x * 0.5), "La energía no está centrada")
		_check(energy_rect.end.y <= viewport_size.y, "La energía se sale por abajo")
		_check(not energy_rect.intersects(objective_panel.get_global_rect()), "La energía tapa el objetivo")

		hud.call("_on_stamina_changed", GameState.MAX_STAMINA)
		var fill := energy_bar.get_theme_stylebox("fill") as StyleBoxFlat
		_check(fill != null and fill.bg_color.g > fill.bg_color.r, "La energía llena no es verde")
		hud.call("_on_stamina_changed", 50.0)
		fill = energy_bar.get_theme_stylebox("fill") as StyleBoxFlat
		_check(fill != null and fill.bg_color.r > 0.7 and fill.bg_color.g > fill.bg_color.b, "La energía media no es amarilla")
		hud.call("_on_stamina_changed", 10.0)
		fill = energy_bar.get_theme_stylebox("fill") as StyleBoxFlat
		_check(fill != null and fill.bg_color.r > fill.bg_color.g, "La energía baja no es roja")
		_check(energy_status.text.contains("CRÍTICA"), "La energía baja no avisa")
		GameState.set_stamina(0.0, true)
		_check(energy_status.text.contains("AGOTADO"), "La energía agotada no muestra AGOTADO")
		hud.set("_blink_time", 0.3)
		hud.call("_update_energy_blink")
		_check(energy_bar.modulate.a < 0.99, "La energía agotada no parpadea")
		GameState.set_stamina(GameState.MAX_STAMINA)

	var key_node: Node3D = game.get_node("Collectibles/Key")
	_check(not key_node.visible, "La llave no empieza oculta")

	var player: CharacterBody3D = game.get_node("Player")
	var lives_before := GameState.lives
	var stamina_before := GameState.stamina
	player.call("ghost_touch", player.global_position + Vector3(1, 0, 0), 25.0)
	_check(GameState.lives == lives_before, "Un fantasma ha quitado una vida")
	_check(GameState.stamina < stamina_before, "El fantasma no drena energía")

	# Cada fantasma aplica un efecto distinto además de drenar energía.
	player.set("_ghost_cooldown", 0.0)
	player.call("ghost_touch", player.global_position + Vector3(1, 0, 0), 10.0, "chill", "Celeste")
	_check(float(player.get("_slow_timer")) > 0.0, "El escalofrío no ralentiza al jugador")
	player.set("_ghost_cooldown", 0.0)
	player.call("ghost_touch", player.global_position + Vector3(1, 0, 0), 10.0, "echo", "Eco")
	_check(float(player.get("_echo_timer")) > 0.0, "El eco no confunde los controles")
	player.set("_ghost_cooldown", 0.0)
	player.call("ghost_touch", player.global_position + Vector3(1, 0, 0), 10.0, "vertigo", "Velo")
	_check(float(player.get("_vertigo_timer")) > 0.0, "El vértigo no aplica su efecto")
	player.set("_ghost_cooldown", 0.0)
	var position_before := player.global_position
	player.call("ghost_touch", player.global_position + Vector3(1, 0, 0), 10.0, "teleport", "Brasa")
	var teleport_distance := Vector2(
		player.global_position.x - position_before.x,
		player.global_position.z - position_before.z
	).length()
	_check(teleport_distance >= 12.0, "El destierro no teletransporta al jugador")
	GameState.set_stamina(GameState.MAX_STAMINA)

	var crystal: Node = game.get_node("Collectibles/Crystal_0")
	var crystals_before := GameState.crystals
	crystal.call("_collect")
	_check(GameState.crystals == crystals_before + 1, "El cristal no se recoge")
	_check(EffectManager.has("power"), "El cristal no activa el poder")
	_check(not crystal.visible, "El cristal recogido sigue visible")
	crystal.call("_respawn")
	_check(crystal.visible, "El cristal no reaparece")

	GameState.key_available = true
	GameState.key_ready.emit()
	_check(key_node.visible, "La llave no se revela con key_ready")
	_check(float(key_node.call("distance_to_exit")) >= 26.0, "La llave aparece junto a la puerta de salida")

	var camera_rig: Node3D = game.get_node("CameraRig")
	_check(is_equal_approx(float(camera_rig.get("first_fov")), 80.0), "El FOV de primera persona no es 80")
	_check(is_equal_approx(float(camera_rig.get("transition_time")), 0.35), "Falta la transición de cámara")
	camera_rig.call("set_first_person", true, false)
	_check(bool(camera_rig.call("is_first_person")), "La cámara no cambia a primera persona")
	_check(not GameState.first_person, "La preferencia de cámara se guarda sin permiso")
	camera_rig.call("set_first_person", false, false)

	# El director de eventos avisa y aplica un evento sin solaparse.
	EffectManager.clear_all()
	haunt.set("_timer", 0.0)
	await get_tree().process_frame
	_check(bool(haunt.call("is_warning")), "El evento no muestra aviso previo")
	var pending := str(haunt.get("_pending"))
	_check(not pending.is_empty(), "El evento no elige un tipo")
	haunt.set("_warn_left", 0.001)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not pending.is_empty() and EffectManager.has(pending), "El evento no se aplica tras el aviso")

	# Con un evento activo no se anuncia otro: no debe haber solapamientos.
	EffectManager.clear_all()
	EffectManager.apply("fog", 10.0)
	haunt.set("_timer", 0.0)
	haunt.call("_try_schedule")
	_check(not bool(haunt.call("is_warning")), "Los eventos se solapan")
	EffectManager.clear_all()

	# El terremoto reduce drásticamente la velocidad de avance.
	player.set("_slow_timer", 0.0)
	player.set("_vertigo_timer", 0.0)
	player.set("_echo_timer", 0.0)
	EffectManager.apply("earthquake", 20.0)
	await get_tree().process_frame
	_check(
		float(player.call("_current_speed_multiplier")) < 0.6,
		"El terremoto no ralentiza mucho al jugador"
	)
	EffectManager.clear_all()
	await get_tree().process_frame
	_check(
		is_equal_approx(float(player.call("_current_speed_multiplier")), 1.0),
		"El terremoto no restaura la velocidad"
	)

	# La luna de sangre invoca fantasmas extra y los acelera; luego vuelve todo.
	var base_ghost: Node3D = ghosts[0] if not ghosts.is_empty() else null
	var base_speed := 0.0
	if base_ghost != null and is_instance_valid(base_ghost):
		base_speed = float(base_ghost.get("speed"))
	var base_count := int(director.call("ghost_count"))
	EffectManager.apply("blood_moon", 22.0)
	await get_tree().process_frame
	_check(
		int(director.call("ghost_count")) == base_count + 2,
		"La luna de sangre no invoca fantasmas extra"
	)
	_check(bool(director.call("blood_moon_active")), "La luna de sangre no se marca activa")
	if base_ghost != null and is_instance_valid(base_ghost) and base_speed > 0.0:
		_check(
			is_equal_approx(float(base_ghost.get("speed")), base_speed * 1.35),
			"La luna de sangre no acelera a los fantasmas"
		)
	EffectManager.clear("blood_moon")
	await get_tree().process_frame
	_check(
		int(director.call("ghost_count")) == base_count,
		"La luna de sangre no retira los fantasmas extra"
	)
	_check(not bool(director.call("blood_moon_active")), "La luna de sangre no termina")
	if base_ghost != null and is_instance_valid(base_ghost) and base_speed > 0.0:
		_check(
			is_equal_approx(float(base_ghost.get("speed")), base_speed),
			"La luna de sangre no restaura la velocidad"
		)

	# Tormenta: los rayos avisan con un aro antes de caer y pueden quitar vida.
	var atmosphere: Node = game.get_node("Atmosphere")
	EffectManager.clear_all()
	EffectManager.apply("storm", 22.0)
	await get_tree().process_frame
	atmosphere.call("_spawn_lightning")
	_check(
		bool(atmosphere.call("has_active_lightning")),
		"La tormenta no avisa de un rayo inminente"
	)
	EffectManager.clear("storm")
	await get_tree().process_frame
	_check(
		not bool(atmosphere.call("has_active_lightning")),
		"La tormenta deja rayos pendientes al terminar"
	)
	GameState.lives = 3
	player.set("_invulnerable", 0.0)
	var lives_before_bolt := GameState.lives
	atmosphere.call("force_lightning_strike", player.global_position)
	_check(GameState.lives == lives_before_bolt - 1, "El rayo no quita una vida al jugador")
	player.set("_invulnerable", 0.0)

	# El sprint no se queda activado solo al agotar la energía.
	Input.action_press("run")
	await get_tree().physics_frame
	_check(bool(player.call("wants_to_run")), "El sprint no se activa al pulsar la tecla")
	GameState.set_stamina(0.0, true)
	await get_tree().physics_frame
	GameState.set_stamina(GameState.MAX_STAMINA)
	await get_tree().physics_frame
	_check(not bool(player.call("wants_to_run")), "El sprint se reactiva solo tras agotarse")
	Input.action_release("run")
	await get_tree().physics_frame
	Input.action_press("run")
	await get_tree().physics_frame
	_check(
		bool(player.call("wants_to_run")),
		"El sprint no vuelve tras soltar y pulsar de nuevo"
	)
	Input.action_release("run")
	await get_tree().physics_frame

	# Calidad gráfica y ambiente.
	_check(atmosphere.has_method("active_event"), "Atmosphere no expone el evento activo")
	GameState.graphics_quality = 0
	game.call("_apply_graphics_settings")
	await get_tree().process_frame
	var sun: DirectionalLight3D = game.get_node("Sun")
	_check(not sun.shadow_enabled, "La calidad baja mantiene las sombras")
	GameState.graphics_quality = 1
	game.call("_apply_graphics_settings")
	_check(sun.shadow_enabled, "La calidad media no activa las sombras")

	game.queue_free()
	await get_tree().process_frame
