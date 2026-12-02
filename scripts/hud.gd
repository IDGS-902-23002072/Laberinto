extends CanvasLayer
## HUD del juego: puntuación, vidas, tiempo, coleccionables, llave,
## objetivo, mensajes, avisos de interacción y flash de daño.

@onready var score_label: Label = %ScoreLabel
@onready var coin_label: Label = %CoinLabel
@onready var crystal_label: Label = %CrystalLabel
@onready var key_label: Label = %KeyLabel
@onready var timer_label: Label = %TimerLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var message_label: Label = %MessageLabel
@onready var prompt_label: Label = %PromptLabel
@onready var dark_overlay: ColorRect = %DarkOverlay
@onready var damage_overlay: ColorRect = %DamageOverlay
@onready var lives_display: Control = %LivesDisplay
@onready var survival_panel: Panel = %SurvivalPanel
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var stamina_label: Label = %StaminaLabel
@onready var danger_label: Label = %DangerLabel
@onready var danger_overlay: ColorRect = %DangerOverlay

var _message_tween: Tween
var _damage_tween: Tween


func _ready() -> void:
	GameState.score_changed.connect(_on_score_changed)
	GameState.lives_changed.connect(_on_lives_changed)
	GameState.time_changed.connect(_on_time_changed)
	GameState.key_changed.connect(_on_key_changed)
	GameState.collectibles_changed.connect(_on_collectibles_changed)
	GameState.message_requested.connect(show_message)
	GameState.stamina_changed.connect(_on_stamina_changed)
	GameState.guardian_alert_changed.connect(_on_guardian_alert_changed)

	message_label.modulate.a = 0.0
	prompt_label.visible = false
	dark_overlay.color.a = 0.0
	damage_overlay.color.a = 0.0

	_on_score_changed(GameState.score)
	_on_lives_changed(GameState.lives)
	_on_time_changed(GameState.time_left)
	_on_key_changed(GameState.has_key)
	_on_collectibles_changed(GameState.coins, GameState.crystals)
	_on_stamina_changed(GameState.stamina)
	_on_guardian_alert_changed(GameState.guardian_alert)


func _on_score_changed(value: int) -> void:
	score_label.text = "PUNTUACIÓN   %d" % value


func _on_lives_changed(value: int) -> void:
	lives_display.set_lives(value)


func _on_time_changed(value: float) -> void:
	var total := maxi(int(ceil(value)), 0)
	var minutes := total / 60
	var seconds := total % 60
	timer_label.text = "%02d:%02d" % [minutes, seconds]
	if total <= 60:
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.3))
		timer_label.add_theme_color_override("font_shadow_color", Color(0.4, 0.0, 0.0, 0.8))
	else:
		timer_label.add_theme_color_override("font_color", Color(0.98, 0.9, 0.65))
		timer_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))


func _on_key_changed(has_key: bool) -> void:
	if has_key:
		key_label.text = "Llave:  ENCONTRADA"
		key_label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6))
	else:
		key_label.text = "Llave:  PENDIENTE"
		key_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.66))


func _on_collectibles_changed(coins: int, crystals: int) -> void:
	coin_label.text = "Monedas:   %d" % coins
	crystal_label.text = "Cristales:   %d" % crystals


func set_objective(text: String) -> void:
	objective_label.text = text


func show_message(text: String, color: Color) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", color)
	message_label.modulate.a = 1.0
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.4)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = true


func hide_prompt() -> void:
	prompt_label.visible = false


func set_darkness(level: float) -> void:
	dark_overlay.color.a = clampf(level, 0.0, 1.0) * 0.72


func flash_damage() -> void:
	damage_overlay.color = Color(0.7, 0.05, 0.05, 1.0)
	damage_overlay.color.a = 0.38
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "color:a", 0.0, 0.7)


func flash_haunt() -> void:
	damage_overlay.color = Color(0.78, 0.9, 1.0, 1.0)
	damage_overlay.color.a = 0.85
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "color:a", 0.0, 0.55)


func set_survival_ui_visible(value: bool) -> void:
	survival_panel.visible = value
	danger_label.visible = false
	danger_overlay.color.a = 0.0


func set_danger(level: float) -> void:
	danger_overlay.color.a = clampf(level, 0.0, 1.0) * 0.16


func _on_stamina_changed(value: float) -> void:
	stamina_bar.value = value
	if GameState.stamina_exhausted:
		stamina_label.text = "AGOTADO · recupera el aliento"
		stamina_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32))
	else:
		stamina_label.text = "Listo para correr" if value >= GameState.MAX_STAMINA else "Recuperando..."
		stamina_label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))


func _on_guardian_alert_changed(active: bool) -> void:
	danger_label.visible = active
