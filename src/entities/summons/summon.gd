class_name Summon
extends Entity

@export var health: ResourceComponent
@export var lifetime: float = 10.0

var _gone: bool = false


func _ready() -> void:
	if health:
		health.depleted.connect(_vanish)
	if lifetime > 0.0:
		var timer: Timer = Timer.new()
		timer.one_shot = true
		timer.timeout.connect(_vanish)
		add_child(timer)
		timer.start(lifetime)


func _vanish() -> void:
	if _gone:
		return
	_gone = true
	died.emit()
	queue_free()
