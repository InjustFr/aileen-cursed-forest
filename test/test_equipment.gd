extends GutTest


class DoubleDamage extends RuneEffect:
	static var equips: int = 0
	static var unequips: int = 0
	var _modifier: Callable

	func on_equip(player: Player) -> void:
		equips += 1
		_modifier = func(attack: Attack) -> void: attack.damage *= 2
		player.attack_modifiers.append(_modifier)

	func on_unequip(player: Player) -> void:
		unequips += 1
		player.attack_modifiers.erase(_modifier)


func before_each() -> void:
	DoubleDamage.equips = 0
	DoubleDamage.unequips = 0


func _player() -> Player:
	var player: Player = Player.new()
	player.health = ResourceComponent.new()
	player.add_child(player.health)
	return add_child_autofree(player)


func _item(slot: StringName, effect: RuneEffect = null) -> Equipment:
	var item: Equipment = Equipment.new()
	item.slot = slot
	item.effect = effect
	return item


func _damage_built_by(player: Player, base: int) -> int:
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = Attack.new()
	hitbox.attack.damage = base
	hitbox.modifiers = player.attack_modifiers
	return hitbox.build_attack().damage


func test_equip_and_unequip_are_symmetric() -> void:
	var player: Player = _player()
	var existing: Callable = func(_attack: Attack) -> void: pass
	player.attack_modifiers.append(existing)
	watch_signals(player)
	var item: Equipment = _item(&"staff", DoubleDamage.new())
	assert_true(item.equip(player))
	assert_eq(player.equipment, {&"staff": item})
	assert_eq(_damage_built_by(player, 3), 6)
	assert_signal_emit_count(player, "equipment_changed", 1)
	assert_true(item.unequip())
	assert_true(player.equipment.is_empty())
	assert_eq(player.attack_modifiers, [existing])
	assert_eq(_damage_built_by(player, 3), 3)
	assert_signal_emit_count(player, "equipment_changed", 2)


func test_occupied_slot_is_refused_until_freed() -> void:
	var player: Player = _player()
	var first: Equipment = _item(&"staff", DoubleDamage.new())
	var second: Equipment = _item(&"staff", DoubleDamage.new())
	first.equip(player)
	watch_signals(player)
	assert_false(second.equip(player))
	assert_eq(DoubleDamage.equips, 1)
	assert_eq(player.equipment, {&"staff": first})
	assert_signal_emit_count(player, "equipment_changed", 0)
	first.unequip()
	assert_true(second.equip(player))
	assert_eq(player.equipment, {&"staff": second})


func test_different_slots_coexist() -> void:
	var player: Player = _player()
	var staff: Equipment = _item(&"staff", DoubleDamage.new())
	var head: Equipment = _item(&"head", DoubleDamage.new())
	assert_true(staff.equip(player))
	assert_true(head.equip(player))
	assert_eq(_damage_built_by(player, 3), 12)
	staff.unequip()
	assert_eq(player.equipment, {&"head": head})
	assert_eq(_damage_built_by(player, 3), 6)


func test_empty_slot_is_refused_silently() -> void:
	var player: Player = _player()
	watch_signals(player)
	var item: Equipment = _item(&"", DoubleDamage.new())
	assert_false(item.equip(player))
	assert_eq(DoubleDamage.equips, 0)
	assert_true(player.equipment.is_empty())
	assert_signal_emit_count(player, "equipment_changed", 0)
	assert_push_error_count(0)


func test_double_equip_and_double_unequip() -> void:
	var player: Player = _player()
	var item: Equipment = _item(&"staff", DoubleDamage.new())
	assert_true(item.equip(player))
	assert_false(item.equip(player))
	assert_false(item.equip(_player()))
	assert_true(item.unequip())
	assert_false(item.unequip())
	assert_eq(DoubleDamage.equips, 1)
	assert_eq(DoubleDamage.unequips, 1)


func test_freed_player() -> void:
	var dead: Player = _player()
	dead.free()
	var item: Equipment = _item(&"staff", DoubleDamage.new())
	assert_false(item.equip(dead))
	assert_false(item.unequip())
	var old_player: Player = _player()
	assert_true(item.equip(old_player))
	old_player.free()
	assert_false(item.unequip())
	assert_eq(DoubleDamage.unequips, 0)
	var new_player: Player = _player()
	assert_true(item.equip(new_player))
	assert_eq(new_player.equipment, {&"staff": item})
	assert_push_error_count(0)


func test_slot_reassigned_while_equipped_still_unequips_old_key() -> void:
	var player: Player = _player()
	var item: Equipment = _item(&"staff")
	item.equip(player)
	item.slot = &"head"
	assert_true(item.unequip())
	assert_true(player.equipment.is_empty())
