extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://src/entities/projectiles/projectile.tscn")
const ENEMY_HITBOX_BIT: int = 5

var player: Player
var container: Node2D


func before_each() -> void:
	player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	container = add_child_autofree(Node2D.new())


func after_each() -> void:
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	Input.action_release(&"light_attack")


func _source(at: Vector2 = Vector2(-50, 0)) -> Node2D:
	var node: Node2D = add_child_autofree(Node2D.new())
	node.position = at
	return node


func _attack(damage: int = 1, knockback: float = 200.0, source: Node2D = _source()) -> Attack:
	var attack: Attack = Attack.new()
	attack.damage = damage
	attack.knockback = knockback
	attack.source = source
	return attack


func test_scene_wiring() -> void:
	assert_not_null(player.hurtbox)
	assert_eq(player.hurtbox.collision_layer, 0)
	assert_eq(player.hurtbox.collision_mask, 1 << (ENEMY_HITBOX_BIT - 1))
	assert_eq(player.hurtbox.health, player.health)
	var shape: CollisionShape2D = player.hurtbox.get_child(0) as CollisionShape2D
	assert_not_null(shape.shape)


func test_projectile_overlap_hurts_frees_and_starts_iframes() -> void:
	var p: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	p.speed = 0.0
	p.launch(container, Vector2.ZERO, Vector2.RIGHT, null)
	await wait_physics_frames(3)
	assert_eq(player.health.current, player.health.max_value - 1)
	assert_false(is_instance_valid(p))
	assert_true(player.hurtbox.invulnerable)


func test_iframes_block_second_hit() -> void:
	assert_true(player.hurtbox.receive(_attack()))
	assert_false(player.hurtbox.receive(_attack()))
	assert_eq(player.health.current, player.health.max_value - 1)


func test_knockback_pushes_along_hit_direction() -> void:
	player.hurtbox.receive(_attack())
	await wait_physics_frames(20)
	assert_almost_eq(player.position.x, 200.0 * player.knockback_duration / 2.0, 2.0)
	assert_eq(player.position.y, 0.0)
	assert_eq(player.facing, Vector2.DOWN)


func test_push_beats_input_then_input_resumes() -> void:
	Input.action_press(&"move_left")
	player.hurtbox.receive(_attack())
	await wait_physics_frames(2)
	assert_gt(player.velocity.x, 0.0)
	assert_gt(player.position.x, 0.0)
	await wait_physics_frames(20)
	assert_eq(player.velocity, Vector2.LEFT * player.speed)


func test_no_push_cases_still_damage() -> void:
	var attacks: Array[Attack] = [_attack(1, 0.0), _attack(1, 200.0, null), _attack(1, 200.0, _source(Vector2.ZERO))]
	for attack: Attack in attacks:
		player.hurtbox.invulnerable = false
		var before: int = player.health.current
		player.hurtbox.receive(attack)
		await wait_physics_frames(3)
		assert_eq(player.position, Vector2.ZERO)
		assert_eq(player.health.current, before - 1)


func test_hit_flashes_then_restores() -> void:
	player.hit_flash_duration = 0.05
	player.hurtbox.receive(_attack())
	assert_eq(player.sprite.modulate, player.hit_flash_color)
	await wait_seconds(0.2)
	assert_eq(player.sprite.modulate, Color.WHITE)


func test_death_emits_once_and_freezes() -> void:
	watch_signals(player)
	player.hurtbox.iframe_duration = 0.0
	Input.action_press(&"move_right")
	player.hurtbox.receive(_attack(99))
	player.hurtbox.receive(_attack(99))
	player.health.depleted.emit()
	await wait_physics_frames(5)
	assert_signal_emit_count(player, "died", 1)
	assert_true(player.is_dead)
	assert_eq(player.velocity, Vector2.ZERO)
	assert_eq(player.position, Vector2.ZERO)
	assert_eq(player.sprite.animation, &"idle")
	assert_false(player.hurtbox.monitoring)


func test_shots_fly_through_the_dead() -> void:
	player.hurtbox.iframe_duration = 0.0
	player.hurtbox.receive(_attack(99))
	await wait_physics_frames(2)
	var p: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	p.speed = 0.0
	p.launch(container, Vector2.ZERO, Vector2.RIGHT, null)
	await wait_physics_frames(3)
	assert_true(is_instance_valid(p))
	assert_eq(player.health.current, 0)


func test_knockback_travel_matches_average_speed_at_60hz() -> void:
	player.hurtbox.receive(_attack(1, 200.0))
	await wait_physics_frames(20)
	assert_almost_eq(player.position.x, 200.0 * player.knockback_duration / 2.0, 1.0)


func test_second_hit_on_the_dead_does_not_flash() -> void:
	player.hurtbox.iframe_duration = 0.0
	player.hurtbox.receive(_attack(99))
	assert_eq(player.sprite.modulate, player.hit_flash_color)
	player.sprite.modulate = Color.WHITE
	player.hurtbox.receive(_attack(99))
	assert_ne(player.sprite.modulate, player.hit_flash_color)
	await wait_physics_frames(2)
	player.hurtbox.receive(_attack(99))
	assert_ne(player.sprite.modulate, player.hit_flash_color)


func test_no_swing_after_death() -> void:
	player.hurtbox.receive(_attack(99))
	Input.action_press(&"light_attack")
	await wait_physics_frames(3)
	assert_false(player.light_attack.busy)
	assert_false(player.light_attack.hitbox.visible)
