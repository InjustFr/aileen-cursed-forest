extends GutTest

const DYING_ENEMY: GDScript = preload("res://test/dying_enemy.gd")

var arena: Arena
var container: Node2D
var rng: RandomNumberGenerator


func before_each() -> void:
	arena = Arena.new()
	container = Node2D.new()
	arena.add_child(container)
	arena.container = container
	add_child_autofree(arena)
	rng = RandomNumberGenerator.new()
	rng.seed = 1
	watch_signals(arena)


func _scene(root: Node) -> PackedScene:
	var ps: PackedScene = PackedScene.new()
	ps.pack(root)
	root.free()
	return ps


func _dying_scene() -> PackedScene:
	var e: Enemy = DYING_ENEMY.new()
	return _scene(e)


func _wave(entries: Array[PackedScene], weights: Array[float], count: int) -> SpawnWave:
	var wave: SpawnWave = SpawnWave.new()
	for i: int in entries.size():
		wave.enemies[entries[i]] = weights[i]
	wave.count = count
	return wave


func _at(i: int) -> Vector2:
	return Vector2(16 * i, 8)


func _kill(e: Enemy) -> void:
	(e.get_child(0) as ResourceComponent).current = 0


func _spawn(count: int) -> Array[Enemy]:
	return Spawner.spawn_wave(_wave([_dying_scene()], [1.0], count), arena, rng, _at)


func test_pick_is_deterministic_with_seed() -> void:
	var a: PackedScene = PackedScene.new()
	var b: PackedScene = PackedScene.new()
	var c: PackedScene = PackedScene.new()
	var wave: SpawnWave = _wave([a, b, c], [1.0, 1.0, 1.0], 1)
	var r1: RandomNumberGenerator = RandomNumberGenerator.new()
	var r2: RandomNumberGenerator = RandomNumberGenerator.new()
	r1.seed = 7
	r2.seed = 7
	var picks1: Array[PackedScene] = []
	var picks2: Array[PackedScene] = []
	for i: int in 20:
		picks1.append(wave.pick(r1))
		picks2.append(wave.pick(r2))
	assert_eq(picks1, picks2)


func test_pick_follows_weights() -> void:
	var a: PackedScene = PackedScene.new()
	var b: PackedScene = PackedScene.new()
	var wave: SpawnWave = _wave([a, b], [3.0, 1.0], 1)
	var count_a: int = 0
	for i: int in 1000:
		if wave.pick(rng) == a:
			count_a += 1
	assert_between(count_a, 650, 850)


func test_non_positive_weights_never_picked() -> void:
	var a: PackedScene = PackedScene.new()
	var wave: SpawnWave = _wave([a, PackedScene.new(), PackedScene.new()], [1.0, 0.0, -2.0], 1)
	var count_a: int = 0
	for i: int in 100:
		if wave.pick(rng) == a:
			count_a += 1
	assert_eq(count_a, 100)


func test_pick_null_when_nothing_pickable() -> void:
	assert_null(SpawnWave.new().pick(rng))
	assert_null(_wave([PackedScene.new(), PackedScene.new()], [0.0, -1.0], 1).pick(rng))


func test_spawn_wave_places_enemies_in_container() -> void:
	var e: Array[Enemy] = _spawn(3)
	assert_eq(e.size(), 3)
	for i: int in e.size():
		assert_eq(e[i].get_parent(), container)
		assert_eq(e[i].global_position, _at(i))
	assert_signal_not_emitted(arena, "cleared")


func test_spawn_without_container_uses_arena() -> void:
	var bare: Arena = add_child_autofree(Arena.new())
	var e: Array[Enemy] = Spawner.spawn_wave(_wave([_dying_scene()], [1.0], 1), bare, rng, _at)
	assert_eq(e.size(), 1)
	assert_eq(e[0].get_parent(), bare)


func test_spawn_before_arena_in_tree() -> void:
	var late: Arena = Arena.new()
	watch_signals(late)
	var e: Array[Enemy] = Spawner.spawn_wave(_wave([_dying_scene()], [1.0], 2), late, rng, _at)
	assert_eq(e.size(), 2)
	assert_eq(e[1].get_parent(), late)
	add_child_autofree(late)
	assert_eq(e[1].global_position, _at(1))
	_kill(e[0])
	_kill(e[1])
	assert_signal_emit_count(late, "cleared", 1)


func test_container_outside_tree_uses_local_position() -> void:
	var detached: Node2D = autofree(Node2D.new())
	detached.position = Vector2(100, 100)
	arena.container = detached
	var e: Enemy = DYING_ENEMY.new()
	arena.add_enemy(e, Vector2(5, 7))
	assert_eq(e.get_parent(), detached)
	assert_eq(e.position, Vector2(5, 7))


func test_empty_wave_spawns_nothing() -> void:
	assert_eq(Spawner.spawn_wave(null, arena, rng, _at).size(), 0)
	assert_eq(_spawn(0).size(), 0)
	assert_eq(_spawn(-2).size(), 0)
	var empty: SpawnWave = SpawnWave.new()
	empty.count = 3
	assert_eq(Spawner.spawn_wave(empty, arena, rng, _at).size(), 0)
	assert_eq(container.get_child_count(), 0)
	assert_signal_not_emitted(arena, "cleared")


func test_non_enemy_scene_skipped() -> void:
	var wave: SpawnWave = _wave([_scene(Node2D.new())], [1.0], 1)
	assert_eq(Spawner.spawn_wave(wave, arena, rng, _at).size(), 0)
	assert_push_warning_count(1)
	assert_eq(container.get_child_count(), 0)
	assert_no_new_orphans()


func test_broken_scene_skipped() -> void:
	var wave: SpawnWave = _wave([PackedScene.new()], [1.0], 1)
	assert_eq(Spawner.spawn_wave(wave, arena, rng, _at).size(), 0)
	assert_push_warning_count(1)
	assert_eq(container.get_child_count(), 0)


func test_cleared_once_when_last_enemy_dies() -> void:
	var e: Array[Enemy] = _spawn(2)
	_kill(e[0])
	assert_signal_not_emitted(arena, "cleared")
	_kill(e[1])
	assert_signal_emit_count(arena, "cleared", 1)
	var f: Array[Enemy] = _spawn(1)
	_kill(f[0])
	assert_signal_emit_count(arena, "cleared", 1)


func test_double_died_counts_once() -> void:
	var e: Array[Enemy] = _spawn(2)
	e[0].died.emit()
	e[0].died.emit()
	assert_signal_not_emitted(arena, "cleared")


func test_freed_without_dying_does_not_clear() -> void:
	var e: Array[Enemy] = _spawn(2)
	e[0].free()
	_kill(e[1])
	assert_signal_not_emitted(arena, "cleared")


func test_freeing_arena_does_not_clear() -> void:
	var a: Arena = Arena.new()
	add_child(a)
	var hits: Array[int] = [0]
	a.cleared.connect(func() -> void: hits[0] += 1)
	Spawner.spawn_wave(_wave([_dying_scene()], [1.0], 2), a, rng, _at)
	a.free()
	assert_eq(hits[0], 0)


func test_encounter_defaults() -> void:
	var enc: Encounter = Encounter.new()
	assert_null(enc.arena)
	assert_eq(enc.waves.size(), 0)
	enc.waves.append(SpawnWave.new())
	assert_eq(enc.waves.size(), 1)
