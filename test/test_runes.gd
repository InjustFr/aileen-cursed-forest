extends GutTest
## Unit tests for Rune and RuneEffect. No assets needed.


## Multiplies the damage of every attack through the player's modifiers. Rune duplicates the effect
## per equip, so the counters are static (instance fields would stay on the copy).
class DoubleDamage extends RuneEffect:
	static var equips: int = 0
	static var unequips: int = 0
	static var last_player: Player
	@export var factor: int = 2
	var _modifier: Callable

	func on_equip(player: Player) -> void:
		equips += 1
		last_player = player
		var f: int = factor
		_modifier = func(attack: Attack) -> void: attack.damage *= f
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


## Builds a fresh modifier on every equip (state stored at equip time, like real effects) that
## adds a distinct number, so the test can tell whose modifier is left on the player.
class NumberedBonus extends RuneEffect:
	static var count: int = 0
	var _modifier: Callable

	func on_equip(player: Player) -> void:
		count += 1
		var number: int = count
		_modifier = func(attack: Attack) -> void: attack.damage += number
		player.attack_modifiers.append(_modifier)

	func on_unequip(player: Player) -> void:
		player.attack_modifiers.erase(_modifier)


func before_each() -> void:
	NumberedBonus.count = 0
	DoubleDamage.equips = 0
	DoubleDamage.unequips = 0
	DoubleDamage.last_player = null


func _player() -> Player:
	var player: Player = Player.new()
	player.health = ResourceComponent.new()
	player.add_child(player.health)
	return add_child_autofree(player)


func _double(factor: int = 2) -> DoubleDamage:
	var effect: DoubleDamage = DoubleDamage.new()
	effect.factor = factor
	return effect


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
	var rune: Rune = _rune(Listener.new())
	rune.equip(player)
	assert_eq(player.health.changed.get_connections().size(), 1)
	rune.unequip()
	assert_eq(player.health.changed.get_connections().size(), 0)


func test_unequip_one_rune_keeps_the_other() -> void:
	var player: Player = _player()
	var a: Rune = _rune(_double(2))
	var b: Rune = _rune(_double(3))
	a.equip(player)
	b.equip(player)
	assert_eq(_damage_built_by(player, 3), 18)
	a.unequip()
	assert_eq(player.attack_modifiers.size(), 1)
	assert_eq(_damage_built_by(player, 3), 9, "only B's x3 remains")
	b.unequip()
	assert_eq(player.attack_modifiers.size(), 0)


func test_reassigned_effect_is_still_unequipped() -> void:
	var player: Player = _player()
	var existing: Callable = func(_attack: Attack) -> void: pass
	player.attack_modifiers.append(existing)
	var rune: Rune = _rune(_double(2))
	rune.equip(player)
	rune.effect = _double(3)
	assert_true(rune.unequip())
	assert_eq(player.attack_modifiers, [existing])
	assert_eq(DoubleDamage.unequips, 1)


func test_runes_sharing_one_effect_keep_their_own_state() -> void:
	var player: Player = _player()
	var shared: NumberedBonus = NumberedBonus.new()
	var a: Rune = _rune(shared)
	var b: Rune = _rune(shared)
	a.equip(player)
	b.equip(player)
	assert_eq(_damage_built_by(player, 10), 13, "A adds 1, B adds 2")
	a.unequip()
	assert_eq(player.attack_modifiers.size(), 1)
	assert_eq(_damage_built_by(player, 10), 12, "only B's +2 remains")
	b.unequip()
	assert_eq(player.attack_modifiers.size(), 0)


func test_effect_cleared_then_new_player_does_not_call_stale_copy() -> void:
	var old_player: Player = _player()
	var rune: Rune = _rune(Listener.new())
	rune.equip(old_player)
	old_player.free()
	rune.effect = null
	var new_player: Player = _player()
	assert_true(rune.equip(new_player))
	assert_true(rune.unequip())
	assert_eq(new_player.health.changed.get_connections().size(), 0)


func test_double_equip_and_double_unequip() -> void:
	var player: Player = _player()
	var rune: Rune = _rune(_double())
	assert_true(rune.equip(player))
	assert_false(rune.equip(player))
	assert_eq(DoubleDamage.equips, 1)
	assert_eq(player.attack_modifiers.size(), 1)
	assert_true(rune.unequip())
	assert_false(rune.unequip())
	assert_eq(DoubleDamage.unequips, 1)
	assert_eq(player.attack_modifiers.size(), 0)


func test_equip_null_does_nothing() -> void:
	assert_false(_rune(_double()).equip(null))
	assert_eq(DoubleDamage.equips, 0)


func test_equip_freed_player_is_refused() -> void:
	var player: Player = _player()
	player.free()
	var rune: Rune = _rune(_double())
	assert_false(rune.equip(player))
	assert_eq(DoubleDamage.equips, 0)
	assert_false(rune.unequip())
	assert_push_error_count(0)


func test_unequip_with_freed_player_does_not_call_effect() -> void:
	var player: Player = _player()
	var rune: Rune = _rune(_double())
	rune.equip(player)
	player.free()
	assert_false(rune.unequip())
	assert_eq(DoubleDamage.unequips, 0)


func test_equip_replaces_freed_player() -> void:
	var old_player: Player = _player()
	var rune: Rune = _rune(_double())
	rune.equip(old_player)
	old_player.free()
	var new_player: Player = _player()
	assert_true(rune.equip(new_player))
	assert_eq(DoubleDamage.last_player, new_player)
	assert_eq(DoubleDamage.equips, 2)
	assert_eq(new_player.attack_modifiers.size(), 1)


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
