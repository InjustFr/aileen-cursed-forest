extends GutTest

const DUMMY_PATH: String = "res://src/entities/enemies/target_dummy/target_dummy.tscn"
const WORLD_BIT: int = 1
const PLAYER_BIT: int = 2
const ENEMIES_BIT: int = 3
const PLAYER_HITBOX_BIT: int = 4
const ENEMY_HITBOX_BIT: int = 5


func _mask(bit: int) -> int:
	return 1 << (bit - 1)


func _built_dummy() -> TargetDummy:
	var dummy: TargetDummy = TargetDummy.new()
	var health: ResourceComponent = ResourceComponent.new()
	health.max_value = 10
	dummy.add_child(health)
	dummy.health = health
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.iframe_duration = 0.0
	dummy.add_child(hurtbox)
	return add_child_autofree(dummy)


func _attack(damage: int) -> Attack:
	var a: Attack = Attack.new()
	a.damage = damage
	return a


func _hurtbox(dummy: TargetDummy) -> HurtboxComponent:
	return dummy.get_child(1) as HurtboxComponent


func _skip_without_assets() -> bool:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return true
	return false


func _load_dummy() -> TargetDummy:
	return add_child_autofree((load(DUMMY_PATH) as PackedScene).instantiate())


func _overlap_health(hitbox_bit: int) -> int:
	var dummy: TargetDummy = _load_dummy()
	var hitbox: HitboxComponent = HitboxComponent.new()
	hitbox.attack = _attack(3)
	hitbox.collision_layer = _mask(hitbox_bit)
	hitbox.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	hitbox.add_child(shape)
	add_child_autofree(hitbox)
	await wait_physics_frames(3)
	return dummy.health.current


func test_dummy_is_an_enemy_and_entity() -> void:
	var dummy: TargetDummy = TargetDummy.new()
	assert_true(dummy is Enemy)
	assert_true(dummy is Entity)
	dummy.free()


func test_lethal_attack_refills_and_dummy_survives() -> void:
	var dummy: TargetDummy = _built_dummy()
	var hurtbox: HurtboxComponent = _hurtbox(dummy)
	watch_signals(hurtbox)
	watch_signals(dummy.health)
	hurtbox.receive(_attack(3))
	assert_eq(dummy.health.current, 7)
	assert_signal_emitted(hurtbox, "hurt")
	hurtbox.receive(_attack(99))
	assert_eq(dummy.health.current, 10)
	assert_signal_emit_count(dummy.health, "depleted", 1)
	assert_true(is_instance_valid(dummy))
	assert_false(dummy.is_queued_for_deletion())
	hurtbox.receive(_attack(99))
	assert_eq(dummy.health.current, 10)
	assert_signal_emit_count(dummy.health, "depleted", 2)


func test_zero_damage_changes_nothing() -> void:
	var dummy: TargetDummy = _built_dummy()
	watch_signals(dummy.health)
	_hurtbox(dummy).receive(_attack(0))
	assert_signal_not_emitted(dummy.health, "changed")
	assert_signal_not_emitted(dummy.health, "depleted")


func test_dummy_does_not_move() -> void:
	var dummy: TargetDummy = _built_dummy()
	dummy.position = Vector2(5, 7)
	await wait_physics_frames(3)
	assert_eq(dummy.position, Vector2(5, 7))
	assert_eq(dummy.velocity, Vector2.ZERO)


func test_scene_wiring() -> void:
	if _skip_without_assets():
		return
	var dummy: TargetDummy = _load_dummy()
	var hurtbox: HurtboxComponent = dummy.get_node("Hurtbox")
	var sprite: Sprite2D = dummy.get_node("Sprite2D")
	assert_eq(dummy.collision_layer, _mask(ENEMIES_BIT))
	assert_eq(dummy.collision_mask, _mask(WORLD_BIT) | _mask(PLAYER_BIT))
	assert_eq(hurtbox.collision_layer, 0)
	assert_eq(hurtbox.collision_mask, _mask(PLAYER_HITBOX_BIT))
	assert_eq(hurtbox.health, dummy.health)
	assert_not_null(sprite.texture)
	assert_eq(sprite.region_rect, Rect2(240, 32, 32, 48))
	assert_not_null((dummy.get_node("CollisionShape2D") as CollisionShape2D).shape)
	assert_not_null((hurtbox.get_node("CollisionShape2D") as CollisionShape2D).shape)


func test_player_hitbox_damages_dummy() -> void:
	if _skip_without_assets():
		return
	assert_eq(await _overlap_health(PLAYER_HITBOX_BIT), 7)


func test_enemy_hitbox_does_nothing() -> void:
	if _skip_without_assets():
		return
	assert_eq(await _overlap_health(ENEMY_HITBOX_BIT), 10)


func _projectiles(container: Node) -> Array[Projectile]:
	var found: Array[Projectile] = []
	for child: Node in container.get_children():
		if child is Projectile:
			found.append(child)
	return found


func test_fire_defaults() -> void:
	var dummy: TargetDummy = TargetDummy.new()
	assert_eq(dummy.fire_interval, 1.5)
	assert_eq(dummy.shot_direction, Vector2.DOWN)
	assert_eq(dummy.spawn_offset, Vector2.ZERO)
	assert_null(dummy.projectile_container)
	dummy.free()


func test_fire_spawns_one_projectile_from_the_dummy() -> void:
	var dummy: TargetDummy = _built_dummy()
	var container: Node2D = add_child_autofree(Node2D.new())
	dummy.projectile_container = container
	dummy.global_position = Vector2(10, 20)
	dummy.spawn_offset = Vector2(3, 4)
	dummy.shot_direction = Vector2(0, 5)
	dummy.fire()
	var shots: Array[Projectile] = _projectiles(container)
	assert_eq(shots.size(), 1)
	assert_eq(shots[0].global_position, Vector2(13, 24))
	assert_eq(shots[0].direction, Vector2.DOWN)
	assert_eq(shots[0].hitbox.source, dummy)


func test_fires_repeatedly_on_the_interval() -> void:
	var dummy: TargetDummy = TargetDummy.new()
	dummy.fire_interval = 0.05
	var container: Node2D = add_child_autofree(Node2D.new())
	dummy.projectile_container = container
	add_child_autofree(dummy)
	await wait_seconds(0.4)
	assert_gte(_projectiles(container).size(), 2)


func test_no_container_spawns_nothing() -> void:
	var dummy: TargetDummy = TargetDummy.new()
	dummy.fire_interval = 0.05
	add_child_autofree(dummy)
	await wait_seconds(0.2)
	assert_eq(_projectiles(self).size(), 0)
	assert_eq(_projectiles(dummy).size(), 0)


func test_freed_container_skips_the_shot() -> void:
	var dummy: TargetDummy = _built_dummy()
	var container: Node2D = Node2D.new()
	add_child(container)
	dummy.projectile_container = container
	container.free()
	dummy.fire()
	assert_eq(_projectiles(self).size(), 0)


func test_zero_interval_never_fires() -> void:
	var dummy: TargetDummy = TargetDummy.new()
	dummy.fire_interval = 0.0
	var container: Node2D = add_child_autofree(Node2D.new())
	dummy.projectile_container = container
	add_child_autofree(dummy)
	await wait_seconds(0.2)
	assert_eq(_projectiles(container).size(), 0)
