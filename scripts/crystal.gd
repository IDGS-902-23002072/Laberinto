extends Collectible
## Cristal de energía: vale más puntos que una moneda.


func _ready() -> void:
	item_type = "crystal"
	effect_color = Color(0.4, 0.95, 1.0, 1.0)
	bob_height = 0.18
	super._ready()
