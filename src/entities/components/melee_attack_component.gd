class_name MeleeAttackComponent
extends Node

@export var hitbox: HitboxComponent
@export var shape: CollisionShape2D
@export var offset: float = 14.0
@export var active_time: float = 0.1
@export var recovery_time: float = 0.25

var busy: bool = false
var _timer: Timer


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timeout)
	add_child(_timer)
	_set_active(false)


func trigger(direction: Vector2) -> bool:
	if busy or direction == Vector2.ZERO:
		return false
	busy = true
	hitbox.position = direction.normalized() * offset
	hitbox.rotation = direction.angle()
	_set_active(true)
	if active_time > 0.0:
		_timer.start(active_time)
	else:
		_on_timeout()
	return true


func _set_active(active: bool) -> void:
	shape.disabled = not active
	hitbox.visible = active


func _on_timeout() -> void:
	if hitbox.visible:
		_set_active(false)
		if recovery_time > 0.0:
			_timer.start(recovery_time)
		else:
			busy = false
	else:
		busy = false
