class_name Player
extends Entity
## Aileen's body: move_* actions drive velocity and facing.

## Placeholder, px/s (5 tiles/s). Moves to the Form resource with #39.
@export var speed: float = 80.0


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = direction * speed
	if direction != Vector2.ZERO:
		facing = direction.normalized()
	move_and_slide()
	update_animation()
