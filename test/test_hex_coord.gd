extends GutTest

const CENTERS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(2, -3)]


func _distinct(cells: Array[Vector2i]) -> bool:
	var seen: Dictionary[Vector2i, bool] = {}
	for c: Vector2i in cells:
		seen[c] = true
	return seen.size() == cells.size()


func test_neighbours() -> void:
	for c: Vector2i in CENTERS:
		var n: Array[Vector2i] = HexCoord.neighbours(c)
		assert_eq(n.size(), 6)
		assert_true(_distinct(n))
		for i: int in 6:
			assert_eq(n[i], c + HexCoord.DIRECTIONS[i])
			assert_eq(HexCoord.distance(c, n[i]), 1)


func test_distance() -> void:
	var pairs: Array[Array] = [
		[Vector2i(0, 0), Vector2i(3, -1)],
		[Vector2i(-2, 1), Vector2i(1, 1)],
		[Vector2i(-3, 2), Vector2i(2, -4)],
		[Vector2i(5, -5), Vector2i(-1, 0)],
	]
	for p: Array in pairs:
		var a: Vector2i = p[0]
		var b: Vector2i = p[1]
		assert_eq(HexCoord.distance(a, a), 0)
		assert_eq(HexCoord.distance(a, b), HexCoord.distance(b, a))
	assert_eq(HexCoord.distance(Vector2i(0, 0), Vector2i(3, -1)), 3)
	assert_eq(HexCoord.distance(Vector2i(-2, 1), Vector2i(1, 1)), 3)


func test_ring() -> void:
	for c: Vector2i in CENTERS:
		assert_eq(HexCoord.ring(c, 0), [c] as Array[Vector2i])
		assert_eq(HexCoord.ring(c, -1).size(), 0)
		for r: int in range(1, 4):
			var ring: Array[Vector2i] = HexCoord.ring(c, r)
			assert_eq(ring.size(), 6 * r)
			assert_true(_distinct(ring))
			for cell: Vector2i in ring:
				assert_eq(HexCoord.distance(c, cell), r)
		var ring1: Array[Vector2i] = HexCoord.ring(c, 1)
		var n: Array[Vector2i] = HexCoord.neighbours(c)
		ring1.sort()
		n.sort()
		assert_eq(ring1, n)


func test_within() -> void:
	for c: Vector2i in CENTERS:
		assert_eq(HexCoord.within(c, -1).size(), 0)
		for r: int in 5:
			var cells: Array[Vector2i] = HexCoord.within(c, r)
			assert_eq(cells.size(), 3 * r * (r + 1) + 1)
			assert_true(_distinct(cells))
			assert_eq(cells[0], c)
			for cell: Vector2i in cells:
				assert_true(HexCoord.distance(c, cell) <= r)
