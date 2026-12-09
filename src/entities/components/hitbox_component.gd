class_name HitboxComponent
extends Area2D

signal landed(hurtbox: HurtboxComponent)

@export var attack: Attack
@export var source: Node2D
var modifiers: Array[Callable] = []


func build_attack() -> Attack:
	if not attack:
		return null
	var built: Attack = attack.duplicate() as Attack
	built.tags = attack.tags.duplicate()  # never share the base array
	built.source = source if is_instance_valid(source) else null  # a projectile can outlive its shooter
	for modifier: Callable in modifiers.duplicate():  # a modifier may remove itself
		modifier.call(built)
	return built
