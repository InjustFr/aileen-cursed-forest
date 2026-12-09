class_name SummonComponent
extends Node

@export var summon_scene: PackedScene
@export var container: Node
@export var entity: Entity
@export var max_active: int = 1
@export var spawn_offset: float = 16.0

var _beasts: Array[Summon] = []


func trigger() -> Summon:
	if summon_scene == null or entity == null or not is_instance_valid(container) or _beasts.size() >= max_active:
		return null
	var instance: Node = summon_scene.instantiate()
	var beast: Summon = instance as Summon
	if beast == null:
		push_error("SummonComponent: summon_scene must be a Summon scene")
		if instance:
			instance.free()
		return null
	_beasts.append(beast)
	beast.died.connect(_release.bind(beast), CONNECT_ONE_SHOT)
	beast.tree_exiting.connect(_release.bind(beast), CONNECT_ONE_SHOT)
	container.add_child(beast)
	beast.global_position = entity.global_position + entity.facing * spawn_offset
	return beast


func _release(beast: Summon) -> void:
	_beasts.erase(beast)
