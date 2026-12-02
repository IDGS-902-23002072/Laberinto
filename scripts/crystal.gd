extends Collectible
## Cristal de poder: otorga 8 segundos para perseguir y dispersar fantasmas.
## A diferencia de los orbes, reaparece pasado un tiempo para no agotar
## el recurso principal de la cacería.

const RESPAWN_SECONDS := 22.0

var _respawning := false


func _ready() -> void:
	item_type = "crystal"
	effect_color = Color(0.4, 0.95, 1.0, 1.0)
	bob_height = 0.18
	super._ready()


func _collect() -> void:
	if _collected or _respawning:
		return
	_collected = true
	monitoring = false
	visible = false
	GameState.add_crystal()
	EffectManager.apply("power", GameState.POWER_DURATION)
	Sfx.play("power")
	_spawn_burst()
	_respawning = true
	get_tree().create_timer(RESPAWN_SECONDS).timeout.connect(_respawn)


func _respawn() -> void:
	if not is_instance_valid(self):
		return
	_respawning = false
	_collected = false
	visible = true
	monitoring = true
	Sfx.play_3d("crystal", global_position, 1.1)
