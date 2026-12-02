extends Node
## Director central de efectos temporales. Mantiene como máximo dos efectos
## activos: si llega uno nuevo con el cupo lleno, sustituye al más antiguo.
## Los eventos del laberinto y los cristales de poder pasan por aquí.

signal effects_changed
signal effect_started(id: String)
signal effect_ended(id: String)

const MAX_ACTIVE := 2

const LABELS := {
	"power": "PODER",
	"blackout": "APAGÓN",
	"blood_moon": "LUNA DE SANGRE",
	"fog": "NIEBLA",
	"earthquake": "TERREMOTO",
	"storm": "TORMENTA",
	"frost": "ESCARCHA",
}

const COLORS := {
	"power": Color(0.42, 0.95, 1.0),
	"blackout": Color(0.55, 0.62, 0.9),
	"blood_moon": Color(1.0, 0.35, 0.3),
	"fog": Color(0.75, 0.82, 0.8),
	"earthquake": Color(0.85, 0.65, 0.35),
	"storm": Color(0.8, 0.9, 1.0),
	"frost": Color(0.55, 0.85, 1.0),
}

var _effects: Dictionary = {}
var _order: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func apply(id: String, duration: float, label: String = "", color: Color = Color.WHITE) -> void:
	if duration <= 0.0:
		return
	if _effects.has(id):
		var current: Dictionary = _effects[id]
		current["duration"] = duration
		current["remaining"] = duration
		if not label.is_empty():
			current["label"] = label
		if color != Color.WHITE:
			current["color"] = color
		effects_changed.emit()
		return

	while _order.size() >= MAX_ACTIVE:
		var oldest: String = _order[0]
		_order.remove_at(0)
		_effects.erase(oldest)
		effect_ended.emit(oldest)

	var final_label: String = label if not label.is_empty() else str(LABELS.get(id, id.to_upper()))
	var final_color: Color = color if color != Color.WHITE else COLORS.get(id, Color.WHITE) as Color
	_effects[id] = {
		"duration": duration,
		"remaining": duration,
		"label": final_label,
		"color": final_color,
	}
	_order.append(id)
	effect_started.emit(id)
	effects_changed.emit()


func clear(id: String) -> void:
	if not _effects.has(id):
		return
	_effects.erase(id)
	_order.erase(id)
	effect_ended.emit(id)
	effects_changed.emit()


func clear_all() -> void:
	for id in _order.duplicate():
		effect_ended.emit(str(id))
	_effects.clear()
	_order.clear()
	effects_changed.emit()


func has(id: String) -> bool:
	return _effects.has(id)


func remaining(id: String) -> float:
	if not _effects.has(id):
		return 0.0
	return float(_effects[id].get("remaining", 0.0))


func get_color(id: String) -> Color:
	if not _effects.has(id):
		return Color.WHITE
	return _effects[id].get("color", Color.WHITE)


func get_active() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for id in _order:
		if not _effects.has(id):
			continue
		var entry: Dictionary = _effects[id]
		items.append({
			"id": id,
			"label": entry.get("label", id.to_upper()),
			"color": entry.get("color", Color.WHITE),
			"remaining": float(entry.get("remaining", 0.0)),
			"duration": float(entry.get("duration", 1.0)),
		})
	return items


func _process(delta: float) -> void:
	if _effects.is_empty():
		return
	var changed := false
	for id in _order.duplicate():
		if not _effects.has(id):
			continue
		var entry: Dictionary = _effects[id]
		entry["remaining"] = float(entry.get("remaining", 0.0)) - delta
		if float(entry["remaining"]) <= 0.0:
			_effects.erase(id)
			_order.erase(id)
			effect_ended.emit(str(id))
			changed = true
	if changed:
		effects_changed.emit()
