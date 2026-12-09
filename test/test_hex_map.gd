extends GutTest


func test_cell_counts() -> void:
	var rng := RandomNumberGenerator.new()
	assert_eq(HexMap.RADIUS, 4)
	assert_eq(HexMap.generate(rng).cells.size(), 61)
	var single: HexMap = HexMap.generate(rng, 0)
	assert_eq(single.cells.keys(), [Vector2i.ZERO])
	assert_eq(HexMap.generate(rng, -1).cells.size(), 0)


func test_cells_are_empty_slots() -> void:
	var map: HexMap = HexMap.generate(RandomNumberGenerator.new())
	for c: Vector2i in map.cells:
		assert_null(map.cells[c])


func test_same_seed_same_map() -> void:
	var a := RunState.new(7)
	var b := RunState.new(7)
	assert_eq(HexMap.generate(a.rng).cells.keys(), HexMap.generate(b.rng).cells.keys())


func test_generate_does_not_draw() -> void:
	var state := RunState.new(7)
	var before: int = state.rng.state
	HexMap.generate(state.rng)
	assert_eq(state.rng.state, before)
