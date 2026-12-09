extends GutTest
## Unit tests for Rune and RuneEffect. No assets needed.


## Doubles the damage of every attack through the player's modifiers.
class DoubleDamage extends RuneEffect:
	var equips: int = 0
	var unequips: int = 0
	var last_player: Player
	var _modifier: Callable = func(attack: Attack) -> void: attack.damage *= 2

	func on_equip(player: Player) -> void:
		equips += 1
		last_player = player
		player.attack_modifiers.append(_modifier)

	func on_unequip(player: Player) -> void:
		unequips += 1
		player.attack_modifiers.erase(_modifier)


## Connects to the player's health.changed.
class Listener extends RuneEffect:
	var _callback: Callable = func(_value: int, _maximum: int) -> void: pass

	func on_equip(player: Player) -> void:
		player.health.changed.connect(_callback)

	func on_unequip(player: Player) -> void:
		player.health.changed.disconnect(_callback)


func _player() -> Player:
	var player: Player = Player.new()
	player.health = ResourceComponent.new()
	player.add_child(player.health)
	return add_child_autofree(player)


func _rune(effect: RuneEffect) -> Rune:
	var rune: Rune = Rune.new()
	rune.effect = effect
	return rune


func _damage_built_by(player: Player, base: int) -> int:
	var hitbox: HitboxComponent = add_child_autofree(HitboxComponent.new())
	hitbox.attack = Attack.new()
	hitbox.attack.damage = base
	hitbox.modifiers = player.attack_modifiers
	return hitbox.build_attack().damage


func test_equip_modifies_attack_and_unequip_restores() -> void:
	var player: Player = _player()
	var existing: Callable = func(_attack: Attack) -> void: pass
	player.attack_modifiers.append(existing)
	var rune: Rune = _rune(DoubleDamage.new())
	assert_true(rune.equip(player))
	assert_eq(_damage_built_by(player, 3), 6)
	assert_true(rune.unequip())
	assert_eq(_damage_built_by(player, 3), 3)
	assert_eq(player.attack_modifiers.size(), 1)
	assert_eq(player.attack_modifiers[0], existing)


func test_effect_signal_connection_is_undone() -> void:
	var player: Player = _player()
	var effect: Listener = Listener.new()
	var rune: Rune = _rune(effect)
	rune.equip(player)
	assert_true(player.health.changed.is_connected(effect._callback))
	rune.unequip()
	assert_false(player.health.changed.is_connected(effect._callback))


func test_unequip_one_rune_keeps_the_other() -> void:
	var player: Player = _player()
	var a: Rune = _rune(DoubleDamage.new())
	var b: Rune = _rune(DoubleDamage.new())
	a.equip(player)
	b.equip(player)
	assert_eq(_damage_built_by(player, 3), 12)
	a.unequip()
	assert_eq(player.attack_modifiers.size(), 1)
	assert_eq(_damage_built_by(player, 3), 6)


func test_double_equip_and_double_unequip() -> void:
	var player: Player = _player()
	var effect: DoubleDamage = DoubleDamage.new()
	var rune: Rune = _rune(effect)
	assert_true(rune.equip(player))
	assert_false(rune.equip(player))
	assert_eq(effect.equips, 1)
	assert_true(rune.unequip())
	assert_false(rune.unequip())
	assert_eq(effect.unequips, 1)


func test_equip_null_does_nothing() -> void:
	var effect: DoubleDamage = DoubleDamage.new()
	assert_false(_rune(effect).equip(null))
	assert_eq(effect.equips, 0)


func test_unequip_with_freed_player_does_not_call_effect() -> void:
	var player: Player = _player()
	var effect: DoubleDamage = DoubleDamage.new()
	var rune: Rune = _rune(effect)
	rune.equip(player)
	player.free()
	assert_false(rune.unequip())
	assert_eq(effect.unequips, 0)


func test_equip_replaces_freed_player() -> void:
	var old_player: Player = _player()
	var effect: DoubleDamage = DoubleDamage.new()
	var rune: Rune = _rune(effect)
	rune.equip(old_player)
	old_player.free()
	var new_player: Player = _player()
	assert_true(rune.equip(new_player))
	assert_eq(effect.last_player, new_player)
	assert_eq(effect.equips, 2)


func test_null_and_default_effect_are_no_ops() -> void:
	var player: Player = _player()
	for effect: RuneEffect in [null, RuneEffect.new()]:
		var rune: Rune = _rune(effect)
		assert_true(rune.equip(player))
		assert_true(rune.unequip())


func test_stat_modifiers_round_trip() -> void:
	var rune: Rune = Rune.new()
	assert_true(rune.stat_modifiers.is_empty())
	rune.stat_modifiers[&"speed"] = 10.0
	assert_eq(rune.stat_modifiers[&"speed"], 10.0)


func test_equip_and_unequip_track_runes_and_emit_once() -> void:
	var player: Player = _player()
	watch_signals(player)
	var a: Rune = _rune(null)
	var b: Rune = _rune(null)
	a.equip(player)
	assert_eq(player.runes, [a] as Array[Rune])
	assert_signal_emit_count(player, "runes_changed", 1)
	b.equip(player)
	assert_signal_emit_count(player, "runes_changed", 2)
	a.unequip()
	assert_eq(player.runes, [b] as Array[Rune])
	assert_signal_emit_count(player, "runes_changed", 3)


func test_refused_equip_and_no_op_unequip_change_nothing() -> void:
	var player: Player = _player()
	var rune: Rune = _rune(null)
	watch_signals(player)
	rune.equip(null)
	assert_false(rune.unequip())
	assert_signal_emit_count(player, "runes_changed", 0)
	rune.equip(player)
	rune.equip(player)
	rune.unequip()
	rune.unequip()
	assert_true(player.runes.is_empty())
	assert_signal_emit_count(player, "runes_changed", 2)
	var other: Player = _player()
	watch_signals(other)
	rune.equip(other)
	other.free()
	assert_false(rune.unequip())
	assert_push_error_count(0)
