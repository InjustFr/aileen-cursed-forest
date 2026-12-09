class_name TargetDummy
extends Enemy
## Static enemy that takes damage and never dies: it refills its health as soon as it hits 0.

@export var health: ResourceComponent


func _ready() -> void:
	if health:
		health.depleted.connect(_refill)


func _refill() -> void:
	health.current = health.max_value
