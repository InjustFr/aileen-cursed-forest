class_name Entity
extends CharacterBody2D

signal died

var facing: Vector2 = Vector2.DOWN
@export var sprite: AnimatedSprite2D


func _init() -> void:
	motion_mode = MOTION_MODE_FLOATING


func update_animation() -> void:
	if sprite == null:
		return
	# assumes the art faces right; a purely vertical facing keeps the last flip
	if facing.x != 0.0:
		sprite.flip_h = facing.x < 0.0
	var anim: StringName = &"walk" if velocity != Vector2.ZERO else &"idle"
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)
