class_name Spawner
extends RefCounted
## Instantiates one wave into an arena. No layout or timing (#33): the caller gives positions.


## `position_for` is func(index: int) -> Vector2 (global). Returns the enemies spawned.
static func spawn_wave(wave: SpawnWave, arena: Arena, rng: RandomNumberGenerator, position_for: Callable) -> Array[Enemy]:
	var spawned: Array[Enemy] = []
	if wave == null:
		return spawned
	for i: int in wave.count:
		var scene: PackedScene = wave.pick(rng)
		if scene == null:
			break
		if not scene.can_instantiate():  # instantiate() on an empty scene logs an engine error
			push_warning("SpawnWave scene cannot be instantiated, skipped: %s" % scene.resource_path)
			continue
		var node: Node = scene.instantiate()
		var enemy: Enemy = node as Enemy
		if enemy == null:
			push_warning("SpawnWave scene is not an Enemy, skipped: %s" % scene.resource_path)
			if node:
				node.free()
			continue
		var at: Vector2 = position_for.call(i)
		arena.add_enemy(enemy, at)
		spawned.append(enemy)
	return spawned
