extends GutTest

const PLAYER_SCENE: PackedScene = preload("res://src/entities/player/player.tscn")
const SUMMON_PATH: String = "res://src/entities/summons/test_summon/test_summon.tscn"
const SUMMON_SCENE: PackedScene = preload(SUMMON_PATH)
const PLAYER_BIT: int = 2
const ENEMY_HITBOX_BIT: int = 5

var player: Player
var container: Node2D


func before_each() -> void:
	player = add_child_autofree(PLAYER_SCENE.instantiate() as Player)
	container = add_child_autofree(Node2D.new())
	player.summoner.container = container
	player.position = Vector2(100, 100)
	player.facing = Vector2.RIGHT
	watch_signals(player)


func after_each() -> void:
	Input.action_release(&"summon")
	await wait_physics_frames(2)


func _press() -> void:
	Input.action_press(&"summon")
	await wait_physics_frames(2)
	Input.action_release(&"summon")
	await wait_physics_frames(1)


func _summons() -> Array[Summon]:
	var found: Array[Summon] = []
	for child: Node in container.get_children():
		if child is Summon and not child.is_queued_for_deletion():
			found.append(child as Summon)
	return found


func _count_deaths(beast: Summon) -> Array[int]:
	var deaths: Array[int] = [0]
	beast.died.connect(func() -> void: deaths[0] += 1)
	return deaths


func _standalone_summon(lifetime: float) -> Summon:
	var beast: Summon = SUMMON_SCENE.instantiate() as Summon
	beast.lifetime = lifetime
	return add_child_autofree(beast)


func _enemy_hitbox(damage: int) -> HitboxComponent:
	var hitbox: HitboxComponent = HitboxComponent.new()
	hitbox.collision_layer = 1 << (ENEMY_HITBOX_BIT - 1)
	hitbox.collision_mask = 0
	var collision: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(40, 40)
	collision.shape = rect
	hitbox.add_child(collision)
	hitbox.attack = Attack.new()
	hitbox.attack.damage = damage
	return add_child_autofree(hitbox)


func test_exports_have_placeholder_defaults() -> void:
	var beast: Summon = _standalone_summon(10.0)
	assert_eq(beast.lifetime, 10.0)
	assert_eq(beast.health.max_value, 10)
	assert_eq(player.summoner.max_active, 1)
	assert_eq(player.summoner.spawn_offset, 16.0)
	assert_eq(player.summoner.summon_scene.resource_path, SUMMON_PATH)


func test_scene_layers_and_art() -> void:
	var beast: Summon = _standalone_summon(0.0)
	var hurtbox: Area2D = beast.get_node("Hurtbox")
	assert_eq(beast.collision_layer, 1 << (PLAYER_BIT - 1))
	assert_eq(beast.collision_mask, 5)
	assert_eq(hurtbox.collision_layer, 0)
	assert_eq(hurtbox.collision_mask, 1 << (ENEMY_HITBOX_BIT - 1))
	assert_not_null(beast.get_node_or_null("MissingArt"))


func test_press_spawns_in_container_ahead_of_player() -> void:
	await _press()
	var beasts: Array[Summon] = _summons()
	assert_eq(beasts.size(), 1)
	assert_eq(beasts[0].global_position, player.global_position + Vector2(16, 0))
	assert_signal_emit_count(player, "summoned", 1)
	assert_signal_emitted_with_parameters(player, "summoned", [beasts[0]])


func test_press_at_max_does_nothing_then_respawns_after_death() -> void:
	await _press()
	await _press()
	assert_eq(_summons().size(), 1)
	assert_signal_emit_count(player, "summoned", 1)
	_summons()[0].health.current = 0
	await wait_physics_frames(2)
	assert_eq(_summons().size(), 0)
	await _press()
	assert_eq(_summons().size(), 1)
	assert_signal_emit_count(player, "summoned", 2)


func test_wrong_scene_pushes_error_and_spawns_nothing() -> void:
	var wrong: PackedScene = PackedScene.new()
	var root: Node2D = Node2D.new()
	wrong.pack(root)
	root.free()
	player.summoner.summon_scene = wrong
	assert_null(player.summoner.trigger())
	assert_push_error("summon_scene must be a Summon")
	assert_eq(container.get_child_count(), 0)
	assert_no_new_orphans()
	player.summoner.summon_scene = SUMMON_SCENE
	assert_not_null(player.summoner.trigger())


func test_empty_scene_pushes_error_and_spawns_nothing() -> void:
	player.summoner.summon_scene = PackedScene.new()
	assert_null(player.summoner.trigger())
	assert_push_error("summon_scene must be a Summon")
	assert_engine_error("node count is 0")
	assert_eq(container.get_child_count(), 0)
	player.summoner.summon_scene = SUMMON_SCENE
	assert_not_null(player.summoner.trigger())


func test_freeing_container_frees_the_slot() -> void:
	assert_not_null(player.summoner.trigger())
	container.free()
	var fresh: Node2D = add_child_autofree(Node2D.new())
	player.summoner.container = fresh
	var beast: Summon = player.summoner.trigger()
	assert_not_null(beast)
	assert_eq(beast.get_parent(), fresh)


func test_beast_counts_once_when_it_dies_then_leaves_the_tree() -> void:
	player.summoner.max_active = 2
	var first: Summon = player.summoner.trigger()
	assert_not_null(player.summoner.trigger())
	first.health.current = 0
	await wait_physics_frames(3)
	assert_not_null(player.summoner.trigger())
	assert_null(player.summoner.trigger())


func test_lifetime_frees_and_emits_died_once() -> void:
	var beast: Summon = _standalone_summon(0.05)
	var deaths: Array[int] = _count_deaths(beast)
	await wait_seconds(0.2)
	assert_eq(deaths[0], 1)
	assert_false(is_instance_valid(beast))


func test_depletion_and_timeout_together_die_once() -> void:
	var beast: Summon = _standalone_summon(0.0)
	var deaths: Array[int] = _count_deaths(beast)
	beast.health.current = 0
	beast._vanish()
	assert_eq(deaths[0], 1)
	await wait_physics_frames(2)
	assert_false(is_instance_valid(beast))


func test_enemy_hitbox_depletes_summon() -> void:
	var beast: Summon = _standalone_summon(0.0)
	beast.global_position = Vector2.ZERO
	var deaths: Array[int] = _count_deaths(beast)
	var hitbox: HitboxComponent = _enemy_hitbox(10)
	hitbox.global_position = Vector2.ZERO
	await wait_physics_frames(3)
	assert_eq(deaths[0], 1)
	assert_false(is_instance_valid(beast))


func test_no_container_does_nothing() -> void:
	player.summoner.container = null
	await _press()
	assert_signal_not_emitted(player, "summoned")


func test_dead_player_cannot_summon() -> void:
	player.health.current = 0
	await wait_physics_frames(2)
	await _press()
	assert_eq(_summons().size(), 0)
	assert_signal_not_emitted(player, "summoned")
