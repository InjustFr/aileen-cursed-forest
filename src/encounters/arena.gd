class_name Arena
extends Node2D
## Holds an encounter's enemies. Emits cleared once, when every enemy added so far has died (counted from died, never from children).

signal cleared

## Where enemies and projectiles go; the arena itself when unset.
@export var container: Node2D

var _added: int = 0
var _dead: int = 0
var _cleared: bool = false


## Adds `enemy` under the container (the arena when unset) at `at` and counts it toward cleared.
## `at` is global once the arena is in the tree; before that it is relative to the arena.
func add_enemy(enemy: Enemy, at: Vector2) -> void:
	_added += 1
	enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)  # a second died does not count twice
	var parent: Node2D = container if container else self
	parent.add_child(enemy)
	# global_position needs the tree; an arena added later moves its children with it
	if is_inside_tree():
		enemy.global_position = at
	else:
		enemy.position = at


func _on_enemy_died() -> void:
	_dead += 1
	if _dead == _added and not _cleared:
		_cleared = true
		cleared.emit()
