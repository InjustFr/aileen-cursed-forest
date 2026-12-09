class_name Projectile
extends Node2D
## Enemy shot: flies straight, hurts through its HitboxComponent, freed on a landed hit, a wall or after `lifetime`.

@export var speed: float = 120.0  # placeholder, px/s; keep below ~900 or a 16 px wall can be skipped
@export var lifetime: float = 5.0  # placeholder, s; leak guard, not a range mechanic
@export var hitbox: HitboxComponent

var direction: Vector2 = Vector2.ZERO


## Adds the projectile under `container` (never the shooter's parent) at global `at`, flying toward `toward`.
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
