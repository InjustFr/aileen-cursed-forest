class_name TargetDummy
extends Enemy

@export var health: ResourceComponent


func _ready() -> void:
	if health:
		health.depleted.connect(_refill)


func _refill() -> void:
	health.current = health.max_value
