extends GutTest
## Aileen shows the same static aileen.png pose in every state, flipped with facing.

const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]

var player: Player
var sprite: AnimatedSprite2D


func before_each() -> void:
	player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)
	sprite = player.sprite


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func test_frames_are_one_shared_looping_pose() -> void:
	var frames := sprite.sprite_frames
	assert_eq(frames.get_animation_names().size(), 2)
	var textures: Array[Texture2D] = []
	for anim: StringName in [&"idle", &"walk"]:
		assert_true(frames.get_animation_loop(anim), anim)
		assert_eq(frames.get_frame_count(anim), 1, anim)
		textures.append(frames.get_frame_texture(anim, 0))
	assert_same(textures[0], textures[1])
	var atlas := textures[0] as AtlasTexture
	assert_eq(atlas.atlas.resource_path, "res://assets/aileen.png")
	assert_eq(atlas.region, Rect2(16, 16, 32, 32))


func test_shows_and_plays_idle_before_any_physics_frame() -> void:
	assert_eq(sprite.animation, &"idle")
	assert_eq(sprite.autoplay, "idle")
	assert_true(sprite.is_playing())


func test_idle_not_flipped() -> void:
	await wait_physics_frames(2)
	assert_eq(sprite.animation, &"idle")
	assert_true(sprite.is_playing())
	assert_false(sprite.flip_h)


func test_flip_follows_horizontal_facing_only() -> void:
	Input.action_press(&"move_left")
	await wait_physics_frames(2)
	assert_eq(sprite.animation, &"walk")
	assert_true(sprite.flip_h)
	assert_true(sprite.is_playing())
	Input.action_release(&"move_left")
	Input.action_press(&"move_down")
	await wait_physics_frames(2)
	assert_true(sprite.flip_h, "vertical move keeps the last flip")
	Input.action_release(&"move_down")
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	assert_false(sprite.flip_h)


func test_walking_keeps_playing_single_frame() -> void:
	Input.action_press(&"move_right")
	for i in 30:
		await wait_physics_frames(1)
		assert_true(sprite.is_playing())
	assert_eq(sprite.animation, &"walk")
	assert_eq(sprite.frame, 0)
