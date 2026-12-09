extends GutTest


class Bonus extends RuneEffect:
	static var equips: int = 0
	static var unequips: int = 0
	var _modifier: Callable

	func on_equip(player: Player) -> void:
		equips += 1
		_modifier = func(attack: Attack) -> void: attack.damage += 1
		player.attack_modifiers.append(_modifier)

	func on_unequip(player: Player) -> void:
		unequips += 1
		player.attack_modifiers.erase(_modifier)


var inventory: RuneInventory


func before_each() -> void:
	Bonus.equips = 0
	Bonus.unequips = 0
	inventory = RuneInventory.new()


func _player() -> Player:
	var player: Player = Player.new()
	player.health = ResourceComponent.new()
	player.add_child(player.health)
	return add_child_autofree(player)


func _rune() -> Rune:
	var rune := Rune.new()
	rune.effect = Bonus.new()
	return rune


func test_capacity() -> void:
	assert_eq(inventory.capacity, 3)
	assert_eq(inventory.runes.size(), 0)
	var stored: Array[Rune] = [_rune(), _rune(), _rune()]
	for rune in stored:
		assert_true(inventory.add(rune))
	assert_false(inventory.add(_rune()))
	assert_eq(inventory.runes, stored)


func test_add_refuses_null_and_duplicate() -> void:
	var rune := _rune()
	inventory.add(rune)
	watch_signals(inventory)
	assert_false(inventory.add(null))
	assert_false(inventory.add(rune))
	assert_eq(inventory.runes.size(), 1)
	assert_signal_emit_count(inventory, "changed", 0)


func test_remove() -> void:
	var first := _rune()
	var last := _rune()
	inventory.add(first)
	inventory.add(last)
	watch_signals(inventory)
	assert_false(inventory.remove(_rune()))
	assert_false(inventory.remove(null))
	assert_eq(inventory.runes.size(), 2)
	assert_signal_emit_count(inventory, "changed", 0)
	assert_true(inventory.remove(first))
	assert_eq(inventory.runes, [last] as Array[Rune])
	assert_signal_emit_count(inventory, "changed", 1)


func test_changed_once_per_success() -> void:
	var player := _player()
	var rune := _rune()
	watch_signals(inventory)
	inventory.add(rune)
	assert_signal_emit_count(inventory, "changed", 1)
	inventory.equip_from(rune, player)
	assert_signal_emit_count(inventory, "changed", 2)
	inventory.store(rune)
	assert_signal_emit_count(inventory, "changed", 3)
	inventory.remove(rune)
	assert_signal_emit_count(inventory, "changed", 4)


func test_round_trip() -> void:
	var player := _player()
	var existing: Callable = func(_attack: Attack) -> void: pass
	player.attack_modifiers.append(existing)
	var rune := _rune()
	inventory.add(rune)
	assert_true(inventory.equip_from(rune, player))
	assert_eq(inventory.runes.size(), 0)
	assert_eq(player.runes, [rune] as Array[Rune])
	assert_eq(player.attack_modifiers.size(), 2)
	assert_true(inventory.store(rune))
	assert_eq(player.runes.size(), 0)
	assert_eq(player.attack_modifiers, [existing])
	assert_eq(inventory.runes, [rune] as Array[Rune])


func test_equip_from_refusals() -> void:
	var player := _player()
	var stored := _rune()
	var outsider := _rune()
	inventory.add(stored)
	var freed: Player = Player.new()
	freed.free()
	watch_signals(inventory)
	assert_false(inventory.equip_from(outsider, player))
	assert_false(inventory.equip_from(stored, null))
	assert_false(inventory.equip_from(stored, freed))
	assert_eq(inventory.runes, [stored] as Array[Rune])
	assert_eq(player.runes.size(), 0)
	assert_eq(Bonus.equips, 0)
	assert_signal_emit_count(inventory, "changed", 0)
	assert_push_error_count(0)


func test_store_full_keeps_rune_equipped() -> void:
	var player := _player()
	var rune := _rune()
	rune.equip(player)
	for i in inventory.capacity:
		inventory.add(_rune())
	watch_signals(inventory)
	assert_false(inventory.store(rune))
	assert_eq(player.runes, [rune] as Array[Rune])
	assert_eq(player.attack_modifiers.size(), 1)
	assert_eq(Bonus.unequips, 0)
	assert_signal_emit_count(inventory, "changed", 0)


func test_store_not_equipped() -> void:
	var rune := _rune()
	watch_signals(inventory)
	assert_false(inventory.store(rune))
	assert_eq(inventory.runes.size(), 0)
	assert_signal_emit_count(inventory, "changed", 0)
