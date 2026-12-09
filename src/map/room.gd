class_name Room
extends Node2D

@export var player: Player
@export var hud: Hud
@export var summons: Node2D
# Game sets it before add_child; read from #57 on
var run_state: RunState


func _ready() -> void:
	hud.health_bar.resource = player.health
	hud.mana_bar.resource = player.mana
	hud.rune_indicator.player = player
	hud.transform_indicator.player = player
	player.summoner.container = summons
