extends GutTest


func test_defaults() -> void:
	var state := RunState.new(42)
	assert_eq(state.run_seed, 42)
	assert_eq(state.rng.seed, 42)
	assert_eq(state.health, -1)
	assert_eq(state.mana, -1)
	assert_eq(state.runes.size(), 0)
	assert_true(state.equipment.is_empty())
	assert_eq(state.rune_inventory.runes.size(), 0)


func test_same_seed_same_sequence() -> void:
	var a := RunState.new(7)
	var b := RunState.new(7)
	var c := RunState.new(8)
	var seq_a: Array[int] = []
	var seq_b: Array[int] = []
	var seq_c: Array[int] = []
	for i in 5:
		seq_a.append(a.rng.randi())
		seq_b.append(b.rng.randi())
		seq_c.append(c.rng.randi())
	assert_eq(seq_a, seq_b)
	assert_ne(seq_a, seq_c)


func test_runes_not_shared() -> void:
	var a := RunState.new(1)
	var b := RunState.new(1)
	a.runes.append(Rune.new())
	assert_eq(a.runes.size(), 1)
	assert_eq(b.runes.size(), 0)


func test_rune_inventory_not_shared() -> void:
	var a := RunState.new(1)
	var b := RunState.new(1)
	a.rune_inventory.add(Rune.new())
	assert_eq(a.rune_inventory.runes.size(), 1)
	assert_eq(b.rune_inventory.runes.size(), 0)


func test_equipment_not_shared() -> void:
	var a := RunState.new(1)
	var b := RunState.new(1)
	a.equipment[&"staff"] = Equipment.new()
	assert_eq(a.equipment.size(), 1)
	assert_true(b.equipment.is_empty())
