class_name ResourceComponent
extends Node
## Generic current/max value (health, mana). Clamps before emitting; depleted fires once per drop to 0.

signal changed(value: int, maximum: int)
signal depleted

@export var max_value: int = 10  # placeholder

var current: int = 0:
	set(value):
		var clamped: int = clampi(value, 0, max_value)
		if clamped == current:
			return
		current = clamped
		changed.emit(current, max_value)
		if current == 0:
			depleted.emit()


func _ready() -> void:
	current = max_value
