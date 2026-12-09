class_name Projectile
extends Node2D

@export var speed: float = 120.0  # keep below ~900 px/s or a 16 px wall can be skipped
@export var lifetime: float = 5.0
@export var hitbox: HitboxComponent

var direction: Vector2 = Vector2.ZERO


func launch(container: Node, at: Vector2, toward: Vector2, source: Node2D) -> void:
	direction = toward.normalized()
	rotation = toward.angle()
	hitbox.source = source
	container.add_child(self)
	global_position = at


func _ready() -> void:
	hitbox.landed.connect(_on_landed)
	hitbox.body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)  # false: not while paused


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _on_landed(_hurtbox: HurtboxComponent) -> void:
	queue_free()


func _on_body_entered(_body: Node2D) -> void:
	queue_free()
