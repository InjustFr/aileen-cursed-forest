class_name SpawnWave
extends Resource

@export var enemies: Dictionary[PackedScene, float] = {}
@export var count: int = 1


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
