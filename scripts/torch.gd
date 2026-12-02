extends OmniLight3D
## Luz de antorcha con parpadeo suave. AtmosphereController ajusta
## `attenuation` para apagones, niebla y otros eventos sin pelear con
## el parpadeo propio de la llama.

@export var base_energy := 1.7
@export var flicker_speed := 7.0

var attenuation := 1.0
var _time := 0.0


func _ready() -> void:
	add_to_group("torches")
	_time = randf() * 20.0


func _process(delta: float) -> void:
	_time += delta
	var flicker := 0.86 + sin(_time * flicker_speed) * 0.1 + sin(_time * flicker_speed * 2.7) * 0.05
	light_energy = base_energy * flicker * attenuation
