extends GutTest
## TargetDummy: never dies, never moves, wired to the right physics layers.
## Logic tests need no assets; scene tests pend under AILEEN_NO_ASSETS (packs are gitignored).

const DUMMY_PATH: String = "res://src/entities/enemies/target_dummy/target_dummy.tscn"
# Physics layer bits, see project.godot layer names (guarded by test_project_config.gd).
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
