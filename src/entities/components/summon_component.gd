class_name SummonComponent
extends Node

@export var summon_scene: PackedScene
@export var container: Node
@export var entity: Entity
@export var max_active: int = 1
@export var spawn_offset: float = 16.0

var _active: int = 0


func trigger() -> Summon:
	if summon_scene == null or entity == null or not is_instance_valid(container) or _active >= max_active:
		return null
	var beast: Summon = summon_scene.instantiate() as Summon
	_active += 1
	beast.died.connect(_on_summon_died, CONNECT_ONE_SHOT)
	container.add_child(beast)
	beast.global_position = entity.global_position + entity.facing * spawn_offset
	return beast


func _on_summon_died() -> void:
	_active -= 1
