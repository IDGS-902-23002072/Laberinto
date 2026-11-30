extends Area3D
## Trampa de pinchos: daña al jugador con un intervalo seguro entre golpes.

@export var damage_interval := 2.0

@onready var light: OmniLight3D = $OmniLight3D
@onready var spikes: Node3D = $Visual/Spikes

var _bodies: Array[Node3D] = []
var _cooldown := 0.0
var _time := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_time += delta
	if spikes != null:
		spikes.rotation.y += delta * 0.7
	if light != null:
		light.light_energy = 1.0 + sin(_time * 5.0) * 0.3 + sin(_time * 13.0) * 0.12

	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown <= 0.0 and not _bodies.is_empty():
		for body in _bodies:
			if is_instance_valid(body) and body.has_method("take_damage"):
				body.take_damage()
				_cooldown = damage_interval
				break


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not _bodies.has(body):
		_bodies.append(body)


func _on_body_exited(body: Node3D) -> void:
	_bodies.erase(body)
