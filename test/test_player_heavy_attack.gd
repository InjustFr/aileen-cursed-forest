extends GutTest

const PLAYER_HITBOX_BIT: int = 4
const WINDUP: float = 0.2
const ACTIVE: float = 0.2
const RECOVERY: float = 0.2

var player: Player
var heavy: MeleeAttackComponent
var hitbox: HitboxComponent


func before_each() -> void:
	player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)
	player.using_pad = true
	heavy = player.heavy_attack
	hitbox = heavy.hitbox
	heavy.windup_time = WINDUP
	heavy.active_time = ACTIVE
	heavy.recovery_time = RECOVERY


func after_each() -> void:
	Input.action_release(&"heavy_attack")
	Input.action_release(&"light_attack")
	await wait_physics_frames(2)


func _target(at: Vector2) -> ResourceComponent:
	var health: ResourceComponent = ResourceComponent.new()
	health.max_value = 100
	add_child_autofree(health)
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.iframe_duration = 0.0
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


func _press(action: StringName = &"heavy_attack") -> void:
	Input.action_press(action)
	await wait_physics_frames(2)


func _release(action: StringName = &"heavy_attack") -> void:
	Input.action_release(action)
	await wait_physics_frames(2)


func test_fresh_hitbox_is_off() -> void:
	assert_true(heavy.shape.disabled)
	assert_false((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	assert_false(heavy.busy)


func test_hitbox_layer_and_mask() -> void:
	assert_true(hitbox.get_collision_layer_value(PLAYER_HITBOX_BIT))
	assert_eq(hitbox.collision_layer, 1 << (PLAYER_HITBOX_BIT - 1))
	assert_eq(hitbox.collision_mask, 0)
	assert_false(hitbox.monitoring)


func test_press_places_hitbox_along_aim() -> void:
	heavy.windup_time = 0.0
	heavy.recovery_time = 0.01
	var aims: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1).normalized()]
	for direction: Vector2 in aims:
		await wait_seconds(ACTIVE + 0.1)
		player.facing = direction
		await _press()
		assert_true(hitbox.position.is_equal_approx(direction * heavy.offset), "position for %s" % direction)
		assert_almost_eq(hitbox.rotation, direction.angle(), 0.001)
		await _release()


func test_windup_delays_the_hit() -> void:
	var health: ResourceComponent = _target(Vector2(0, 18))
	player.facing = Vector2.DOWN
	await _press()
	assert_true(heavy.busy)
	assert_true(heavy.shape.disabled)
	assert_false((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	assert_eq(health.current, 100)
	await wait_seconds(WINDUP)
	assert_false(heavy.shape.disabled)
	assert_true((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	await wait_physics_frames(2)
	assert_eq(health.current, 100 - hitbox.attack.damage)
	assert_gt(hitbox.attack.damage, player.light_attack.hitbox.attack.damage)
	await wait_seconds(ACTIVE)
	assert_eq(health.current, 100 - hitbox.attack.damage)


func test_off_after_active_time_and_no_late_hit() -> void:
	player.facing = Vector2.DOWN
	await _press()
	await wait_seconds(WINDUP + ACTIVE + 0.05)
	assert_true(heavy.shape.disabled)
	assert_false((hitbox.get_node("MissingArt") as CanvasItem).is_visible_in_tree())
	var health: ResourceComponent = _target(Vector2(0, 18))
	await wait_physics_frames(3)
	assert_eq(health.current, 100)


func test_holding_swings_once() -> void:
	var health: ResourceComponent = _target(Vector2(0, 18))
	player.facing = Vector2.DOWN
	await _press()
	await wait_seconds((WINDUP + ACTIVE + RECOVERY) * 3)
	assert_eq(health.current, 100 - hitbox.attack.damage)
	assert_true(heavy.shape.disabled)


func test_press_after_recovery_hits_again() -> void:
	var health: ResourceComponent = _target(Vector2(0, 18))
	player.facing = Vector2.DOWN
	await _press()
	await _release()
	await wait_seconds(WINDUP + ACTIVE + RECOVERY + 0.05)
	await _press()
	await wait_seconds(WINDUP + 0.1)
	assert_eq(health.current, 100 - 2 * hitbox.attack.damage)


func test_aim_change_during_windup_does_not_move_hitbox() -> void:
	player.facing = Vector2.RIGHT
	await _press()
	player.facing = Vector2.UP
	await wait_physics_frames(2)
	assert_eq(player.aim, Vector2.UP)
	assert_true(hitbox.position.is_equal_approx(Vector2.RIGHT * heavy.offset))
	assert_almost_eq(hitbox.rotation, 0.0, 0.001)


func test_light_press_while_heavy_busy_is_dropped() -> void:
	heavy.recovery_time = 1.0
	await _press()
	await _release()
	await _press(&"light_attack")
	assert_false(player.light_attack.busy)
	await _release(&"light_attack")
	await wait_seconds(WINDUP + ACTIVE)
	await _press(&"light_attack")
	assert_true(heavy.busy)
	assert_true(heavy.shape.disabled)
	assert_false(player.light_attack.busy)


func test_heavy_press_while_light_busy_is_dropped() -> void:
	await _press(&"light_attack")
	await _release(&"light_attack")
	assert_true(player.light_attack.busy)
	await _press()
	assert_false(heavy.busy)


func test_both_pressed_same_frame_only_light_swings() -> void:
	Input.action_press(&"light_attack")
	Input.action_press(&"heavy_attack")
	await wait_physics_frames(2)
	assert_true(player.light_attack.busy)
	assert_false(heavy.busy)


func test_modifier_added_after_ready_applies() -> void:
	player.attack_modifiers.append(func(attack: Attack) -> void: attack.damage *= 2)
	assert_eq(hitbox.build_attack().source, player)
	var health: ResourceComponent = _target(Vector2(0, 18))
	player.facing = Vector2.DOWN
	await _press()
	await wait_seconds(WINDUP + 0.1)
	assert_eq(health.current, 100 - 2 * hitbox.attack.damage)


func test_death_during_windup_cancels_the_swing() -> void:
	var health: ResourceComponent = _target(Vector2(0, 18))
	player.facing = Vector2.DOWN
	await _press()
	player.health.depleted.emit()
	assert_false(heavy.busy)
	await wait_physics_frames(1)
	await wait_seconds(WINDUP + 0.1)
	assert_true(heavy.shape.disabled)
	assert_false(heavy.busy)
	assert_eq(health.current, 100)


func test_death_cancels_light_swing() -> void:
	await _press(&"light_attack")
	assert_true(player.light_attack.busy)
	player.health.depleted.emit()
	assert_false(player.light_attack.busy)
	await wait_physics_frames(1)
	assert_true(player.light_attack.shape.disabled)


func test_no_swing_after_death() -> void:
	player.health.depleted.emit()
	await _press()
	assert_true(heavy.shape.disabled)
	assert_false(heavy.busy)


func test_lethal_projectile_during_active_leaves_no_live_hitbox() -> void:
	heavy.windup_time = 0.0
	player.health.current = 1
	assert_true(heavy.trigger(Vector2.RIGHT))
	var projectile: Projectile = (load("res://src/entities/projectiles/projectile.tscn") as PackedScene).instantiate() as Projectile
	projectile.speed = 0.0
	projectile.launch(add_child_autofree(Node2D.new()), Vector2.ZERO, Vector2.RIGHT, null)
	await wait_physics_frames(3)
	assert_true(player.is_dead)
	assert_false(heavy.busy)
	var health: ResourceComponent = _target(Vector2(heavy.offset, 0))
	await wait_physics_frames(3)
	assert_eq(health.current, 100)
	assert_engine_error_count(0)


func test_zero_windup_and_active_time_do_not_keep_the_hitbox_on() -> void:
	heavy.windup_time = 0.0
	heavy.active_time = 0.0
	assert_true(heavy.trigger(Vector2.RIGHT))
	await wait_physics_frames(3)
	assert_true(heavy.shape.disabled)
	assert_false(hitbox.visible)
	assert_true(heavy.busy)
	await wait_seconds(RECOVERY + 0.1)
	assert_false(heavy.busy)
