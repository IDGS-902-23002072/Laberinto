extends Control
## Arte decorativo animado del menú: anillos rúnicos y brasas flotantes.

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var gold := Color(0.85, 0.66, 0.32)

	for i in 3:
		var radius := 210.0 + i * 70.0
		var start := _time * (0.08 + i * 0.03) * (1.0 if i % 2 == 0 else -1.0)
		draw_arc(center, radius, start, start + TAU * 0.78, 96, Color(gold.r, gold.g, gold.b, 0.10 - i * 0.02), 2.0, true)

	for i in 28:
		var angle := TAU * float(i) / 28.0 + _time * 0.04
		var direction := Vector2(cos(angle), sin(angle))
		draw_line(center + direction * 250.0, center + direction * 420.0, Color(gold.r, gold.g, gold.b, 0.045), 1.0, true)

	for i in 44:
		var seed_x := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var seed_y := fposmod(sin(float(i) * 78.233) * 12345.678, 1.0)
		var rise := fposmod(seed_y - _time * 0.018 * (0.6 + fposmod(float(i) * 0.17, 1.0)), 1.0)
		var position := Vector2(seed_x * size.x, rise * size.y)
		var twinkle := 0.18 + 0.22 * (0.5 + 0.5 * sin(_time * 2.4 + float(i)))
		var radius := 1.2 + fposmod(float(i) * 0.37, 1.0) * 2.2
		draw_circle(position, radius, Color(1.0, 0.76, 0.36, twinkle))

	var diamond := PackedVector2Array([
		center + Vector2(0.0, -140.0),
		center + Vector2(95.0, 0.0),
		center + Vector2(0.0, 140.0),
		center + Vector2(-95.0, 0.0),
	])
	draw_polyline(diamond, Color(gold.r, gold.g, gold.b, 0.10), 2.0, true)
