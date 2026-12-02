extends Node3D
## Orquestador del modo único de cacería: conecta jugador, cámara, orbes,
## fantasmas, atmósfera, eventos, HUD, audio y pantallas de fin de partida.

@onready var player: CharacterBody3D = $Player
@onready var camera_rig: Node3D = $CameraRig
@onready var hud: CanvasLayer = $HUD
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var game_over_screen: CanvasLayer = $GameOver
@onready var victory_screen: CanvasLayer = $Victory
@onready var exit_door: Node3D = $ExitDoor
@onready var sun: DirectionalLight3D = $Sun
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var orb_field: Node3D = $OrbField
@onready var ghost_director: Node3D = $GhostDirector
@onready var atmosphere: Node = $Atmosphere
@onready var haunt_manager: Node = $HauntManager

var _heartbeat_timer := 0.0
var _last_alert := false


func _ready() -> void:
	GameState.reset_run()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_apply_graphics_settings()

	player.camera_rig = camera_rig
	camera_rig.call("attach_target", player)
	camera_rig.call("snap_to_target")

	orb_field.call("setup")
	atmosphere.call("setup", world_environment, sun, camera_rig, hud, player)
	ghost_director.call("setup", player, hud, camera_rig)
	haunt_manager.call("setup", player, hud, camera_rig, atmosphere)
	hud.call("setup_world")

	player.damaged.connect(_on_player_damaged)
	player.ghost_touched.connect(_on_ghost_touched)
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
	GameState.key_ready.connect(_on_key_ready)
	for trap in get_tree().get_nodes_in_group("traps"):
		if trap.has_signal("trap_hit"):
			trap.connect("trap_hit", Callable(self, "_on_trap_hit"))

	hud.set_objective("Recoge %d orbes, consigue la llave y escapa de los fantasmas" % GameState.KEY_ORB_REQUIRED)
	hud.show_message(
		"Despiertas atrapado en el Laberinto Perdido. Recoge orbes, usa los cristales de poder y no dejes que los fantasmas te alcancen.",
		Color(0.95, 0.86, 0.62)
	)
	Music.play_theme("explore", true)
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


func _update_danger(delta: float) -> void:
	var alert := false
	if ghost_director.has_method("is_alert"):
		alert = bool(ghost_director.call("is_alert"))
	if alert != _last_alert:
		_last_alert = alert
		if alert:
			hud.show_message("Un fantasma te ha detectado: corre o usa un cristal de poder.", Color(1.0, 0.42, 0.34))
	_heartbeat_timer -= delta
	var danger := 0.0
	if ghost_director.has_method("danger_level"):
		danger = float(ghost_director.call("danger_level"))
	if danger > 0.55 and _heartbeat_timer <= 0.0:
		_heartbeat_timer = 0.95 - danger * 0.45
		Sfx.play("heartbeat")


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
	Music.stop(0.25)
	get_tree().reload_current_scene()


func _go_to_main_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Music.play_theme("menu", true, 0.6)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_player_damaged() -> void:
	hud.flash_damage()
	hud.show_message("¡Has recibido daño! Mantén la distancia de las trampas.", Color(1.0, 0.4, 0.32))
	Sfx.play("damage")


func _on_ghost_touched(effect: String, ghost_name: String) -> void:
	var who := ghost_name if not ghost_name.is_empty() else "Un fantasma"
	var message := ""
	var color := Color(0.7, 0.9, 1.0)
	match effect:
		"chill":
			message = "%s te alcanzó: ESCALOFRÍO. Te mueves más despacio unos segundos." % who
			color = Color(0.6, 0.85, 1.0)
		"teleport":
			message = "%s te alcanzó: DESTIERRO. Te arrastra a otra parte del laberinto." % who
			color = Color(1.0, 0.55, 0.5)
		"echo":
			message = "%s te alcanzó: ECO. Tus controles se invierten unos segundos." % who
			color = Color(0.6, 1.0, 0.7)
		"vertigo":
			message = "%s te alcanzó: VÉRTIGO. La cámara y tus pasos se tambalean." % who
			color = Color(0.82, 0.68, 1.0)
		_:
			message = "%s te alcanzó y te robó energía." % who
	hud.call("show_message", message, color)
	hud.call("flash_ghost", color)


func _on_trap_hit(trap: Node) -> void:
	var label := "una trampa"
	if trap != null:
		label = str(trap.get("trap_label"))
	hud.show_message("¡%s te ha alcanzado!" % label, Color(1.0, 0.42, 0.3))


func _on_player_jumped() -> void:
	pass


func _on_key_ready() -> void:
	hud.set_objective("¡La llave ha aparecido! Búscala en el laberinto")
	hud.show_message("La llave antigua se ha materializado en algún rincón del laberinto.", Color(1.0, 0.82, 0.35))
	Sfx.play("key_ready")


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
	haunt_manager.call("finish")
	atmosphere.call("reset")
	get_tree().paused = false
	if won:
		Music.play_theme("victory", true, 0.6)
		Sfx.play("victory")
		victory_screen.show_result()
	else:
		Music.play_theme("defeat", true, 0.6)
		Sfx.play("defeat")
		game_over_screen.show_result(reason)


func _apply_graphics_settings() -> void:
	var quality := clampi(GameState.graphics_quality, 0, 2)
	var env := world_environment.environment
	if env != null:
		match quality:
			0:
				env.glow_enabled = false
				env.ssao_enabled = false
				# La niebla se mantiene: forma parte de los eventos de la cacería.
				env.fog_enabled = true
			1:
				env.glow_enabled = true
				env.glow_intensity = 0.6
				env.ssao_enabled = false
				env.fog_enabled = true
			_:
				env.glow_enabled = true
				env.glow_intensity = 0.85
				env.ssao_enabled = true
				env.fog_enabled = true
	if sun != null:
		sun.shadow_enabled = quality >= 1

	var viewport := get_viewport()
	if viewport != null:
		match quality:
			0:
				viewport.msaa_3d = Viewport.MSAA_DISABLED
			1:
				viewport.msaa_3d = Viewport.MSAA_2X
			_:
				viewport.msaa_3d = Viewport.MSAA_4X

	if orb_field.has_method("set_quality"):
		orb_field.call("set_quality", quality)
	if ghost_director.has_method("set_quality"):
		ghost_director.call("set_quality", quality)
