class_name RunState
extends RefCounted

var run_seed: int
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
# -1 means not set yet: the arena's player starts at its scene max
var health: int = -1
var mana: int = -1
var runes: Array[Rune] = []
var equipment: Dictionary[StringName, Equipment] = {}
var rune_inventory: RuneInventory = RuneInventory.new()


func _init(seed_value: int) -> void:
	run_seed = seed_value
	rng.seed = seed_value
