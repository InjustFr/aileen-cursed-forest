extends Enemy
## Test-only enemy that dies: emits died and frees itself when its health depletes (TargetDummy never dies).


func _ready() -> void:
	var health: ResourceComponent = ResourceComponent.new()
	add_child(health)
	health.depleted.connect(_die)


func _die() -> void:
	died.emit()
	queue_free()
