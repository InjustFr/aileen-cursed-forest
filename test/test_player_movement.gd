extends GutTest
## Player movement driven by move_* actions.

const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]

var player: Player


func before_each() -> void:
	player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func test_no_input_stands_still() -> void:
	await wait_physics_frames(2)
	assert_eq(player.velocity, Vector2.ZERO)
	assert_eq(player.facing, Vector2.DOWN)
	assert_eq(player.position, Vector2.ZERO)


func test_each_action_moves_and_faces_its_direction() -> void:
	var expected: Dictionary[StringName, Vector2] = {
		&"move_up": Vector2.UP, &"move_down": Vector2.DOWN,
		&"move_left": Vector2.LEFT, &"move_right": Vector2.RIGHT,
	}
	for action: StringName in expected:
		player.position = Vector2.ZERO
		Input.action_press(action)
		await wait_physics_frames(2)
		assert_eq(player.velocity, expected[action] * player.speed, action)
		assert_eq(player.facing, expected[action], action)
		assert_ne(player.position, Vector2.ZERO, action)
		Input.action_release(action)


func test_diagonal_is_normalised() -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	await wait_physics_frames(2)
	assert_almost_eq(player.velocity.length(), player.speed, 0.01)
	assert_almost_eq(player.facing, Vector2(1, 1).normalized(), Vector2.ONE * 0.001)


func test_release_stops_and_keeps_facing() -> void:
	Input.action_press(&"move_left")
	await wait_physics_frames(2)
	Input.action_release(&"move_left")
	await wait_physics_frames(2)
	assert_eq(player.velocity, Vector2.ZERO)
	assert_eq(player.facing, Vector2.LEFT)


func test_opposite_keys_cancel() -> void:
	Input.action_press(&"move_left")
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	assert_eq(player.velocity, Vector2.ZERO)
	assert_eq(player.facing, Vector2.DOWN)


func test_analog_tilt_scales_speed_and_deadzone_stands_still() -> void:
	Input.action_press(&"move_right", 0.5)
	await wait_physics_frames(2)
	assert_between(player.velocity.x, 0.001, player.speed - 0.001)
	Input.action_release(&"move_right")
	Input.action_press(&"move_right", 0.1)
	await wait_physics_frames(2)
	assert_eq(player.velocity, Vector2.ZERO)


func test_wall_stops_player() -> void:
	var wall := StaticBody2D.new()
	wall.set_collision_layer_value(1, true)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 200)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(30, 13)
	add_child_autofree(wall)
	Input.action_press(&"move_right")
	await wait_physics_frames(60)
	assert_lt(player.position.x, 25.0, "player must stay left of the wall")
	assert_eq(player.get_real_velocity(), Vector2.ZERO)
	assert_eq(player.facing, Vector2.RIGHT)


func test_player_scene_uses_floating_motion_mode() -> void:
	assert_eq(player.motion_mode, CharacterBody2D.MOTION_MODE_FLOATING)


func test_collision_layers() -> void:
	assert_true(player.get_collision_layer_value(2))
	assert_false(player.get_collision_layer_value(1))
	assert_false(player.get_collision_layer_value(3))
	assert_true(player.get_collision_mask_value(1))
	assert_true(player.get_collision_mask_value(3))
	assert_false(player.get_collision_mask_value(2))
