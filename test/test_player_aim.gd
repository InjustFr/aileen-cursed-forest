extends GutTest
## Player.aim: mouse position in keyboard mode, right stick in pad mode.

const ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"aim_up", &"aim_down", &"aim_left", &"aim_right",
]

var player: Player
var _axes_moved: Array[JoyAxis] = []


func before_each() -> void:
	assert_false(Input.is_physical_key_pressed(KEY_A), "a previous test left KEY_A held")
	player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	for axis: JoyAxis in _axes_moved:
		var rest := InputEventJoypadMotion.new()
		rest.axis = axis
		rest.axis_value = 0.0
		Input.parse_input_event(rest)
	if not _axes_moved.is_empty():
		await wait_frames(2)  # the rest events must land before the next test presses actions
	_axes_moved.clear()


func _send_axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	_axes_moved.append(axis)
	Input.parse_input_event(event)
	await wait_frames(2)


func test_fresh_player() -> void:
	assert_eq(player.aim, Vector2.DOWN)
	assert_false(player.using_pad)


func test_mouse_aims_at_cursor() -> void:
	player.update_aim(player.global_position + Vector2(30, 0))
	assert_eq(player.aim, Vector2.RIGHT)
	player.update_aim(player.global_position + Vector2(10, -10))
	assert_almost_eq(player.aim, Vector2(1, -1).normalized(), Vector2.ONE * 0.001)


func test_cursor_on_player_keeps_aim() -> void:
	player.update_aim(player.global_position + Vector2(0, -20))
	for offset: Vector2 in [Vector2.ZERO, Vector2(0.5, 0.5)]:
		player.update_aim(player.global_position + offset)
		assert_eq(player.aim, Vector2.UP)
		assert_almost_eq(player.aim.length(), 1.0, 0.001)


func test_aim_tracks_relative_position() -> void:
	var cursor := Vector2(50, 0)
	player.update_aim(cursor)
	assert_eq(player.aim, Vector2.RIGHT)
	player.position = Vector2(100, 0)
	player.update_aim(cursor)
	assert_eq(player.aim, Vector2.LEFT)


func test_mouse_does_not_change_facing_or_flip() -> void:
	player.update_aim(player.global_position + Vector2(-30, 0))
	await wait_physics_frames(2)
	assert_eq(player.facing, Vector2.DOWN)
	assert_false(player.sprite.flip_h)


func test_device_switch() -> void:
	var button := InputEventJoypadButton.new()
	Input.parse_input_event(button)
	await wait_frames(2)
	assert_true(player.using_pad)
	Input.parse_input_event(InputEventMouseMotion.new())
	await wait_frames(2)
	assert_false(player.using_pad)
	Input.parse_input_event(button)
	await wait_frames(2)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_A
	key.pressed = true
	Input.parse_input_event(key)
	await wait_frames(2)
	assert_false(player.using_pad)
	key.pressed = false  # Input keeps the physical key held otherwise, leaking into later tests
	Input.parse_input_event(key)
	await wait_frames(2)


func test_joypad_motion_needs_threshold() -> void:
	await _send_axis(JOY_AXIS_RIGHT_X, 0.3)
	assert_false(player.using_pad, "0.3 is drift")
	await _send_axis(JOY_AXIS_RIGHT_X, 0.6)
	assert_true(player.using_pad)


func test_pad_aims_with_right_stick() -> void:
	player.using_pad = true
	Input.action_press(&"aim_left")
	await wait_physics_frames(2)
	assert_eq(player.aim, Vector2.LEFT)
	Input.action_release(&"aim_left")
	Input.action_press(&"aim_up", 0.5)
	await wait_physics_frames(2)
	assert_almost_eq(player.aim, Vector2.UP, Vector2.ONE * 0.001)


func test_pad_stick_at_rest_follows_facing() -> void:
	player.using_pad = true
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	assert_eq(player.aim, Vector2.RIGHT)
	Input.action_release(&"move_right")
	await wait_physics_frames(2)
	assert_eq(player.aim, Vector2.RIGHT)
