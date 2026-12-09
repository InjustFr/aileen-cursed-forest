class_name RuneEffect
extends Resource
# a stored Callable must not capture self: build it in on_equip from locals, or clear it in on_unequip
# the effect is duplicated per equip and only @export fields are copied: keep equip state in plain fields


func on_equip(_player: Player) -> void:
	pass


func on_unequip(_player: Player) -> void:
	pass
