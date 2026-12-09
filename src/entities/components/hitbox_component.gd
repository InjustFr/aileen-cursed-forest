class_name HitboxComponent
extends Area2D
## Deals its Attack to HurtboxComponents. Layer player_hitbox or enemy_hitbox, set in the scene.

signal landed(hurtbox: HurtboxComponent)  # emitted by the hurtbox when the attack was applied

@export var attack: Attack
@export var source: Node2D  # becomes Entity once #1 lands
## Each modifier is func(attack: Attack) -> void and mutates the copy it gets (rune hook, #46).
var modifiers: Array[Callable] = []


func build_attack() -> Attack:
	var landed: Attack = attack.duplicate() as Attack
	landed.tags = attack.tags.duplicate()  # never share the base array
	landed.source = source
	for modifier: Callable in modifiers:
		modifier.call(landed)
	return landed
