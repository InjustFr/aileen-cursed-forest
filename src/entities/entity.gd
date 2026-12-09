class_name Entity
extends CharacterBody2D
## Shared base of Player and Enemy: facing, the idle/walk/flip animation switch and the died hook.

## Emitted once when this entity dies; the concrete entity emits it. Anything that removes an enemy from play emits this first (Arena counts it).
signal died

## Last direction moved toward, unit length.
var facing: Vector2 = Vector2.DOWN
## May be null or have no SpriteFrames: the entity still works.
@export var sprite: AnimatedSprite2D


## Top-down: floating mode has no floor, ceiling, floor snap or platform velocity.
func _init() -> void:
	motion_mode = MOTION_MODE_FLOATING


## Call once per physics frame, after move_and_slide().
func update_animation() -> void:
	if sprite == null:
		return
	# Assumes the art faces right. Purely vertical facing keeps the last flip.
	if facing.x != 0.0:
		sprite.flip_h = facing.x < 0.0
	var anim: StringName = &"walk" if velocity != Vector2.ZERO else &"idle"
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
