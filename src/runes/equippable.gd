class_name Equippable
extends Resource

@export var stat_modifiers: Dictionary[StringName, float] = {}
@export var effect: RuneEffect
@export var icon: Texture2D

# can dangle after a run restart (load() returns the cached Resource)
var _player: Player
# copy of effect that on_equip ran on: unequip undoes it even if effect is reassigned or shared
var _equipped_effect: RuneEffect


# Variant, not Player: the engine rejects a freed instance passed to a typed parameter before the body runs
func equip(target: Variant) -> bool:
	var player: Player = target as Player if is_instance_valid(target) else null
	if player == null or is_instance_valid(_player) or not _accepts(player):
		return false
	_player = player
	_equipped_effect = effect.duplicate() as RuneEffect if effect else null
	if _equipped_effect:
		_equipped_effect.on_equip(player)
	_attach(player)
	return true


# a freed player took its connections and modifiers with it, so the effect is not called
func unequip() -> bool:
	var player: Player = _player
	var equipped_effect: RuneEffect = _equipped_effect
	_player = null
	_equipped_effect = null
	if not is_instance_valid(player):
		return false
	if equipped_effect:
		equipped_effect.on_unequip(player)
	_detach(player)
	return true


func _accepts(_for: Player) -> bool:
	return true


func _attach(_for: Player) -> void:
	pass


func _detach(_for: Player) -> void:
	pass
