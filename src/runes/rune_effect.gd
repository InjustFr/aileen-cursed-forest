class_name RuneEffect
extends Resource
## Base for what a Rune does on top of its stat modifiers. Subclasses override both hooks.
## on_unequip must remove exactly what on_equip added: the same Callable instances and the same
## signal connections, nothing else. Store them in fields. A stored Callable must not capture self (build it
## in on_equip from locals), or must be cleared in on_unequip. Called only through Rune, on a per-equip duplicate of the effect:
## only @export fields are copied, so keep equip state in plain fields, never in an @export.


func on_equip(_player: Player) -> void:
	pass


func on_unequip(_player: Player) -> void:
	pass
