class_name Rune
extends Equippable


func _attach(player: Player) -> void:
	player.runes.append(self)
	player.runes_changed.emit()


func _detach(player: Player) -> void:
	player.runes.erase(self)
	player.runes_changed.emit()
