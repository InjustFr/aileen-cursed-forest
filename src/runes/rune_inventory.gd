class_name RuneInventory
extends RefCounted

signal changed

# placeholder, Louis tunes it
var capacity: int = 3
var runes: Array[Rune] = []


func add(rune: Rune) -> bool:
	if rune == null or runes.has(rune) or runes.size() >= capacity:
		return false
	runes.append(rune)
	changed.emit()
	return true


func remove(rune: Rune) -> bool:
	if not runes.has(rune):
		return false
	runes.erase(rune)
	changed.emit()
	return true


# Variant, not Player: same reason as Rune.equip
func equip_from(rune: Rune, player: Variant) -> bool:
	if not runes.has(rune) or not rune.equip(player):
		return false
	runes.erase(rune)
	changed.emit()
	return true


func store(rune: Rune) -> bool:
	if rune == null or runes.has(rune) or runes.size() >= capacity or not rune.unequip():
		return false
	runes.append(rune)
	changed.emit()
	return true
