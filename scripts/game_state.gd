extends Node
## Estado global de la partida y preferencias del jugador.
## Funciona como autoload para compartir datos entre escenas sin acoplar nodos.

signal score_changed(value: int)
signal lives_changed(value: int)
signal time_changed(value: float)
signal key_changed(has_key: bool)
signal collectibles_changed(coins: int, crystals: int)
signal message_requested(text: String, color: Color)
signal run_ended(won: bool, reason: String)

const STARTING_LIVES := 3
const STARTING_TIME := 300.0
const SCORE_COIN := 10
const SCORE_CRYSTAL := 50
const SCORE_KEY := 100
const SCORE_EXIT := 250

const SETTINGS_PATH := "user://laberinto_settings.cfg"

var score := 0
var lives := STARTING_LIVES
var coins := 0
var crystals := 0
var has_key := false
var time_left := STARTING_TIME
var running := false
var time_bonus := 0

var mouse_sensitivity := 0.35
var master_volume := 0.8
var graphics_quality := 2


func _ready() -> void:
	load_settings()
	apply_audio()


func reset_run() -> void:
	score = 0
	lives = STARTING_LIVES
	coins = 0
	crystals = 0
	has_key = false
	time_left = STARTING_TIME
	time_bonus = 0
	running = true
	score_changed.emit(score)
	lives_changed.emit(lives)
	time_changed.emit(time_left)
	key_changed.emit(has_key)
	collectibles_changed.emit(coins, crystals)


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


func add_coin() -> void:
	coins += 1
	score += SCORE_COIN
	collectibles_changed.emit(coins, crystals)
	score_changed.emit(score)
	message_requested.emit("Moneda recogida  +%d" % SCORE_COIN, Color(1.0, 0.85, 0.4))


func add_crystal() -> void:
	crystals += 1
	score += SCORE_CRYSTAL
	collectibles_changed.emit(coins, crystals)
	score_changed.emit(score)
	message_requested.emit("Cristal de energía  +%d" % SCORE_CRYSTAL, Color(0.45, 0.95, 1.0))


func give_key() -> void:
	if has_key:
		return
	has_key = true
	score += SCORE_KEY
	key_changed.emit(has_key)
	score_changed.emit(score)
	message_requested.emit("¡Has encontrado la llave!  +%d" % SCORE_KEY, Color(1.0, 0.8, 0.3))


func lose_life() -> bool:
	if not running:
		return true
	lives = maxi(lives - 1, 0)
	lives_changed.emit(lives)
	if lives <= 0:
		end_run(false, "vidas")
		return false
	return true


func set_time(value: float) -> void:
	time_left = maxf(value, 0.0)
	time_changed.emit(time_left)


func end_run(won: bool, reason: String) -> void:
	if not running:
		return
	running = false
	run_ended.emit(won, reason)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	graphics_quality = int(cfg.get_value("video", "graphics_quality", graphics_quality))


func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.001)))
