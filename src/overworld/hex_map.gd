class_name HexMap
extends RefCounted

# Placeholder size, Louis tunes it.
const RADIUS: int = 4

var cells: Dictionary[Vector2i, Variant] = {}


static func generate(_rng: RandomNumberGenerator, radius: int = RADIUS) -> HexMap:
	var map := HexMap.new()
	for c: Vector2i in HexCoord.within(Vector2i.ZERO, radius):
		map.cells[c] = null
	return map
