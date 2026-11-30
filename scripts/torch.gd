extends OmniLight3D
## Luz de antorcha con parpadeo suave.

@export var base_energy := 1.7
@export var flicker_speed := 7.0

var _time := 0.0


func _ready() -> void:
	_time = randf() * 20.0


func _process(delta: float) -> void:
	_time += delta
	light_energy = base_energy * (0.86 + sin(_time * flicker_speed) * 0.1 + sin(_time * flicker_speed * 2.7) * 0.05)
