extends GutTest

const PLAYER_HITBOX_BIT: int = 4
const ACTIVE: float = 0.1
const RECOVERY: float = 0.2

var player: Player
var melee: MeleeAttackComponent
var hitbox: HitboxComponent


func before_each() -> void:
	player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)
	player.using_pad = true
	melee = player.light_attack
	hitbox = melee.hitbox
	melee.active_time = ACTIVE
	melee.recovery_time = RECOVERY


func after_each() -> void:
	Input.action_release(&"light_attack")
	await wait_physics_frames(2)


func _target(at: Vector2, iframe: float = 0.0) -> ResourceComponent:
	var health: ResourceComponent = ResourceComponent.new()
	health.max_value = 100
	add_child_autofree(health)
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.iframe_duration = iframe
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 8
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(4, 4)
	shape.shape = rect
	hurtbox.add_child(shape)
	hurtbox.global_position = player.global_position + at
	add_child_autofree(hurtbox)
	return health


func _press() -> void:
	Input.action_press(&"light_attack")
	await wait_physics_frames(2)


func _release() -> void:
	Input.action_release(&"light_attack")
	await wait_physics_frames(2)


func test_fresh_hitbox_is_off() -> void:
	assert_true(melee.shape.disabled)
	assert_false((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	assert_false(melee.busy)


func test_hitbox_layer_and_mask() -> void:
	assert_true(hitbox.get_collision_layer_value(PLAYER_HITBOX_BIT))
	assert_eq(hitbox.collision_layer, 1 << (PLAYER_HITBOX_BIT - 1))
	assert_eq(hitbox.collision_mask, 0)
	assert_false(hitbox.monitoring)


func test_press_places_hitbox_along_aim() -> void:
	var aims: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1).normalized()]
	for direction: Vector2 in aims:
		melee.recovery_time = 0.01
		await wait_seconds(0.2)
		player.facing = direction
		await _press()
		assert_false(melee.shape.disabled, "on for %s" % direction)
		assert_true((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
		assert_true(hitbox.position.is_equal_approx(direction * melee.offset), "position for %s" % direction)
		assert_almost_eq(hitbox.rotation, direction.angle(), 0.001)
		await _release()


func test_hit_once_per_press() -> void:
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await _press()
	await wait_seconds(ACTIVE)
	assert_eq(health.current, 99)
	await wait_seconds(0.1)
	assert_eq(health.current, 99)


func test_point_blank_target_is_hit() -> void:
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await wait_physics_frames(2)
	await _press()
	assert_eq(health.current, 99)


func test_swing_hits_every_target() -> void:
	var a: ResourceComponent = _target(Vector2(0, 10))
	var b: ResourceComponent = _target(Vector2(0, 18))
	player.facing = Vector2.DOWN
	await _press()
	assert_eq(a.current, 99)
	assert_eq(b.current, 99)


func test_off_after_active_time_and_no_late_hit() -> void:
	player.facing = Vector2.DOWN
	await _press()
	await wait_seconds(ACTIVE + 0.05)
	assert_true(melee.shape.disabled)
	assert_false((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	var health: ResourceComponent = _target(Vector2(0, 14))
	await wait_physics_frames(3)
	assert_eq(health.current, 100)


func test_press_during_swing_and_recovery_is_dropped() -> void:
	melee.active_time = 0.2
	melee.recovery_time = 0.5
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await _press()
	await _release()
	await _press()
	assert_eq(health.current, 99)
	await _release()
	await wait_seconds(0.2)
	await _press()
	assert_eq(health.current, 99)
	assert_true(melee.shape.disabled)


func test_press_after_recovery_hits_again() -> void:
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await _press()
	await _release()
	await wait_seconds(ACTIVE + RECOVERY + 0.05)
	await _press()
	assert_eq(health.current, 98)


func test_holding_swings_once() -> void:
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await _press()
	await wait_seconds((ACTIVE + RECOVERY) * 3)
	assert_eq(health.current, 99)
	assert_true(melee.shape.disabled)


func test_aim_change_during_swing_does_not_move_hitbox() -> void:
	player.facing = Vector2.RIGHT
	await _press()
	player.facing = Vector2.UP
	await wait_physics_frames(2)
	assert_eq(player.aim, Vector2.UP)
	assert_true(hitbox.position.is_equal_approx(Vector2.RIGHT * melee.offset))
	assert_almost_eq(hitbox.rotation, 0.0, 0.001)


func test_modifier_added_after_ready_applies() -> void:
	player.attack_modifiers.append(func(attack: Attack) -> void: attack.damage *= 2)
	assert_eq(hitbox.build_attack().source, player)
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await _press()
	assert_eq(health.current, 98)


func test_hitbox_follows_moved_player() -> void:
	player.global_position = Vector2(100, 50)
	var health: ResourceComponent = _target(Vector2(0, 14))
	player.facing = Vector2.DOWN
	await _press()
	assert_true(hitbox.global_position.is_equal_approx(player.global_position + Vector2.DOWN * melee.offset))
	assert_eq(health.current, 99)


func test_dead_player_cannot_swing() -> void:
	player.health.depleted.emit()
	await _press()
	assert_true(melee.shape.disabled)
	assert_false((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	assert_false(melee.busy)


func test_zero_active_time_does_not_keep_the_hitbox_on() -> void:
	melee.active_time = 0.0
	assert_true(melee.trigger(Vector2.RIGHT))
	await wait_physics_frames(3)
	assert_true(melee.shape.disabled)
	assert_false(hitbox.visible)
	assert_true(melee.busy)
	await wait_seconds(RECOVERY + 0.1)
	assert_false(melee.busy)
