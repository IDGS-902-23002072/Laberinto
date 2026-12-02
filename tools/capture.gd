extends Node
## Herramienta de captura visual. Ejecuta el nivel, coloca al jugador en el
## centro y guarda varias imágenes para revisar HUD, cámaras y efectos.
## Uso:
##   godot --path . res://tools/capture.tscn -- --size=1280x720 --out=user://capturas

var _out_dir := "user://capturas"
var _size := Vector2i(1280, 720)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts := arg.substr(7).split("x")
			if parts.size() == 2:
				_size = Vector2i(int(parts[0]), int(parts[1]))
		elif arg.begins_with("--out="):
			_out_dir = arg.substr(6)

	DisplayServer.window_set_size(_size)
	get_window().size = _size
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var game := (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await _wait(45)

	await _shot("01_spawn")
	await _move_to_center(game)
	await _shot("02_center")

	var camera_rig: Node = game.get_node("CameraRig")
	camera_rig.call("set_first_person", true, false)
	await _wait(30)
	await _shot("03_first_person")

	GameState.set_lantern(true)
	await _wait(12)
	await _shot("04_first_person_lantern")
	GameState.set_lantern(false)
	camera_rig.call("set_first_person", false, false)
	await _wait(25)

	EffectManager.apply("power", 30.0)
	await _wait(20)
	await _shot("05_power")
	EffectManager.apply("fog", 30.0)
	await _wait(90)
	await _shot("06_fog")
	EffectManager.apply("blood_moon", 30.0)
	await _wait(90)
	await _shot("07_blood_moon")
	EffectManager.clear_all()

	# HUD con energía baja para comprobar el estado crítico.
	GameState.set_stamina(18.0, false)
	await _wait(12)
	await _shot("08_energy_low")
	GameState.set_stamina(0.0, true)
	await _wait(12)
	await _shot("09_energy_exhausted")

	Sfx.shutdown()
	Music.shutdown()
	for i in 20:
		await get_tree().process_frame
	get_tree().quit(0)


func _move_to_center(game: Node) -> void:
	var player: Node3D = game.get_node("Player")
	player.global_position = Vector3(0.0, 0.05, 0.0)
	var camera_rig: Node3D = game.get_node("CameraRig")
	camera_rig.set("yaw", deg_to_rad(0.0))
	camera_rig.call("snap_to_target")
	await _wait(30)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s_%dx%d.png" % [_out_dir, name, _size.x, _size.y]
	var error := image.save_png(path)
	print("CAPTURA %s -> %s (%s)" % [name, path, error_string(error)])
