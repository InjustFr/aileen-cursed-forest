class_name SpawnWave
extends Resource
## One wave: weighted enemy scenes and how many to spawn. When and where it spawns is #33.

## Enemy scene -> weight. Null scenes and weights <= 0 are never picked.
@export var enemies: Dictionary[PackedScene, float] = {}
@export var count: int = 1  # placeholder


## Weighted pick through `rng` (seed it for repeatable waves). Null when nothing is pickable.
func pick(rng: RandomNumberGenerator) -> PackedScene:
	var scenes: Array[PackedScene] = []
	var weights: PackedFloat32Array = []
	for scene: PackedScene in enemies:
		if scene and enemies[scene] > 0.0:
			scenes.append(scene)
			weights.append(enemies[scene])
	if scenes.is_empty():
		return null  # rand_weighted errors on an empty array
	return scenes[rng.rand_weighted(weights)]
