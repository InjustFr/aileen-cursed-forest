extends GutTest
## Entity animation switch on a bare Entity.

var entity: Entity
var sprite: AnimatedSprite2D


func before_each() -> void:
	entity = add_child_autofree(Entity.new())
	sprite = add_child_autofree(AnimatedSprite2D.new())
	entity.sprite = sprite
	var frames := SpriteFrames.new()
	for anim: StringName in [&"idle", &"walk"]:
		frames.add_animation(anim)
		frames.add_frame(anim, PlaceholderTexture2D.new())  # play() ignores empty animations
		frames.add_frame(anim, PlaceholderTexture2D.new())
	sprite.sprite_frames = frames


func test_walk_when_moving_idle_when_still() -> void:
	entity.velocity = Vector2.RIGHT
	entity.update_animation()
	assert_eq(sprite.animation, &"walk")
	entity.velocity = Vector2.ZERO
	entity.update_animation()
	assert_eq(sprite.animation, &"idle")


func test_does_not_restart_playing_animation() -> void:
	entity.velocity = Vector2.RIGHT
	entity.update_animation()
	sprite.frame = 1
	entity.update_animation()
	assert_eq(sprite.frame, 1, "same animation must not restart")


func test_flip_follows_facing_x() -> void:
	entity.facing = Vector2.LEFT
	entity.update_animation()
	assert_true(sprite.flip_h)
	entity.facing = Vector2.UP
	entity.update_animation()
	assert_true(sprite.flip_h, "vertical facing keeps the flip")
	entity.facing = Vector2.RIGHT
	entity.update_animation()
	assert_false(sprite.flip_h)


func test_missing_sprite_frames_or_animation_is_silent() -> void:
	entity.velocity = Vector2.RIGHT
	sprite.sprite_frames = SpriteFrames.new()
	entity.update_animation()
	sprite.sprite_frames = null
	entity.update_animation()
	entity.sprite = null
	entity.update_animation()
	assert_true(true, "no error raised")


func test_walk_missing_from_frames_is_skipped() -> void:
	sprite.sprite_frames.remove_animation(&"walk")
	entity.velocity = Vector2.RIGHT
	entity.update_animation()
	assert_ne(sprite.animation, &"walk")


func test_entity_uses_floating_motion_mode() -> void:
	assert_eq(entity.motion_mode, CharacterBody2D.MOTION_MODE_FLOATING)


func test_enemy_uses_floating_motion_mode() -> void:
	var enemy: Enemy = add_child_autofree(Enemy.new())
	assert_eq(enemy.motion_mode, CharacterBody2D.MOTION_MODE_FLOATING)
