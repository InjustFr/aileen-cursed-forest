class_name Room
extends Node2D

@export var player: Player
@export var hud: Hud
@export var summons: Node2D
var run_state: RunState


func _ready() -> void:
	if run_state:
		for rune: Rune in run_state.runes:
			_equip(rune)
		for item: Equipment in run_state.equipment.values():
			_equip(item)
		if run_state.health > 0:
			player.health.current = run_state.health
		if run_state.mana >= 0:
			player.mana.current = run_state.mana
	hud.health_bar.resource = player.health
	hud.mana_bar.resource = player.mana
	hud.rune_indicator.player = player
	hud.transform_indicator.player = player
	player.summoner.container = summons


func _exit_tree() -> void:
	if run_state == null:
		return
	run_state.health = player.health.current
	run_state.mana = player.mana.current
	run_state.runes = player.runes.duplicate()
	run_state.equipment = player.equipment.duplicate()
	for rune: Rune in run_state.runes:
		rune.unequip()
	for item: Equipment in run_state.equipment.values():
		item.unequip()


func _equip(item: Equippable) -> void:
	if not item.equip(player):
		push_warning("Room: %s refused by the player" % item.resource_path)
