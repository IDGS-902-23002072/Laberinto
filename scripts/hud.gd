extends CanvasLayer
## HUD de la cacería: energía siempre visible, orbes, llave, efectos activos,
## indicador de fantasmas, mensajes, avisos y efectos de pantalla.

const ENERGY_GREEN := Color(0.32, 0.85, 0.45, 1.0)
const ENERGY_YELLOW := Color(0.95, 0.78, 0.25, 1.0)
const ENERGY_RED := Color(0.95, 0.3, 0.26, 1.0)
const EVENT_EFFECTS: Array[String] = [
	"blackout", "blood_moon", "fog", "earthquake", "storm", "frost"
]

@onready var score_label: Label = %ScoreLabel
@onready var orb_label: Label = %OrbLabel
@onready var crystal_label: Label = %CrystalLabel
@onready var key_label: Label = %KeyLabel
@onready var timer_label: Label = %TimerLabel
@onready var objective_label: Label = %ObjectiveLabel
@onready var message_label: Label = %MessageLabel
@onready var prompt_label: Label = %PromptLabel
@onready var dark_overlay: ColorRect = %DarkOverlay
@onready var danger_overlay: ColorRect = %DangerOverlay
@onready var damage_overlay: ColorRect = %DamageOverlay
@onready var screen_overlay: ColorRect = %ScreenOverlay
@onready var lives_display: Node = %LivesDisplay
@onready var energy_panel: Panel = %EnergyPanel
@onready var energy_bar: ProgressBar = %EnergyBar
@onready var energy_status: Label = %EnergyStatus
@onready var danger_label: Label = %DangerLabel
@onready var effects_panel: Panel = %EffectsPanel
@onready var effects_list: VBoxContainer = %EffectsList
@onready var ghost_indicator: Label = %GhostIndicator

var _screen_material: ShaderMaterial
var _message_tween: Tween
var _damage_tween: Tween
var _effect_labels: Array[Label] = []
var _effect_signature := "<init>"
var _energy_bucket := -1
var _blink_time := 0.0
var _darkness := 0.0
var _time := 0.0
var _fill_styles: Dictionary = {}


func _ready() -> void:
	if screen_overlay.material is ShaderMaterial:
		_screen_material = screen_overlay.material as ShaderMaterial
	_fill_styles[0] = _make_fill_style(ENERGY_GREEN)
	_fill_styles[1] = _make_fill_style(ENERGY_YELLOW)
	_fill_styles[2] = _make_fill_style(ENERGY_RED)

	GameState.score_changed.connect(_on_score_changed)
	GameState.lives_changed.connect(_on_lives_changed)
	GameState.time_changed.connect(_on_time_changed)
	GameState.key_changed.connect(_on_key_changed)
	GameState.orbs_changed.connect(_on_orbs_changed)
	GameState.message_requested.connect(show_message)
	GameState.stamina_changed.connect(_on_stamina_changed)
	GameState.ghost_alert_changed.connect(_on_ghost_alert_changed)
	GameState.key_ready.connect(_on_key_ready)
	EffectManager.effects_changed.connect(_refresh_effects)

	message_label.modulate.a = 0.0
	prompt_label.visible = false
	dark_overlay.color.a = 0.0
	danger_overlay.color.a = 0.0
	damage_overlay.color.a = 0.0
	energy_panel.visible = true

	_on_score_changed(GameState.score)
	_on_lives_changed(GameState.lives)
	_on_time_changed(GameState.time_left)
	_on_key_changed(GameState.has_key)
	_on_orbs_changed(GameState.orbs, GameState.orbs_total)
	_on_stamina_changed(GameState.stamina)
	_on_ghost_alert_changed(GameState.ghost_alert)
	_refresh_effects()
	_apply_screen_state()


func _process(delta: float) -> void:
	_time += delta
	_blink_time += delta
	_update_energy_blink()
	_update_screen_effects()
	_refresh_effects()


func setup_world() -> void:
	# Se fuerza la visibilidad porque la energía debe verse siempre.
	energy_panel.visible = true


func _make_fill_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_right = 5
	style.corner_radius_bottom_left = 5
	return style


func _on_score_changed(value: int) -> void:
	score_label.text = "PUNTUACIÓN   %d" % value


func _on_lives_changed(value: int) -> void:
	lives_display.call("set_lives", value)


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
	elif GameState.key_available:
		key_label.text = "Llave:  DISPONIBLE"
		key_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	else:
		key_label.text = "Llave:  OCULTA (%d orbes)" % GameState.KEY_ORB_REQUIRED
		key_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.66))


func _on_key_ready() -> void:
	_on_key_changed(GameState.has_key)


func _on_orbs_changed(collected: int, total: int) -> void:
	orb_label.text = "Orbes:   %d / %d" % [collected, total]
	crystal_label.text = "Cristales:   %d" % GameState.crystals
	_on_key_changed(GameState.has_key)


func set_objective(text: String) -> void:
	objective_label.text = text


func show_message(text: String, color: Color) -> void:
	message_label.text = text
	message_label.add_theme_color_override("font_color", color)
	message_label.modulate.a = 1.0
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.8)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = true


func hide_prompt() -> void:
	prompt_label.visible = false


func set_ghosts(active: int, total: int) -> void:
	if EffectManager.has("power"):
		ghost_indicator.text = "FANTASMAS: %d / %d  ·  ¡PODER!" % [active, total]
		ghost_indicator.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	else:
		ghost_indicator.text = "FANTASMAS: %d / %d" % [active, total]
		ghost_indicator.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))


func set_darkness(level: float) -> void:
	_darkness = clampf(level, 0.0, 1.0)
	dark_overlay.color.a = _darkness * 0.72
	_apply_screen_state()


func set_danger(level: float) -> void:
	danger_overlay.color.a = clampf(level, 0.0, 1.0) * 0.18


func flash_damage() -> void:
	var peak := 0.24 if GameState.reduce_flashing else 0.38
	damage_overlay.color = Color(0.7, 0.05, 0.05, peak)
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "color:a", 0.0, 0.7)


func flash_ghost(color: Color) -> void:
	var peak := 0.2 if GameState.reduce_flashing else 0.32
	damage_overlay.color = Color(color.r, color.g, color.b, peak)
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "color:a", 0.0, 0.6)


func flash_haunt() -> void:
	var strength := 0.32 if GameState.reduce_flashing else 0.9
	damage_overlay.color = Color(0.78, 0.9, 1.0, strength * 0.9)
	if _damage_tween != null and _damage_tween.is_valid():
		_damage_tween.kill()
	_damage_tween = create_tween()
	_damage_tween.tween_property(damage_overlay, "color:a", 0.0, 0.55)
	if _screen_material != null:
		var flash_value := strength
		var tween := create_tween()
		tween.tween_method(
			func(value: float) -> void: _screen_material.set_shader_parameter("flash", value),
			flash_value, 0.0, 0.6
		)


func _on_stamina_changed(value: float) -> void:
	energy_panel.visible = true
	energy_bar.value = value
	var bucket := 0
	if GameState.stamina_exhausted:
		bucket = 2
	elif value < 25.0:
		bucket = 2
	elif value < 60.0:
		bucket = 1
	if bucket != _energy_bucket:
		_energy_bucket = bucket
		energy_bar.add_theme_stylebox_override("fill", _fill_styles[bucket])

	if GameState.stamina_exhausted:
		energy_status.text = "AGOTADO · recupera el aliento"
		energy_status.add_theme_color_override("font_color", ENERGY_RED)
	elif value < 25.0:
		energy_status.text = "ENERGÍA CRÍTICA · no podrás correr"
		energy_status.add_theme_color_override("font_color", ENERGY_RED)
	elif value < 60.0:
		energy_status.text = "Energía media · corre con cuidado"
		energy_status.add_theme_color_override("font_color", ENERGY_YELLOW)
	elif value >= GameState.MAX_STAMINA - 0.5:
		energy_status.text = "Listo para correr"
		energy_status.add_theme_color_override("font_color", ENERGY_GREEN)
	else:
		energy_status.text = "Recuperando energía..."
		energy_status.add_theme_color_override("font_color", ENERGY_GREEN)


func _update_energy_blink() -> void:
	var low := GameState.stamina < 25.0 or GameState.stamina_exhausted
	if low:
		var rate := 9.0 if GameState.stamina_exhausted else 5.0
		energy_bar.modulate.a = 0.55 + 0.45 * absf(sin(_blink_time * rate))
		energy_status.modulate.a = 0.65 + 0.35 * absf(sin(_blink_time * rate))
	else:
		energy_bar.modulate.a = 1.0
		energy_status.modulate.a = 1.0


func _on_ghost_alert_changed(active: bool) -> void:
	danger_label.visible = active
	if active:
		danger_label.text = "UN FANTASMA ESTÁ CERCA"
	else:
		danger_overlay.color.a = 0.0


func _refresh_effects() -> void:
	if effects_list == null:
		return
	var active := EffectManager.get_active()
	var ids: Array[String] = []
	for entry in active:
		ids.append(str(entry.get("id", "")))
	var signature := "|".join(ids)
	if signature != _effect_signature:
		_effect_signature = signature
		for label in _effect_labels:
			label.queue_free()
		_effect_labels.clear()
		if active.is_empty():
			var empty_label := Label.new()
			empty_label.text = "—"
			empty_label.add_theme_font_size_override("font_size", 12)
			empty_label.add_theme_color_override("font_color", Color(0.55, 0.52, 0.46))
			empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			effects_list.add_child(empty_label)
			_effect_labels.append(empty_label)
		else:
			for i in active.size():
				var label := Label.new()
				label.add_theme_font_size_override("font_size", 13)
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				effects_list.add_child(label)
				_effect_labels.append(label)
	for i in active.size():
		if i >= _effect_labels.size():
			break
		var entry: Dictionary = active[i]
		var label := _effect_labels[i]
		label.text = "%s  %.1f s" % [str(entry.get("label", "EFECTO")), float(entry.get("remaining", 0.0))]
		label.add_theme_color_override("font_color", entry.get("color", Color.WHITE) as Color)
	_update_screen_effects()


func _update_screen_effects() -> void:
	if _screen_material == null:
		return
	_screen_material.set_shader_parameter("power_glow", 1.0 if EffectManager.has("power") else 0.0)
	_screen_material.set_shader_parameter("frost", 1.0 if EffectManager.has("frost") else 0.0)
	_screen_material.set_shader_parameter("blood", 1.0 if EffectManager.has("blood_moon") else 0.0)
	_screen_material.set_shader_parameter("distortion", 0.65 if EffectManager.has("earthquake") else 0.0)
	_screen_material.set_shader_parameter("pulse", _time)


func _apply_screen_state() -> void:
	if _screen_material == null:
		return
	_screen_material.set_shader_parameter("vignette", _darkness * 0.72)


func has_event_effect() -> bool:
	for id in EVENT_EFFECTS:
		if EffectManager.has(id):
			return true
	return false
