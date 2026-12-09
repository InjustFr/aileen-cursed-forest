class_name Encounter
extends Resource
## One fight: the arena scene to load and its waves. Game instantiates the arena with it (later ticket).

@export var arena: PackedScene
@export var waves: Array[SpawnWave] = []
