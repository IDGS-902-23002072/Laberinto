extends Node
## Estado global de la partida y preferencias del jugador.
## Funciona como autoload para compartir datos entre escenas sin acoplar nodos.

signal score_changed(value: int)
signal lives_changed(value: int)
signal time_changed(value: float)
signal key_changed(has_key: bool)
signal key_ready
signal orbs_changed(collected: int, total: int)
signal message_requested(text: String, color: Color)
signal run_ended(won: bool, reason: String)
signal stamina_changed(value: float)
signal ghost_alert_changed(active: bool)
signal camera_changed(first_person: bool)
signal lantern_changed(active: bool)

const STARTING_LIVES := 3
const STARTING_TIME := 420.0
const ORBS_TOTAL := 150
const KEY_ORB_REQUIRED := 40
const SCORE_ORB := 10
const SCORE_CRYSTAL := 50
const SCORE_KEY := 100
const SCORE_EXIT := 250
const SCORE_GHOST := 75

const MAX_STAMINA := 100.0
const STAMINA_DRAIN := 19.0
const STAMINA_REGEN := 13.0
const STAMINA_RECOVER := 25.0
const POWER_DURATION := 8.0

const SETTINGS_PATH := "user://laberinto_settings.cfg"

var score := 0
var lives := STARTING_LIVES
var orbs := 0
var orbs_total := ORBS_TOTAL
var crystals := 0
var ghosts_eaten := 0
var has_key := false
var key_available := false
var time_left := STARTING_TIME
var running := false
var time_bonus := 0
var stamina := MAX_STAMINA
var stamina_exhausted := false
var ghost_alert := false

var first_person := false
var lantern_on := false
var mouse_sensitivity := 0.35
var master_volume := 0.8
var graphics_quality := 1
var reduce_flashing := false
var reduce_shake := false


func _ready() -> void:
	load_settings()
	apply_audio()


func reset_run() -> void:
	score = 0
	lives = STARTING_LIVES
	orbs = 0
	orbs_total = ORBS_TOTAL
	crystals = 0
	ghosts_eaten = 0
	has_key = false
	key_available = false
	time_left = STARTING_TIME
	time_bonus = 0
	stamina = MAX_STAMINA
	stamina_exhausted = false
	ghost_alert = false
	running = true
	EffectManager.clear_all()
	score_changed.emit(score)
	lives_changed.emit(lives)
	time_changed.emit(time_left)
	key_changed.emit(has_key)
	orbs_changed.emit(orbs, orbs_total)
	stamina_changed.emit(stamina)
	ghost_alert_changed.emit(false)


func add_score(amount: int) -> void:
	score += amount
	score_changed.emit(score)


func add_orb() -> void:
	orbs += 1
	score += SCORE_ORB
	orbs_changed.emit(orbs, orbs_total)
	score_changed.emit(score)
	if not key_available and orbs >= KEY_ORB_REQUIRED:
		key_available = true
		key_ready.emit()


func add_crystal() -> void:
	crystals += 1
	score += SCORE_CRYSTAL
	orbs_changed.emit(orbs, orbs_total)
	score_changed.emit(score)
	message_requested.emit(
		"Cristal de poder  +%d · 8 s para cazar fantasmas" % SCORE_CRYSTAL,
		Color(0.45, 0.95, 1.0)
	)


func add_ghost_score() -> void:
	ghosts_eaten += 1
	score += SCORE_GHOST
	score_changed.emit(score)
	message_requested.emit("¡Fantasma dispersado!  +%d" % SCORE_GHOST, Color(0.6, 0.9, 1.0))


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


func drain_stamina(amount: float) -> void:
	if not running:
		return
	var next := maxf(stamina - maxf(amount, 0.0), 0.0)
	set_stamina(next, stamina_exhausted or next <= 0.001)


func set_ghost_alert(active: bool) -> void:
	if ghost_alert == active:
		return
	ghost_alert = active
	ghost_alert_changed.emit(active)


func set_camera_mode(first_person_mode: bool) -> void:
	if first_person == first_person_mode:
		return
	first_person = first_person_mode
	camera_changed.emit(first_person)
	save_settings()


func set_lantern(active: bool) -> void:
	if lantern_on == active:
		return
	lantern_on = active
	lantern_changed.emit(active)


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
	cfg.set_value("controls", "first_person", first_person)
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.set_value("video", "reduce_flashing", reduce_flashing)
	cfg.set_value("video", "reduce_shake", reduce_shake)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	first_person = bool(cfg.get_value("controls", "first_person", first_person))
	graphics_quality = clampi(int(cfg.get_value("video", "graphics_quality", graphics_quality)), 0, 2)
	reduce_flashing = bool(cfg.get_value("video", "reduce_flashing", reduce_flashing))
	reduce_shake = bool(cfg.get_value("video", "reduce_shake", reduce_shake))


func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.001)))
