class_name Rune
extends Resource
## Hades-style boon: flat stat modifiers plus an optional effect.
## shortcut: stat_modifiers are not applied, a Stats ticket reads it (no Stats system until the Form resource, #39).

## Stat name -> flat amount added to that stat. Data only, nothing reads it yet.
@export var stat_modifiers: Dictionary[StringName, float] = {}
@export var effect: RuneEffect
## HUD cell art. Null until rune art exists: the HUD then draws a MissingArt square.
@export var icon: Texture2D

## Player this rune is equipped on. Can dangle after a run restart (load() returns the cached Resource).
var _player: Player


## False (and nothing done) when `player` is null or the rune is already equipped on a live player.
func equip(player: Player) -> bool:
	if player == null or is_instance_valid(_player):
		return false
	_player = player
	if effect:
		effect.on_equip(player)
	player.runes.append(self)
	player.runes_changed.emit()
	return true


## Unequips from the remembered player. False when not equipped or when that player was freed
## (its connections and modifiers went with it, so the effect is not called).
func unequip() -> bool:
	var player: Player = _player
	_player = null
	if not is_instance_valid(player):
		return false
	if effect:
		effect.on_unequip(player)
	player.runes.erase(self)
	player.runes_changed.emit()
	return true
