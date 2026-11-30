extends Collectible
## Moneda dorada del laberinto.


func _ready() -> void:
	item_type = "coin"
	effect_color = Color(1.0, 0.82, 0.3, 1.0)
	super._ready()
