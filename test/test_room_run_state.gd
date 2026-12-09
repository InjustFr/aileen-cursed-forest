extends GutTest


class CountingEffect extends RuneEffect:
	static var equips: int = 0
	static var unequips: int = 0
	var _modifier: Callable

	func on_equip(player: Player) -> void:
		equips += 1
		_modifier = func(_attack: Attack) -> void: pass
		player.attack_modifiers.append(_modifier)

	func on_unequip(player: Player) -> void:
		unequips += 1
		player.attack_modifiers.erase(_modifier)


class MaxHealthEffect extends RuneEffect:
	const BONUS: int = 5

	func on_equip(player: Player) -> void:
		player.health.max_value += BONUS

	func on_unequip(player: Player) -> void:
		player.health.max_value -= BONUS


func before_each() -> void:
	CountingEffect.equips = 0
	CountingEffect.unequips = 0


func test_defaults_keep_scene_max() -> void:
	var room: Room = _room(RunState.new(1))
	assert_eq(room.player.health.current, room.player.health.max_value)
	assert_eq(room.player.mana.current, room.player.mana.max_value)
	assert_true(room.player.runes.is_empty())
	assert_true(room.player.equipment.is_empty())


func test_two_rooms_in_a_row_carry_the_run() -> void:
	var state: RunState = RunState.new(1)
	var r1: Rune = _rune()
	var r2: Rune = _rune()
	var staff: Equipment = _item(&"staff")
	state.runes.append(r1)
	state.equipment[&"staff"] = staff
	var room: Room = _room(state)
	var max_health: int = room.player.health.max_value
	var max_mana: int = room.player.mana.max_value
	assert_eq(room.player.runes, [r1])
	assert_eq(room.player.equipment, {&"staff": staff})
	room.player.health.current -= 3
	room.player.mana.current -= 2
	assert_true(r2.equip(room.player))
	remove_child(room)
	room.free()
	assert_eq(state.health, max_health - 3)
	assert_eq(state.mana, max_mana - 2)
	assert_eq(state.runes, [r1, r2])
	assert_eq(state.equipment, {&"staff": staff})
	for equippable: Equippable in [r1, r2, staff]:
		assert_null(equippable._player)
		assert_null(equippable._equipped_effect)
	assert_eq(CountingEffect.equips, 3)
	assert_eq(CountingEffect.unequips, 3)

	var next: Room = _room(state)
	assert_eq(next.player.health.current, max_health - 3)
	assert_eq(next.player.mana.current, max_mana - 2)
	assert_eq(next.hud.health_bar.value, float(max_health - 3))
	assert_eq(next.hud.mana_bar.value, float(max_mana - 2))
	assert_eq(next.player.runes, [r1, r2])
	assert_eq(next.player.equipment, {&"staff": staff})
	assert_eq(next.player.attack_modifiers.size(), 3)
	assert_eq(CountingEffect.equips, 6)
	assert_eq(CountingEffect.unequips, 3)


func test_rune_taken_off_during_the_room_drops_out() -> void:
	var state: RunState = RunState.new(1)
	var rune: Rune = _rune()
	state.runes.append(rune)
	var room: Room = _room(state)
	rune.unequip()
	remove_child(room)
	room.free()
	assert_true(state.runes.is_empty())


func test_health_above_max_is_clamped_and_refused_item_skipped() -> void:
	var state: RunState = RunState.new(1)
	state.health = 9999
	var bad: Equipment = _item(&"")
	state.equipment[&"staff"] = bad
	var room: Room = _room(state)
	assert_eq(room.player.health.current, room.player.health.max_value)
	assert_true(room.player.equipment.is_empty())
	assert_eq(CountingEffect.equips, 0)


func test_health_above_base_max_survives_equip_bonus() -> void:
	var state: RunState = RunState.new(1)
	state.runes.append(_max_health_rune())
	var base_max: int = _room(RunState.new(1)).player.health.max_value
	state.health = base_max + 3
	var room: Room = _room(state)
	assert_eq(room.player.health.current, base_max + 3)
	assert_eq(room.player.health.max_value, base_max + MaxHealthEffect.BONUS)


func test_health_above_base_max_survives_room_change() -> void:
	var state: RunState = RunState.new(1)
	state.runes.append(_max_health_rune())
	var room: Room = _room(state)
	var base_max: int = room.player.health.max_value - MaxHealthEffect.BONUS
	room.player.health.current = base_max + 3
	remove_child(room)
	room.free()
	assert_eq(state.health, base_max + 3)

	var next: Room = _room(state)
	assert_eq(next.player.health.current, base_max + 3)
	assert_eq(next.hud.health_bar.value, float(base_max + 3))
	assert_eq(next.hud.health_bar.max_value, float(base_max + MaxHealthEffect.BONUS))


func test_dead_run_does_not_kill_player_on_spawn() -> void:
	var state: RunState = RunState.new(1)
	state.health = 0
	var room: Room = _build_room(state)
	watch_signals(room.player.health)
	add_child_autofree(room)
	assert_eq(room.player.health.current, room.player.health.max_value)
	assert_false(room.player.is_dead)
	assert_signal_not_emitted(room.player.health, "depleted")


func test_zero_mana_carries_over_without_refill() -> void:
	var state: RunState = RunState.new(1)
	state.mana = 0
	assert_eq(_room(state).player.mana.current, 0)


func test_room_without_run_state_leaves_nothing_behind() -> void:
	var room: Room = _room(null)
	assert_eq(room.player.health.current, room.player.health.max_value)
	remove_child(room)
	room.free()


func _room(state: RunState) -> Room:
	return add_child_autofree(_build_room(state))


func _build_room(state: RunState) -> Room:
	var room: Room = Room.new()
	room.player = (load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player
	room.hud = (load("res://src/ui/hud/hud.tscn") as PackedScene).instantiate() as Hud
	room.add_child(room.player)
	room.add_child(room.hud)
	room.run_state = state
	return room


func _rune() -> Rune:
	var rune: Rune = Rune.new()
	rune.effect = CountingEffect.new()
	return rune


func _item(slot: StringName) -> Equipment:
	var item: Equipment = Equipment.new()
	item.slot = slot
	item.effect = CountingEffect.new()
	return item


func _max_health_rune() -> Rune:
	var rune: Rune = Rune.new()
	rune.effect = MaxHealthEffect.new()
	return rune
