class_name Hud
extends CanvasLayer
## Combat HUD. The run owner binds it: hud.health_bar.resource = player.health and hud.mana_bar.resource = player.mana.

@export var health_bar: ResourceBar
@export var mana_bar: ResourceBar
