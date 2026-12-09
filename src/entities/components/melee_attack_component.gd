class_name MeleeAttackComponent
extends Node

@export var hitbox: HitboxComponent
@export var shape: CollisionShape2D
@export var offset: float = 14.0
@export var windup_time: float = 0.0
@export var active_time: float = 0.1
@export var recovery_time: float = 0.25
@export var sound: AudioStreamPlayer2D

enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

var busy: bool:
	get:
		return _phase != Phase.IDLE
var _phase: Phase = Phase.IDLE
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
	hitbox.position = direction.normalized() * offset
	hitbox.rotation = direction.angle()
	_phase = Phase.WINDUP
	if windup_time > 0.0:
		_timer.start(windup_time)
	else:
		_begin_active()
	if sound:
		sound.play()
	return true


func cancel() -> void:
	_timer.stop()
	shape.set_deferred(&"disabled", true)
	hitbox.visible = false
	_phase = Phase.IDLE


func _begin_active() -> void:
	_phase = Phase.ACTIVE
	_set_active(true)
	if active_time > 0.0:
		_timer.start(active_time)
	else:
		_on_timeout()


func _set_active(active: bool) -> void:
	shape.disabled = not active
	hitbox.visible = active


func _on_timeout() -> void:
	match _phase:
		Phase.WINDUP:
			_begin_active()
		Phase.ACTIVE:
			_set_active(false)
			_phase = Phase.RECOVERY
			if recovery_time > 0.0:
				_timer.start(recovery_time)
			else:
				_phase = Phase.IDLE
		Phase.RECOVERY:
			_phase = Phase.IDLE
