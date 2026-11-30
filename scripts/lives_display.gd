extends Control
## Corazones dibujados por código para mostrar las vidas restantes.

var _lives := 3
var _max_lives := 3


func _ready() -> void:
	GameState.lives_changed.connect(set_lives)
	resized.connect(queue_redraw)
	set_lives(GameState.lives)


func set_lives(value: int) -> void:
	_lives = clampi(value, 0, _max_lives)
	queue_redraw()


func _draw() -> void:
	var radius := minf(size.y * 0.26, 13.0)
	var spacing := radius * 3.3
	var total_width := spacing * (_max_lives - 1)
	var start_x := size.x * 0.5 - total_width * 0.5
	var center_y := size.y * 0.55

	for i in _max_lives:
		var center := Vector2(start_x + spacing * i, center_y)
		var color := Color(0.9, 0.22, 0.24) if i < _lives else Color(0.22, 0.16, 0.16, 0.9)
		_draw_heart(center, radius, color)


func _draw_heart(center: Vector2, radius: float, color: Color) -> void:
	var left := center + Vector2(-radius * 0.52, -radius * 0.22)
	var right := center + Vector2(radius * 0.52, -radius * 0.22)
	draw_circle(left, radius * 0.62, color)
	draw_circle(right, radius * 0.62, color)
	var points := PackedVector2Array([
		center + Vector2(-radius * 1.05, -radius * 0.05),
		center + Vector2(radius * 1.05, -radius * 0.05),
		center + Vector2(0.0, radius * 1.15),
	])
	draw_colored_polygon(points, color)
