class_name Room
extends Node2D

@export var player: Player
@export var hud: Hud


func _ready() -> void:
	hud.health_bar.resource = player.health
	hud.mana_bar.resource = player.mana
	hud.rune_indicator.player = player
