class_name Equipment
extends Equippable

@export var slot: StringName = &""

var _equipped_slot: StringName = &""


func _accepts(player: Player) -> bool:
	return slot != &"" and not player.equipment.has(slot)


func _attach(player: Player) -> void:
	_equipped_slot = slot
	player.equipment[_equipped_slot] = self
	player.equipment_changed.emit()


func _detach(player: Player) -> void:
	if player.equipment.get(_equipped_slot) == self:
		player.equipment.erase(_equipped_slot)
	_equipped_slot = &""
	player.equipment_changed.emit()
