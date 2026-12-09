class_name RuneEffect
extends Resource
## Base for what a Rune does on top of its stat modifiers. Subclasses override both hooks.
## on_unequip must remove exactly what on_equip added: the same Callable instances and the same
## signal connections, nothing else. Store them in fields. Called only through Rune, never directly.


func on_equip(_player: Player) -> void:
	pass


func on_unequip(_player: Player) -> void:
	pass
