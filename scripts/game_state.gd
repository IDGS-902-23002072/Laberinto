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
signal stamina_changed(value: float)
signal guardian_alert_changed(active: bool)

const STARTING_LIVES := 3
const STARTING_TIME := 300.0
const SCORE_COIN := 10
const SCORE_CRYSTAL := 50
const SCORE_KEY := 100
const SCORE_EXIT := 250

const MAX_STAMINA := 100.0
const STAMINA_DRAIN := 20.0
const STAMINA_REGEN := 12.0
const STAMINA_RECOVER := 25.0

const MODE_CLASSIC := "clasico"
const MODE_GUARDIAN := "ruinas"

const SETTINGS_PATH := "user://laberinto_settings.cfg"

var score := 0
var lives := STARTING_LIVES
var coins := 0
var crystals := 0
var has_key := false
var time_left := STARTING_TIME
var running := false
var time_bonus := 0
var stamina := MAX_STAMINA
var stamina_exhausted := false
var guardian_alert := false

var game_mode := MODE_GUARDIAN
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
	stamina = MAX_STAMINA
	stamina_exhausted = false
	guardian_alert = false
	running = true
	score_changed.emit(score)
	lives_changed.emit(lives)
	time_changed.emit(time_left)
	key_changed.emit(has_key)
	collectibles_changed.emit(coins, crystals)
	stamina_changed.emit(stamina)
	guardian_alert_changed.emit(false)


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


func restore_life() -> void:
	if lives >= STARTING_LIVES or not running:
		return
	lives += 1
	lives_changed.emit(lives)


func set_stamina(value: float, exhausted: bool = false) -> void:
	var next := clampf(value, 0.0, MAX_STAMINA)
	if is_equal_approx(next, stamina) and exhausted == stamina_exhausted:
		return
	stamina = next
	stamina_exhausted = exhausted
	stamina_changed.emit(stamina)


func set_guardian_alert(active: bool) -> void:
	if guardian_alert == active:
		return
	guardian_alert = active
	guardian_alert_changed.emit(active)


func is_guardian_mode() -> bool:
	return game_mode == MODE_GUARDIAN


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
	cfg.set_value("game", "mode", game_mode)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	graphics_quality = int(cfg.get_value("video", "graphics_quality", graphics_quality))
	game_mode = str(cfg.get_value("game", "mode", game_mode))
	if game_mode != MODE_CLASSIC and game_mode != MODE_GUARDIAN:
		game_mode = MODE_GUARDIAN


func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.001)))
