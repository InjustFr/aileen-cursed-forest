extends GutTest
## Projectile scene and behaviour. Real Area2D overlaps, no assets needed.

const SCENE: PackedScene = preload("res://src/entities/projectiles/projectile.tscn")
# Physics layer bits, see project.godot layer names (guarded by test_project_config.gd).
const WORLD_BIT: int = 1
const PLAYER_HITBOX_BIT: int = 4
const ENEMY_HITBOX_BIT: int = 5

var container: Node2D


func before_each() -> void:
	container = add_child_autofree(Node2D.new())


func _launch(at: Vector2 = Vector2.ZERO, toward: Vector2 = Vector2.RIGHT, source: Node2D = null) -> Projectile:
	var p: Projectile = SCENE.instantiate() as Projectile
	p.speed = 0.0  # stay put so overlaps are deterministic
	p.launch(container, at, toward, source)
	return p


func _hurtbox(mask_bit: int, at: Vector2 = Vector2.ZERO) -> HurtboxComponent:
	var health: ResourceComponent = ResourceComponent.new()
	health.max_value = 10
	container.add_child(health)
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.collision_layer = 0
	hurtbox.collision_mask = 0
	hurtbox.set_collision_mask_value(mask_bit, true)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	hurtbox.add_child(shape)
	hurtbox.position = at
	container.add_child(hurtbox)
	return hurtbox


func test_scene_layers_attack_and_art() -> void:
	var p: Projectile = add_child_autofree(SCENE.instantiate()) as Projectile
	assert_eq(p.hitbox.collision_layer, 1 << (ENEMY_HITBOX_BIT - 1))
	assert_eq(p.hitbox.collision_mask, 1 << (WORLD_BIT - 1))
	assert_eq(p.hitbox.attack.damage, 1)
	assert_not_null(p.get_node_or_null("MissingArt"))


func test_launch_places_globally_under_container() -> void:
	container.position = Vector2(100, 0)
	var src: Node2D = add_child_autofree(Node2D.new())
	var p: Projectile = _launch(Vector2(10, 10), Vector2.RIGHT, src)
	assert_eq(p.get_parent(), container)
	assert_eq(p.global_position, Vector2(10, 10))
	assert_eq(p.hitbox.source, src)


func test_launch_accepts_null_source_and_zero_direction() -> void:
	var p: Projectile = _launch(Vector2(5, 5), Vector2.ZERO, null)
	assert_null(p.hitbox.source)
	p.speed = 100.0
	p._physics_process(0.5)
	assert_eq(p.global_position, Vector2(5, 5))


func test_moves_along_direction_and_rotates() -> void:
	var p: Projectile = _launch(Vector2.ZERO, Vector2(3, 4))
	p.speed = 100.0
	p._physics_process(0.5)
	assert_almost_eq(p.position, Vector2(30, 40), Vector2(0.001, 0.001))
	assert_almost_eq(p.rotation, Vector2(3, 4).angle(), 0.0001)


func test_hit_applies_damage_and_frees() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(ENEMY_HITBOX_BIT)
	var p: Projectile = _launch()
	await wait_physics_frames(3)
	assert_eq(hurtbox.health.current, 9)
	assert_false(is_instance_valid(p))


func test_invulnerable_target_is_flown_through() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(ENEMY_HITBOX_BIT)
	hurtbox.start_invulnerability(5.0)
	var p: Projectile = _launch()
	await wait_physics_frames(3)
	assert_eq(hurtbox.health.current, 10)
	assert_true(is_instance_valid(p))


func test_wrong_side_hurtbox_ignored() -> void:
	var hurtbox: HurtboxComponent = _hurtbox(PLAYER_HITBOX_BIT)
	var p: Projectile = _launch()
	await wait_physics_frames(3)
	assert_eq(hurtbox.health.current, 10)
	assert_true(is_instance_valid(p))


func test_wall_frees() -> void:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = 1 << (WORLD_BIT - 1)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	shape.shape = rect
	wall.add_child(shape)
	container.add_child(wall)
	var p: Projectile = _launch()
	await wait_physics_frames(3)
	assert_false(is_instance_valid(p))


func test_lifetime_frees() -> void:
	var p: Projectile = SCENE.instantiate() as Projectile
	p.lifetime = 0.05
	p.launch(container, Vector2.ZERO, Vector2.RIGHT, null)
	await wait_seconds(0.2)
	assert_false(is_instance_valid(p))
