extends SceneTree

const PLAYER: PackedScene = preload("res://src/entities/player/player.tscn")
const HUD: PackedScene = preload("res://src/ui/hud/hud.tscn")
const RUNS: int = 200
const STEPS: int = 80


class Marked extends RuneEffect:
	@export var bit: int = 0
	var _modifier: Callable
	var _listener: Callable

	func on_equip(player: Player) -> void:
		var add: int = 1 << bit
		_modifier = func(attack: Attack) -> void: attack.damage += add
		_listener = func(_direction: Vector2) -> void: pass
		player.attack_modifiers.append(_modifier)
		player.dashed.connect(_listener)

	func on_unequip(player: Player) -> void:
		player.attack_modifiers.erase(_modifier)
		player.dashed.disconnect(_listener)


class MoreHealth extends RuneEffect:
	func on_equip(player: Player) -> void:
		player.health.max_value += 5

	func on_unequip(player: Player) -> void:
		player.health.max_value -= 5


var _rng := RandomNumberGenerator.new()
var _broken: Array[String] = []
var _seen: Dictionary = {}

var _state: RunState
var _room: Room
var _runes: Array[Rune] = []
var _items: Array[Equipment] = []

var _worn: Array[Rune] = []
var _bag: Array[Rune] = []
var _slots: Dictionary = {}
var _health: int = 0
var _mana: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for run: int in range(1, RUNS + 1):
		_rng.seed = run
		_make_loot()
		_start_run()
		for step: int in STEPS:
			var did: String = _step()
			_seen[did] = _seen.get(did, 0) + 1
			var wrong: String = _compare()
			if wrong != "":
				_broken.append("run %d, step %d, after %s: %s" % [run, step, did, wrong])
				break
		_room.free()
		await process_frame
	for line: String in _broken.slice(0, 6):
		print("FAIL build, %s" % line)
	if _broken.is_empty():
		print("ok   build, %d runs of %d steps: %s" % [RUNS, STEPS, _seen])
	await _known_traps()
	print("DONE %d broken" % _broken.size())
	quit()


func _make_loot() -> void:
	_runes.clear()
	_items.clear()
	for bit: int in 10:
		var item: Equippable = Rune.new() if bit < 6 else Equipment.new()
		var effect := Marked.new()
		effect.bit = bit
		item.effect = effect
		if item is Rune:
			_runes.append(item)
		else:
			(item as Equipment).slot = [&"staff", &"ring"][bit % 2]
			_items.append(item)
	_runes[4].effect = _runes[3].effect
	_runes[5].effect = _runes[3].effect


func _start_run() -> void:
	_state = RunState.new(1)
	_worn.clear()
	_bag.clear()
	_slots.clear()
	_enter()
	_health = _room.player.health.max_value
	_mana = _room.player.mana.max_value


func _enter() -> void:
	_room = Room.new()
	_room.player = PLAYER.instantiate()
	_room.hud = HUD.instantiate()
	_room.summons = Node2D.new()
	for child: Node in [_room.player, _room.hud, _room.summons]:
		_room.add_child(child)
	_room.run_state = _state
	root.add_child(_room)


func _step() -> String:
	var player: Player = _room.player
	var rune: Rune = _runes[_rng.randi() % _runes.size()]
	var item: Equipment = _items[_rng.randi() % _items.size()]
	var bag: RuneInventory = _state.rune_inventory
	match _rng.randi() % 10:
		0, 1:
			if _worn.has(rune):
				return "nothing"
			var room_left: bool = _bag.size() < 3 and not _bag.has(rune)
			if bag.add(rune) != room_left:
				return "a wrong answer from add"
			if room_left:
				_bag.append(rune)
			return "loot"
		2:
			if bag.remove(rune) != _bag.has(rune):
				return "a wrong answer from remove"
			_bag.erase(rune)
			return "drop"
		3, 4:
			var known: bool = _bag.has(rune)
			if bag.equip_from(rune, player) != known:
				return "a wrong answer from equip_from"
			if known:
				_bag.erase(rune)
				_worn.append(rune)
			return "equip"
		5:
			var fits: bool = _worn.has(rune) and _bag.size() < 3
			if bag.store(rune) != fits:
				return "a wrong answer from store"
			if fits:
				_worn.erase(rune)
				_bag.append(rune)
			return "store"
		6:
			var free: bool = not _slots.has(item.slot)
			if item.equip(player) != free:
				return "a wrong answer from equip"
			if free:
				_slots[item.slot] = item
			return "wear"
		7:
			var worn: bool = _slots.get(item.slot) == item
			if item.unequip() != worn:
				return "a wrong answer from unequip"
			if worn:
				_slots.erase(item.slot)
			return "take off"
		8:
			_health = maxi(_rng.randi_range(0, player.health.max_value), 1)
			_mana = _rng.randi_range(0, player.mana.max_value)
			player.health.current = _health
			player.mana.current = _mana
			return "wounds"
	if _rng.randf() < 0.15:
		_room.free()
		_start_run()
		return "a new run"
	_room.free()
	_enter()
	return "a new room"


func _compare() -> String:
	var player: Player = _room.player
	if player.runes != _worn:
		return "she wears %d runes instead of %d" % [player.runes.size(), _worn.size()]
	if _state.rune_inventory.runes != _bag:
		return "the bag holds %d runes instead of %d" % [_state.rune_inventory.runes.size(), _bag.size()]
	var slots: Dictionary = {}
	slots.merge(player.equipment)
	if slots != _slots:
		return "she wears equipment %s instead of %s" % [slots, _slots]
	var expected: int = 0
	for worn: Equippable in _worn + _slots.values():
		expected += 1 << (worn.effect as Marked).bit
	var hitbox: HitboxComponent = player.light_attack.hitbox
	var bonus: int = hitbox.build_attack().damage - hitbox.attack.damage
	if bonus != expected:
		return "her attacks carry the effects %s instead of %s" % [String.num_int64(bonus, 2), String.num_int64(expected, 2)]
	var listeners: int = player.dashed.get_connections().size()
	if listeners != _worn.size() + _slots.size():
		return "%d effects listen to the dash instead of %d" % [listeners, _worn.size() + _slots.size()]
	if player.health.current != _health or player.mana.current != _mana:
		return "health and mana are %d and %d instead of %d and %d" % [player.health.current, player.mana.current, _health, _mana]
	if _room.hud.rune_indicator.get_child_count() != _worn.size():
		return "the HUD shows %d runes instead of %d" % [_room.hud.rune_indicator.get_child_count(), _worn.size()]
	if _room.hud.health_bar.value != _health:
		return "the HUD shows %d health instead of %d" % [_room.hud.health_bar.value, _health]
	return ""


func _known(id: String, still: bool, what: String) -> void:
	if still:
		print("KNOWN %s still there: %s" % [id, what])
	else:
		_broken.append(id)
		print("FAIL %s no longer happens: if it was fixed, check the promise for good" % id)


func _known_traps() -> void:
	_make_loot()
	_start_run()
	var bag: RuneInventory = _state.rune_inventory
	var rune: Rune = _runes[0]
	bag.add(rune)
	bag.equip_from(rune, _room.player)
	var twice: bool = bag.add(rune)
	_known("B1", twice and not bag.store(rune) and not bag.equip_from(rune, _room.player), "a worn rune picked up again is in the bag too, and can be neither worn nor taken off from there")
	_room.free()

	_make_loot()
	_start_run()
	var tonic := Rune.new()
	tonic.effect = MoreHealth.new()
	tonic.equip(_room.player)
	_room.player.health.current = _room.player.health.max_value
	tonic.unequip()
	var health: ResourceComponent = _room.player.health
	var over: int = health.current
	health.current -= 1
	_known("B2", over > health.max_value, "taking off a +5 health rune leaves %d of %d; the next hit of 1 leaves %d" % [over, health.max_value, health.current])
	_room.free()
