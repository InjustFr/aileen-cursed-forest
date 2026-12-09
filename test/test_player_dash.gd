extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"aim_up", &"dash", &"light_attack",
]
const DURATION: float = 0.1
const COOLDOWN: float = 0.2

var player: Player
var dash_frame_travel: float


func before_each() -> void:
	player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	player.dash_duration = DURATION
	player.dash_cooldown = COOLDOWN
	dash_frame_travel = player.dash_distance / DURATION / 60.0
	watch_signals(player)


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	await wait_physics_frames(2)


func _press_dash() -> void:
	Input.action_press(&"dash")
	await wait_physics_frames(2)
	Input.action_release(&"dash")


func _finish_dash() -> void:
	await wait_seconds(DURATION + 0.1)


func _attack(source: Node2D = null, knockback: float = 0.0) -> Attack:
	var attack: Attack = Attack.new()
	attack.damage = 1
	attack.knockback = knockback
	attack.source = source
	return attack


func test_exports_have_placeholder_defaults() -> void:
	var fresh: Player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	assert_eq(fresh.dash_distance, 48.0)
	assert_eq(fresh.dash_duration, 0.15)
	assert_eq(fresh.dash_cooldown, 0.4)
	assert_eq(fresh.dash_direction, Player.DashDirection.MOVEMENT)


func test_dash_follows_movement_input() -> void:
	Input.action_press(&"move_right")
	await _press_dash()
	Input.action_release(&"move_right")
	await _finish_dash()
	assert_signal_emit_count(player, "dashed", 1)
	assert_signal_emitted_with_parameters(player, "dashed", [Vector2.RIGHT])
	assert_eq(player.facing, Vector2.RIGHT)
	assert_almost_eq(player.position.x, player.dash_distance, dash_frame_travel * 2.0)
	assert_almost_eq(player.position.y, 0.0, 0.01)


func test_standing_still_dashes_along_facing() -> void:
	await _press_dash()
	await _finish_dash()
	assert_signal_emitted_with_parameters(player, "dashed", [Vector2.DOWN])
	assert_almost_eq(player.position.y, player.dash_distance, dash_frame_travel * 2.0)


func test_dash_after_walking_left_uses_facing() -> void:
	Input.action_press(&"move_left")
	await wait_physics_frames(2)
	Input.action_release(&"move_left")
	await wait_physics_frames(2)
	await _press_dash()
	assert_signal_emitted_with_parameters(player, "dashed", [Vector2.LEFT])


func test_aim_source_uses_aim_and_falls_back_to_facing() -> void:
	player.dash_direction = Player.DashDirection.AIM
	player.using_pad = true
	Input.action_press(&"aim_up")
	Input.action_press(&"move_right")
	await wait_physics_frames(2)
	await _press_dash()
	assert_signal_emitted_with_parameters(player, "dashed", [Vector2.UP])
	Input.action_release(&"aim_up")
	Input.action_release(&"move_right")
	await _finish_dash()
	await wait_seconds(COOLDOWN + 0.1)
	player.facing = Vector2.LEFT
	await wait_physics_frames(1)
	await _press_dash()
	assert_eq(get_signal_parameters(player, "dashed", 1), [Vector2.LEFT])


func test_half_tilt_still_covers_full_distance() -> void:
	Input.action_press(&"move_right", 0.5)
	await _press_dash()
	Input.action_release(&"move_right")
	await _finish_dash()
	assert_almost_eq(player.position.x, player.dash_distance, dash_frame_travel * 2.0)


func test_invulnerable_during_dash_vulnerable_after() -> void:
	player.hurtbox.iframe_duration = 0.0
	await _press_dash()
	assert_true(player.hurtbox.invulnerable)
	var before: int = player.health.current
	assert_false(player.hurtbox.receive(_attack()))
	assert_eq(player.health.current, before)
	await _finish_dash()
	assert_true(player.hurtbox.receive(_attack()))
	assert_eq(player.health.current, before - 1)


func test_no_hurtbox_still_dashes() -> void:
	player.hurtbox = null
	await _press_dash()
	await _finish_dash()
	assert_gt(player.position.y, 0.0)


func test_input_mid_dash_is_ignored_then_stops() -> void:
	Input.action_press(&"move_right")
	await _press_dash()
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	await wait_physics_frames(2)
	assert_eq(player.velocity.normalized(), Vector2.RIGHT)
	assert_almost_eq(player.velocity.length(), player.dash_distance / DURATION, 0.01)
	Input.action_release(&"move_up")
	await _finish_dash()
	assert_eq(player.velocity, Vector2.ZERO)


func test_no_second_dash_during_dash_or_cooldown_then_dashes_again() -> void:
	await _press_dash()
	await _press_dash()
	assert_signal_emit_count(player, "dashed", 1)
	await _finish_dash()
	await _press_dash()
	assert_signal_emit_count(player, "dashed", 1)
	await wait_seconds(COOLDOWN + 0.1)
	await _press_dash()
	assert_signal_emit_count(player, "dashed", 2)


func test_zero_cooldown_allows_dash_right_after() -> void:
	player.dash_cooldown = 0.0
	await _press_dash()
	await _finish_dash()
	await _press_dash()
	assert_signal_emit_count(player, "dashed", 2)


func test_no_dash_during_knockback_and_no_replay() -> void:
	var source: Node2D = add_child_autofree(Node2D.new())
	source.position = Vector2(-50, 0)
	player.hurtbox.receive(_attack(source, 200.0))
	Input.action_press(&"dash")
	await wait_physics_frames(2)
	Input.action_release(&"dash")
	assert_signal_not_emitted(player, "dashed")
	await wait_seconds(player.knockback_duration + 0.2)
	assert_signal_not_emitted(player, "dashed")


func test_no_dash_when_dead() -> void:
	player.hurtbox.receive(_attack(null, 0.0))
	player.health.current = 0
	await wait_physics_frames(2)
	var at: Vector2 = player.position
	await _press_dash()
	assert_signal_not_emitted(player, "dashed")
	assert_eq(player.position, at)


func test_death_mid_dash_clears_dash_state() -> void:
	await _press_dash()
	player.health.current = 0
	await _finish_dash()
	var at: Vector2 = player.position
	await wait_physics_frames(3)
	assert_eq(player.velocity, Vector2.ZERO)
	assert_eq(player.position, at)


func test_zero_distance_or_duration_does_nothing_and_starts_no_cooldown() -> void:
	player.dash_distance = 0.0
	await _press_dash()
	player.dash_distance = 48.0
	player.dash_duration = 0.0
	await _press_dash()
	player.dash_duration = DURATION
	await _press_dash()
	assert_signal_emit_count(player, "dashed", 1)


func test_wall_stops_dash_short() -> void:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.set_collision_layer_value(1, true)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(10, 200)
	shape.shape = rect
	wall.add_child(shape)
	wall.position = Vector2(30, 13)
	add_child_autofree(wall)
	Input.action_press(&"move_right")
	await _press_dash()
	Input.action_release(&"move_right")
	await _finish_dash()
	assert_lt(player.position.x, 25.0)


func test_swing_during_dash_and_dash_completes() -> void:
	player.using_pad = true
	Input.action_press(&"move_right")
	await _press_dash()
	Input.action_release(&"move_right")
	Input.action_press(&"light_attack")
	await wait_physics_frames(2)
	assert_true(player.light_attack.busy)
	await _finish_dash()
	assert_almost_eq(player.position.x, player.dash_distance, dash_frame_travel * 2.0)
